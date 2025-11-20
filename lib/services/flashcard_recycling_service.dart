import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'ai/claude_service.dart';

/// Flashcard Recycling Service - Smart Flashcard Reuse & Variation
///
/// Eliminates redundant flashcard generation and improves learning:
/// - Reuses flashcards across courses (avoid duplicates)
/// - Generates variations for failed concepts (deeper understanding)
/// - Builds a personal knowledge base that grows over time
/// - Cross-course flashcard linking
///
/// This creates efficiency (no redundant generation) and effectiveness
/// (multiple perspectives on difficult concepts).
class FlashcardRecyclingService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;

  FlashcardRecyclingService({
    FirebaseFirestore? firestore,
    ClaudeService? claudeService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService ?? ClaudeService();

  /// Find existing flashcards that can be reused for a lesson
  ///
  /// This is called during flashcard generation to avoid creating
  /// duplicates when the user already has flashcards on the same concepts.
  Future<FlashcardRecyclingResult> findReusableFlashcards({
    required String userId,
    required String lessonId,
    required String lessonTopic,
    required List<String> conceptsToLearn,
  }) async {
    try {
      print(
          'Searching for reusable flashcards for topic: $lessonTopic (${conceptsToLearn.length} concepts)');

      final reusableFlashcards = <ReusableFlashcard>[];
      final conceptsNeedingNew = <String>[];

      // Search for each concept
      for (final concept in conceptsToLearn) {
        // Find flashcards with similar concepts
        final existingFlashcards = await _findSimilarFlashcards(
          userId: userId,
          concept: concept,
        );

        if (existingFlashcards.isNotEmpty) {
          // Found reusable flashcard(s)
          final best = _selectBestFlashcard(existingFlashcards);

          reusableFlashcards.add(ReusableFlashcard(
            flashcardId: best['id'] as String,
            concept: best['concept'] as String,
            question: best['question'] as String,
            originalLessonId: best['lessonId'] as String?, // Where it came from
            timesReused: best['timesReused'] as int? ?? 0,
            lastReusedAt: best['lastReusedAt'] as Timestamp?,
            performanceData: {
              'attemptsCount': best['attemptsCount'] ?? 0,
              'correctCount': best['correctCount'] ?? 0,
              'confidence': best['confidence'] ?? 3,
            },
          ));

          print('✅ Found reusable flashcard for concept: $concept');
        } else {
          // No existing flashcard, need to generate new
          conceptsNeedingNew.add(concept);
          print('🆕 Need new flashcard for concept: $concept');
        }
      }

      final reuseRate = conceptsToLearn.isNotEmpty
          ? reusableFlashcards.length / conceptsToLearn.length
          : 0.0;

      print(
          'Recycling result: ${reusableFlashcards.length} reusable, ${conceptsNeedingNew.length} need new (${(reuseRate * 100).toStringAsFixed(1)}% reuse rate)');

      return FlashcardRecyclingResult(
        reusableFlashcards: reusableFlashcards,
        conceptsNeedingNew: conceptsNeedingNew,
        totalConcepts: conceptsToLearn.length,
        reuseRate: reuseRate,
      );
    } catch (e, stackTrace) {
      print('Error finding reusable flashcards: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Link existing flashcard to new lesson (reuse)
  ///
  /// This creates a cross-reference so the same flashcard can be used
  /// in multiple lessons/courses without duplication.
  Future<void> linkFlashcardToLesson({
    required String flashcardId,
    required String newLessonId,
    required String userId,
  }) async {
    try {
      final flashcardRef = _firestore.collection('flashcards').doc(flashcardId);

      await _firestore.runTransaction((transaction) async {
        final flashcardDoc = await transaction.get(flashcardRef);

        if (!flashcardDoc.exists) {
          throw Exception('Flashcard not found');
        }

        // Update flashcard metadata
        transaction.update(flashcardRef, {
          'linkedLessonIds': FieldValue.arrayUnion([newLessonId]),
          'timesReused': FieldValue.increment(1),
          'lastReusedAt': FieldValue.serverTimestamp(),
        });
      });

      print('✅ Linked flashcard $flashcardId to lesson $newLessonId');
    } catch (e) {
      print('Error linking flashcard to lesson: $e');
      rethrow;
    }
  }

  /// Generate variation flashcard for failed concept
  ///
  /// When user fails a flashcard, this creates a variation with:
  /// - Same concept (core knowledge)
  /// - Different question/example (tests true understanding)
  /// - Link to original (for tracking)
  Future<String> generateVariationFlashcard({
    required String originalFlashcardId,
    required String userId,
    required Map<String, dynamic> originalFlashcardData,
  }) async {
    try {
      print(
          'Generating variation for flashcard: $originalFlashcardId (concept: ${originalFlashcardData['concept']})');

      // Get existing variations count
      final variationsQuery = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('originalFlashcardId', isEqualTo: originalFlashcardId)
          .get();

      final variationNumber = variationsQuery.docs.length + 1;

      // Generate AI-powered variation using Claude
      print(
          'Calling Claude to generate variation #$variationNumber for concept: ${originalFlashcardData['concept']}');

      final variationData = await _claudeService.generateVariationFlashcard(
        originalConcept: originalFlashcardData['concept'] ?? '',
        originalQuestion: originalFlashcardData['question'] ?? '',
        userId: userId,
      );

      final variationRef = _firestore.collection('flashcards').doc();

      await variationRef.set({
        'userId': userId,
        'type': 'concept_test',
        'lessonId': originalFlashcardData['lessonId'],

        // AI-generated variation content
        'concept': variationData['concept'],
        'conceptNotes': variationData['conceptNotes'],
        'question': variationData['question'],
        'example': variationData['example'],
        'options': variationData['options'],
        'correctAnswer': variationData['correctAnswer'],
        'explanation': variationData['explanation'],

        // Variation metadata
        'originalFlashcardId': originalFlashcardId,
        'isVariation': true,
        'variationNumber': variationNumber,
        'generatedReason': 'failed_original',

        // Performance tracking (starts fresh)
        'attemptsCount': 0,
        'correctCount': 0,
        'confidence': 3, // Medium confidence initially
        'nextReviewDate': Timestamp.fromDate(
          DateTime.now().add(Duration(hours: 24)),
        ),

        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print(
          '✅ Generated variation flashcard: ${variationRef.id} (Variation #$variationNumber)');

      return variationRef.id;
    } catch (e, stackTrace) {
      print('Error generating variation flashcard: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Handle incorrect flashcard answer
  ///
  /// This is the trigger point - when user fails, generate variation
  Future<VariationGenerationResult> handleIncorrectAnswer({
    required String flashcardId,
    required String userId,
    bool autoGenerateVariation = true,
  }) async {
    try {
      // Get flashcard data
      final flashcardDoc =
          await _firestore.collection('flashcards').doc(flashcardId).get();

      if (!flashcardDoc.exists) {
        throw Exception('Flashcard not found');
      }

      final flashcardData = flashcardDoc.data()!;
      final attemptsCount = flashcardData['attemptsCount'] as int? ?? 0;
      final correctCount = flashcardData['correctCount'] as int? ?? 0;

      // Calculate failure rate
      final failureRate = attemptsCount > 0
          ? (attemptsCount - correctCount) / attemptsCount
          : 0.0;

      // Determine if variation is needed
      bool shouldGenerateVariation = false;
      String reason = '';

      if (autoGenerateVariation) {
        if (failureRate >= 0.50 && attemptsCount >= 3) {
          // Failed 50%+ of attempts after 3+ tries
          shouldGenerateVariation = true;
          reason =
              'High failure rate: ${(failureRate * 100).toStringAsFixed(0)}% after $attemptsCount attempts';
        } else if (attemptsCount >= 5 && correctCount == 0) {
          // Never answered correctly after 5 tries
          shouldGenerateVariation = true;
          reason = 'Never answered correctly after $attemptsCount attempts';
        }
      }

      String? variationId;

      if (shouldGenerateVariation) {
        // Generate variation
        variationId = await generateVariationFlashcard(
          originalFlashcardId: flashcardId,
          userId: userId,
          originalFlashcardData: flashcardData,
        );

        // Record variation generation
        await _recordVariationGeneration(
          originalFlashcardId: flashcardId,
          variationId: variationId,
          reason: reason,
        );
      }

      return VariationGenerationResult(
        variationGenerated: shouldGenerateVariation,
        variationId: variationId,
        reason: reason,
        failureRate: failureRate,
        attemptsCount: attemptsCount,
      );
    } catch (e, stackTrace) {
      print('Error handling incorrect answer: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Get recycling statistics for user
  Future<RecyclingStatistics> getRecyclingStatistics({
    required String userId,
  }) async {
    try {
      // Get all user's flashcards
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      int totalFlashcards = flashcardsSnapshot.docs.length;
      int reusedFlashcards = 0;
      int variationFlashcards = 0;
      int originalFlashcards = 0;
      int totalReuses = 0;

      for (final doc in flashcardsSnapshot.docs) {
        final data = doc.data();
        final timesReused = data['timesReused'] as int? ?? 0;
        final isVariation = data['isVariation'] as bool? ?? false;

        if (isVariation) {
          variationFlashcards++;
        } else if (timesReused > 0) {
          reusedFlashcards++;
          totalReuses += timesReused;
        } else {
          originalFlashcards++;
        }
      }

      final reuseRate =
          totalFlashcards > 0 ? reusedFlashcards / totalFlashcards : 0.0;
      final variationRate =
          totalFlashcards > 0 ? variationFlashcards / totalFlashcards : 0.0;

      // Estimate time saved (assuming 30 seconds per flashcard generation)
      final timeSavedMinutes = (totalReuses * 0.5).round();

      return RecyclingStatistics(
        totalFlashcards: totalFlashcards,
        originalFlashcards: originalFlashcards,
        reusedFlashcards: reusedFlashcards,
        variationFlashcards: variationFlashcards,
        totalReuses: totalReuses,
        reuseRate: reuseRate,
        variationRate: variationRate,
        estimatedTimeSavedMinutes: timeSavedMinutes,
      );
    } catch (e, stackTrace) {
      print('Error getting recycling statistics: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Get flashcard lineage (original + all variations)
  Future<FlashcardLineage> getFlashcardLineage({
    required String flashcardId,
  }) async {
    try {
      // Get original flashcard
      final flashcardDoc =
          await _firestore.collection('flashcards').doc(flashcardId).get();

      if (!flashcardDoc.exists) {
        throw Exception('Flashcard not found');
      }

      final flashcardData = flashcardDoc.data()!;
      final isVariation = flashcardData['isVariation'] as bool? ?? false;

      String originalId = flashcardId;

      // If this is a variation, find the original
      if (isVariation) {
        originalId = flashcardData['originalFlashcardId'] as String;
      }

      // Get all variations
      final variationsSnapshot = await _firestore
          .collection('flashcards')
          .where('originalFlashcardId', isEqualTo: originalId)
          .orderBy('createdAt')
          .get();

      final variations = variationsSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                'variationNumber': doc.data()['variationNumber'] ?? 0,
                'question': doc.data()['question'] ?? '',
                'attemptsCount': doc.data()['attemptsCount'] ?? 0,
                'correctCount': doc.data()['correctCount'] ?? 0,
                'createdAt': doc.data()['createdAt'],
              })
          .toList();

      // Get original flashcard data
      final originalDoc =
          await _firestore.collection('flashcards').doc(originalId).get();
      final originalData = originalDoc.data()!;

      return FlashcardLineage(
        originalId: originalId,
        originalConcept: originalData['concept'] as String? ?? '',
        originalQuestion: originalData['question'] as String? ?? '',
        totalVariations: variations.length,
        variations: variations,
        linkedLessonIds:
            List<String>.from(originalData['linkedLessonIds'] ?? []),
      );
    } catch (e, stackTrace) {
      print('Error getting flashcard lineage: $e\n$stackTrace');
      rethrow;
    }
  }

  // ============================================================================
  // PRIVATE HELPER METHODS
  // ============================================================================

  /// Find flashcards with similar concepts
  Future<List<Map<String, dynamic>>> _findSimilarFlashcards({
    required String userId,
    required String concept,
  }) async {
    // Multi-tier search strategy for maximum recall:
    // 1. Exact match (fastest)
    // 2. Normalized fuzzy match (case-insensitive, trimmed)
    // 3. Word-level similarity (partial matching)

    final conceptLower = concept.toLowerCase().trim();

    // Step 1: Try exact match first
    final exactQuery = await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: userId)
        .where('concept', isEqualTo: concept)
        .where('isVariation', isEqualTo: false) // Only original flashcards
        .get();

    if (exactQuery.docs.isNotEmpty) {
      return exactQuery.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();
    }

    // Step 2: Fuzzy matching - get all user's flashcards and score them
    print(
        'No exact match found for "$concept", trying fuzzy similarity search...');

    final allFlashcardsQuery = await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: userId)
        .where('isVariation', isEqualTo: false)
        .get();

    final similarFlashcards = <Map<String, dynamic>>[];

    for (final doc in allFlashcardsQuery.docs) {
      final data = doc.data();
      final cardConcept = (data['concept'] as String?)?.toLowerCase().trim();

      if (cardConcept == null || cardConcept.isEmpty) continue;

      // Calculate similarity score
      final similarity = _calculateConceptSimilarity(conceptLower, cardConcept);

      // Threshold: 70% similarity or higher
      if (similarity >= 0.7) {
        print(
            '  Found similar concept: "$cardConcept" (similarity: ${(similarity * 100).toStringAsFixed(1)}%)');
        similarFlashcards.add({
          'id': doc.id,
          ...data,
          '_similarityScore': similarity,
        });
      }
    }

    // Sort by similarity score (highest first)
    similarFlashcards.sort((a, b) => (b['_similarityScore'] as double)
        .compareTo(a['_similarityScore'] as double));

    return similarFlashcards;
  }

  /// Calculate similarity between two concepts
  ///
  /// Uses multiple strategies:
  /// - Exact match: 1.0
  /// - Levenshtein distance (edit distance)
  /// - Word overlap (Jaccard similarity)
  /// - Substring matching
  double _calculateConceptSimilarity(String concept1, String concept2) {
    if (concept1 == concept2) return 1.0;

    // Normalize
    final c1 = concept1.toLowerCase().trim();
    final c2 = concept2.toLowerCase().trim();

    // Word-level similarity (Jaccard index)
    final words1 = c1.split(RegExp(r'\s+'));
    final words2 = c2.split(RegExp(r'\s+'));

    final set1 = words1.toSet();
    final set2 = words2.toSet();

    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;

    final jaccardSimilarity = union > 0 ? intersection / union : 0.0;

    // Levenshtein distance (normalized)
    final editDistance = _levenshteinDistance(c1, c2);
    final maxLength = c1.length > c2.length ? c1.length : c2.length;
    final levenshteinSimilarity =
        maxLength > 0 ? 1.0 - (editDistance / maxLength) : 0.0;

    // Substring matching
    final substringScore = c1.contains(c2) || c2.contains(c1) ? 0.5 : 0.0;

    // Weighted average (favor word overlap for concepts)
    return (jaccardSimilarity * 0.5) +
        (levenshteinSimilarity * 0.3) +
        (substringScore * 0.2);
  }

  /// Calculate Levenshtein distance (edit distance) between two strings
  int _levenshteinDistance(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    final len1 = s1.length;
    final len2 = s2.length;

    // Create distance matrix
    final d = List.generate(len1 + 1, (i) => List<int>.filled(len2 + 1, 0));

    // Initialize first row and column
    for (int i = 0; i <= len1; i++) {
      d[i][0] = i;
    }
    for (int j = 0; j <= len2; j++) {
      d[0][j] = j;
    }

    // Calculate distances
    for (int i = 1; i <= len1; i++) {
      for (int j = 1; j <= len2; j++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;

        d[i][j] = [
          d[i - 1][j] + 1, // deletion
          d[i][j - 1] + 1, // insertion
          d[i - 1][j - 1] + cost, // substitution
        ].reduce((a, b) => a < b ? a : b);
      }
    }

    return d[len1][len2];
  }

  /// Select best flashcard from multiple options
  Map<String, dynamic> _selectBestFlashcard(
    List<Map<String, dynamic>> flashcards,
  ) {
    if (flashcards.length == 1) {
      return flashcards.first;
    }

    // Scoring algorithm:
    // - Higher accuracy = better
    // - Lower reuse count = fresher
    // - Recent use = more relevant

    double bestScore = -1;
    Map<String, dynamic>? bestFlashcard;

    for (final flashcard in flashcards) {
      final attemptsCount = flashcard['attemptsCount'] as int? ?? 0;
      final correctCount = flashcard['correctCount'] as int? ?? 0;
      final timesReused = flashcard['timesReused'] as int? ?? 0;

      // Calculate accuracy score (0-1)
      final accuracyScore =
          attemptsCount > 0 ? correctCount / attemptsCount : 0.5;

      // Penalize heavily reused flashcards (diminishing returns)
      final reuseScore = 1.0 / (1 + timesReused * 0.1);

      // Combined score
      final score = accuracyScore * 0.7 + reuseScore * 0.3;

      if (score > bestScore) {
        bestScore = score;
        bestFlashcard = flashcard;
      }
    }

    return bestFlashcard ?? flashcards.first;
  }

  /// Record variation generation
  Future<void> _recordVariationGeneration({
    required String originalFlashcardId,
    required String variationId,
    required String reason,
  }) async {
    // Record in flashcard metadata
    await _firestore.collection('flashcards').doc(originalFlashcardId).update({
      'variationIds': FieldValue.arrayUnion([variationId]),
      'variationCount': FieldValue.increment(1),
      'lastVariationGeneratedAt': FieldValue.serverTimestamp(),
      'lastVariationReason': reason,
    });
  }

  // ============================================================================
  // EXAM QUESTION RECYCLING INTEGRATION
  // ============================================================================

  /// Find reusable exam questions from previous exams
  ///
  /// Reuses questions across similar exams to maintain consistency
  /// and track student progress on specific topics
  Future<ExamQuestionRecyclingResult> findReusableExamQuestions({
    required String userId,
    required String courseId,
    required List<String> topics,
    required int questionCount,
  }) async {
    try {
      print(
          '🔍 Searching for reusable exam questions for ${topics.length} topics, course: $courseId');

      final reusableQuestions = <Map<String, dynamic>>[];
      final topicsNeedingNew = <String>[];

      // Get all previous exams for this course
      final examsSnapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: userId)
          .where('subject', isEqualTo: courseId) // courseId stored as subject
          .where('status', isEqualTo: 'completed')
          .get();

      // Extract all questions from previous exams
      final previousQuestions = <Map<String, dynamic>>[];
      for (final examDoc in examsSnapshot.docs) {
        final questions = (examDoc.data()['questions'] as List<dynamic>?) ?? [];
        for (final q in questions) {
          if (q is Map<String, dynamic>) {
            previousQuestions.add({
              ...q,
              'examId': examDoc.id,
              'examTitle': examDoc.data()['title'],
            });
          }
        }
      }

      print(
          '📚 Found ${previousQuestions.length} questions from ${examsSnapshot.docs.length} previous exams');

      // For each topic, try to find matching questions
      for (final topic in topics) {
        final matchingQuestions = previousQuestions.where((q) {
          final questionTopics = (q['topics'] as List<dynamic>?)
                  ?.map((t) => t.toString().toLowerCase())
                  .toList() ??
              [];
          return questionTopics.contains(topic.toLowerCase());
        }).toList();

        if (matchingQuestions.isNotEmpty) {
          // Select best question based on effectiveness
          final bestQuestion = _selectBestExamQuestion(matchingQuestions);
          reusableQuestions.add(bestQuestion);
          print('✅ Found reusable question for topic: $topic');
        } else {
          topicsNeedingNew.add(topic);
          print('🆕 Need new question for topic: $topic');
        }
      }

      final reuseRate =
          topics.isNotEmpty ? reusableQuestions.length / topics.length : 0.0;

      print(
          '📊 Exam question recycling: ${reusableQuestions.length} reusable, ${topicsNeedingNew.length} need new (${(reuseRate * 100).toStringAsFixed(1)}% reuse)');

      return ExamQuestionRecyclingResult(
        reusableQuestions: reusableQuestions,
        topicsNeedingNew: topicsNeedingNew,
        totalTopics: topics.length,
        reuseRate: reuseRate,
      );
    } catch (e, stackTrace) {
      print('❌ Error finding reusable exam questions: $e\n$stackTrace');
      return ExamQuestionRecyclingResult(
        reusableQuestions: [],
        topicsNeedingNew: topics,
        totalTopics: topics.length,
        reuseRate: 0.0,
      );
    }
  }

  /// Select best exam question from candidates
  Map<String, dynamic> _selectBestExamQuestion(
      List<Map<String, dynamic>> questions) {
    if (questions.isEmpty) throw Exception('No questions to select from');
    questions.sort((a, b) {
      final scoreA = _calculateQuestionEffectiveness(a);
      final scoreB = _calculateQuestionEffectiveness(b);
      return scoreB.compareTo(scoreA);
    });
    return questions.first;
  }

  /// Calculate question effectiveness score
  double _calculateQuestionEffectiveness(Map<String, dynamic> question) {
    final timesUsed = (question['timesUsed'] as num?)?.toDouble() ?? 1.0;
    final difficulty = question['difficulty'] as String? ?? 'medium';
    double score = 1.0;
    score += (timesUsed - 1) * 0.5;
    score = score.clamp(1.0, 2.0);
    if (difficulty == 'medium') {
      score *= 1.2;
    } else if (difficulty == 'hard') {
      score *= 1.1;
    }
    return score;
  }

  /// Generate variations of failed exam questions
  Future<List<Map<String, dynamic>>> generateExamQuestionVariations({
    required String userId,
    required Map<String, dynamic> originalQuestion,
    required int variationCount,
  }) async {
    try {
      print(
          '🔄 Generating $variationCount variations for question: ${originalQuestion['question']}');

      final prompt = '''
Generate $variationCount variations of this exam question keeping the SAME concept and difficulty:

**ORIGINAL:**
Type: ${originalQuestion['type']}
Question: ${originalQuestion['question']}
Correct Answer: ${originalQuestion['correctAnswer']}
Topic: ${(originalQuestion['topics'] as List?)?.join(', ') ?? 'Unknown'}
Difficulty: ${originalQuestion['difficulty']}

Output JSON array format:
[{"question": "...", "type": "${originalQuestion['type']}", "correctAnswer": "...", "topics": ${originalQuestion['topics']}, "difficulty": "${originalQuestion['difficulty']}", "explanation": "...", "points": ${originalQuestion['points'] ?? 10}}]
''';

      final response = await _claudeService.chat(
        prompt,
        systemPrompt: 'Create equivalent exam question variations.',
        temperature: 0.7,
        maxTokens: 2048,
      );

      final jsonMatch = RegExp(r'\[[\s\S]*\]').firstMatch(response);
      if (jsonMatch == null) {
        throw Exception('Failed to parse question variations');
      }

      final variations = (json.decode(jsonMatch.group(0)!) as List)
          .cast<Map<String, dynamic>>();

      print('✅ Generated ${variations.length} question variations');
      return variations;
    } catch (e, stackTrace) {
      print('❌ Error generating question variations: $e\n$stackTrace');
      return [];
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// Result of finding reusable flashcards
class FlashcardRecyclingResult {
  final List<ReusableFlashcard> reusableFlashcards;
  final List<String> conceptsNeedingNew;
  final int totalConcepts;
  final double reuseRate; // 0.0 to 1.0

  FlashcardRecyclingResult({
    required this.reusableFlashcards,
    required this.conceptsNeedingNew,
    required this.totalConcepts,
    required this.reuseRate,
  });

  String getSummary() {
    return '''
♻️ Flashcard Recycling Summary:
  Reusable: ${reusableFlashcards.length}
  Need New: ${conceptsNeedingNew.length}
  Reuse Rate: ${(reuseRate * 100).toStringAsFixed(1)}%
  
  ${reuseRate >= 0.5 ? '🎉 Great! Saving time by reusing flashcards!' : '🆕 Mostly new concepts - building knowledge base'}
''';
  }
}

/// Reusable flashcard information
class ReusableFlashcard {
  final String flashcardId;
  final String concept;
  final String question;
  final String? originalLessonId;
  final int timesReused;
  final Timestamp? lastReusedAt;
  final Map<String, dynamic> performanceData;

  ReusableFlashcard({
    required this.flashcardId,
    required this.concept,
    required this.question,
    this.originalLessonId,
    required this.timesReused,
    this.lastReusedAt,
    required this.performanceData,
  });
}

/// Result of variation generation
class VariationGenerationResult {
  final bool variationGenerated;
  final String? variationId;
  final String reason;
  final double failureRate;
  final int attemptsCount;

  VariationGenerationResult({
    required this.variationGenerated,
    this.variationId,
    required this.reason,
    required this.failureRate,
    required this.attemptsCount,
  });

  String getSummary() {
    if (variationGenerated) {
      return '''
🔄 Variation Generated!
  Reason: $reason
  Failure Rate: ${(failureRate * 100).toStringAsFixed(0)}%
  Attempts: $attemptsCount
  
  💡 New flashcard created to test your understanding from a different angle!
''';
    } else {
      return 'No variation needed yet - keep practicing!';
    }
  }
}

/// Recycling statistics for user
class RecyclingStatistics {
  final int totalFlashcards;
  final int originalFlashcards;
  final int reusedFlashcards;
  final int variationFlashcards;
  final int totalReuses;
  final double reuseRate;
  final double variationRate;
  final int estimatedTimeSavedMinutes;

  RecyclingStatistics({
    required this.totalFlashcards,
    required this.originalFlashcards,
    required this.reusedFlashcards,
    required this.variationFlashcards,
    required this.totalReuses,
    required this.reuseRate,
    required this.variationRate,
    required this.estimatedTimeSavedMinutes,
  });

  String getSummary() {
    final hours = estimatedTimeSavedMinutes ~/ 60;
    final minutes = estimatedTimeSavedMinutes % 60;

    return '''
♻️ Flashcard Recycling Statistics:

📊 Overview:
  Total Flashcards: $totalFlashcards
  • Original: $originalFlashcards
  • Reused: $reusedFlashcards
  • Variations: $variationFlashcards

📈 Efficiency:
  Reuse Rate: ${(reuseRate * 100).toStringAsFixed(1)}%
  Variation Rate: ${(variationRate * 100).toStringAsFixed(1)}%
  Total Reuses: $totalReuses

⏱️ Time Saved:
  ${hours}h ${minutes}m saved by reusing flashcards!
  
  ${reuseRate >= 0.3 ? '🎉 Excellent recycling efficiency!' : '🌱 Building your knowledge base - reuse will increase over time'}
''';
  }
}

class FlashcardLineage {
  final String originalId;
  final String originalConcept;
  final String originalQuestion;
  final int totalVariations;
  final List<Map<String, dynamic>> variations;
  final List<String> linkedLessonIds;

  FlashcardLineage({
    required this.originalId,
    required this.originalConcept,
    required this.originalQuestion,
    required this.totalVariations,
    required this.variations,
    required this.linkedLessonIds,
  });

  String getSummary() {
    return '''
🌳 Flashcard Lineage:

Original Concept: $originalConcept
Question: $originalQuestion

Variations: $totalVariations
Linked Lessons: ${linkedLessonIds.length}

${variations.isEmpty ? 'No variations yet' : 'Variations help test true understanding!'}
''';
  }
}

/// Result from exam question recycling search
class ExamQuestionRecyclingResult {
  ExamQuestionRecyclingResult({
    required this.reusableQuestions,
    required this.topicsNeedingNew,
    required this.totalTopics,
    required this.reuseRate,
  });
  final List<Map<String, dynamic>> reusableQuestions;
  final List<String> topicsNeedingNew;
  final int totalTopics;
  final double reuseRate; // 0.0 to 1.0
}

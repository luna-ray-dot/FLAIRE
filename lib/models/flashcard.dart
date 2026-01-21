import 'package:cloud_firestore/cloud_firestore.dart';

enum CardRating { again, hard, good, easy }

/// Convert CardRating to SM-2 quality score (0-5)
/// This is the authoritative mapping used across the codebase.
/// See also: SpacedRepetitionService.cardRatingToQuality()
int cardRatingToQuality(CardRating rating) {
  switch (rating) {
    case CardRating.again:
      return 0; // Complete blackout, wrong response
    case CardRating.hard:
      return 2; // Correct with serious difficulty
    case CardRating.good:
      return 4; // Correct with hesitation
    case CardRating.easy:
      return 5; // Perfect response
  }
}

/// Flashcard Model - CONCEPT-TEST FORMAT (Learn-Then-Test)
///
/// PRIMARY FORMAT: Concept-Test Flashcard
/// - FRONT: Study material (concept + conceptNotes) - User reads and learns
/// - BACK: Question with multiple choice options - User answers, system grades
///
/// The old 'basic' format (front/back) is deprecated but maintained for backward
/// compatibility. All new flashcards should use the concept-test format.
///
/// Key Fields:
/// - concept: The topic/title being taught
/// - conceptNotes: Detailed study material (shown on front)
/// - question: Test question (shown on back)
/// - options: Multiple choice answers
/// - correctAnswer: Index of correct option (0-3)
/// - explanation: Why the answer is correct
class Flashcard {
  Flashcard({
    required this.id,
    required this.userId,
    required this.subjectId,
    required this.documentId,
    required this.deckId,
    this.courseId, // Optional course link
    // DEPRECATED: Use concept/conceptNotes instead
    this.front = '',
    this.back = '',
    this.hint,
    required this.topic,
    required this.tags,
    required this.difficulty,
    required this.createdAt,
    required this.nextReviewDate,
    required this.reviewCount,
    required this.easeFactor,
    this.lastRating,
    required this.interval,
    required this.repetition,
    required this.totalReviews,
    required this.correctReviews,
    required this.consecutiveCorrect,
    this.lastReviewedAt,
    // PRIMARY FIELDS for concept-test flashcards (LEARN-THEN-TEST model)
    this.type = 'concept_test', // Default to concept_test now
    this.concept,
    this.conceptNotes,
    this.example,
    this.examples, // NEW: Array of structured examples
    this.visualCue, // NEW: Mental image description for memory encoding
    this.memoryHook, // NEW: Mnemonic, acronym, analogy for retention
    this.question,
    this.options,
    this.correctAnswer,
    this.explanation,
    this.bloomsLevel, // NEW: application|analysis|evaluation|synthesis
    this.attempts = 0,
    this.correctAttempts = 0,
    this.lastResult,
    // DIAGRAM FIELDS
    this.diagramData,
    this.diagramMimeType,
    this.diagramPrompt,
    this.diagramGenerated,
    // FSRS 5.0 FIELDS (A+ Spaced Repetition)
    this.stability,
    this.fsrsDifficulty,
    this.retrievability,
    this.lapses,
    this.fsrsState,
    this.isLeech,
    this.isSuspended,
    this.isBuried,
    // ADVANCED CARD TYPES (A+)
    this.cardType,
    this.clozeText,
    this.occlusionRegions,
    this.audioUrl,
    this.imageUrl,
    this.latexContent,
  });

  factory Flashcard.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return Flashcard(
      id: doc.id,
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      documentId: data['documentId'] ?? '',
      deckId: data['deckId'] ?? '',
      courseId: data['courseId'], // Load courseId if available
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      hint: data['hint'],
      topic: data['topic'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      difficulty: data['difficulty'] ?? 1,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      nextReviewDate: data['nextReviewDate'] != null
          ? (data['nextReviewDate'] as Timestamp).toDate()
          : DateTime.now(),
      reviewCount: data['reviewCount'] ?? 0,
      easeFactor: (data['easeFactor'] ?? 2.5).toDouble(),
      lastRating: data['lastRating'] != null
          ? CardRating.values.firstWhere(
              (e) => e.toString().split('.').last == data['lastRating'],
              orElse: () => CardRating.good,
            )
          : null,
      interval: data['interval'] ?? 1,
      repetition: data['repetition'] ?? 0,
      totalReviews: data['totalReviews'] ?? 0,
      correctReviews: data['correctReviews'] ?? 0,
      consecutiveCorrect: data['consecutiveCorrect'] ?? 0,
      lastReviewedAt: data['lastReviewedAt'] != null
          ? (data['lastReviewedAt'] as Timestamp).toDate()
          : null,
      // PRIMARY CONCEPT-TEST FIELDS
      type: data['type'] ?? 'concept_test', // Default to concept_test
      concept: data['concept'],
      conceptNotes: data['conceptNotes'],
      example: data['example'],
      examples: data['examples'] != null
          ? List<Map<String, dynamic>>.from(data['examples'])
          : null,
      visualCue: data['visualCue'],
      memoryHook: data['memoryHook'],
      question: data['question'],
      options:
          data['options'] != null ? List<String>.from(data['options']) : null,
      correctAnswer: data['correctAnswer'],
      explanation: data['explanation'],
      bloomsLevel: data['bloomsLevel'],
      attempts: data['attempts'] ?? 0,
      correctAttempts: data['correctAttempts'] ?? 0,
      lastResult: data['lastResult'],
      // DIAGRAM FIELDS
      diagramData: data['diagramData'],
      diagramMimeType: data['diagramMimeType'],
      diagramPrompt: data['diagramPrompt'],
      diagramGenerated: data['diagramGenerated'],
      // FSRS 5.0 FIELDS
      stability: (data['stability'] as num?)?.toDouble(),
      fsrsDifficulty: (data['fsrsDifficulty'] as num?)?.toDouble(),
      retrievability: (data['retrievability'] as num?)?.toDouble(),
      lapses: data['lapses'] as int?,
      fsrsState: data['state'] as int? ?? data['fsrsState'] as int?,
      isLeech: data['isLeech'] as bool?,
      isSuspended: data['isSuspended'] as bool? ?? false,
      isBuried: data['isBuried'] as bool? ?? false,
      // ADVANCED CARD TYPES
      cardType: data['cardType'] as String? ?? 'basic',
      clozeText: data['clozeText'] as String?,
      occlusionRegions: data['occlusionRegions'] != null
          ? List<Map<String, dynamic>>.from(data['occlusionRegions'])
          : null,
      audioUrl: data['audioUrl'] as String?,
      imageUrl: data['imageUrl'] as String?,
      latexContent: data['latexContent'] as String?,
    );
  }

  /// Create from Map
  factory Flashcard.fromMap(Map<String, dynamic> data) {
    return Flashcard(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      documentId: data['documentId'] ?? '',
      deckId: data['deckId'] ?? '',
      courseId: data['courseId'], // Load courseId if available
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      hint: data['hint'],
      topic: data['topic'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      difficulty: data['difficulty'] ?? 1,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      nextReviewDate: data['nextReviewDate'] is Timestamp
          ? (data['nextReviewDate'] as Timestamp).toDate()
          : data['nextReviewDate'] is String
              ? DateTime.parse(data['nextReviewDate'])
              : DateTime.now(),
      reviewCount: data['reviewCount'] ?? 0,
      easeFactor: (data['easeFactor'] ?? 2.5).toDouble(),
      lastRating: data['lastRating'] != null
          ? CardRating.values.firstWhere(
              (e) => e.toString().split('.').last == data['lastRating'],
              orElse: () => CardRating.good,
            )
          : null,
      interval: data['interval'] ?? 1,
      repetition: data['repetition'] ?? 0,
      totalReviews: data['totalReviews'] ?? 0,
      correctReviews: data['correctReviews'] ?? 0,
      consecutiveCorrect: data['consecutiveCorrect'] ?? 0,
      lastReviewedAt: data['lastReviewedAt'] is Timestamp
          ? (data['lastReviewedAt'] as Timestamp).toDate()
          : data['lastReviewedAt'] is String
              ? DateTime.parse(data['lastReviewedAt'])
              : null,
      // PRIMARY CONCEPT-TEST FIELDS
      type: data['type'] ?? 'concept_test', // Default to concept_test
      concept: data['concept'],
      conceptNotes: data['conceptNotes'],
      example: data['example'],
      examples: data['examples'] != null
          ? List<Map<String, dynamic>>.from(data['examples'])
          : null,
      visualCue: data['visualCue'],
      memoryHook: data['memoryHook'],
      question: data['question'],
      options:
          data['options'] != null ? List<String>.from(data['options']) : null,
      correctAnswer: data['correctAnswer'],
      explanation: data['explanation'],
      bloomsLevel: data['bloomsLevel'],
      attempts: data['attempts'] ?? 0,
      correctAttempts: data['correctAttempts'] ?? 0,
      lastResult: data['lastResult'],
      // DIAGRAM FIELDS
      diagramData: data['diagramData'],
      diagramMimeType: data['diagramMimeType'],
      diagramPrompt: data['diagramPrompt'],
      diagramGenerated: data['diagramGenerated'],
      // FSRS 5.0 FIELDS
      stability: (data['stability'] as num?)?.toDouble(),
      fsrsDifficulty: (data['fsrsDifficulty'] as num?)?.toDouble(),
      retrievability: (data['retrievability'] as num?)?.toDouble(),
      lapses: data['lapses'] as int?,
      fsrsState: data['fsrsState'] as int?,
      isLeech: data['isLeech'] as bool?,
      isSuspended: data['isSuspended'] as bool? ?? false,
      isBuried: data['isBuried'] as bool? ?? false,
      // ADVANCED CARD TYPES
      cardType: data['cardType'] as String? ?? 'basic',
      clozeText: data['clozeText'] as String?,
      occlusionRegions: data['occlusionRegions'] != null
          ? List<Map<String, dynamic>>.from(data['occlusionRegions'])
          : null,
      audioUrl: data['audioUrl'] as String?,
      imageUrl: data['imageUrl'] as String?,
      latexContent: data['latexContent'] as String?,
    );
  }
  final String id;
  final String userId;
  final String subjectId;
  final String documentId;
  final String deckId;
  final String? courseId; // Link to course for course-scoped filtering

  // DEPRECATED: Use displayFront/displayBack getters or concept/conceptNotes
  final String front;
  final String back;
  final String? hint;
  final String topic;
  final List<String> tags;
  final int difficulty; // 1-5
  final DateTime createdAt;
  final DateTime nextReviewDate;
  final int reviewCount;
  final double easeFactor; // SRS algorithm
  final CardRating? lastRating;

  // SM-2 Algorithm fields
  final int interval;
  final int repetition;
  final int totalReviews;
  final int correctReviews;
  final int consecutiveCorrect;
  final DateTime? lastReviewedAt;

  // PRIMARY FIELDS for concept-test flashcards (LEARN-THEN-TEST model)
  final String type; // 'concept_test' (default) or 'basic' (deprecated)
  final String? concept; // Concept name/title (shown on front header)
  final String?
      conceptNotes; // Detailed study material (shown on front) - Should be 8+ sentences
  final String?
      example; // Practical example (legacy - use examples array instead)
  final List<Map<String, dynamic>>?
      examples; // NEW: Array of structured examples with scenario/application/outcome
  final String? visualCue; // NEW: Mental image description for memory encoding
  final String? memoryHook; // NEW: Mnemonic, acronym, analogy for retention
  final String?
      question; // Test question (shown on back) - Should test higher-order thinking
  final List<String>? options; // Multiple choice options (4 options)
  final int? correctAnswer; // Index of correct option (0-3)
  final String?
      explanation; // Explanation of why the answer is correct - Should explain ALL options
  final String?
      bloomsLevel; // NEW: Bloom's taxonomy level (application|analysis|evaluation|synthesis)
  final int attempts; // Total answer attempts
  final int correctAttempts; // Number of correct attempts
  final bool? lastResult; // Last answer result (true=correct, false=incorrect)

  // DIAGRAM FIELDS - Imagen 3 generated diagrams
  final String? diagramData; // Base64 encoded image data
  final String? diagramMimeType; // e.g., 'image/png'
  final String? diagramPrompt; // Original prompt used to generate diagram
  final bool? diagramGenerated; // Whether diagram was successfully generated

  // ============================================================================
  // FSRS 5.0 ALGORITHM FIELDS (A+ Spaced Repetition)
  // ============================================================================
  final double? stability; // Memory stability in days (FSRS)
  final double? fsrsDifficulty; // Card difficulty 1-10 (FSRS)
  final double? retrievability; // Probability of recall 0-1 (FSRS)
  final int? lapses; // Times forgotten (FSRS)
  final int? fsrsState; // 0=new, 1=learning, 2=review, 3=relearning
  final bool? isLeech; // Card repeatedly forgotten (8+ lapses)
  final bool? isSuspended; // Card suspended from reviews
  final bool? isBuried; // Card temporarily buried

  // ============================================================================
  // ADVANCED FLASHCARD TYPES (A+ Feature)
  // ============================================================================
  final String? cardType; // 'basic', 'cloze', 'image_occlusion', 'audio'
  final String? clozeText; // Text with {{cloze}} deletions
  final List<Map<String, dynamic>>? occlusionRegions; // Image occlusion regions
  final String? audioUrl; // Audio for audio cards
  final String? imageUrl; // Image for image cards
  final String? latexContent; // LaTeX formatted content

  // ============================================================================
  // HELPER GETTERS FOR UNIFIED ACCESS
  // ============================================================================

  /// Get the display content for the FRONT of the card
  /// For concept-test: returns conceptNotes (study material)
  /// For basic (legacy): returns front
  String get displayFront => conceptNotes?.isNotEmpty == true
      ? conceptNotes!
      : (front.isNotEmpty ? front : concept ?? '');

  /// Alias for displayFront - used in widgets for LEARNING PHASE
  String get displayContent => displayFront;

  /// Get the display content for the BACK of the card
  /// For concept-test: returns question
  /// For basic (legacy): returns back
  String get displayBack => question?.isNotEmpty == true ? question! : back;

  /// Alias for displayBack - used in widgets for TESTING PHASE
  String get testContent => displayBack;

  /// Get the title/header for the card
  /// For concept-test: returns concept
  /// For basic (legacy): returns topic
  String get displayTitle => concept?.isNotEmpty == true ? concept! : topic;

  /// Check if this is a concept-test flashcard
  bool get isConceptTest =>
      type == 'concept_test' &&
      conceptNotes != null &&
      question != null &&
      options != null;

  /// Get answer text (for display after answering)
  String get answerText {
    if (isConceptTest && options != null && correctAnswer != null) {
      return options![correctAnswer!];
    }
    return back;
  }

  /// Get all options for multiple choice (returns empty list if not concept-test)
  List<String> get displayOptions => options ?? [];

  /// Check if answer is correct (for concept-test cards)
  bool isAnswerCorrect(int selectedIndex) => selectedIndex == correctAnswer;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subjectId': subjectId,
      'documentId': documentId,
      'deckId': deckId,
      'courseId': courseId, // Include courseId for course-scoped queries
      'front': front,
      'back': back,
      'hint': hint,
      'topic': topic,
      'tags': tags,
      'difficulty': difficulty,
      'createdAt': Timestamp.fromDate(createdAt),
      'nextReviewDate': Timestamp.fromDate(nextReviewDate),
      'reviewCount': reviewCount,
      'easeFactor': easeFactor,
      'lastRating': lastRating?.toString().split('.').last,
      'interval': interval,
      'repetition': repetition,
      'totalReviews': totalReviews,
      'correctReviews': correctReviews,
      'consecutiveCorrect': consecutiveCorrect,
      'lastReviewedAt':
          lastReviewedAt != null ? Timestamp.fromDate(lastReviewedAt!) : null,
      // NEW FIELDS
      'type': type,
      'concept': concept,
      'conceptNotes': conceptNotes,
      'example': example,
      'examples': examples,
      'visualCue': visualCue,
      'memoryHook': memoryHook,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'bloomsLevel': bloomsLevel,
      'attempts': attempts,
      'correctAttempts': correctAttempts,
      'lastResult': lastResult,
      // DIAGRAM FIELDS
      'diagramData': diagramData,
      'diagramMimeType': diagramMimeType,
      'diagramPrompt': diagramPrompt,
      'diagramGenerated': diagramGenerated,
      // FSRS 5.0 FIELDS
      'stability': stability,
      'fsrsDifficulty': fsrsDifficulty,
      'retrievability': retrievability,
      'lapses': lapses,
      'fsrsState': fsrsState,
      'state': fsrsState, // Alias for compatibility
      'isLeech': isLeech,
      'isSuspended': isSuspended,
      'isBuried': isBuried,
      // ADVANCED CARD TYPES
      'cardType': cardType,
      'clozeText': clozeText,
      'occlusionRegions': occlusionRegions,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
      'latexContent': latexContent,
    };
  }

  Flashcard copyWith({
    String? id,
    String? userId,
    String? subjectId,
    String? documentId,
    String? deckId,
    String? courseId, // Add courseId parameter
    String? front,
    String? back,
    String? hint,
    String? topic,
    List<String>? tags,
    int? difficulty,
    DateTime? createdAt,
    DateTime? nextReviewDate,
    int? reviewCount,
    double? easeFactor,
    CardRating? lastRating,
    int? interval,
    int? repetition,
    int? totalReviews,
    int? correctReviews,
    int? consecutiveCorrect,
    DateTime? lastReviewedAt,
    // NEW FIELDS
    String? type,
    String? concept,
    String? conceptNotes,
    String? example,
    List<Map<String, dynamic>>? examples,
    String? visualCue,
    String? memoryHook,
    String? question,
    List<String>? options,
    int? correctAnswer,
    String? explanation,
    String? bloomsLevel,
    int? attempts,
    int? correctAttempts,
    bool? lastResult,
    // DIAGRAM FIELDS
    String? diagramData,
    String? diagramMimeType,
    String? diagramPrompt,
    bool? diagramGenerated,
    // FSRS 5.0 FIELDS
    double? stability,
    double? fsrsDifficulty,
    double? retrievability,
    int? lapses,
    int? fsrsState,
    bool? isLeech,
    bool? isSuspended,
    bool? isBuried,
    // ADVANCED CARD TYPES
    String? cardType,
    String? clozeText,
    List<Map<String, dynamic>>? occlusionRegions,
    String? audioUrl,
    String? imageUrl,
    String? latexContent,
  }) {
    return Flashcard(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      documentId: documentId ?? this.documentId,
      deckId: deckId ?? this.deckId,
      courseId: courseId ?? this.courseId, // Include courseId in copy
      front: front ?? this.front,
      back: back ?? this.back,
      hint: hint ?? this.hint,
      topic: topic ?? this.topic,
      tags: tags ?? this.tags,
      difficulty: difficulty ?? this.difficulty,
      createdAt: createdAt ?? this.createdAt,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      reviewCount: reviewCount ?? this.reviewCount,
      easeFactor: easeFactor ?? this.easeFactor,
      lastRating: lastRating ?? this.lastRating,
      interval: interval ?? this.interval,
      repetition: repetition ?? this.repetition,
      totalReviews: totalReviews ?? this.totalReviews,
      correctReviews: correctReviews ?? this.correctReviews,
      consecutiveCorrect: consecutiveCorrect ?? this.consecutiveCorrect,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      // NEW FIELDS
      type: type ?? this.type,
      concept: concept ?? this.concept,
      conceptNotes: conceptNotes ?? this.conceptNotes,
      example: example ?? this.example,
      examples: examples ?? this.examples,
      visualCue: visualCue ?? this.visualCue,
      memoryHook: memoryHook ?? this.memoryHook,
      question: question ?? this.question,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation: explanation ?? this.explanation,
      bloomsLevel: bloomsLevel ?? this.bloomsLevel,
      attempts: attempts ?? this.attempts,
      correctAttempts: correctAttempts ?? this.correctAttempts,
      lastResult: lastResult ?? this.lastResult,
      // DIAGRAM FIELDS
      diagramData: diagramData ?? this.diagramData,
      diagramMimeType: diagramMimeType ?? this.diagramMimeType,
      diagramPrompt: diagramPrompt ?? this.diagramPrompt,
      diagramGenerated: diagramGenerated ?? this.diagramGenerated,
      // FSRS 5.0 FIELDS
      stability: stability ?? this.stability,
      fsrsDifficulty: fsrsDifficulty ?? this.fsrsDifficulty,
      retrievability: retrievability ?? this.retrievability,
      lapses: lapses ?? this.lapses,
      fsrsState: fsrsState ?? this.fsrsState,
      isLeech: isLeech ?? this.isLeech,
      isSuspended: isSuspended ?? this.isSuspended,
      isBuried: isBuried ?? this.isBuried,
      // ADVANCED CARD TYPES
      cardType: cardType ?? this.cardType,
      clozeText: clozeText ?? this.clozeText,
      occlusionRegions: occlusionRegions ?? this.occlusionRegions,
      audioUrl: audioUrl ?? this.audioUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      latexContent: latexContent ?? this.latexContent,
    );
  }

  /// Calculate next review date based on rating using SM-2 algorithm
  ///
  /// This uses the unified SM-2 algorithm with the following quality mappings:
  /// - again: quality 0 (complete failure, reset interval)
  /// - hard: quality 2 (correct with difficulty)
  /// - good: quality 4 (correct with hesitation)
  /// - easy: quality 5 (perfect response)
  ///
  /// The SM-2 formula updates easeFactor as:
  /// EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02))
  ///
  /// Interval progression:
  /// - First correct: 1 day
  /// - Second correct: 6 days
  /// - Subsequent: interval * easeFactor
  /// - On failure: reset to 1 day
  Flashcard updateWithRating(CardRating rating) {
    final int quality = cardRatingToQuality(rating);

    // Calculate new SM-2 parameters
    double newEaseFactor = easeFactor;
    int newInterval;
    int newRepetition;

    if (quality >= 3) {
      // Correct response - progress forward
      if (repetition == 0) {
        newInterval = 1; // First correct: 1 day
      } else if (repetition == 1) {
        newInterval = 6; // Second correct: 6 days
      } else {
        // Subsequent: interval * easeFactor
        newInterval = (interval * easeFactor).round();
      }
      newRepetition = repetition + 1;
    } else {
      // Incorrect response - reset
      newInterval = 1;
      newRepetition = 0;
    }

    // Update ease factor using SM-2 formula
    newEaseFactor =
        easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));

    // Clamp ease factor between 1.3 and 2.5
    newEaseFactor = newEaseFactor.clamp(1.3, 2.5);

    // Calculate next review date
    final newNextReviewDate = DateTime.now().add(Duration(days: newInterval));

    // Calculate updated statistics
    final isCorrect = rating == CardRating.good || rating == CardRating.easy;
    final newTotalReviews = totalReviews + 1;
    final newCorrectReviews = correctReviews + (isCorrect ? 1 : 0);
    final newConsecutiveCorrect = isCorrect ? consecutiveCorrect + 1 : 0;

    return copyWith(
      nextReviewDate: newNextReviewDate,
      easeFactor: newEaseFactor,
      interval: newInterval,
      repetition: newRepetition,
      reviewCount: reviewCount + 1,
      totalReviews: newTotalReviews,
      correctReviews: newCorrectReviews,
      consecutiveCorrect: newConsecutiveCorrect,
      lastRating: rating,
      lastReviewedAt: DateTime.now(),
    );
  }

  /// Calculate mastery level for this flashcard (0.0 - 1.0)
  ///
  /// Based on repetitions, ease factor, and review accuracy
  double get mastery {
    // Repetition contributes 40% (caps at 10 successful reps)
    final repetitionScore = (repetition / 10).clamp(0.0, 0.4);

    // Ease factor contributes 30% (higher EF = better mastery)
    final easeScore = ((easeFactor - 1.3) / 1.2).clamp(0.0, 0.3);

    // Accuracy contributes 30%
    final accuracy = totalReviews > 0 ? correctReviews / totalReviews : 0.0;
    final accuracyScore = accuracy * 0.3;

    return (repetitionScore + easeScore + accuracyScore).clamp(0.0, 1.0);
  }

  /// Check if this card is a weak spot (struggling card)
  bool get isWeakSpot => easeFactor < 1.8 || consecutiveCorrect == 0;

  /// Check if this card is due for review
  bool get isDueForReview => DateTime.now().isAfter(nextReviewDate);
}

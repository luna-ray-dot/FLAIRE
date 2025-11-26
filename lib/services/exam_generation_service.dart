import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'gemini_service.dart';
import 'web_search_service.dart';
import 'cache_service.dart';
import 'user_preferences_service.dart';

/// Service for generating weekly exams based on studied material
///
/// Automatically generates comprehensive exams from:
/// - Completed study sessions
/// - Timetable lessons
/// - Weak spots for focused testing
/// - Diagrams and visual aids for better understanding (with user preferences)
/// - Internet-sourced content for real-world context
class ExamGenerationService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;
  final GeminiService _geminiService;
  final WebSearchService _webSearchService;
  final CacheService _cacheService;
  final UserPreferencesService _preferencesService;

  ExamGenerationService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
    GeminiService? geminiService,
    WebSearchService? webSearchService,
    CacheService? cacheService,
    UserPreferencesService? preferencesService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService,
        _geminiService = geminiService ?? GeminiService(),
        _webSearchService = webSearchService ?? WebSearchService(),
        _cacheService = cacheService ?? CacheService(),
        _preferencesService = preferencesService ?? UserPreferencesService();

  /// Generate weekly exam for a user
  ///
  /// Creates exam based on past week's studied material
  /// Scheduled to run every Sunday at 11:59 PM via Cloud Function
  Future<Map<String, dynamic>> generateWeeklyExam({
    required String userId,
  }) async {
    try {
      Logger.info('Generating weekly exam for user: $userId');

      // Step 1: Get studied material from past week
      final studiedMaterial = await _getWeeklyStudiedMaterial(userId);

      if (studiedMaterial.isEmpty) {
        Logger.warning('No studied material found for user $userId');
        return {
          'success': false,
          'error': 'No studied material available for exam generation',
        };
      }

      // Step 2: Get weak spots for focused testing
      final weakSpots = await _getWeakSpots(userId);

      // Step 3: Use Claude to generate exam questions
      final examQuestions = await _generateExamQuestions(
        studiedMaterial: studiedMaterial,
        weakSpots: weakSpots,
        userId: userId,
      );

      // Step 4: Create exam document
      final examId = 'exam_${DateTime.now().millisecondsSinceEpoch}';
      final examDate = DateTime.now();
      final releaseTime = DateTime(
        examDate.year,
        examDate.month,
        examDate.day,
        23,
        59,
        59,
      );

      final examData = {
        'examId': examId,
        'userId': userId,
        'type': 'weekly_auto_generated',
        'title': 'Weekly Review Exam - Week ${_getWeekNumber(examDate)}',
        'description':
            'Comprehensive exam covering this week\'s studied material',
        'generatedAt': FieldValue.serverTimestamp(),
        'scheduledFor': Timestamp.fromDate(examDate),
        'resultsReleaseTime': Timestamp.fromDate(releaseTime),
        'durationMinutes': 60,
        'totalQuestions': examQuestions.length,
        'questions': examQuestions,
        'status': 'scheduled', // scheduled, active, completed
        'proctored': true,
        'passingScore': 70,
        'subjects': _extractSubjects(studiedMaterial),
        'topics': _extractTopics(studiedMaterial),
        'weakSpotsIncluded': weakSpots.isNotEmpty,
      };

      await _firestore.collection('exams').doc(examId).set(examData);

      Logger.info(
          'Generated exam $examId with ${examQuestions.length} questions');

      return {
        'success': true,
        'examId': examId,
        'totalQuestions': examQuestions.length,
        'scheduledFor': examDate,
        'resultsReleaseTime': releaseTime,
      };
    } catch (e, stackTrace) {
      Logger.error('Error generating weekly exam: $e\n$stackTrace');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Get studied material from past week
  Future<List<Map<String, dynamic>>> _getWeeklyStudiedMaterial(
    String userId,
  ) async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('status', isEqualTo: 'completed')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      final studiedMaterial = <Map<String, dynamic>>[];

      for (final doc in sessionsSnapshot.docs) {
        final data = doc.data();
        studiedMaterial.add({
          'subject': data['subject'],
          'topic': data['topic'],
          'lessonId': data['lessonId'],
          'questions': data['questions'] ?? [],
          'avgQuality': data['avgQuality'] ?? 3,
        });
      }

      return studiedMaterial;
    } catch (e) {
      Logger.error('Error getting weekly studied material: $e');
      return [];
    }
  }

  /// Get weak spots for focused testing
  Future<List<Map<String, dynamic>>> _getWeakSpots(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('weakSpot', isEqualTo: true)
          .limit(10)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting weak spots: $e');
      return [];
    }
  }

  /// Generate exam questions using Claude AI
  Future<List<Map<String, dynamic>>> _generateExamQuestions({
    required List<Map<String, dynamic>> studiedMaterial,
    required List<Map<String, dynamic>> weakSpots,
    required String userId,
  }) async {
    try {
      final materialSummary = studiedMaterial
          .map((m) => {
                'subject': m['subject'],
                'topic': m['topic'],
                'avgQuality': m['avgQuality'],
              })
          .toList();

      final weakSpotTopics = weakSpots.map((w) => w['lessonId']).toList();

      // Enrich content with internet research for real-world context
      final enrichedContent =
          await _enrichContentWithWebSearch(materialSummary);

      // Detect if programming or math topics are present
      final hasProgrammingTopics = _includesProgrammingTopics(materialSummary);
      final hasMathTopics = _includesMathTopics(materialSummary);

      final prompt = """
Generate a comprehensive 20-question exam based on this week's studied material.

Studied Material (Past Week):
${_formatStudiedMaterial(materialSummary)}

${enrichedContent.isNotEmpty ? 'Real-world Context (from web search):\n$enrichedContent\n' : ''}

Weak Spots (Focus Areas):
${weakSpotTopics.join(', ')}

Generate 20 exam questions with the following distribution:
- 6 Multiple Choice (30%)
- 2 True/False (10%)
- 3 Fill-in-Blank (15%)
- 4 Short Answer (20%)
- 2 Essay (10%)
${hasProgrammingTopics ? '- 1 Code (5%)' : ''}
${hasMathTopics ? '- 1 Math (5%)' : ''}
- 1 Matching (5%)

${!hasProgrammingTopics && !hasMathTopics ? 'Note: Adjust distribution to fill 20 questions if code/math not applicable.' : ''}

**CRITICAL: AUTOMATIC DIAGRAM GENERATION (NO USER CONTROL)**
- EXACTLY 30% of questions (6 out of 20) MUST include "diagramPrompt" field
- System automatically generates diagrams - users have NO control over this
- Diagrams are generated during exam creation, not on-demand
- Diagram prompts must be detailed and suitable for Gemini Imagen 3
- Focus on: process flows, labeled structures, comparisons, timelines, concept maps
- Examples: "Educational diagram showing photosynthesis with labeled chloroplast, light reactions in thylakoids, Calvin cycle in stroma, arrows showing CO2 and O2 flow"

Requirements:
1. 60% of questions should cover weak spots (if available)
2. Questions should test understanding, not just memorization
3. Mix difficulty levels: 40% easy, 40% medium, 20% hard
4. Cover all subjects proportionally
5. Include detailed explanations for each answer
6. **MANDATORY: Add "diagramPrompt" to EXACTLY 6 questions (30%) for automatic visual generation**
7. Use real-world context from web search results where applicable

Question Type Specifications:

MULTIPLE CHOICE:
- Provide 4 options (A, B, C, D)
- Only one correct answer
- Include plausible distractors
- 5 points each

TRUE/FALSE:
- Clear statements that are definitively true or false
- Include explanation why statement is true/false
- 3 points each

FILL-IN-BLANK:
- Use _____ to indicate blank
- Accept synonyms/equivalent answers
- 3 points each

SHORT ANSWER:
- Requires 2-4 sentence response
- Include sample answer and rubric
- 5 points each

ESSAY:
- Requires 150-300 word response
- Include: rubric (string), minWords (int), maxWords (int), keyPoints (list of strings)
- Rubric should list evaluation criteria
- keyPoints should list 3-5 concepts that must be addressed
- 15 points each

CODE (if programming topics present):
- Include: programmingLanguage (string), starterCode (string), testCases (list of maps)
- Each testCase: {"input": "...", "expectedOutput": "...", "description": "..."}
- Provide 3-5 test cases
- Must be executable and testable
- 10 points each

MATH (if math topics present):
- Include: latexFormula (string), requiresWorkShown (bool), acceptableFormats (list), partialCreditRubric (string)
- latexFormula: LaTeX representation of problem
- acceptableFormats: ["decimal", "fraction", "percentage", "scientific"]
- partialCreditRubric: "Correct setup: 40%, Correct process: 30%, Correct answer: 30%"
- 10 points each

MATCHING:
- Include: matchingPairs (list of maps), matchingOptions (map with left/right lists)
- matchingPairs: [{"left": "Term1", "right": "Definition1"}, ...]
- matchingOptions: {"left": ["Term1", "Term2", ...], "right": ["Def1", "Def2", ...]}
- Provide 5 pairs with 1-2 extra distractors on right side
- 5 points total (1 point per correct match)

Return ONLY valid JSON (no markdown):
{
  "questions": [
    {
      "type": "multiple_choice",
      "subject": "Biology",
      "topic": "Cell Structure",
      "difficulty": "medium",
      "question": "What organelle is responsible for cellular respiration?",
      "options": ["A) Nucleus", "B) Mitochondria", "C) Ribosome", "D) Golgi Apparatus"],
      "correctAnswer": "B",
      "explanation": "Mitochondria are responsible for producing ATP through cellular respiration.",
      "points": 5,
      "weakSpotFocus": true
    },
    {
      "type": "true_false",
      "subject": "Biology",
      "topic": "Cell Structure",
      "difficulty": "easy",
      "question": "Chloroplasts are found in animal cells.",
      "correctAnswer": "false",
      "explanation": "Chloroplasts are only found in plant cells and some protists, not in animal cells.",
      "points": 3,
      "weakSpotFocus": false
    },
    {
      "type": "fill_in_blank",
      "subject": "Chemistry",
      "topic": "Atomic Structure",
      "difficulty": "easy",
      "question": "The _____ contains protons and neutrons.",
      "correctAnswer": "nucleus",
      "explanation": "The nucleus is the central part of an atom containing protons and neutrons.",
      "points": 3,
      "weakSpotFocus": false
    },
    {
      "type": "short_answer",
      "subject": "Physics",
      "topic": "Newton's Laws",
      "difficulty": "medium",
      "question": "Explain Newton's Second Law and provide an example.",
      "sampleAnswer": "Newton's Second Law states that F=ma (force equals mass times acceleration). For example, pushing a shopping cart - the heavier it is, the more force needed to accelerate it.",
      "rubric": "Must mention: force, mass, acceleration, relationship (F=ma), realistic example",
      "points": 5,
      "weakSpotFocus": false
    },
    {
      "type": "essay",
      "subject": "Biology",
      "topic": "Photosynthesis",
      "difficulty": "hard",
      "question": "Discuss the process of photosynthesis and its importance to life on Earth.",
      "rubric": "Content accuracy (40%), Use of scientific terminology (20%), Structure and organization (20%), Grammar and clarity (20%)",
      "minWords": 150,
      "maxWords": 300,
      "keyPoints": [
        "Light-dependent reactions in thylakoids",
        "Calvin cycle in stroma",
        "Production of glucose and oxygen",
        "Importance for food chains and oxygen supply",
        "Role in carbon cycle"
      ],
      "points": 15,
      "weakSpotFocus": true
    },
    {
      "type": "code",
      "subject": "Computer Science",
      "topic": "Python Functions",
      "difficulty": "medium",
      "question": "Write a function that calculates the factorial of a number.",
      "programmingLanguage": "python",
      "starterCode": "def factorial(n):\\n    # Write your code here\\n    pass",
      "testCases": [
        {"input": "5", "expectedOutput": "120", "description": "factorial(5) should return 120"},
        {"input": "0", "expectedOutput": "1", "description": "factorial(0) should return 1"},
        {"input": "1", "expectedOutput": "1", "description": "factorial(1) should return 1"},
        {"input": "10", "expectedOutput": "3628800", "description": "factorial(10) should return 3628800"}
      ],
      "points": 10,
      "weakSpotFocus": false
    },
    {
      "type": "math",
      "subject": "Mathematics",
      "topic": "Quadratic Equations",
      "difficulty": "hard",
      "question": "Solve for x: 2x² + 5x - 3 = 0",
      "latexFormula": "2x^2 + 5x - 3 = 0",
      "requiresWorkShown": true,
      "acceptableFormats": ["decimal", "fraction"],
      "partialCreditRubric": "Correct formula identification (30%), Correct substitution (20%), Accurate calculation (30%), Proper form (20%)",
      "correctAnswer": "x = 0.5 or x = -3",
      "explanation": "Using the quadratic formula: x = [-5 ± √(25 + 24)] / 4 = [-5 ± 7] / 4",
      "points": 10,
      "weakSpotFocus": false
    },
    {
      "type": "matching",
      "subject": "Biology",
      "topic": "Cell Organelles",
      "difficulty": "medium",
      "question": "Match each organelle with its primary function.",
      "matchingPairs": [
        {"left": "Mitochondria", "right": "Energy production"},
        {"left": "Ribosome", "right": "Protein synthesis"},
        {"left": "Nucleus", "right": "Genetic information storage"},
        {"left": "Golgi Apparatus", "right": "Protein packaging"},
        {"left": "Lysosome", "right": "Waste digestion"}
      ],
      "matchingOptions": {
        "left": ["Mitochondria", "Ribosome", "Nucleus", "Golgi Apparatus", "Lysosome"],
        "right": ["Energy production", "Protein synthesis", "Genetic information storage", "Protein packaging", "Waste digestion", "Photosynthesis", "Cell division"]
      },
      "points": 5,
      "weakSpotFocus": false
    }
  ]
}
""";

      final response = await _claudeService.chat(
        prompt,
        temperature: 0.5, // Balanced creativity and consistency
        maxTokens: 4096,
      );

      final result = _parseJson(response);
      final questions = result['questions'] as List;
      final questionsList =
          questions.map((q) => q as Map<String, dynamic>).toList();

      // AUTOMATIC DIAGRAM GENERATION - Process all questions with diagramPrompt
      await _autoGenerateDiagramsForQuestions(questionsList);

      return questionsList;
    } catch (e) {
      Logger.error('Error generating exam questions: $e');
      // Return fallback questions
      return _generateFallbackQuestions(studiedMaterial);
    }
  }

  /// Format studied material for prompt
  String _formatStudiedMaterial(List<Map<String, dynamic>> material) {
    return material.map((m) {
      return '- ${m['subject']}: ${m['topic']} (Performance: ${m['avgQuality']}/5)';
    }).join('\n');
  }

  /// Parse JSON response
  Map<String, dynamic> _parseJson(String jsonString) {
    try {
      return json.decode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      Logger.error('JSON parse error: $e');
      throw FormatException('Invalid JSON response from Claude');
    }
  }

  /// Check if studied material includes programming topics
  bool _includesProgrammingTopics(List<Map<String, dynamic>> material) {
    final programmingKeywords = [
      'programming',
      'coding',
      'python',
      'java',
      'javascript',
      'c++',
      'algorithm',
      'data structure',
      'software',
      'computer science',
      'cs',
      'code',
    ];

    for (final item in material) {
      final subject = (item['subject'] as String).toLowerCase();
      final topic = (item['topic'] as String).toLowerCase();

      for (final keyword in programmingKeywords) {
        if (subject.contains(keyword) || topic.contains(keyword)) {
          return true;
        }
      }
    }

    return false;
  }

  /// Check if studied material includes math topics
  bool _includesMathTopics(List<Map<String, dynamic>> material) {
    final mathKeywords = [
      'math',
      'calculus',
      'algebra',
      'geometry',
      'trigonometry',
      'statistics',
      'probability',
      'equation',
      'formula',
      'theorem',
    ];

    for (final item in material) {
      final subject = (item['subject'] as String).toLowerCase();
      final topic = (item['topic'] as String).toLowerCase();

      for (final keyword in mathKeywords) {
        if (subject.contains(keyword) || topic.contains(keyword)) {
          return true;
        }
      }
    }

    return false;
  }

  /// Generate fallback questions if AI fails
  List<Map<String, dynamic>> _generateFallbackQuestions(
    List<Map<String, dynamic>> studiedMaterial,
  ) {
    final questions = <Map<String, dynamic>>[];
    final hasProgramming = _includesProgrammingTopics(studiedMaterial);
    final hasMath = _includesMathTopics(studiedMaterial);

    // Question type distribution for 20 questions
    final types = [
      ...List.filled(6, 'multiple_choice'),
      ...List.filled(2, 'true_false'),
      ...List.filled(3, 'fill_in_blank'),
      ...List.filled(4, 'short_answer'),
      ...List.filled(2, 'essay'),
      if (hasProgramming) 'code',
      if (hasMath) 'math',
      'matching',
    ];

    // Ensure we have exactly 20 questions
    while (types.length < 20) {
      types.add('multiple_choice');
    }
    if (types.length > 20) {
      types.removeRange(20, types.length);
    }

    for (int i = 0; i < types.length && i < studiedMaterial.length; i++) {
      final material = studiedMaterial[i % studiedMaterial.length];
      final type = types[i];

      final baseQuestion = {
        'type': type,
        'subject': material['subject'],
        'topic': material['topic'],
        'difficulty': 'medium',
        'question': 'Review question for ${material['topic']}',
        'weakSpotFocus': false,
      };

      // Add type-specific fields
      switch (type) {
        case 'multiple_choice':
          questions.add({
            ...baseQuestion,
            'options': [
              'A) Option 1',
              'B) Option 2',
              'C) Option 3',
              'D) Option 4'
            ],
            'correctAnswer': 'A',
            'explanation': 'Fallback explanation',
            'points': 5,
          });
          break;
        case 'true_false':
          questions.add({
            ...baseQuestion,
            'correctAnswer': 'true',
            'explanation': 'Fallback explanation',
            'points': 3,
          });
          break;
        case 'fill_in_blank':
          questions.add({
            ...baseQuestion,
            'correctAnswer': 'answer',
            'explanation': 'Fallback explanation',
            'points': 3,
          });
          break;
        case 'short_answer':
          questions.add({
            ...baseQuestion,
            'sampleAnswer': 'Sample answer',
            'rubric': 'General understanding',
            'points': 5,
          });
          break;
        case 'essay':
          questions.add({
            ...baseQuestion,
            'rubric': 'Content (50%), Structure (25%), Grammar (25%)',
            'minWords': 150,
            'maxWords': 300,
            'keyPoints': ['Key point 1', 'Key point 2', 'Key point 3'],
            'points': 15,
          });
          break;
        case 'code':
          questions.add({
            ...baseQuestion,
            'programmingLanguage': 'python',
            'starterCode': '# Write your code here',
            'testCases': [
              {
                'input': 'test',
                'expectedOutput': 'result',
                'description': 'Test case'
              }
            ],
            'points': 10,
          });
          break;
        case 'math':
          questions.add({
            ...baseQuestion,
            'latexFormula': 'x + 1 = 2',
            'requiresWorkShown': true,
            'acceptableFormats': ['decimal', 'fraction'],
            'partialCreditRubric': 'Setup (40%), Process (30%), Answer (30%)',
            'correctAnswer': 'x = 1',
            'explanation': 'Fallback explanation',
            'points': 10,
          });
          break;
        case 'matching':
          questions.add({
            ...baseQuestion,
            'matchingPairs': [
              {'left': 'Item 1', 'right': 'Match 1'},
              {'left': 'Item 2', 'right': 'Match 2'},
            ],
            'matchingOptions': {
              'left': ['Item 1', 'Item 2'],
              'right': ['Match 1', 'Match 2'],
            },
            'points': 5,
          });
          break;
      }
    }

    return questions;
  }

  /// Extract unique subjects from studied material
  List<String> _extractSubjects(List<Map<String, dynamic>> material) {
    return material.map((m) => m['subject'] as String).toSet().toList();
  }

  /// Extract unique topics from studied material
  List<String> _extractTopics(List<Map<String, dynamic>> material) {
    return material.map((m) => m['topic'] as String).toSet().toList();
  }

  /// Get week number of year
  int _getWeekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysSinceFirstDay = date.difference(firstDayOfYear).inDays;
    return (daysSinceFirstDay / 7).ceil();
  }

  /// Enrich content with web search results for real-world context
  Future<String> _enrichContentWithWebSearch(
    List<Map<String, dynamic>> materialSummary,
  ) async {
    try {
      final buffer = StringBuffer();

      // Search for top 3 topics
      for (var i = 0; i < materialSummary.length.clamp(0, 3); i++) {
        final material = materialSummary[i];
        final topic = material['topic'] as String;
        final subject = material['subject'] as String;

        final searchQuery = '$subject: $topic current applications';
        final result = await _webSearchService.search(searchQuery);

        if (result.answer.isNotEmpty &&
            !result.answer.contains('No results found')) {
          buffer.writeln('[$topic]: ${result.answer}');
          buffer.writeln();
        }
      }

      return buffer.toString();
    } catch (e) {
      Logger.error('Error enriching content with web search: $e');
      return '';
    }
  }

  /// Automatically generate diagrams for questions during exam creation
  /// This runs in the background and adds diagram URLs to questions
  /// NOW WITH USER PREFERENCES SUPPORT (Enhancement #2)
  Future<void> _autoGenerateDiagramsForQuestions(
    List<Map<String, dynamic>> questions,
  ) async {
    try {
      Logger.info(
          'Starting automatic diagram generation for exam questions...');

      // Initialize cache if needed
      if (!_cacheService.isInitialized) {
        await _cacheService.initialize();
      }

      // Get user diagram preferences (Enhancement #2)
      final style = _preferencesService.diagramStyle;
      final complexity = _preferencesService.diagramComplexity;
      final colorScheme = _preferencesService.diagramColorScheme;
      final annotationDensity = _preferencesService.diagramAnnotationDensity;

      int diagramCount = 0;
      int cacheHits = 0;

      for (final question in questions) {
        // Check if question has diagramPrompt field
        if (question['diagramPrompt'] != null &&
            question['diagramPrompt'].toString().isNotEmpty) {
          try {
            final diagramPrompt = question['diagramPrompt'] as String;
            final subject = question['subject'] as String? ?? 'Unknown';
            final topic = question['topic'] as String? ?? 'Unknown';

            // TRY CACHE FIRST with style-aware retrieval (Enhancement #1 + #2)
            final cached = await _cacheService.getCachedDiagram(
              diagramPrompt,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
            );

            if (cached != null) {
              // Cache hit! Instant load, no API call
              question['diagramData'] = cached['base64'];
              question['diagramMimeType'] = cached['mimeType'] ?? 'image/png';
              question['diagramGenerated'] = true;
              question['fromCache'] = true;
              cacheHits++;
              diagramCount++;

              Logger.info(
                '✨ Cache HIT $cacheHits: Instant diagram for $topic (style: $style)',
              );
              continue;
            }

            // Cache miss - generate new diagram with user preferences
            Logger.info(
                'Cache miss: Generating new diagram for $topic (style: $style)');

            // Build style-aware prompt (Enhancement #2)
            final stylePrompt = _buildStyledDiagramPrompt(
              basePrompt: diagramPrompt,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
              context: 'exam question',
            );

            // Generate diagram using Gemini Imagen 3
            final result = await _geminiService.generateImage(
              prompt: stylePrompt,
              aspectRatio: ImageAspectRatio.landscape,
              numberOfImages: 1,
            );

            if (result.isSuccess && result.data!.images.isNotEmpty) {
              final base64Data = result.data!.images.first.base64Data;
              final mimeType = result.data!.images.first.mimeType;

              // Store the base64 diagram data directly in the question
              question['diagramData'] = base64Data;
              question['diagramMimeType'] = mimeType;
              question['diagramGenerated'] = true;
              question['fromCache'] = false;
              question['diagramStyle'] = style;
              diagramCount++;

              // CACHE FOR FUTURE USE with style metadata (Enhancement #1 + #2)
              await _cacheService.cacheDiagram(
                prompt: diagramPrompt,
                base64Data: base64Data,
                subject: subject,
                topic: topic,
                mimeType: mimeType,
                style: style,
                complexity: complexity,
                colorScheme: colorScheme,
                annotationDensity: annotationDensity,
              );

              Logger.info(
                'Generated and cached diagram $diagramCount for question: $topic (style: $style)',
              );
            } else {
              Logger.warning(
                'Failed to generate diagram for: ${question['topic'] ?? 'unknown'}',
              );
              question['diagramGenerated'] = false;
              question['fromCache'] = false;
            }
          } catch (e) {
            Logger.error('Error generating individual diagram: $e');
            question['diagramGenerated'] = false;
            question['fromCache'] = false;
          }
        }
      }

      final cacheHitRate = diagramCount > 0
          ? (cacheHits / diagramCount * 100).toStringAsFixed(1)
          : '0.0';

      Logger.info(
        'Automatic diagram generation complete: '
        '$diagramCount diagrams ($cacheHits from cache = $cacheHitRate% hit rate)',
      );
    } catch (e) {
      Logger.error('Error in automatic diagram generation: $e');
      // Don't throw - exam should still be created even if diagrams fail
    }
  }

  /// Build styled diagram prompt based on user preferences (Enhancement #2)
  String _buildStyledDiagramPrompt({
    required String basePrompt,
    required String style,
    required String complexity,
    required String colorScheme,
    required String annotationDensity,
    required String context,
  }) {
    final styleInstructions = _getStyleInstructions(style);
    final complexityInstructions = _getComplexityInstructions(complexity);
    final colorInstructions = _getColorSchemeInstructions(colorScheme);
    final annotationInstructions =
        _getAnnotationInstructions(annotationDensity);

    return 'Educational diagram for $context: $basePrompt. '
        '$styleInstructions $complexityInstructions '
        '$colorInstructions $annotationInstructions '
        'High quality, professional, suitable for examination materials.';
  }

  String _getStyleInstructions(String style) {
    switch (style) {
      case 'colorful':
        return 'Style: vibrant colors, engaging, visually appealing.';
      case 'minimal':
        return 'Style: minimalist, clean lines, simple shapes, uncluttered.';
      case 'detailed':
        return 'Style: highly detailed, comprehensive, thorough annotations.';
      case 'academic':
        return 'Style: academic, professional, textbook-quality, formal.';
      default:
        return 'Style: clean, professional.';
    }
  }

  String _getComplexityInstructions(String complexity) {
    switch (complexity) {
      case 'simple':
        return 'Complexity: simple, easy to understand, beginner-friendly.';
      case 'moderate':
        return 'Complexity: moderate detail, balanced for general understanding.';
      case 'advanced':
        return 'Complexity: advanced, comprehensive, expert-level detail.';
      default:
        return 'Complexity: moderate.';
    }
  }

  String _getColorSchemeInstructions(String colorScheme) {
    switch (colorScheme) {
      case 'standard':
        return 'Colors: standard palette, high contrast.';
      case 'dark':
        return 'Colors: dark mode friendly, muted tones, good contrast.';
      case 'light':
        return 'Colors: light mode, bright background, clear visibility.';
      case 'colorblind':
        return 'Colors: colorblind-friendly palette, patterns and textures for differentiation.';
      default:
        return 'Colors: high contrast, clear.';
    }
  }

  String _getAnnotationInstructions(String annotationDensity) {
    switch (annotationDensity) {
      case 'minimal':
        return 'Annotations: minimal labels, only essential information.';
      case 'standard':
        return 'Annotations: clear labels, key information highlighted.';
      case 'comprehensive':
        return 'Annotations: comprehensive labels, detailed explanations, all parts labeled.';
      default:
        return 'Annotations: clear labels.';
    }
  }
}

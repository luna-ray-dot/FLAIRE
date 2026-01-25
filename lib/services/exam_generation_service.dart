import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/weekly_schedule_config.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'ai/diagram_necessity_analyzer.dart';
import 'gemini_service.dart';
import 'web_search_service.dart';
import 'cache_service.dart';
import 'user_preferences_service.dart';
import 'diagram_type_service.dart';
import 'notifications/notification_service.dart';
import 'input_sanitization_service.dart';
import 'rate_limiting_service.dart';
import 'embedding_service.dart';
import '../config/environment_config.dart';

// Import ImageAspectRatio enum from gemini_service
export 'gemini_service.dart' show ImageAspectRatio;

/// Service for generating weekly exams based on studied material
///
/// Exams are automatically scheduled for SATURDAY (Exam Day):
/// - Monday-Friday: Study Days (no exams)
/// - Saturday: Exam Day (10:30 AM start, 90-minute sessions)
/// - Sunday: Rest Day (no activities)
///
/// Automatically generates comprehensive exams from:
/// - Completed study sessions
/// - Timetable lessons
/// - Weak spots for focused testing
/// - Diagrams and visual aids via Gemini Imagen 4
/// - Internet-sourced content for real-world context
/// - In-app and push notifications for exam scheduling
class ExamGenerationService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;
  final GeminiService _geminiService;
  final WebSearchService _webSearchService;
  final CacheService _cacheService;
  final UserPreferencesService _preferencesService;
  final DiagramTypeService _diagramTypeService;
  final NotificationService _notificationService;
  // ignore: unused_field - Reserved for future input sanitization on exam content
  final InputSanitizationService _sanitizer = InputSanitizationService();
  final RateLimitingService _rateLimiter = RateLimitingService();

  ExamGenerationService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
    GeminiService? geminiService,
    WebSearchService? webSearchService,
    CacheService? cacheService,
    UserPreferencesService? preferencesService,
    DiagramTypeService? diagramTypeService,
    NotificationService? notificationService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService,
        _geminiService = geminiService ?? GeminiService(),
        _webSearchService = webSearchService ?? WebSearchService(),
        _cacheService = cacheService ?? CacheService(),
        _preferencesService = preferencesService ?? UserPreferencesService(),
        _diagramTypeService = diagramTypeService ?? DiagramTypeService(),
        _notificationService = notificationService ?? NotificationService();

  /// Generate weekly exam for a user
  ///
  /// Creates exam based on past week's studied material
  /// Scheduled to run every Sunday at 11:59 PM via Cloud Function
  Future<Map<String, dynamic>> generateWeeklyExam({
    required String userId,
  }) async {
    try {
      // SECURITY: Rate limiting check - exam generation is expensive
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: userId,
        operationType: 'exam_generation',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Rate limit exceeded for exam generation. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }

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

      // Step 4: Create exam document - Schedule for NEXT SATURDAY
      final examId = 'exam_${DateTime.now().millisecondsSinceEpoch}';

      // Get next Saturday for exam scheduling (per WeeklyScheduleConfig)
      final nextSaturday = WeeklyScheduleConfig.getNextSaturday(DateTime.now());
      final examStartTime = DateTime(
        nextSaturday.year,
        nextSaturday.month,
        nextSaturday.day,
        WeeklyScheduleConfig.examStartHour,
        WeeklyScheduleConfig.examStartMinute,
      );
      final examEndTime = examStartTime.add(
        Duration(minutes: WeeklyScheduleConfig.examDurationMinutes),
      );

      final examData = {
        'examId': examId,
        'userId': userId,
        'type': 'saturday_weekly',
        'title': 'Weekly Review Exam - Week ${_getWeekNumber(nextSaturday)}',
        'description':
            'Comprehensive exam covering this week\'s studied material. Scheduled for Saturday.',
        'generatedAt': FieldValue.serverTimestamp(),
        'scheduledFor': Timestamp.fromDate(examStartTime),
        'startTime': Timestamp.fromDate(examStartTime),
        'endTime': Timestamp.fromDate(examEndTime),
        'durationMinutes': WeeklyScheduleConfig.examDurationMinutes,
        'totalQuestions': examQuestions.length,
        'questions': examQuestions,
        'status': 'scheduled', // scheduled, active, completed
        'proctored': true,
        'passingScore': 70,
        'subjects': _extractSubjects(studiedMaterial),
        'topics': _extractTopics(studiedMaterial),
        'weakSpotsIncluded': weakSpots.isNotEmpty,
        'dayType': 'exam', // Saturday = exam day
        'sessionNumber': 1, // First session of the day
      };

      await _firestore.collection('exams').doc(examId).set(examData);

      // Send in-app and push notifications
      await _sendExamNotifications(
        userId: userId,
        examId: examId,
        examTitle: 'Weekly Review Exam - Week ${_getWeekNumber(nextSaturday)}',
        examTime: examStartTime,
        courseName: 'All Subjects',
      );

      Logger.info(
          'Generated exam $examId with ${examQuestions.length} questions for Saturday ${nextSaturday.toIso8601String().split('T')[0]}');

      return {
        'success': true,
        'examId': examId,
        'totalQuestions': examQuestions.length,
        'scheduledFor': examStartTime,
        'examEndTime': examEndTime,
        'dayType': 'saturday_exam',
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

**NOTE: Diagram generation is handled INTELLIGENTLY by AI post-processing**
- Do NOT include "diagramPrompt" field in questions
- Our AI system will analyze each question and decide if a diagram is needed
- Diagrams are added only when they provide REAL educational value
- Focus on creating high-quality question content

Requirements:
1. 60% of questions should cover weak spots (if available)
2. Questions should test understanding, not just memorization
3. Mix difficulty levels: 40% easy, 40% medium, 20% hard
4. Cover all subjects proportionally
5. Include detailed explanations for each answer
6. Use real-world context from web search results where applicable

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

      // 🧠 INTELLIGENT DIAGRAM SELECTION - Use AI to decide which questions NEED diagrams
      // This replaces the hardcoded 30% approach with deep semantic understanding
      await _intelligentlySelectDiagramsForQuestions(questionsList);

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

  /// 🧠 INTELLIGENT DIAGRAM SELECTION - Uses AI to decide which questions TRULY need diagrams
  /// This replaces the hardcoded 30% approach with deep semantic understanding
  ///
  /// Uses 3-tier intelligence:
  /// 1. LLM Analysis (Claude) - Perfect understanding of question context
  /// 2. Embedding Analysis - Semantic similarity to visual concepts
  /// 3. Token-based Analysis - Fast heuristic fallback
  Future<void> _intelligentlySelectDiagramsForQuestions(
    List<Map<String, dynamic>> questions,
  ) async {
    Logger.info(
        '🧠 Starting INTELLIGENT diagram selection for ${questions.length} questions...');

    if (questions.isEmpty) return;

    // Prepare combined content for context
    final combinedContent = questions.map((q) {
      return '${q['question'] ?? ''} ${q['explanation'] ?? ''}';
    }).join('\n\n');

    // Get subject from first question for context
    final primarySubject = questions.first['subject'] as String? ?? 'General';

    try {
      List<DiagramNecessityResult> results;

      // 🧠 TRY FULL INTELLIGENCE MODE (LLM + Embeddings + Heuristics)
      if (EnvironmentConfig.openAIApiKey.isNotEmpty) {
        Logger.info(
            '🧠 Using FULL INTELLIGENCE mode (LLM + Embeddings + Heuristics)...');

        // Initialize embedding service if available
        EmbeddingService? embeddingService;
        if (EnvironmentConfig.geminiApiKey.isNotEmpty) {
          embeddingService = EmbeddingService();
          embeddingService.initialize(EnvironmentConfig.geminiApiKey);
        }

        results = await DiagramNecessityAnalyzer.analyzeWithFullIntelligence(
          documentText: combinedContent,
          flashcardsData: questions,
          subject: primarySubject,
          // STRICT POLICY: diagrams are extremely rare in generated exams.
          // Keep at ~1% (usually 0, occasionally 1) unless a question is truly visual.
          maxDiagrams: (questions.length * 0.01).ceil(),
          claudeService: _claudeService,
          embeddingService: embeddingService,
          minScore: 35.0,
          llmThreshold: 50.0,
        );
      }
      // FALLBACK TO EMBEDDING ANALYSIS
      else if (EnvironmentConfig.geminiApiKey.isNotEmpty) {
        Logger.info('📊 Using EMBEDDING intelligence mode...');

        final embeddingService = EmbeddingService();
        embeddingService.initialize(EnvironmentConfig.geminiApiKey);

        results = await DiagramNecessityAnalyzer.analyzeWithEmbeddings(
          documentText: combinedContent,
          flashcardsData: questions,
          subject: primarySubject,
          maxDiagrams: (questions.length * 0.01).ceil(),
          embeddingService: embeddingService,
        );
      }
      // FINAL FALLBACK TO TOKEN-BASED ANALYSIS
      else {
        Logger.info('🔍 Using TOKEN-BASED intelligence mode (fallback)...');

        results = DiagramNecessityAnalyzer.analyzeWithDocument(
          documentText: combinedContent,
          flashcardsData: questions,
          subject: primarySubject,
          maxDiagrams: (questions.length * 0.01).ceil(),
        );
      }

      // Apply results to questions
      int diagramsAdded = 0;

      for (final result in results) {
        if (result.shouldHaveDiagram && result.cardIndex < questions.length) {
          final question = questions[result.cardIndex];

          // Skip if already has diagram
          if (question['diagramPrompt'] != null &&
              question['diagramPrompt'].toString().isNotEmpty) {
            continue;
          }

          final questionText = question['question'] as String? ?? '';
          final explanation = question['explanation'] as String? ?? '';
          final subject = question['subject'] as String? ?? 'Unknown';
          final topic = question['topic'] as String? ?? 'Unknown';

          // Generate intelligent diagram prompt
          final diagramPrompt = _generateIntelligentDiagramPrompt(
            question: questionText,
            explanation: explanation,
            subject: subject,
            topic: topic,
            diagramType: result.recommendedType.name,
            reason: result.reasoning,
          );

          question['diagramPrompt'] = diagramPrompt;
          question['diagramType'] = result.recommendedType.name;
          question['diagramConfidence'] = result.confidence;
          question['diagramReason'] = result.reasoning;
          question['diagramNecessityScore'] = result.necessityScore;
          diagramsAdded++;

          Logger.info('✅ Added intelligent diagram for: $topic '
              '(type: ${result.recommendedType.name}, '
              'score: ${result.necessityScore.toStringAsFixed(1)}, '
              'confidence: ${(result.confidence * 100).toInt()}%)');
        }
      }

      Logger.info(
          '🧠 INTELLIGENT diagram selection complete: Added $diagramsAdded diagrams to ${questions.length} questions');
    } catch (e) {
      Logger.warning('⚠️ Error in intelligent diagram selection: $e');
      Logger.info('📉 Falling back to basic token-based analysis...');

      // Emergency fallback
      try {
        final fallbackResults = DiagramNecessityAnalyzer.analyzeWithDocument(
          documentText: combinedContent,
          flashcardsData: questions,
          subject: primarySubject,
          maxDiagrams: (questions.length * 0.01).ceil(),
        );

        for (final result in fallbackResults) {
          if (result.shouldHaveDiagram && result.cardIndex < questions.length) {
            final question = questions[result.cardIndex];
            if (question['diagramPrompt'] == null) {
              question['diagramPrompt'] = _generateIntelligentDiagramPrompt(
                question: question['question'] as String? ?? '',
                explanation: question['explanation'] as String? ?? '',
                subject: question['subject'] as String? ?? 'Unknown',
                topic: question['topic'] as String? ?? 'Unknown',
                diagramType: result.recommendedType.name,
                reason: result.reasoning,
              );
            }
          }
        }
      } catch (fallbackError) {
        Logger.error('❌ Fallback analysis also failed: $fallbackError');
      }
    }
  }

  /// Generate an intelligent diagram prompt based on AI analysis
  String _generateIntelligentDiagramPrompt({
    required String question,
    required String explanation,
    required String subject,
    required String topic,
    required String diagramType,
    required String reason,
  }) {
    // Map diagram types to detailed prompt styles
    final promptStyles = {
      'flowchart': 'Educational flowchart showing step-by-step process',
      'labeled_diagram': 'Detailed labeled diagram with clear annotations',
      'comparison_chart':
          'Side-by-side comparison chart showing differences and similarities',
      'cycle': 'Circular cycle diagram showing continuous process',
      'hierarchy': 'Hierarchical tree diagram showing relationships',
      'timeline': 'Timeline showing sequence of events or progression',
      'concept_map': 'Concept map showing interconnected ideas',
      'anatomical': 'Anatomical diagram with labeled parts',
      'molecular': 'Molecular structure diagram with labeled components',
      'mathematical': 'Visual mathematical representation with annotations',
      'geographical': 'Geographical map or spatial diagram',
      'mechanical': 'Mechanical diagram showing parts and movement',
      'explanatory': 'Clear explanatory visual diagram',
    };

    final basePromptStyle =
        promptStyles[diagramType] ?? promptStyles['explanatory']!;

    return '''
$basePromptStyle for $subject - $topic.

Context: $question

Key concepts to visualize: ${explanation.substring(0, explanation.length.clamp(0, 200))}

Requirements:
- Clean, professional educational style
- Clear labels with readable text
- Color-coded sections for clarity
- White or light background
- Suitable for exam/study context
''';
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

            // Cache miss - generate new diagram with DiagramTypeService
            Logger.info(
                'Cache miss: Generating new diagram for $topic (style: $style)');

            // Detect the best diagram type for this content
            final diagramType =
                _diagramTypeService.detectDiagramType(diagramPrompt);

            // Build type-specific styled prompt using DiagramTypeService
            final stylePrompt = _diagramTypeService.generatePrompt(
              content: diagramPrompt,
              diagramType: diagramType,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
              subject: subject,
            );

            // Generate diagram using Gemini Imagen 4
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
              question['diagramType'] = diagramType;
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

  // ===========================================================================
  // SUNDAY WEEKLY EXAMS - PER COURSE
  // ===========================================================================

  /// Generate weekly Sunday exams for ALL active courses
  ///
  /// Creates course-specific exams based on:
  /// - Material covered during the week (Monday-Saturday)
  /// - Weak spots identified in that course
  /// - Timetable lessons completed for each course
  ///
  /// **SCHEDULING RULES:**
  /// - Exams are ONLY scheduled on Sundays
  /// - Each course gets its own exam
  /// - Exam covers only that week's material for that course
  Future<List<Map<String, dynamic>>> generateSundayExamsForAllCourses({
    required String userId,
  }) async {
    try {
      Logger.info(
          '🗓️ Generating Sunday exams for all courses - User: $userId');

      // Get the next Sunday date
      final nextSunday = _getNextSunday();
      Logger.info(
          '📅 Next Sunday: ${nextSunday.toIso8601String().split('T')[0]}');

      // Step 1: Get all active courses for user
      final activeCourses = await _getActiveCoursesFromTimetable(userId);

      if (activeCourses.isEmpty) {
        Logger.warning('No active courses found for user $userId');
        return [
          {
            'success': false,
            'error': 'No active courses found in timetable',
          }
        ];
      }

      Logger.info('📚 Found ${activeCourses.length} active courses');

      // Step 2: Generate exam for each course
      final results = <Map<String, dynamic>>[];

      for (final course in activeCourses) {
        final courseId = course['courseId'] as String;
        final courseName = course['courseName'] as String;
        final subject = course['subject'] as String? ?? courseName;

        Logger.info('📝 Generating Sunday exam for: $courseName ($courseId)');

        final result = await generateSundayExamForCourse(
          userId: userId,
          courseId: courseId,
          courseName: courseName,
          subject: subject,
          sundayDate: nextSunday,
        );

        results.add(result);
      }

      Logger.info('✅ Generated ${results.length} Sunday exams');
      return results;
    } catch (e, stackTrace) {
      Logger.error('❌ Error generating Sunday exams: $e\n$stackTrace');
      return [
        {
          'success': false,
          'error': e.toString(),
        }
      ];
    }
  }

  /// Generate Sunday exam for a SPECIFIC course
  ///
  /// [userId] - The student's user ID
  /// [courseId] - The specific course ID
  /// [courseName] - Course name for display
  /// [subject] - Subject area
  /// [sundayDate] - The Sunday date for the exam (optional, defaults to next Sunday)
  Future<Map<String, dynamic>> generateSundayExamForCourse({
    required String userId,
    required String courseId,
    required String courseName,
    required String subject,
    DateTime? sundayDate,
  }) async {
    try {
      // Validate it's Sunday
      sundayDate ??= _getNextSunday();
      if (sundayDate.weekday != DateTime.sunday) {
        Logger.warning(
            '⚠️ Date ${sundayDate.toIso8601String()} is not a Sunday!');
        sundayDate = _getNextSunday();
      }

      Logger.info(
          '🎯 Generating exam for $courseName on ${sundayDate.toIso8601String().split('T')[0]}');

      // Step 1: Get THIS WEEK's material (70% of exam)
      final thisWeekMaterial =
          await _getWeeklyMaterialForCourse(userId, courseId);

      // Step 2: Get ALL PAST WEEKS' material (30% of exam)
      final pastWeeksMaterial =
          await _getAllPastMaterialForCourse(userId, courseId);

      // Step 3: Get weak spots for THIS COURSE (included in 30% allocation)
      final weakSpots = await _getWeakSpotsForCourse(userId, courseId);

      // Step 4: Get timetable lessons completed this week for THIS COURSE
      final completedLessons =
          await _getCompletedTimetableLessons(userId, courseId);

      // Check if we have ANY material to work with
      final totalMaterial = thisWeekMaterial.length + pastWeeksMaterial.length;
      if (totalMaterial == 0) {
        Logger.warning('No material available for course: $courseName');
        return {
          'success': false,
          'courseId': courseId,
          'courseName': courseName,
          'error': 'No material available for this course',
        };
      }

      Logger.info('📊 Course: $courseName');
      Logger.info(
          '   - THIS WEEK material (70%): ${thisWeekMaterial.length} topics');
      Logger.info(
          '   - PAST WEEKS material (30%): ${pastWeeksMaterial.length} topics');
      Logger.info('   - Weak spots: ${weakSpots.length}');
      Logger.info('   - Lessons completed: ${completedLessons.length}');

      // Step 5: Generate exam questions with 70/30 split
      final examQuestions = await _generateCourseSpecificExamQuestions(
        thisWeekMaterial: thisWeekMaterial,
        pastWeeksMaterial: pastWeeksMaterial,
        weakSpots: weakSpots,
        completedLessons: completedLessons,
        courseName: courseName,
        subject: subject,
        userId: userId,
      );

      // Step 5: Create exam document scheduled for Sunday
      final examId =
          'sunday_exam_${courseId}_${sundayDate.millisecondsSinceEpoch}';
      final weekNumber = _getWeekNumber(sundayDate);

      // Set exam time to 10:00 AM on Sunday
      final examTime = DateTime(
        sundayDate.year,
        sundayDate.month,
        sundayDate.day,
        10, // 10:00 AM
        0,
        0,
      );

      // Results released at 11:59 PM same day
      final releaseTime = DateTime(
        sundayDate.year,
        sundayDate.month,
        sundayDate.day,
        23,
        59,
        59,
      );

      final examData = {
        'examId': examId,
        'userId': userId,
        'courseId': courseId,
        'courseName': courseName,
        'subject': subject,
        'type': 'sunday_weekly_exam',
        'title': '$courseName - Week $weekNumber Exam',
        'description':
            'Weekly exam covering material studied Monday-Saturday for $courseName',
        'generatedAt': FieldValue.serverTimestamp(),
        'scheduledFor': Timestamp.fromDate(examTime),
        'examDay': 'Sunday', // Always Sunday
        'weekNumber': weekNumber,
        'resultsReleaseTime': Timestamp.fromDate(releaseTime),
        'durationMinutes': 45, // 45 minutes per course exam
        'totalQuestions': examQuestions.length,
        'questions': examQuestions,
        'status': 'scheduled',
        'proctored': true,
        'passingScore': 70,
        'topicsCovered': _extractTopics(thisWeekMaterial + pastWeeksMaterial),
        'lessonsIncluded': completedLessons.map((l) => l['lessonId']).toList(),
        'weakSpotsFocused': weakSpots.isNotEmpty,
        'isCourseBased': true, // Flag indicating course-specific exam
      };

      await _firestore.collection('exams').doc(examId).set(examData);

      // Send in-app and push notifications for Sunday exam
      await _sendExamNotifications(
        userId: userId,
        examId: examId,
        examTitle: '$courseName - Week $weekNumber Exam',
        examTime: examTime,
        courseName: courseName,
      );

      // Auto-generate diagrams for questions with diagramPrompt
      await _autoGenerateDiagramsForSundayExam(examQuestions, examId);

      Logger.info('✅ Created Sunday exam: $examId');
      Logger.info('   - Questions: ${examQuestions.length}');
      Logger.info('   - Scheduled: ${examTime.toIso8601String()}');

      return {
        'success': true,
        'examId': examId,
        'courseId': courseId,
        'courseName': courseName,
        'totalQuestions': examQuestions.length,
        'scheduledFor': examTime,
        'examDay': 'Sunday',
        'weekNumber': weekNumber,
        'resultsReleaseTime': releaseTime,
      };
    } catch (e, stackTrace) {
      Logger.error('❌ Error generating exam for $courseName: $e\n$stackTrace');
      return {
        'success': false,
        'courseId': courseId,
        'courseName': courseName,
        'error': e.toString(),
      };
    }
  }

  /// Get the next Sunday date (or today if it's Sunday)
  DateTime _getNextSunday() {
    final now = DateTime.now();
    // If today is Sunday, use today
    if (now.weekday == DateTime.sunday) {
      return DateTime(now.year, now.month, now.day);
    }
    // Calculate days until next Sunday
    final daysUntilSunday = DateTime.sunday - now.weekday;
    return DateTime(now.year, now.month, now.day + daysUntilSunday);
  }

  /// Get all active courses from user's timetable
  Future<List<Map<String, dynamic>>> _getActiveCoursesFromTimetable(
      String userId) async {
    try {
      // Query timetables to find active courses
      final timetablesSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('endDate', isGreaterThan: Timestamp.fromDate(DateTime.now()))
          .get();

      final courses = <String, Map<String, dynamic>>{};

      for (final timetableDoc in timetablesSnapshot.docs) {
        final timetable = timetableDoc.data();
        final exams = timetable['exams'] as List<dynamic>? ?? [];

        for (final exam in exams) {
          final examData = exam as Map<String, dynamic>;
          final courseId = examData['courseId'] as String?;
          final subject = examData['subject'] as String?;

          if (courseId != null && !courses.containsKey(courseId)) {
            courses[courseId] = {
              'courseId': courseId,
              'courseName': subject ?? courseId,
              'subject': subject ?? courseId,
              'timetableId': timetableDoc.id,
            };
          }
        }
      }

      // Also check courses collection directly
      final coursesSnapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();

      for (final courseDoc in coursesSnapshot.docs) {
        final courseData = courseDoc.data();
        if (!courses.containsKey(courseDoc.id)) {
          courses[courseDoc.id] = {
            'courseId': courseDoc.id,
            'courseName': courseData['title'] ??
                courseData['subjectName'] ??
                courseDoc.id,
            'subject': courseData['subjectName'] ??
                courseData['title'] ??
                courseDoc.id,
          };
        }
      }

      return courses.values.toList();
    } catch (e) {
      Logger.error('Error fetching active courses: $e');
      return [];
    }
  }

  /// Get THIS WEEK's studied material for a SPECIFIC course (70% of exam)
  /// Returns only material from Monday-Saturday of current week
  Future<List<Map<String, dynamic>>> _getWeeklyMaterialForCourse(
    String userId,
    String courseId,
  ) async {
    try {
      // Calculate start of this week (Monday)
      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final weekStart = DateTime(monday.year, monday.month, monday.day);

      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('courseId', isEqualTo: courseId)
          .where('status', isEqualTo: 'completed')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
          .get();

      return sessionsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'subject': data['subject'],
          'topic': data['topic'],
          'lessonId': data['lessonId'],
          'courseId': courseId,
          'avgQuality': data['avgQuality'] ?? 3,
          'completedAt': data['endTime'],
          'isThisWeek': true, // Flag for 70% allocation
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting weekly material for course $courseId: $e');
      return [];
    }
  }

  /// Get ALL PAST WEEKS' material for a SPECIFIC course (30% of exam)
  /// Returns material from before this week for cumulative review
  Future<List<Map<String, dynamic>>> _getAllPastMaterialForCourse(
    String userId,
    String courseId,
  ) async {
    try {
      // Calculate start of this week (Monday)
      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final weekStart = DateTime(monday.year, monday.month, monday.day);

      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('courseId', isEqualTo: courseId)
          .where('status', isEqualTo: 'completed')
          .where('startTime', isLessThan: Timestamp.fromDate(weekStart))
          .orderBy('startTime', descending: true)
          .limit(50) // Get last 50 past sessions for variety
          .get();

      return sessionsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'subject': data['subject'],
          'topic': data['topic'],
          'lessonId': data['lessonId'],
          'courseId': courseId,
          'avgQuality': data['avgQuality'] ?? 3,
          'completedAt': data['endTime'],
          'isThisWeek': false, // Flag for 30% allocation
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting past material for course $courseId: $e');
      return [];
    }
  }

  /// Get weak spots for a SPECIFIC course
  Future<List<Map<String, dynamic>>> _getWeakSpotsForCourse(
    String userId,
    String courseId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('courseId', isEqualTo: courseId)
          .where('weakSpot', isEqualTo: true)
          .limit(10)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting weak spots for course $courseId: $e');
      return [];
    }
  }

  /// Get completed timetable lessons for this week for a SPECIFIC course
  Future<List<Map<String, dynamic>>> _getCompletedTimetableLessons(
    String userId,
    String courseId,
  ) async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      // Query completed lessons from timetable
      final lessonsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('lesson_completions')
          .where('courseId', isEqualTo: courseId)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      return lessonsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'lessonId': data['lessonId'],
          'topic': data['topic'],
          'subject': data['subject'],
          'completedAt': data['completedAt'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting completed lessons for course $courseId: $e');
      return [];
    }
  }

  /// Generate exam questions with 70/30 split:
  /// - 70% from THIS WEEK's material (Monday-Saturday)
  /// - 30% from ALL PAST WEEKS + weak spots
  Future<List<Map<String, dynamic>>> _generateCourseSpecificExamQuestions({
    required List<Map<String, dynamic>> thisWeekMaterial,
    required List<Map<String, dynamic>> pastWeeksMaterial,
    required List<Map<String, dynamic>> weakSpots,
    required List<Map<String, dynamic>> completedLessons,
    required String courseName,
    required String subject,
    required String userId,
  }) async {
    try {
      // Format THIS WEEK's material (70% of questions)
      final thisWeekSummary = thisWeekMaterial
          .map((m) => {
                'subject': m['subject'],
                'topic': m['topic'],
                'avgQuality': m['avgQuality'],
              })
          .toList();

      // Format PAST WEEKS' material (30% of questions)
      final pastWeeksSummary = pastWeeksMaterial
          .map((m) => {
                'subject': m['subject'],
                'topic': m['topic'],
                'avgQuality': m['avgQuality'],
              })
          .toList();

      final lessonTopics = completedLessons.map((l) => l['topic']).toList();
      final weakSpotTopics =
          weakSpots.map((w) => w['topic'] ?? w['lessonId']).toList();

      // Calculate question distribution: 15 total questions
      // 70% = 10-11 questions from this week
      // 30% = 4-5 questions from past weeks + weak spots
      final thisWeekCount = 11;
      final pastWeeksCount = 4;

      final prompt = """
Generate a comprehensive 15-question weekly exam for the course: "$courseName"
Subject: $subject

**EXAM STRUCTURE: 70% THIS WEEK + 30% PAST WEEKS/WEAK SPOTS**

══════════════════════════════════════════════════════════════
📅 THIS WEEK'S MATERIAL (Generate $thisWeekCount questions - 70%)
══════════════════════════════════════════════════════════════
${thisWeekSummary.isEmpty ? 'No new material this week' : _formatStudiedMaterial(thisWeekSummary)}

Completed Lessons This Week:
${lessonTopics.isEmpty ? 'None' : lessonTopics.join(', ')}

══════════════════════════════════════════════════════════════
📚 PAST WEEKS' MATERIAL + WEAK SPOTS (Generate $pastWeeksCount questions - 30%)
══════════════════════════════════════════════════════════════
Past Material:
${pastWeeksSummary.isEmpty ? 'No past material yet (first week)' : _formatStudiedMaterial(pastWeeksSummary)}

Weak Spots (PRIORITY - test these if available):
${weakSpotTopics.isEmpty ? 'No weak spots identified' : weakSpotTopics.join(', ')}

**CRITICAL REQUIREMENTS:**
1. EXACTLY 15 questions total
2. $thisWeekCount questions (70%) MUST be from THIS WEEK's material ONLY
3. $pastWeeksCount questions (30%) from PAST WEEKS + any weak spots
4. If no past material exists, use $pastWeeksCount questions for review/deeper this-week content
5. Mark each question with "weekCategory": "this_week" or "past_weeks"
6. Weak spots get PRIORITY in the 30% allocation

**DIFFICULTY DISTRIBUTION:**
- 35% easy (5 questions)
- 45% medium (7 questions)  
- 20% hard (3 questions)

**QUESTION DISTRIBUTION:**
- 5 Multiple Choice (33%)
- 2 True/False (13%)
- 2 Fill-in-Blank (13%)
- 3 Short Answer (20%)
- 2 Problem Solving/Application (13%)
- 1 Essay (8%)

**NOTE: Diagram generation is handled INTELLIGENTLY by AI post-processing**
- Do NOT include "diagramPrompt" field in questions
- Our AI system will analyze each question and decide if a diagram is needed
- Diagrams are added only when they provide REAL educational value

Return ONLY valid JSON:
{
  "questions": [
    {
      "type": "multiple_choice|true_false|fill_in_blank|short_answer|problem_solving|essay",
      "weekCategory": "this_week|past_weeks",
      "subject": "$subject",
      "topic": "Specific topic",
      "difficulty": "easy|medium|hard",
      "question": "The actual question...",
      "options": ["A) ...", "B) ...", "C) ...", "D) ..."],
      "correctAnswer": "B",
      "explanation": "Why this is correct...",
      "points": 5,
      "weakSpotFocus": false
    }
  ]
}""";

      final response = await _claudeService.chat(
        prompt,
        systemPrompt:
            'You are an expert educational AI creating course-specific weekly exams. '
            'CRITICAL: 70% questions from THIS WEEK, 30% from PAST WEEKS + weak spots. '
            'Return valid JSON only.',
        temperature: 0.4,
        maxTokens: 6000,
      );

      // Parse JSON response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch == null) {
        throw Exception('Failed to parse exam questions');
      }

      final examData = json.decode(jsonMatch.group(0)!);
      final questions = examData['questions'] as List<dynamic>;
      final questionsList = questions.cast<Map<String, dynamic>>();

      // Validate 70/30 split
      final thisWeekQuestions =
          questionsList.where((q) => q['weekCategory'] == 'this_week').length;
      final pastWeeksQuestions = questionsList.length - thisWeekQuestions;

      Logger.info('📊 Exam question distribution:');
      Logger.info('   - This week (70%): $thisWeekQuestions questions');
      Logger.info('   - Past weeks (30%): $pastWeeksQuestions questions');

      // 🧠 INTELLIGENT DIAGRAM SELECTION - Use AI to decide which questions NEED diagrams
      await _intelligentlySelectDiagramsForQuestions(questionsList);

      // AUTOMATIC DIAGRAM GENERATION - Generate actual diagrams for questions that need them
      await _autoGenerateDiagramsForQuestions(questionsList);

      return questionsList;
    } catch (e) {
      Logger.error('Error generating course-specific questions: $e');
      // Return fallback questions
      return _generateFallbackCourseQuestions(
          courseName, subject, thisWeekMaterial + pastWeeksMaterial);
    }
  }

  /// Fallback questions if AI generation fails
  List<Map<String, dynamic>> _generateFallbackCourseQuestions(
    String courseName,
    String subject,
    List<Map<String, dynamic>> studiedMaterial,
  ) {
    final questions = <Map<String, dynamic>>[];

    for (int i = 0; i < 10 && i < studiedMaterial.length; i++) {
      final material = studiedMaterial[i];
      questions.add({
        'type': 'short_answer',
        'subject': subject,
        'topic': material['topic'],
        'difficulty': 'medium',
        'question': 'Explain the key concepts of ${material['topic']}.',
        'correctAnswer': 'Student should explain the main concepts...',
        'explanation': 'This tests understanding of ${material['topic']}.',
        'points': 5,
        'weakSpotFocus': false,
      });
    }

    return questions;
  }

  // ===========================================================================
  // NOTIFICATION METHODS - In-App and Push Notifications
  // ===========================================================================

  /// Send exam notifications (in-app and push)
  ///
  /// Sends both:
  /// 1. Push notification via FCM
  /// 2. In-app notification stored in Firestore
  Future<void> _sendExamNotifications({
    required String userId,
    required String examId,
    required String examTitle,
    required DateTime examTime,
    required String courseName,
  }) async {
    try {
      // 1. Send push notification via NotificationService
      await _notificationService.sendExamNotification(
        userId: userId,
        examTitle: examTitle,
        examTime: examTime,
      );

      // 2. Create in-app notification in Firestore
      final notificationRef = _firestore.collection('notifications').doc();
      await notificationRef.set({
        'id': notificationRef.id,
        'userId': userId,
        'type': 'sunday_exam_scheduled',
        'title': '📝 Sunday Exam Ready!',
        'body': '$examTitle is scheduled for ${_formatExamTime(examTime)}',
        'data': {
          'examId': examId,
          'courseName': courseName,
          'examTime': examTime.toIso8601String(),
          'examDay': 'Sunday',
        },
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'actionUrl': '/exams/$examId',
      });

      // 3. Schedule reminder notification (1 hour before) stored in Firestore
      final reminderTime = examTime.subtract(const Duration(hours: 1));
      if (reminderTime.isAfter(DateTime.now())) {
        final reminderRef =
            _firestore.collection('scheduled_notifications').doc();
        await reminderRef.set({
          'id': reminderRef.id,
          'userId': userId,
          'type': 'exam_reminder',
          'title': '⏰ Exam Starting Soon!',
          'body': '$examTitle starts in 1 hour. Get ready!',
          'scheduledFor': Timestamp.fromDate(reminderTime),
          'data': {
            'examId': examId,
            'courseName': courseName,
          },
          'sent': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      Logger.info('📬 Sent exam notifications for: $examTitle');
    } catch (e) {
      Logger.error('Error sending exam notifications: $e');
      // Don't fail the exam creation if notifications fail
    }
  }

  /// Format exam time for display
  String _formatExamTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : time.hour;
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '${time.month}/${time.day} at $hour:00 $period';
  }

  // ===========================================================================
  // DIAGRAM GENERATION - Gemini Imagen 3 Integration
  // ===========================================================================

  /// Auto-generate diagrams for Sunday exam questions
  ///
  /// Processes all questions with diagramPrompt field and generates
  /// educational diagrams using Gemini Imagen 3
  Future<void> _autoGenerateDiagramsForSundayExam(
    List<Map<String, dynamic>> questions,
    String examId,
  ) async {
    try {
      Logger.info('🎨 Starting diagram generation for Sunday exam: $examId');

      int diagramCount = 0;
      final updatedQuestions = <Map<String, dynamic>>[];

      for (final question in questions) {
        final updatedQuestion = Map<String, dynamic>.from(question);

        // Check if question has diagramPrompt
        if (question['diagramPrompt'] != null &&
            question['diagramPrompt'].toString().isNotEmpty) {
          try {
            final diagramPrompt = question['diagramPrompt'] as String;

            // Use default diagram preferences
            const style = 'academic';
            const complexity = 'moderate';
            const colorScheme = 'standard';
            const annotationDensity = 'standard';

            // Detect the best diagram type for this content
            final diagramType =
                _diagramTypeService.detectDiagramType(diagramPrompt);

            // Build type-specific styled prompt using DiagramTypeService
            final styledPrompt = _diagramTypeService.generatePrompt(
              content: diagramPrompt,
              diagramType: diagramType,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
              subject: question['subject'] as String?,
            );

            // Generate diagram using Gemini Imagen 4
            final result = await _geminiService.generateImage(
              prompt: styledPrompt,
              aspectRatio: ImageAspectRatio.square,
            );

            if (result.isSuccess && result.data != null) {
              updatedQuestion['diagramUrl'] = result.data;
              updatedQuestion['diagramGenerated'] = true;
              updatedQuestion['diagramGeneratedAt'] =
                  DateTime.now().toIso8601String();
              updatedQuestion['diagramType'] = diagramType;
              diagramCount++;
              Logger.info(
                  '   ✅ Generated diagram for: ${question['topic']} (type: $diagramType)');
            } else {
              updatedQuestion['diagramGenerated'] = false;
              updatedQuestion['diagramError'] =
                  result.error ?? 'Generation failed';
              Logger.warning(
                  '   ⚠️ Failed to generate diagram: ${result.error}');
            }
          } catch (e) {
            updatedQuestion['diagramGenerated'] = false;
            updatedQuestion['diagramError'] = e.toString();
            Logger.error('   ❌ Error generating diagram: $e');
          }

          // Rate limiting: small delay between generations
          await Future.delayed(const Duration(milliseconds: 500));
        }

        updatedQuestions.add(updatedQuestion);
      }

      // Update exam document with generated diagrams
      if (diagramCount > 0) {
        await _firestore.collection('exams').doc(examId).update({
          'questions': updatedQuestions,
          'diagramsGenerated': diagramCount,
          'diagramsUpdatedAt': FieldValue.serverTimestamp(),
        });
        Logger.info('🎨 Generated $diagramCount diagrams for exam: $examId');
      }
    } catch (e) {
      Logger.error('Error in diagram generation for exam $examId: $e');
      // Don't fail exam creation if diagram generation fails
    }
  }
}

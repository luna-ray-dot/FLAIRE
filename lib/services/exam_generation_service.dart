import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';

/// Service for generating weekly exams based on studied material
///
/// Automatically generates comprehensive exams from:
/// - Completed study sessions
/// - Timetable lessons
/// - Weak spots for focused testing
class ExamGenerationService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;

  ExamGenerationService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService;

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

      // Detect if programming or math topics are present
      final hasProgrammingTopics = _includesProgrammingTopics(materialSummary);
      final hasMathTopics = _includesMathTopics(materialSummary);

      final prompt = """
Generate a comprehensive 20-question exam based on this week's studied material.

Studied Material (Past Week):
${_formatStudiedMaterial(materialSummary)}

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

Requirements:
1. 60% of questions should cover weak spots (if available)
2. Questions should test understanding, not just memorization
3. Mix difficulty levels: 40% easy, 40% medium, 20% hard
4. Cover all subjects proportionally
5. Include detailed explanations for each answer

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

      return questions.map((q) => q as Map<String, dynamic>).toList();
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
}

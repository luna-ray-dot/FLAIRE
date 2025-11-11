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

      final prompt = """
Generate a comprehensive 20-question exam based on this week's studied material.

Studied Material (Past Week):
${_formatStudiedMaterial(materialSummary)}

Weak Spots (Focus Areas):
${weakSpotTopics.join(', ')}

Generate 20 exam questions with the following distribution:
- 10 Multiple Choice (50%)
- 5 Fill-in-Blank (25%)
- 5 Short Answer (25%)

Requirements:
1. 60% of questions should cover weak spots (if available)
2. Questions should test understanding, not just memorization
3. Mix difficulty levels: 40% easy, 40% medium, 20% hard
4. Cover all subjects proportionally
5. Include detailed explanations for each answer

Return ONLY valid JSON (no markdown):
{
  "questions": [
    {
      "type": "multiple_choice",
      "subject": "Biology",
      "topic": "Cell Structure",
      "difficulty": "medium",
      "question": "What organelle is responsible for...?",
      "options": ["A) Nucleus", "B) Mitochondria", "C) Ribosome", "D) Golgi"],
      "correctAnswer": "B",
      "explanation": "Mitochondria are responsible for...",
      "points": 5,
      "weakSpotFocus": true
    },
    {
      "type": "fill_in_blank",
      "subject": "Chemistry",
      "topic": "Atomic Structure",
      "difficulty": "easy",
      "question": "The _____ contains protons and neutrons.",
      "correctAnswer": "nucleus",
      "explanation": "The nucleus is the central part of an atom...",
      "points": 3,
      "weakSpotFocus": false
    },
    {
      "type": "short_answer",
      "subject": "Physics",
      "topic": "Newton's Laws",
      "difficulty": "hard",
      "question": "Explain Newton's Second Law and provide an example.",
      "sampleAnswer": "Newton's Second Law states that F=ma...",
      "rubric": "Must mention: force, mass, acceleration, relationship, example",
      "points": 10,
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

  /// Generate fallback questions if AI fails
  List<Map<String, dynamic>> _generateFallbackQuestions(
    List<Map<String, dynamic>> studiedMaterial,
  ) {
    final questions = <Map<String, dynamic>>[];

    for (int i = 0; i < studiedMaterial.length && i < 20; i++) {
      final material = studiedMaterial[i];
      questions.add({
        'type': i % 2 == 0 ? 'multiple_choice' : 'short_answer',
        'subject': material['subject'],
        'topic': material['topic'],
        'difficulty': 'medium',
        'question': 'Review question for ${material['topic']}',
        'points': 5,
        'weakSpotFocus': false,
      });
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

import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'spaced_repetition_service.dart';

/// Service to manage study sessions based on generated timetables
///
/// Connects timetables → daily lessons → flashcard sessions → AI evaluation
class TimetableStudyService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;
  final SpacedRepetitionService _spacedRepetition;

  TimetableStudyService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
    SpacedRepetitionService? spacedRepetition,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService,
        _spacedRepetition =
            spacedRepetition ?? SpacedRepetitionService(firestore: firestore);

  /// Get today's lessons from active timetable
  Future<List<Map<String, dynamic>>> getTodaysLessons(String userId) async {
    try {
      final today = DateTime.now();
      final todayStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      Logger.info('Fetching lessons for $todayStr');

      // Get active timetable
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        Logger.warning('No active timetable found for user $userId');
        return [];
      }

      final timetableData = timetableSnapshot.docs.first.data();
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];

      // Find today's lessons
      final todaysLessons = <Map<String, dynamic>>[];

      for (final week in weeklySchedule) {
        final weekMap = week as Map<String, dynamic>;
        final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

        for (final lesson in lessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          final lessonDate = lessonMap['date'] as String?;

          if (lessonDate == todayStr) {
            todaysLessons.add({
              ...lessonMap,
              'timetableId': timetableSnapshot.docs.first.id,
            });
          }
        }
      }

      Logger.info('Found ${todaysLessons.length} lessons for today');
      return todaysLessons;
    } catch (e) {
      Logger.error('Error getting today\'s lessons: $e');
      return [];
    }
  }

  /// Start a study session for a specific lesson
  ///
  /// Returns session data with lesson details and questions
  Future<Map<String, dynamic>> startStudySession({
    required String userId,
    required Map<String, dynamic> lesson,
  }) async {
    try {
      final lessonId = lesson['lessonId'] as String;
      final sessionId =
          'session_${DateTime.now().millisecondsSinceEpoch}_$lessonId';

      // Create session document
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .doc(sessionId)
          .set({
        'sessionId': sessionId,
        'lessonId': lessonId,
        'subject': lesson['subject'],
        'topic': lesson['topicTitle'],
        'startTime': FieldValue.serverTimestamp(),
        'status': 'active',
        'questions': lesson['questions'] ?? [],
        'answers': {},
        'focusDuration': lesson['duration'] ?? 60,
      });

      Logger.info('Started study session: $sessionId');

      return {
        'sessionId': sessionId,
        'lesson': lesson,
        'questions': lesson['questions'] ?? [],
      };
    } catch (e) {
      Logger.error('Error starting study session: $e');
      rethrow;
    }
  }

  /// Submit answer and get AI evaluation
  Future<Map<String, dynamic>> submitAnswer({
    required String userId,
    required String sessionId,
    required Map<String, dynamic> question,
    required String studentAnswer,
  }) async {
    try {
      final questionType = question['type'] as String;
      Map<String, dynamic> evaluation;

      switch (questionType) {
        case 'multiple_choice':
          // Auto-grade multiple choice
          final correctAnswer = question['correctAnswer'] as String;
          final isCorrect = studentAnswer.trim().toLowerCase() ==
              correctAnswer.trim().toLowerCase();
          evaluation = {
            'quality': isCorrect ? 5 : 0,
            'feedback': isCorrect
                ? 'Correct! ${question['explanation']}'
                : 'Incorrect. The correct answer is $correctAnswer. ${question['explanation']}',
            'isCorrect': isCorrect,
          };
          break;

        case 'fill_in_blank':
          // Auto-grade fill-in-blank (flexible matching)
          final correctAnswer = question['correctAnswer'] as String;
          final isCorrect = studentAnswer
              .trim()
              .toLowerCase()
              .contains(correctAnswer.trim().toLowerCase());
          evaluation = {
            'quality': isCorrect ? 5 : 2,
            'feedback': isCorrect
                ? 'Correct! ${question['explanation']}'
                : 'Close, but the expected answer is "$correctAnswer". ${question['explanation']}',
            'isCorrect': isCorrect,
          };
          break;

        case 'short_answer':
          // Use AI evaluation for short answers
          evaluation = await _claudeService.evaluateAnswer(
            question: question['question'] as String,
            correctAnswer: question['sampleAnswer'] as String,
            studentAnswer: studentAnswer,
            rubric: question['rubric'] as String?,
          );
          evaluation['isCorrect'] = (evaluation['quality'] as int) >= 3;
          break;

        default:
          throw Exception('Unknown question type: $questionType');
      }

      // Save answer and evaluation to session
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .doc(sessionId)
          .update({
        'answers.${question['question'].toString().hashCode}': {
          'question': question['question'],
          'studentAnswer': studentAnswer,
          'quality': evaluation['quality'],
          'feedback': evaluation['feedback'],
          'timestamp': FieldValue.serverTimestamp(),
        },
      });

      Logger.info('Submitted answer with quality: ${evaluation['quality']}');

      return evaluation;
    } catch (e) {
      Logger.error('Error submitting answer: $e');
      rethrow;
    }
  }

  /// Complete study session and update spaced repetition
  Future<Map<String, dynamic>> completeSession({
    required String userId,
    required String sessionId,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final sessionData = sessionDoc.data()!;
      final answers = sessionData['answers'] as Map<String, dynamic>? ?? {};
      final lessonId = sessionData['lessonId'] as String;

      // Calculate average quality
      final qualities = answers.values
          .map((answer) => (answer['quality'] as num?)?.toInt() ?? 0)
          .toList();

      final avgQuality = qualities.isEmpty
          ? 0
          : (qualities.reduce((a, b) => a + b) / qualities.length).round();

      // Update session as complete
      await sessionDoc.reference.update({
        'status': 'completed',
        'endTime': FieldValue.serverTimestamp(),
        'avgQuality': avgQuality,
        'totalQuestions': answers.length,
      });

      // Update spaced repetition
      final nextReview = await _spacedRepetition.updateRepetitionData(
        userId: userId,
        lessonId: lessonId,
        quality: avgQuality,
      );

      // Calculate mastery
      final repDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .doc(lessonId)
          .get();

      double mastery = 0.0;
      if (repDoc.exists) {
        final repData = repDoc.data()!;
        mastery = _spacedRepetition.calculateMastery(
          repetitions: (repData['repetitions'] as num?)?.toInt() ?? 0,
          easeFactor: (repData['easeFactor'] as num?)?.toDouble() ?? 2.5,
          quality: avgQuality,
        );

        // Update weak spot status if mastered
        await _spacedRepetition.updateWeakSpotStatus(
          userId: userId,
          lessonId: lessonId,
          mastery: mastery,
        );
      }

      Logger.info('Completed session $sessionId, avg quality: $avgQuality');

      return {
        'avgQuality': avgQuality,
        'totalQuestions': answers.length,
        'correctAnswers': qualities.where((q) => q >= 3).length,
        'nextReview': nextReview,
        'mastery': mastery,
        'weakSpot': avgQuality < 3,
      };
    } catch (e) {
      Logger.error('Error completing session: $e');
      rethrow;
    }
  }

  /// Get study statistics for today
  Future<Map<String, dynamic>> getTodayStatistics(String userId) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .get();

      int completedSessions = 0;
      int totalMinutes = 0;
      int totalQuestions = 0;
      int correctAnswers = 0;

      for (final doc in sessionsSnapshot.docs) {
        final data = doc.data();
        if (data['status'] == 'completed') {
          completedSessions++;
          final answers = data['answers'] as Map<String, dynamic>? ?? {};
          totalQuestions += answers.length;
          correctAnswers += answers.values.where((a) {
            final quality =
                ((a as Map<String, dynamic>)['quality'] as num?)?.toInt() ?? 0;
            return quality >= 3;
          }).length;

          // Calculate session duration
          final startTime = (data['startTime'] as Timestamp?)?.toDate();
          final endTime = (data['endTime'] as Timestamp?)?.toDate();
          if (startTime != null && endTime != null) {
            totalMinutes += endTime.difference(startTime).inMinutes;
          }
        }
      }

      return {
        'completedSessions': completedSessions,
        'totalMinutes': totalMinutes,
        'totalQuestions': totalQuestions,
        'correctAnswers': correctAnswers,
        'accuracy':
            totalQuestions > 0 ? (correctAnswers / totalQuestions) : 0.0,
      };
    } catch (e) {
      Logger.error('Error getting today statistics: $e');
      return {
        'completedSessions': 0,
        'totalMinutes': 0,
        'totalQuestions': 0,
        'correctAnswers': 0,
        'accuracy': 0.0,
      };
    }
  }
}

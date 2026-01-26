import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'adaptive_timetable_service.dart';
import 'spaced_repetition_service.dart';
import 'study_session_service.dart';

/// Service to manage study sessions based on generated timetables
///
/// Connects timetables → daily lessons → flashcard sessions → AI evaluation
class TimetableStudyService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;
  final SpacedRepetitionService _spacedRepetition;
  final StudySessionService _sessionService;

  TimetableStudyService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
    SpacedRepetitionService? spacedRepetition,
    StudySessionService? sessionService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService,
        _spacedRepetition =
            spacedRepetition ?? SpacedRepetitionService(firestore: firestore),
        _sessionService =
            sessionService ?? StudySessionService(firestore: firestore);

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
      final timetableId = timetableSnapshot.docs.first.id;

      // Find today's lessons
      final todaysLessons = <Map<String, dynamic>>[];

      // Support BOTH data structures:
      // 1. weeklySchedule[].lessons[] - from generateTimetableFromDocuments
      // 2. dailyLessons[] - from generateTimetableFromExams

      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];

      // Check weeklySchedule structure first
      if (weeklySchedule.isNotEmpty) {
        for (final week in weeklySchedule) {
          final weekMap = week as Map<String, dynamic>;
          final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

          for (final lesson in lessons) {
            final lessonMap = lesson as Map<String, dynamic>;
            final lessonDate = lessonMap['date'] as String?;

            if (lessonDate == todayStr) {
              todaysLessons.add({
                ...lessonMap,
                'timetableId': timetableId,
              });
            }
          }
        }
      }

      // Also check dailyLessons structure (from AITimetableService.generateTimetableFromExams)
      if (dailyLessons.isNotEmpty) {
        for (final day in dailyLessons) {
          final dayMap = day as Map<String, dynamic>;
          final dayDate = dayMap['date'] as String?;

          if (dayDate == todayStr) {
            final lessons = dayMap['lessons'] as List<dynamic>? ?? [];
            for (final lesson in lessons) {
              final lessonMap = lesson as Map<String, dynamic>;
              todaysLessons.add({
                ...lessonMap,
                'timetableId': timetableId,
                'date': dayDate, // Ensure date is included
              });
            }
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
      final courseId = lesson['courseId'] as String? ?? '';
      final sessionId =
          'session_${DateTime.now().millisecondsSinceEpoch}_$lessonId';

      // Start unified study session tracking
      final unifiedSessionId = await _sessionService.startSession(
        userId: userId,
        courseId: courseId,
        lessonId: lessonId,
      );

      // Create legacy session document (for backwards compatibility)
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .doc(sessionId)
          .set({
        'sessionId': sessionId,
        'unifiedSessionId': unifiedSessionId, // Link to unified session
        'lessonId': lessonId,
        'subject': lesson['subject'],
        'topic': lesson['topicTitle'],
        'startTime': FieldValue.serverTimestamp(),
        'status': 'active',
        'questions': lesson['questions'] ?? [],
        'answers': {},
        'focusDuration': lesson['duration'] ?? 60,
      });

      Logger.info(
          'Started study session: $sessionId (unified: $unifiedSessionId)');

      return {
        'sessionId': sessionId,
        'unifiedSessionId': unifiedSessionId,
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
      final unifiedSessionId = sessionData['unifiedSessionId'] as String?;

      // Calculate average quality
      final qualities = answers.values
          .map((answer) => (answer['quality'] as num?)?.toInt() ?? 0)
          .toList();

      final avgQuality = qualities.isEmpty
          ? 0
          : (qualities.reduce((a, b) => a + b) / qualities.length).round();

      // Calculate study time
      final startTime = (sessionData['startTime'] as Timestamp?)?.toDate();
      final endTime = DateTime.now();
      final studyTimeMinutes =
          startTime != null ? endTime.difference(startTime).inMinutes : 0;

      // Update unified session with lesson progress
      if (unifiedSessionId != null) {
        await _sessionService.updateLessonProgress(
          sessionId: unifiedSessionId,
          lessonId: lessonId,
          topic: sessionData['topic'] as String?,
          completionPercentage: 100,
          timeSpentMinutes: studyTimeMinutes,
        );
      }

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
        'unifiedSessionId': unifiedSessionId,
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

  /// HIGH #10: Check if user needs review before proceeding to next lesson
  /// Returns true if next lesson should be replaced with a review lesson
  Future<bool> shouldInsertReviewLesson({
    required String userId,
    required String timetableId,
    required String upcomingLessonId,
  }) async {
    try {
      Logger.info('Checking if review needed before lesson $upcomingLessonId');

      // Get timetable to find previous lesson
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) return false;

      final timetableData = timetableDoc.data()!;
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];

      // Find the upcoming lesson and previous lesson
      Map<String, dynamic>? upcomingLesson;
      Map<String, dynamic>? previousLesson;
      bool foundUpcoming = false;

      // Search in dailyLessons structure
      if (dailyLessons.isNotEmpty) {
        for (int i = 0; i < dailyLessons.length; i++) {
          final lesson = dailyLessons[i] as Map<String, dynamic>;
          final lessonId = lesson['id'] ?? lesson['lessonId'];

          if (lessonId == upcomingLessonId) {
            upcomingLesson = lesson;
            foundUpcoming = true;
            // Previous lesson is the one before (if exists and completed)
            if (i > 0) {
              final prevLesson = dailyLessons[i - 1] as Map<String, dynamic>;
              if (prevLesson['completed'] == true) {
                previousLesson = prevLesson;
              }
            }
            break;
          }
        }
      }

      // Search in weeklySchedule if not found
      if (!foundUpcoming && weeklySchedule.isNotEmpty) {
        for (final week in weeklySchedule) {
          final weekMap = week as Map<String, dynamic>;
          final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

          for (int i = 0; i < lessons.length; i++) {
            final lesson = lessons[i] as Map<String, dynamic>;
            final lessonId = lesson['lessonId'] ?? lesson['id'];

            if (lessonId == upcomingLessonId) {
              upcomingLesson = lesson;
              foundUpcoming = true;
              if (i > 0) {
                final prevLesson = lessons[i - 1] as Map<String, dynamic>;
                if (prevLesson['completed'] == true) {
                  previousLesson = prevLesson;
                }
              }
              break;
            }
          }
          if (foundUpcoming) break;
        }
      }

      if (previousLesson == null) {
        Logger.info('No previous completed lesson found - OK to proceed');
        return false; // No previous lesson or not completed yet
      }

      // Check previous lesson's performance
      final previousLessonId =
          previousLesson['lessonId'] ?? previousLesson['id'];
      final comprehensionScore =
          (previousLesson['comprehensionScore'] as num?)?.toDouble();

      // Get flashcard performance for previous lesson
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lessonId', isEqualTo: previousLessonId)
          .get();

      double successRate = 0.0;

      if (flashcardsSnapshot.docs.isNotEmpty) {
        int totalAttempts = 0;
        int totalCorrect = 0;

        for (final doc in flashcardsSnapshot.docs) {
          final data = doc.data();
          totalAttempts += (data['attempts'] as num?)?.toInt() ?? 0;
          totalCorrect += (data['correctAttempts'] as num?)?.toInt() ?? 0;
        }

        successRate = totalAttempts > 0 ? (totalCorrect / totalAttempts) : 0.0;
      } else if (comprehensionScore != null) {
        // Fallback to comprehension score if no flashcard data
        successRate = comprehensionScore / 5.0; // Normalize to 0-1
      }

      Logger.info(
          'Previous lesson $previousLessonId performance: ${(successRate * 100).toStringAsFixed(1)}%');

      // Use upcomingLesson if available for better logging/context (avoids unused variable lint)
      if (upcomingLesson != null) {
        final upcomingTopic =
            upcomingLesson['topicTitle'] ?? upcomingLesson['topic'];
        Logger.info('Upcoming lesson context: $upcomingTopic');
      }

      // HIGH #10: If performance < 70%, insert review lesson
      if (successRate < 0.70 && successRate > 0) {
        Logger.warning(
            '📉 Poor performance detected: ${(successRate * 100).toStringAsFixed(1)}% - review needed before next lesson');

        // Insert review lesson immediately (today or tomorrow)
        await _insertImmediateReviewLesson(
          userId: userId,
          timetableId: timetableId,
          originalLessonId: previousLessonId,
          upcomingLessonId: upcomingLessonId,
          successRate: successRate,
        );

        return true; // Review lesson inserted, block upcoming lesson
      }

      Logger.info(
          '✅ Performance acceptable (${(successRate * 100).toStringAsFixed(1)}%) - proceed to next lesson');
      return false;
    } catch (e) {
      Logger.error('Error checking review need: $e');
      return false; // On error, allow proceeding (fail-safe)
    }
  }

  /// HIGH #10: Insert review lesson immediately before upcoming lesson
  Future<void> _insertImmediateReviewLesson({
    required String userId,
    required String timetableId,
    required String originalLessonId,
    required String upcomingLessonId,
    required double successRate,
  }) async {
    try {
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) return;

      final timetableData = timetableDoc.data()!;
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];

      // Find original lesson details
      Map<String, dynamic>? originalLesson;
      for (final lesson in dailyLessons) {
        final lessonMap = lesson as Map<String, dynamic>;
        final lessonId = lessonMap['id'] ?? lessonMap['lessonId'];
        if (lessonId == originalLessonId) {
          originalLesson = lessonMap;
          break;
        }
      }

      if (originalLesson == null) {
        Logger.warning('Original lesson $originalLessonId not found');
        return;
      }

      // Find upcoming lesson index to insert review before it
      int upcomingIndex = -1;
      for (int i = 0; i < dailyLessons.length; i++) {
        final lesson = dailyLessons[i] as Map<String, dynamic>;
        final lessonId = lesson['id'] ?? lesson['lessonId'];
        if (lessonId == upcomingLessonId) {
          upcomingIndex = i;
          break;
        }
      }

      if (upcomingIndex == -1) {
        Logger.warning('Upcoming lesson $upcomingLessonId not found');
        return;
      }

      // Create review lesson
      final reviewLessonId =
          'review_${DateTime.now().millisecondsSinceEpoch}_$originalLessonId';
      final today = DateTime.now();
      final reviewDate =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final reviewLesson = {
        'id': reviewLessonId,
        'lessonId': reviewLessonId,
        'date': reviewDate,
        'day': today.weekday,
        'subject': originalLesson['subject'] ?? 'Review',
        'topic':
            '${originalLesson['topic'] ?? originalLesson['topicTitle']} (Review)',
        'topicTitle':
            '${originalLesson['topic'] ?? originalLesson['topicTitle']} (Review)',
        'duration': (originalLesson['duration'] as num?)?.toInt() ?? 60,
        'materials': originalLesson['materials'] ?? [],
        'objectives': [
          'Review and reinforce concepts from previous lesson',
          'Practice weak areas identified in flashcard performance',
          'Achieve 70%+ mastery before moving forward'
        ],
        'isReview': true,
        'originalLessonId': originalLessonId,
        'reviewReason':
            'Low success rate: ${(successRate * 100).toStringAsFixed(1)}%',
        'completed': false,
        'priority': 'HIGH', // Mark as high priority
      };

      // Insert review lesson before upcoming lesson
      final updatedLessons = List<Map<String, dynamic>>.from(
        dailyLessons.map((l) => Map<String, dynamic>.from(l as Map)),
      );
      updatedLessons.insert(upcomingIndex, reviewLesson);

      // Update timetable
      await timetableDoc.reference.update({
        'dailyLessons': updatedLessons,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info(
          '📅 Review lesson inserted: $reviewLessonId before $upcomingLessonId (performance: ${(successRate * 100).toStringAsFixed(1)}%)');
    } catch (e) {
      Logger.error('Error inserting immediate review lesson: $e');
    }
  }

  /// Mark lesson as completed with performance metrics
  ///
  /// Links lesson completion to flashcard performance for comprehensive tracking
  Future<void> completeLesson({
    required String userId,
    required String lessonId,
    required String timetableId,
    required int studyTimeMinutes,
    required double comprehensionScore,
  }) async {
    try {
      Logger.info('Marking lesson $lessonId as completed');

      // Update lesson in timetable
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) {
        throw Exception('Timetable not found');
      }

      final timetableData = timetableDoc.data()!;

      // Support BOTH data structures:
      // 1. weeklySchedule[].lessons[] - from generateTimetableFromDocuments
      // 2. dailyLessons[] - from generateTimetableFromExams
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];

      // Find and update the specific lesson
      bool lessonFound = false;

      // Search in weeklySchedule structure first
      for (var i = 0; i < weeklySchedule.length; i++) {
        final week = weeklySchedule[i] as Map<String, dynamic>;
        final lessons = List<Map<String, dynamic>>.from(
            (week['lessons'] as List<dynamic>?)
                    ?.map((l) => l as Map<String, dynamic>) ??
                []);

        for (var j = 0; j < lessons.length; j++) {
          if (lessons[j]['lessonId'] == lessonId ||
              lessons[j]['id'] == lessonId) {
            lessons[j]['completed'] = true;
            lessons[j]['completedAt'] = Timestamp.now();
            lessons[j]['studyTimeMinutes'] = studyTimeMinutes;
            lessons[j]['comprehensionScore'] = comprehensionScore;
            week['lessons'] = lessons;
            weeklySchedule[i] = week;
            lessonFound = true;
            break;
          }
        }
        if (lessonFound) break;
      }

      // Also search in dailyLessons structure if not found
      if (!lessonFound && dailyLessons.isNotEmpty) {
        final dailyLessonsList = List<Map<String, dynamic>>.from(
          dailyLessons.map((d) => Map<String, dynamic>.from(d as Map)),
        );

        for (var i = 0; i < dailyLessonsList.length; i++) {
          final day = dailyLessonsList[i];
          final lessons = List<Map<String, dynamic>>.from(
            (day['lessons'] as List<dynamic>?)
                    ?.map((l) => Map<String, dynamic>.from(l as Map)) ??
                [],
          );

          for (var j = 0; j < lessons.length; j++) {
            if (lessons[j]['id'] == lessonId ||
                lessons[j]['lessonId'] == lessonId) {
              lessons[j]['completed'] = true;
              lessons[j]['completedAt'] = Timestamp.now();
              lessons[j]['studyTimeMinutes'] = studyTimeMinutes;
              lessons[j]['comprehensionScore'] = comprehensionScore;
              day['lessons'] = lessons;
              dailyLessonsList[i] = day;
              lessonFound = true;
              break;
            }
          }
          if (lessonFound) break;
        }

        if (lessonFound) {
          // Update the dailyLessons in Firestore
          await timetableDoc.reference.update({
            'dailyLessons': dailyLessonsList,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
      }

      if (!lessonFound) {
        Logger.warning(
            'Lesson $lessonId not found in timetable - may have been removed');
        return; // Don't throw, just log and return
      }

      // Update timetable with modified weeklySchedule if that's where we found it
      if (weeklySchedule.isNotEmpty && lessonFound) {
        await timetableDoc.reference.update({
          'weeklySchedule': weeklySchedule,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }

      // Check flashcard performance for this lesson
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lessonId', isEqualTo: lessonId)
          .get();

      if (flashcardsSnapshot.docs.isNotEmpty) {
        int totalAttempts = 0;
        int totalCorrect = 0;

        for (final doc in flashcardsSnapshot.docs) {
          final data = doc.data();
          totalAttempts += (data['attempts'] as num?)?.toInt() ?? 0;
          totalCorrect += (data['correctAttempts'] as num?)?.toInt() ?? 0;
        }

        final successRate = totalAttempts > 0
            ? (totalCorrect / totalAttempts)
            : comprehensionScore / 5.0;

        // If poor performance (< 70%), schedule review lesson
        if (successRate < 0.70) {
          Logger.warning(
              'Poor performance on lesson $lessonId ($successRate), scheduling review');
          await _scheduleReviewLesson(
            userId: userId,
            timetableId: timetableId,
            originalLessonId: lessonId,
            scheduledFor: DateTime.now().add(Duration(days: 2)),
            reason:
                'Low success rate: ${(successRate * 100).toStringAsFixed(1)}%',
          );
        }
      }

      // ✅ CRITICAL: Write to lesson_completions for ExamGenerationService
      // This enables exam generation to query completed lessons
      final lessonData = _getLessonDetails(timetableDoc, lessonId);
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('lesson_completions')
          .doc(lessonId)
          .set({
        'lessonId': lessonId,
        'timetableId': timetableId,
        'courseId': lessonData['courseId'] ?? timetableId,
        'topic': lessonData['topic'] ?? '',
        'subject': lessonData['subject'] ?? '',
        'completedAt': FieldValue.serverTimestamp(),
        'studyTimeMinutes': studyTimeMinutes,
        'comprehensionScore': comprehensionScore,
      }, SetOptions(merge: true));

      // Update overall course progress
      await _updateCourseProgress(userId, timetableId);

      // Fire-and-forget: adapt timetable based on recent performance
      // This keeps the UI responsive while adjustments run in background
      try {
        AdaptiveTimetableService(firestore: _firestore)
            .adaptTimetable(
          userId: userId,
          timetableId: timetableId,
          applyChanges: true,
        )
            .catchError((e) {
          Logger.warning('Adaptive timetable background task failed: $e');
          // Return empty result on error (fire-and-forget pattern)
          return TimetableAdaptationResult(
            totalTopicsAnalyzed: 0,
            adjustmentsMade: [],
            totalTimeReduced: Duration.zero,
            totalTimeAdded: Duration.zero,
            netTimeChange: Duration.zero,
            masteredTopics: [],
            strugglingTopics: [],
            appliedChanges: false,
            timestamp: DateTime.now(),
          );
        });
      } catch (e) {
        Logger.warning('Failed to start adaptive timetable task: $e');
      }

      Logger.info('Lesson $lessonId marked as completed successfully');
    } catch (e) {
      Logger.error('Error marking lesson as completed: $e');
      rethrow;
    }
  }

  /// Helper to extract lesson details from timetable document
  Map<String, dynamic> _getLessonDetails(
    DocumentSnapshot<Map<String, dynamic>> timetableDoc,
    String lessonId,
  ) {
    if (!timetableDoc.exists) {
      return {'topic': '', 'subject': '', 'courseId': ''};
    }

    final data = timetableDoc.data()!;
    final weeklySchedule = data['weeklySchedule'] as List<dynamic>? ?? [];
    final dailyLessons = data['dailyLessons'] as List<dynamic>? ?? [];

    // Search in weeklySchedule
    for (final week in weeklySchedule) {
      final weekMap = week as Map<String, dynamic>;
      final lessons = weekMap['lessons'] as List<dynamic>? ?? [];
      for (final lesson in lessons) {
        final lessonMap = lesson as Map<String, dynamic>;
        if (lessonMap['lessonId'] == lessonId || lessonMap['id'] == lessonId) {
          return {
            'topic': lessonMap['topicTitle'] ?? lessonMap['topic'] ?? '',
            'subject': lessonMap['subject'] ?? '',
            'courseId': lessonMap['courseId'] ?? data['courseId'] ?? '',
          };
        }
      }
    }

    // Search in dailyLessons
    for (final day in dailyLessons) {
      final dayMap = day as Map<String, dynamic>;
      final lessons = dayMap['lessons'] as List<dynamic>? ?? [];
      for (final lesson in lessons) {
        final lessonMap = lesson as Map<String, dynamic>;
        if (lessonMap['lessonId'] == lessonId || lessonMap['id'] == lessonId) {
          return {
            'topic': lessonMap['topicTitle'] ?? lessonMap['topic'] ?? '',
            'subject': lessonMap['subject'] ?? '',
            'courseId': lessonMap['courseId'] ?? data['courseId'] ?? '',
          };
        }
      }
    }

    return {
      'topic': '',
      'subject': '',
      'courseId': data['courseId'] ?? '',
    };
  }

  /// Schedule a review lesson for struggling topics
  Future<void> _scheduleReviewLesson({
    required String userId,
    required String timetableId,
    required String originalLessonId,
    required DateTime scheduledFor,
    required String reason,
  }) async {
    try {
      // Get original lesson details
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) return;

      final timetableData = timetableDoc.data()!;
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];

      // Find original lesson
      Map<String, dynamic>? originalLesson;
      for (final week in weeklySchedule) {
        final weekMap = week as Map<String, dynamic>;
        final lessons = weekMap['lessons'] as List<dynamic>? ?? [];
        for (final lesson in lessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          if (lessonMap['lessonId'] == originalLessonId) {
            originalLesson = lessonMap;
            break;
          }
        }
        if (originalLesson != null) break;
      }

      if (originalLesson == null) return;

      // Create review lesson
      final reviewLessonId =
          'review_${DateTime.now().millisecondsSinceEpoch}_$originalLessonId';
      final scheduledDateStr =
          '${scheduledFor.year}-${scheduledFor.month.toString().padLeft(2, '0')}-${scheduledFor.day.toString().padLeft(2, '0')}';

      // Find the week for scheduled date
      final weekIndex = weeklySchedule.indexWhere((week) {
        final weekMap = week as Map<String, dynamic>;
        final weekStart = weekMap['weekStart'] as String?;
        final weekEnd = weekMap['weekEnd'] as String?;
        if (weekStart == null || weekEnd == null) return false;
        return scheduledDateStr.compareTo(weekStart) >= 0 &&
            scheduledDateStr.compareTo(weekEnd) <= 0;
      });

      if (weekIndex >= 0) {
        final week = weeklySchedule[weekIndex] as Map<String, dynamic>;
        final lessons = List<Map<String, dynamic>>.from(
            (week['lessons'] as List<dynamic>?)
                    ?.map((l) => l as Map<String, dynamic>) ??
                []);

        // Add review lesson
        lessons.add({
          'lessonId': reviewLessonId,
          'date': scheduledDateStr,
          'subject': originalLesson['subject'],
          'topicTitle': '${originalLesson['topicTitle']} (Review)',
          'studyMaterials': originalLesson['studyMaterials'],
          'isReview': true,
          'originalLessonId': originalLessonId,
          'reviewReason': reason,
          'completed': false,
        });

        week['lessons'] = lessons;
        weeklySchedule[weekIndex] = week;

        // Update timetable
        await timetableDoc.reference.update({
          'weeklySchedule': weeklySchedule,
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        Logger.info(
            'Review lesson $reviewLessonId scheduled for $scheduledDateStr');
      }
    } catch (e) {
      Logger.error('Error scheduling review lesson: $e');
    }
  }

  /// Update overall course progress
  Future<void> _updateCourseProgress(String userId, String timetableId) async {
    try {
      final timetableDoc = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .get();

      if (!timetableDoc.exists) return;

      final timetableData = timetableDoc.data()!;

      // Support BOTH data structures
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];

      int totalLessons = 0;
      int completedLessons = 0;
      double totalComprehension = 0.0;
      int lessonsWithScores = 0;

      // Count from weeklySchedule structure
      for (final week in weeklySchedule) {
        final weekMap = week as Map<String, dynamic>;
        final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

        for (final lesson in lessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          totalLessons++;

          if (lessonMap['completed'] == true) {
            completedLessons++;
            final score = (lessonMap['comprehensionScore'] as num?)?.toDouble();
            if (score != null) {
              totalComprehension += score;
              lessonsWithScores++;
            }
          }
        }
      }

      // Also count from dailyLessons structure
      for (final day in dailyLessons) {
        final dayMap = day as Map<String, dynamic>;
        final lessons = dayMap['lessons'] as List<dynamic>? ?? [];

        for (final lesson in lessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          totalLessons++;

          if (lessonMap['completed'] == true) {
            completedLessons++;
            final score = (lessonMap['comprehensionScore'] as num?)?.toDouble();
            if (score != null) {
              totalComprehension += score;
              lessonsWithScores++;
            }
          }
        }
      }

      final progressPercentage =
          totalLessons > 0 ? (completedLessons / totalLessons * 100) : 0.0;
      final avgComprehension = lessonsWithScores > 0
          ? (totalComprehension / lessonsWithScores)
          : 0.0;

      // Update timetable with progress metrics
      await timetableDoc.reference.update({
        'progressPercentage': progressPercentage,
        'completedLessons': completedLessons,
        'totalLessons': totalLessons,
        'avgComprehension': avgComprehension,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // NEW (HIGH #1): Also update course-level progress
      final courseIdFromTimetable = timetableData['courseId'] as String?;
      if (courseIdFromTimetable != null && courseIdFromTimetable.isNotEmpty) {
        try {
          await _firestore
              .collection('courses')
              .doc(courseIdFromTimetable)
              .update({
            'progressPercentage': progressPercentage,
            'completedLessons': completedLessons,
            'totalLessons': totalLessons,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
          Logger.info('Updated course progress: $progressPercentage%');
        } catch (e) {
          Logger.warning('Failed to update course progress: $e');
        }
      }

      Logger.info(
          'Course progress updated: $completedLessons/$totalLessons (${progressPercentage.toStringAsFixed(1)}%)');
    } catch (e) {
      Logger.error('Error updating course progress: $e');
    }
  }

  /// Get user's progress dashboard
  ///
  /// Returns comprehensive progress metrics across all timetables
  Future<Map<String, dynamic>> getProgressDashboard(String userId) async {
    try {
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        return {
          'totalLessons': 0,
          'completedLessons': 0,
          'progressPercentage': 0.0,
          'onSchedule': true,
          'lessonsAhead': 0,
          'lessonsBehind': 0,
          'avgComprehension': 0.0,
          'weakTopics': <Map<String, dynamic>>[],
        };
      }

      int totalLessons = 0;
      int completedLessons = 0;
      int shouldBeCompleted = 0;
      double totalComprehension = 0.0;
      int lessonsWithScores = 0;
      final weakTopics = <Map<String, dynamic>>[];

      final today = DateTime.now();
      final todayStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      for (final timetableDoc in timetableSnapshot.docs) {
        final timetableData = timetableDoc.data();

        // Support BOTH data structures
        final weeklySchedule =
            timetableData['weeklySchedule'] as List<dynamic>? ?? [];
        final dailyLessons =
            timetableData['dailyLessons'] as List<dynamic>? ?? [];

        // Process weeklySchedule structure
        for (final week in weeklySchedule) {
          final weekMap = week as Map<String, dynamic>;
          final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

          for (final lesson in lessons) {
            final lessonMap = lesson as Map<String, dynamic>;
            final lessonDate = lessonMap['date'] as String?;

            totalLessons++;

            // Check if lesson should be completed by now
            if (lessonDate != null && lessonDate.compareTo(todayStr) < 0) {
              shouldBeCompleted++;
            }

            if (lessonMap['completed'] == true) {
              completedLessons++;
              final score =
                  (lessonMap['comprehensionScore'] as num?)?.toDouble();
              if (score != null) {
                totalComprehension += score;
                lessonsWithScores++;

                // Track weak topics (comprehension < 3.5 out of 5)
                if (score < 3.5) {
                  weakTopics.add({
                    'topic': lessonMap['topicTitle'],
                    'subject': lessonMap['subject'],
                    'comprehensionScore': score,
                    'lessonId': lessonMap['lessonId'],
                  });
                }
              }
            }
          }
        }

        // Process dailyLessons structure
        for (final day in dailyLessons) {
          final dayMap = day as Map<String, dynamic>;
          final dayDate = dayMap['date'] as String?;
          final lessons = dayMap['lessons'] as List<dynamic>? ?? [];

          for (final lesson in lessons) {
            final lessonMap = lesson as Map<String, dynamic>;
            final lessonDate = lessonMap['date'] as String? ?? dayDate;

            totalLessons++;

            // Check if lesson should be completed by now
            if (lessonDate != null && lessonDate.compareTo(todayStr) < 0) {
              shouldBeCompleted++;
            }

            if (lessonMap['completed'] == true) {
              completedLessons++;
              final score =
                  (lessonMap['comprehensionScore'] as num?)?.toDouble();
              if (score != null) {
                totalComprehension += score;
                lessonsWithScores++;

                // Track weak topics (comprehension < 3.5 out of 5)
                if (score < 3.5) {
                  weakTopics.add({
                    'topic': lessonMap['topicTitle'] ?? lessonMap['topic'],
                    'subject': lessonMap['subject'],
                    'comprehensionScore': score,
                    'lessonId': lessonMap['id'] ?? lessonMap['lessonId'],
                  });
                }
              }
            }
          }
        }
      }

      final progressPercentage =
          totalLessons > 0 ? (completedLessons / totalLessons * 100) : 0.0;
      final onSchedule = completedLessons >= shouldBeCompleted;
      final lessonsAhead =
          onSchedule ? (completedLessons - shouldBeCompleted) : 0;
      final lessonsBehind =
          !onSchedule ? (shouldBeCompleted - completedLessons) : 0;
      final avgComprehension = lessonsWithScores > 0
          ? (totalComprehension / lessonsWithScores)
          : 0.0;

      // Sort weak topics by comprehension score (lowest first)
      weakTopics.sort((a, b) => (a['comprehensionScore'] as double)
          .compareTo(b['comprehensionScore'] as double));

      return {
        'totalLessons': totalLessons,
        'completedLessons': completedLessons,
        'progressPercentage': progressPercentage,
        'onSchedule': onSchedule,
        'lessonsAhead': lessonsAhead,
        'lessonsBehind': lessonsBehind,
        'avgComprehension': avgComprehension,
        'weakTopics': weakTopics.take(5).toList(), // Top 5 weak topics
      };
    } catch (e) {
      Logger.error('Error getting progress dashboard: $e');
      return {
        'totalLessons': 0,
        'completedLessons': 0,
        'progressPercentage': 0.0,
        'onSchedule': true,
        'lessonsAhead': 0,
        'lessonsBehind': 0,
        'avgComprehension': 0.0,
        'weakTopics': <Map<String, dynamic>>[],
      };
    }
  }
}

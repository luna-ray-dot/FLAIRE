import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Study Session Service - Maintains Continuity Across Components
///
/// Provides real-time session tracking across lessons, flashcards, and exams:
/// - Unified session state management
/// - Cross-component progress synchronization
/// - "Resume where you left off" functionality
/// - Session analytics and insights
///
/// This enables seamless user experience:
/// Lesson → Pause → Resume → Flashcards → Exam (all connected)
class StudySessionService {
  final FirebaseFirestore _firestore;
  Timer? _autoSaveTimer;
  String? _activeSessionId;

  StudySessionService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Start a new study session
  ///
  /// Creates a session document and begins tracking progress
  Future<String> startSession({
    required String userId,
    required String courseId,
    String? lessonId,
    String? queueId,
    String? examId,
  }) async {
    try {
      // Check if there's already an active session
      final existingSession = await getActiveSession(userId);
      if (existingSession != null) {
        Logger.info(
            'Resuming existing session: ${existingSession['sessionId']}');
        _activeSessionId = existingSession['sessionId'] as String;
        await _updateSessionActivity(_activeSessionId!);
        return _activeSessionId!;
      }

      // Create new session
      final sessionRef = _firestore.collection('study_sessions').doc();
      final sessionId = sessionRef.id;
      _activeSessionId = sessionId;

      final sessionData = {
        'sessionId': sessionId,
        'userId': userId,
        'courseId': courseId,
        'startTime': FieldValue.serverTimestamp(),
        'lastActiveTime': FieldValue.serverTimestamp(),
        'status': 'active',

        // Determine initial component
        'currentComponent': lessonId != null
            ? 'lesson'
            : queueId != null
                ? 'flashcard'
                : examId != null
                    ? 'exam'
                    : 'lesson',

        // Component-specific states
        'lessonProgress': lessonId != null
            ? {
                'lessonId': lessonId,
                'completionPercentage': 0,
                'timeSpentMinutes': 0,
                'lastPosition': null,
                'startedAt': FieldValue.serverTimestamp(),
              }
            : null,

        'flashcardProgress': queueId != null
            ? {
                'queueId': queueId,
                'totalCards': 0,
                'completedCards': 0,
                'currentCardIndex': 0,
                'correctAnswers': 0,
                'incorrectAnswers': 0,
                'accuracyRate': 0.0,
                'startedAt': FieldValue.serverTimestamp(),
              }
            : null,

        'examProgress': examId != null
            ? {
                'examId': examId,
                'totalQuestions': 0,
                'answeredQuestions': 0,
                'currentQuestionIndex': 0,
                'startedAt': FieldValue.serverTimestamp(),
              }
            : null,

        // Session metadata
        'totalTimeMinutes': 0,
        'componentsUsed': <String>[],
        'transitions': <Map<String, dynamic>>[],

        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await sessionRef.set(sessionData);

      // Start auto-save timer (updates every 30 seconds)
      _startAutoSave(sessionId);

      Logger.info('Started new study session: $sessionId');
      return sessionId;
    } catch (e, stackTrace) {
      Logger.error('Error starting study session: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Get the current active session for a user
  Future<Map<String, dynamic>?> getActiveSession(String userId) async {
    try {
      final query = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .orderBy('lastActiveTime', descending: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        return null;
      }

      return query.docs.first.data();
    } catch (e) {
      Logger.error('Error getting active session: $e');
      return null;
    }
  }

  /// Update lesson progress within the session
  Future<void> updateLessonProgress({
    required String sessionId,
    required String lessonId,
    String? topic,
    int? completionPercentage,
    int? timeSpentMinutes,
    String? lastPosition,
  }) async {
    try {
      final updates = <String, dynamic>{
        'currentComponent': 'lesson',
        'lastActiveTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (lessonId != null ||
          topic != null ||
          completionPercentage != null ||
          timeSpentMinutes != null ||
          lastPosition != null) {
        final lessonProgress = <String, dynamic>{};
        if (lessonId != null) lessonProgress['lessonId'] = lessonId;
        if (topic != null) lessonProgress['topic'] = topic;
        if (completionPercentage != null) {
          lessonProgress['completionPercentage'] = completionPercentage;
        }
        if (timeSpentMinutes != null) {
          lessonProgress['timeSpentMinutes'] = timeSpentMinutes;
        }
        if (lastPosition != null) lessonProgress['lastPosition'] = lastPosition;

        updates['lessonProgress'] = lessonProgress;
      }

      await _firestore
          .collection('study_sessions')
          .doc(sessionId)
          .update(updates);

      Logger.info('Updated lesson progress for session: $sessionId');
    } catch (e) {
      Logger.error('Error updating lesson progress: $e');
    }
  }

  /// Update flashcard progress within the session
  Future<void> updateFlashcardProgress({
    required String sessionId,
    required String queueId,
    int? totalCards,
    int? completedCards,
    int? currentCardIndex,
    int? correctAnswers,
    int? incorrectAnswers,
  }) async {
    try {
      final flashcardProgress = <String, dynamic>{
        'queueId': queueId,
      };

      if (totalCards != null) flashcardProgress['totalCards'] = totalCards;
      if (completedCards != null) {
        flashcardProgress['completedCards'] = completedCards;
      }
      if (currentCardIndex != null) {
        flashcardProgress['currentCardIndex'] = currentCardIndex;
      }
      if (correctAnswers != null) {
        flashcardProgress['correctAnswers'] = correctAnswers;
      }
      if (incorrectAnswers != null) {
        flashcardProgress['incorrectAnswers'] = incorrectAnswers;
      }

      // Calculate accuracy rate
      if (correctAnswers != null && incorrectAnswers != null) {
        final total = correctAnswers + incorrectAnswers;
        final accuracy = total > 0 ? correctAnswers / total : 0.0;
        flashcardProgress['accuracyRate'] = accuracy;
      }

      await _firestore.collection('study_sessions').doc(sessionId).update({
        'currentComponent': 'flashcard',
        'flashcardProgress': flashcardProgress,
        'lastActiveTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Updated flashcard progress for session: $sessionId');
    } catch (e) {
      Logger.error('Error updating flashcard progress: $e');
    }
  }

  /// Update exam progress within the session
  Future<void> updateExamProgress({
    required String sessionId,
    required String examId,
    int? totalQuestions,
    int? answeredQuestions,
    int? currentQuestionIndex,
  }) async {
    try {
      final examProgress = <String, dynamic>{
        'examId': examId,
      };

      if (totalQuestions != null) {
        examProgress['totalQuestions'] = totalQuestions;
      }
      if (answeredQuestions != null) {
        examProgress['answeredQuestions'] = answeredQuestions;
      }
      if (currentQuestionIndex != null) {
        examProgress['currentQuestionIndex'] = currentQuestionIndex;
      }

      await _firestore.collection('study_sessions').doc(sessionId).update({
        'currentComponent': 'exam',
        'examProgress': examProgress,
        'lastActiveTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Updated exam progress for session: $sessionId');
    } catch (e) {
      Logger.error('Error updating exam progress: $e');
    }
  }

  /// Record a transition between components (e.g., lesson → flashcard)
  Future<void> recordTransition({
    required String sessionId,
    required String fromComponent,
    required String toComponent,
  }) async {
    try {
      final transition = {
        'from': fromComponent,
        'to': toComponent,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('study_sessions').doc(sessionId).update({
        'transitions': FieldValue.arrayUnion([transition]),
        'componentsUsed': FieldValue.arrayUnion([toComponent]),
        'lastActiveTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Recorded transition: $fromComponent → $toComponent');
    } catch (e) {
      Logger.error('Error recording transition: $e');
    }
  }

  /// Pause the current session
  Future<void> pauseSession(String sessionId) async {
    try {
      await _firestore.collection('study_sessions').doc(sessionId).update({
        'status': 'paused',
        'pausedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Stop auto-save timer
      _stopAutoSave();

      Logger.info('Paused session: $sessionId');
    } catch (e) {
      Logger.error('Error pausing session: $e');
    }
  }

  /// Resume a paused session
  Future<void> resumeSession(String sessionId) async {
    try {
      await _firestore.collection('study_sessions').doc(sessionId).update({
        'status': 'active',
        'resumedAt': FieldValue.serverTimestamp(),
        'lastActiveTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _activeSessionId = sessionId;

      // Restart auto-save timer
      _startAutoSave(sessionId);

      Logger.info('Resumed session: $sessionId');
    } catch (e) {
      Logger.error('Error resuming session: $e');
    }
  }

  /// Complete the session and calculate final statistics
  Future<Map<String, dynamic>> completeSession(String sessionId) async {
    try {
      // Get session data
      final sessionDoc =
          await _firestore.collection('study_sessions').doc(sessionId).get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final sessionData = sessionDoc.data()!;
      final startTime = (sessionData['startTime'] as Timestamp).toDate();
      final endTime = DateTime.now();
      final totalMinutes = endTime.difference(startTime).inMinutes;

      // Calculate session statistics
      final stats = {
        'totalTimeMinutes': totalMinutes,
        'componentsUsed': sessionData['componentsUsed'] ?? [],
        'transitionsCount': (sessionData['transitions'] as List?)?.length ?? 0,
      };

      // Add component-specific stats
      if (sessionData['lessonProgress'] != null) {
        final lessonProgress =
            sessionData['lessonProgress'] as Map<String, dynamic>;
        stats['lessonCompletionPercentage'] =
            lessonProgress['completionPercentage'] ?? 0;
      }

      if (sessionData['flashcardProgress'] != null) {
        final flashcardProgress =
            sessionData['flashcardProgress'] as Map<String, dynamic>;
        stats['flashcardsCompleted'] = flashcardProgress['completedCards'] ?? 0;
        stats['flashcardAccuracy'] = flashcardProgress['accuracyRate'] ?? 0.0;
      }

      if (sessionData['examProgress'] != null) {
        final examProgress =
            sessionData['examProgress'] as Map<String, dynamic>;
        stats['examQuestionsAnswered'] = examProgress['answeredQuestions'] ?? 0;
      }

      // Update session
      await _firestore.collection('study_sessions').doc(sessionId).update({
        'status': 'completed',
        'endTime': FieldValue.serverTimestamp(),
        'totalTimeMinutes': totalMinutes,
        'statistics': stats,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Stop auto-save timer
      _stopAutoSave();
      _activeSessionId = null;

      Logger.info('Completed session: $sessionId (${totalMinutes}min)');
      return stats;
    } catch (e, stackTrace) {
      Logger.error('Error completing session: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Get session resume data (where user left off)
  Future<Map<String, dynamic>?> getResumeData(String userId) async {
    try {
      final session = await getActiveSession(userId);
      if (session == null) return null;

      final currentComponent = session['currentComponent'] as String?;
      final resumeData = <String, dynamic>{
        'sessionId': session['sessionId'],
        'currentComponent': currentComponent,
      };

      // Add component-specific resume data
      switch (currentComponent) {
        case 'lesson':
          final lessonProgress =
              session['lessonProgress'] as Map<String, dynamic>?;
          if (lessonProgress != null) {
            resumeData['lessonId'] = lessonProgress['lessonId'];
            resumeData['topic'] = lessonProgress['topic'];
            resumeData['completionPercentage'] =
                lessonProgress['completionPercentage'];
            resumeData['lastPosition'] = lessonProgress['lastPosition'];
          }
          break;

        case 'flashcard':
          final flashcardProgress =
              session['flashcardProgress'] as Map<String, dynamic>?;
          if (flashcardProgress != null) {
            resumeData['queueId'] = flashcardProgress['queueId'];
            resumeData['currentCardIndex'] =
                flashcardProgress['currentCardIndex'];
            resumeData['completedCards'] = flashcardProgress['completedCards'];
            resumeData['totalCards'] = flashcardProgress['totalCards'];
          }
          break;

        case 'exam':
          final examProgress = session['examProgress'] as Map<String, dynamic>?;
          if (examProgress != null) {
            resumeData['examId'] = examProgress['examId'];
            resumeData['currentQuestionIndex'] =
                examProgress['currentQuestionIndex'];
            resumeData['answeredQuestions'] = examProgress['answeredQuestions'];
          }
          break;
      }

      return resumeData;
    } catch (e) {
      Logger.error('Error getting resume data: $e');
      return null;
    }
  }

  /// Get session analytics for a user
  Future<Map<String, dynamic>> getSessionAnalytics({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'completed');

      if (startDate != null) {
        query = query.where('startTime',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('startTime',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final sessionsSnapshot = await query.get();
      final sessions = sessionsSnapshot.docs.map((doc) => doc.data()).toList();

      // Calculate aggregate statistics
      int totalSessions = sessions.length;
      int totalMinutes = 0;
      int totalLessons = 0;
      int totalFlashcards = 0;
      int totalExams = 0;
      double avgFlashcardAccuracy = 0.0;
      int flashcardSessionCount = 0;

      for (final session in sessions) {
        totalMinutes += (session['totalTimeMinutes'] as int?) ?? 0;

        final components = session['componentsUsed'] as List? ?? [];
        if (components.contains('lesson')) totalLessons++;
        if (components.contains('flashcard')) totalFlashcards++;
        if (components.contains('exam')) totalExams++;

        final stats = session['statistics'] as Map<String, dynamic>?;
        if (stats != null && stats['flashcardAccuracy'] != null) {
          avgFlashcardAccuracy += stats['flashcardAccuracy'] as double;
          flashcardSessionCount++;
        }
      }

      if (flashcardSessionCount > 0) {
        avgFlashcardAccuracy /= flashcardSessionCount;
      }

      return {
        'totalSessions': totalSessions,
        'totalStudyMinutes': totalMinutes,
        'totalStudyHours': (totalMinutes / 60).round(),
        'averageSessionMinutes':
            totalSessions > 0 ? (totalMinutes / totalSessions).round() : 0,
        'lessonsStudied': totalLessons,
        'flashcardsCompleted': totalFlashcards,
        'examsCompleted': totalExams,
        'averageFlashcardAccuracy': (avgFlashcardAccuracy * 100).round(),
        'mostUsedComponent': _getMostUsedComponent(sessions),
      };
    } catch (e, stackTrace) {
      Logger.error('Error getting session analytics: $e\n$stackTrace');
      return {
        'totalSessions': 0,
        'totalStudyMinutes': 0,
        'error': e.toString(),
      };
    }
  }

  /// Get the most used component from sessions
  String _getMostUsedComponent(List<Map<String, dynamic>> sessions) {
    final componentCounts = <String, int>{
      'lesson': 0,
      'flashcard': 0,
      'exam': 0,
    };

    for (final session in sessions) {
      final components = session['componentsUsed'] as List? ?? [];
      for (final component in components) {
        componentCounts[component as String] =
            (componentCounts[component] ?? 0) + 1;
      }
    }

    String mostUsed = 'lesson';
    int maxCount = 0;
    componentCounts.forEach((component, count) {
      if (count > maxCount) {
        maxCount = count;
        mostUsed = component;
      }
    });

    return mostUsed;
  }

  /// Start auto-save timer (updates session every 30 seconds)
  void _startAutoSave(String sessionId) {
    _stopAutoSave(); // Stop any existing timer

    _autoSaveTimer = Timer.periodic(Duration(seconds: 30), (timer) {
      _updateSessionActivity(sessionId);
    });

    Logger.info('Started auto-save timer for session: $sessionId');
  }

  /// Stop auto-save timer
  void _stopAutoSave() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
  }

  /// Update session activity timestamp
  Future<void> _updateSessionActivity(String sessionId) async {
    try {
      await _firestore.collection('study_sessions').doc(sessionId).update({
        'lastActiveTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Silently fail - don't interrupt user experience
      Logger.error('Error updating session activity: $e');
    }
  }

  /// Cleanup method to stop timers when service is disposed
  void dispose() {
    _stopAutoSave();
  }
}

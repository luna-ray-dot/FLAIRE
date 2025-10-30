import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../models/student_profile.dart';
import '../models/flashcard_session.dart';
import '../models/course.dart';
import '../models/exam.dart';
import '../models/failed_question.dart';
import '../models/presence.dart';

/// Comprehensive database service for all Firestore operations
class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  // ============================================================================
  // STUDENT PROFILES
  // ============================================================================

  /// Save student profile
  Future<Result<void>> saveStudentProfile(StudentProfile profile) async {
    try {
      print(
          '🗄️ DATABASE: saveStudentProfile called for profileId: ${profile.id}');
      print('🗄️ DATABASE: userId: ${profile.userId}');
      print('🗄️ DATABASE: Converting profile to Firestore format...');

      final firestoreData = profile.toFirestore();
      print(
          '🗄️ DATABASE: Firestore data prepared: ${firestoreData.keys.toList()}');

      print(
          '🗄️ DATABASE: Writing to Firestore collection: student_profiles, doc: ${profile.id}');
      await _firestore
          .collection('student_profiles')
          .doc(profile.id)
          .set(firestoreData);

      print('✅ DATABASE: Student profile saved successfully: ${profile.id}');
      _errorHandler.logInfo('Student profile saved: ${profile.id}');
      return Result.success(null);
    } catch (e) {
      print('❌ DATABASE: Failed to save student profile: $e');
      print('📚 DATABASE: Stack trace: ${StackTrace.current}');
      _errorHandler.handleError(e, context: 'Save student profile');
      return Result.error('Failed to save student profile: $e');
    }
  }

  /// Get student profile by user ID
  Future<Result<StudentProfile?>> getStudentProfile(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('student_profiles')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return Result.success(null);
      }

      final profile = StudentProfile.fromFirestore(querySnapshot.docs.first);
      return Result.success(profile);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get student profile');
      return Result.error('Failed to get student profile: $e');
    }
  }

  /// Update student profile
  Future<Result<void>> updateStudentProfile(
      String profileId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.fromDate(DateTime.now());
      await _firestore
          .collection('student_profiles')
          .doc(profileId)
          .update(updates);

      _errorHandler.logInfo('Student profile updated: $profileId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Update student profile');
      return Result.error('Failed to update student profile: $e');
    }
  }

  // ============================================================================
  // COURSES
  // ============================================================================

  /// Save course
  Future<Result<void>> saveCourse(Course course) async {
    try {
      await _firestore
          .collection('courses')
          .doc(course.id)
          .set(course.toFirestore());

      _errorHandler.logInfo('Course saved: ${course.id}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save course');
      return Result.error('Failed to save course: $e');
    }
  }

  /// Get courses by user ID
  Future<Result<List<Course>>> getCoursesByUser(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final courses =
          querySnapshot.docs.map((doc) => Course.fromFirestore(doc)).toList();

      return Result.success(courses);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get courses by user');
      return Result.error('Failed to get courses: $e');
    }
  }

  /// Get course by ID
  Future<Result<Course?>> getCourseById(String courseId) async {
    try {
      final doc = await _firestore.collection('courses').doc(courseId).get();

      if (!doc.exists) {
        return Result.success(null);
      }

      final course = Course.fromFirestore(doc);
      return Result.success(course);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get course by ID');
      return Result.error('Failed to get course: $e');
    }
  }

  // ============================================================================
  // FLASHCARD SESSIONS
  // ============================================================================

  /// Save flashcard session
  Future<Result<void>> saveFlashcardSession(FlashcardSession session) async {
    try {
      await _firestore
          .collection('flashcard_sessions')
          .doc(session.id)
          .set(session.toFirestore());

      _errorHandler.logInfo('Flashcard session saved: ${session.id}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save flashcard session');
      return Result.error('Failed to save flashcard session: $e');
    }
  }

  // ============================================================================
  // FLASHCARD BOOKMARKS
  // ============================================================================

  /// Create or update a bookmark for a flashcard within a session
  Future<Result<void>> setFlashcardBookmark({
    required String userId,
    required String sessionId,
    required String flashcardId,
    required String subject,
    required String topic,
  }) async {
    try {
      final docId = '${userId}_${sessionId}_$flashcardId';
      await _firestore.collection('flashcard_bookmarks').doc(docId).set({
        'userId': userId,
        'sessionId': sessionId,
        'flashcardId': flashcardId,
        'subject': subject,
        'topic': topic,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _errorHandler.logInfo('Flashcard bookmark saved: $docId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Set flashcard bookmark');
      return Result.error('Failed to bookmark flashcard: $e');
    }
  }

  /// Remove a bookmark for a flashcard within a session
  Future<Result<void>> removeFlashcardBookmark({
    required String userId,
    required String sessionId,
    required String flashcardId,
  }) async {
    try {
      final docId = '${userId}_${sessionId}_$flashcardId';
      await _firestore.collection('flashcard_bookmarks').doc(docId).delete();
      _errorHandler.logInfo('Flashcard bookmark removed: $docId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Remove flashcard bookmark');
      return Result.error('Failed to remove flashcard bookmark: $e');
    }
  }

  /// List bookmarks for a user and optional session
  Future<Result<List<Map<String, dynamic>>>> listFlashcardBookmarks({
    required String userId,
    String? sessionId,
  }) async {
    try {
      Query col = _firestore
          .collection('flashcard_bookmarks')
          .where('userId', isEqualTo: userId);
      if (sessionId != null && sessionId.isNotEmpty) {
        col = col.where('sessionId', isEqualTo: sessionId);
      }
      final snap = await col.orderBy('updatedAt', descending: true).get();
      final list = snap.docs
          .map((d) => {
                'id': d.id,
                ...d.data() as Map<String, dynamic>,
              })
          .toList();
      return Result.success(list);
    } catch (e) {
      _errorHandler.handleError(e, context: 'List flashcard bookmarks');
      return Result.error('Failed to list bookmarks: $e');
    }
  }

  /// Get flashcard sessions by user ID
  Future<Result<List<FlashcardSession>>> getFlashcardSessionsByUser(
      String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('flashcard_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final sessions = querySnapshot.docs
          .map((doc) => FlashcardSession.fromFirestore(doc))
          .toList();

      return Result.success(sessions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get flashcard sessions by user');
      return Result.error('Failed to get flashcard sessions: $e');
    }
  }

  /// Get active flashcard session by user ID
  Future<Result<FlashcardSession?>> getActiveFlashcardSession(
      String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('flashcard_sessions')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return Result.success(null);
      }

      final session = FlashcardSession.fromFirestore(querySnapshot.docs.first);
      return Result.success(session);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get active flashcard session');
      return Result.error('Failed to get active flashcard session: $e');
    }
  }

  /// Get flashcard session by ID
  Future<Result<FlashcardSession?>> getFlashcardSessionById(
      String sessionId) async {
    try {
      final doc = await _firestore
          .collection('flashcard_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) {
        return Result.success(null);
      }

      final session = FlashcardSession.fromFirestore(doc);
      return Result.success(session);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get flashcard session by ID');
      return Result.error('Failed to get flashcard session: $e');
    }
  }

  /// Update flashcard session
  Future<Result<void>> updateFlashcardSession(
      String sessionId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.fromDate(DateTime.now());
      await _firestore
          .collection('flashcard_sessions')
          .doc(sessionId)
          .update(updates);

      _errorHandler.logInfo('Flashcard session updated: $sessionId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Update flashcard session');
      return Result.error('Failed to update flashcard session: $e');
    }
  }

  // ============================================================================
  // EXAMS
  // ============================================================================

  /// Save exam
  Future<Result<void>> saveExam(Exam exam) async {
    try {
      await _firestore.collection('exams').doc(exam.id).set(exam.toFirestore());

      _errorHandler.logInfo('Exam saved: ${exam.id}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save exam');
      return Result.error('Failed to save exam: $e');
    }
  }

  /// Get exams by user ID
  Future<Result<List<Exam>>> getExamsByUser(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final exams =
          querySnapshot.docs.map((doc) => Exam.fromFirestore(doc)).toList();

      return Result.success(exams);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get exams by user');
      return Result.error('Failed to get exams: $e');
    }
  }

  /// Get exam by ID
  Future<Result<Exam?>> getExamById(String examId) async {
    try {
      final doc = await _firestore.collection('exams').doc(examId).get();

      if (!doc.exists) {
        return Result.success(null);
      }

      final exam = Exam.fromFirestore(doc);
      return Result.success(exam);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get exam by ID');
      return Result.error('Failed to get exam: $e');
    }
  }

  /// Stream exam by ID (real-time updates)
  Stream<Exam?> streamExamById(String examId) {
    return _firestore.collection('exams').doc(examId).snapshots().map((doc) {
      if (!doc.exists) return null;
      try {
        return Exam.fromFirestore(doc);
      } catch (e, st) {
        _errorHandler.handleError(e,
            stackTrace: st, context: 'Stream exam by ID');
        return null;
      }
    });
  }

  /// Update exam fields (partial update)
  Future<Result<void>> updateExamFields(
    String examId,
    Map<String, dynamic> updates,
  ) async {
    try {
      updates['updatedAt'] = Timestamp.fromDate(DateTime.now());
      await _firestore.collection('exams').doc(examId).update(updates);
      _errorHandler.logInfo('Exam updated: $examId', additionalData: updates);
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Update exam fields', additionalData: updates);
      return Result.error('Failed to update exam: $e');
    }
  }

  /// Add a question to an exam (atomic)
  Future<Result<void>> addQuestionToExam(
      String examId, ExamQuestion question) async {
    try {
      // Ensure question ID
      final qId = question.id.isEmpty
          ? _firestore.collection('exams').doc().id
          : question.id;
      await _firestore.runTransaction((txn) async {
        final ref = _firestore.collection('exams').doc(examId);
        final snap = await txn.get(ref);
        if (!snap.exists) {
          throw Exception('Exam not found');
        }
        final data = snap.data() as Map<String, dynamic>;
        final existing = List<Map<String, dynamic>>.from(
          (data['questions'] as List?)?.cast<Map<String, dynamic>>() ??
              <Map<String, dynamic>>[],
        );
        existing.add(question.copyWith(id: qId).toMap());
        txn.update(ref, {
          'questions': existing,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      });
      _errorHandler.logInfo('Question added to exam: $examId',
          additionalData: {'questionId': question.id});
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Add question to exam', additionalData: {'examId': examId});
      return Result.error('Failed to add question: $e');
    }
  }

  /// Add multiple questions to an exam (atomic, single transaction)
  Future<Result<void>> addQuestionsToExam(
      String examId, List<ExamQuestion> questions) async {
    try {
      if (questions.isEmpty) {
        return Result.success(null);
      }
      await _firestore.runTransaction((txn) async {
        final ref = _firestore.collection('exams').doc(examId);
        final snap = await txn.get(ref);
        if (!snap.exists) {
          throw Exception('Exam not found');
        }
        final data = snap.data() as Map<String, dynamic>;
        final existing = List<Map<String, dynamic>>.from(
          (data['questions'] as List?)?.cast<Map<String, dynamic>>() ??
              <Map<String, dynamic>>[],
        );
        // Ensure IDs and append in order
        final newMapped = questions.map((q) {
          final ensuredId =
              (q.id.isEmpty) ? _firestore.collection('exams').doc().id : q.id;
          return q.copyWith(id: ensuredId).toMap();
        }).toList();
        existing.addAll(newMapped);
        txn.update(ref, {
          'questions': existing,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      });
      _errorHandler.logInfo('Questions batch-added to exam: $examId',
          additionalData: {'count': questions.length});
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Add questions to exam',
          additionalData: {'examId': examId, 'count': questions.length});
      return Result.error('Failed to add questions: $e');
    }
  }

  /// Update a question in an exam by matching ID
  Future<Result<void>> updateQuestionInExam(
      String examId, ExamQuestion question) async {
    try {
      await _firestore.runTransaction((txn) async {
        final ref = _firestore.collection('exams').doc(examId);
        final snap = await txn.get(ref);
        if (!snap.exists) {
          throw Exception('Exam not found');
        }
        final data = snap.data() as Map<String, dynamic>;
        final existing = List<Map<String, dynamic>>.from(
          (data['questions'] as List?)?.cast<Map<String, dynamic>>() ??
              <Map<String, dynamic>>[],
        );
        final idx = existing.indexWhere((q) => (q['id'] ?? '') == question.id);
        if (idx == -1) {
          throw Exception('Question not found');
        }
        existing[idx] = question.toMap();
        txn.update(ref, {
          'questions': existing,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      });
      _errorHandler.logInfo('Question updated in exam: $examId',
          additionalData: {'questionId': question.id});
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Update question in exam',
          additionalData: {'examId': examId, 'questionId': question.id});
      return Result.error('Failed to update question: $e');
    }
  }

  /// Delete a question from an exam by ID
  Future<Result<void>> deleteQuestionFromExam(
      String examId, String questionId) async {
    try {
      await _firestore.runTransaction((txn) async {
        final ref = _firestore.collection('exams').doc(examId);
        final snap = await txn.get(ref);
        if (!snap.exists) {
          throw Exception('Exam not found');
        }
        final data = snap.data() as Map<String, dynamic>;
        final existing = List<Map<String, dynamic>>.from(
          (data['questions'] as List?)?.cast<Map<String, dynamic>>() ??
              <Map<String, dynamic>>[],
        );
        existing.removeWhere((q) => (q['id'] ?? '') == questionId);
        txn.update(ref, {
          'questions': existing,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      });
      _errorHandler.logInfo('Question deleted from exam: $examId',
          additionalData: {'questionId': questionId});
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Delete question from exam',
          additionalData: {'examId': examId, 'questionId': questionId});
      return Result.error('Failed to delete question: $e');
    }
  }

  // ============================================================================
  // FAILED QUESTIONS
  // ============================================================================

  /// Save failed question
  Future<Result<void>> saveFailedQuestion(FailedQuestion failedQuestion) async {
    try {
      await _firestore
          .collection('failed_questions')
          .doc(failedQuestion.id)
          .set(failedQuestion.toFirestore());

      _errorHandler.logInfo('Failed question saved: ${failedQuestion.id}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save failed question');
      return Result.error('Failed to save failed question: $e');
    }
  }

  /// Get failed questions by user ID
  Future<Result<List<FailedQuestion>>> getFailedQuestionsByUser(
      String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('failed_questions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final failedQuestions = querySnapshot.docs
          .map((doc) => FailedQuestion.fromFirestore(doc))
          .toList();

      return Result.success(failedQuestions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get failed questions by user');
      return Result.error('Failed to get failed questions: $e');
    }
  }

  /// Get failed questions by subject
  Future<Result<List<FailedQuestion>>> getFailedQuestionsBySubject(
      String userId, String subject) async {
    try {
      final querySnapshot = await _firestore
          .collection('failed_questions')
          .where('userId', isEqualTo: userId)
          .where('subject', isEqualTo: subject)
          .orderBy('createdAt', descending: true)
          .get();

      final failedQuestions = querySnapshot.docs
          .map((doc) => FailedQuestion.fromFirestore(doc))
          .toList();

      return Result.success(failedQuestions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get failed questions by subject');
      return Result.error('Failed to get failed questions by subject: $e');
    }
  }

  /// Update failed question
  Future<Result<void>> updateFailedQuestion(
      String failedQuestionId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.fromDate(DateTime.now());
      await _firestore
          .collection('failed_questions')
          .doc(failedQuestionId)
          .update(updates);

      _errorHandler.logInfo('Failed question updated: $failedQuestionId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Update failed question');
      return Result.error('Failed to update failed question: $e');
    }
  }

  /// Delete failed question
  Future<Result<void>> deleteFailedQuestion(String failedQuestionId) async {
    try {
      await _firestore
          .collection('failed_questions')
          .doc(failedQuestionId)
          .delete();

      _errorHandler.logInfo('Failed question deleted: $failedQuestionId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Delete failed question');
      return Result.error('Failed to delete failed question: $e');
    }
  }

  // ============================================================================
  // REVIEW SESSIONS
  // ============================================================================

  /// Save review session
  Future<Result<void>> saveReviewSession(
      Map<String, dynamic> reviewSession) async {
    try {
      reviewSession['createdAt'] = Timestamp.fromDate(DateTime.now());
      reviewSession['updatedAt'] = Timestamp.fromDate(DateTime.now());

      await _firestore
          .collection('review_sessions')
          .doc(reviewSession['id'])
          .set(reviewSession);

      _errorHandler.logInfo('Review session saved: ${reviewSession['id']}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save review session');
      return Result.error('Failed to save review session: $e');
    }
  }

  /// Get review sessions by user ID
  Future<Result<List<Map<String, dynamic>>>> getReviewSessionsByUser(
      String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('review_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final reviewSessions = querySnapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();

      return Result.success(reviewSessions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get review sessions by user');
      return Result.error('Failed to get review sessions: $e');
    }
  }

  // ============================================================================
  // TIMETABLES
  // ============================================================================

  /// Save timetable
  Future<Result<void>> saveTimetable(Map<String, dynamic> timetable) async {
    try {
      timetable['createdAt'] = Timestamp.fromDate(DateTime.now());
      timetable['updatedAt'] = Timestamp.fromDate(DateTime.now());

      await _firestore
          .collection('timetables')
          .doc(timetable['id'])
          .set(timetable);

      _errorHandler.logInfo('Timetable saved: ${timetable['id']}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save timetable');
      return Result.error('Failed to save timetable: $e');
    }
  }

  /// Get timetables by user ID
  Future<Result<List<Map<String, dynamic>>>> getTimetablesByUser(
      String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('timetables')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final timetables = querySnapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();

      return Result.success(timetables);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get timetables by user');
      return Result.error('Failed to get timetables: $e');
    }
  }

  // ============================================================================
  // ANALYTICS AND STATISTICS
  // ============================================================================

  /// Get user study statistics
  Future<Result<Map<String, dynamic>>> getUserStudyStatistics(
      String userId) async {
    try {
      // Get flashcard sessions
      final sessionsResult = await getFlashcardSessionsByUser(userId);
      if (sessionsResult.isError) {
        return Result.error(sessionsResult.errorMessage!);
      }

      final sessions = sessionsResult.data!;
      final completedSessions =
          sessions.where((s) => s.status == 'completed').toList();

      // Calculate statistics
      final totalSessions = completedSessions.length;
      final totalStudyTime = completedSessions.fold<int>(
          0, (acc, session) => acc + session.timeSpent);
      final averageAccuracy = completedSessions.isEmpty
          ? 0.0
          : completedSessions.fold<double>(
                  0, (acc, session) => acc + session.accuracy) /
              completedSessions.length;

      final totalCards = completedSessions.fold<int>(
          0, (acc, session) => acc + session.totalCards);
      final totalCorrect = completedSessions.fold<int>(
          0, (acc, session) => acc + session.correctAnswers);

      // Get failed questions
      final failedQuestionsResult = await getFailedQuestionsByUser(userId);
      if (failedQuestionsResult.isError) {
        return Result.error(failedQuestionsResult.errorMessage!);
      }

      final failedQuestions = failedQuestionsResult.data!;
      final uniqueFailedTopics =
          failedQuestions.map((f) => f.topic).toSet().length;

      final statistics = {
        'totalSessions': totalSessions,
        'totalStudyTime': totalStudyTime,
        'averageAccuracy': averageAccuracy,
        'totalCards': totalCards,
        'totalCorrect': totalCorrect,
        'totalFailed': failedQuestions.length,
        'uniqueFailedTopics': uniqueFailedTopics,
        'studyStreak': _calculateStudyStreak(completedSessions),
        'lastStudyDate': completedSessions.isNotEmpty
            ? completedSessions.first.createdAt
            : null,
      };

      return Result.success(statistics);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get user study statistics');
      return Result.error('Failed to get study statistics: $e');
    }
  }

  /// Calculate study streak
  int _calculateStudyStreak(List<FlashcardSession> sessions) {
    if (sessions.isEmpty) return 0;

    // Sort sessions by date
    sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    int streak = 0;
    DateTime currentDate = DateTime.now();

    for (final session in sessions) {
      final sessionDate = DateTime(session.createdAt.year,
          session.createdAt.month, session.createdAt.day);
      final expectedDate =
          DateTime(currentDate.year, currentDate.month, currentDate.day);

      if (sessionDate.isAtSameMomentAs(expectedDate)) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else if (sessionDate.isBefore(expectedDate)) {
        break;
      }
    }

    return streak;
  }

  // ============================================================================
  // BATCH OPERATIONS
  // ============================================================================

  /// Save multiple documents in a batch
  Future<Result<void>> saveBatch(List<Map<String, dynamic>> documents) async {
    try {
      final batch = _firestore.batch();

      for (final doc in documents) {
        final docRef = _firestore.collection(doc['collection']).doc(doc['id']);
        batch.set(docRef, doc['data']);
      }

      await batch.commit();

      _errorHandler.logInfo('Batch saved: ${documents.length} documents');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save batch');
      return Result.error('Failed to save batch: $e');
    }
  }

  /// Delete multiple documents in a batch
  Future<Result<void>> deleteBatch(
      List<Map<String, String>> documentIds) async {
    try {
      final batch = _firestore.batch();

      for (final doc in documentIds) {
        final docRef =
            _firestore.collection(doc['collection']!).doc(doc['id']!);
        batch.delete(docRef);
      }

      await batch.commit();

      _errorHandler.logInfo('Batch deleted: ${documentIds.length} documents');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Delete batch');
      return Result.error('Failed to delete batch: $e');
    }
  }

  // ============================================================================
  // PRESENCE (Collaborative Editing)
  // ============================================================================

  /// Join presence for an exam editor
  Future<Result<void>> setExamPresence({
    required String examId,
    required PresenceParticipant participant,
  }) async {
    try {
      final ref = _firestore
          .collection('exams')
          .doc(examId)
          .collection('presence')
          .doc(participant.userId);
      await ref.set({
        ...participant.toFirestore(),
        'lastSeen': FieldValue.serverTimestamp(),
        'active': true,
      }, SetOptions(merge: true));
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Set exam presence');
      return Result.error('Failed to set presence: $e');
    }
  }

  /// Heartbeat to keep presence alive
  Future<Result<void>> updateExamPresenceHeartbeat({
    required String examId,
    required String userId,
  }) async {
    try {
      final ref = _firestore
          .collection('exams')
          .doc(examId)
          .collection('presence')
          .doc(userId);
      await ref.update({
        'lastSeen': FieldValue.serverTimestamp(),
        'active': true,
      });
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Presence heartbeat');
      return Result.error('Failed to update presence: $e');
    }
  }

  /// Stream presence participants for an exam
  Stream<List<PresenceParticipant>> streamExamPresence(String examId) {
    return _firestore
        .collection('exams')
        .doc(examId)
        .collection('presence')
        .orderBy('lastSeen', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((d) => PresenceParticipant.fromFirestore(d))
            .toList());
  }

  /// Leave presence
  Future<Result<void>> removeExamPresence({
    required String examId,
    required String userId,
  }) async {
    try {
      final ref = _firestore
          .collection('exams')
          .doc(examId)
          .collection('presence')
          .doc(userId);
      await ref.set({
        'active': false,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Remove exam presence');
      return Result.error('Failed to remove presence: $e');
    }
  }

  // ============================================================================
  // DOCUMENT MANAGEMENT
  // ============================================================================

  /// Delete a document from Firestore
  Future<Result<bool>> deleteDocument(String documentId) async {
    try {
      await _firestore.collection('documents').doc(documentId).delete();
      _errorHandler.logInfo('Document deleted: $documentId');
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Delete document');
      return Result.error('Failed to delete document: $e');
    }
  }

  /// Delete a document with its associated files
  Future<Result<bool>> deleteDocumentWithFiles(
    String documentId,
    List<String> fileUrls,
  ) async {
    try {
      // Delete from Firestore
      await _firestore.collection('documents').doc(documentId).delete();

      // Note: File deletion from Storage should be handled by Cloud Functions
      // or a separate storage service for better separation of concerns

      _errorHandler.logInfo('Document and files deleted: $documentId');
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Delete document with files');
      return Result.error('Failed to delete document: $e');
    }
  }

  // ============================================================================
  // QUESTION MANAGEMENT
  // ============================================================================

  /// Update question status (for flagging, reporting, etc.)
  Future<Result<bool>> updateQuestionStatus({
    required String questionId,
    required String status,
  }) async {
    try {
      await _firestore.collection('questions').doc(questionId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _errorHandler.logInfo('Question status updated: $questionId -> $status');
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Update question status');
      return Result.error('Failed to update question status: $e');
    }
  }

  /// Flag a question for review
  Future<Result<bool>> flagQuestion({
    required String questionId,
    required String reason,
    required String userId,
  }) async {
    try {
      await _firestore.collection('flagged_questions').add({
        'questionId': questionId,
        'reason': reason,
        'reportedBy': userId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Update question status
      await _firestore.collection('questions').doc(questionId).update({
        'flagged': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _errorHandler.logInfo('Question flagged: $questionId');
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Flag question');
      return Result.error('Failed to flag question: $e');
    }
  }

  // ============================================================================
  // TIMETABLE MANAGEMENT
  // ============================================================================

  /// Update a timetable session
  Future<Result<bool>> updateTimetableSession({
    required String sessionId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      final updateData = {
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('timetable_sessions')
          .doc(sessionId)
          .update(updateData);

      _errorHandler.logInfo('Timetable session updated: $sessionId');
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Update timetable session');
      return Result.error('Failed to update session: $e');
    }
  }

  /// Delete a timetable session
  Future<Result<bool>> deleteTimetableSession(String sessionId) async {
    try {
      await _firestore.collection('timetable_sessions').doc(sessionId).delete();
      _errorHandler.logInfo('Timetable session deleted: $sessionId');
      return Result.success(true);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Delete timetable session');
      return Result.error('Failed to delete session: $e');
    }
  }

  /// Get timetable sessions for a user
  Future<Result<List<Map<String, dynamic>>>> getUserTimetableSessions(
    String userId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('timetable_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('startTime')
          .get();

      final sessions = querySnapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();

      return Result.success(sessions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get user timetable sessions');
      return Result.error('Failed to get sessions: $e');
    }
  }
}

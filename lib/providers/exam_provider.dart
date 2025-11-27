import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exam.dart';
import '../services/integration_service.dart';
import '../core/result/result.dart';
import '../core/events/app_event_bus.dart';
import '../utils/logger.dart';

/// Exam provider for managing exams and exam sessions
///
/// Enterprise-grade provider with event bus integration for cross-feature
/// communication with Timetable, Gamification, and Analytics systems.
class ExamProvider extends ChangeNotifier {
  ExamProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _upcomingExams = [];
  List<Map<String, dynamic>> _examHistory = [];
  List<Map<String, dynamic>> _userExams = [];
  Map<String, dynamic>? _currentExam;
  bool _isLoading = false;
  String? _error;
  String? _currentUserId;

  // Session tracking for event emission
  final Map<String, _ExamTrackingData> _activeExamData = {};

  // Getters
  List<Map<String, dynamic>> get upcomingExams => _upcomingExams;
  List<Map<String, dynamic>> get examHistory => _examHistory;
  Map<String, dynamic>? get currentExam => _currentExam;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Set current user ID
  set currentUserId(String userId) {
    _currentUserId = userId;
  }

  /// Load upcoming exams
  Future<void> loadUpcomingExams() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getUpcomingExams();
      if (result.isSuccess) {
        _upcomingExams = result.data ?? [];
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Load exam history
  Future<void> loadExamHistory() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getExamHistory();
      if (result.isSuccess) {
        _examHistory = result.data ?? [];
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Start an exam
  ///
  /// Tracks exam start time for duration calculation and emits
  /// [ExamStartedEvent] for cross-feature coordination.
  Future<Result<Map<String, dynamic>>> startExam({
    required String examId,
    String? timetableEventId,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.getExamById(examId);
      if (result.isSuccess) {
        _currentExam = result.data;
        _error = null;

        final examTitle = result.data?['title'] as String? ?? 'Exam';
        final subject = result.data?['subject'] as String? ?? '';

        // Track exam data for completion event
        _activeExamData[examId] = _ExamTrackingData(
          userId: _currentUserId ?? '',
          examTitle: examTitle,
          subject: subject,
          startTime: DateTime.now(),
          timetableEventId: timetableEventId,
        );

        // Emit exam started event
        ExamStartedEvent(
          userId: _currentUserId ?? '',
          examId: examId,
          examTitle: examTitle,
          subject: subject,
          timetableEventId: timetableEventId,
          metadata: {
            'questionCount': (result.data?['questions'] as List?)?.length ?? 0,
            'durationMinutes': result.data?['durationMinutes'] ?? 60,
          },
        ).emit();

        Logger.debug('📝 Exam started: $examId ($examTitle)');

        return Result.success(result.data ?? {});
      } else {
        _error = result.errorMessage;
        return Result.error(result.errorMessage ?? 'Failed to start exam');
      }
    } catch (e) {
      _error = e.toString();
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Submit exam answers
  ///
  /// Emits [ExamCompletedEvent] for timetable integration and
  /// gamification tracking. The event bus allows TimetableProvider to
  /// automatically mark the corresponding timetable event as complete.
  Future<Result<Map<String, dynamic>>> submitExamAnswers({
    required String examId,
    required List<Map<String, dynamic>> answers,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.submitExamAnswers(
        examId: examId,
        answers: {'answers': answers},
      );
      if (result.isSuccess) {
        // Get tracking data
        final trackingData = _activeExamData.remove(examId);
        final duration = trackingData?.startTime != null
            ? DateTime.now().difference(trackingData!.startTime)
            : Duration.zero;

        // Calculate metrics
        final totalQuestions = answers.length;
        final correctAnswers = answers
            .where((a) => a['isCorrect'] == true || a['isFullyCorrect'] == true)
            .length;
        final totalPoints = answers.fold<double>(
            0.0,
            (total, a) =>
                total + ((a['pointsPossible'] as num?)?.toDouble() ?? 1.0));
        final earnedPoints = answers.fold<double>(
            0.0,
            (total, a) =>
                total + ((a['pointsEarned'] as num?)?.toDouble() ?? 0.0));
        final score =
            totalPoints > 0 ? (earnedPoints / totalPoints) * 100 : 0.0;

        // Emit completion event for cross-feature coordination
        ExamCompletedEvent(
          userId: trackingData?.userId ?? _currentUserId ?? '',
          examId: examId,
          examTitle: trackingData?.examTitle ?? 'Exam',
          subject: trackingData?.subject ?? '',
          score: score,
          totalQuestions: totalQuestions,
          correctAnswers: correctAnswers,
          duration: duration,
          timetableEventId: trackingData?.timetableEventId,
          passed: score >= 50, // Default pass threshold
          metadata: {
            'earnedPoints': earnedPoints,
            'totalPoints': totalPoints,
            'completedAt': DateTime.now().toIso8601String(),
          },
        ).emit();

        Logger.info('✅ Exam completed: $examId '
            '($correctAnswers/$totalQuestions correct, ${score.toStringAsFixed(0)}%)');

        _currentExam = null;
        // Refresh exam history
        await loadExamHistory();
      }
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Generate weekly exam
  Future<Result<Map<String, dynamic>>> generateWeeklyExam() async {
    _setLoading(true);
    try {
      final result = await _integrationService.generateWeeklyExam();
      if (result.isSuccess) {
        // Refresh upcoming exams
        await loadUpcomingExams();
      }
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    // Use PostFrameCallback to prevent setState during build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  /// Create exam
  Future<String> createExam(Exam exam) async {
    _setLoading(true);
    try {
      // Create exam document in Firestore
      final examRef = _firestore.collection('exams').doc();
      final examData = exam.copyWith(id: examRef.id).toMap();

      await examRef.set(examData);

      // Add to local state
      _userExams.add(exam.copyWith(id: examRef.id).toMap());

      return examRef.id;
    } catch (e) {
      _error = e.toString();
      return '';
    } finally {
      _setLoading(false);
    }
  }

  /// Load user exams
  Future<void> loadUserExams(String userId) async {
    _setLoading(true);
    try {
      final querySnapshot = await _firestore
          .collection('exams')
          .where('createdBy', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      _userExams = querySnapshot.docs
          .map((doc) => Exam.fromFirestore(doc).toMap())
          .toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Get user exams
  List<Map<String, dynamic>> get userExams => _userExams;

  /// Get public exams
  List<Map<String, dynamic>> get publicExams => _upcomingExams;

  /// Get completed exams
  List<Map<String, dynamic>> get completedExams => _examHistory;

  /// Delete exam
  Future<void> deleteExam(String examId) async {
    _setLoading(true);
    try {
      // Delete exam from Firestore
      await _firestore.collection('exams').doc(examId).delete();

      // Remove from local state
      _userExams.removeWhere((exam) => exam['id'] == examId);
      _upcomingExams.removeWhere((exam) => exam['id'] == examId);
      _examHistory.removeWhere((exam) => exam['id'] == examId);

      notifyListeners();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Update exam fields
  Future<Result<void>> updateExam(
      String examId, Map<String, dynamic> updates) async {
    _setLoading(true);
    try {
      final res = await _integrationService.updateExamFields(examId, updates);
      if (res.isSuccess) {
        // Update local cached lists if present
        void patch(List<Map<String, dynamic>> list) {
          final idx = list.indexWhere((e) => e['id'] == examId);
          if (idx != -1) {
            list[idx].addAll(updates);
          }
        }

        patch(_userExams);
        patch(_upcomingExams);
        patch(_examHistory);
        notifyListeners();
      }
      return res;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Submit exam
  ///
  /// Alternative submission method that also emits completion event.
  Future<void> submitExam(
    String examId,
    Map<String, dynamic> answers, {
    Map<String, dynamic>? proctoringData,
  }) async {
    _setLoading(true);
    try {
      // Get tracking data
      final trackingData = _activeExamData.remove(examId);
      final duration = trackingData?.startTime != null
          ? DateTime.now().difference(trackingData!.startTime)
          : Duration.zero;

      // Create exam submission document in Firestore
      final submissionRef = _firestore.collection('exam_submissions').doc();
      final submissionData = {
        'id': submissionRef.id,
        'examId': examId,
        'userId': _currentUserId,
        'answers': answers,
        'submittedAt': Timestamp.fromDate(DateTime.now()),
        'status': 'submitted',
        if (proctoringData != null) 'proctoringData': proctoringData,
      };

      await submissionRef.set(submissionData);

      // Update exam status in Firestore
      await _firestore.collection('exams').doc(examId).update({
        'status': 'completed',
        'lastSubmissionAt': Timestamp.fromDate(DateTime.now()),
      });

      // Move exam from upcoming to history in local state
      final examIndex =
          _upcomingExams.indexWhere((exam) => exam['id'] == examId);
      if (examIndex != -1) {
        final exam = _upcomingExams.removeAt(examIndex);
        exam['status'] = 'completed';
        exam['submittedAt'] = DateTime.now().toIso8601String();
        exam['answers'] = answers;
        _examHistory.insert(0, exam);

        // Emit completion event
        final answersList = answers['answers'] as List? ?? [];
        final correctCount = answersList
            .where((a) => a is Map && (a['isCorrect'] == true))
            .length;

        ExamCompletedEvent(
          userId: _currentUserId ?? '',
          examId: examId,
          examTitle: trackingData?.examTitle ?? exam['title'] ?? 'Exam',
          subject: trackingData?.subject ?? exam['subject'] ?? '',
          score: answersList.isNotEmpty
              ? (correctCount / answersList.length) * 100
              : 0.0,
          totalQuestions: answersList.length,
          correctAnswers: correctCount,
          duration: duration,
          timetableEventId: trackingData?.timetableEventId,
          passed: answersList.isNotEmpty
              ? (correctCount / answersList.length) >= 0.5
              : false,
        ).emit();

        Logger.info('✅ Exam submitted via submitExam: $examId');

        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }
}

// ============================================================================
// INTERNAL HELPER CLASSES
// ============================================================================

/// Internal class for tracking active exam data
/// Used to calculate duration and emit proper completion events
class _ExamTrackingData {
  _ExamTrackingData({
    required this.userId,
    required this.examTitle,
    required this.subject,
    required this.startTime,
    this.timetableEventId,
  });

  final String userId;
  final String examTitle;
  final String subject;
  final DateTime startTime;
  final String? timetableEventId;
}

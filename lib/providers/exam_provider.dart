import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exam.dart';
import '../services/integration_service.dart';
import '../core/result/result.dart';

/// Exam provider for managing exams and exam sessions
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
  Future<Result<Map<String, dynamic>>> startExam({
    required String examId,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.getExamById(examId);
      if (result.isSuccess) {
        _currentExam = result.data;
        _error = null;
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
  Future<void> submitExam(
    String examId,
    Map<String, dynamic> answers, {
    Map<String, dynamic>? proctoringData,
  }) async {
    _setLoading(true);
    try {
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
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }
}

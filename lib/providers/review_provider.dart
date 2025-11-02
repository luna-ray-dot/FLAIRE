import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/failed_question.dart';
import '../services/integration_service.dart';
import '../core/result/result.dart';
import '../utils/logger.dart';

/// Review provider for managing failed questions and review sessions
class ReviewProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  ReviewProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;

  List<FailedQuestion> _failedQuestions = [];
  List<Map<String, dynamic>> _reviewSessions = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  List<FailedQuestion> get failedQuestions => _failedQuestions;
  List<Map<String, dynamic>> get reviewSessions => _reviewSessions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load failed questions
  Future<void> loadFailedQuestions() async {
    _setLoading(true);
    try {
      // Get failed questions from Firestore
      final query = await _integrationService.getFailedQuestions();
      if (query.isSuccess) {
        // Convert maps to FailedQuestion objects
        _failedQuestions = (query.data ?? [])
            .map((map) => FailedQuestion.fromMap(map))
            .toList();
        _error = null;
      } else {
        // Fallback: get from exam results with incorrect answers
        final examResults = await _getFailedQuestionsFromExamResults();
        _failedQuestions = examResults;
        _error = null;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Get failed questions from exam results
  Future<List<FailedQuestion>> _getFailedQuestionsFromExamResults() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      final query = await _integrationService.getExamResults(userId: userId);
      if (!query.isSuccess) {
        return [];
      }

      final examResults = query.data ?? [];
      final failedQuestions = <FailedQuestion>[];

      for (final exam in examResults) {
        final incorrectAnswers =
            exam['incorrectAnswers'] as List<dynamic>? ?? [];
        for (final answer in incorrectAnswers) {
          final question = FailedQuestion(
            id: answer['questionId'] ?? '',
            userId: exam['userId'] ?? '',
            questionId: answer['questionId'] ?? '',
            question: answer['question'] ?? '',
            correctAnswer: answer['correctAnswer'] ?? '',
            userAnswer: answer['userAnswer'] ?? '',
            topic: answer['topic'] ?? '',
            difficulty: answer['difficulty'] ?? 'medium',
            points: answer['points'] ?? 1,
            explanation: answer['explanation'] ?? '',
            examId: exam['id'] ?? '',
            subject: exam['subject'] ?? '',
            attemptCount: answer['attemptCount'] ?? 1,
            firstFailedAt:
                DateTime.tryParse(answer['answeredAt'] ?? '') ?? DateTime.now(),
            lastAttemptedAt:
                DateTime.tryParse(answer['answeredAt'] ?? '') ?? DateTime.now(),
            status: 'pending',
            priority: answer['priority'] ?? 5,
            urgency: answer['urgency'] ?? 'medium',
            importance: answer['importance'] ?? 'moderate',
            reason: answer['reason'] ?? '',
            estimatedTimeToMaster: answer['estimatedTimeToMaster'] ?? 15,
            relatedConcepts: List<String>.from(answer['relatedConcepts'] ?? []),
            performanceHistory:
                Map<String, dynamic>.from(answer['performanceHistory'] ?? {}),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          failedQuestions.add(question);
        }
      }

      return failedQuestions;
    } catch (e) {
      Logger.error('Error getting failed questions from exam results: $e');
      return [];
    }
  }

  /// Load review sessions
  Future<void> loadReviewSessions() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getReviewSessions();
      if (result.isSuccess) {
        _reviewSessions = result.data ?? [];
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

  /// Start review session
  Future<Result<Map<String, dynamic>>> startReviewSession({
    required String sessionId,
    required List<String> questionIds,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.startReviewSession(
        sessionId: sessionId,
        questionIds: questionIds,
      );
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Submit review answers
  Future<Result<Map<String, dynamic>>> submitReviewAnswers({
    required String sessionId,
    required List<Map<String, dynamic>> answers,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.submitReviewAnswers(
        sessionId: sessionId,
        answers: {'answers': answers},
      );
      if (result.isSuccess) {
        // Refresh failed questions
        await loadFailedQuestions();
      }
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Generate remediation plan
  Future<Result<Map<String, dynamic>>> generateRemediationPlan({
    required List<String> weakAreas,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.generateRemediationPlan(
        weakAreas: weakAreas,
      );
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Start a review session (simplified version for UI)
  Future<Result<bool>> startReviewSessionSimple(String sessionId) async {
    _setLoading(true);
    try {
      // This is a simplified version - in a real app, you'd load the session data
      return Result.success(true);
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Update question status (for UI)
  Future<Result<bool>> updateQuestionStatus(
      String questionId, String status) async {
    _setLoading(true);
    try {
      // Update the question status in the database
      final result = await _integrationService.updateQuestionStatus(
        questionId: questionId,
        status: status,
      );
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
}

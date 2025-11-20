import 'package:flutter/material.dart';
import '../services/integration_service.dart';
import '../services/lesson_progress_service.dart';
import '../core/result/result.dart';

/// Provider for lesson progress tracking and completion
///
/// Manages lesson state and exposes progress data to UI:
/// - Current lesson progress (flashcards completed/total)
/// - Completion status and performance scores
/// - Streak tracking
/// - XP gains
class LessonProgressProvider extends ChangeNotifier {
  LessonProgressProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;

  final IntegrationService _integrationService;

  // Current lesson state
  String? _currentLessonId;
  int _flashcardsCompleted = 0;
  int _totalFlashcards = 0;
  int _correctAnswers = 0;
  double _currentScore = 0.0;

  // Completion state
  bool _isCompleting = false;
  LessonCompletionResult? _lastCompletionResult;
  String? _error;

  // Streak tracking
  final int _currentStreak = 0;
  final int _streakBonus = 0;

  // ============================================================================
  // GETTERS
  // ============================================================================

  String? get currentLessonId => _currentLessonId;
  int get flashcardsCompleted => _flashcardsCompleted;
  int get totalFlashcards => _totalFlashcards;
  int get correctAnswers => _correctAnswers;
  double get currentScore => _currentScore;
  double get progressPercent => _totalFlashcards > 0
      ? (_flashcardsCompleted / _totalFlashcards) * 100
      : 0.0;
  bool get isCompleting => _isCompleting;
  LessonCompletionResult? get lastCompletionResult => _lastCompletionResult;
  String? get error => _error;
  int get currentStreak => _currentStreak;
  int get streakBonus => _streakBonus;
  bool get isLessonInProgress => _currentLessonId != null;
  bool get canCompleteLesson =>
      _flashcardsCompleted >= (_totalFlashcards * 0.4); // 40% threshold

  // ============================================================================
  // LESSON LIFECYCLE METHODS
  // ============================================================================

  /// Start tracking a new lesson
  void startLesson({
    required String lessonId,
    required int totalFlashcards,
  }) {
    _currentLessonId = lessonId;
    _totalFlashcards = totalFlashcards;
    _flashcardsCompleted = 0;
    _correctAnswers = 0;
    _currentScore = 0.0;
    _lastCompletionResult = null;
    _error = null;

    print('📖 Started lesson: $lessonId ($totalFlashcards flashcards)');
    notifyListeners();
  }

  /// Update progress after completing a flashcard
  void updateProgress({
    required bool isCorrect,
  }) {
    if (_currentLessonId == null) return;

    _flashcardsCompleted++;
    if (isCorrect) {
      _correctAnswers++;
    }

    // Calculate current score
    _currentScore = _flashcardsCompleted > 0
        ? (_correctAnswers / _flashcardsCompleted) * 100
        : 0.0;

    print(
        '📊 Progress: $_flashcardsCompleted/$_totalFlashcards (${_currentScore.toStringAsFixed(1)}% correct)');
    notifyListeners();
  }

  /// Complete the current lesson
  Future<Result<LessonCompletionResult>> completeLesson({
    required String userId,
    required String timetableId,
    required int studyTimeMinutes,
    String difficulty = 'medium',
  }) async {
    if (_currentLessonId == null) {
      return Result.error('No lesson in progress');
    }

    _isCompleting = true;
    _error = null;
    notifyListeners();

    try {
      print('✅ Completing lesson: $_currentLessonId');

      final result = await _integrationService.progressService.completeLesson(
        userId: userId,
        lessonId: _currentLessonId!,
        timetableId: timetableId,
        studyTimeMinutes: studyTimeMinutes,
      );

      _lastCompletionResult = result;
      // Note: LessonCompletionResult doesn't include streak/XP
      // Those are tracked separately in user stats

      // Clear current lesson
      _currentLessonId = null;
      _flashcardsCompleted = 0;
      _totalFlashcards = 0;
      _correctAnswers = 0;
      _currentScore = 0.0;

      print(
          '🎉 Lesson complete! Score: ${result.comprehensionScore}/5.0, Accuracy: ${(result.flashcardAccuracy * 100).toStringAsFixed(1)}%');

      return Result.success(result);
    } catch (e, stackTrace) {
      print('❌ Error completing lesson: $e\n$stackTrace');
      _error = e.toString();
      return Result.error('Failed to complete lesson: $e');
    } finally {
      _isCompleting = false;
      notifyListeners();
    }
  }

  /// Cancel the current lesson
  void cancelLesson() {
    _currentLessonId = null;
    _flashcardsCompleted = 0;
    _totalFlashcards = 0;
    _correctAnswers = 0;
    _currentScore = 0.0;
    _error = null;

    print('❌ Lesson cancelled');
    notifyListeners();
  }

  /// Reset completion result (after user dismisses celebration)
  void clearCompletionResult() {
    _lastCompletionResult = null;
    notifyListeners();
  }

  // ============================================================================
  // STREAK MANAGEMENT
  // ============================================================================

  /// Load user's current streak
  Future<void> loadStreak({required String userId}) async {
    try {
      // This would load from Firestore user stats
      // For now, we just track it locally via completion results
      print('📈 Loading streak for user: $userId');
    } catch (e) {
      print('⚠️ Error loading streak: $e');
    }
  }
}

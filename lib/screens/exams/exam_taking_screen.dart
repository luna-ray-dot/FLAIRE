import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
// Removed unnecessary dart:ui import
import '../../providers/exam_provider.dart';
import '../../providers/lesson_progress_provider.dart';
import '../../providers/auth_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/exams/exam_timer_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/study/lesson_progress_widgets.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
import '../../services/grading_service.dart';
import '../../services/lesson_progress_service.dart';
import '../../models/enhanced_battle.dart' show BattleDifficulty;
import '../../utils/logger.dart';

/// Exam Taking Screen for taking exams
class ExamTakingScreen extends StatefulWidget {
  const ExamTakingScreen({
    super.key,
    required this.examId,
    required this.examTitle,
  });
  final String examId;
  final String examTitle;

  @override
  State<ExamTakingScreen> createState() => _ExamTakingScreenState();
}

class _ExamTakingScreenState extends State<ExamTakingScreen> {
  late PageController _pageController;
  int _currentQuestionIndex = 0;
  final Map<String, dynamic> _answers = {};
  Timer? _timer;
  Timer? _autoSaveTimer;
  int _timeRemaining = 0; // in seconds
  bool _isSubmitting = false;
  bool _examStarted = false;
  final AnalyticsService _analytics = AnalyticsService();
  final GradingService _gradingService = GradingService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _progressDocId;
  int _totalQuestions = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadExam();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _timer?.cancel();
    _autoSaveTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadExam() async {
    final examProvider = context.read<ExamProvider>();
    final authProvider = context.read<AuthProvider>();

    // Check for saved progress first
    await _loadSavedProgress(authProvider.user!.id);

    final result = await examProvider.startExam(examId: widget.examId);

    if (result.isSuccess && mounted) {
      final examData = result.data!;
      final rawQuestions = examData['questions'] as List<dynamic>? ?? [];
      _totalQuestions = rawQuestions.length;

      setState(() {
        if (_timeRemaining == 0) {
          // Only set if not loaded from saved progress
          _timeRemaining = (examData['durationMinutes'] ?? 60) * 60;
        }
        _examStarted = true;
      });

      // Initialize lesson progress tracking
      _initializeExamProgress();

      _startTimer();
      _startAutoSave();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Failed to load exam'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  /// Initialize exam as a lesson for progress tracking
  void _initializeExamProgress() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final progressProvider = context.read<LessonProgressProvider>();
      progressProvider.startLesson(
        lessonId: widget.examId,
        totalFlashcards: _totalQuestions,
      );

      Logger.info(
          '📖 Initialized exam progress tracking: $_totalQuestions questions');
    });
  }

  /// Load saved exam progress if it exists
  Future<void> _loadSavedProgress(String userId) async {
    try {
      _progressDocId = '${userId}_${widget.examId}';
      final doc = await _firestore
          .collection('exam_progress')
          .doc(_progressDocId)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
        setState(() {
          _answers.clear();
          _answers.addAll(Map<String, dynamic>.from(data['answers'] ?? {}));
          _timeRemaining = data['timeRemaining'] ?? _timeRemaining;
          _currentQuestionIndex = data['currentQuestionIndex'] ?? 0;
        });

        // Show resume dialog
        _showResumeDialog();
      }
    } catch (e) {
      Logger.error('Error loading saved progress: $e');
    }
  }

  /// Show dialog to resume or start over
  void _showResumeDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Resume Exam?'),
        content: Text(
            'You have unfinished progress with ${_answers.length} answered questions. '
            'Would you like to resume or start over?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _clearProgress();
              setState(() {
                _answers.clear();
                _currentQuestionIndex = 0;
              });
            },
            child: const Text('Start Over'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }

  /// Start auto-save timer (every 30 seconds)
  void _startAutoSave() {
    _autoSaveTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _saveProgress();
    });
  }

  /// Save exam progress to Firestore
  Future<void> _saveProgress() async {
    if (_progressDocId == null || !_examStarted) return;

    try {
      await _firestore.collection('exam_progress').doc(_progressDocId).set({
        'examId': widget.examId,
        'userId': context.read<AuthProvider>().user!.id,
        'answers': _answers,
        'timeRemaining': _timeRemaining,
        'currentQuestionIndex': _currentQuestionIndex,
        'lastSaved': FieldValue.serverTimestamp(),
        'totalQuestions': _totalQuestions,
      });

      Logger.debug(
          '💾 Progress auto-saved: ${_answers.length}/$_totalQuestions answered');
    } catch (e) {
      Logger.error('Error saving progress: $e');
    }
  }

  /// Clear saved progress
  Future<void> _clearProgress() async {
    if (_progressDocId == null) return;

    try {
      await _firestore.collection('exam_progress').doc(_progressDocId).delete();
      Logger.info('🗑️ Cleared saved progress');
    } catch (e) {
      Logger.error('Error clearing progress: $e');
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else {
        _submitExam();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          widget.examTitle,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _showExitDialog,
        ),
        actions: [
          if (_examStarted) ...[
            ExamTimerWidget(
              timeRemaining: _timeRemaining,
              onTimeUp: _submitExam,
            ),
            const SizedBox(width: AppTheme.spacingM),
          ],
        ],
      ),
      body: Stack(
        children: [
          Consumer<ExamProvider>(
            builder: (context, examProvider, child) {
              if (examProvider.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (examProvider.currentExam == null) {
                return _buildNoExamState();
              }

              final exam = examProvider.currentExam!;
              final rawQuestions = exam['questions'] as List<dynamic>? ?? [];
              // Normalize to a List<Map<String, dynamic>> expected by UniversalFlashcardDeck
              final List<Map<String, dynamic>> questions =
                  rawQuestions.map<Map<String, dynamic>>((q) {
                if (q is Map<String, dynamic>) return q;
                // Fallback: try to convert known shapes
                return Map<String, dynamic>.from(q as Map);
              }).toList();

              if (questions.isEmpty) {
                return _buildNoQuestionsState();
              }

              return Padding(
                padding: const EdgeInsets.all(AppTheme.spacingL),
                child: GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingM),
                    child: UniversalFlashcardDeck(
                      questions: questions,
                      timePerQuestion: Duration(
                          minutes: (exam['durationMinutes'] ?? 60) as int),
                      examId: widget.examId,
                      subject: (exam['subject'] ?? 'general').toString(),
                      mode: 'exam',
                      onAnswerSubmitted: (String answer, int questionIndex) {
                        final question = questions[questionIndex];
                        final questionId = question['id'] as String;
                        final correctAnswer =
                            question['correctAnswer'] as String? ?? '';
                        final isCorrect = answer.toLowerCase().trim() ==
                            correctAnswer.toLowerCase().trim();

                        setState(() {
                          _answers[questionId] = answer;
                          _currentQuestionIndex = questionIndex;
                        });

                        // Update lesson progress tracking
                        final progressProvider =
                            context.read<LessonProgressProvider>();
                        progressProvider.updateProgress(isCorrect: isCorrect);

                        Logger.debug(
                            '📝 Answer recorded: Q${questionIndex + 1} = ${isCorrect ? "✓" : "✗"}');

                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.examAnswerSubmitted,
                            parameters: {
                              'exam_id': widget.examId,
                              'question_index': questionIndex + 1,
                              'is_correct': isCorrect,
                            });
                      },
                      onDeckCompleted: () {
                        // ignore: unawaited_futures
                        _analytics.logExamCompleted(
                          examId: widget.examId,
                          examTitle: widget.examTitle,
                          subject: (exam['subject'] ?? 'general').toString(),
                          score: 0,
                          totalQuestions: questions.length,
                          correctAnswers: 0,
                          duration: Duration(seconds: _timeRemaining),
                        );
                        _submitExam();
                      },
                      showExplanations:
                          false, // Don't show explanations during exam
                      allowFlip: false, // Don't allow flipping during exam
                      autoAdvance: false, // Manual navigation for exams
                      onQuestionChanged: (i) {
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.flashcardQuestionChanged,
                            parameters: {
                              'context': 'exam',
                              'exam_id': widget.examId,
                              'question_index': i,
                            });
                      },
                    ),
                  ),
                ),
              );
            },
          ),
          if (_isSubmitting)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNoExamState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.quiz_outlined,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingL),
            Text(
              'No Exam Available',
              style: AppTheme.headline5.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'The exam could not be loaded. Please try again.',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingXL),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoQuestionsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.quiz_outlined,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingL),
            Text(
              'No Questions Available',
              style: AppTheme.headline5.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'This exam has no questions. Please try a different exam.',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingXL),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _pageController.previousPage(
        duration: AppTheme.animationMedium,
        curve: Curves.easeInOut,
      );
    }
  }

  // ignore: unused_element
  void _nextQuestion() {
    final examProvider = context.read<ExamProvider>();
    final exam = examProvider.currentExam!;
    final questions = exam['questions'] as List<dynamic>? ?? [];

    if (_currentQuestionIndex < questions.length - 1) {
      _pageController.nextPage(
        duration: AppTheme.animationMedium,
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submitExam() async {
    if (_answers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Please answer at least one question before submitting'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    _timer?.cancel();

    final examProvider = context.read<ExamProvider>();
    final exam = examProvider.currentExam!;
    final rawQuestions = exam['questions'] as List<dynamic>? ?? [];
    final examDurationMinutes = (exam['durationMinutes'] as int?) ?? 60;
    final totalTimeSeconds = examDurationMinutes * 60;
    final timeSpentSeconds = totalTimeSeconds - _timeRemaining;

    // Convert exam questions and answers to grading service format
    final List<QuestionAnswer> gradingAnswers = [];

    for (final q in rawQuestions) {
      final questionMap =
          q is Map<String, dynamic> ? q : Map<String, dynamic>.from(q as Map);

      final questionId = questionMap['id']?.toString() ?? '';
      final userAnswer = _answers[questionId]?.toString() ?? '';

      // Only grade answered questions
      if (userAnswer.isNotEmpty) {
        gradingAnswers.add(QuestionAnswer(
          questionId: questionId,
          questionType:
              _mapQuestionType(questionMap['questionType']?.toString() ?? ''),
          userAnswer: userAnswer,
          correctAnswer: questionMap['correctAnswer']?.toString() ?? '',
          timeSpent: timeSpentSeconds ~/
              rawQuestions.length, // Average time per question
        ));
      }
    }

    // Grade the exam using GradingService
    final gradingResult = await _gradingService.gradeAnswers(
      answers: gradingAnswers,
      timeSpent: timeSpentSeconds,
      totalTime: totalTimeSeconds,
      difficulty: _mapDifficulty((exam['difficulty'] as String?) ?? 'medium'),
    );

    // Submit to ExamProvider with enhanced grading data
    final result = await examProvider.submitExamAnswers(
      examId: widget.examId,
      answers: gradingAnswers.map((answer) {
        // Find corresponding feedback
        final answerFeedback = (gradingResult.feedback ?? []).firstWhere(
          (f) => f.questionId == answer.questionId,
          orElse: () => AnswerFeedback(
            questionId: answer.questionId,
            questionType: answer.questionType,
            userAnswer: answer.userAnswer,
            correctAnswer: answer.correctAnswer,
            pointsEarned: 0,
            pointsPossible: 1,
            isFullyCorrect: false,
            isPartiallyCorrect: false,
            feedback: 'Not graded',
            strengths: [],
            improvements: [],
          ),
        );

        return {
          'questionId': answer.questionId,
          'answer': answer.userAnswer,
          'isCorrect': answerFeedback.isFullyCorrect,
          'pointsEarned': answerFeedback.pointsEarned,
          'pointsPossible': answerFeedback.pointsPossible,
          'feedback': answerFeedback.feedback,
          'strengths': answerFeedback.strengths,
          'improvements': answerFeedback.improvements,
        };
      }).toList(),
    );

    if (result.isSuccess && mounted) {
      // Calculate correct answers from feedback (fully correct answers)
      final correctAnswers =
          gradingResult.feedback?.where((f) => f.isFullyCorrect).length ?? 0;

      // Clear saved progress after successful submission
      await _clearProgress();

      // Complete lesson progress tracking
      final progressProvider = context.read<LessonProgressProvider>();
      final authProvider = context.read<AuthProvider>();

      if (progressProvider.canCompleteLesson) {
        final lessonResult = await progressProvider.completeLesson(
          userId: authProvider.user!.id,
          timetableId: 'exam_${widget.examId}',
          studyTimeMinutes: timeSpentSeconds ~/ 60,
          difficulty: (exam['difficulty'] as String?) ?? 'medium',
        );

        // Show completion dialog with celebration
        if (lessonResult.isSuccess && mounted) {
          final completionData = lessonResult.data!;
          await _showCompletionDialog(
            completionData,
            gradingResult,
            correctAnswers,
          );
        }
      }

      // ignore: unawaited_futures
      _analytics.logExamCompleted(
        examId: widget.examId,
        examTitle: widget.examTitle,
        subject: (examProvider.currentExam?['subject'] ?? 'general').toString(),
        score: gradingResult.earnedPoints?.toInt() ?? 0,
        totalQuestions: gradingAnswers.length,
        correctAnswers: correctAnswers,
        duration: Duration(seconds: timeSpentSeconds),
      );

      if (mounted) {
        Navigator.of(context).pop();
        AppRouter.pushNamed(
          context,
          AppRouter.examResultsRoute,
          arguments: {
            'examId': widget.examId,
          },
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Failed to submit exam'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }

    setState(() {
      _isSubmitting = false;
    });
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Exam'),
        content: const Text(
            'Are you sure you want to exit? Your progress will be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continue Exam'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }

  /// Show lesson completion celebration dialog
  Future<void> _showCompletionDialog(
    LessonCompletionResult completionResult,
    GradingResult gradingResult,
    int correctAnswers,
  ) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LessonCompletionDialog(
        comprehensionScore: completionResult.comprehensionScore,
        flashcardsCompleted: _totalQuestions,
        flashcardAccuracy: completionResult.flashcardAccuracy,
        onContinue: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  /// Map exam question types to grading service question types
  QuestionType _mapQuestionType(String type) {
    switch (type.toLowerCase()) {
      case 'multiple_choice':
      case 'multiplechoice':
        return QuestionType.multipleChoice;
      case 'true_false':
      case 'truefalse':
        return QuestionType.trueFalse;
      case 'text':
      case 'short_answer':
      case 'shortanswer':
        return QuestionType.text;
      case 'numeric':
      case 'number':
        return QuestionType.numeric;
      case 'matching':
        return QuestionType.matching;
      case 'essay':
        return QuestionType.essay;
      default:
        return QuestionType.text;
    }
  }

  /// Map exam difficulty to battle difficulty
  BattleDifficulty _mapDifficulty(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return BattleDifficulty.easy;
      case 'medium':
        return BattleDifficulty.medium;
      case 'hard':
        return BattleDifficulty.hard;
      default:
        return BattleDifficulty.medium;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
// Removed unnecessary dart:ui import
import '../../providers/exam_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/exams/exam_timer_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_events.dart';
import '../../services/grading_service.dart';
import '../../models/enhanced_battle.dart' show BattleDifficulty;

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
  final int _currentQuestionIndex = 0;
  final Map<String, dynamic> _answers = {};
  Timer? _timer;
  int _timeRemaining = 0; // in seconds
  bool _isSubmitting = false;
  bool _examStarted = false;
  final AnalyticsService _analytics = AnalyticsService();
  final GradingService _gradingService = GradingService();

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
    super.dispose();
  }

  Future<void> _loadExam() async {
    final examProvider = context.read<ExamProvider>();
    final result = await examProvider.startExam(examId: widget.examId);

    if (result.isSuccess && mounted) {
      final examData = result.data!;
      setState(() {
        _timeRemaining = (examData['durationMinutes'] ?? 60) * 60;
        _examStarted = true;
      });
      _startTimer();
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
                        setState(() {
                          _answers[question['id'] as String] = answer;
                        });
                        // ignore: unawaited_futures
                        _analytics.logEvent(
                            eventName: AnalyticsEvents.examAnswerSubmitted,
                            parameters: {
                              'exam_id': widget.examId,
                              'question_index': questionIndex + 1,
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
    final gradingResult = _gradingService.gradeAnswers(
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
      Navigator.of(context).pop();
      AppRouter.pushNamed(
        context,
        AppRouter.examResultsRoute,
        arguments: {
          'examId': widget.examId,
        },
      );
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
            'Are you sure you want to exit? Your progress will be lost.'),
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

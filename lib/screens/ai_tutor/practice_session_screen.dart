import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:ui' show ImageFilter;
import '../../models/enhanced_battle.dart';
import '../../services/practice_mode_service.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';

class PracticeSessionScreen extends StatefulWidget {
  const PracticeSessionScreen({super.key, this.arguments, this.session});
  final Map<String, dynamic>? arguments;
  final PracticeSession? session;

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen> {
  late PracticeSession _session;
  bool _isLoading = true;
  bool _isSessionComplete = false;
  int _currentQuestionIndex = 0;
  int _correctAnswers = 0;
  int _totalTime = 0;
  Timer? _timer;
  final List<QuestionResult> _results = [];

  @override
  void initState() {
    super.initState();
    _initializeSession();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _initializeSession() async {
    try {
      // If a session was passed directly, use it
      if (widget.session != null) {
        setState(() {
          _session = widget.session!;
          _isLoading = false;
        });
      } else {
        // Otherwise, create one from arguments
        final practiceService = context.read<PracticeModeService>();
        final args = widget.arguments ?? {};

        final session = await practiceService.createPracticeSession(
          materialIds: [], // Will be populated based on mode
          questionCount: args['questionCount'] ?? 10,
          difficulty: args['difficulty'] ?? BattleDifficulty.medium,
          isTimed: args['timeLimit'] != null,
          timeLimit: args['timeLimit'],
          showHints: true,
          showExplanations: true,
        );

        setState(() {
          _session = session;
          _isLoading = false;
        });
      }

      // Start timer if session is timed
      if (_session.isTimed && _session.timeLimit != null) {
        _startTimer();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting practice session: $e')),
      );
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _totalTime++;
      });

      if (_session.timeLimit != null && _totalTime >= _session.timeLimit!) {
        _completeSession();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Loading Practice Session...',
            style: glassTextStyle(
              ResponsiveTypography.headline1(context),
              color: context.overlayTextColor,
            ),
          ),
          elevation: 0,
          iconTheme: IconThemeData(color: context.overlayIconColor),
        ),
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (_isSessionComplete) {
      return _buildSessionComplete();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Practice Session',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          if (_session.isTimed && _session.timeLimit != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                color: _getTimeColor(),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _formatTime(_getRemainingTime()),
                style: TextStyle(
                  color: context.onPrimaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            _buildProgressHeader(),
            Expanded(
              child: _buildQuestionContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressHeader() {
    final progress = (_currentQuestionIndex + 1) / _session.questions.length;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1} of ${_session.questions.length}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                'Score: $_correctAnswers/$_currentQuestionIndex',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.successColor,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionContent() {
    // Drive the entire deck; we map BattleQuestion -> expected map format.
    final mappedQuestions = _session.questions
        .map((q) => {
              'id': q.id,
              'question': q.question,
              'options': q.options,
              'correctAnswer': q.correctAnswer,
              'explanation': q.explanation,
              'hint': q.hint,
              'difficulty': q.difficulty.name,
            })
        .toList();

    return UniversalFlashcardDeck(
      questions: mappedQuestions,
      onAnswerSubmitted: _onDeckAnswerSubmitted,
      onDeckCompleted: _completeSession,
      showExplanations: _session.showExplanations,
      allowFlip: true,
      mode: 'practice',
      autoAdvance: true,
    );
  }

  Widget _buildSessionComplete() {
    final accuracy = _currentQuestionIndex > 0
        ? (_correctAnswers / _currentQuestionIndex * 100).round()
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Practice Complete',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Frosted info banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.overlayTextColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: context.overlayTextColor.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Track your progress and explore features.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: context.overlayTextColor,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            _buildCompletionHeader(accuracy),
            const SizedBox(height: 24),
            _buildSessionStats(),
            const SizedBox(height: 24),
            _buildResultsSummary(),
            const SizedBox(height: 24),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionHeader(int accuracy) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              _getCompletionIcon(accuracy),
              size: 80,
              color: _getCompletionColor(accuracy),
            ),
            const SizedBox(height: 16),
            Text(
              _getCompletionTitle(accuracy),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'You scored $accuracy% accuracy!',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: _getCompletionColor(accuracy),
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionStats() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Statistics',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Questions',
                    '$_currentQuestionIndex',
                    Icons.quiz,
                    AppTheme.primaryColor,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Correct',
                    '$_correctAnswers',
                    Icons.check_circle,
                    AppTheme.successColor,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Time',
                    _formatTime(_totalTime),
                    Icons.timer,
                    Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: color,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.textSecondary,
              ),
        ),
      ],
    );
  }

  Widget _buildResultsSummary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question Review',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._results.asMap().entries.map((entry) {
              final index = entry.key;
              final result = entry.value;
              return _buildResultItem(index + 1, result);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildResultItem(int questionNumber, QuestionResult result) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: result.isCorrect
            ? AppTheme.successColor.withValues(alpha: 0.1)
            : AppTheme.errorColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: result.isCorrect
              ? AppTheme.successColor.withValues(alpha: 0.3)
              : AppTheme.errorColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: result.isCorrect
                  ? AppTheme.successColor
                  : AppTheme.errorColor,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              result.isCorrect ? Icons.check : Icons.close,
              color: context.onPrimaryColor,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question $questionNumber',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  'Time: ${result.timeSpent}s',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          Text(
            result.isCorrect ? '+1' : '0',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: result.isCorrect
                      ? AppTheme.successColor
                      : AppTheme.errorColor,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _restartSession,
            icon: const Icon(Icons.refresh),
            label: const Text('Practice Again'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _tryDifferentMode,
            icon: const Icon(Icons.explore),
            label: const Text('Try Different Mode'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _goHome,
            icon: const Icon(Icons.home),
            label: const Text('Back to Home'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onDeckAnswerSubmitted(String answer, int questionIndex) async {
    final question = _session.questions[questionIndex];
    final isCorrect = answer == question.correctAnswer;

    setState(() {
      if (isCorrect) _correctAnswers++;
      _results.add(QuestionResult(
        questionId: question.id,
        isCorrect: isCorrect,
        timeSpent: 0,
        userAnswer: answer,
      ));
      // Reflect progress in header
      _currentQuestionIndex = questionIndex + 1;
    });

    // Persist answer via service (best-effort)
    try {
      final practiceService = context.read<PracticeModeService>();
      await practiceService.submitAnswer(
        sessionId: _session.id,
        answer: answer,
        timeSpent: 0,
      );
    } catch (_) {
      // ignore persistence errors for practice flow
    }
  }

  void _completeSession() {
    _timer?.cancel();
    setState(() {
      _isSessionComplete = true;
    });

    // Save session results
    _saveSessionResults();
  }

  Future<void> _saveSessionResults() async {
    try {
      final practiceService = context.read<PracticeModeService>();
      await practiceService.completeSession(_session.id);
    } catch (e) {
      // Handle error silently
    }
  }

  void _restartSession() {
    Navigator.of(context).pushReplacementNamed(
      '/practice-session',
      arguments: widget.arguments,
    );
  }

  void _tryDifferentMode() {
    Navigator.of(context).pushReplacementNamed('/ai-tutor');
  }

  void _goHome() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/home',
      (route) => false,
    );
  }

  int _getRemainingTime() {
    if (_session.timeLimit == null) return 0;
    return _session.timeLimit! - _totalTime;
  }

  Color _getTimeColor() {
    final remaining = _getRemainingTime();
    if (remaining > 60) return AppTheme.successColor;
    if (remaining > 30) return Colors.orange;
    return AppTheme.errorColor;
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  IconData _getCompletionIcon(int accuracy) {
    if (accuracy >= 90) return Icons.emoji_events;
    if (accuracy >= 70) return Icons.star;
    if (accuracy >= 50) return Icons.thumb_up;
    return Icons.school;
  }

  Color _getCompletionColor(int accuracy) {
    if (accuracy >= 90) return Colors.amber;
    if (accuracy >= 70) return AppTheme.successColor;
    if (accuracy >= 50) return AppTheme.primaryColor;
    return Colors.orange;
  }

  String _getCompletionTitle(int accuracy) {
    if (accuracy >= 90) return 'Excellent Work!';
    if (accuracy >= 70) return 'Great Job!';
    if (accuracy >= 50) return 'Good Effort!';
    return 'Keep Practicing!';
  }
}

class QuestionResult {
  QuestionResult({
    required this.questionId,
    required this.isCorrect,
    required this.timeSpent,
    required this.userAnswer,
  });
  final String questionId;
  final bool isCorrect;
  final int timeSpent;
  final String userAnswer;
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../models/practice/practice_models.dart';
import '../../../models/enhanced_battle.dart';
import '../../../services/battle/battle_practice_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ui/glass_card.dart';
import 'battle_practice_results_screen.dart';

class BattlePracticeSessionScreen extends StatefulWidget {
  const BattlePracticeSessionScreen({
    super.key,
    required this.sessionId,
  });

  final String sessionId;

  @override
  State<BattlePracticeSessionScreen> createState() =>
      _BattlePracticeSessionScreenState();
}

class _BattlePracticeSessionScreenState
    extends State<BattlePracticeSessionScreen> with TickerProviderStateMixin {
  final BattlePracticeService _practiceService = BattlePracticeService();

  BattlePracticeSession? _session;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _selectedAnswer;
  bool _showHint = false;

  Timer? _timer;
  int _elapsedSeconds = 0;
  int _questionElapsed = 0;

  // Animations
  late AnimationController _cardAnimController;
  late Animation<double> _cardAnimation;
  late AnimationController _progressAnimController;

  // AI opponent animation
  late AnimationController _aiThinkingController;

  @override
  void initState() {
    super.initState();

    _cardAnimController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _cardAnimation = CurvedAnimation(
      parent: _cardAnimController,
      curve: Curves.easeOutBack,
    );

    _progressAnimController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _aiThinkingController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _loadSession();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cardAnimController.dispose();
    _progressAnimController.dispose();
    _aiThinkingController.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    final session = await _practiceService.getSession(widget.sessionId);
    if (session != null && mounted) {
      setState(() {
        _session = session;
        _isLoading = false;
      });
      _cardAnimController.forward();
      _startTimer();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;
          _questionElapsed++;
        });

        // Check time limit
        if (_session?.timeLimit != null &&
            _elapsedSeconds >= _session!.timeLimit!) {
          _timer?.cancel();
          _onTimeUp();
        }
      }
    });
  }

  void _onTimeUp() {
    // Complete session due to time running out
    _completeSession();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading || _session == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.1),
                theme.colorScheme.secondary.withValues(alpha: 0.1),
              ],
            ),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final session = _session!;
    final currentQuestion = session.currentQuestion;

    if (currentQuestion == null || session.isComplete) {
      return BattlePracticeResultsScreen(sessionId: widget.sessionId);
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.1),
              theme.colorScheme.secondary.withValues(alpha: 0.1),
              theme.colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(session),
              Expanded(
                child: _buildQuestionContent(session, currentQuestion),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BattlePracticeSession session) {
    final theme = Theme.of(context);
    final mode = session.mode;
    final progress = session.progressPercentage;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Top row
          Row(
            children: [
              // Close button
              IconButton(
                onPressed: _showExitDialog,
                icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
              ),

              // Mode indicator
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: mode.color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(mode.icon, size: 16, color: mode.color),
                          const SizedBox(width: 6),
                          Text(
                            mode.displayName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: mode.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Timer / Streak
              _buildTimerOrStreak(session),
            ],
          ),

          const SizedBox(height: 12),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor:
                  theme.colorScheme.onSurface.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(mode.color),
            ),
          ),

          const SizedBox(height: 8),

          // Question counter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${session.currentQuestionIndex + 1} of ${session.questions.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              Row(
                children: [
                  Icon(Icons.check_circle,
                      size: 14, color: AppTheme.successColor),
                  const SizedBox(width: 4),
                  Text(
                    '${session.correctAnswers}',
                    style: TextStyle(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.cancel, size: 14, color: AppTheme.errorColor),
                  const SizedBox(width: 4),
                  Text(
                    '${session.incorrectAnswers}',
                    style: TextStyle(
                      color: AppTheme.errorColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // AI Opponent bar (for AI Duel)
          if (session.aiOpponent != null) ...[
            const SizedBox(height: 12),
            _buildAIOpponentBar(session),
          ],
        ],
      ),
    );
  }

  Widget _buildTimerOrStreak(BattlePracticeSession session) {
    final theme = Theme.of(context);

    // Show countdown for timed sessions
    if (session.timeLimit != null) {
      final remaining = session.timeLimit! - _elapsedSeconds;
      final isLow = remaining < 60;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isLow
              ? Colors.red.withValues(alpha: 0.2)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer,
              size: 16,
              color: isLow ? Colors.red : theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 4),
            Text(
              _formatTime(remaining),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isLow ? Colors.red : theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      );
    }

    // Show streak for non-timed sessions
    if (session.streak >= 2) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.local_fire_department,
                size: 16, color: Colors.orange),
            const SizedBox(width: 4),
            Text(
              '${session.streak}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox(width: 48);
  }

  Widget _buildAIOpponentBar(BattlePracticeSession session) {
    final theme = Theme.of(context);
    final ai = session.aiOpponent!;
    final userScore = session.questionResults.fold<int>(
      0,
      (sum, r) => sum + r.totalPoints,
    );

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // User score
            Expanded(
              child: Column(
                children: [
                  const Text('You'),
                  Text(
                    '$userScore',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),

            // VS
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'VS',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),

            // AI score
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(ai.personality.avatar),
                      const SizedBox(width: 4),
                      Text(ai.personality.displayName,
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  Text(
                    '${ai.score}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionContent(
    BattlePracticeSession session,
    BattleQuestion question,
  ) {
    final theme = Theme.of(context);

    return ScaleTransition(
      scale: _cardAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Difficulty badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getDifficultyColor(question.difficulty)
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    question.difficulty.displayName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _getDifficultyColor(question.difficulty),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${question.points} pts',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Question text
            GlassCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  question.question,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Options
            ...question.options.asMap().entries.map((entry) {
              final index = entry.key;
              final option = entry.value;
              final letter = String.fromCharCode(65 + index);
              final isSelected = _selectedAnswer == option;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildOptionButton(
                  letter: letter,
                  text: option,
                  isSelected: isSelected,
                  onTap: _isSubmitting ? null : () => _selectAnswer(option),
                ),
              );
            }),

            const SizedBox(height: 20),

            // Hint section
            if (question.hint != null && question.hint!.isNotEmpty) ...[
              if (!_showHint)
                TextButton.icon(
                  onPressed: () => setState(() => _showHint = true),
                  icon: const Icon(Icons.lightbulb_outline),
                  label: const Text('Show Hint'),
                )
              else
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb, color: Colors.amber, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            question.hint!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],

            const SizedBox(height: 24),

            // Action buttons
            Row(
              children: [
                // Skip button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : () => _skipQuestion(),
                    icon: const Icon(Icons.skip_next),
                    label: const Text('Skip'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Submit button
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _selectedAnswer == null || _isSubmitting
                        ? null
                        : _submitAnswer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: session.mode.color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit Answer',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionButton({
    required String letter,
    required String text,
    required bool isSelected,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final mode = _session?.mode ?? PracticeModeType.aiDuel;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? mode.color.withValues(alpha: 0.15)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? mode.color
                  : theme.colorScheme.outline.withValues(alpha: 0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isSelected
                      ? mode.color
                      : theme.colorScheme.onSurface.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : null,
                  ),
                ),
              ),
              if (isSelected) Icon(Icons.check_circle, color: mode.color),
            ],
          ),
        ),
      ),
    );
  }

  Color _getDifficultyColor(BattleDifficulty difficulty) {
    switch (difficulty) {
      case BattleDifficulty.easy:
        return Colors.green;
      case BattleDifficulty.medium:
        return Colors.orange;
      case BattleDifficulty.hard:
        return Colors.red;
      case BattleDifficulty.mixed:
        return Colors.purple;
    }
  }

  String _formatTime(int seconds) {
    if (seconds < 0) seconds = 0;
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  void _selectAnswer(String answer) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedAnswer = answer;
    });
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null || _session == null) return;

    setState(() => _isSubmitting = true);

    try {
      final result = await _practiceService.submitAnswer(
        sessionId: widget.sessionId,
        answer: _selectedAnswer!,
        timeSpent: _questionElapsed,
        hintUsed: _showHint,
      );

      // Haptic feedback
      if (result.isCorrect) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.heavyImpact();
      }

      // Show result briefly
      if (mounted) {
        _showAnswerResult(result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showAnswerResult(PracticeQuestionResult result) {
    final currentQuestion = _session!.currentQuestion;

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: result.isCorrect ? Colors.green.shade50 : Colors.red.shade50,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                result.isCorrect ? Icons.check_circle : Icons.cancel,
                size: 64,
                color: result.isCorrect
                    ? AppTheme.successColor
                    : AppTheme.errorColor,
              ),
              const SizedBox(height: 16),
              Text(
                result.isCorrect ? 'Correct!' : 'Incorrect',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: result.isCorrect
                      ? AppTheme.successColor
                      : AppTheme.errorColor,
                ),
              ),
              if (result.totalPoints > 0) ...[
                const SizedBox(height: 8),
                Text(
                  '+${result.totalPoints} points',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ],
              if (!result.isCorrect && currentQuestion != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Correct answer: ${currentQuestion.correctAnswer}',
                  style: const TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ],

              // AI result (for AI Duel)
              if (result.aiCorrect != null) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _session!.aiOpponent!.personality.avatar,
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      result.aiCorrect! ? 'AI got it right' : 'AI got it wrong',
                      style: TextStyle(
                        color: result.aiCorrect!
                            ? AppTheme.successColor
                            : AppTheme.errorColor,
                      ),
                    ),
                    if (result.beatAI) ...[
                      const SizedBox(width: 8),
                      const Text('🏆 You beat the AI!',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ],

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _nextQuestion();
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _skipQuestion() async {
    if (_session == null) return;

    setState(() => _isSubmitting = true);

    try {
      await _practiceService.skipQuestion(
        sessionId: widget.sessionId,
        timeSpent: _questionElapsed,
      );

      _nextQuestion();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _nextQuestion() {
    // Reset state
    setState(() {
      _selectedAnswer = null;
      _showHint = false;
      _questionElapsed = 0;
      _isSubmitting = false;
    });

    // Reload session
    _loadSession();

    // Animate card
    _cardAnimController.reset();
    _cardAnimController.forward();
  }

  Future<void> _completeSession() async {
    try {
      final session = await _practiceService.completeSession(widget.sessionId);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BattlePracticeResultsScreen(sessionId: session.id),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error completing session: $e')),
        );
      }
    }
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Practice?'),
        content: const Text(
          'Your progress will be saved and you can resume later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _practiceService.pauseSession(widget.sessionId);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Pause & Exit'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _practiceService.abandonSession(widget.sessionId);
              if (mounted) Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Abandon'),
          ),
        ],
      ),
    );
  }
}

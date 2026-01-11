import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'dart:math';
import '../../../models/practice/practice_models.dart';
import '../../../services/battle/battle_practice_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ui/glass_card.dart';

class BattlePracticeResultsScreen extends StatefulWidget {
  const BattlePracticeResultsScreen({
    super.key,
    required this.sessionId,
  });

  final String sessionId;

  @override
  State<BattlePracticeResultsScreen> createState() =>
      _BattlePracticeResultsScreenState();
}

class _BattlePracticeResultsScreenState
    extends State<BattlePracticeResultsScreen>
    with SingleTickerProviderStateMixin {
  final BattlePracticeService _practiceService = BattlePracticeService();
  late ConfettiController _confettiController;
  late AnimationController _animController;

  BattlePracticeSession? _session;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _loadSession();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    final session = await _practiceService.getSession(widget.sessionId);
    if (session != null && mounted) {
      setState(() {
        _session = session;
        _isLoading = false;
      });
      _animController.forward();

      // Play confetti for good scores
      if (session.accuracy >= 0.8) {
        _confettiController.play();
      }
    }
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

    return Scaffold(
      body: Stack(
        children: [
          // Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  session.mode.color.withValues(alpha: 0.2),
                  theme.colorScheme.surface,
                ],
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildHeader(session),
                  const SizedBox(height: 24),
                  _buildScoreCard(session),
                  const SizedBox(height: 20),
                  _buildStatsGrid(session),
                  if (session.aiOpponent != null) ...[
                    const SizedBox(height: 20),
                    _buildAIDuelResult(session),
                  ],
                  const SizedBox(height: 20),
                  _buildRewardsCard(session),
                  const SizedBox(height: 20),
                  _buildQuestionReview(session),
                  const SizedBox(height: 32),
                  _buildActionButtons(session),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: pi / 2,
              maxBlastForce: 5,
              minBlastForce: 2,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              gravity: 0.1,
              colors: [
                session.mode.color,
                Colors.orange,
                Colors.yellow,
                Colors.green,
                Colors.blue,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BattlePracticeSession session) {
    final theme = Theme.of(context);
    final mode = session.mode;

    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: mode.color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(mode.icon, size: 48, color: mode.color),
        ),
        const SizedBox(height: 16),
        Text(
          '${mode.displayName} Complete!',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _getResultMessage(session.accuracy),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  String _getResultMessage(double accuracy) {
    if (accuracy >= 0.9) return 'Outstanding performance! 🌟';
    if (accuracy >= 0.8) return 'Excellent work! 🎉';
    if (accuracy >= 0.7) return 'Good job! Keep practicing! 💪';
    if (accuracy >= 0.5) return 'Not bad! Room for improvement.';
    return 'Keep practicing, you\'ll get there!';
  }

  Widget _buildScoreCard(BattlePracticeSession session) {
    final theme = Theme.of(context);
    final accuracy = session.accuracy;
    final color = _getAccuracyColor(accuracy);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Animated score circle
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: accuracy),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutBack,
              builder: (context, value, child) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 150,
                      height: 150,
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 12,
                        backgroundColor:
                            theme.colorScheme.onSurface.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(value * 100).toStringAsFixed(0)}%',
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        Text(
                          'Accuracy',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMiniStat(
                  '${session.correctAnswers}',
                  'Correct',
                  AppTheme.successColor,
                ),
                _buildMiniStat(
                  '${session.incorrectAnswers}',
                  'Incorrect',
                  AppTheme.errorColor,
                ),
                _buildMiniStat(
                  '${session.skipsUsed}',
                  'Skipped',
                  Colors.grey,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(BattlePracticeSession session) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.timer,
            value: _formatDuration(session.duration),
            label: 'Duration',
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.local_fire_department,
            value: '${session.maxStreak}',
            label: 'Best Streak',
            color: Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.speed,
            value: _formatAvgTime(session),
            label: 'Avg Time',
            color: Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIDuelResult(BattlePracticeSession session) {
    final theme = Theme.of(context);
    final ai = session.aiOpponent!;
    final userScore = session.questionResults.fold<int>(
      0,
      (sum, r) => sum + r.totalPoints,
    );

    final userWon = userScore > ai.score;
    final tie = userScore == ai.score;

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              tie
                  ? "It's a Tie!"
                  : userWon
                      ? 'You Won! 🏆'
                      : 'AI Won This Round',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: tie
                    ? Colors.orange
                    : userWon
                        ? AppTheme.successColor
                        : AppTheme.errorColor,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 30,
                        child: Icon(Icons.person, size: 30),
                      ),
                      const SizedBox(height: 8),
                      const Text('You'),
                      Text(
                        '$userScore',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.purple.withValues(alpha: 0.2),
                        child: Text(
                          ai.personality.avatar,
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(ai.personality.displayName),
                      Text(
                        '${ai.score}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardsCard(BattlePracticeSession session) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rewards Earned',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          '+${session.xpEarned} XP',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.monetization_on, color: Colors.amber),
                        const SizedBox(width: 8),
                        Text(
                          '+${session.coinsEarned}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Achievements unlocked
            if (session.achievementsUnlocked.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                '🏆 Achievements Unlocked',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: session.achievementsUnlocked.map((a) {
                  return Chip(
                    label: Text(a),
                    backgroundColor: Colors.amber.withValues(alpha: 0.2),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionReview(BattlePracticeSession session) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question Review',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () => _showFullReview(session),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Show first 3 results
            ...session.questionResults.take(3).map((result) {
              return _buildQuestionResultItem(result, session);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionResultItem(
    PracticeQuestionResult result,
    BattlePracticeSession session,
  ) {
    final theme = Theme.of(context);
    final question = session.questions.firstWhere(
      (q) => q.id == result.questionId,
      orElse: () => session.questions.first,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: result.isCorrect
            ? AppTheme.successColor.withValues(alpha: 0.1)
            : AppTheme.errorColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: result.isCorrect
              ? AppTheme.successColor.withValues(alpha: 0.3)
              : AppTheme.errorColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: result.isCorrect
                  ? AppTheme.successColor
                  : AppTheme.errorColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              result.isCorrect ? Icons.check : Icons.close,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.question,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  '${result.timeSpent}s • ${result.totalPoints} pts',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BattlePracticeSession session) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _restartPractice(session),
            icon: const Icon(Icons.replay),
            label: const Text('Practice Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: session.mode.color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.home),
                label: const Text('Home'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _shareResults(session),
                icon: const Icon(Icons.share),
                label: const Text('Share'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getAccuracyColor(double accuracy) {
    if (accuracy >= 0.8) return Colors.green;
    if (accuracy >= 0.6) return Colors.orange;
    return Colors.red;
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    }
    if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds.remainder(60)}s';
    }
    return '${duration.inSeconds}s';
  }

  String _formatAvgTime(BattlePracticeSession session) {
    if (session.questionResults.isEmpty) return '0s';
    final total = session.questionResults.fold<int>(
      0,
      (sum, r) => sum + r.timeSpent,
    );
    final avg = total ~/ session.questionResults.length;
    return '${avg}s';
  }

  void _showFullReview(BattlePracticeSession session) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Full Review',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: session.questionResults.length,
                      itemBuilder: (context, index) {
                        final result = session.questionResults[index];
                        final question = session.questions[index];
                        return _buildFullReviewItem(
                            index + 1, question, result);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFullReviewItem(
    int number,
    dynamic question,
    PracticeQuestionResult result,
  ) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: result.isCorrect
                        ? AppTheme.successColor
                        : AppTheme.errorColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '$number',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    result.isCorrect ? 'Correct' : 'Incorrect',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: result.isCorrect
                          ? AppTheme.successColor
                          : AppTheme.errorColor,
                    ),
                  ),
                ),
                Text(
                  '${result.timeSpent}s',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              question.question,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            if (!result.isCorrect) ...[
              Text(
                'Your answer: ${result.userAnswer}',
                style: TextStyle(color: AppTheme.errorColor),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              'Correct: ${result.correctAnswer}',
              style: TextStyle(
                color: AppTheme.successColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (question.explanation.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        question.explanation,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _restartPractice(BattlePracticeSession session) async {
    Navigator.pop(context);
  }

  void _shareResults(BattlePracticeSession session) {
    // Would implement share functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share feature coming soon!')),
    );
  }
}

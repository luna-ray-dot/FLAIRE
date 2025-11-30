import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/battle_replay.dart';
import '../models/battle_statistics.dart'; // For BattleResult enum
import '../services/battle_replay_service.dart';
import '../providers/auth_provider.dart';
import '../providers/gradient_theme_provider.dart';
import '../theme/app_theme.dart';
import '../config/responsive_typography.dart';
import '../widgets/ui/glass_card.dart';
import '../widgets/animations/animated_card.dart';
import '../navigation/app_router.dart';
import '../l10n/app_localizations.dart';

/// Battle Replay Screen - Watch past battles question by question
class BattleReplayScreen extends StatefulWidget {
  const BattleReplayScreen({
    super.key,
    required this.battleId,
  });

  final String battleId;

  @override
  State<BattleReplayScreen> createState() => _BattleReplayScreenState();
}

class _BattleReplayScreenState extends State<BattleReplayScreen> {
  final BattleReplayService _replayService = BattleReplayService();
  BattleReplay? _replay;
  bool _isLoading = true;
  String? _error;
  int _currentQuestionIndex = 0;
  bool _showExplanation = false;

  @override
  void initState() {
    super.initState();
    _loadReplay();
  }

  Future<void> _loadReplay() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        final l10n = AppLocalizations.of(context);
        throw Exception(l10n?.userNotAuthenticated ?? 'User not authenticated');
      }

      final replay = await _replayService.getFormattedBattleReplay(
        widget.battleId,
        userId,
      );

      setState(() {
        _replay = replay;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _goToQuestion(int index) {
    if (_replay != null && index >= 0 && index < _replay!.questions.length) {
      setState(() {
        _currentQuestionIndex = index;
        _showExplanation = false;
      });
    }
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < (_replay?.questions.length ?? 0) - 1) {
      _goToQuestion(_currentQuestionIndex + 1);
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _goToQuestion(_currentQuestionIndex - 1);
    }
  }

  void _viewOpponentProfile() {
    if (_replay != null) {
      Navigator.pushNamed(
        context,
        AppRouter.userProfileRoute,
        arguments: {'userId': _replay!.opponentId},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n?.battleReplay ?? 'Battle Replay'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: context.watch<GradientThemeProvider>().currentGradient,
        ),
        child: SafeArea(
          child: _isLoading
              ? _buildLoadingState()
              : _error != null
                  ? _buildErrorState()
                  : _replay != null
                      ? _buildReplayContent()
                      : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.white),
          const SizedBox(height: 16),
          Text(
            l10n?.loadingReplay ?? 'Loading replay...',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                l10n?.errorLoadingReplay ?? 'Error Loading Replay',
                style: ResponsiveTypography.title1(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _error ?? (l10n?.unknownError ?? 'Unknown error'),
                style: ResponsiveTypography.body2(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadReplay,
                icon: const Icon(Icons.refresh),
                label: Text(l10n?.retry ?? 'Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReplayContent() {
    final l10n = AppLocalizations.of(context);
    final replay = _replay!;
    final currentQuestion = replay.questions[_currentQuestionIndex];

    return Column(
      children: [
        // Header with battle info
        _buildHeader(replay, l10n),

        // Timeline
        _buildTimeline(replay),

        // Question card
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildQuestionCard(currentQuestion, replay, l10n),
                const SizedBox(height: 16),
                _buildPerformanceCard(currentQuestion, l10n),
                if (_showExplanation) ...[
                  const SizedBox(height: 16),
                  _buildExplanationCard(currentQuestion, l10n),
                ],
              ],
            ),
          ),
        ),

        // Navigation controls
        _buildNavigationControls(replay, l10n),
      ],
    );
  }

  Widget _buildHeader(BattleReplay replay, AppLocalizations? l10n) {
    return GlassCard(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      replay.subject,
                      style: ResponsiveTypography.caption1(context).copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    GestureDetector(
                      onTap: _viewOpponentProfile,
                      child: Text(
                        'vs ${replay.opponentName}',
                        style: ResponsiveTypography.title2(context).copyWith(
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white54,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _getResultColor(replay.result),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  replay.resultText,
                  style: ResponsiveTypography.body1(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildScoreDisplay(l10n?.you ?? 'You', replay.myFinalScore, true),
              Text(
                '-',
                style: ResponsiveTypography.title1(context).copyWith(
                  color: Colors.white70,
                ),
              ),
              _buildScoreDisplay(
                replay.opponentName,
                replay.opponentFinalScore,
                false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreDisplay(String name, int score, bool isMe) {
    return Column(
      children: [
        Text(
          name,
          style: ResponsiveTypography.caption1(context).copyWith(
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          score.toString(),
          style: ResponsiveTypography.title1(context).copyWith(
            fontWeight: FontWeight.bold,
            color: isMe ? AppTheme.accentColor : Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeline(BattleReplay replay) {
    return Container(
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: replay.questions.length,
          itemBuilder: (context, index) {
            final question = replay.questions[index];
            final isActive = index == _currentQuestionIndex;

            return GestureDetector(
              onTap: () => _goToQuestion(index),
              child: Container(
                width: 50,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.white.withValues(alpha: 0.3)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _getQuestionMarkerColor(question),
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Q${index + 1}',
                      style: ResponsiveTypography.caption1(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Icon(
                      question.myCorrect ? Icons.check_circle : Icons.cancel,
                      size: 16,
                      color: _getQuestionMarkerColor(question),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuestionCard(
      ReplayQuestion question, BattleReplay replay, AppLocalizations? l10n) {
    return AnimatedCard(
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n?.questionOf(
                          question.questionNumber, replay.questions.length) ??
                      'Question ${question.questionNumber} of ${replay.questions.length}',
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: Colors.white70,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: question.myCorrect
                        ? Colors.green.withValues(alpha: 0.3)
                        : Colors.red.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    question.performanceAnnotation,
                    style: ResponsiveTypography.caption1(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              question.questionText,
              style: ResponsiveTypography.body1(context).copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            ...question.options.asMap().entries.map((entry) {
              final index = entry.key;
              final option = entry.value;
              final letter = String.fromCharCode(65 + index); // A, B, C, D

              return _buildOptionTile(
                letter,
                option,
                question,
                l10n,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile(
    String letter,
    String option,
    ReplayQuestion question,
    AppLocalizations? l10n,
  ) {
    final isCorrect = question.isCorrectOption(option);
    final isMyAnswer = question.isMyAnswer(option);
    final isOpponentAnswer = question.isOpponentAnswer(option);

    Color? backgroundColor;
    Color? borderColor;
    IconData? icon;

    if (isCorrect) {
      backgroundColor = Colors.green.withValues(alpha: 0.2);
      borderColor = Colors.green;
      icon = Icons.check_circle;
    } else if (isMyAnswer || isOpponentAnswer) {
      backgroundColor = Colors.red.withValues(alpha: 0.2);
      borderColor = Colors.red;
      icon = Icons.cancel;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                letter,
                style: ResponsiveTypography.body1(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              option,
              style: ResponsiveTypography.body2(context),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 8),
            Icon(icon, color: borderColor, size: 20),
          ],
          if (isMyAnswer) ...[
            const SizedBox(width: 8),
            Text(
              l10n?.you ?? 'You',
              style: ResponsiveTypography.caption1(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          if (isOpponentAnswer) ...[
            const SizedBox(width: 8),
            Text(
              l10n?.opp ?? 'Opp',
              style: ResponsiveTypography.caption1(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPerformanceCard(
      ReplayQuestion question, AppLocalizations? l10n) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.speed, size: 20),
              const SizedBox(width: 8),
              Text(
                l10n?.performance ?? 'Performance',
                style: ResponsiveTypography.body1(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildPerformanceRow(
            l10n?.yourTime ?? 'Your Time',
            _formatTime(question.myResponseTime),
            question.fastestPlayer == FastestPlayer.me,
          ),
          const SizedBox(height: 8),
          _buildPerformanceRow(
            l10n?.opponentTime ?? 'Opponent Time',
            _formatTime(question.opponentResponseTime),
            question.fastestPlayer == FastestPlayer.opponent,
          ),
          const SizedBox(height: 8),
          _buildPerformanceRow(
            l10n?.points ?? 'Points',
            '+${question.points}',
            false,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _showExplanation = !_showExplanation;
              });
            },
            icon:
                Icon(_showExplanation ? Icons.expand_less : Icons.expand_more),
            label: Text(_showExplanation
                ? (l10n?.hideExplanation ?? 'Hide Explanation')
                : (l10n?.showExplanation ?? 'Show Explanation')),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceRow(String label, String value, bool highlight) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: ResponsiveTypography.body2(context).copyWith(
            color: Colors.white70,
          ),
        ),
        Row(
          children: [
            Text(
              value,
              style: ResponsiveTypography.body2(context).copyWith(
                fontWeight: FontWeight.bold,
                color: highlight ? AppTheme.accentColor : Colors.white,
              ),
            ),
            if (highlight) ...[
              const SizedBox(width: 4),
              const Icon(Icons.bolt, size: 16, color: AppTheme.accentColor),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildExplanationCard(
      ReplayQuestion question, AppLocalizations? l10n) {
    return AnimatedCard(
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n?.explanation ?? 'Explanation',
                  style: ResponsiveTypography.body1(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              question.explanation,
              style: ResponsiveTypography.body2(context),
            ),
            if (question.hint != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.tips_and_updates, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        question.hint!,
                        style: ResponsiveTypography.caption1(context),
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

  Widget _buildNavigationControls(BattleReplay replay, AppLocalizations? l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _currentQuestionIndex > 0 ? _previousQuestion : null,
            icon: const Icon(Icons.arrow_back),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              disabledBackgroundColor: Colors.grey.withValues(alpha: 0.1),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              l10n?.questionOf(
                      _currentQuestionIndex + 1, replay.questions.length) ??
                  'Question ${_currentQuestionIndex + 1} of ${replay.questions.length}',
              textAlign: TextAlign.center,
              style: ResponsiveTypography.body1(context).copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          IconButton(
            onPressed: _currentQuestionIndex < replay.questions.length - 1
                ? _nextQuestion
                : null,
            icon: const Icon(Icons.arrow_forward),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              disabledBackgroundColor: Colors.grey.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }

  Color _getResultColor(BattleResult result) {
    switch (result) {
      case BattleResult.win:
        return Colors.green;
      case BattleResult.loss:
        return Colors.red;
      case BattleResult.draw:
        return Colors.orange;
    }
  }

  Color _getQuestionMarkerColor(ReplayQuestion question) {
    if (question.myCorrect) {
      return Colors.green;
    } else if (question.iAnswered) {
      return Colors.red;
    }
    return Colors.grey;
  }

  String _formatTime(int? milliseconds) {
    if (milliseconds == null) return 'N/A';
    final seconds = milliseconds / 1000;
    return '${seconds.toStringAsFixed(1)}s';
  }
}

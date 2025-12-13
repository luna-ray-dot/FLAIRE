// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../models/enhanced_battle.dart' as eb;
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import 'battle_lobby_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/theme_helper.dart';
import '../battle_statistics_screen.dart';
import '../battle_replay_screen.dart';
import '../../navigation/app_router.dart';
import '../../services/haptic_feedback_service.dart';

class BattleResultsScreen extends StatefulWidget {
  const BattleResultsScreen({
    super.key,
    required this.battleId,
    required this.subject,
  });
  final String battleId;
  final String subject;

  @override
  State<BattleResultsScreen> createState() => _BattleResultsScreenState();
}

class _BattleResultsScreenState extends State<BattleResultsScreen>
    with TickerProviderStateMixin {
  late AnimationController _celebrationController;
  late AnimationController _resultsController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _resultsController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _resultsController,
      curve: Curves.easeInOut,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _celebrationController.forward();
      Future.delayed(const Duration(milliseconds: 500), () {
        _resultsController.forward();
      });
      // Trigger haptic feedback based on battle result
      _triggerResultHaptics();
    });
  }

  void _triggerResultHaptics() {
    final battleProvider = context.read<EnhancedBattleProvider>();
    final battle = battleProvider.currentBattle;
    if (battle == null) return;

    final isWinner = battle.results?.winner?.isWinner ?? false;
    final haptics = HapticFeedbackService();

    if (isWinner) {
      haptics.battleVictory();
    } else {
      haptics.battleDefeat();
    }
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _resultsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer<EnhancedBattleProvider>(
          builder: (context, battleProvider, child) {
            if (battleProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final battle = battleProvider.currentBattle;
            if (battle == null) {
              return _buildErrorState();
            }

            return SafeArea(
              child: Column(
                children: [
                  _buildHeader(battle),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildCelebrationSection(battle),
                          const SizedBox(height: 24),
                          _buildResultsSection(battle),
                          const SizedBox(height: 24),
                          _buildStatsSection(battle),
                          const SizedBox(height: 24),
                          _buildActionButtons(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(eb.EnhancedBattle battle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        boxShadow: [
          BoxShadow(
            color: context.surfaceColor.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close, color: context.onPrimaryColor),
          ),
          Expanded(
            child: Text(
              'Battle Results',
              textAlign: TextAlign.center,
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: context.onPrimaryColor,
              ),
            ),
          ),
          const SizedBox(width: 48), // Balance the close button
        ],
      ),
    );
  }

  Widget _buildCelebrationSection(eb.EnhancedBattle battle) {
    final isWinner = battle.results?.winner?.isWinner ?? false;

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: AnimatedCard(
            child: GlassCard(
              padding: const EdgeInsets.all(32),
              borderRadius: 16,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isWinner
                    ? [AppTheme.successColor, AppTheme.accentColor]
                    : [AppTheme.primaryColor, AppTheme.secondaryColor],
              ),
              child: Column(
                children: [
                  Icon(
                    isWinner ? Icons.emoji_events : Icons.sports_esports,
                    size: 80,
                    color: context.overlayIconColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isWinner ? 'VICTORY!' : 'BATTLE COMPLETE',
                    style: glassTextStyle(
                      ResponsiveTypography.display3(context),
                      color: context.overlayTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isWinner
                        ? 'Congratulations! You won the battle!'
                        : 'Great effort! Better luck next time!',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: context.overlayTextColor.withValues(alpha: 0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildResultsSection(eb.EnhancedBattle battle) {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Battle Results',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  _buildPlayerResult(
                    battle,
                    battle.results?.participants.isNotEmpty == true
                        ? battle.results!.participants.first
                        : null,
                    battle.results?.participants.isNotEmpty == true &&
                        battle.results!.participants.first.isWinner,
                    battle.results?.participants.isNotEmpty == true
                        ? battle.results!.participants.first.score
                        : 0,
                    battle.results?.participants.isNotEmpty == true &&
                        battle.results!.participants.first.isWinner,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 1,
                    color: context.dividerColor.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
                  _buildPlayerResult(
                    battle,
                    battle.results?.participants.length == 2
                        ? battle.results!.participants[1]
                        : null,
                    battle.results?.participants.length == 2
                        ? battle.results!.participants[1].isWinner
                        : false,
                    battle.results?.participants.length == 2
                        ? battle.results!.participants[1].score
                        : 0,
                    battle.results?.participants.length == 2
                        ? battle.results!.participants[1].isWinner
                        : false,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayerResult(
      eb.EnhancedBattle battle,
      eb.ParticipantResult? player,
      bool isCurrentUser,
      int score,
      bool isWinner) {
    return Row(
      children: [
        GestureDetector(
          onTap: player?.userId != null
              ? () {
                  Navigator.pushNamed(
                    context,
                    AppRouter.userProfileRoute,
                    arguments: {'userId': player!.userId},
                  );
                }
              : null,
          child: CircleAvatar(
            radius: 25,
            backgroundColor:
                isCurrentUser ? AppTheme.primaryColor : context.textSecondary,
            child: Text(
              (player?.username.isNotEmpty == true)
                  ? player!.username[0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: context.onPrimaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: player?.userId != null
                        ? () {
                            Navigator.pushNamed(
                              context,
                              AppRouter.userProfileRoute,
                              arguments: {'userId': player!.userId},
                            );
                          }
                        : null,
                    child: Text(
                      player?.username ?? 'Unknown Player',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  if (isCurrentUser) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'YOU',
                        style: TextStyle(
                          color: context.onPrimaryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                '${player?.score ?? 0}/${battle.questions.length} correct',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              ),
            ],
          ),
        ),
        Column(
          children: [
            Text(
              '$score',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isWinner
                        ? AppTheme.successColor
                        : AppTheme.primaryColor,
                  ),
            ),
            Text(
              'points',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
          ],
        ),
        if (isWinner) ...[
          const SizedBox(width: 8),
          const Icon(
            Icons.emoji_events,
            color: AppTheme.accentColor,
            size: 24,
          ),
        ],
      ],
    );
  }

  Widget _buildStatsSection(eb.EnhancedBattle battle) {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Battle Statistics',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatItem(
                          'Questions',
                          '${battle.questions.length}',
                          Icons.quiz,
                          AppTheme.primaryColor,
                        ),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          'Duration',
                          '${(battle.questions.length * battle.timePerQuestion) ~/ 60}m',
                          Icons.timer,
                          AppTheme.warningColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatItem(
                          'Subject',
                          battle.subject,
                          Icons.school,
                          AppTheme.accentColor,
                        ),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          'Difficulty',
                          battle.difficulty.name,
                          Icons.trending_up,
                          AppTheme.errorColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // View Replay button (featured)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    BattleReplayScreen(battleId: widget.battleId),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: context.onPrimaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.replay_outlined, size: 24),
            label: Text(
              'View Replay',
              style: ResponsiveTypography.title3(context).copyWith(
                color: context.onPrimaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const BattleLobbyScreen()),
                ),
                icon: const Icon(Icons.replay),
                label: const Text('Battle Again'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.home),
                label: const Text('Back Home'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const BattleStatisticsScreen(),
              ),
            ),
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('View Detailed Statistics'),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            'Battle Results Error',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Unable to load battle results. Please try again.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Go Back'),
          ),
        ],
      ),
    );
  }
}

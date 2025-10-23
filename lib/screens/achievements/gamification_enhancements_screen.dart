import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/gamification_enhancement_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import 'package:provider/provider.dart';
import '../../utils/logger.dart';

/// Gamification Enhancement Screen
/// Features: Streak milestones, streak freeze, leaderboards, level progress
class GamificationEnhancementsScreen extends StatefulWidget {
  const GamificationEnhancementsScreen({super.key});

  @override
  State<GamificationEnhancementsScreen> createState() =>
      _GamificationEnhancementsScreenState();
}

class _GamificationEnhancementsScreenState
    extends State<GamificationEnhancementsScreen>
    with SingleTickerProviderStateMixin {
  final GamificationEnhancementService _gamificationService =
      GamificationEnhancementService();

  Map<String, dynamic> _levelProgress = {};
  List<Map<String, dynamic>> _leaderboard = [];
  int _remainingFreezes = 0;
  bool _isLoading = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _loadGamificationData();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadGamificationData() async {
    setState(() => _isLoading = true);

    try {
      final progress = await _gamificationService.getLevelProgress();
      final freezes = await _gamificationService.getRemainingStreakFreezes();
      final leaderboard = await _gamificationService.getLeaderboard(
        limit: 10,
        period: 'all-time',
      );

      setState(() {
        _levelProgress = progress;
        _remainingFreezes = freezes;
        _leaderboard = leaderboard;
      });
    } catch (e) {
      Logger.error('Error loading gamification data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient:
              gradientProvider.getGradientForType(GradientType.achievement),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadGamificationData,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppTheme.spacingM),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLevelCard(),
                              const SizedBox(height: AppTheme.spacingM),
                              _buildStreakMilestonesCard(),
                              const SizedBox(height: AppTheme.spacingM),
                              _buildStreakFreezeCard(),
                              const SizedBox(height: AppTheme.spacingM),
                              _buildPointValuesCard(),
                              const SizedBox(height: AppTheme.spacingM),
                              _buildLeaderboardCard(),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(
            child: AppTheme.gradientText(
              'Achievements',
              style: AppTheme.headline2.copyWith(color: Colors.white),
            ),
          ),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.15),
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.spacingS),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLevelCard() {
    final level = _levelProgress['level'] ?? 1;
    final totalPoints = _levelProgress['totalPoints'] ?? 0;
    final progressPercent =
        (_levelProgress['progressPercent'] ?? 0.0) as double;
    final nextLevelPoints = _levelProgress['nextLevelPoints'] ?? 100;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$level',
                  style: AppTheme.headline2.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level $level',
                      style: AppTheme.headline3
                          .copyWith(color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: AppTheme.spacingXS),
                    Text(
                      '$totalPoints XP',
                      style: AppTheme.bodyMedium
                          .copyWith(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingM,
                  vertical: AppTheme.spacingS,
                ),
                decoration: BoxDecoration(
                  gradient: AppTheme.successGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star, color: Colors.white, size: 16),
                    const SizedBox(width: AppTheme.spacingXS),
                    Text(
                      '$nextLevelPoints to next',
                      style: AppTheme.bodySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            child: LinearProgressIndicator(
              value: progressPercent / 100,
              minHeight: 12,
              backgroundColor: Colors.grey.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppTheme.successColor,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            '${progressPercent.toStringAsFixed(0)}% to Level ${level + 1}',
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakMilestonesCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department,
                  color: AppTheme.errorColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Streak Milestones',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildMilestoneItem(7, '70 XP', false),
          const SizedBox(height: AppTheme.spacingS),
          _buildMilestoneItem(30, '300 XP', false),
          const SizedBox(height: AppTheme.spacingS),
          _buildMilestoneItem(100, '1000 XP', false),
        ],
      ),
    );
  }

  Widget _buildMilestoneItem(int days, String reward, bool achieved) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        gradient: achieved
            ? AppTheme.successGradient
            : LinearGradient(
                colors: [
                  Colors.grey.shade200,
                  Colors.grey.shade300,
                ],
              ),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: achieved
              ? Colors.transparent
              : AppTheme.borderColor.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingS),
            decoration: BoxDecoration(
              color: achieved ? Colors.white.withValues(alpha: 0.3) : Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_fire_department,
              color: achieved ? Colors.white : AppTheme.errorColor,
              size: 24,
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$days-Day Streak',
                  style: AppTheme.headline6.copyWith(
                    color: achieved ? Colors.white : AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  achieved ? 'Unlocked!' : 'Locked',
                  style: AppTheme.bodySmall.copyWith(
                    color: achieved ? Colors.white70 : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingM,
              vertical: AppTheme.spacingS,
            ),
            decoration: BoxDecoration(
              color: achieved ? Colors.white.withValues(alpha: 0.2) : Colors.white,
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
            ),
            child: Text(
              reward,
              style: AppTheme.bodySmall.copyWith(
                color: achieved ? Colors.white : AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakFreezeCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.ac_unit, color: AppTheme.infoColor),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  'Streak Freeze',
                  style:
                      AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingM,
                  vertical: AppTheme.spacingS,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.infoColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.ac_unit,
                        color: AppTheme.infoColor, size: 16),
                    const SizedBox(width: AppTheme.spacingXS),
                    Text(
                      '$_remainingFreezes/2 left',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.infoColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'Protect your streak if you miss a day. Use wisely - you get 2 freezes per month!',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: AppTheme.spacingM),
          ElevatedButton(
            onPressed: _remainingFreezes > 0 ? _useStreakFreeze : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.infoColor,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.ac_unit, color: Colors.white),
                const SizedBox(width: AppTheme.spacingS),
                Text(
                  _remainingFreezes > 0
                      ? 'Use Streak Freeze'
                      : 'No Freezes Available',
                  style: AppTheme.labelLarge.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPointValuesCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.stars, color: AppTheme.accentColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Point Values',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildPointValueRow('Upload Document', 50),
          _buildPointValueRow('Create Flashcard', 10),
          _buildPointValueRow('Review Flashcard', 5),
          _buildPointValueRow('Master Flashcard', 15),
          _buildPointValueRow('Complete Test', 30),
          _buildPointValueRow('Perfect Score', 100),
          _buildPointValueRow('Study Session', 20),
          _buildPointValueRow('Daily Streak', 25),
        ],
      ),
    );
  }

  Widget _buildPointValueRow(String action, int points) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingXS),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$points',
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Text(
              action,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          Text(
            '+$points XP',
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.leaderboard, color: AppTheme.primaryColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Leaderboard',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          if (_leaderboard.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppTheme.spacingL),
                child: Text('No leaderboard data available'),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _leaderboard.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppTheme.spacingS),
              itemBuilder: (context, index) {
                final user = _leaderboard[index];
                return _buildLeaderboardItem(user, index);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardItem(Map<String, dynamic> user, int index) {
    final rank = user['rank'] ?? index + 1;
    final isCurrentUser =
        user['userId'] == FirebaseAuth.instance.currentUser?.uid;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        gradient: isCurrentUser
            ? AppTheme.primaryGradient
            : LinearGradient(
                colors: [
                  Colors.grey.shade100,
                  Colors.grey.shade200,
                ],
              ),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isCurrentUser
                  ? Colors.white.withValues(alpha: 0.3)
                  : AppTheme.primaryColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: AppTheme.bodyMedium.copyWith(
                  color: isCurrentUser ? Colors.white : AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['name'] ?? 'Anonymous',
                  style: AppTheme.headline6.copyWith(
                    color: isCurrentUser ? Colors.white : AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Row(
                  children: [
                    Icon(
                      Icons.stars,
                      size: 14,
                      color: isCurrentUser
                          ? Colors.white70
                          : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppTheme.spacingXS),
                    Text(
                      'Level ${user['level'] ?? 1} • ${user['totalPoints'] ?? 0} XP',
                      style: AppTheme.bodySmall.copyWith(
                        color: isCurrentUser
                            ? Colors.white70
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingM,
              vertical: AppTheme.spacingS,
            ),
            decoration: BoxDecoration(
              color: isCurrentUser
                  ? Colors.white.withValues(alpha: 0.2)
                  : AppTheme.errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  size: 14,
                  color: isCurrentUser ? Colors.white : AppTheme.errorColor,
                ),
                const SizedBox(width: AppTheme.spacingXS),
                Text(
                  '${user['streak'] ?? 0}',
                  style: AppTheme.bodySmall.copyWith(
                    color: isCurrentUser ? Colors.white : AppTheme.errorColor,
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

  Future<void> _useStreakFreeze() async {
    try {
      final success = await _gamificationService.useStreakFreeze();

      if (success) {
        _showSnackBar('Streak freeze activated! Your streak is safe today.');
        _loadGamificationData(); // Refresh data
      } else {
        _showSnackBar('Failed to use streak freeze', isError: true);
      }
    } catch (e) {
      Logger.error('Error using streak freeze: $e');
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: AppTheme.spacingS),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
      ),
    );
  }
}

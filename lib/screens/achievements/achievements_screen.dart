import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import '../../providers/achievement_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../models/achievement.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/neumorphic_button.dart';
// duplicate import removed
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../services/haptic_feedback_service.dart';
import '../../widgets/achievement_share_sheet.dart';

enum AchievementRarity {
  common,
  rare,
  epic,
  legendary,
}

enum AchievementType {
  study,
  streak,
  exam,
  battle,
  social,
  general,
}

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AchievementProvider>().loadAchievements();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          appBar: AppBar(
            title: Text(
              'Achievements',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: Colors.white,
              ),
            ),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            backgroundColor: AppTheme.primaryColor,
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
              tabs: const [
                Tab(text: 'All'),
                Tab(text: 'Unlocked'),
                Tab(text: 'Locked'),
              ],
            ),
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient:
                  gradientProvider.getGradientForType(GradientType.achievement),
            ),
            child: Consumer<AchievementProvider>(
              builder: (context, achievementProvider, child) {
                if (achievementProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                // Frosted top banner leveraging dart:ui ImageFilter.blur
                final banner = Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Text(
                          'Earn XP and milestones by studying. Unlock rarer badges over time.',
                          style: glassTextStyle(
                            ResponsiveTypography.body1(context),
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                );

                return Column(
                  children: [
                    banner,
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildAllAchievementsTab(achievementProvider),
                          _buildUnlockedAchievementsTab(achievementProvider),
                          _buildLockedAchievementsTab(achievementProvider),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.achievementsRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildAllAchievementsTab(AchievementProvider provider) {
    final achievements =
        provider.achievements.map((map) => Achievement.fromMap(map)).toList();
    if (achievements.isEmpty) {
      return _buildEmptyState(
          'No Achievements', 'Complete study sessions to unlock achievements!');
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadAchievements(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
        itemCount: achievements.length,
        itemBuilder: (context, index) {
          final achievement = achievements[index];
          return AnimatedCard(
            child: _buildAchievementCard(achievement, index),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
        },
      ),
    );
  }

  Widget _buildUnlockedAchievementsTab(AchievementProvider provider) {
    final unlockedAchievements = provider.achievements
        .map((map) => Achievement.fromMap(map))
        .where((a) => a.isUnlocked)
        .toList();
    if (unlockedAchievements.isEmpty) {
      return _buildEmptyState('No Unlocked Achievements',
          'Keep studying to unlock your first achievement!');
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadAchievements(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
        itemCount: unlockedAchievements.length,
        itemBuilder: (context, index) {
          final achievement = unlockedAchievements[index];
          return AnimatedCard(
            child: _buildAchievementCard(achievement, index),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
        },
      ),
    );
  }

  Widget _buildLockedAchievementsTab(AchievementProvider provider) {
    final lockedAchievements = provider.achievements
        .map((map) => Achievement.fromMap(map))
        .where((a) => !a.isUnlocked)
        .toList();
    if (lockedAchievements.isEmpty) {
      return _buildEmptyState('All Achievements Unlocked!',
          'Congratulations! You\'ve unlocked all available achievements.');
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadAchievements(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
        itemCount: lockedAchievements.length,
        itemBuilder: (context, index) {
          final achievement = lockedAchievements[index];
          return AnimatedCard(
            child: _buildAchievementCard(achievement, index),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
        },
      ),
    );
  }

  Widget _buildAchievementCard(Achievement achievement, int index) {
    // Hero animation for achievement badge
    return Hero(
      tag: 'achievement_${achievement.id}',
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: NeumorphicCard(
            style: achievement.isUnlocked
                ? NeumorphicStyle.convex
                : NeumorphicStyle.flat,
            onTap: achievement.isUnlocked
                ? () {
                    HapticFeedbackService().selectionClick();
                    _showAchievementDetail(achievement);
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Achievement Icon with scale animation
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: achievement.isUnlocked
                          ? _getAchievementColor(achievement.rarity)
                          : Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: achievement.isUnlocked
                          ? [
                              BoxShadow(
                                color: _getAchievementColor(achievement.rarity)
                                    .withValues(alpha: 0.4),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      _getAchievementIcon(achievement.type),
                      color:
                          achievement.isUnlocked ? Colors.white : Colors.grey,
                      size: 30,
                    ),
                  )
                      .animate(
                        onPlay: (controller) => achievement.isUnlocked
                            ? controller.repeat(reverse: true)
                            : null,
                      )
                      .scale(
                        duration: const Duration(milliseconds: 2000),
                        begin: const Offset(1.0, 1.0),
                        end: const Offset(1.05, 1.05),
                        curve: Curves.easeInOut,
                      ),
                  const SizedBox(width: 16),

                  // Achievement Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                achievement.title,
                                style: ResponsiveTypography.title2(context)
                                    .copyWith(
                                  color: achievement.isUnlocked
                                      ? null
                                      : Colors.grey,
                                ),
                              ),
                            ),
                            if (achievement.isUnlocked)
                              IconButton(
                                icon: const Icon(Icons.share, size: 20),
                                onPressed: () {
                                  HapticFeedbackService().selectionClick();
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) => AchievementShareSheet(
                                      achievement: achievement,
                                    ),
                                  );
                                },
                                tooltip: 'Share Achievement',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            if (achievement.isUnlocked)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      _getAchievementColor(achievement.rarity),
                                      _getAchievementColor(achievement.rarity)
                                          .withValues(alpha: 0.7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _getAchievementColor(
                                              achievement.rarity)
                                          .withValues(alpha: 0.3),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _getRarityText(achievement.rarity),
                                  style: ResponsiveTypography.overline(context)
                                      .copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ).animate().shimmer(
                                  duration: const Duration(milliseconds: 2000)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          achievement.description,
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: achievement.isUnlocked
                                ? Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7)
                                : Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.stars,
                              size: 16,
                              color: achievement.isUnlocked
                                  ? AppTheme.accentColor
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${achievement.xpReward} XP',
                              style:
                                  ResponsiveTypography.label2(context).copyWith(
                                color: achievement.isUnlocked
                                    ? AppTheme.accentColor
                                    : Colors.grey,
                              ),
                            ),
                            const Spacer(),
                            if (achievement.isUnlocked)
                              Text(
                                'Unlocked ${_formatDate(achievement.unlockedAt!)}',
                                style: ResponsiveTypography.caption1(context)
                                    .copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.6),
                                ),
                              )
                            else
                              Text(
                                '${achievement.progress}/${achievement.target}',
                                style: ResponsiveTypography.caption1(context)
                                    .copyWith(
                                  color: Colors.grey,
                                ),
                              ),
                          ],
                        ),
                        if (!achievement.isUnlocked) ...[
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: achievement.progress / achievement.target,
                            backgroundColor: Colors.grey.withValues(alpha: 0.3),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _getAchievementColor(achievement.rarity),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAchievementDetail(Achievement achievement) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _getAchievementIcon(achievement.type),
              color: _getAchievementColor(achievement.rarity),
            ),
            const SizedBox(width: 8),
            Expanded(
                child: Text(achievement.title,
                    style: ResponsiveTypography.title2(context))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(achievement.description,
                style: ResponsiveTypography.body1(context)),
            const SizedBox(height: 16),
            Text(
              'Rarity: ${_getRarityText(achievement.rarity)}',
              style: ResponsiveTypography.label2(context).copyWith(
                color: _getAchievementColor(achievement.rarity),
              ),
            ),
            const SizedBox(height: 8),
            Text('XP Reward: ${achievement.xpReward}',
                style: ResponsiveTypography.body2(context)),
            if (achievement.isUnlocked) ...[
              const SizedBox(height: 8),
              Text('Unlocked: ${_formatDate(achievement.unlockedAt!)}',
                  style: ResponsiveTypography.caption1(context)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String title, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.emoji_events_outlined,
            size: 80,
            color: Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: ResponsiveTypography.headline2(context).copyWith(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.grey.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getAchievementColor(String rarity) {
    switch (rarity) {
      case 'common':
        return Colors.grey;
      case 'rare':
        return Colors.blue;
      case 'epic':
        return Colors.purple;
      case 'legendary':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getAchievementIcon(String type) {
    switch (type) {
      case 'study':
        return Icons.school;
      case 'streak':
        return Icons.local_fire_department;
      case 'exam':
        return Icons.quiz;
      case 'battle':
        return Icons.sports_esports;
      case 'social':
        return Icons.people;
      case 'special':
        return Icons.stars;
      default:
        return Icons.star;
    }
  }

  String _getRarityText(String rarity) {
    switch (rarity) {
      case 'common':
        return 'COMMON';
      case 'rare':
        return 'RARE';
      case 'epic':
        return 'EPIC';
      case 'legendary':
        return 'LEGENDARY';
      default:
        return 'COMMON';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }
}

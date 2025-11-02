// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../providers/auth_provider.dart';
import '../../providers/achievement_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  @override
  void initState() {
    super.initState();
    _loadAchievements();
  }

  Future<void> _loadAchievements() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final achievementProvider =
        Provider.of<AchievementProvider>(context, listen: false);

    if (authProvider.user != null) {
      achievementProvider.currentUserId = authProvider.user!.id;
      await Future.wait([
        achievementProvider.loadAchievements(),
        achievementProvider.loadRecentAchievements(),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Achievements',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          Consumer<AchievementProvider>(
            builder: (context, provider, child) {
              return PopupMenuButton<String>(
                icon: Icon(Icons.filter_list, color: context.overlayIconColor),
                onSelected: (_) {},
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'all', child: Text('All')),
                  const PopupMenuItem(value: 'earned', child: Text('Earned')),
                  const PopupMenuItem(
                      value: 'available', child: Text('Available')),
                  const PopupMenuItem(
                      value: 'close', child: Text('Close to Completion')),
                  const PopupMenuItem(
                      value: 'new', child: Text('Recently Earned')),
                ],
              );
            },
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer2<AuthProvider, AchievementProvider>(
          builder: (context, authProvider, achievementProvider, child) {
            final user = authProvider.user;
            if (user == null) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (achievementProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (achievementProvider.error != null) {
              return _buildErrorState(achievementProvider.error!);
            }

            final achievements = achievementProvider.achievements;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedListCard(
                    index: 0,
                    child: _buildProgressOverview(context, achievements),
                  ),
                  const SizedBox(height: 24),
                  AnimatedListCard(
                    index: 1,
                    child: _buildAchievementsList(context, achievements),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProgressOverview(
      BuildContext context, List<Map<String, dynamic>> achs) {
    final totalCount = achs.length;
    final earnedCount =
        achs.where((a) => (a['isEarned'] as bool?) == true).length;
    final progress = totalCount == 0 ? 0.0 : earnedCount / totalCount;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Achievement Progress',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor:
                      context.overlayIconColor.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    context.overlayIconColor,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Text(
                '$earnedCount/$totalCount',
                style: glassTextStyle(
                  Theme.of(context).textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  color: context.overlayTextColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementsList(
      BuildContext context, List<Map<String, dynamic>> achievements) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Achievements',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          if (achievements.isEmpty) ...[
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 64,
                    color: context.overlayIconColor.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No achievements found',
                    style: glassTextStyle(
                      Theme.of(context).textTheme.titleMedium!,
                      color: context.overlayTextColor.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            ...achievements.asMap().entries.map((entry) {
              final index = entry.key;
              final achievement = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildAchievementItem(context, achievement, index),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildAchievementItem(
      BuildContext context, Map<String, dynamic> achievement, int index) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (achievement['isEarned'] as bool? ?? false)
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (achievement['isEarned'] as bool? ?? false)
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
              : Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          // Achievement Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: (achievement['isEarned'] as bool? ?? false)
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getIconData((achievement['icon'] ?? 'star').toString()),
              color: (achievement['isEarned'] as bool? ?? false)
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
              size: 24,
            ),
          ),

          const SizedBox(width: 16),

          // Achievement Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (achievement['title'] ?? '').toString(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: (achievement['isEarned'] as bool? ?? false)
                            ? Theme.of(context).colorScheme.onSurface
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  (achievement['description'] ?? '').toString(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                if ((achievement['isEarned'] as bool? ?? false) &&
                    achievement['earnedDate'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Earned on ${achievement['earnedDate']}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ],
            ),
          ),

          // Status Icon
          Icon(
            achievement['isEarned'] ? Icons.check_circle : Icons.lock,
            color: achievement['isEarned']
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3),
            size: 24,
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms, delay: (index * 100).ms)
        .slideX(begin: -0.3, end: 0, duration: 600.ms, delay: (index * 100).ms);
  }

  // Removed _getAchievements helper (Firebase dependent and unused)

  // Removed Firebase-based helpers to keep analyzer green

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'play_lesson':
        return Icons.play_lesson;
      case 'school':
        return Icons.school;
      case 'schedule':
        return Icons.schedule;
      case 'sports_esports':
        return Icons.sports_esports;
      case 'emoji_events':
        return Icons.emoji_events;
      case 'local_fire_department':
        return Icons.local_fire_department;
      case 'star':
        return Icons.star;
      case 'quiz':
        return Icons.quiz;
      case 'book':
        return Icons.book;
      case 'wb_sunny':
        return Icons.wb_sunny;
      case 'nightlight':
        return Icons.nightlight;
      case 'weekend':
        return Icons.weekend;
      case 'trending_up':
        return Icons.trending_up;
      case 'group':
        return Icons.group;
      case 'explore':
        return Icons.explore;
      case 'workspace_premium':
        return Icons.workspace_premium;
      default:
        return Icons.star;
    }
  }

  // String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Achievements',
              style: glassTextStyle(
                Theme.of(context).textTheme.titleLarge!,
                color: context.errorColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyMedium!,
                color: context.overlayTextColor.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadAchievements,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

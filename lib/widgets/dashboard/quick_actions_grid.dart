import 'package:flutter/material.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';

/// Quick actions grid for dashboard
class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = [
      {
        'title': 'Start Study',
        'subtitle': 'Begin flashcard session',
        'icon': Icons.school,
        'color': AppTheme.primaryColor,
        'route': AppRouter.studyRoute,
      },
      {
        'title': 'Take Exam',
        'subtitle': 'Practice with exams',
        'icon': Icons.quiz,
        'color': AppTheme.secondaryColor,
        'route': AppRouter.examsRoute,
      },
      {
        'title': 'Review Mistakes',
        'subtitle': 'Learn from errors',
        'icon': Icons.refresh,
        'color': AppTheme.warningColor,
        'route': AppRouter.reviewRoute,
      },
      {
        'title': 'Upload Document',
        'subtitle': 'Add study material',
        'icon': Icons.upload_file,
        'color': AppTheme.infoColor,
        'route': AppRouter.documentUploadRoute,
      },
      {
        'title': 'AI Tutor',
        'subtitle': 'Chat with AI',
        'icon': Icons.chat,
        'color': AppTheme.accentColor,
        'route': AppRouter.chatRoute,
      },
      {
        'title': 'View Analytics',
        'subtitle': 'Track progress',
        'icon': Icons.analytics,
        'color': AppTheme.primaryVariant,
        'route': AppRouter.analyticsRoute,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Quick Actions',
          style: AppTheme.headline5.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppTheme.spacingM),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppTheme.spacingM,
            mainAxisSpacing: AppTheme.spacingM,
            childAspectRatio: 1.2,
          ),
          itemCount: actions.length,
          itemBuilder: (context, index) {
            final action = actions[index];
            return _QuickActionCard(
              title: action['title'] as String,
              subtitle: action['subtitle'] as String,
              icon: action['icon'] as IconData,
              color: action['color'] as Color,
              onTap: () {
                AppRouter.pushNamed(context, action['route'] as String);
              },
            );
          },
        ),
      ],
    );
  }
}

/// Individual quick action card
class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),

            const Spacer(),

            // Title
            Text(
              title,
              style: AppTheme.headline6,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: AppTheme.spacingXS),

            // Subtitle
            Text(
              subtitle,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Achievement progress card widget
class AchievementProgressCard extends StatelessWidget {

  const AchievementProgressCard({
    super.key,
    required this.achievements,
  });
  final List<dynamic> achievements;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: AppTheme.warningColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Achievements',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Text(
            'Track your learning milestones and achievements.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Achievements List
          if (achievements.isEmpty)
            _buildNoAchievements()
          else
            ...achievements.map((achievement) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
                child: _buildAchievementItem(achievement),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildNoAchievements() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            color: AppTheme.primaryColor,
            size: 48,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'No Achievements Yet',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Keep studying to unlock your first achievement!',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementItem(dynamic achievement) {
    final title = achievement['title'] as String? ?? 'Unknown Achievement';
    final description = achievement['description'] as String? ?? 'No description';
    // final progress = achievement['progress'] as double? ?? 0.0;
    final isCompleted = achievement['isCompleted'] as bool? ?? false;
    final icon = achievement['icon'] as String? ?? 'emoji_events';
    final category = achievement['category'] as String? ?? 'general';
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: isCompleted 
            ? AppTheme.successColor.withValues(alpha: 0.05)
            : AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: isCompleted 
              ? AppTheme.successColor.withValues(alpha: 0.2)
              : AppTheme.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // Achievement Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isCompleted 
                  ? AppTheme.successColor.withValues(alpha: 0.1)
                  : AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: Icon(
              _getAchievementIcon(icon),
              color: isCompleted ? AppTheme.successColor : AppTheme.primaryColor,
              size: 24,
            ),
          ),
          
          const SizedBox(width: AppTheme.spacingM),
          
          // Achievement Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTheme.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingS,
                          vertical: AppTheme.spacingXS,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor,
                          borderRadius: BorderRadius.circular(AppTheme.radiusS),
                        ),
                        child: const Text(
                          'COMPLETED',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  description,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingS,
                    vertical: AppTheme.spacingXS,
                  ),
                  decoration: BoxDecoration(
                    color: _getCategoryColor(category).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Text(
                    category.toUpperCase(),
                    style: AppTheme.labelSmall.copyWith(
                      color: _getCategoryColor(category),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getAchievementIcon(String iconName) {
    switch (iconName) {
      case 'emoji_events':
        return Icons.emoji_events;
      case 'school':
        return Icons.school;
      case 'quiz':
        return Icons.quiz;
      case 'trending_up':
        return Icons.trending_up;
      case 'local_fire_department':
        return Icons.local_fire_department;
      case 'star':
        return Icons.star;
      case 'check_circle':
        return Icons.check_circle;
      default:
        return Icons.emoji_events;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'study':
        return AppTheme.primaryColor;
      case 'exam':
        return AppTheme.secondaryColor;
      case 'streak':
        return AppTheme.warningColor;
      case 'performance':
        return AppTheme.successColor;
      case 'social':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }
}

import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Study habits card widget
class StudyHabitsCard extends StatelessWidget {

  const StudyHabitsCard({
    super.key,
    required this.habits,
  });
  final Map<String, dynamic> habits;

  @override
  Widget build(BuildContext context) {
    final averageSessionLength = habits['averageSessionLength'] as int? ?? 0;
    final preferredStudyTime = habits['preferredStudyTime'] as String? ?? 'Unknown';
    final studyFrequency = habits['studyFrequency'] as String? ?? 'Unknown';
    final mostProductiveDay = habits['mostProductiveDay'] as String? ?? 'Unknown';
    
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
                  color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.psychology,
                  color: AppTheme.secondaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Study Habits',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Habits Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: AppTheme.spacingM,
            mainAxisSpacing: AppTheme.spacingM,
            childAspectRatio: 1.2,
            children: [
              _buildHabitItem(
                'Session Length',
                '${averageSessionLength}m',
                Icons.timer,
                AppTheme.primaryColor,
              ),
              _buildHabitItem(
                'Study Time',
                preferredStudyTime,
                Icons.schedule,
                AppTheme.secondaryColor,
              ),
              _buildHabitItem(
                'Frequency',
                studyFrequency,
                Icons.repeat,
                AppTheme.successColor,
              ),
              _buildHabitItem(
                'Best Day',
                mostProductiveDay,
                Icons.calendar_today,
                AppTheme.warningColor,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Habit Insights
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Text(
                      'Insight',
                      style: AppTheme.bodyLarge.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  _getHabitInsight(averageSessionLength, preferredStudyTime),
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            value,
            style: AppTheme.bodyLarge.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingXS),
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _getHabitInsight(int sessionLength, String studyTime) {
    if (sessionLength >= 60) {
      return 'Great! You maintain long study sessions. Consider taking short breaks every 25-30 minutes for better retention.';
    } else if (sessionLength >= 30) {
      return 'Good study session length. You\'re maintaining focus well. Keep up the consistent study habits!';
    } else {
      return 'Consider extending your study sessions to 30+ minutes for better learning outcomes.';
    }
  }
}

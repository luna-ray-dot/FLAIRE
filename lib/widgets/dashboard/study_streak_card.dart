import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/analytics_provider.dart';
import '../../theme/app_theme.dart';

/// Study streak card for dashboard
class StudyStreakCard extends StatelessWidget {
  const StudyStreakCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsProvider>(
      builder: (context, analyticsProvider, child) {
        final performanceData = analyticsProvider.performanceData;
        final currentStreak = performanceData?['currentStreak'] ?? 0;
        final longestStreak = performanceData?['longestStreak'] ?? 0;
        
        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          decoration: BoxDecoration(
            gradient: AppTheme.successGradient,
            borderRadius: BorderRadius.circular(AppTheme.radiusL),
            boxShadow: [
              BoxShadow(
                color: AppTheme.successColor.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Icon(
                    Icons.local_fire_department,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: AppTheme.spacingS),
                  Text(
                    'Study Streak',
                    style: AppTheme.headline6.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: AppTheme.spacingM),
              
              // Streak Number
              Text(
                '$currentStreak',
                style: AppTheme.headline1.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: AppTheme.spacingS),
              
              // Streak Text
              Text(
                currentStreak == 1 ? 'day streak!' : 'days streak!',
                style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              
              const SizedBox(height: AppTheme.spacingM),
              
              // Longest Streak
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingM,
                  vertical: AppTheme.spacingS,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Text(
                      'Best: $longestStreak days',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: AppTheme.spacingM),
              
              // Motivational Message
              Text(
                _getStreakMessage(currentStreak),
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getStreakMessage(int streak) {
    if (streak == 0) {
      return 'Start your study streak today!';
    } else if (streak < 3) {
      return 'Great start! Keep it going!';
    } else if (streak < 7) {
      return "You're building a great habit!";
    } else if (streak < 14) {
      return "Amazing consistency! You're on fire!";
    } else if (streak < 30) {
      return "Incredible dedication! You're unstoppable!";
    } else {
      return "Legendary streak! You're a study champion!";
    }
  }
}

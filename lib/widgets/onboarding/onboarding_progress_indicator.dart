import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Onboarding progress indicator widget
class OnboardingProgressIndicator extends StatelessWidget {

  const OnboardingProgressIndicator({
    super.key,
    required this.currentIndex,
    required this.totalQuestions,
  });
  final int currentIndex;
  final int totalQuestions;

  @override
  Widget build(BuildContext context) {
    final progress = (currentIndex + 1) / totalQuestions;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        children: [
          // Progress Text
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Learning Assessment',
                style: AppTheme.headline6,
              ),
              Text(
                '${currentIndex + 1} of $totalQuestions',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Progress Bar
          LinearProgressIndicator(
            value: progress,
            backgroundColor: AppTheme.dividerColor,
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            minHeight: 8,
          ),
          
          const SizedBox(height: AppTheme.spacingS),
          
          // Progress Percentage
          Text(
            '${(progress * 100).round()}% Complete',
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

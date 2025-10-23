import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Review progress indicator widget
class ReviewProgressIndicator extends StatelessWidget {

  const ReviewProgressIndicator({
    super.key,
    required this.currentIndex,
    required this.totalQuestions,
    required this.reviewedCount,
  });
  final int currentIndex;
  final int totalQuestions;
  final int reviewedCount;

  @override
  Widget build(BuildContext context) {
    final progress = (currentIndex + 1) / totalQuestions;
    final reviewProgress = reviewedCount / totalQuestions;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          // Progress Bar
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  minHeight: 8,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: AppTheme.labelLarge.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Review Progress Bar
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: reviewProgress,
                  backgroundColor: AppTheme.successColor.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.successColor),
                  minHeight: 6,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                '${(reviewProgress * 100).toStringAsFixed(0)}%',
                style: AppTheme.labelLarge.copyWith(
                  color: AppTheme.successColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Progress Info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentIndex + 1} of $totalQuestions',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                '$reviewedCount reviewed',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

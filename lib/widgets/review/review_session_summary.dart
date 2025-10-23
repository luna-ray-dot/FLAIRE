import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Review session summary widget
class ReviewSessionSummary extends StatelessWidget {

  const ReviewSessionSummary({
    super.key,
    required this.totalQuestions,
    required this.reviewedCount,
    required this.onCompleteReview,
  });
  final int totalQuestions;
  final int reviewedCount;
  final VoidCallback onCompleteReview;

  @override
  Widget build(BuildContext context) {
    final remainingCount = totalQuestions - reviewedCount;
    final completionPercentage = (reviewedCount / totalQuestions * 100);
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.successColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          // Summary Header
          Row(
            children: [
              const Icon(
                Icons.analytics_outlined,
                color: AppTheme.successColor,
                size: 20,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Review Progress',
                style: AppTheme.bodyLarge.copyWith(
                  color: AppTheme.successColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Progress Stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Reviewed',
                reviewedCount.toString(),
                AppTheme.successColor,
                Icons.check_circle,
              ),
              _buildStatItem(
                'Remaining',
                remainingCount.toString(),
                AppTheme.warningColor,
                Icons.pending,
              ),
              _buildStatItem(
                'Progress',
                '${completionPercentage.toStringAsFixed(0)}%',
                AppTheme.primaryColor,
                Icons.trending_up,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Complete Review Button
          if (remainingCount > 0)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onCompleteReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                ),
                child: Text('Complete Review ($remainingCount remaining)'),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: AppTheme.successColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingS),
                  Text(
                    'All questions reviewed!',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          value,
          style: AppTheme.headline6.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

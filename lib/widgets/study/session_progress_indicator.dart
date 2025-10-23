import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Session progress indicator for flashcard sessions
class SessionProgressIndicator extends StatelessWidget {

  const SessionProgressIndicator({
    super.key,
    required this.currentIndex,
    required this.totalCards,
    required this.ratings,
  });
  final int currentIndex;
  final int totalCards;
  final Map<String, String> ratings;

  @override
  Widget build(BuildContext context) {
    final progress = totalCards > 0 ? (currentIndex + 1) / totalCards : 0.0;
    final ratedCount = ratings.length;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        children: [
          // Progress Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Card ${currentIndex + 1} of $totalCards',
                style: AppTheme.headline6,
              ),
              Text(
                '${(progress * 100).round()}%',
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
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Rating Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rated: $ratedCount/$totalCards',
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              if (ratedCount > 0) ...[
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: AppTheme.successColor,
                    ),
                    const SizedBox(width: AppTheme.spacingXS),
                    Text(
                      '${(ratedCount / totalCards * 100).round()}% Complete',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.successColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          // Rating Summary
          if (ratings.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildRatingSummary('again', 'Again', AppTheme.errorColor),
                _buildRatingSummary('hard', 'Hard', AppTheme.warningColor),
                _buildRatingSummary('good', 'Good', AppTheme.successColor),
                _buildRatingSummary('easy', 'Easy', AppTheme.infoColor),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRatingSummary(String rating, String label, Color color) {
    final count = ratings.values.where((r) => r == rating).length;
    
    return Column(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusS),
          ),
          child: Center(
            child: Text(
              count.toString(),
              style: AppTheme.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textTertiary,
          ),
        ),
      ],
    );
  }
}

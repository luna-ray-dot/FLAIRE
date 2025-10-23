import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Improvement trends card widget
class ImprovementTrendsCard extends StatelessWidget {

  const ImprovementTrendsCard({
    super.key,
    required this.trends,
  });
  final List<dynamic> trends;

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
                  color: AppTheme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.trending_up,
                  color: AppTheme.successColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Improvement Trends',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Text(
            'Track your progress and see how you\'re improving over time.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Trends List
          if (trends.isEmpty)
            _buildNoTrends()
          else
            ...trends.map((trend) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
                child: _buildTrendItem(trend),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildNoTrends() {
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
            Icons.analytics,
            color: AppTheme.primaryColor,
            size: 48,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'No Trends Yet',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Keep studying to see your improvement trends here!',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTrendItem(dynamic trend) {
    final topic = trend['topic'] as String? ?? 'Unknown Topic';
    final improvement = trend['improvement'] as double? ?? 0.0;
    final period = trend['period'] as String? ?? 'Unknown Period';
    final trendDirection = trend['direction'] as String? ?? 'stable';
    
    Color trendColor;
    IconData trendIcon;
    
    switch (trendDirection.toLowerCase()) {
      case 'up':
        trendColor = AppTheme.successColor;
        trendIcon = Icons.trending_up;
        break;
      case 'down':
        trendColor = AppTheme.errorColor;
        trendIcon = Icons.trending_down;
        break;
      default:
        trendColor = AppTheme.textSecondary;
        trendIcon = Icons.trending_flat;
    }
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: trendColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: trendColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // Trend Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: trendColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: Icon(
              trendIcon,
              color: trendColor,
              size: 20,
            ),
          ),
          
          const SizedBox(width: AppTheme.spacingM),
          
          // Trend Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topic,
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  period,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          
          // Improvement Value
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${improvement > 0 ? '+' : ''}${(improvement * 100).toStringAsFixed(0)}%',
                style: AppTheme.bodyLarge.copyWith(
                  color: trendColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppTheme.spacingXS),
              Text(
                'improvement',
                style: AppTheme.bodySmall.copyWith(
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

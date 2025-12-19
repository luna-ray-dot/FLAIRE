import 'package:flutter/material.dart';
import '../../../services/analytics/analytics_insights_service.dart';

/// Comparative Analytics Widget
/// Shows how creator metrics compare to platform averages
class ComparativeAnalyticsWidget extends StatelessWidget {
  final ComparativeAnalytics analytics;

  const ComparativeAnalyticsWidget({
    super.key,
    required this.analytics,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(
                  Icons.compare_arrows,
                  color: Color(0xFF6366F1),
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Platform Comparison',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              analytics.period,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 20),

            // Comparison Metrics
            _buildComparisonMetric(
              context,
              'Revenue',
              analytics.userRevenue,
              analytics.platformAvgRevenue,
              analytics.revenuePercentile,
              Icons.attach_money,
              isCurrency: true,
            ),
            const SizedBox(height: 16),
            _buildComparisonMetric(
              context,
              'Students',
              analytics.userStudents.toDouble(),
              analytics.platformAvgStudents.toDouble(),
              analytics.studentPercentile,
              Icons.people,
            ),
            const SizedBox(height: 16),
            _buildComparisonMetric(
              context,
              'Rating',
              analytics.userRating,
              analytics.platformAvgRating,
              analytics.ratingPercentile,
              Icons.star,
              maxValue: 5.0,
            ),
            const SizedBox(height: 16),
            _buildComparisonMetric(
              context,
              'Completion Rate',
              analytics.userCompletionRate,
              analytics.platformAvgCompletionRate,
              analytics.completionPercentile,
              Icons.check_circle,
              isPercentage: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonMetric(
    BuildContext context,
    String label,
    double userValue,
    double platformAvg,
    double percentile,
    IconData icon, {
    bool isCurrency = false,
    bool isPercentage = false,
    double? maxValue,
  }) {
    final theme = Theme.of(context);
    final isAboveAverage = userValue > platformAvg;
    final difference = ((userValue - platformAvg) / platformAvg * 100).abs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: Colors.grey[700]),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            _buildPercentileBadge(percentile),
          ],
        ),
        const SizedBox(height: 8),

        // Values Comparison
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'You',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatValue(userValue, isCurrency, isPercentage),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF6366F1),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Icon(
                  isAboveAverage ? Icons.arrow_upward : Icons.arrow_downward,
                  color: isAboveAverage ? Colors.green : Colors.red,
                  size: 16,
                ),
                Text(
                  '${difference.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: isAboveAverage ? Colors.green : Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Platform Avg',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatValue(platformAvg, isCurrency, isPercentage),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Visual Bar
        Row(
          children: [
            Expanded(
              flex: userValue.toInt(),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: (maxValue?.toInt() ?? platformAvg.toInt() * 2) -
                  userValue.toInt(),
              child: Container(
                height: 8,
                color: Colors.grey[200],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              flex: platformAvg.toInt(),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: (maxValue?.toInt() ?? platformAvg.toInt() * 2) -
                  platformAvg.toInt(),
              child: Container(
                height: 8,
                color: Colors.grey[200],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPercentileBadge(double percentile) {
    final color = percentile >= 75
        ? Colors.green
        : percentile >= 50
            ? const Color(0xFF6366F1)
            : percentile >= 25
                ? Colors.orange
                : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        'Top ${(100 - percentile).toStringAsFixed(0)}%',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatValue(double value, bool isCurrency, bool isPercentage) {
    if (isCurrency) {
      return '\$${value.toStringAsFixed(0)}';
    } else if (isPercentage) {
      return '${value.toStringAsFixed(0)}%';
    } else {
      return value.toStringAsFixed(value >= 10 ? 0 : 1);
    }
  }
}

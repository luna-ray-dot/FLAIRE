// Analytics Metric Card Widget
// Reusable card component for displaying key metrics with trends

import 'package:flutter/material.dart';
import '../../models/analytics/analytics_models.dart';

class AnalyticsMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final MetricWithTrend trend;
  final IconData icon;
  final Color color;

  const AnalyticsMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.trend,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withValues(alpha: 0.1),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                _buildTrendIndicator(),
              ],
            ),
            const Spacer(),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  trend.isTrendingUp
                      ? Icons.arrow_upward
                      : trend.isTrendingDown
                          ? Icons.arrow_downward
                          : Icons.arrow_forward,
                  size: 14,
                  color: _getTrendColor(),
                ),
                const SizedBox(width: 4),
                Text(
                  trend.formattedChange,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _getTrendColor(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getTrendColor().withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            trend.isTrendingUp
                ? Icons.trending_up
                : trend.isTrendingDown
                    ? Icons.trending_down
                    : Icons.trending_flat,
            size: 16,
            color: _getTrendColor(),
          ),
          const SizedBox(width: 4),
          Text(
            trend.percentageChange.abs().toStringAsFixed(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _getTrendColor(),
            ),
          ),
          Text(
            '%',
            style: TextStyle(
              fontSize: 10,
              color: _getTrendColor(),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTrendColor() {
    if (trend.isTrendingUp) return Colors.green;
    if (trend.isTrendingDown) return Colors.red;
    return Colors.grey;
  }
}

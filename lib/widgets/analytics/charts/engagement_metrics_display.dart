import 'package:flutter/material.dart';

/// Beautiful engagement metrics display with radial progress indicators
/// Shows multiple engagement dimensions in an easy-to-read grid format
class EngagementMetricsDisplay extends StatelessWidget {
  final Map<String, double> metrics; // metric name -> value (0-100)
  final String? title;
  final double height;

  const EngagementMetricsDisplay({
    super.key,
    required this.metrics,
    this.title,
    this.height = 300,
  });

  @override
  Widget build(BuildContext context) {
    if (metrics.isEmpty) {
      return _buildEmptyState();
    }

    final metricsList = metrics.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
        ],
        SizedBox(
          height: height,
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: metricsList.length > 6 ? 6 : metricsList.length,
            itemBuilder: (context, index) {
              final entry = metricsList[index];
              return _buildMetricCard(
                entry.key,
                entry.value,
                _getColorForMetric(index),
                _getIconForMetric(entry.key),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String label,
    double value,
    Color color,
    IconData icon,
  ) {
    // Clamp value between 0 and 100
    final clampedValue = value.clamp(0, 100);
    final percentage = clampedValue / 100;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.2),
            color.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Circular progress indicator
            SizedBox(
              width: 80,
              height: 80,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background circle
                  CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 8,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation(
                      Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  // Progress circle
                  CircularProgressIndicator(
                    value: percentage,
                    strokeWidth: 8,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                  // Icon in center
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Value
            Text(
              '${clampedValue.toStringAsFixed(0)}%',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // Label
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Color _getColorForMetric(int index) {
    final colors = [
      const Color(0xFF4CAF50), // Green
      const Color(0xFF2196F3), // Blue
      const Color(0xFFFF9800), // Orange
      const Color(0xFF9C27B0), // Purple
      const Color(0xFFF44336), // Red
      const Color(0xFF00BCD4), // Cyan
    ];
    return colors[index % colors.length];
  }

  IconData _getIconForMetric(String metricName) {
    final lowercase = metricName.toLowerCase();

    if (lowercase.contains('view') || lowercase.contains('visit')) {
      return Icons.visibility;
    } else if (lowercase.contains('completion') ||
        lowercase.contains('complete')) {
      return Icons.check_circle;
    } else if (lowercase.contains('review') || lowercase.contains('rating')) {
      return Icons.star;
    } else if (lowercase.contains('active') ||
        lowercase.contains('engagement')) {
      return Icons.people;
    } else if (lowercase.contains('time') || lowercase.contains('duration')) {
      return Icons.schedule;
    } else if (lowercase.contains('interaction') ||
        lowercase.contains('click')) {
      return Icons.touch_app;
    } else {
      return Icons.analytics;
    }
  }

  Widget _buildEmptyState() {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.radar,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No engagement data',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Engagement metrics will appear here',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

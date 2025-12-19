// Creator Insights Screen
// AI-powered insights and actionable recommendations

import 'package:flutter/material.dart';
import '../../models/analytics/marketplace_analytics_models.dart';

class CreatorInsightsScreen extends StatelessWidget {
  final CreatorRevenueAnalytics revenueAnalytics;
  final CreatorEngagementAnalytics engagementAnalytics;

  const CreatorInsightsScreen({
    Key? key,
    required this.revenueAnalytics,
    required this.engagementAnalytics,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final insights = _generateInsights();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Actionable Insights',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          ...insights.map((insight) => _buildInsightCard(context, insight)),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _generateInsights() {
    final insights = <Map<String, dynamic>>[];

    // Revenue insights
    if (revenueAnalytics.revenueTrend.isTrendingUp) {
      insights.add({
        'type': 'success',
        'icon': Icons.trending_up,
        'title': 'Revenue Growth',
        'description':
            'Your revenue is up ${revenueAnalytics.revenueTrend.formattedChange}! Keep creating quality content.',
        'action': 'View Revenue Details',
      });
    } else if (revenueAnalytics.revenueTrend.isTrendingDown) {
      insights.add({
        'type': 'warning',
        'icon': Icons.trending_down,
        'title': 'Revenue Decline',
        'description':
            'Your revenue is down ${revenueAnalytics.revenueTrend.formattedChange}. Consider promoting your courses.',
        'action': 'Marketing Tips',
      });
    }

    // Student engagement
    if (engagementAnalytics.averageCompletionRate < 50) {
      insights.add({
        'type': 'warning',
        'icon': Icons.warning,
        'title': 'Low Completion Rate',
        'description':
            'Only ${engagementAnalytics.averageCompletionRate.toStringAsFixed(0)}% of students complete your courses. Consider shorter lessons.',
        'action': 'Improvement Tips',
      });
    }

    // Rating insights
    if (engagementAnalytics.averageRating >= 4.5) {
      insights.add({
        'type': 'success',
        'icon': Icons.star,
        'title': 'Excellent Ratings',
        'description':
            'Your ${engagementAnalytics.averageRating.toStringAsFixed(1)}⭐ rating is outstanding! Students love your content.',
        'action': 'Share Success',
      });
    }

    // Top performer
    if (revenueAnalytics.topCourses.isNotEmpty) {
      final topCourse = revenueAnalytics.topCourses.first;
      insights.add({
        'type': 'info',
        'icon': Icons.emoji_events,
        'title': 'Top Performer',
        'description':
            '"${topCourse.title}" is your best seller. Consider creating similar content.',
        'action': 'View Course',
      });
    }

    // Bundle opportunity
    if (revenueAnalytics.topCourses.length >= 3 &&
        revenueAnalytics.bundleRevenue < revenueAnalytics.courseRevenue * 0.1) {
      insights.add({
        'type': 'tip',
        'icon': Icons.lightbulb,
        'title': 'Bundle Opportunity',
        'description':
            'Create bundles from your top courses to increase revenue by up to 30%.',
        'action': 'Create Bundle',
      });
    }

    return insights;
  }

  Widget _buildInsightCard(BuildContext context, Map<String, dynamic> insight) {
    Color color;
    Color bgColor;

    switch (insight['type']) {
      case 'success':
        color = Colors.green;
        bgColor = Colors.green.withValues(alpha: 0.1);
        break;
      case 'warning':
        color = Colors.orange;
        bgColor = Colors.orange.withValues(alpha: 0.1);
        break;
      case 'tip':
        color = Colors.blue;
        bgColor = Colors.blue.withValues(alpha: 0.1);
        break;
      default:
        color = Colors.grey;
        bgColor = Colors.grey.withValues(alpha: 0.1);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    insight['icon'] as IconData,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    insight['title'] as String,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              insight['description'] as String,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  // Handle action
                },
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: Text(insight['action'] as String),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

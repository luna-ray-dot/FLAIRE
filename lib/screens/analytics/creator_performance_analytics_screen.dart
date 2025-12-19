// Creator Performance Analytics Screen
// Student engagement and course performance metrics

import 'package:flutter/material.dart';
import '../../models/analytics/analytics_models.dart';
import '../../models/analytics/marketplace_analytics_models.dart';
import '../../widgets/analytics/charts/charts.dart';

class CreatorPerformanceAnalyticsScreen extends StatelessWidget {
  final CreatorEngagementAnalytics analytics;
  final Function(AnalyticsDateRange) onDateRangeChanged;
  final Map<DateTime, int>? previousPeriodEnrollments;

  const CreatorPerformanceAnalyticsScreen({
    Key? key,
    required this.analytics,
    required this.onDateRangeChanged,
    this.previousPeriodEnrollments,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Student metrics
          _buildStudentMetrics(context),
          const SizedBox(height: 24),

          // Student Growth Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: StudentGrowthChart(
                currentPeriodData: _buildStudentGrowthData(),
                previousPeriodData: _buildPreviousStudentGrowthData(),
                title: 'Student Enrollment Trend',
                height: 320,
                showComparison: true,
                showGrowthIndicator: true,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Engagement metrics
          Text(
            'Engagement Metrics',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildEngagementMetrics(context),
          const SizedBox(height: 24),

          // Engagement Metrics Visualization
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: EngagementMetricsDisplay(
                metrics: _buildEngagementMetricsData(),
                height: 300,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Rating Distribution
          Text(
            'Rating Distribution',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: RatingDistributionChart(
                ratingCounts: _buildRatingCountsData(),
                averageRating: analytics.averageRating,
                title: 'Student Ratings',
                height: 300,
                showAverage: true,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Top courses
          Text(
            'Top Performing Courses',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildTopCourses(context),
        ],
      ),
    );
  }

  Widget _buildStudentMetrics(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildMetricItem(
                    context,
                    'Total Students',
                    '${analytics.totalStudents}',
                    Icons.people,
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildMetricItem(
                    context,
                    'Active Students',
                    '${analytics.activeStudents}',
                    Icons.person_outline,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: _buildMetricItem(
                    context,
                    'Avg Rating',
                    '${analytics.averageRating.toStringAsFixed(1)} ⭐',
                    Icons.star,
                    Colors.amber,
                  ),
                ),
                Expanded(
                  child: _buildMetricItem(
                    context,
                    'Completion Rate',
                    '${analytics.averageCompletionRate.toStringAsFixed(0)}%',
                    Icons.check_circle,
                    Colors.purple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEngagementMetrics(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildEngagementRow(
                'Course Views', '${analytics.totalCourseViews}'),
            const SizedBox(height: 12),
            _buildEngagementRow('Completions', '${analytics.totalCompletions}'),
            const SizedBox(height: 12),
            _buildEngagementRow('Reviews', '${analytics.totalReviews}'),
          ],
        ),
      ),
    );
  }

  Widget _buildEngagementRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(label),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildTopCourses(BuildContext context) {
    if (analytics.mostViewedCourses.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text('No course data available'),
          ),
        ),
      );
    }

    return Column(
      children: analytics.mostViewedCourses
          .take(5)
          .map((course) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.purple.withValues(alpha: 0.1),
                    child: Text(
                      '#${course.rank}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                  ),
                  title: Text(course.title),
                  subtitle: Text('${course.metric}'),
                  trailing: Text(
                    '${course.value.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }

  // Helper methods for chart data transformation

  List<TimeSeriesDataPoint> _buildStudentGrowthData() {
    // Use real enrollment time series data from analytics
    if (analytics.enrollmentsTimeSeries.isNotEmpty) {
      return analytics.enrollmentsTimeSeries;
    }

    // Fallback: generate simulated data if no real data available
    final now = DateTime.now();
    final data = <TimeSeriesDataPoint>[];

    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      // Simulate growth: base students + gradual increase
      final value = (analytics.totalStudents * 0.7) +
          ((29 - i) * analytics.totalStudents * 0.3 / 29);
      data.add(TimeSeriesDataPoint(
        timestamp: date,
        value: value,
      ));
    }

    return data;
  }

  List<TimeSeriesDataPoint> _buildPreviousStudentGrowthData() {
    if (previousPeriodEnrollments == null ||
        previousPeriodEnrollments!.isEmpty) {
      return [];
    }

    // Convert previous period enrollments to cumulative time series data
    final sortedDates = previousPeriodEnrollments!.keys.toList()..sort();
    final data = <TimeSeriesDataPoint>[];
    var cumulativeCount = 0;

    for (final date in sortedDates) {
      cumulativeCount += previousPeriodEnrollments![date] ?? 0;
      data.add(TimeSeriesDataPoint(
        timestamp: date,
        value: cumulativeCount.toDouble(),
      ));
    }

    return data;
  }

  Map<String, double> _buildEngagementMetricsData() {
    // Convert engagement metrics to percentage values for visualization
    final totalPossible = analytics.totalStudents * 100.0;

    return {
      'Views': analytics.totalCourseViews / totalPossible * 100,
      'Completions': analytics.averageCompletionRate,
      'Active Students':
          (analytics.activeStudents / analytics.totalStudents * 100)
              .clamp(0, 100),
      'Reviews': (analytics.totalReviews / analytics.totalStudents * 100)
          .clamp(0, 100),
      'Engagement': ((analytics.totalCourseViews + analytics.totalCompletions) /
              totalPossible *
              100)
          .clamp(0, 100),
      'Retention': ((analytics.activeStudents / analytics.totalStudents) * 100)
          .clamp(0, 100),
    };
  }

  Map<int, int> _buildRatingCountsData() {
    // Simulate rating distribution based on average rating
    // In a real app, this would come from actual rating data
    final totalReviews = analytics.totalReviews;
    final avgRating = analytics.averageRating;

    if (totalReviews == 0) {
      return {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    }

    // Simulate distribution that produces the average rating
    // Higher average means more 4-5 star ratings
    final distribution = <int, int>{};

    if (avgRating >= 4.5) {
      // Excellent ratings distribution
      distribution[5] = (totalReviews * 0.70).round();
      distribution[4] = (totalReviews * 0.20).round();
      distribution[3] = (totalReviews * 0.07).round();
      distribution[2] = (totalReviews * 0.02).round();
      distribution[1] = (totalReviews * 0.01).round();
    } else if (avgRating >= 4.0) {
      // Good ratings distribution
      distribution[5] = (totalReviews * 0.50).round();
      distribution[4] = (totalReviews * 0.35).round();
      distribution[3] = (totalReviews * 0.10).round();
      distribution[2] = (totalReviews * 0.03).round();
      distribution[1] = (totalReviews * 0.02).round();
    } else if (avgRating >= 3.5) {
      // Average ratings distribution
      distribution[5] = (totalReviews * 0.30).round();
      distribution[4] = (totalReviews * 0.35).round();
      distribution[3] = (totalReviews * 0.20).round();
      distribution[2] = (totalReviews * 0.10).round();
      distribution[1] = (totalReviews * 0.05).round();
    } else {
      // Below average ratings distribution
      distribution[5] = (totalReviews * 0.15).round();
      distribution[4] = (totalReviews * 0.25).round();
      distribution[3] = (totalReviews * 0.30).round();
      distribution[2] = (totalReviews * 0.20).round();
      distribution[1] = (totalReviews * 0.10).round();
    }

    return distribution;
  }
}

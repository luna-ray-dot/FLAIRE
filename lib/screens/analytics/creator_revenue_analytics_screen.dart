// Creator Revenue Analytics Screen
// Detailed revenue breakdown with charts and insights

import 'package:flutter/material.dart';
import '../../models/analytics/analytics_models.dart';
import '../../models/analytics/marketplace_analytics_models.dart';
import '../../widgets/analytics/charts/charts.dart';

class CreatorRevenueAnalyticsScreen extends StatelessWidget {
  final CreatorRevenueAnalytics analytics;
  final Function(AnalyticsDateRange) onDateRangeChanged;

  const CreatorRevenueAnalyticsScreen({
    Key? key,
    required this.analytics,
    required this.onDateRangeChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Revenue summary cards
          _buildRevenueSummary(context),
          const SizedBox(height: 24),

          // Revenue pie chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: RevenuePieChart(
                data: _buildRevenueDistributionData(),
                title: 'Revenue Distribution',
                height: 320,
                showPercentages: true,
                showLegend: true,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Revenue breakdown
          Text(
            'Revenue Breakdown',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildRevenueBreakdown(context),
          const SizedBox(height: 24),

          // Top products bar chart
          if (analytics.topCourses.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TopProductsBarChart(
                  products: analytics.topCourses,
                  title: 'Top 5 Performing Products',
                  height: 350,
                  maxProducts: 5,
                  showValues: true,
                ),
              ),
            ),
          const SizedBox(height: 24),

          // Top products list
          Text(
            'Product Details',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildTopProducts(context),
        ],
      ),
    );
  }

  Widget _buildRevenueSummary(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            context,
            'Total Revenue',
            '\$${analytics.totalRevenue.toStringAsFixed(2)}',
            analytics.revenueTrend,
            Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSummaryCard(
            context,
            'Avg Order Value',
            '\$${analytics.averageOrderValue.toStringAsFixed(2)}',
            analytics.aovTrend,
            Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    String title,
    String value,
    MetricWithTrend trend,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  trend.isTrendingUp
                      ? Icons.arrow_upward
                      : Icons.arrow_downward,
                  size: 16,
                  color: trend.isTrendingUp ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 4),
                Text(
                  trend.formattedChange,
                  style: TextStyle(
                    color: trend.isTrendingUp ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueBreakdown(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildBreakdownItem('Course Sales', analytics.courseRevenue),
            const Divider(),
            _buildBreakdownItem('Bundle Sales', analytics.bundleRevenue),
            const Divider(),
            _buildBreakdownItem('Tips', analytics.tipRevenue),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownItem(String label, double amount) {
    final percentage = analytics.totalRevenue > 0
        ? (amount / analytics.totalRevenue * 100)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label),
          ),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 16),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopProducts(BuildContext context) {
    if (analytics.topCourses.isEmpty) {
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
      children: analytics.topCourses
          .take(5)
          .map((product) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.withValues(alpha: 0.1),
                    child: Text(
                      '#${product.rank}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                  title: Text(product.title),
                  subtitle: Text('${product.metric}'),
                  trailing: Text(
                    '\$${product.value.toStringAsFixed(2)}',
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

  List<PercentageDistribution> _buildRevenueDistributionData() {
    final total = analytics.totalRevenue;
    if (total == 0) return [];

    return [
      PercentageDistribution(
        category: 'Course Sales',
        percentage: (analytics.courseRevenue / total) * 100,
        value: analytics.courseRevenue,
        count: 0,
      ),
      PercentageDistribution(
        category: 'Bundle Sales',
        percentage: (analytics.bundleRevenue / total) * 100,
        value: analytics.bundleRevenue,
        count: 0,
      ),
      PercentageDistribution(
        category: 'Tips',
        percentage: (analytics.tipRevenue / total) * 100,
        value: analytics.tipRevenue,
        count: 0,
      ),
    ];
  }
}

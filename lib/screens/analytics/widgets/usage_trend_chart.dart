import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../models/usage_analytics.dart';

/// Usage trend line chart widget
class UsageTrendChart extends StatelessWidget {
  final UsageAnalytics analytics;

  const UsageTrendChart({
    super.key,
    required this.analytics,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (analytics.dailyUsage.isEmpty) {
      return Center(
        child: Text(
          'No usage data available',
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    // Prepare data points
    final tokenSpots = <FlSpot>[];
    final costSpots = <FlSpot>[];

    for (int i = 0; i < analytics.dailyUsage.length; i++) {
      final day = analytics.dailyUsage[i];
      tokenSpots.add(FlSpot(i.toDouble(), day.tokens.toDouble()));
      costSpots.add(
          FlSpot(i.toDouble(), day.cost * 1000)); // Scale cost for visibility
    }

    final maxTokens = tokenSpots.isEmpty
        ? 100.0
        : tokenSpots.map((s) => s.y).reduce((a, b) => a > b ? a : b);

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: maxTokens / 5,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: theme.dividerColor.withValues(alpha: 0.3),
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: analytics.dailyUsage.length > 10
                  ? (analytics.dailyUsage.length / 5).ceilToDouble()
                  : 1,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= analytics.dailyUsage.length) {
                  return const Text('');
                }
                final date = analytics.dailyUsage[index].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    '${date.month}/${date.day}',
                    style: theme.textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: maxTokens / 5,
              reservedSize: 42,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const Text('0');
                if (value >= 1000) {
                  return Text('${(value / 1000).toStringAsFixed(1)}K');
                }
                return Text(value.toInt().toString());
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: theme.dividerColor),
        ),
        minX: 0,
        maxX: (analytics.dailyUsage.length - 1).toDouble(),
        minY: 0,
        maxY: maxTokens * 1.1,
        lineBarsData: [
          LineChartBarData(
            spots: tokenSpots,
            isCurved: true,
            color: Colors.blue,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: analytics.dailyUsage.length <= 31,
            ),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.blue.withValues(alpha: 0.1),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (List<LineBarSpot> touchedSpots) {
              return touchedSpots.map((spot) {
                final index = spot.x.toInt();
                if (index < 0 || index >= analytics.dailyUsage.length) {
                  return null;
                }
                final day = analytics.dailyUsage[index];
                return LineTooltipItem(
                  '${day.date.month}/${day.date.day}\n',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(
                      text: '${day.tokens} tokens\n',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                    TextSpan(
                      text: '\$${day.cost.toStringAsFixed(4)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }
}

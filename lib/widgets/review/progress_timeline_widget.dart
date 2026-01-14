import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/weak_spot_progress.dart';
import '../../widgets/ui/glass_card.dart';
import 'package:intl/intl.dart';

/// Progress Timeline Widget
/// Displays mastery improvement over time with a line chart
class ProgressTimelineWidget extends StatelessWidget {
  const ProgressTimelineWidget({
    super.key,
    required this.progressData,
    required this.subject,
    required this.topic,
  });

  final List<WeakSpotProgress> progressData;
  final String subject;
  final String topic;

  @override
  Widget build(BuildContext context) {
    if (progressData.isEmpty) {
      return GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(
                Icons.trending_up,
                color: Colors.white60,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                'No Progress Data Yet',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Start practicing to see your progress timeline!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.timeline,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Progress Timeline',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildImprovementBadge(),
              ],
            ),
            const SizedBox(height: 16),

            // Statistics row
            _buildStatisticsRow(),

            const SizedBox(height: 20),

            // Chart
            SizedBox(
              height: 200,
              child: LineChart(
                _createChartData(),
              ),
            ),

            const SizedBox(height: 16),

            // Activity legend
            _buildActivityLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildImprovementBadge() {
    if (progressData.length < 2) return const SizedBox.shrink();

    final firstMastery = progressData.first.masteryLevel;
    final lastMastery = progressData.last.masteryLevel;
    final improvement = ((lastMastery - firstMastery) * 100).round();

    final color = improvement > 0 ? Colors.green : Colors.red;
    final icon = improvement > 0 ? Icons.arrow_upward : Icons.arrow_downward;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            '${improvement > 0 ? '+' : ''}$improvement%',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsRow() {
    final totalSessions = progressData.length;
    final totalQuestions =
        progressData.fold<int>(0, (sum, p) => sum + p.questionsAttempted);
    final totalCorrect =
        progressData.fold<int>(0, (sum, p) => sum + p.questionsCorrect);
    final avgAccuracy =
        totalQuestions > 0 ? (totalCorrect / totalQuestions * 100).round() : 0;

    return Row(
      children: [
        Expanded(
          child: _buildStatItem(
            icon: Icons.assignment_turned_in,
            label: 'Sessions',
            value: totalSessions.toString(),
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatItem(
            icon: Icons.quiz,
            label: 'Questions',
            value: totalQuestions.toString(),
            color: Colors.purple,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatItem(
            icon: Icons.check_circle,
            label: 'Accuracy',
            value: '$avgAccuracy%',
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  LineChartData _createChartData() {
    // Create data points
    final spots = <FlSpot>[];
    for (int i = 0; i < progressData.length; i++) {
      spots.add(FlSpot(
        i.toDouble(),
        progressData[i].masteryLevel * 100,
      ));
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 20,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.white.withValues(alpha: 0.1),
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return Text(
                '${value.toInt()}%',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= progressData.length) {
                return const SizedBox.shrink();
              }

              final date = progressData[index].timestamp;
              final formatter = DateFormat('M/d');

              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  formatter.format(date),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              );
            },
          ),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      minY: 0,
      maxY: 100,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: Colors.blue,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: 4,
                color: Colors.blue,
                strokeWidth: 2,
                strokeColor: Colors.white,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            color: Colors.blue.withValues(alpha: 0.2),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityLegend() {
    // Count activity types
    final activityCounts = <String, int>{};
    for (final progress in progressData) {
      activityCounts[progress.activityType] =
          (activityCounts[progress.activityType] ?? 0) + 1;
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: activityCounts.entries.map((entry) {
        final icon = _getActivityIcon(entry.key);
        final label = _getActivityLabel(entry.key);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(icon, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Text(
                '$label (${entry.value})',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _getActivityIcon(String type) {
    switch (type) {
      case 'practice':
        return '💪';
      case 'exam':
        return '📝';
      case 'study_session':
        return '📚';
      case 'flashcard':
        return '🃏';
      default:
        return '📊';
    }
  }

  String _getActivityLabel(String type) {
    switch (type) {
      case 'practice':
        return 'Practice';
      case 'exam':
        return 'Exam';
      case 'study_session':
        return 'Study';
      case 'flashcard':
        return 'Flashcard';
      default:
        return 'Other';
    }
  }
}

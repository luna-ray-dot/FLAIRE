import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../models/analytics/analytics_models.dart';

/// Beautiful area chart showing student enrollment growth over time
/// with gradient fill, comparison line, and growth indicators
class StudentGrowthChart extends StatefulWidget {
  final List<TimeSeriesDataPoint> currentPeriodData;
  final List<TimeSeriesDataPoint>? previousPeriodData;
  final String? title;
  final double height;
  final bool showComparison;
  final bool showGrowthIndicator;

  const StudentGrowthChart({
    super.key,
    required this.currentPeriodData,
    this.previousPeriodData,
    this.title,
    this.height = 300,
    this.showComparison = false,
    this.showGrowthIndicator = true,
  });

  @override
  State<StudentGrowthChart> createState() => _StudentGrowthChartState();
}

class _StudentGrowthChartState extends State<StudentGrowthChart> {
  int? touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.currentPeriodData.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title != null) ...[
          Row(
            children: [
              Text(
                widget.title!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (widget.showGrowthIndicator) ...[
                const SizedBox(width: 12),
                _buildGrowthIndicator(),
              ],
            ],
          ),
          const SizedBox(height: 16),
        ],
        SizedBox(
          height: widget.height,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 16),
            child: LineChart(
              _buildLineChartData(),
              duration: const Duration(milliseconds: 250),
            ),
          ),
        ),
        if (widget.showComparison && widget.previousPeriodData != null) ...[
          const SizedBox(height: 12),
          _buildLegend(),
        ],
      ],
    );
  }

  LineChartData _buildLineChartData() {
    final currentSpots = _generateSpots(widget.currentPeriodData);
    final maxY = _calculateMaxY();

    final lineBarsData = <LineChartBarData>[
      // Current period line
      LineChartBarData(
        spots: currentSpots,
        isCurved: true,
        curveSmoothness: 0.4,
        color: const Color(0xFF2196F3),
        barWidth: 3,
        isStrokeCapRound: true,
        dotData: FlDotData(
          show: true,
          getDotPainter: (spot, percent, barData, index) {
            return FlDotCirclePainter(
              radius: touchedIndex == index ? 6 : 4,
              color: const Color(0xFF2196F3),
              strokeWidth: touchedIndex == index ? 3 : 2,
              strokeColor: Colors.white,
            );
          },
        ),
        belowBarData: BarAreaData(
          show: true,
          gradient: LinearGradient(
            colors: [
              const Color(0xFF42A5F5).withValues(alpha: 0.4),
              const Color(0xFF2196F3).withValues(alpha: 0.1),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
      ),
    ];

    // Add comparison line if available
    if (widget.showComparison && widget.previousPeriodData != null) {
      final previousSpots = _generateSpots(widget.previousPeriodData!);
      lineBarsData.add(
        LineChartBarData(
          spots: previousSpots,
          isCurved: true,
          curveSmoothness: 0.4,
          color: Colors.white.withValues(alpha: 0.4),
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          dashArray: [5, 5],
          belowBarData: BarAreaData(show: false),
        ),
      );
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: true,
        horizontalInterval: maxY / 5,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.white.withValues(alpha: 0.1),
            strokeWidth: 1,
          );
        },
        getDrawingVerticalLine: (value) {
          return FlLine(
            color: Colors.white.withValues(alpha: 0.1),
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
            interval: _calculateBottomInterval(),
            getTitlesWidget: (value, meta) {
              return _buildBottomTitle(value, meta);
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 50,
            interval: maxY / 5,
            getTitlesWidget: (value, meta) {
              return _buildLeftTitle(value, meta);
            },
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      minX: 0,
      maxX: (widget.currentPeriodData.length - 1).toDouble(),
      minY: 0,
      maxY: maxY,
      lineTouchData: LineTouchData(
        enabled: true,
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (touchedSpots) {
            return touchedSpots.map((spot) {
              final barIndex = touchedSpots.indexOf(spot);
              final date = widget.currentPeriodData[spot.x.toInt()].timestamp;
              final value = spot.y.toInt();

              final color = barIndex == 0
                  ? const Color(0xFF2196F3)
                  : Colors.white.withValues(alpha: 0.7);

              final label = barIndex == 0 ? 'Current' : 'Previous';

              return LineTooltipItem(
                '$label\n${_formatDate(date)}\n$value students',
                TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              );
            }).toList();
          },
        ),
        touchCallback: (event, response) {
          setState(() {
            if (response?.lineBarSpots != null &&
                response!.lineBarSpots!.isNotEmpty) {
              touchedIndex = response.lineBarSpots!.first.x.toInt();
            } else {
              touchedIndex = null;
            }
          });
        },
      ),
      lineBarsData: lineBarsData,
    );
  }

  List<FlSpot> _generateSpots(List<TimeSeriesDataPoint> data) {
    return data.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.value);
    }).toList();
  }

  double _calculateMaxY() {
    if (widget.currentPeriodData.isEmpty) return 100;

    double maxValue = widget.currentPeriodData
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b);

    if (widget.previousPeriodData != null) {
      final prevMax = widget.previousPeriodData!
          .map((e) => e.value)
          .reduce((a, b) => a > b ? a : b);
      if (prevMax > maxValue) maxValue = prevMax;
    }

    return (maxValue * 1.2).ceilToDouble();
  }

  double _calculateBottomInterval() {
    final dataLength = widget.currentPeriodData.length;
    if (dataLength <= 7) return 1;
    if (dataLength <= 14) return 2;
    if (dataLength <= 30) return 5;
    return 7;
  }

  Widget _buildBottomTitle(double value, TitleMeta meta) {
    final index = value.toInt();
    if (index < 0 || index >= widget.currentPeriodData.length) {
      return const SizedBox.shrink();
    }

    final date = widget.currentPeriodData[index].timestamp;
    final text = _formatDateShort(date);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.7),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildLeftTitle(double value, TitleMeta meta) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        value.toInt().toString(),
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.7),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.right,
      ),
    );
  }

  Widget _buildGrowthIndicator() {
    if (widget.currentPeriodData.length < 2) {
      return const SizedBox.shrink();
    }

    final first = widget.currentPeriodData.first.value;
    final last = widget.currentPeriodData.last.value;
    final growth = last - first;
    final growthPercent = first > 0 ? (growth / first * 100) : 0.0;

    final isPositive = growth >= 0;
    final color = isPositive ? Colors.green : Colors.red;
    final icon = isPositive ? Icons.trending_up : Icons.trending_down;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '${growthPercent >= 0 ? '+' : ''}${growthPercent.toStringAsFixed(1)}%',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem(
          'Current Period',
          const Color(0xFF2196F3),
          false,
        ),
        const SizedBox(width: 24),
        _buildLegendItem(
          'Previous Period',
          Colors.white.withValues(alpha: 0.4),
          true,
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, bool isDashed) {
    return Row(
      children: [
        Container(
          width: 20,
          height: isDashed ? 2 : 3,
          decoration: BoxDecoration(
            color: isDashed ? null : color,
            border: isDashed
                ? Border(
                    top: BorderSide(
                      color: color,
                      width: 2,
                      style: BorderStyle.solid,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM dd').format(date);
  }

  String _formatDateShort(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date).inDays;

    if (diff < 7) {
      return DateFormat('E').format(date);
    } else if (diff < 365) {
      return DateFormat('M/d').format(date);
    } else {
      return DateFormat('M/yy').format(date);
    }
  }

  Widget _buildEmptyState() {
    return Container(
      height: widget.height,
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
              Icons.trending_up,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No student growth data',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enrollment trends will appear here',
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

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../models/analytics/analytics_models.dart';

/// Beautiful line chart showing revenue trends over time
/// with gradient fill, interactive tooltips, and date labels
class RevenueLineChart extends StatefulWidget {
  final List<TimeSeriesDataPoint> data;
  final String? title;
  final Color? lineColor;
  final Color? gradientStartColor;
  final Color? gradientEndColor;
  final double height;
  final bool showGrid;
  final bool showTooltips;

  const RevenueLineChart({
    super.key,
    required this.data,
    this.title,
    this.lineColor,
    this.gradientStartColor,
    this.gradientEndColor,
    this.height = 300,
    this.showGrid = true,
    this.showTooltips = true,
  });

  @override
  State<RevenueLineChart> createState() => _RevenueLineChartState();
}

class _RevenueLineChartState extends State<RevenueLineChart> {
  int? touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return _buildEmptyState();
    }

    final lineColor = widget.lineColor ?? const Color(0xFF4CAF50);
    final gradientStart = widget.gradientStartColor ?? const Color(0xFF66BB6A);
    final gradientEnd = widget.gradientEndColor ?? const Color(0xFF4CAF50);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              widget.title!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
        SizedBox(
          height: widget.height,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 16),
            child: LineChart(
              _buildLineChartData(lineColor, gradientStart, gradientEnd),
              duration: const Duration(milliseconds: 250),
            ),
          ),
        ),
      ],
    );
  }

  LineChartData _buildLineChartData(
    Color lineColor,
    Color gradientStart,
    Color gradientEnd,
  ) {
    final spots = _generateSpots();
    final maxY = _calculateMaxY();
    final minY = _calculateMinY();

    return LineChartData(
      gridData: FlGridData(
        show: widget.showGrid,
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
      maxX: (widget.data.length - 1).toDouble(),
      minY: minY,
      maxY: maxY,
      lineTouchData: LineTouchData(
        enabled: widget.showTooltips,
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (touchedSpots) {
            return touchedSpots.map((spot) {
              final date = widget.data[spot.x.toInt()].timestamp;
              final value = spot.y;
              return LineTooltipItem(
                '${_formatDate(date)}\n\$${_formatNumber(value)}',
                const TextStyle(
                  color: Colors.white,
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
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: lineColor,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: touchedIndex == index ? 6 : 4,
                color: lineColor,
                strokeWidth: touchedIndex == index ? 3 : 2,
                strokeColor: Colors.white,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                gradientStart.withValues(alpha: 0.3),
                gradientEnd.withValues(alpha: 0.1),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  List<FlSpot> _generateSpots() {
    return widget.data.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.value);
    }).toList();
  }

  double _calculateMaxY() {
    if (widget.data.isEmpty) return 100;
    final maxValue =
        widget.data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    // Add 20% padding to max value for better visualization
    return (maxValue * 1.2).ceilToDouble();
  }

  double _calculateMinY() {
    if (widget.data.isEmpty) return 0;
    final minValue =
        widget.data.map((e) => e.value).reduce((a, b) => a < b ? a : b);
    // Use 0 or slightly below min value
    return minValue > 0 ? 0 : (minValue * 1.1).floorToDouble();
  }

  double _calculateBottomInterval() {
    final dataLength = widget.data.length;
    if (dataLength <= 7) return 1;
    if (dataLength <= 14) return 2;
    if (dataLength <= 30) return 5;
    return 7; // Weekly intervals for larger datasets
  }

  Widget _buildBottomTitle(double value, TitleMeta meta) {
    final index = value.toInt();
    if (index < 0 || index >= widget.data.length) {
      return const SizedBox.shrink();
    }

    final date = widget.data[index].timestamp;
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
        '\$${_formatNumberShort(value)}',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.7),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.right,
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM dd, yyyy').format(date);
  }

  String _formatDateShort(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date).inDays;

    if (diff < 7) {
      return DateFormat('E').format(date); // Mon, Tue, etc.
    } else if (diff < 365) {
      return DateFormat('M/d').format(date); // 12/1
    } else {
      return DateFormat('M/yy').format(date); // 12/24
    }
  }

  String _formatNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    } else {
      return value.toStringAsFixed(0);
    }
  }

  String _formatNumberShort(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(0)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    } else {
      return value.toStringAsFixed(0);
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
              Icons.show_chart,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No revenue data available',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Data will appear here once you start making sales',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

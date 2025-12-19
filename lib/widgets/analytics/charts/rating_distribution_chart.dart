import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Beautiful vertical bar chart showing rating distribution
/// with star labels, color gradient from red to green, and average indicator
class RatingDistributionChart extends StatefulWidget {
  final Map<int, int> ratingCounts; // star rating (1-5) -> count
  final double averageRating;
  final String? title;
  final double height;
  final bool showAverage;

  const RatingDistributionChart({
    super.key,
    required this.ratingCounts,
    required this.averageRating,
    this.title,
    this.height = 300,
    this.showAverage = true,
  });

  @override
  State<RatingDistributionChart> createState() =>
      _RatingDistributionChartState();
}

class _RatingDistributionChartState extends State<RatingDistributionChart> {
  int? touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.ratingCounts.isEmpty) {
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
              if (widget.showAverage) ...[
                const SizedBox(width: 12),
                _buildAverageIndicator(),
              ],
            ],
          ),
          const SizedBox(height: 16),
        ],
        SizedBox(
          height: widget.height,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 16),
            child: BarChart(
              _buildBarChartData(),
              swapAnimationDuration: const Duration(milliseconds: 250),
            ),
          ),
        ),
      ],
    );
  }

  BarChartData _buildBarChartData() {
    final maxCount = _calculateMaxCount();

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxCount,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final rating = group.x.toInt() + 1;
            final count = rod.toY.toInt();
            final total = _getTotalReviews();
            final percentage = total > 0 ? (count / total * 100) : 0;

            return BarTooltipItem(
              '${'⭐' * rating}\n',
              const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              children: [
                TextSpan(
                  text: '$count reviews\n',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
                TextSpan(
                  text: '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
              ],
            );
          },
        ),
        touchCallback: (event, response) {
          setState(() {
            if (response?.spot != null) {
              touchedIndex = response!.spot!.touchedBarGroupIndex;
            } else {
              touchedIndex = null;
            }
          });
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
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return _buildBottomTitle(value.toInt());
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            interval: maxCount / 5,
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
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: maxCount / 5,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.white.withValues(alpha: 0.1),
            strokeWidth: 1,
          );
        },
      ),
      barGroups: _generateBarGroups(),
      extraLinesData: widget.showAverage
          ? ExtraLinesData(
              horizontalLines: [
                _buildAverageLine(),
              ],
            )
          : null,
    );
  }

  List<BarChartGroupData> _generateBarGroups() {
    return List.generate(5, (index) {
      final rating = index + 1;
      final count = widget.ratingCounts[rating] ?? 0;
      final isTouched = index == touchedIndex;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: count.toDouble(),
            width: isTouched ? 44 : 40,
            gradient: _getGradientForRating(rating, isTouched),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(6),
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: _calculateMaxCount(),
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
        ],
        showingTooltipIndicators: isTouched ? [0] : [],
      );
    });
  }

  LinearGradient _getGradientForRating(int rating, bool isTouched) {
    // Color gradient from red (1 star) to green (5 stars)
    final colors = [
      [const Color(0xFFF44336), const Color(0xFFD32F2F)], // Red - 1 star
      [const Color(0xFFFF9800), const Color(0xFFF57C00)], // Orange - 2 stars
      [const Color(0xFFFFC107), const Color(0xFFFFA000)], // Amber - 3 stars
      [
        const Color(0xFF8BC34A),
        const Color(0xFF689F38)
      ], // Light Green - 4 stars
      [const Color(0xFF4CAF50), const Color(0xFF388E3C)], // Green - 5 stars
    ];

    final colorPair = colors[rating - 1];
    final alpha = isTouched ? 1.0 : 0.85;

    return LinearGradient(
      colors: [
        colorPair[0].withValues(alpha: alpha),
        colorPair[1].withValues(alpha: alpha),
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }

  HorizontalLine _buildAverageLine() {
    // Calculate Y position based on average rating
    final maxCount = _calculateMaxCount();
    final averageY = (widget.averageRating / 5) * maxCount;

    return HorizontalLine(
      y: averageY,
      color: Colors.amber,
      strokeWidth: 2,
      dashArray: [5, 5],
      label: HorizontalLineLabel(
        show: true,
        alignment: Alignment.topRight,
        padding: const EdgeInsets.only(right: 8, bottom: 4),
        style: const TextStyle(
          color: Colors.amber,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
        labelResolver: (line) =>
            'Avg: ${widget.averageRating.toStringAsFixed(1)}⭐',
      ),
    );
  }

  Widget _buildBottomTitle(int index) {
    if (index < 0 || index >= 5) {
      return const SizedBox.shrink();
    }

    final rating = index + 1;
    final isTouched = index == touchedIndex;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Text(
            '⭐' * rating,
            style: TextStyle(
              fontSize: isTouched ? 14 : 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$rating',
            style: TextStyle(
              color: isTouched
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.7),
              fontSize: 10,
              fontWeight: isTouched ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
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

  Widget _buildAverageIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, size: 14, color: Colors.amber),
          const SizedBox(width: 4),
          Text(
            widget.averageRating.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.amber,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '(${_getTotalReviews()} reviews)',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  double _calculateMaxCount() {
    if (widget.ratingCounts.isEmpty) return 10;
    final maxValue = widget.ratingCounts.values.reduce((a, b) => a > b ? a : b);
    return (maxValue * 1.2).ceilToDouble();
  }

  int _getTotalReviews() {
    return widget.ratingCounts.values.fold(0, (sum, count) => sum + count);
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
              Icons.star_border,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No ratings yet',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Rating distribution will appear here',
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

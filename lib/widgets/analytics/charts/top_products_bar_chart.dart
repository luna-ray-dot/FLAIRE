import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../models/analytics/analytics_models.dart';

/// Beautiful horizontal bar chart showing top performing products
/// with gradient bars, product names, and revenue values
class TopProductsBarChart extends StatefulWidget {
  final List<TopPerformer> products;
  final String? title;
  final double height;
  final int maxProducts;
  final bool showValues;

  const TopProductsBarChart({
    super.key,
    required this.products,
    this.title,
    this.height = 300,
    this.maxProducts = 5,
    this.showValues = true,
  });

  @override
  State<TopProductsBarChart> createState() => _TopProductsBarChartState();
}

class _TopProductsBarChartState extends State<TopProductsBarChart> {
  int? touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.products.isEmpty) {
      return _buildEmptyState();
    }

    final displayProducts = widget.products.take(widget.maxProducts).toList();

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
            padding: const EdgeInsets.only(right: 16, top: 8),
            child: BarChart(
              _buildBarChartData(displayProducts),
              swapAnimationDuration: const Duration(milliseconds: 250),
            ),
          ),
        ),
      ],
    );
  }

  BarChartData _buildBarChartData(List<TopPerformer> products) {
    final maxValue = _calculateMaxValue(products);

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxValue,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final product = products[group.x.toInt()];
            return BarTooltipItem(
              '${product.title}\n',
              const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              children: [
                TextSpan(
                  text: '\$${_formatNumber(product.value)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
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
            reservedSize: 80,
            getTitlesWidget: (value, meta) {
              return _buildBottomTitle(value.toInt(), products);
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 50,
            interval: maxValue / 5,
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
        horizontalInterval: maxValue / 5,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.white.withValues(alpha: 0.1),
            strokeWidth: 1,
          );
        },
      ),
      barGroups: _generateBarGroups(products),
    );
  }

  List<BarChartGroupData> _generateBarGroups(List<TopPerformer> products) {
    return products.asMap().entries.map((entry) {
      final index = entry.key;
      final product = entry.value;
      final isTouched = index == touchedIndex;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: product.value,
            width: isTouched ? 28 : 24,
            gradient: _getGradientForIndex(index, isTouched),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(6),
              bottomRight: Radius.circular(6),
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: _calculateMaxValue(products),
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
        ],
        showingTooltipIndicators: isTouched ? [0] : [],
      );
    }).toList();
  }

  LinearGradient _getGradientForIndex(int index, bool isTouched) {
    // Color gradients for different positions
    final colors = [
      [const Color(0xFFFFD700), const Color(0xFFFFAA00)], // Gold - #1
      [const Color(0xFFC0C0C0), const Color(0xFF999999)], // Silver - #2
      [const Color(0xFFCD7F32), const Color(0xFF8B4513)], // Bronze - #3
      [const Color(0xFF4CAF50), const Color(0xFF388E3C)], // Green - #4
      [const Color(0xFF2196F3), const Color(0xFF1565C0)], // Blue - #5
    ];

    final colorPair = colors[index % colors.length];
    final alpha = isTouched ? 1.0 : 0.8;

    return LinearGradient(
      colors: [
        colorPair[0].withValues(alpha: alpha),
        colorPair[1].withValues(alpha: alpha),
      ],
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
    );
  }

  double _calculateMaxValue(List<TopPerformer> products) {
    if (products.isEmpty) return 100;
    final maxValue =
        products.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    return (maxValue * 1.2).ceilToDouble();
  }

  Widget _buildBottomTitle(int index, List<TopPerformer> products) {
    if (index < 0 || index >= products.length) {
      return const SizedBox.shrink();
    }

    final product = products[index];
    final isTouched = index == touchedIndex;

    // Medal emoji for top 3
    String prefix = '';
    if (index == 0) {
      prefix = '🥇 ';
    } else if (index == 1) {
      prefix = '🥈 ';
    } else if (index == 2) {
      prefix = '🥉 ';
    } else {
      prefix = '${index + 1}. ';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$prefix${product.title}',
              style: TextStyle(
                color: isTouched
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.7),
                fontSize: isTouched ? 12 : 11,
                fontWeight: isTouched ? FontWeight.bold : FontWeight.normal,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.showValues) ...[
            const SizedBox(height: 4),
            Text(
              '\$${_formatNumber(product.value)}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10,
              ),
            ),
          ],
        ],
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

  String _formatNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(2)}K';
    } else {
      return value.toStringAsFixed(2);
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
              Icons.bar_chart,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No product data available',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Top performing products will appear here',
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

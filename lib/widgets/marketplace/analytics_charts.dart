import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../theme/app_theme.dart';

// ============================================================================
// EARNINGS LINE CHART
// ============================================================================

/// Line chart for showing earnings over time
class EarningsLineChart extends StatefulWidget {
  final List<EarningsDataPoint> data;
  final String title;
  final bool showGridLines;
  final bool animate;

  const EarningsLineChart({
    super.key,
    required this.data,
    this.title = 'Earnings Over Time',
    this.showGridLines = true,
    this.animate = true,
  });

  @override
  State<EarningsLineChart> createState() => _EarningsLineChartState();
}

class _EarningsLineChartState extends State<EarningsLineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    
    if (widget.animate) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return _buildEmptyState();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            widget.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          // Summary
          _buildSummary(),
          const SizedBox(height: 20),
          // Chart
          SizedBox(
            height: 200,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _LineChartPainter(
                    data: widget.data,
                    progress: _animation.value,
                    showGridLines: widget.showGridLines,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // Legend
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final total = widget.data.fold<int>(0, (sum, d) => sum + d.value);
    final average = total ~/ widget.data.length;
    final maxValue = widget.data.map((d) => d.value).reduce(math.max);

    return Row(
      children: [
        _buildSummaryItem('Total', '$total LP', Colors.green),
        const SizedBox(width: 24),
        _buildSummaryItem('Average', '$average LP', Colors.blue),
        const SizedBox(width: 24),
        _buildSummaryItem('Peak', '$maxValue LP', Colors.amber),
      ],
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: widget.data.asMap().entries.map((entry) {
        final isLast = entry.key == widget.data.length - 1;
        return Padding(
          padding: EdgeInsets.only(right: isLast ? 0 : 16),
          child: Text(
            entry.value.label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
            ),
          ),
        );
      }).take(7).toList(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart, size: 48, color: Colors.white.withValues(alpha: 0.3)),
            const SizedBox(height: 12),
            Text(
              'No earnings data yet',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<EarningsDataPoint> data;
  final double progress;
  final bool showGridLines;

  _LineChartPainter({
    required this.data,
    required this.progress,
    required this.showGridLines,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxValue = data.map((d) => d.value).reduce(math.max).toDouble();
    final minValue = 0.0;
    final range = maxValue - minValue;

    // Draw grid lines
    if (showGridLines) {
      _drawGridLines(canvas, size, maxValue);
    }

    // Draw line
    final linePaint = Paint()
      ..color = AppTheme.accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final points = <Offset>[];

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final normalizedValue = range > 0 ? (data[i].value - minValue) / range : 0.5;
      final y = size.height - (normalizedValue * size.height * 0.85) - 10;

      points.add(Offset(x, y));

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Animate path
    final pathMetrics = path.computeMetrics().first;
    final animatedPath = pathMetrics.extractPath(0, pathMetrics.length * progress);
    canvas.drawPath(animatedPath, linePaint);

    // Draw gradient fill
    if (progress > 0.5) {
      final fillPath = Path.from(animatedPath);
      final lastPoint = points.isNotEmpty ? points[(points.length * progress).floor().clamp(0, points.length - 1)] : Offset.zero;
      fillPath.lineTo(lastPoint.dx, size.height);
      fillPath.lineTo(0, size.height);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.accentColor.withValues(alpha: 0.3 * (progress - 0.5) * 2),
            AppTheme.accentColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(fillPath, fillPaint);
    }

    // Draw data points
    if (progress > 0.8) {
      final pointPaint = Paint()
        ..color = AppTheme.accentColor
        ..style = PaintingStyle.fill;

      final pointOpacity = (progress - 0.8) / 0.2;
      for (final point in points) {
        canvas.drawCircle(
          point,
          5,
          pointPaint..color = AppTheme.accentColor.withValues(alpha: pointOpacity),
        );
        canvas.drawCircle(
          point,
          3,
          Paint()..color = Colors.white.withValues(alpha: pointOpacity),
        );
      }
    }
  }

  void _drawGridLines(Canvas canvas, Size size, double maxValue) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 1;

    // Horizontal lines
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Data point for earnings chart
class EarningsDataPoint {
  final String label;
  final int value;
  final DateTime date;

  EarningsDataPoint({
    required this.label,
    required this.value,
    required this.date,
  });
}

// ============================================================================
// PERFORMANCE BAR CHART
// ============================================================================

/// Bar chart for comparing item performance
class ItemPerformanceChart extends StatefulWidget {
  final List<ItemPerformanceData> items;
  final String title;

  const ItemPerformanceChart({
    super.key,
    required this.items,
    this.title = 'Item Performance',
  });

  @override
  State<ItemPerformanceChart> createState() => _ItemPerformanceChartState();
}

class _ItemPerformanceChartState extends State<ItemPerformanceChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return _buildEmptyState();
    }

    final maxValue = widget.items.map((i) => i.views).reduce(math.max);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ...widget.items.asMap().entries.map((entry) {
            final delay = entry.key * 0.15;
            return AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                final progress = ((_animation.value - delay) / (1 - delay)).clamp(0.0, 1.0);
                return _buildItemBar(entry.value, maxValue, progress);
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildItemBar(ItemPerformanceData item, int maxValue, double progress) {
    final percentage = maxValue > 0 ? item.views / maxValue : 0.0;
    final conversionRate = item.views > 0 ? (item.purchases / item.views * 100) : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${item.views} views',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Progress bar
          Stack(
            children: [
              // Background
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              // Filled portion
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 8,
                width: double.infinity,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: percentage * progress,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.accentColor,
                          AppTheme.primaryColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Stats row
          Row(
            children: [
              _buildStatChip(Icons.shopping_cart, '${item.purchases}', Colors.green),
              const SizedBox(width: 8),
              _buildStatChip(Icons.percent, '${conversionRate.toStringAsFixed(1)}%', Colors.blue),
              const SizedBox(width: 8),
              _buildStatChip(Icons.star, item.rating.toStringAsFixed(1), Colors.amber),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 150,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart, size: 48, color: Colors.white.withValues(alpha: 0.3)),
            const SizedBox(height: 12),
            Text(
              'No performance data yet',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Data for item performance
class ItemPerformanceData {
  final String id;
  final String title;
  final int views;
  final int purchases;
  final double rating;
  final int earnings;

  ItemPerformanceData({
    required this.id,
    required this.title,
    required this.views,
    required this.purchases,
    required this.rating,
    required this.earnings,
  });

  double get conversionRate => views > 0 ? purchases / views : 0;
}

// ============================================================================
// PIE/DONUT CHART FOR CATEGORY BREAKDOWN
// ============================================================================

/// Donut chart for category/subject breakdown
class CategoryDonutChart extends StatefulWidget {
  final List<CategoryData> categories;
  final String title;

  const CategoryDonutChart({
    super.key,
    required this.categories,
    this.title = 'Sales by Category',
  });

  @override
  State<CategoryDonutChart> createState() => _CategoryDonutChartState();
}

class _CategoryDonutChartState extends State<CategoryDonutChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) {
      return _buildEmptyState();
    }

    final total = widget.categories.fold<int>(0, (sum, c) => sum + c.value);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // Chart
              SizedBox(
                width: 140,
                height: 140,
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _DonutChartPainter(
                        categories: widget.categories,
                        progress: _animation.value,
                        total: total,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 24),
              // Legend
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.categories.take(5).map((category) {
                    final percentage = total > 0 ? (category.value / total * 100).toDouble() : 0.0;
                    return _buildLegendItem(category, percentage);
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(CategoryData category, double percentage) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: category.color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              category.name,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              color: category.color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart, size: 48, color: Colors.white.withValues(alpha: 0.3)),
            const SizedBox(height: 12),
            Text(
              'No category data yet',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<CategoryData> categories;
  final double progress;
  final int total;

  _DonutChartPainter({
    required this.categories,
    required this.progress,
    required this.total,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final strokeWidth = 25.0;

    var startAngle = -math.pi / 2;

    for (final category in categories) {
      final sweepAngle = total > 0 ? (category.value / total) * 2 * math.pi * progress : 0.0;

      final paint = Paint()
        ..color = category.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }

    // Draw center circle
    canvas.drawCircle(
      center,
      radius - strokeWidth - 10,
      Paint()..color = const Color(0xFF0A1128),
    );

    // Draw total in center
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$total\nLP',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          height: 1.2,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(center.dx - textPainter.width / 2, center.dy - textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Category data for donut chart
class CategoryData {
  final String name;
  final int value;
  final Color color;

  CategoryData({
    required this.name,
    required this.value,
    required this.color,
  });
}

// ============================================================================
// STAT CARD WITH TREND
// ============================================================================

/// Stat card showing a value with trend indicator
class StatCardWithTrend extends StatelessWidget {
  final String title;
  final String value;
  final double trend; // Positive = up, negative = down
  final IconData icon;
  final Color color;

  const StatCardWithTrend({
    super.key,
    required this.title,
    required this.value,
    required this.trend,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = trend >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.2),
            color.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPositive
                      ? Colors.green.withValues(alpha: 0.2)
                      : Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 12,
                      color: isPositive ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${trend.abs().toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: isPositive ? Colors.green : Colors.red,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}


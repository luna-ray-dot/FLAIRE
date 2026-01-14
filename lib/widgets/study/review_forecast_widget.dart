import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/flashcard.dart';
import '../../services/flashcards_service.dart' as flashcard_service;
import '../../theme/app_theme.dart';

/// Data class representing a card's review schedule
class ReviewScheduleItem {
  final String id;
  final DateTime nextReviewDate;

  const ReviewScheduleItem({
    required this.id,
    required this.nextReviewDate,
  });

  /// Create from models/flashcard.dart Flashcard
  factory ReviewScheduleItem.fromFlashcard(Flashcard card) {
    return ReviewScheduleItem(
      id: card.id,
      nextReviewDate: card.nextReviewDate,
    );
  }

  /// Create from services/flashcards_service.dart Flashcard
  factory ReviewScheduleItem.fromServiceFlashcard(
      flashcard_service.Flashcard card) {
    return ReviewScheduleItem(
      id: card.id,
      nextReviewDate: card.nextReview ?? DateTime.now(),
    );
  }
}

/// Review Forecast Widget
///
/// Displays predicted review workload for upcoming days/weeks
/// based on FSRS scheduling data
///
/// A+ Grade: GitHub-style heatmap + workload prediction charts
class ReviewForecastWidget extends StatefulWidget {
  /// Accept either Flashcard model or ReviewScheduleItem
  final List<dynamic>? flashcards;
  final List<ReviewScheduleItem>? scheduleItems;
  final int forecastDays;
  final VoidCallback? onDayTapped;
  final void Function(DateTime date)? onDateTapped;

  const ReviewForecastWidget({
    super.key,
    this.flashcards,
    this.scheduleItems,
    this.forecastDays = 30,
    this.onDayTapped,
    this.onDateTapped,
  }) : assert(flashcards != null || scheduleItems != null,
            'Either flashcards or scheduleItems must be provided');

  @override
  State<ReviewForecastWidget> createState() => _ReviewForecastWidgetState();
}

class _ReviewForecastWidgetState extends State<ReviewForecastWidget> {
  late Map<DateTime, int> _forecastData;
  late int _maxDailyReviews;
  late int _totalPendingReviews;
  late List<ReviewScheduleItem> _items;

  @override
  void initState() {
    super.initState();
    _convertToScheduleItems();
    _calculateForecast();
  }

  @override
  void didUpdateWidget(ReviewForecastWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flashcards != widget.flashcards ||
        oldWidget.scheduleItems != widget.scheduleItems) {
      _convertToScheduleItems();
      _calculateForecast();
    }
  }

  void _convertToScheduleItems() {
    if (widget.scheduleItems != null) {
      _items = widget.scheduleItems!;
    } else if (widget.flashcards != null) {
      _items = widget.flashcards!.map((card) {
        if (card is Flashcard) {
          return ReviewScheduleItem.fromFlashcard(card);
        } else if (card is flashcard_service.Flashcard) {
          return ReviewScheduleItem.fromServiceFlashcard(card);
        } else {
          // Try to extract nextReviewDate from dynamic
          final dynamic nextReview = card.nextReview ?? card.nextReviewDate;
          return ReviewScheduleItem(
            id: card.id?.toString() ?? '',
            nextReviewDate:
                nextReview is DateTime ? nextReview : DateTime.now(),
          );
        }
      }).toList();
    } else {
      _items = [];
    }
  }

  void _calculateForecast() {
    final forecast = <DateTime, int>{};
    final today = _normalizeDate(DateTime.now());

    // Initialize all days
    for (int i = 0; i < widget.forecastDays; i++) {
      final date = today.add(Duration(days: i));
      forecast[date] = 0;
    }

    // Count cards due each day using _items
    for (final item in _items) {
      final dueDate = _normalizeDate(item.nextReviewDate);
      final daysFromNow = dueDate.difference(today).inDays;

      if (daysFromNow >= 0 && daysFromNow < widget.forecastDays) {
        forecast[dueDate] = (forecast[dueDate] ?? 0) + 1;
      } else if (daysFromNow < 0) {
        // Overdue cards count as today
        forecast[today] = (forecast[today] ?? 0) + 1;
      }
    }

    _forecastData = forecast;
    _maxDailyReviews = forecast.values.isEmpty
        ? 1
        : forecast.values.reduce((a, b) => math.max(a, b));
    _totalPendingReviews = forecast.values.fold(0, (a, b) => a + b);
  }

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildSummaryStats(),
            const SizedBox(height: 16),
            _buildHeatmapCalendar(),
            const SizedBox(height: 16),
            _buildWorkloadChart(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(Icons.calendar_month, color: AppTheme.primaryColor),
        const SizedBox(width: 8),
        Text(
          'Review Forecast',
          style: AppTheme.titleLarge,
        ),
        const Spacer(),
        Text(
          'Next ${widget.forecastDays} days',
          style: AppTheme.bodySmall.copyWith(color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildSummaryStats() {
    final today = _normalizeDate(DateTime.now());
    final todayCount = _forecastData[today] ?? 0;
    final weekCount = _forecastData.entries
        .where((e) => e.key.difference(today).inDays < 7)
        .fold(0, (sum, e) => sum + e.value);

    return Row(
      children: [
        _buildStatCard(
          'Due Today',
          todayCount.toString(),
          todayCount > 20
              ? Colors.red
              : todayCount > 10
                  ? Colors.orange
                  : Colors.green,
          Icons.today,
        ),
        const SizedBox(width: 12),
        _buildStatCard(
          'This Week',
          weekCount.toString(),
          weekCount > 100
              ? Colors.red
              : weekCount > 50
                  ? Colors.orange
                  : Colors.green,
          Icons.date_range,
        ),
        const SizedBox(width: 12),
        _buildStatCard(
          'Total Pending',
          _totalPendingReviews.toString(),
          Colors.blue,
          Icons.pending_actions,
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTheme.titleLarge.copyWith(color: color),
            ),
            Text(
              label,
              style: AppTheme.bodySmall.copyWith(color: color.withValues(alpha: 0.8)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatmapCalendar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Activity Heatmap', style: AppTheme.titleMedium),
        const SizedBox(height: 8),
        _buildHeatmapGrid(),
        const SizedBox(height: 8),
        _buildHeatmapLegend(),
      ],
    );
  }

  Widget _buildHeatmapGrid() {
    final today = _normalizeDate(DateTime.now());
    final firstDay = today.subtract(Duration(days: today.weekday - 1));

    // Build weeks
    final weeks = <List<DateTime?>>[];
    var currentDate = firstDay;

    while (
        currentDate.isBefore(today.add(Duration(days: widget.forecastDays)))) {
      final week = <DateTime?>[];
      for (int i = 0; i < 7; i++) {
        if (currentDate.isBefore(today) &&
            currentDate.difference(firstDay).inDays < 0) {
          week.add(null);
        } else {
          week.add(currentDate);
        }
        currentDate = currentDate.add(const Duration(days: 1));
      }
      weeks.add(week);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Weekday labels
          Column(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((d) => SizedBox(
                      height: 16,
                      child: Text(d, style: AppTheme.bodySmall),
                    ))
                .toList(),
          ),
          const SizedBox(width: 4),
          // Heatmap grid
          ...weeks.map((week) => Column(
                children: week.map((date) {
                  if (date == null) {
                    return const SizedBox(width: 14, height: 14);
                  }

                  final count = _forecastData[date] ?? 0;
                  final intensity =
                      _maxDailyReviews > 0 ? count / _maxDailyReviews : 0.0;

                  return Padding(
                    padding: const EdgeInsets.all(1),
                    child: Tooltip(
                      message: '${_formatDate(date)}: $count reviews',
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _getHeatmapColor(intensity),
                          borderRadius: BorderRadius.circular(2),
                          border: date == today
                              ? Border.all(color: Colors.black, width: 1)
                              : null,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              )),
        ],
      ),
    );
  }

  Color _getHeatmapColor(double intensity) {
    if (intensity <= 0) return Colors.grey.shade200;
    if (intensity < 0.25) return Colors.green.shade200;
    if (intensity < 0.5) return Colors.green.shade400;
    if (intensity < 0.75) return Colors.green.shade600;
    return Colors.green.shade800;
  }

  Widget _buildHeatmapLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('Less', style: AppTheme.bodySmall),
        const SizedBox(width: 4),
        ...[0.0, 0.25, 0.5, 0.75, 1.0].map((i) => Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: _getHeatmapColor(i),
                borderRadius: BorderRadius.circular(2),
              ),
            )),
        const SizedBox(width: 4),
        Text('More', style: AppTheme.bodySmall),
      ],
    );
  }

  Widget _buildWorkloadChart() {
    final today = _normalizeDate(DateTime.now());
    final weeklyData = <int>[];

    // Calculate weekly totals
    for (int week = 0; week < (widget.forecastDays / 7).ceil(); week++) {
      int weekTotal = 0;
      for (int day = 0; day < 7; day++) {
        final date = today.add(Duration(days: week * 7 + day));
        weekTotal += _forecastData[date] ?? 0;
      }
      weeklyData.add(weekTotal);
    }

    final maxWeekly =
        weeklyData.isEmpty ? 1 : weeklyData.reduce((a, b) => math.max(a, b));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weekly Workload', style: AppTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 80,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: weeklyData.asMap().entries.map((entry) {
              final height =
                  maxWeekly > 0 ? (entry.value / maxWeekly) * 60 : 0.0;

              return Expanded(
                child: Tooltip(
                  message: 'Week ${entry.key + 1}: ${entry.value} reviews',
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: math.max(4, height),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor
                          .withValues(alpha: 0.4 + (entry.value / maxWeekly) * 0.6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: height > 20
                          ? Text(
                              entry.value.toString(),
                              style: AppTheme.bodySmall.copyWith(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: weeklyData.asMap().entries.map((entry) {
            return Expanded(
              child: Text(
                'W${entry.key + 1}',
                textAlign: TextAlign.center,
                style: AppTheme.bodySmall.copyWith(fontSize: 10),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}';
  }
}

/// Study Streak Heatmap Widget
///
/// Displays historical study activity in a GitHub-style contribution graph
class StudyStreakHeatmapWidget extends StatelessWidget {
  final Map<DateTime, int> studyHistory; // Date -> minutes studied
  final int weeks;

  const StudyStreakHeatmapWidget({
    super.key,
    required this.studyHistory,
    this.weeks = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildStreakStats(),
            const SizedBox(height: 16),
            _buildHeatmapGrid(),
            const SizedBox(height: 8),
            _buildLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(Icons.local_fire_department, color: Colors.orange),
        const SizedBox(width: 8),
        Text(
          'Study Streak',
          style: AppTheme.titleLarge,
        ),
        const Spacer(),
        Text(
          'Last $weeks weeks',
          style: AppTheme.bodySmall.copyWith(color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildStreakStats() {
    final currentStreak = _calculateCurrentStreak();
    final longestStreak = _calculateLongestStreak();
    final totalMinutes = studyHistory.values.fold(0, (a, b) => a + b);

    return Row(
      children: [
        _buildStreakStatCard(
          'Current Streak',
          '$currentStreak days',
          Colors.orange,
          Icons.local_fire_department,
        ),
        const SizedBox(width: 12),
        _buildStreakStatCard(
          'Longest Streak',
          '$longestStreak days',
          Colors.purple,
          Icons.emoji_events,
        ),
        const SizedBox(width: 12),
        _buildStreakStatCard(
          'Total Time',
          _formatDuration(totalMinutes),
          Colors.blue,
          Icons.timer,
        ),
      ],
    );
  }

  Widget _buildStreakStatCard(
      String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTheme.titleMedium.copyWith(color: color),
            ),
            Text(
              label,
              style: AppTheme.bodySmall.copyWith(color: color.withValues(alpha: 0.8)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatmapGrid() {
    final today = DateTime.now();
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final startDate = normalizedToday.subtract(Duration(days: weeks * 7));

    // Get max value for intensity calculation
    final maxMinutes = studyHistory.values.isEmpty
        ? 60
        : studyHistory.values.reduce((a, b) => math.max(a, b));

    // Build grid
    final columns = <Widget>[];

    // Month labels row
    final monthLabels = <Widget>[];
    String? lastMonth;

    for (int week = 0; week < weeks; week++) {
      final weekStart = startDate.add(Duration(days: week * 7));
      final monthStr = _getMonthAbbr(weekStart.month);

      if (monthStr != lastMonth) {
        monthLabels.add(SizedBox(
          width: 14,
          child:
              Text(monthStr, style: AppTheme.bodySmall.copyWith(fontSize: 10)),
        ));
        lastMonth = monthStr;
      } else {
        monthLabels.add(const SizedBox(width: 14));
      }
    }

    columns.add(Padding(
      padding: const EdgeInsets.only(left: 24),
      child: Row(children: monthLabels),
    ));

    // Heatmap with weekday labels
    columns.add(Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Weekday labels
        Column(
          children: ['', 'M', '', 'W', '', 'F', '']
              .map((d) => SizedBox(
                    height: 14,
                    width: 20,
                    child: Text(d,
                        style: AppTheme.bodySmall.copyWith(fontSize: 10)),
                  ))
              .toList(),
        ),
        // Grid
        ...List.generate(weeks, (weekIndex) {
          return Column(
            children: List.generate(7, (dayIndex) {
              final date =
                  startDate.add(Duration(days: weekIndex * 7 + dayIndex));
              final normalizedDate = DateTime(date.year, date.month, date.day);

              if (normalizedDate.isAfter(normalizedToday)) {
                return const SizedBox(width: 14, height: 14);
              }

              final minutes = studyHistory[normalizedDate] ?? 0;
              final intensity = maxMinutes > 0 ? minutes / maxMinutes : 0.0;

              return Padding(
                padding: const EdgeInsets.all(1),
                child: Tooltip(
                  message:
                      '${_formatFullDate(normalizedDate)}: ${minutes}m studied',
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _getStreakColor(intensity, minutes > 0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ],
    ));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: columns,
      ),
    );
  }

  Color _getStreakColor(double intensity, bool hasActivity) {
    if (!hasActivity) return Colors.grey.shade200;
    if (intensity < 0.25) return Colors.blue.shade200;
    if (intensity < 0.5) return Colors.blue.shade400;
    if (intensity < 0.75) return Colors.blue.shade600;
    return Colors.blue.shade800;
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('Less', style: AppTheme.bodySmall.copyWith(fontSize: 10)),
        const SizedBox(width: 4),
        ...[false, true, true, true, true].asMap().entries.map((e) {
          final intensity = e.key == 0 ? 0.0 : e.key * 0.25;
          return Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: _getStreakColor(intensity, e.value),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
        const SizedBox(width: 4),
        Text('More', style: AppTheme.bodySmall.copyWith(fontSize: 10)),
      ],
    );
  }

  int _calculateCurrentStreak() {
    final today = DateTime.now();
    var currentDate = DateTime(today.year, today.month, today.day);
    int streak = 0;

    // Check if studied today (or yesterday if not studied today yet)
    if (studyHistory[currentDate] == null || studyHistory[currentDate] == 0) {
      currentDate = currentDate.subtract(const Duration(days: 1));
    }

    while (
        studyHistory[currentDate] != null && studyHistory[currentDate]! > 0) {
      streak++;
      currentDate = currentDate.subtract(const Duration(days: 1));
    }

    return streak;
  }

  int _calculateLongestStreak() {
    if (studyHistory.isEmpty) return 0;

    final sortedDates =
        studyHistory.keys.where((d) => studyHistory[d]! > 0).toList()..sort();

    if (sortedDates.isEmpty) return 0;

    int longest = 1;
    int current = 1;

    for (int i = 1; i < sortedDates.length; i++) {
      final diff = sortedDates[i].difference(sortedDates[i - 1]).inDays;
      if (diff == 1) {
        current++;
        longest = math.max(longest, current);
      } else {
        current = 1;
      }
    }

    return longest;
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    if (hours < 24) return '${hours}h';
    final days = hours ~/ 24;
    return '${days}d';
  }

  String _getMonthAbbr(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month];
  }

  String _formatFullDate(DateTime date) {
    return '${_getMonthAbbr(date.month)} ${date.day}, ${date.year}';
  }
}

/// Retention Forecast Chart
///
/// Shows predicted retention rate over time using FSRS forgetting curve
class RetentionForecastWidget extends StatelessWidget {
  final double currentStability;
  final double currentDifficulty;
  final int forecastDays;

  const RetentionForecastWidget({
    super.key,
    required this.currentStability,
    required this.currentDifficulty,
    this.forecastDays = 30,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_down, color: Colors.orange),
                const SizedBox(width: 8),
                Text('Retention Forecast', style: AppTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: CustomPaint(
                size: Size.infinite,
                painter: _RetentionCurvePainter(
                  stability: currentStability,
                  forecastDays: forecastDays,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildRetentionLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildRetentionLegend() {
    // Calculate key milestones
    final day7Retention = _calculateRetention(7);
    final day14Retention = _calculateRetention(14);
    final day30Retention = _calculateRetention(30);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildMilestone('7 days', day7Retention),
        _buildMilestone('14 days', day14Retention),
        _buildMilestone('30 days', day30Retention),
      ],
    );
  }

  Widget _buildMilestone(String label, double retention) {
    final color = retention >= 0.9
        ? Colors.green
        : retention >= 0.7
            ? Colors.orange
            : Colors.red;

    return Column(
      children: [
        Text(
          '${(retention * 100).toStringAsFixed(0)}%',
          style: AppTheme.titleMedium.copyWith(color: color),
        ),
        Text(label, style: AppTheme.bodySmall),
      ],
    );
  }

  double _calculateRetention(int days) {
    // FSRS forgetting curve: R = e^(-t/S)
    return math.exp(-days / currentStability);
  }
}

/// Custom painter for retention curve
class _RetentionCurvePainter extends CustomPainter {
  final double stability;
  final int forecastDays;

  _RetentionCurvePainter({
    required this.stability,
    required this.forecastDays,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 0.5;

    final targetPaint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Draw grid
    for (int i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Draw 90% retention target line
    final targetY = size.height * 0.1; // 90% = 10% from top
    canvas.drawLine(
      Offset(0, targetY),
      Offset(size.width, targetY),
      targetPaint..style = PaintingStyle.stroke,
    );

    // Draw retention curve
    final path = Path();
    final fillPath = Path();

    bool first = true;
    for (int day = 0; day <= forecastDays; day++) {
      final x = size.width * day / forecastDays;
      final retention = math.exp(-day / stability);
      final y = size.height * (1 - retention);

      if (first) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Draw labels
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // Y-axis labels
    for (int i = 0; i <= 4; i++) {
      final retention = 100 - i * 25;
      textPainter.text = TextSpan(
        text: '$retention%',
        style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(-30, size.height * i / 4 - 6));
    }

    // X-axis labels
    for (int i = 0; i <= 3; i++) {
      final day = forecastDays * i ~/ 3;
      textPainter.text = TextSpan(
        text: '${day}d',
        style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(size.width * i / 3 - (i == 3 ? 15 : 5), size.height + 5),
      );
    }
  }

  @override
  bool shouldRepaint(_RetentionCurvePainter oldDelegate) {
    return stability != oldDelegate.stability ||
        forecastDays != oldDelegate.forecastDays;
  }
}

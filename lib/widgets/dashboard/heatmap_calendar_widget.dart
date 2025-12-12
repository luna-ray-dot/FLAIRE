import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/dashboard_2_service.dart';

/// GitHub-style Activity Heatmap Calendar Widget
/// Shows study consistency over the past year with color-coded intensity
class HeatmapCalendarWidget extends StatefulWidget {
  const HeatmapCalendarWidget({super.key});

  @override
  State<HeatmapCalendarWidget> createState() => _HeatmapCalendarWidgetState();
}

class _HeatmapCalendarWidgetState extends State<HeatmapCalendarWidget> {
  final _dashboardService = Dashboard2Service();
  bool _isLoading = true;
  HeatmapCalendarData? _heatmapData;
  String? _error;

  // Selected date for tooltip
  DateTime? _selectedDate;
  int? _selectedCount;

  @override
  void initState() {
    super.initState();
    _loadHeatmapData();
  }

  Future<void> _loadHeatmapData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      setState(() => _isLoading = true);

      final data = await _dashboardService.getHeatmapData(user.uid);

      if (mounted) {
        setState(() {
          _heatmapData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.black.withValues(alpha: 0.4),
            Colors.black.withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.calendar_month,
                color: Colors.green.shade400,
                size: 24,
              ),
              const SizedBox(width: 8),
              const Text(
                'Study Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              if (_heatmapData != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_heatmapData!.activeDays} days',
                    style: TextStyle(
                      color: Colors.green.shade300,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (_error != null)
            Center(
              child: Text(
                'Failed to load activity',
                style: TextStyle(color: Colors.red.shade300),
              ),
            )
          else if (_heatmapData != null)
            _buildHeatmap(),

          // Legend
          const SizedBox(height: 12),
          _buildLegend(),

          // Stats row
          if (_heatmapData != null) ...[
            const SizedBox(height: 12),
            _buildStats(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeatmap() {
    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 364)); // ~1 year

    // Generate weeks (columns) - approximately 52-53 weeks
    final weeks = <List<DateTime>>[];
    var currentDate = startDate;

    // Align to start of week (Sunday)
    while (currentDate.weekday != DateTime.sunday) {
      currentDate = currentDate.subtract(const Duration(days: 1));
    }

    while (currentDate.isBefore(now) || currentDate.isAtSameMomentAs(now)) {
      final week = <DateTime>[];
      for (var i = 0; i < 7; i++) {
        if (currentDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
            (currentDate.isBefore(now) || currentDate.day == now.day)) {
          week.add(currentDate);
        }
        currentDate = currentDate.add(const Duration(days: 1));
      }
      if (week.isNotEmpty) {
        weeks.add(week);
      }
    }

    return Column(
      children: [
        // Day labels
        Row(
          children: [
            const SizedBox(width: 24),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMonthLabel(weeks),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // Heatmap grid
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Weekday labels
            Column(
              children: [
                const SizedBox(height: 2),
                _buildWeekdayLabel(''),
                _buildWeekdayLabel('Mon'),
                _buildWeekdayLabel(''),
                _buildWeekdayLabel('Wed'),
                _buildWeekdayLabel(''),
                _buildWeekdayLabel('Fri'),
                _buildWeekdayLabel(''),
              ],
            ),

            // Grid
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true, // Show most recent on right
                child: Row(
                  children:
                      weeks.map((week) => _buildWeekColumn(week)).toList(),
                ),
              ),
            ),
          ],
        ),

        // Tooltip for selected date
        if (_selectedDate != null && _selectedCount != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_formatDate(_selectedDate!)} - $_selectedCount cards reviewed',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMonthLabel(List<List<DateTime>> weeks) {
    final months = <String, int>{};
    for (var i = 0; i < weeks.length; i++) {
      if (weeks[i].isNotEmpty) {
        final month = _getMonthName(weeks[i].first.month);
        if (!months.containsKey(month)) {
          months[month] = i;
        }
      }
    }

    return Row(
      children: months.entries.take(12).map((entry) {
        return Padding(
          padding: EdgeInsets.only(left: entry.value > 0 ? 4.0 : 0),
          child: Text(
            entry.key,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 10,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWeekdayLabel(String label) {
    return SizedBox(
      height: 12,
      width: 24,
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.5),
          fontSize: 9,
        ),
      ),
    );
  }

  Widget _buildWeekColumn(List<DateTime> week) {
    return Column(
      children: List.generate(7, (dayIndex) {
        final date = week.length > dayIndex ? week[dayIndex] : null;
        if (date == null) {
          return const SizedBox(width: 12, height: 12);
        }

        // Get intensity from intensityMap (uses DateTime key)
        final dateKey = DateTime(date.year, date.month, date.day);
        final count = _heatmapData?.intensityMap[dateKey] ?? 0;
        final color = _getColorForCount(count);

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedDate = date;
              _selectedCount = count;
            });
          },
          child: Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              border: _selectedDate == date
                  ? Border.all(color: Colors.white, width: 1)
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Less',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 10,
          ),
        ),
        const SizedBox(width: 4),
        _buildLegendBox(Colors.grey.shade800),
        _buildLegendBox(Colors.green.shade900),
        _buildLegendBox(Colors.green.shade700),
        _buildLegendBox(Colors.green.shade500),
        _buildLegendBox(Colors.green.shade300),
        const SizedBox(width: 4),
        Text(
          'More',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendBox(Color color) {
    return Container(
      width: 10,
      height: 10,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildStats() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildStatItem(
          '${_heatmapData!.currentStreak}',
          'Current Streak',
          Icons.local_fire_department,
          Colors.orange,
        ),
        _buildStatItem(
          '${_heatmapData!.longestStreak}',
          'Longest Streak',
          Icons.emoji_events,
          Colors.amber,
        ),
        _buildStatItem(
          '${_heatmapData!.totalCardsReviewed}',
          'Total Cards',
          Icons.style,
          Colors.blue,
        ),
      ],
    );
  }

  Widget _buildStatItem(
      String value, String label, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Color _getColorForCount(int count) {
    if (count == 0) return Colors.grey.shade800;
    if (count < 10) return Colors.green.shade900;
    if (count < 25) return Colors.green.shade700;
    if (count < 50) return Colors.green.shade500;
    return Colors.green.shade300;
  }

  String _formatDate(DateTime date) {
    final months = [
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
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _getMonthName(int month) {
    final months = [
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
    return months[month - 1];
  }
}

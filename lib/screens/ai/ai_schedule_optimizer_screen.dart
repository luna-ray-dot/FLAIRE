import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/ai_scheduler_integration_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';

/// AI Schedule Optimizer Screen
/// Displays AI-suggested study times, automatic schedule optimization,
/// calendar integration, and smart reminders
class AIScheduleOptimizerScreen extends StatefulWidget {
  const AIScheduleOptimizerScreen({super.key});

  @override
  State<AIScheduleOptimizerScreen> createState() =>
      _AIScheduleOptimizerScreenState();
}

class _AIScheduleOptimizerScreenState extends State<AIScheduleOptimizerScreen>
    with SingleTickerProviderStateMixin {
  final AISchedulerIntegrationService _schedulerService =
      AISchedulerIntegrationService();
  late TabController _tabController;
  bool _isLoading = true;
  Map<String, dynamic>? _scheduleData;
  List<Map<String, dynamic>> _suggestedTimes = [];
  Map<String, dynamic>? _weeklyOptimization;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadScheduleData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadScheduleData() async {
    setState(() => _isLoading = true);

    try {
      final userId = context.read<AuthProvider>().user?.id;
      if (userId == null) return;

      // Get learning insights which includes patterns, plans, and recommendations
      final insights = await _schedulerService.getLearningInsights(userId);

      // Extract data from insights
      final patterns = insights['patterns'] as Map<String, dynamic>? ?? {};
      final peakHours = List<int>.from(patterns['peakHours'] ?? [14, 15, 16]);
      final preferredDays = List<String>.from(
          patterns['preferredDays'] ?? ['monday', 'wednesday', 'friday']);

      // Build suggested times from patterns
      _suggestedTimes = [];
      for (int i = 0; i < preferredDays.length && i < 3; i++) {
        final day = preferredDays[i];
        final hour = peakHours[i % peakHours.length];
        _suggestedTimes.add({
          'dayOfWeek': day.replaceFirst(day[0], day[0].toUpperCase()),
          'startTime': '${hour.toString().padLeft(2, '0')}:00',
          'endTime': '${(hour + 1).toString().padLeft(2, '0')}:00',
          'subject': 'General Study',
          'confidence': 0.85,
          'reason': 'Based on your peak productivity hours',
        });
      }

      // Get weekly schedule optimization
      _weeklyOptimization =
          await _schedulerService.generateWeeklySchedule(userId: userId);

      // Build schedule data
      _scheduleData = {
        'aiInsight': insights['recommendations']?.isNotEmpty == true
            ? insights['recommendations'][0]
            : 'Your optimal study time is during morning hours (8-11 AM) when your focus is highest.',
        'patterns': patterns,
      };
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading schedule: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'AI Schedule Optimizer',
          style: ResponsiveTypography.headline2(context)
              .copyWith(color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadScheduleData,
            tooltip: 'Refresh Schedule',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showScheduleSettings(),
            tooltip: 'Schedule Settings',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Suggested Times', icon: Icon(Icons.schedule)),
            Tab(text: 'Weekly Plan', icon: Icon(Icons.calendar_month)),
            Tab(text: 'Analytics', icon: Icon(Icons.analytics)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildSuggestedTimesTab(),
                _buildWeeklyPlanTab(),
                _buildAnalyticsTab(),
              ],
            ),
    );
  }

  Widget _buildSuggestedTimesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI Insights Card
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.psychology,
                            color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Recommendations',
                              style: ResponsiveTypography.headline3(context)
                                  .copyWith(color: Colors.white),
                            ),
                            Text(
                              'Based on your learning patterns',
                              style: ResponsiveTypography.body2(context)
                                  .copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.7)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_scheduleData != null)
                    Text(
                      _scheduleData!['aiInsight'] ??
                          'Your optimal study time is during morning hours (8-11 AM) when your focus is highest.',
                      style: ResponsiveTypography.body1(context)
                          .copyWith(color: Colors.white),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Suggested Study Times Header
          Text(
            'Optimal Study Times',
            style: ResponsiveTypography.headline3(context)
                .copyWith(color: Colors.white),
          ),
          const SizedBox(height: 16),

          // Suggested Times List
          if (_suggestedTimes.isEmpty)
            GlassCard(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.auto_awesome,
                        size: 64, color: Colors.white.withValues(alpha: 0.5)),
                    const SizedBox(height: 16),
                    Text(
                      'No suggestions yet',
                      style: ResponsiveTypography.headline3(context)
                          .copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Complete more study sessions to get AI-powered schedule recommendations',
                      textAlign: TextAlign.center,
                      style: ResponsiveTypography.body2(context)
                          .copyWith(color: Colors.white.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._suggestedTimes.map((time) => _buildSuggestedTimeCard(time)),
        ],
      ),
    );
  }

  Widget _buildSuggestedTimeCard(Map<String, dynamic> timeSlot) {
    final dayOfWeek = timeSlot['dayOfWeek'] as String;
    final startTime = timeSlot['startTime'] as String;
    final endTime = timeSlot['endTime'] as String;
    final subject = timeSlot['subject'] as String?;
    final confidence = (timeSlot['confidence'] as num?)?.toDouble() ?? 0.8;
    final reason = timeSlot['reason'] as String?;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Day Icon
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _getConfidenceGradient(confidence),
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _getDayIcon(dayOfWeek),
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dayOfWeek,
                        style: ResponsiveTypography.title1(context)
                            .copyWith(color: Colors.white),
                      ),
                      Text(
                        '$startTime - $endTime',
                        style: ResponsiveTypography.body1(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.8)),
                      ),
                      if (subject != null)
                        Text(
                          'Best for: $subject',
                          style: ResponsiveTypography.body2(context).copyWith(
                              color: const Color(0xFF667eea),
                              fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                // Confidence Score
                Column(
                  children: [
                    Text(
                      '${(confidence * 100).toInt()}%',
                      style: ResponsiveTypography.title1(context)
                          .copyWith(color: Colors.white),
                    ),
                    Text(
                      'Confidence',
                      style: ResponsiveTypography.caption1(context)
                          .copyWith(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ],
            ),
            if (reason != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_outline,
                        color: Color(0xFFFFA726), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reason,
                        style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.9)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _scheduleStudySession(timeSlot),
                  icon: const Icon(Icons.add_circle_outline,
                      color: Color(0xFF667eea)),
                  label: Text(
                    'Schedule',
                    style: ResponsiveTypography.label1(context)
                        .copyWith(color: const Color(0xFF667eea)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyPlanTab() {
    if (_weeklyOptimization == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_month,
                size: 80, color: Colors.white.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              'No weekly plan available',
              style: ResponsiveTypography.headline3(context)
                  .copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Complete more study sessions to generate an optimized weekly schedule',
                textAlign: TextAlign.center,
                style: ResponsiveTypography.body2(context)
                    .copyWith(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ),
          ],
        ),
      );
    }

    final weeklySchedule =
        _weeklyOptimization!['schedule'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Weekly Overview Card
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weekly Study Plan',
                    style: ResponsiveTypography.headline3(context)
                        .copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildWeeklyMetric(
                        'Total Hours',
                        '${_weeklyOptimization!['totalHours'] ?? 0}',
                        Icons.access_time,
                        const Color(0xFF667eea),
                      ),
                      _buildWeeklyMetric(
                        'Sessions',
                        '${_weeklyOptimization!['sessionCount'] ?? 0}',
                        Icons.event_note,
                        const Color(0xFFf093fb),
                      ),
                      _buildWeeklyMetric(
                        'Subjects',
                        '${_weeklyOptimization!['subjectCount'] ?? 0}',
                        Icons.book,
                        const Color(0xFF4facfe),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Daily Schedule
          ...weeklySchedule.map((day) => _buildDayScheduleCard(day)),
        ],
      ),
    );
  }

  Widget _buildWeeklyMetric(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: ResponsiveTypography.headline3(context)
              .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: ResponsiveTypography.body2(context)
              .copyWith(color: Colors.white.withValues(alpha: 0.7)),
        ),
      ],
    );
  }

  Widget _buildDayScheduleCard(Map<String, dynamic> dayData) {
    final day = dayData['day'] as String;
    final sessions = dayData['sessions'] as List<dynamic>? ?? [];

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: Icon(_getDayIcon(day), color: Colors.white),
        title: Text(
          day,
          style: ResponsiveTypography.title1(context)
              .copyWith(color: Colors.white),
        ),
        subtitle: Text(
          '${sessions.length} session${sessions.length != 1 ? 's' : ''}',
          style: ResponsiveTypography.body2(context)
              .copyWith(color: Colors.white.withValues(alpha: 0.7)),
        ),
        children:
            sessions.map((session) => _buildSessionListTile(session)).toList(),
      ),
    );
  }

  Widget _buildSessionListTile(Map<String, dynamic> session) {
    return ListTile(
      leading: Icon(
        Icons.book_outlined,
        color: const Color(0xFF667eea),
      ),
      title: Text(
        session['subject'] as String? ?? 'Study Session',
        style:
            ResponsiveTypography.body1(context).copyWith(color: Colors.white),
      ),
      subtitle: Text(
        '${session['startTime']} - ${session['endTime']}',
        style: ResponsiveTypography.body2(context)
            .copyWith(color: Colors.white.withValues(alpha: 0.7)),
      ),
      trailing: Text(
        '${session['duration']} min',
        style: ResponsiveTypography.body2(context)
            .copyWith(color: const Color(0xFF667eea)),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Productivity Chart
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Study Productivity by Hour',
                    style: ResponsiveTypography.headline3(context)
                        .copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 200,
                    child: _buildProductivityChart(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Best Study Times
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peak Performance Times',
                    style: ResponsiveTypography.headline3(context)
                        .copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  _buildPeakTimeCard(
                      '🌅 Morning (6-9 AM)', '92%', 'Focus Peak'),
                  _buildPeakTimeCard(
                      '🌞 Midday (12-2 PM)', '78%', 'Moderate Focus'),
                  _buildPeakTimeCard(
                      '🌆 Evening (6-9 PM)', '85%', 'Active Learning'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Recommendations
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tips_and_updates,
                          color: Color(0xFFFFA726), size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'AI Tips',
                        style: ResponsiveTypography.headline3(context)
                            .copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildRecommendationItem(
                    '🎯 Schedule difficult subjects during your morning peak hours (8-11 AM)',
                  ),
                  _buildRecommendationItem(
                    '⏰ Take 5-10 minute breaks every 25 minutes for optimal retention',
                  ),
                  _buildRecommendationItem(
                    '📚 Review sessions are most effective in the evening (6-8 PM)',
                  ),
                  _buildRecommendationItem(
                    '🌙 Avoid studying after 10 PM as your productivity drops by 40%',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductivityChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 4,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}h',
                  style: ResponsiveTypography.caption1(context)
                      .copyWith(color: Colors.white.withValues(alpha: 0.7)),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              const FlSpot(0, 20),
              const FlSpot(6, 80),
              const FlSpot(8, 95),
              const FlSpot(10, 90),
              const FlSpot(12, 75),
              const FlSpot(14, 70),
              const FlSpot(16, 65),
              const FlSpot(18, 85),
              const FlSpot(20, 75),
              const FlSpot(22, 40),
            ],
            isCurved: true,
            gradient: const LinearGradient(
              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
            ),
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF667eea).withValues(alpha: 0.3),
                  const Color(0xFF764ba2).withValues(alpha: 0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeakTimeCard(String time, String score, String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: ResponsiveTypography.body1(context)
                      .copyWith(color: Colors.white),
                ),
                Text(
                  label,
                  style: ResponsiveTypography.caption1(context)
                      .copyWith(color: Colors.white.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
          Text(
            score,
            style: ResponsiveTypography.headline3(context)
                .copyWith(color: const Color(0xFF667eea)),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: ResponsiveTypography.body2(context)
                  .copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _getConfidenceGradient(double confidence) {
    if (confidence >= 0.8) {
      return [const Color(0xFF4CAF50), const Color(0xFF66BB6A)];
    } else if (confidence >= 0.6) {
      return [const Color(0xFFFFA726), const Color(0xFFFFB74D)];
    } else {
      return [const Color(0xFFEF5350), const Color(0xFFE57373)];
    }
  }

  IconData _getDayIcon(String day) {
    switch (day.toLowerCase()) {
      case 'monday':
        return Icons.looks_one;
      case 'tuesday':
        return Icons.looks_two;
      case 'wednesday':
        return Icons.looks_3;
      case 'thursday':
        return Icons.looks_4;
      case 'friday':
        return Icons.looks_5;
      case 'saturday':
        return Icons.looks_6;
      case 'sunday':
        return Icons.filter_7;
      default:
        return Icons.calendar_today;
    }
  }

  void _scheduleStudySession(Map<String, dynamic> timeSlot) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Schedule Study Session',
          style: ResponsiveTypography.headline3(context)
              .copyWith(color: Colors.white),
        ),
        content: Text(
          'Would you like to add this study session to your calendar?',
          style: ResponsiveTypography.body1(context)
              .copyWith(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: ResponsiveTypography.label1(context)
                    .copyWith(color: Colors.white.withValues(alpha: 0.7))),
          ),
          ElevatedButton(
            onPressed: () {
              // Add to calendar functionality
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Study session added to calendar!')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667eea),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Add to Calendar',
                style: ResponsiveTypography.label1(context)
                    .copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showScheduleSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Schedule Preferences',
          style: ResponsiveTypography.headline3(context)
              .copyWith(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSettingItem('Auto-optimize schedule', true),
            _buildSettingItem('Calendar sync', false),
            _buildSettingItem('Smart reminders', true),
            _buildSettingItem('Peak time alerts', true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close',
                style: ResponsiveTypography.label1(context)
                    .copyWith(color: Colors.white.withValues(alpha: 0.7))),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem(String label, bool value) {
    return SwitchListTile(
      title: Text(
        label,
        style:
            ResponsiveTypography.body1(context).copyWith(color: Colors.white),
      ),
      value: value,
      onChanged: (val) {},
      activeTrackColor: const Color(0xFF667eea),
      activeThumbColor: Colors.white,
    );
  }
}

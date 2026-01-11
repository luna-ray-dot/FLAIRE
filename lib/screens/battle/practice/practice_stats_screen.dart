import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../models/practice/practice_models.dart';
import '../../../services/battle/battle_practice_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ui/glass_card.dart';

class PracticeStatsScreen extends StatefulWidget {
  const PracticeStatsScreen({super.key});

  @override
  State<PracticeStatsScreen> createState() => _PracticeStatsScreenState();
}

class _PracticeStatsScreenState extends State<PracticeStatsScreen> {
  final BattlePracticeService _practiceService = BattlePracticeService();
  PracticeStats? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await _practiceService.getPracticeStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.1),
                  theme.colorScheme.secondary.withValues(alpha: 0.1),
                  theme.colorScheme.tertiary.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),

          // Content
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final theme = Theme.of(context);
    final stats = _stats!;

    return CustomScrollView(
      slivers: [
        // App Bar
        SliverAppBar(
          title: Text(
            'Practice Statistics',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          pinned: true,
        ),

        // Overview Stats
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildOverviewCard(stats),
          ),
        ),

        // Weekly Progress Chart
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildWeeklyChart(stats),
          ),
        ),

        // Mode Performance
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildModePerformance(stats),
          ),
        ),

        // Subject Analysis
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSubjectAnalysis(stats),
          ),
        ),

        // Achievements / Streaks
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildStreaksCard(stats),
          ),
        ),

        const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
      ],
    );
  }

  Widget _buildOverviewCard(PracticeStats stats) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overview',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _buildOverviewStat(
                  icon: Icons.play_circle,
                  value: '${stats.totalSessions}',
                  label: 'Sessions',
                  color: Colors.blue,
                ),
                _buildOverviewStat(
                  icon: Icons.quiz,
                  value: '${stats.totalQuestions}',
                  label: 'Questions',
                  color: Colors.purple,
                ),
                _buildOverviewStat(
                  icon: Icons.check_circle,
                  value: '${(stats.averageAccuracy * 100).toStringAsFixed(0)}%',
                  label: 'Accuracy',
                  color: Colors.green,
                ),
                _buildOverviewStat(
                  icon: Icons.timer,
                  value: stats.formattedTotalTime,
                  label: 'Total Time',
                  color: Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Expanded(
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(PracticeStats stats) {
    final theme = Theme.of(context);

    if (stats.weeklyProgress.isEmpty) {
      return GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text(
              'No weekly data yet',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
      );
    }

    final maxQuestions = stats.weeklyProgress
        .map((d) => d.questionsAnswered)
        .reduce((a, b) => a > b ? a : b);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This Week',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxQuestions.toDouble() * 1.2,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final day = stats.weeklyProgress[groupIndex];
                        return BarTooltipItem(
                          '${day.questionsAnswered} questions\n${(day.accuracy * 100).toStringAsFixed(0)}% accuracy',
                          TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                          final index = value.toInt();
                          if (index >= 0 &&
                              index < stats.weeklyProgress.length) {
                            final day = stats.weeklyProgress[index].date;
                            return Text(
                              days[day.weekday - 1],
                              style: theme.textTheme.labelSmall,
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: stats.weeklyProgress.asMap().entries.map((entry) {
                    final index = entry.key;
                    final day = entry.value;
                    final isToday = day.date.day == DateTime.now().day;

                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: day.questionsAnswered.toDouble(),
                          color: isToday
                              ? AppTheme.primaryColor
                              : AppTheme.primaryColor.withValues(alpha: 0.4),
                          width: 24,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModePerformance(PracticeStats stats) {
    final theme = Theme.of(context);

    if (stats.modeStats.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Performance by Mode',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...stats.modeStats.entries.map((entry) {
          final mode = entry.key;
          final modeStat = entry.value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: mode.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(mode.icon, color: mode.color),
                ),
                title: Text(
                  mode.displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${modeStat.sessionsPlayed} sessions • ${modeStat.questionsAnswered} questions',
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getAccuracyColor(modeStat.accuracy)
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${(modeStat.accuracy * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _getAccuracyColor(modeStat.accuracy),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSubjectAnalysis(PracticeStats stats) {
    final theme = Theme.of(context);

    if (stats.subjectStats.isEmpty) {
      return const SizedBox.shrink();
    }

    // Separate strong and weak subjects
    final sortedSubjects = stats.subjectStats.entries.toList()
      ..sort((a, b) => b.value.accuracy.compareTo(a.value.accuracy));

    final strongSubjects =
        sortedSubjects.where((e) => e.value.accuracy >= 0.7).take(3).toList();
    final weakSubjects =
        sortedSubjects.where((e) => e.value.accuracy < 0.7).take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subject Analysis',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        // Strong subjects
        if (strongSubjects.isNotEmpty) ...[
          _buildSubjectSection(
            title: '💪 Strong Areas',
            subjects: strongSubjects,
            color: Colors.green,
          ),
          const SizedBox(height: 12),
        ],

        // Weak subjects
        if (weakSubjects.isNotEmpty)
          _buildSubjectSection(
            title: '📚 Needs Practice',
            subjects: weakSubjects,
            color: Colors.orange,
          ),
      ],
    );
  }

  Widget _buildSubjectSection({
    required String title,
    required List<MapEntry<String, SubjectStats>> subjects,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            ...subjects.map((entry) {
              final subject = entry.key;
              final stat = entry.value;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            subject,
                            style: theme.textTheme.bodyMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${(stat.accuracy * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _getAccuracyColor(stat.accuracy),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: stat.accuracy,
                      backgroundColor: color.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stat.questionsAnswered} questions answered',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStreaksCard(PracticeStats stats) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Streaks & Records',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStreakItem(
                    icon: Icons.local_fire_department,
                    value: '${stats.currentDailyStreak}',
                    label: 'Day Streak',
                    color: Colors.orange,
                  ),
                ),
                Expanded(
                  child: _buildStreakItem(
                    icon: Icons.emoji_events,
                    value: '${stats.longestStreak}',
                    label: 'Best Streak',
                    color: Colors.amber,
                  ),
                ),
                Expanded(
                  child: _buildStreakItem(
                    icon: Icons.star,
                    value: '${stats.totalXpEarned}',
                    label: 'Total XP',
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Color _getAccuracyColor(double accuracy) {
    if (accuracy >= 0.8) return Colors.green;
    if (accuracy >= 0.6) return Colors.orange;
    return Colors.red;
  }
}

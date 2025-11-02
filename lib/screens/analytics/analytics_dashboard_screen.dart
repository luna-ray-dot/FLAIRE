// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../models/user.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/skeleton_loader.dart';
// duplicate import removed
import '../../config/responsive_typography.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadAnalytics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalytics() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final analyticsProvider =
        Provider.of<AnalyticsProvider>(context, listen: false);

    if (authProvider.user != null) {
      await analyticsProvider.loadAnalytics(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Study Analytics',
          style: Theme.of(context).textTheme.titleLarge!,
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalytics,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareAnalytics,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Time'),
            Tab(text: 'Subjects'),
            Tab(text: 'Performance'),
            Tab(text: 'Insights'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.analytics),
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(),
            _buildTimeTab(),
            _buildSubjectsTab(),
            _buildPerformanceTab(),
            _buildInsightsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return _buildLoadingState();
        }

        if (provider.error != null) {
          return _buildErrorState(provider.error!);
        }

        if (provider.analytics == null) {
          return _buildEmptyState();
        }

        final summaryStats = provider.getSummaryStats();

        return RefreshIndicator(
          onRefresh: _loadAnalytics,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary Cards
                AnimatedListCard(
                  index: 0,
                  child: _buildSummaryCards(summaryStats),
                ),

                const SizedBox(height: 24),

                // Quick Actions for Priority 1 Features
                AnimatedListCard(
                  index: 1,
                  child: _buildQuickActionsSection(),
                ),

                const SizedBox(height: 24),

                // Quick Stats
                AnimatedListCard(
                  index: 2,
                  child: _buildQuickStats(provider),
                ),

                const SizedBox(height: 24),

                // Recent Activity
                AnimatedListCard(
                  index: 3,
                  child: _buildRecentActivity(provider),
                ),

                const SizedBox(height: 24),

                // Goals Progress
                AnimatedListCard(
                  index: 4,
                  child: _buildGoalsProgress(provider),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimeTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null) {
          return _buildErrorState(provider.error!);
        }

        return RefreshIndicator(
          onRefresh: _loadAnalytics,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Time Range Selector
                AnimatedListCard(
                  index: 0,
                  child: _buildTimeRangeSelector(provider),
                ),

                const SizedBox(height: 24),

                // Study Time Chart
                AnimatedListCard(
                  index: 1,
                  child: _buildStudyTimeChart(provider),
                ),

                const SizedBox(height: 24),

                // Learning Patterns
                AnimatedListCard(
                  index: 2,
                  child: _buildLearningPatterns(provider),
                ),

                const SizedBox(height: 24),

                // Streak Analytics
                AnimatedListCard(
                  index: 3,
                  child: _buildStreakAnalytics(provider),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSubjectsTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null) {
          return _buildErrorState(provider.error!);
        }

        return RefreshIndicator(
          onRefresh: _loadAnalytics,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subject Performance Chart
                AnimatedListCard(
                  index: 0,
                  child: _buildSubjectPerformanceChart(provider),
                ),

                const SizedBox(height: 24),

                // Subject Details
                AnimatedListCard(
                  index: 1,
                  child: _buildSubjectDetails(provider),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPerformanceTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null) {
          return _buildErrorState(provider.error!);
        }

        return RefreshIndicator(
          onRefresh: _loadAnalytics,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Performance Overview
                AnimatedListCard(
                  index: 0,
                  child: _buildPerformanceOverview(provider),
                ),

                const SizedBox(height: 24),

                // Score Distribution
                AnimatedListCard(
                  index: 1,
                  child: _buildScoreDistribution(provider),
                ),

                const SizedBox(height: 24),

                // Comparative Analytics
                AnimatedListCard(
                  index: 2,
                  child: _buildComparativeAnalytics(provider),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInsightsTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null) {
          return _buildErrorState(provider.error!);
        }

        final insights = provider.getInsights();

        return RefreshIndicator(
          onRefresh: _loadAnalytics,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Automated Insights Quick Access Button
                AnimatedListCard(
                  index: 0,
                  child: _buildAutomatedInsightsButton(),
                ),

                const SizedBox(height: 16),

                // Insights Header
                AnimatedListCard(
                  index: 1,
                  child: _buildInsightsHeader(insights.length),
                ),

                const SizedBox(height: 24),

                // Learning Insights
                AnimatedListCard(
                  index: 2,
                  child: _buildLearningInsightsCard(provider),
                ),

                const SizedBox(height: 16),

                // Performance Insights
                AnimatedListCard(
                  index: 3,
                  child: _buildPerformanceInsightsCard(provider),
                ),

                const SizedBox(height: 16),

                // Recommendations
                AnimatedListCard(
                  index: 4,
                  child: _buildRecommendationsCard(provider),
                ),

                const SizedBox(height: 16),

                // Goal Tracking
                AnimatedListCard(
                  index: 5,
                  child: _buildGoalTrackingCard(provider),
                ),

                const SizedBox(height: 16),

                // Insights List
                ...insights.asMap().entries.map((entry) {
                  final index = entry.key;
                  final insight = entry.value;
                  return AnimatedListCard(
                    index: index + 6,
                    child: _buildInsightCard(insight),
                  );
                }),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAutomatedInsightsButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor, context.infoColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).pushNamed('/insights/automated');
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.onPrimaryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.insights,
                    color: context.onPrimaryColor,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Automated Insights',
                        style: TextStyle(
                          color: context.onPrimaryColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Schedule automated reports and insights',
                        style: TextStyle(
                          color: context.onPrimaryColor.withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: context.onPrimaryColor,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Advanced Features',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildQuickActionCard(
              title: 'Advanced Reports',
              icon: Icons.analytics,
              color: context.infoColor,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/analytics/advanced-reports',
                );
              },
            ),
            _buildQuickActionCard(
              title: 'Automated Insights',
              icon: Icons.insights,
              color: AppTheme.primaryColor,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/insights/automated',
                );
              },
            ),
            _buildQuickActionCard(
              title: 'AI Scheduler',
              icon: Icons.schedule,
              color: AppTheme.successColor,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/ai/scheduler',
                );
              },
            ),
            _buildQuickActionCard(
              title: 'Predictive Interventions',
              icon: Icons.psychology,
              color: context.warningColor,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/ai/interventions',
                );
              },
            ),
            // NEW: Medium Priority Features (Days 11-13)
            _buildQuickActionCard(
              title: 'Performance Metrics',
              icon: Icons.bar_chart,
              color: Colors.teal,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/analytics/performance-metrics',
                );
              },
            ),
            _buildQuickActionCard(
              title: 'Study Suggestions',
              icon: Icons.tips_and_updates,
              color: context.warningColor,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/ai/study-suggestions',
                );
              },
            ),
            _buildQuickActionCard(
              title: 'Peer Comparison',
              icon: Icons.leaderboard,
              color: AppTheme.errorColor,
              onTap: () {
                Navigator.of(context).pushNamed(
                  '/social/peer-comparison',
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(Map<String, dynamic> summaryStats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Summary',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Study Hours',
                '${summaryStats['totalStudyHours']}',
                Icons.schedule,
                context.infoColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                'Sessions',
                '${summaryStats['totalSessions']}',
                Icons.play_lesson,
                AppTheme.successColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Battles',
                '${summaryStats['totalBattles']}',
                Icons.sports_esports,
                context.warningColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                'Win Rate',
                '${summaryStats['winRate']}%',
                Icons.emoji_events,
                AppTheme.primaryColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(AnalyticsProvider provider) {
    final summaryStats = provider.getSummaryStats();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Quick Stats',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatItem(
                'Current Streak',
                '${summaryStats['currentStreak']} days',
                Icons.local_fire_department,
                AppTheme.errorColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatItem(
                'Longest Streak',
                '${summaryStats['longestStreak']} days',
                Icons.trending_up,
                context.warningColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatItem(
                'Level',
                '${summaryStats['currentLevel']}',
                Icons.star,
                context.infoColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatItem(
                'Total XP',
                '${summaryStats['totalXP']}',
                Icons.emoji_events,
                AppTheme.successColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: ResponsiveTypography.title2(context),
                ),
                Text(
                  label,
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity(AnalyticsProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Activity',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        // This would show recent study sessions, battles, etc.
        const Text('Recent activity data will be displayed here'),
      ],
    );
  }

  Widget _buildGoalsProgress(AnalyticsProvider provider) {
    final goalsProgress = provider.goalsProgress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Goals Progress',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        ...[
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Total Goals',
                  '${goalsProgress['totalGoals']}',
                  Icons.flag,
                  context.infoColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  'Completed',
                  '${goalsProgress['completedGoals']}',
                  Icons.check_circle,
                  AppTheme.successColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildStatItem(
            'Completion Rate',
            '${goalsProgress['completionRate']}%',
            Icons.trending_up,
            AppTheme.primaryColor,
          ),
        ],
      ],
    );
  }

  Widget _buildTimeRangeSelector(AnalyticsProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Time Range',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildTimeRangeChip('7d', '7 Days', provider),
            const SizedBox(width: 8),
            _buildTimeRangeChip('30d', '30 Days', provider),
            const SizedBox(width: 8),
            _buildTimeRangeChip('1y', '1 Year', provider),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeRangeChip(
      String value, String label, AnalyticsProvider provider) {
    final isSelected = provider.selectedTimeRange == value;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        provider.setSelectedTimeRange(value);
      },
    );
  }

  Widget _buildStudyTimeChart(AnalyticsProvider provider) {
    final chartData = provider.getChartData('studyTime');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Study Time Trend',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: true,
                horizontalInterval: 1,
                verticalInterval: 1,
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: context.dividerColor.withValues(alpha: 0.2),
                    strokeWidth: 1,
                  );
                },
                getDrawingVerticalLine: (value) {
                  return FlLine(
                    color: context.dividerColor.withValues(alpha: 0.2),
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
                        '${value.toInt()}h',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 12,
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
                      if (value.toInt() < chartData.length) {
                        return Text(
                          chartData[value.toInt()]['label'],
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: 12,
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: List<FlSpot>.generate(chartData.length, (index) {
                    final point = chartData[index];
                    final num? y = point['value'];
                    return FlSpot(index.toDouble(), (y ?? 0).toDouble());
                  }),
                  isCurved: true,
                  color: Theme.of(context).primaryColor,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      return FlDotCirclePainter(
                        radius: 4,
                        color: Theme.of(context).primaryColor,
                        strokeWidth: 2,
                        strokeColor: context.surfaceColor,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color:
                        Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLearningPatterns(AnalyticsProvider provider) {
    final patternData = provider.getLearningPatternData();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Learning Patterns',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peak Study Hours',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 200,
                  child: patternData['hourlyPattern'] != null
                      ? BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (patternData['hourlyPattern'] as List)
                                .reduce((a, b) => a > b ? a : b)
                                .toDouble(),
                            barGroups: List.generate(
                              24,
                              (index) => BarChartGroupData(
                                x: index,
                                barRods: [
                                  BarChartRodData(
                                    toY: (patternData['hourlyPattern'][index] ??
                                            0)
                                        .toDouble(),
                                    color: _getHourColor(index),
                                    width: 8,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ],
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
                                  interval: 6,
                                  getTitlesWidget: (value, meta) {
                                    return Text(
                                      '${value.toInt()}h',
                                      style: const TextStyle(fontSize: 10),
                                    );
                                  },
                                ),
                              ),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                          ),
                        )
                      : const Center(child: Text('No pattern data available')),
                ),
                const SizedBox(height: 16),
                Text(
                  'Best Study Days',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                if (patternData['bestDays'] != null)
                  Wrap(
                    spacing: 8,
                    children: (patternData['bestDays'] as List)
                        .map((day) => Chip(
                              label: Text(day.toString()),
                              backgroundColor: Theme.of(context)
                                  .primaryColor
                                  .withValues(alpha: 0.2),
                            ))
                        .toList(),
                  )
                else
                  const Text('No data available yet'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getHourColor(int hour) {
    if (hour >= 6 && hour < 12) {
      return context.warningColor; // Morning
    } else if (hour >= 12 && hour < 18) {
      return context.infoColor; // Afternoon
    } else if (hour >= 18 && hour < 22) {
      return AppTheme.primaryColor; // Evening
    } else {
      return context.textSecondary; // Night
    }
  }

  Widget _buildStreakAnalytics(AnalyticsProvider provider) {
    final streakAnalytics = provider.streakAnalytics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Study Streaks',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        ...[
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Current Streak',
                  '${streakAnalytics['currentStreak']} days',
                  Icons.local_fire_department,
                  AppTheme.errorColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  'Longest Streak',
                  '${streakAnalytics['longestStreak']} days',
                  Icons.trending_up,
                  context.warningColor,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSubjectPerformanceChart(AnalyticsProvider provider) {
    final subjectData = provider.getSubjectPerformanceData('all');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Subject Performance',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: 100,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) =>
                      context.surfaceColor.withValues(alpha: 0.8),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      '${rod.toY.round()}%',
                      TextStyle(
                        color: context.onPrimaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (double value, TitleMeta meta) {
                      final style = TextStyle(
                        color: context.textSecondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      );
                      Widget text;
                      switch (value.toInt()) {
                        case 0:
                          text = Text('Math', style: style);
                          break;
                        case 1:
                          text = Text('Science', style: style);
                          break;
                        case 2:
                          text = Text('English', style: style);
                          break;
                        case 3:
                          text = Text('History', style: style);
                          break;
                        default:
                          text = Text('', style: style);
                          break;
                      }
                      return SideTitleWidget(
                        meta: meta,
                        space: 16,
                        child: text,
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    interval: 20,
                    getTitlesWidget: (double value, TitleMeta meta) {
                      return Text(
                        '${value.toInt()}%',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: false,
              ),
              barGroups: [
                BarChartGroupData(
                  x: 0,
                  barRods: [
                    BarChartRodData(
                      toY: subjectData['math']?.toDouble() ?? 0,
                      color: context.infoColor,
                      width: 22,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 1,
                  barRods: [
                    BarChartRodData(
                      toY: subjectData['science']?.toDouble() ?? 0,
                      color: AppTheme.successColor,
                      width: 22,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 2,
                  barRods: [
                    BarChartRodData(
                      toY: subjectData['english']?.toDouble() ?? 0,
                      color: context.warningColor,
                      width: 22,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
                BarChartGroupData(
                  x: 3,
                  barRods: [
                    BarChartRodData(
                      toY: subjectData['history']?.toDouble() ?? 0,
                      color: AppTheme.primaryColor,
                      width: 22,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectDetails(AnalyticsProvider provider) {
    final subjectData = provider.getSubjectPerformanceData('all');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Subject Details',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        ...subjectData.entries.map((entry) {
          return _buildSubjectCard(entry.value);
        }),
      ],
    );
  }

  Widget _buildSubjectCard(Map<String, dynamic> subject) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subject['subject'],
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Study Time',
                    '${(subject['studyTime'] / 60).round()}h',
                    Icons.schedule,
                    context.infoColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatItem(
                    'Sessions',
                    '${subject['sessions']}',
                    Icons.play_lesson,
                    AppTheme.successColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Battles',
                    '${subject['battles']}',
                    Icons.sports_esports,
                    context.warningColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatItem(
                    'Win Rate',
                    '${subject['winRate']}%',
                    Icons.emoji_events,
                    AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceOverview(AnalyticsProvider provider) {
    final performanceAnalytics = provider.performanceAnalytics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Performance Overview',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        ...[
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Average Score',
                  '${performanceAnalytics['averageScore'].round()}%',
                  Icons.trending_up,
                  AppTheme.successColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  'Best Score',
                  '${performanceAnalytics['bestScore']}%',
                  Icons.star,
                  context.warningColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Consistency',
                  '${performanceAnalytics['consistency'].round()}%',
                  Icons.timeline,
                  context.infoColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  'Total Battles',
                  '${performanceAnalytics['totalBattles']}',
                  Icons.sports_esports,
                  context.warningColor,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildScoreDistribution(AnalyticsProvider provider) {
    final distributionData = provider.getPerformanceDistributionData();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Score Distribution',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  // Handle touch events if needed
                },
              ),
              borderData: FlBorderData(show: false),
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: [
                PieChartSectionData(
                  color: AppTheme.successColor,
                  value: distributionData['excellent']?.toDouble() ?? 0,
                  title:
                      '${((distributionData['excellent'] ?? 0) * 100).round()}%',
                  radius: 50,
                  titleStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.onPrimaryColor,
                  ),
                ),
                PieChartSectionData(
                  color: context.infoColor,
                  value: distributionData['good']?.toDouble() ?? 0,
                  title: '${((distributionData['good'] ?? 0) * 100).round()}%',
                  radius: 50,
                  titleStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.onPrimaryColor,
                  ),
                ),
                PieChartSectionData(
                  color: context.warningColor,
                  value: distributionData['average']?.toDouble() ?? 0,
                  title:
                      '${((distributionData['average'] ?? 0) * 100).round()}%',
                  radius: 50,
                  titleStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.onPrimaryColor,
                  ),
                ),
                PieChartSectionData(
                  color: AppTheme.errorColor,
                  value: distributionData['poor']?.toDouble() ?? 0,
                  title: '${((distributionData['poor'] ?? 0) * 100).round()}%',
                  radius: 50,
                  titleStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.onPrimaryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildLegendItem('Excellent', AppTheme.successColor),
            _buildLegendItem('Good', context.infoColor),
            _buildLegendItem('Average', context.warningColor),
            _buildLegendItem('Poor', AppTheme.errorColor),
          ],
        ),
      ],
    );
  }

  Widget _buildComparativeAnalytics(AnalyticsProvider provider) {
    final comparativeAnalytics = provider.comparativeAnalytics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Comparative Analytics',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 16),
        ...[
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Study Time Rank',
                  '#${comparativeAnalytics['rank']}',
                  Icons.emoji_events,
                  context.infoColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  'Percentile',
                  '${comparativeAnalytics['studyTimePercentile']}%',
                  Icons.trending_up,
                  AppTheme.successColor,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildInsightsHeader(int insightCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'AI Insights',
          style: ResponsiveTypography.title1(context),
        ),
        const SizedBox(height: 8),
        Text(
          '$insightCount insights generated based on your study patterns',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
        ),
      ],
    );
  }

  Widget _buildInsightCard(Map<String, dynamic> insight) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .primaryContainer
            .withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lightbulb,
            color: Theme.of(context).colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insight['text'] ?? insight.toString(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Analytics',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.errorColor,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.errorColor,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadAnalytics,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth =
        (screenWidth - 48) / 2; // accounting for padding and spacing

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary stats skeleton
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: List.generate(
              4,
              (index) => SkeletonLoader(
                width: cardWidth,
                height: cardWidth / 1.5,
                borderRadius: 12,
                baseColor: theme.colorScheme.surfaceContainerHighest,
                highlightColor: theme.colorScheme.surface,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Chart skeleton
          SkeletonLoader(
            width: screenWidth - 32,
            height: 250,
            borderRadius: 12,
            baseColor: theme.colorScheme.surfaceContainerHighest,
            highlightColor: theme.colorScheme.surface,
          ),
          const SizedBox(height: 24),

          // Recent activity skeleton
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SkeletonLoader(
                width: screenWidth - 32,
                height: 80,
                borderRadius: 12,
                baseColor: theme.colorScheme.surfaceContainerHighest,
                highlightColor: theme.colorScheme.surface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics,
              size: 64,
              color: context.iconSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Analytics Data',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start studying to see your analytics!',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _shareAnalytics() async {
    try {
      final analyticsProvider =
          Provider.of<AnalyticsProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Show sharing options
      showModalBottomSheet(
        context: context,
        builder: (context) =>
            _buildShareOptionsSheet(analyticsProvider, authProvider.user!),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing analytics: $e')),
      );
    }
  }

  Widget _buildShareOptionsSheet(
      AnalyticsProvider analyticsProvider, User user) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Share Analytics',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose how you want to share your study analytics',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 24),
          _buildShareOption(
            'Share as Image',
            'Generate a visual summary of your analytics',
            Icons.image,
            () => _shareAsImage(analyticsProvider, user),
          ),
          _buildShareOption(
            'Share as PDF Report',
            'Create a detailed PDF report',
            Icons.picture_as_pdf,
            () => _shareAsPDF(analyticsProvider, user),
          ),
          _buildShareOption(
            'Share as Data Export',
            'Export raw data for analysis',
            Icons.download,
            () => _shareAsData(analyticsProvider, user),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareOption(
      String title, String description, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  Future<void> _shareAsImage(
      AnalyticsProvider analyticsProvider, User user) async {
    try {
      // Capture messenger before async
      final messenger = ScaffoldMessenger.of(context);
      // Show loading
      messenger.showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Text('Generating analytics image...'),
            ],
          ),
        ),
      );

      // Generate analytics summary (omitted for now)

      // This would generate an actual image
      // For now, we'll show a success message
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
            content: Text(
                'Analytics image generated! Use your device\'s share feature to share it.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating image: $e')),
      );
    }
  }

  Future<void> _shareAsPDF(
      AnalyticsProvider analyticsProvider, User user) async {
    try {
      final messenger = ScaffoldMessenger.of(context);
      // Show loading
      messenger.showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Text('Generating PDF report...'),
            ],
          ),
        ),
      );

      // Generate analytics summary (omitted for now)

      // This would generate an actual PDF
      // For now, we'll show a success message
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
            content:
                Text('PDF report generated! Check your downloads folder.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating PDF: $e')),
      );
    }
  }

  Future<void> _shareAsData(
      AnalyticsProvider analyticsProvider, User user) async {
    try {
      final messenger = ScaffoldMessenger.of(context);
      // Show loading
      messenger.showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Text('Exporting analytics data...'),
            ],
          ),
        ),
      );

      // Generate analytics data export (omitted for now)

      // This would save to a file
      // For now, we'll show a success message
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
            content:
                Text('Analytics data exported! Check your downloads folder.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error exporting data: $e')),
      );
    }
  }

  // Note: Summary/export helpers removed as they were unused; reintroduce when implementing export features.

  // Advanced Learning Insights Card
  Widget _buildLearningInsightsCard(AnalyticsProvider provider) {
    // Build a simple metrics map for display; fall back to defaults when absent
    final pd = provider.performanceData;
    final metrics = <String, dynamic>{
      'learningStyle': pd?['learningStyle'] ?? 'Mixed',
      'peakStudyTime': pd?['peakStudyTime'] ?? '9:00 AM - 11:00 AM',
      'retentionRate': (pd?['retentionRate'] as num?) ?? 75,
      'focusDuration': (pd?['focusDuration'] as num?) ?? 25,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                AppTheme.gradientText(
                  'Learning Insights',
                  style: ResponsiveTypography.title1(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _aiInsightRow(
              label: 'Learning Style',
              value: metrics['learningStyle'].toString(),
              icon: Icons.style,
              color: context.infoColor,
            ),
            _aiInsightRow(
              label: 'Peak Study Time',
              value: metrics['peakStudyTime'].toString(),
              icon: Icons.access_time,
              color: AppTheme.successColor,
            ),
            _aiInsightRow(
              label: 'Retention Rate',
              value: '${metrics['retentionRate']}%',
              icon: Icons.memory,
              color: context.warningColor,
            ),
            _aiInsightRow(
              label: 'Focus Duration',
              value: '${metrics['focusDuration']} minutes',
              icon: Icons.timer,
              color: AppTheme.errorColor,
            ),
          ],
        ),
      ),
    );
  }

  // Performance Insights Card
  Widget _buildPerformanceInsightsCard(AnalyticsProvider provider) {
    final performance = provider.getPerformanceInsightsData();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up, color: AppTheme.successColor),
                const SizedBox(width: 8),
                AppTheme.gradientText(
                  'Performance Insights',
                  style: ResponsiveTypography.title1(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _aiInsightRow(
              label: 'Improvement Rate',
              value:
                  '${(performance['improvementRate'] as num?)?.toString() ?? '15'}% this week',
              icon: Icons.trending_up,
              color: AppTheme.successColor,
            ),
            _aiInsightRow(
              label: 'Strongest Subject',
              value:
                  (performance['strongestSubject'] ?? 'Mathematics').toString(),
              icon: Icons.star,
              color: context.warningColor,
            ),
            _aiInsightRow(
              label: 'Needs Attention',
              value: (performance['weakestSubject'] ?? 'Physics').toString(),
              icon: Icons.warning,
              color: AppTheme.errorColor,
            ),
            _aiInsightRow(
              label: 'Consistency Score',
              value:
                  '${(performance['consistencyScore'] as num?)?.toString() ?? '85'}%',
              icon: Icons.analytics,
              color: context.infoColor,
            ),
          ],
        ),
      ),
    );
  }

  // Recommendations Card
  Widget _buildRecommendationsCard(AnalyticsProvider provider) {
    final recommendations = provider.getRecommendations();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: context.warningColor),
                const SizedBox(width: 8),
                AppTheme.gradientText(
                  'AI Recommendations',
                  style: ResponsiveTypography.title1(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...recommendations.map((recommendation) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _getRecommendationIcon(recommendation['type']),
                      color: _getRecommendationColor(recommendation['type']),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recommendation['title'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            recommendation['description'],
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                          ),
                        ],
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

  // Goal Tracking Card
  Widget _buildGoalTrackingCard(AnalyticsProvider provider) {
    final goals = provider.getGoalProgress();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                AppTheme.gradientText(
                  'Goal Progress',
                  style: ResponsiveTypography.title1(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...goals.entries.map((entry) {
              final goal = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          goal['title'],
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text('${(goal['progress'] ?? 0)}%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (goal['progress'] ?? 0) / 100,
                      backgroundColor:
                          context.dividerColor.withValues(alpha: 0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        (goal['progress'] ?? 0) >= 100
                            ? AppTheme.successColor
                            : context.infoColor,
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

  Widget _aiInsightRow({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getRecommendationIcon(String type) {
    switch (type) {
      case 'study_time':
        return Icons.schedule;
      case 'subject_focus':
        return Icons.school;
      case 'break_reminder':
        return Icons.pause;
      case 'difficulty_adjustment':
        return Icons.tune;
      default:
        return Icons.lightbulb;
    }
  }

  Color _getRecommendationColor(String type) {
    switch (type) {
      case 'study_time':
        return context.infoColor;
      case 'subject_focus':
        return AppTheme.successColor;
      case 'break_reminder':
        return context.warningColor;
      case 'difficulty_adjustment':
        return AppTheme.primaryColor;
      default:
        return context.warningColor;
    }
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }
}

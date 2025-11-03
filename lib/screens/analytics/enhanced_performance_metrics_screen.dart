import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../services/advanced_analytics_service.dart';
import '../../services/performance_charts_service.dart';

/// Enhanced Performance Metrics Screen
///
/// Comprehensive performance analytics with:
/// - Detailed performance trends over time
/// - Subject-specific breakdowns
/// - Strength and weakness analysis
/// - Progress tracking with charts
/// - Goal achievement metrics
/// - Comparative analytics
class EnhancedPerformanceMetricsScreen extends StatefulWidget {
  const EnhancedPerformanceMetricsScreen({super.key});

  @override
  State<EnhancedPerformanceMetricsScreen> createState() =>
      _EnhancedPerformanceMetricsScreenState();
}

class _EnhancedPerformanceMetricsScreenState
    extends State<EnhancedPerformanceMetricsScreen>
    with SingleTickerProviderStateMixin {
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();
  final PerformanceChartsService _chartsService = PerformanceChartsService();

  late TabController _tabController;
  bool _isLoading = true;
  Map<String, dynamic> _performanceData = {};
  List<FlSpot> _weeklyStudyTimeData = []; // PRODUCTION: Real chart data
  List<FlSpot> _accuracyTrendData = []; // PRODUCTION: Real chart data
  List<FlSpot> _battleWinRateData = []; // PRODUCTION: Real chart data
  List<FlSpot> _sessionFrequencyData = []; // PRODUCTION: Real chart data
  String _selectedPeriod = '7days';
  String _selectedSubject = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadPerformanceData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPerformanceData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      // PRODUCTION: Load both metrics and chart data in parallel
      final results = await Future.wait([
        _analyticsService.getDetailedPerformanceMetrics(userId: userId),
        _chartsService.getWeeklyStudyTime(userId: userId),
        _chartsService.get30DayTrend(metric: 'accuracy', userId: userId),
        _chartsService.getBattleWinRateTrend(days: 30, userId: userId),
        _chartsService.getSessionFrequency(days: 30, userId: userId),
      ]);

      // Apply period-based filtering to the data
      final filteredMetrics = _applyPeriodFilter(
        results[0] as Map<String, dynamic>,
        _selectedPeriod,
      );

      setState(() {
        _performanceData = filteredMetrics;
        _weeklyStudyTimeData = results[1] as List<FlSpot>;
        _accuracyTrendData = results[2] as List<FlSpot>;
        _battleWinRateData = results[3] as List<FlSpot>;
        _sessionFrequencyData = results[4] as List<FlSpot>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading performance data: $e')),
        );
      }
    }
  }

  /// Apply time period filtering to metrics data
  Map<String, dynamic> _applyPeriodFilter(
      Map<String, dynamic> metrics, String period) {
    // If 'all' is selected, return unfiltered data
    if (period == 'all') return metrics;

    // Calculate cutoff date based on period
    final now = DateTime.now();
    DateTime cutoffDate;

    switch (period) {
      case '7days':
        cutoffDate = now.subtract(const Duration(days: 7));
        break;
      case '30days':
        cutoffDate = now.subtract(const Duration(days: 30));
        break;
      case '90days':
        cutoffDate = now.subtract(const Duration(days: 90));
        break;
      default:
        return metrics;
    }

    // Create filtered copy of metrics
    final filtered = Map<String, dynamic>.from(metrics);

    // Filter time-series data if present
    if (filtered.containsKey('performanceTrend') &&
        filtered['performanceTrend'] is List) {
      final trend = filtered['performanceTrend'] as List;
      filtered['performanceTrend'] = trend.where((item) {
        if (item is Map && item.containsKey('date')) {
          final date = DateTime.tryParse(item['date'].toString());
          return date != null && date.isAfter(cutoffDate);
        }
        return true;
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance Metrics'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter by period',
            onSelected: (value) {
              setState(() => _selectedPeriod = value);
              _loadPerformanceData();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: '7days', child: Text('Last 7 days')),
              const PopupMenuItem(value: '30days', child: Text('Last 30 days')),
              const PopupMenuItem(value: '90days', child: Text('Last 90 days')),
              const PopupMenuItem(value: 'all', child: Text('All time')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPerformanceData,
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.trending_up), text: 'Overview'),
            Tab(icon: Icon(Icons.subject), text: 'Subjects'),
            Tab(icon: Icon(Icons.analytics), text: 'Trends'),
            Tab(icon: Icon(Icons.assessment), text: 'Analysis'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPerformanceData,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildSubjectsTab(),
                  _buildTrendsTab(),
                  _buildAnalysisTab(),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewTab() {
    final overallAccuracy = _performanceData['overallAccuracy'] ?? 0.0;
    final totalSessions = _performanceData['totalSessions'] ?? 0;
    final totalBattles = _performanceData['totalBattles'] ?? 0;
    final averageScore = _performanceData['averageScore'] ?? 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Performance Summary
        _buildSectionHeader('Performance Summary'),
        const SizedBox(height: 16),
        _buildPerformanceSummaryCards(
          overallAccuracy,
          totalSessions,
          totalBattles,
          averageScore,
        ),
        const SizedBox(height: 24),

        // Performance Chart
        _buildSectionHeader('Performance Trend'),
        const SizedBox(height: 16),
        _buildPerformanceChart(),
        const SizedBox(height: 24),

        // Quick Stats
        _buildSectionHeader('Quick Stats'),
        const SizedBox(height: 16),
        _buildQuickStatsGrid(),
        const SizedBox(height: 24),

        // Recent Achievements
        _buildSectionHeader('Recent Achievements'),
        const SizedBox(height: 16),
        _buildRecentAchievements(),
      ],
    );
  }

  Widget _buildSubjectsTab() {
    final subjectMetrics =
        _performanceData['subjectMetrics'] as Map<String, dynamic>? ?? {};

    if (subjectMetrics.isEmpty) {
      return _buildEmptyState('No subject data available');
    }

    // Filter by selected subject if not 'all'
    final filteredSubjects = _selectedSubject == 'all'
        ? subjectMetrics
        : {_selectedSubject: subjectMetrics[_selectedSubject] ?? {}};

    // Get all available subjects for filter dropdown
    final availableSubjects = ['all', ...subjectMetrics.keys.toList()];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Subject Filter Dropdown
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.filter_alt_outlined),
                const SizedBox(width: 12),
                const Text('Filter Subject:',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButton<String>(
                    value: _selectedSubject,
                    isExpanded: true,
                    underline: Container(),
                    items: availableSubjects.map((subject) {
                      return DropdownMenuItem<String>(
                        value: subject,
                        child: Text(
                          subject == 'all'
                              ? 'All Subjects'
                              : subject[0].toUpperCase() + subject.substring(1),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedSubject = value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Subject Performance Overview
        _buildSectionHeader('Subject Performance Overview'),
        const SizedBox(height: 16),
        _buildSubjectPerformanceChart(filteredSubjects),
        const SizedBox(height: 24),

        // Subject Details
        _buildSectionHeader('Subject Details'),
        const SizedBox(height: 16),
        ...filteredSubjects.entries.map((entry) {
          return _buildSubjectCard(entry.key, entry.value);
        }).toList(),
      ],
    );
  }

  Widget _buildTrendsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Accuracy Trend
        _buildSectionHeader('Accuracy Trend'),
        const SizedBox(height: 16),
        _buildAccuracyTrendChart(),
        const SizedBox(height: 24),

        // Study Time Trend
        _buildSectionHeader('Study Time Trend'),
        const SizedBox(height: 16),
        _buildStudyTimeTrendChart(),
        const SizedBox(height: 24),

        // Battle Performance Trend
        _buildSectionHeader('Battle Performance'),
        const SizedBox(height: 16),
        _buildBattlePerformanceChart(),
        const SizedBox(height: 24),

        // Session Frequency
        _buildSectionHeader('Session Frequency'),
        const SizedBox(height: 16),
        _buildSessionFrequencyChart(),
      ],
    );
  }

  Widget _buildAnalysisTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Strengths
        _buildSectionHeader('Your Strengths'),
        const SizedBox(height: 16),
        _buildStrengthsAnalysis(),
        const SizedBox(height: 24),

        // Weaknesses
        _buildSectionHeader('Areas for Improvement'),
        const SizedBox(height: 16),
        _buildWeaknessesAnalysis(),
        const SizedBox(height: 24),

        // Learning Efficiency
        _buildSectionHeader('Learning Efficiency'),
        const SizedBox(height: 16),
        _buildLearningEfficiencyCard(),
        const SizedBox(height: 24),

        // Recommendations
        _buildSectionHeader('Personalized Recommendations'),
        const SizedBox(height: 16),
        _buildRecommendationsCard(),
        const SizedBox(height: 24),

        // Integration: Get Personalized Study Suggestions
        _buildGetSuggestionsButton(),
      ],
    );
  }

  Widget _buildGetSuggestionsButton() {
    return Card(
      elevation: 4,
      color: Colors.amber.shade50,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pushNamed('/ai/study-suggestions');
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.tips_and_updates,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Get Study Suggestions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Based on your performance, get AI-powered study recommendations',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.amber,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildPerformanceSummaryCards(
    double accuracy,
    int sessions,
    int battles,
    double avgScore,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            'Accuracy',
            '${(accuracy * 100).toStringAsFixed(1)}%',
            Icons.check_circle,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            'Sessions',
            sessions.toString(),
            Icons.school,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            'Battles',
            battles.toString(),
            Icons.emoji_events,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            'Avg Score',
            avgScore.toStringAsFixed(1),
            Icons.stars,
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceChart() {
    // PRODUCTION: Use real weekly study time data from PerformanceChartsService
    final spots = _weeklyStudyTimeData.isNotEmpty
        ? _weeklyStudyTimeData
        : List.generate(7, (index) => FlSpot(index.toDouble(), 0.0));

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 20,
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: Colors.grey.shade200,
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
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final days = [
                        'Mon',
                        'Tue',
                        'Wed',
                        'Thu',
                        'Fri',
                        'Sat',
                        'Sun'
                      ];
                      if (value.toInt() >= 0 && value.toInt() < days.length) {
                        return Text(
                          days[value.toInt()],
                          style: const TextStyle(fontSize: 10),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              minY: 0,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Theme.of(context).colorScheme.primary,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStatsGrid() {
    final topicMetrics =
        _performanceData['topicMetrics'] as Map<String, dynamic>? ?? {};
    final totalTopics = topicMetrics.length;
    final masteredTopics = topicMetrics.values
        .where((topic) => (topic['accuracy'] ?? 0.0) >= 0.9)
        .length;
    final studyTime = _performanceData['totalStudyTime'] ?? 0;
    final consistency = _performanceData['consistency'] ?? 0.0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Topics',
                totalTopics.toString(),
                Icons.topic,
                Colors.indigo,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Mastered',
                masteredTopics.toString(),
                Icons.emoji_events,
                Colors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Study Time',
                '${studyTime}h',
                Icons.schedule,
                Colors.teal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Consistency',
                '${(consistency * 100).toStringAsFixed(0)}%',
                Icons.trending_up,
                Colors.green,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAchievements() {
    final achievements = [
      {
        'title': '7-Day Streak',
        'icon': Icons.local_fire_department,
        'color': Colors.orange
      },
      {
        'title': 'Quick Learner',
        'icon': Icons.flash_on,
        'color': Colors.yellow
      },
      {'title': 'Perfect Score', 'icon': Icons.stars, 'color': Colors.amber},
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: achievements.map((achievement) {
            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (achievement['color'] as Color).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  achievement['icon'] as IconData,
                  color: achievement['color'] as Color,
                ),
              ),
              title: Text(achievement['title'] as String),
              trailing: const Icon(Icons.chevron_right),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSubjectPerformanceChart(Map<String, dynamic> subjectMetrics) {
    final subjects = subjectMetrics.keys.toList();
    final barGroups = subjects.asMap().entries.map((entry) {
      final index = entry.key;
      final subject = entry.value;
      final data = subjectMetrics[subject] as Map<String, dynamic>;
      final accuracy = (data['accuracy'] ?? 0.0) * 100;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: accuracy,
            color: _getColorForAccuracy(accuracy / 100),
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 250,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: 100,
              barGroups: barGroups,
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toInt()}%',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      if (value.toInt() >= 0 &&
                          value.toInt() < subjects.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            subjects[value.toInt()],
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 20,
              ),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectCard(String subject, dynamic data) {
    final subjectData = data as Map<String, dynamic>;
    final accuracy = (subjectData['accuracy'] ?? 0.0) * 100;
    final sessions = subjectData['sessions'] ?? 0;
    final studyTime = subjectData['studyTime'] ?? 0;
    final isWeakArea = subjectData['isWeakArea'] ?? false;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    subject,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isWeakArea)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Needs Focus',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Progress Bar
            LinearProgressIndicator(
              value: accuracy / 100,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getColorForAccuracy(accuracy / 100),
              ),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${accuracy.toStringAsFixed(1)}% Accuracy',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _getColorForAccuracy(accuracy / 100),
                  ),
                ),
                Text(
                  '$sessions sessions • ${studyTime}h',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccuracyTrendChart() {
    // PRODUCTION: Use real 30-day accuracy trend data
    final spots = _accuracyTrendData.isNotEmpty
        ? _accuracyTrendData
        : List.generate(7, (index) => FlSpot(index.toDouble(), 0.0));

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toInt()}%',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: spots.length > 10 ? 5 : 1,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        'D${value.toInt() + 1}',
                        style: const TextStyle(fontSize: 9),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              minY: 0,
              maxY: 100,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.blue,
                  barWidth: 2,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.blue.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStudyTimeTrendChart() {
    // Mock weekly study time data
    final barGroups = List.generate(7, (index) {
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: 30 + (index * 10) + ((index % 2) * 15).toDouble(),
            color: Colors.teal,
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              barGroups: barGroups,
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toInt()}m',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final days = [
                        'Mon',
                        'Tue',
                        'Wed',
                        'Thu',
                        'Fri',
                        'Sat',
                        'Sun'
                      ];
                      if (value.toInt() >= 0 && value.toInt() < days.length) {
                        return Text(
                          days[value.toInt()],
                          style: const TextStyle(fontSize: 10),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
              ),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBattlePerformanceChart() {
    // PRODUCTION: Use real battle win rate data
    final spots = _battleWinRateData.isNotEmpty
        ? _battleWinRateData
        : List.generate(7, (index) => FlSpot(index.toDouble(), 0.0));

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toInt()}%',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        'D${value.toInt() + 1}',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              minY: 0,
              maxY: 100,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.orange,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.orange.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionFrequencyChart() {
    // PRODUCTION: Use real session frequency data
    final barGroups = _sessionFrequencyData.isEmpty
        ? List.generate(
            7,
            (index) => BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: 0,
                  color: Colors.indigo,
                  width: 20,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            ),
          )
        : _sessionFrequencyData
            .map((spot) => BarChartGroupData(
                  x: spot.x.toInt(),
                  barRods: [
                    BarChartRodData(
                      toY: spot.y,
                      color: Colors.indigo,
                      width: 20,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                ))
            .toList();

    // Calculate max Y for dynamic scaling
    final maxY = _sessionFrequencyData.isEmpty
        ? 5.0
        : _sessionFrequencyData
                .map((s) => s.y)
                .reduce((a, b) => a > b ? a : b) +
            1;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              barGroups: barGroups,
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        value.toInt().toString(),
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      if (_sessionFrequencyData.length <= 7) {
                        // Show day names for weekly view
                        final days = [
                          'Mon',
                          'Tue',
                          'Wed',
                          'Thu',
                          'Fri',
                          'Sat',
                          'Sun'
                        ];
                        if (value.toInt() >= 0 && value.toInt() < days.length) {
                          return Text(
                            days[value.toInt()],
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                      } else {
                        // Show day numbers for longer periods
                        return Text(
                          'D${value.toInt() + 1}',
                          style: const TextStyle(fontSize: 9),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
              ),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStrengthsAnalysis() {
    final topicMetrics =
        _performanceData['topicMetrics'] as Map<String, dynamic>? ?? {};

    final strengths = topicMetrics.entries
        .where((entry) {
          final data = entry.value as Map<String, dynamic>;
          return (data['accuracy'] ?? 0.0) >= 0.8;
        })
        .take(5)
        .toList();

    if (strengths.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'Keep studying to identify your strengths!',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: strengths.map((entry) {
            final topic = entry.key;
            final data = entry.value as Map<String, dynamic>;
            final accuracy = (data['accuracy'] ?? 0.0) * 100;

            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emoji_events, color: Colors.green),
              ),
              title: Text(topic),
              trailing: Text(
                '${accuracy.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildWeaknessesAnalysis() {
    final topicMetrics =
        _performanceData['topicMetrics'] as Map<String, dynamic>? ?? {};

    final weaknesses = topicMetrics.entries
        .where((entry) {
          final data = entry.value as Map<String, dynamic>;
          return (data['accuracy'] ?? 0.0) < 0.7;
        })
        .take(5)
        .toList();

    if (weaknesses.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  'No weak areas identified!',
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: weaknesses.map((entry) {
            final topic = entry.key;
            final data = entry.value as Map<String, dynamic>;
            final accuracy = (data['accuracy'] ?? 0.0) * 100;

            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber, color: Colors.orange),
              ),
              title: Text(topic),
              subtitle: const Text('Needs more practice'),
              trailing: Text(
                '${accuracy.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildLearningEfficiencyCard() {
    final efficiency = _performanceData['learningEfficiency'] ?? 0.75;
    final efficiencyPercentage = (efficiency * 100).toStringAsFixed(1);
    final color = efficiency >= 0.8
        ? Colors.green
        : efficiency >= 0.6
            ? Colors.orange
            : Colors.red;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Overall Efficiency',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$efficiencyPercentage%',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: efficiency,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 12,
            ),
            const SizedBox(height: 16),
            Text(
              _getEfficiencyMessage(efficiency),
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    final recommendations = [
      {
        'icon': Icons.schedule,
        'title': 'Study More Consistently',
        'description': 'Try to study at the same time each day',
      },
      {
        'icon': Icons.trending_up,
        'title': 'Focus on Weak Areas',
        'description': 'Spend extra time on topics below 70% accuracy',
      },
      {
        'icon': Icons.group,
        'title': 'Join Study Battles',
        'description': 'Competitive learning can boost retention',
      },
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: recommendations.map((rec) {
            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  rec['icon'] as IconData,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(rec['title'] as String),
              subtitle: Text(rec['description'] as String),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Color _getColorForAccuracy(double accuracy) {
    if (accuracy >= 0.9) return Colors.green;
    if (accuracy >= 0.8) return Colors.lightGreen;
    if (accuracy >= 0.7) return Colors.orange;
    return Colors.red;
  }

  String _getEfficiencyMessage(double efficiency) {
    if (efficiency >= 0.8) {
      return 'Excellent! Your learning efficiency is outstanding.';
    } else if (efficiency >= 0.6) {
      return 'Good progress! Focus on consistency to improve further.';
    } else {
      return 'You can improve! Try adjusting your study schedule and techniques.';
    }
  }
}

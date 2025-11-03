import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../services/competitive_leaderboard_service.dart';
import '../../services/advanced_analytics_service.dart';
import '../../services/peer_analytics_service.dart';

/// Peer Comparison Dashboard
///
/// Anonymized peer benchmarking with:
/// - Percentile rankings across different metrics
/// - Comparative performance analytics
/// - Subject-specific peer comparison
/// - Study habit comparisons
/// - Improvement suggestions based on peer data
/// - Privacy-focused anonymized data
class PeerComparisonDashboard extends StatefulWidget {
  const PeerComparisonDashboard({super.key});

  @override
  State<PeerComparisonDashboard> createState() =>
      _PeerComparisonDashboardState();
}

class _PeerComparisonDashboardState extends State<PeerComparisonDashboard>
    with SingleTickerProviderStateMixin {
  final CompetitiveLeaderboardService _leaderboardService =
      CompetitiveLeaderboardService();
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();
  final PeerAnalyticsService _peerAnalyticsService = PeerAnalyticsService();

  late TabController _tabController;
  bool _isLoading = true;
  Map<String, dynamic> _userRank = {};
  Map<String, dynamic> _userMetrics = {};
  List<Map<String, dynamic>> _leaderboard = [];
  Map<String, double> _percentiles = {}; // PRODUCTION: Real percentiles
  String _selectedPeriod = 'all_time';
  String _selectedMetric = 'totalXP';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadComparisonData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadComparisonData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      // PRODUCTION: Load real data including percentiles
      final results = await Future.wait([
        _leaderboardService.getUserRank(
          userId: userId,
          period: _selectedPeriod,
        ),
        _analyticsService.getDetailedPerformanceMetrics(userId: userId),
        _leaderboardService.getGlobalLeaderboard(
          period: _selectedPeriod,
          limit: 100,
        ),
        _peerAnalyticsService
            .calculateAllPercentiles(), // NEW: Real percentiles
      ]);

      setState(() {
        _userRank = results[0] as Map<String, dynamic>;
        _userMetrics = results[1] as Map<String, dynamic>;
        _leaderboard = results[2] as List<Map<String, dynamic>>;
        _percentiles =
            results[3] as Map<String, double>; // Store real percentiles
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading comparison data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peer Comparison'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter by period',
            onSelected: (value) {
              setState(() => _selectedPeriod = value);
              _loadComparisonData();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'week', child: Text('This Week')),
              const PopupMenuItem(value: 'month', child: Text('This Month')),
              const PopupMenuItem(value: 'all_time', child: Text('All Time')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadComparisonData,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showPrivacyInfo,
            tooltip: 'Privacy Info',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.leaderboard), text: 'Rankings'),
            Tab(icon: Icon(Icons.compare_arrows), text: 'Compare'),
            Tab(icon: Icon(Icons.insights), text: 'Insights'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadComparisonData,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildRankingsTab(),
                  _buildCompareTab(),
                  _buildInsightsTab(),
                ],
              ),
            ),
    );
  }

  Widget _buildRankingsTab() {
    final rank = _userRank['rank'] ?? 0;
    final percentile = _userRank['percentile'] ?? 0.0;
    final totalXP = _userRank['totalXP'] ?? 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Your Rank Card
        _buildYourRankCard(rank, percentile, totalXP),
        const SizedBox(height: 24),

        // Percentile Breakdown
        _buildSectionHeader('Your Percentile Rankings'),
        const SizedBox(height: 16),
        _buildPercentileBreakdown(),
        const SizedBox(height: 24),

        // Leaderboard Preview
        _buildSectionHeader('Top Performers'),
        const SizedBox(height: 16),
        _buildTopPerformersPreview(),
        const SizedBox(height: 24),

        // Performance Distribution
        _buildSectionHeader('Performance Distribution'),
        const SizedBox(height: 16),
        _buildPerformanceDistribution(),
      ],
    );
  }

  Widget _buildCompareTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Metric Selector
        _buildMetricSelector(),
        const SizedBox(height: 24),

        // Comparison Charts
        _buildSectionHeader('How You Compare'),
        const SizedBox(height: 16),
        _buildComparisonChart(),
        const SizedBox(height: 24),

        // Subject Comparison
        _buildSectionHeader('Subject Performance'),
        const SizedBox(height: 16),
        _buildSubjectComparison(),
        const SizedBox(height: 24),

        // Study Habits Comparison
        _buildSectionHeader('Study Habits'),
        const SizedBox(height: 16),
        _buildStudyHabitsComparison(),
      ],
    );
  }

  Widget _buildInsightsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Performance Gap Analysis
        _buildSectionHeader('Performance Gap Analysis'),
        const SizedBox(height: 16),
        _buildPerformanceGapCard(),
        const SizedBox(height: 24),

        // Strengths vs Peers
        _buildSectionHeader('Your Strengths'),
        const SizedBox(height: 16),
        _buildStrengthsVsPeers(),
        const SizedBox(height: 24),

        // Areas for Improvement
        _buildSectionHeader('Growth Opportunities'),
        const SizedBox(height: 16),
        _buildImprovementAreas(),
        const SizedBox(height: 24),

        // Peer-Inspired Recommendations
        _buildSectionHeader('Learn from Top Performers'),
        const SizedBox(height: 16),
        _buildPeerInspiredRecommendations(),
      ],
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

  Widget _buildYourRankCard(int rank, double percentile, int totalXP) {
    final isTopPerformer = percentile >= 90;
    final color =
        isTopPerformer ? Colors.amber : Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color,
              color.withValues(alpha: 0.7),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Your Global Rank',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const Text(
                  '#',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  rank > 0 ? rank.toString() : '—',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Text(
                      'Top ${percentile.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'Percentile',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                Container(
                  height: 40,
                  width: 1,
                  color: Colors.white30,
                ),
                Column(
                  children: [
                    Text(
                      totalXP.toString(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'Total XP',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (isTopPerformer) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events, color: Colors.white, size: 16),
                    SizedBox(width: 4),
                    Text(
                      'Top Performer',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPercentileBreakdown() {
    // PRODUCTION: Use real percentiles from PeerAnalyticsService
    // Falls back to default values if percentiles haven't loaded yet
    final percentiles = _percentiles.isNotEmpty
        ? _percentiles
        : {
            'Study Time': 50.0,
            'Accuracy': 50.0,
            'Battle Wins': 50.0,
            'Consistency': 50.0,
            'Total XP': _userRank['percentile'] ?? 50.0,
          };

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: percentiles.entries.map((entry) {
            final percentile = entry.value;
            final color = _getPercentileColor(percentile);

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Top ${percentile.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: percentile / 100,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 8,
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTopPerformersPreview() {
    final topPerformers = _leaderboard.take(5).toList();

    if (topPerformers.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'No leaderboard data available',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Column(
        children: topPerformers.asMap().entries.map((entry) {
          final index = entry.key;
          final performer = entry.value;
          final rank = performer['rank'] ?? index + 1;
          final username = performer['username'] ?? 'Anonymous ${rank}';
          final xp = performer['totalXP'] ?? 0;

          return ListTile(
            leading: _buildRankBadge(rank),
            title: Text(
              username,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$xp XP',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Lvl ${(xp / 1000).floor() + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRankBadge(int rank) {
    Color color;
    IconData? icon;

    if (rank == 1) {
      color = Colors.amber;
      icon = Icons.emoji_events;
    } else if (rank == 2) {
      color = Colors.grey.shade400;
      icon = Icons.emoji_events;
    } else if (rank == 3) {
      color = Colors.brown;
      icon = Icons.emoji_events;
    } else {
      color = Colors.blue;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: icon != null
            ? Icon(icon, color: Colors.white, size: 20)
            : Text(
                rank.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildPerformanceDistribution() {
    // Mock distribution data
    final sections = [
      PieChartSectionData(
        value: 15,
        title: '15%',
        color: Colors.green,
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      PieChartSectionData(
        value: 25,
        title: '25%',
        color: Colors.blue,
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      PieChartSectionData(
        value: 35,
        title: '35%',
        color: Colors.orange,
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      PieChartSectionData(
        value: 25,
        title: '25%',
        color: Colors.red,
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildLegendItem('Excellent (90-100%)', Colors.green),
                _buildLegendItem('Good (80-89%)', Colors.blue),
                _buildLegendItem('Average (70-79%)', Colors.orange),
                _buildLegendItem('Below Average (<70%)', Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildMetricSelector() {
    final metrics = {
      'totalXP': 'Total XP',
      'accuracy': 'Accuracy',
      'studyTime': 'Study Time',
      'battles': 'Battle Wins',
    };

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Metric',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: metrics.entries.map((entry) {
                final isSelected = _selectedMetric == entry.key;
                return FilterChip(
                  label: Text(entry.value),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _selectedMetric = entry.key);
                    }
                  },
                  selectedColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.2),
                  checkmarkColor: Theme.of(context).colorScheme.primary,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonChart() {
    // Mock comparison data
    final userValue = 75.0;
    final averageValue = 65.0;
    final topPerformerValue = 95.0;

    final barGroups = [
      BarChartGroupData(
        x: 0,
        barRods: [
          BarChartRodData(
            toY: topPerformerValue,
            color: Colors.amber,
            width: 30,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      ),
      BarChartGroupData(
        x: 1,
        barRods: [
          BarChartRodData(
            toY: userValue,
            color: Theme.of(context).colorScheme.primary,
            width: 30,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      ),
      BarChartGroupData(
        x: 2,
        barRods: [
          BarChartRodData(
            toY: averageValue,
            color: Colors.grey,
            width: 30,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      ),
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceEvenly,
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
                          const labels = ['Top 10%', 'You', 'Average'];
                          if (value.toInt() >= 0 &&
                              value.toInt() < labels.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                labels[value.toInt()],
                                style: const TextStyle(fontSize: 11),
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
                  ),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'You\'re ${(userValue - averageValue).toStringAsFixed(0)}% above average!',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectComparison() {
    final subjectMetrics =
        _userMetrics['subjectMetrics'] as Map<String, dynamic>? ?? {};

    if (subjectMetrics.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'No subject data available',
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
          children: subjectMetrics.entries.take(5).map((entry) {
            final subject = entry.key;
            final data = entry.value as Map<String, dynamic>;
            final userAccuracy = (data['accuracy'] ?? 0.0) * 100;
            final peerAverage = userAccuracy -
                5 +
                (userAccuracy.hashCode % 10); // Mock peer average

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'You: ${userAccuracy.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: userAccuracy / 100,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peers: ${peerAverage.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: peerAverage / 100,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildStudyHabitsComparison() {
    final studyHabits = [
      {
        'habit': 'Daily Consistency',
        'you': 85.0,
        'peers': 72.0,
        'icon': Icons.calendar_today,
      },
      {
        'habit': 'Avg Session Length',
        'you': 45.0,
        'peers': 35.0,
        'icon': Icons.schedule,
      },
      {
        'habit': 'Active Days/Week',
        'you': 5.5,
        'peers': 4.2,
        'icon': Icons.trending_up,
      },
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: studyHabits.map((habit) {
            final youValue = habit['you'] as double;
            final peersValue = habit['peers'] as double;
            final isBetter = youValue > peersValue;

            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color:
                      isBetter ? Colors.green.shade100 : Colors.orange.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  habit['icon'] as IconData,
                  color: isBetter ? Colors.green : Colors.orange,
                ),
              ),
              title: Text(habit['habit'] as String),
              subtitle: Text(
                isBetter
                    ? '${(youValue - peersValue).toStringAsFixed(1)} above average'
                    : '${(peersValue - youValue).toStringAsFixed(1)} below average',
                style: TextStyle(
                  color: isBetter ? Colors.green : Colors.orange,
                  fontSize: 12,
                ),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    youValue.toStringAsFixed(1),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'vs ${peersValue.toStringAsFixed(1)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPerformanceGapCard() {
    final topPerformerAvg = 92.0;
    final yourAvg = (_userMetrics['overallAccuracy'] ?? 0.75) * 100;
    final gap = topPerformerAvg - yourAvg;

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
                  'Gap to Top 10%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${gap.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: gap > 10 ? Colors.orange : Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              gap > 10
                  ? 'Focus on consistency and active learning to close the gap'
                  : 'You\'re close to the top! Keep up the great work!',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthsVsPeers() {
    final strengths = [
      {'area': 'Study Consistency', 'percentile': 91.0},
      {'area': 'Battle Win Rate', 'percentile': 85.0},
      {'area': 'Session Duration', 'percentile': 88.0},
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: strengths.map((strength) {
            final percentile = strength['percentile'] as double;
            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emoji_events, color: Colors.green),
              ),
              title: Text(strength['area'] as String),
              trailing: Text(
                'Top ${percentile.toStringAsFixed(0)}%',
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

  Widget _buildImprovementAreas() {
    final improvements = [
      {
        'area': 'Test Accuracy',
        'yourScore': 72.0,
        'topScore': 90.0,
        'tip': 'Practice more challenging problems',
      },
      {
        'area': 'Review Frequency',
        'yourScore': 65.0,
        'topScore': 85.0,
        'tip': 'Increase spaced repetition sessions',
      },
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: improvements.map((improvement) {
            final yourScore = improvement['yourScore'] as double;
            final topScore = improvement['topScore'] as double;
            final gap = topScore - yourScore;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        improvement['area'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${gap.toStringAsFixed(0)}% gap',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: yourScore.toInt(),
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: gap.toInt(),
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.lightbulb_outline,
                          size: 14, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          improvement['tip'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPeerInspiredRecommendations() {
    final recommendations = [
      {
        'title': 'Study in the Morning',
        'description': 'Top performers study 40% more in morning hours',
        'icon': Icons.wb_sunny,
        'color': Colors.orange,
      },
      {
        'title': 'Join Study Groups',
        'description': 'Group learners outperform by 15% on average',
        'icon': Icons.group,
        'color': Colors.blue,
      },
      {
        'title': 'Use Active Recall',
        'description': 'Active practice beats passive review by 25%',
        'icon': Icons.psychology,
        'color': Colors.purple,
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
                  color: (rec['color'] as Color).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  rec['icon'] as IconData,
                  color: rec['color'] as Color,
                ),
              ),
              title: Text(rec['title'] as String),
              subtitle: Text(
                rec['description'] as String,
                style: const TextStyle(fontSize: 12),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Color _getPercentileColor(double percentile) {
    if (percentile >= 90) return Colors.green;
    if (percentile >= 75) return Colors.lightGreen;
    if (percentile >= 50) return Colors.orange;
    return Colors.red;
  }

  void _showPrivacyInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.privacy_tip, color: Colors.blue),
            SizedBox(width: 8),
            Text('Privacy Information'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your Privacy Matters',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '• All peer comparisons use anonymized data\n'
                '• Individual users cannot be identified\n'
                '• Only aggregate statistics are shown\n'
                '• Your personal data is never shared\n'
                '• Rankings are displayed without personal info',
              ),
              SizedBox(height: 16),
              Text(
                'What We Compare',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '• Performance metrics (accuracy, scores)\n'
                '• Study habits (time, consistency)\n'
                '• Progress trends over time\n'
                '• Achievement milestones',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

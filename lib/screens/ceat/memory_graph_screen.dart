import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/ceat/memory_graph_service.dart';
import '../../models/ceat/memory_node.dart';
import '../../providers/user_provider.dart';
import '../../widgets/ui/skeleton_loaders.dart';
import '../../utils/animation_utils.dart';

/// Memory Graph Screen
/// Visualizes memory retention using spaced repetition data
/// Implements CEAT (Cognitive, Emotional, Adaptive, Teaching) memory component
class MemoryGraphScreen extends StatefulWidget {
  const MemoryGraphScreen({Key? key}) : super(key: key);

  @override
  State<MemoryGraphScreen> createState() => _MemoryGraphScreenState();
}

class _MemoryGraphScreenState extends State<MemoryGraphScreen>
    with SingleTickerProviderStateMixin {
  late final MemoryGraphService _memoryService;
  late TabController _tabController;

  bool isLoading = false;
  bool isRefreshing = false;
  MemoryStats? memoryStats;
  List<ReviewConcept> dueForReview = [];
  String selectedSubject = 'all';
  List<String> subjects = ['all'];

  @override
  void initState() {
    super.initState();
    _memoryService = MemoryGraphService();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      final stats = await _memoryService.getMemoryStats(userId);
      final due = await _memoryService.getConceptsDueForReview(userId);

      // Extract unique subjects from due concepts
      final subjectSet = <String>{'all'};
      for (final concept in due) {
        if (concept.subject != null && concept.subject!.isNotEmpty) {
          subjectSet.add(concept.subject!);
        }
      }

      if (mounted) {
        setState(() {
          memoryStats = stats;
          dueForReview = due;
          subjects = subjectSet.toList();
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() => isRefreshing = true);
    await _loadData();
    setState(() => isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory Graph'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.schedule), text: 'Due Review'),
            Tab(icon: Icon(Icons.auto_graph), text: 'Analytics'),
          ],
        ),
        actions: [
          IconButton(
            icon: isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed: isRefreshing ? null : _refreshData,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: isLoading
          ? _buildLoadingState()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(primaryColor),
                _buildDueReviewTab(primaryColor),
                _buildAnalyticsTab(primaryColor),
              ],
            ),
      floatingActionButton: dueForReview.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _startReviewSession,
              icon: const Icon(Icons.play_arrow),
              label: Text('Review ${dueForReview.length} Cards'),
              backgroundColor: primaryColor,
            )
          : null,
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SkeletonCard(height: 200),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: SkeletonCard(height: 100)),
              const SizedBox(width: 12),
              Expanded(child: SkeletonCard(height: 100)),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SkeletonListItem(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CEAT Info Card
            FadeInWidget(
              duration: FlaireDurations.medium,
              child: _buildCEATInfoCard(primaryColor),
            ),
            const SizedBox(height: 24),

            // Memory Stats Overview
            _buildMemoryStatsCard(primaryColor),
            const SizedBox(height: 24),

            // Mastery Distribution Chart
            _buildMasteryDistributionChart(primaryColor),
            const SizedBox(height: 24),

            // Quick Actions
            _buildQuickActions(primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildCEATInfoCard(Color primaryColor) {
    return Card(
      color: primaryColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  const Icon(Icons.psychology, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CEAT Memory System',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Spaced repetition optimized for your learning patterns',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemoryStatsCard(Color primaryColor) {
    final stats = memoryStats ?? MemoryStats.empty();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Memory Statistics',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SlideInWidget(
                delay: const Duration(milliseconds: 100),
                direction: SlideDirection.bottom,
                child: _buildStatCard(
                  'Total Concepts',
                  stats.totalConcepts.toString(),
                  Icons.lightbulb,
                  Colors.blue,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SlideInWidget(
                delay: const Duration(milliseconds: 200),
                direction: SlideDirection.bottom,
                child: _buildStatCard(
                  'Mastered',
                  stats.masteredConcepts.toString(),
                  Icons.star,
                  Colors.green,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SlideInWidget(
                delay: const Duration(milliseconds: 300),
                direction: SlideDirection.bottom,
                child: _buildStatCard(
                  'Weak Areas',
                  stats.weakConcepts.toString(),
                  Icons.warning,
                  Colors.orange,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SlideInWidget(
                delay: const Duration(milliseconds: 400),
                direction: SlideDirection.bottom,
                child: _buildStatCard(
                  'Due Today',
                  stats.dueForReview.toString(),
                  Icons.schedule,
                  Colors.red,
                ),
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasteryDistributionChart(Color primaryColor) {
    final stats = memoryStats ?? MemoryStats.empty();
    final total = stats.totalConcepts;

    if (total == 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.psychology, size: 48, color: Colors.grey[400]),
                const SizedBox(height: 12),
                Text(
                  'No concepts tracked yet',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Text(
                  'Start studying to build your memory graph!',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mastery Distribution',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 50,
                  sections: [
                    PieChartSectionData(
                      value: stats.masteredConcepts.toDouble(),
                      title: '${stats.masteryPercentage.toStringAsFixed(0)}%',
                      color: Colors.green,
                      radius: 50,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    PieChartSectionData(
                      value:
                          (total - stats.masteredConcepts - stats.weakConcepts)
                              .toDouble(),
                      title: 'Learning',
                      color: Colors.blue,
                      radius: 50,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    PieChartSectionData(
                      value: stats.weakConcepts.toDouble(),
                      title: '${stats.weakPercentage.toStringAsFixed(0)}%',
                      color: Colors.orange,
                      radius: 50,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildLegendItem('Mastered', Colors.green),
                _buildLegendItem('Learning', Colors.blue),
                _buildLegendItem('Needs Work', Colors.orange),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildQuickActions(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                'Start Review',
                'Review due concepts',
                Icons.school,
                primaryColor,
                _startReviewSession,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                'Focus Practice',
                'Work on weak areas',
                Icons.fitness_center,
                Colors.orange,
                _startFocusPractice,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDueReviewTab(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subject Filter
            _buildSubjectFilter(primaryColor),
            const SizedBox(height: 16),

            // Due Count Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Due for Review',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${_getFilteredDue().length} concepts',
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Due Concepts List
            if (_getFilteredDue().isEmpty)
              _buildNoReviewsDue()
            else
              ..._getFilteredDue().asMap().entries.map((entry) {
                return SlideInWidget(
                  delay: Duration(milliseconds: entry.key * 50),
                  direction: SlideDirection.left,
                  child: _buildConceptCard(entry.value, primaryColor),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectFilter(Color primaryColor) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          final subject = subjects[index];
          final isSelected = selectedSubject == subject;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(subject == 'all' ? 'All Subjects' : subject),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => selectedSubject = subject);
              },
              selectedColor: primaryColor.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                color: isSelected ? primaryColor : null,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  List<ReviewConcept> _getFilteredDue() {
    if (selectedSubject == 'all') return dueForReview;
    return dueForReview.where((c) => c.subject == selectedSubject).toList();
  }

  Widget _buildConceptCard(ReviewConcept concept, Color primaryColor) {
    final masteryColor = _getMasteryColor(concept.currentMastery);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: masteryColor.withValues(alpha: 0.2),
          child: Text(
            '${(concept.currentMastery * 100).toInt()}%',
            style: TextStyle(
              color: masteryColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          concept.conceptName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (concept.subject != null)
              Text(
                concept.subject!,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.repeat, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  '${concept.exposureCount} reviews',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                const SizedBox(width: 12),
                Icon(Icons.schedule, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  _formatLastReview(concept.lastReview),
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ],
        ),
        trailing: _buildPriorityIndicator(concept.priority),
        onTap: () => _reviewConcept(concept),
      ),
    );
  }

  Widget _buildPriorityIndicator(double priority) {
    Color color;
    String label;

    if (priority >= 2) {
      color = Colors.red;
      label = 'Urgent';
    } else if (priority >= 1) {
      color = Colors.orange;
      label = 'High';
    } else {
      color = Colors.blue;
      label = 'Normal';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildNoReviewsDue() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.check_circle, size: 64, color: Colors.green[300]),
            const SizedBox(height: 16),
            Text(
              'All Caught Up!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No concepts due for review right now.',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Average Mastery
            _buildAverageMasteryCard(primaryColor),
            const SizedBox(height: 24),

            // Retention Curve Visualization
            _buildRetentionCurveCard(primaryColor),
            const SizedBox(height: 24),

            // Learning Velocity
            _buildLearningVelocityCard(primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildAverageMasteryCard(Color primaryColor) {
    final stats = memoryStats ?? MemoryStats.empty();
    final masteryPercent = stats.averageMastery * 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Average Mastery',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: stats.averageMastery,
                    minHeight: 12,
                    borderRadius: BorderRadius.circular(6),
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation(
                      _getMasteryColor(stats.averageMastery),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '${masteryPercent.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _getMasteryColor(stats.averageMastery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _getMasteryDescription(stats.averageMastery),
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRetentionCurveCard(Color primaryColor) {
    // Simulated Ebbinghaus forgetting curve data
    final dataPoints = [
      FlSpot(0, 100),
      FlSpot(1, 60),
      FlSpot(2, 45),
      FlSpot(4, 35),
      FlSpot(7, 25),
      FlSpot(14, 20),
      FlSpot(30, 15),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Retention Curve',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Ebbinghaus forgetting curve - Review before memory fades!',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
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
                            '${value.toInt()}d',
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
                  minX: 0,
                  maxX: 30,
                  minY: 0,
                  maxY: 100,
                  lineBarsData: [
                    LineChartBarData(
                      spots: dataPoints,
                      isCurved: true,
                      color: Colors.red,
                      barWidth: 3,
                      dotData: FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.red.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningVelocityCard(Color primaryColor) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Learning Insights',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInsightRow(
              Icons.speed,
              'Learning Velocity',
              '3.2 concepts/day',
              Colors.blue,
            ),
            const Divider(),
            _buildInsightRow(
              Icons.trending_up,
              'Mastery Trend',
              '+5% this week',
              Colors.green,
            ),
            const Divider(),
            _buildInsightRow(
              Icons.timer,
              'Optimal Review Time',
              '2-3 days',
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 14)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // Helper Methods
  Color _getMasteryColor(double mastery) {
    if (mastery >= 0.9) return Colors.green;
    if (mastery >= 0.7) return Colors.blue;
    if (mastery >= 0.5) return Colors.orange;
    return Colors.red;
  }

  String _getMasteryDescription(double mastery) {
    if (mastery >= 0.9) return 'Excellent! You\'re mastering the content.';
    if (mastery >= 0.7) return 'Good progress! Keep up the consistent reviews.';
    if (mastery >= 0.5) return 'Making progress. More practice recommended.';
    return 'Needs improvement. Focus on regular review sessions.';
  }

  String _formatLastReview(DateTime date) {
    final difference = DateTime.now().difference(date);
    if (difference.inDays > 0) return '${difference.inDays}d ago';
    if (difference.inHours > 0) return '${difference.inHours}h ago';
    return 'Recently';
  }

  void _startReviewSession() {
    if (dueForReview.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No concepts due for review!')),
      );
      return;
    }

    Navigator.of(context).pushNamed(
      '/study/flashcard_session',
      arguments: {
        'mode': 'spaced_repetition',
        'concepts': dueForReview.map((c) => c.conceptId).toList(),
        'title': 'Spaced Repetition Review',
      },
    );
  }

  void _startFocusPractice() {
    Navigator.of(context).pushNamed(
      '/study/flashcard_session',
      arguments: {
        'mode': 'focus_practice',
        'filterByMastery': true,
        'maxMastery': 0.6,
        'title': 'Focus on Weak Areas',
      },
    );
  }

  void _reviewConcept(ReviewConcept concept) {
    Navigator.of(context).pushNamed(
      '/study/flashcard_session',
      arguments: {
        'mode': 'single_concept',
        'conceptId': concept.conceptId,
        'conceptName': concept.conceptName,
      },
    );
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Memory Graph Help'),
        content: const SingleChildScrollView(
          child: Text(
            'The Memory Graph uses spaced repetition to optimize your learning:\n\n'
            '• SM-2 Algorithm: Review timing adapts to your performance\n'
            '• Mastery Tracking: Progress from weak to mastered\n'
            '• Priority System: Focus on what needs attention most\n'
            '• Forgetting Curve: Personalized decay modeling\n\n'
            'Review concepts regularly to maintain strong retention!',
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

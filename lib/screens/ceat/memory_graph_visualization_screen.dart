import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../services/ceat/memory_graph_service.dart';
import '../../models/ceat/memory_node.dart';

/// Memory Graph Visualization Screen
///
/// Displays the user's knowledge graph with:
/// - Memory retention statistics
/// - Concept mastery levels
/// - Spaced repetition schedule
/// - Forgetting curve visualization
class MemoryGraphVisualizationScreen extends StatefulWidget {
  const MemoryGraphVisualizationScreen({super.key});

  @override
  State<MemoryGraphVisualizationScreen> createState() =>
      _MemoryGraphVisualizationScreenState();
}

class _MemoryGraphVisualizationScreenState
    extends State<MemoryGraphVisualizationScreen> {
  final MemoryGraphService _memoryService = MemoryGraphService();

  bool _isLoading = true;
  MemoryStats? _stats;
  List<ReviewConcept> _dueForReview = [];

  @override
  void initState() {
    super.initState();
    _loadMemoryData();
  }

  Future<void> _loadMemoryData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      final stats = await _memoryService.getMemoryStats(userId);
      final dueForReview = await _memoryService.getConceptsDueForReview(userId);

      setState(() {
        _stats = stats;
        _dueForReview = dueForReview;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading memory data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory Graph'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMemoryData,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelpDialog,
            tooltip: 'Help',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _stats == null
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadMemoryData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Memory Statistics
                        _buildStatisticsSection(),

                        const SizedBox(height: 24),

                        // Mastery Distribution Chart
                        _buildMasteryDistributionChart(),

                        const SizedBox(height: 24),

                        // Due for Review Section
                        _buildDueForReviewSection(),

                        const SizedBox(height: 24),

                        // Forgetting Curve Visualization
                        _buildForgettingCurveVisualization(),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.hub_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No Memory Data Yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start studying to build your knowledge graph',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade500,
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.school),
            label: const Text('Start Studying'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.query_stats,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Memory Statistics',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    label: 'Total Concepts',
                    value: '${_stats!.totalConcepts}',
                    icon: Icons.library_books,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    label: 'Mastered',
                    value: '${_stats!.masteredConcepts}',
                    icon: Icons.check_circle,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    label: 'Weak Concepts',
                    value: '${_stats!.weakConcepts}',
                    icon: Icons.warning,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    label: 'Due for Review',
                    value: '${_stats!.dueForReview}',
                    icon: Icons.alarm,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              label: 'Average Mastery',
              value: '${(_stats!.averageMastery * 100).toStringAsFixed(1)}%',
              icon: Icons.trending_up,
              color: Colors.purple,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    bool isFullWidth = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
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
    );
  }

  Widget _buildMasteryDistributionChart() {
    // Calculate distribution
    final total = _stats!.totalConcepts;
    if (total == 0) {
      return const SizedBox.shrink();
    }

    final mastered = _stats!.masteredConcepts;
    final weak = _stats!.weakConcepts;
    final learning = total - mastered - weak;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.pie_chart,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Mastery Distribution',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            value: mastered.toDouble(),
                            title: '$mastered',
                            color: Colors.green,
                            radius: 80,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          PieChartSectionData(
                            value: learning.toDouble(),
                            title: '$learning',
                            color: Colors.blue,
                            radius: 80,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          PieChartSectionData(
                            value: weak.toDouble(),
                            title: '$weak',
                            color: Colors.orange,
                            radius: 80,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                        centerSpaceRadius: 40,
                        sectionsSpace: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLegendItem(
                          'Mastered',
                          Colors.green,
                          '${((mastered / total) * 100).toStringAsFixed(1)}%',
                        ),
                        const SizedBox(height: 8),
                        _buildLegendItem(
                          'Learning',
                          Colors.blue,
                          '${((learning / total) * 100).toStringAsFixed(1)}%',
                        ),
                        const SizedBox(height: 8),
                        _buildLegendItem(
                          'Weak',
                          Colors.orange,
                          '${((weak / total) * 100).toStringAsFixed(1)}%',
                        ),
                      ],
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

  Widget _buildLegendItem(String label, Color color, String percentage) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          percentage,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildDueForReviewSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Due for Review',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                if (_dueForReview.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      // Navigate to review session with due concepts
                      Navigator.of(context).pushNamed(
                        '/study/flashcard_session',
                        arguments: {
                          'mode': 'review',
                          'concepts':
                              _dueForReview.map((c) => c.conceptName).toList(),
                          'priority': 'due_review',
                          'totalConcepts': _dueForReview.length,
                        },
                      ).then((_) {
                        // Reload memory data after review
                        _loadMemoryData();
                      });
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Review'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_dueForReview.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 48,
                        color: Colors.green.shade400,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All caught up!',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...(_dueForReview.take(5).map((concept) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildReviewConceptCard(concept),
                );
              })),
            if (_dueForReview.length > 5)
              Center(
                child: TextButton(
                  onPressed: () => _showAllDueConcepts(),
                  child: Text('View all ${_dueForReview.length} concepts'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewConceptCard(ReviewConcept concept) {
    Color urgencyColor;
    IconData urgencyIcon;

    switch (concept.urgencyLevel) {
      case 'Critical':
        urgencyColor = Colors.red;
        urgencyIcon = Icons.priority_high;
        break;
      case 'High':
        urgencyColor = Colors.orange;
        urgencyIcon = Icons.warning;
        break;
      case 'Medium':
        urgencyColor = Colors.blue;
        urgencyIcon = Icons.info;
        break;
      default:
        urgencyColor = Colors.green;
        urgencyIcon = Icons.check_circle_outline;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: urgencyColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: urgencyColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              urgencyIcon,
              color: urgencyColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  concept.conceptName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (concept.subject != null) ...[
                      Icon(
                        Icons.subject,
                        size: 12,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        concept.subject!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Icon(
                      Icons.trending_up,
                      size: 12,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${(concept.currentMastery * 100).toStringAsFixed(0)}% mastery',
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
          Chip(
            label: Text(
              concept.urgencyLevel,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: urgencyColor.withValues(alpha: 0.2),
            labelStyle: TextStyle(color: urgencyColor),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildForgettingCurveVisualization() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.show_chart,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Forgetting Curve',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.info_outline, size: 20),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Forgetting Curve'),
                        content: const Text(
                          'The forgetting curve shows how memory retention '
                          'decays over time without review. Steeper curves '
                          'indicate faster forgetting. Regular review helps '
                          'flatten the curve and improve long-term retention.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Got it'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.shade300,
                        strokeWidth: 1,
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: Colors.grey.shade300,
                        strokeWidth: 1,
                      );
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
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}d',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${(value * 100).toInt()}%',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(
                      color: Colors.grey.shade300,
                    ),
                  ),
                  minX: 0,
                  maxX: 30,
                  minY: 0,
                  maxY: 1,
                  lineBarsData: [
                    // Without review curve (exponential decay)
                    LineChartBarData(
                      spots: _generateForgettingCurveSpots(0.5),
                      isCurved: true,
                      color: Colors.red,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.red.withValues(alpha: 0.1),
                      ),
                    ),
                    // With review curve (improved retention)
                    LineChartBarData(
                      spots: _generateOptimizedCurveSpots(),
                      isCurved: true,
                      color: Colors.green,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.green.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildCurveLegendItem('Without Review', Colors.red),
                const SizedBox(width: 24),
                _buildCurveLegendItem('With Spaced Repetition', Colors.green),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _generateForgettingCurveSpots(double decayRate) {
    final spots = <FlSpot>[];
    for (int day = 0; day <= 30; day++) {
      final retention = exp(-decayRate * day / 10);
      spots.add(FlSpot(day.toDouble(), retention));
    }
    return spots;
  }

  List<FlSpot> _generateOptimizedCurveSpots() {
    // Simulated curve with review points at days 1, 3, 7, 14
    final spots = <FlSpot>[];
    final reviewDays = [1, 3, 7, 14];
    double currentRetention = 1.0;

    for (int day = 0; day <= 30; day++) {
      if (reviewDays.contains(day)) {
        // Review boost
        currentRetention = (currentRetention * 0.95 + 0.05).clamp(0.0, 1.0);
      } else {
        // Slow decay with reinforcement
        currentRetention *= 0.98;
      }
      spots.add(FlSpot(day.toDouble(), currentRetention));
    }
    return spots;
  }

  Widget _buildCurveLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 3,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// Show modal bottom sheet with all due concepts
  void _showAllDueConcepts() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Due for Review (${_dueForReview.length})',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),

              // List of all due concepts
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _dueForReview.length,
                  itemBuilder: (context, index) {
                    final concept = _dueForReview[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              _getUrgencyColor(concept.urgencyLevel)
                                  .withValues(alpha: 0.2),
                          child: Icon(
                            _getUrgencyIcon(concept.urgencyLevel),
                            color: _getUrgencyColor(concept.urgencyLevel),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          concept.conceptName,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (concept.subject != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.subject,
                                    size: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    concept.subject!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.trending_up,
                                  size: 14,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${(concept.currentMastery * 100).toStringAsFixed(0)}% mastery',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Chip(
                                  label: Text(
                                    concept.urgencyLevel,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  backgroundColor:
                                      _getUrgencyColor(concept.urgencyLevel)
                                          .withValues(alpha: 0.2),
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailing: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            // Navigate to review this specific concept
                            Navigator.of(context).pushNamed(
                              '/study/flashcard_session',
                              arguments: {
                                'mode': 'review',
                                'concepts': [concept.conceptName],
                                'subject': concept.subject,
                                'priority': concept.urgencyLevel.toLowerCase(),
                              },
                            ).then((_) => _loadMemoryData());
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Review'),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Action buttons
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        // Start reviewing all concepts
                        Navigator.of(context).pushNamed(
                          '/study/flashcard_session',
                          arguments: {
                            'mode': 'review',
                            'concepts': _dueForReview
                                .map((c) => c.conceptName)
                                .toList(),
                            'totalConcepts': _dueForReview.length,
                            'priority': 'all_due',
                          },
                        ).then((_) => _loadMemoryData());
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Review All'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Get urgency color based on urgency level
  Color _getUrgencyColor(String urgencyLevel) {
    switch (urgencyLevel) {
      case 'Critical':
        return Colors.red;
      case 'High':
        return Colors.orange;
      case 'Medium':
        return Colors.blue;
      default:
        return Colors.green;
    }
  }

  /// Get urgency icon based on urgency level
  IconData _getUrgencyIcon(String urgencyLevel) {
    switch (urgencyLevel) {
      case 'Critical':
        return Icons.priority_high;
      case 'High':
        return Icons.warning;
      case 'Medium':
        return Icons.info;
      default:
        return Icons.check_circle_outline;
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Memory Graph Help'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'What is the Memory Graph?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'The Memory Graph tracks your learning using spaced repetition, '
                'helping you remember concepts long-term.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Key Metrics:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildHelpItem(
                'Mastered',
                'Concepts you know well (>90% mastery)',
              ),
              _buildHelpItem(
                'Learning',
                'Concepts you are actively learning',
              ),
              _buildHelpItem(
                'Weak',
                'Concepts that need more practice',
              ),
              _buildHelpItem(
                'Due for Review',
                'Concepts scheduled for review today',
              ),
              const SizedBox(height: 16),
              const Text(
                'Forgetting Curve:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Shows how memory fades without review. Regular spaced '
                'repetition helps maintain long-term retention.',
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

  Widget _buildHelpItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 16)),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: Theme.of(context).textTheme.bodyMedium,
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

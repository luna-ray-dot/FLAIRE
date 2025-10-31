import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../services/ceat/emotion_detection_service.dart';
import '../../models/ceat/emotional_state.dart';

/// Emotion Tracking Screen
///
/// Displays learner's emotional journey with:
/// - Current emotional state
/// - Emotion timeline (last 7 days)
/// - Mood trends analysis
/// - Cognitive load indicators
/// - Intervention recommendations
class EmotionTrackingScreen extends StatefulWidget {
  const EmotionTrackingScreen({super.key});

  @override
  State<EmotionTrackingScreen> createState() => _EmotionTrackingScreenState();
}

class _EmotionTrackingScreenState extends State<EmotionTrackingScreen> {
  final EmotionDetectionService _emotionService = EmotionDetectionService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;
  EmotionalState? _currentState;
  List<EmotionalState> _emotionHistory = [];
  String _selectedTimeRange = '7d'; // 7d, 30d, all

  @override
  void initState() {
    super.initState();
    // Defer loading to avoid issues with provider context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEmotionData();
    });
  }

  Future<void> _loadEmotionData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      // Get current state
      final currentState = await _emotionService.getLastKnownEmotion(userId);

      // Get emotion history
      final history = await _getEmotionHistory(userId, _selectedTimeRange);

      setState(() {
        _currentState = currentState;
        _emotionHistory = history;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading emotion data: $e')),
        );
      }
    }
  }

  Future<List<EmotionalState>> _getEmotionHistory(
      String userId, String timeRange) async {
    try {
      DateTime cutoffDate;
      switch (timeRange) {
        case '7d':
          cutoffDate = DateTime.now().subtract(const Duration(days: 7));
          break;
        case '30d':
          cutoffDate = DateTime.now().subtract(const Duration(days: 30));
          break;
        default:
          cutoffDate = DateTime.now().subtract(const Duration(days: 365));
      }

      final query = await _firestore
          .collection('emotion_history')
          .where('userId', isEqualTo: userId)
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(cutoffDate))
          .orderBy('timestamp', descending: false)
          .limit(100)
          .get();

      return query.docs
          .map((doc) => EmotionalState.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting emotion history: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emotion Tracking'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEmotionData,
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
          : _currentState == null
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadEmotionData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Current Emotional State
                        _buildCurrentStateCard(),

                        const SizedBox(height: 24),

                        // Time Range Selector
                        _buildTimeRangeSelector(),

                        const SizedBox(height: 16),

                        // Emotion Timeline Chart
                        _buildEmotionTimelineChart(),

                        const SizedBox(height: 24),

                        // Mood Distribution
                        _buildMoodDistribution(),

                        const SizedBox(height: 24),

                        // Cognitive Load Trends
                        _buildCognitiveLoadTrends(),

                        const SizedBox(height: 24),

                        // Recent Emotions List
                        _buildRecentEmotionsList(),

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
            Icons.sentiment_satisfied_alt,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No Emotion Data Yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start studying to track your emotions',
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

  Widget _buildCurrentStateCard() {
    final emotionInfo = _getEmotionInfo(_currentState!.emotion);
    final needsIntervention = _currentState!.needsIntervention;

    return Card(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: emotionInfo['gradient'] as List<Color>,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      emotionInfo['icon'] as IconData,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Current Emotional State',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          emotionInfo['name'] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.show_chart,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${(_currentState!.confidence * 100).toStringAsFixed(0)}% confidence',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStateInfo(
                        'Cognitive Load',
                        _getCognitiveLoadLabel(_currentState!.cognitiveLoad),
                        _getCognitiveLoadIcon(_currentState!.cognitiveLoad),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    Expanded(
                      child: _buildStateInfo(
                        'Detection',
                        _currentState!.detectionMethod ?? 'Unknown',
                        Icons.psychology,
                      ),
                    ),
                  ],
                ),
              ),
              if (needsIntervention) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange.shade900,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _getRecommendationText(
                              _currentState!.recommendedAction),
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStateInfo(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeRangeSelector() {
    return Row(
      children: [
        const Text(
          'Time Range:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 12),
        _buildTimeRangeChip('7d', '7 Days'),
        const SizedBox(width: 8),
        _buildTimeRangeChip('30d', '30 Days'),
        const SizedBox(width: 8),
        _buildTimeRangeChip('all', 'All'),
      ],
    );
  }

  Widget _buildTimeRangeChip(String value, String label) {
    final isSelected = _selectedTimeRange == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedTimeRange = value);
          _loadEmotionData();
        }
      },
      selectedColor:
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
    );
  }

  Widget _buildEmotionTimelineChart() {
    if (_emotionHistory.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Text(
              'No emotion data for selected time range',
              style: TextStyle(color: Colors.grey.shade600),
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
            Row(
              children: [
                Icon(
                  Icons.timeline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Emotion Timeline',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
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
                          final index = value.toInt();
                          if (index < 0 ||
                              index >= _emotionHistory.length ||
                              index % (_emotionHistory.length ~/ 5 + 1) != 0) {
                            return const SizedBox.shrink();
                          }
                          final date = _emotionHistory[index].timestamp;
                          return Text(
                            '${date.month}/${date.day}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 80,
                        getTitlesWidget: (value, meta) {
                          final emotions = [
                            'Excited',
                            'Engaged',
                            'Confident',
                            'Confused',
                            'Frustrated',
                            'Tired',
                            'Anxious',
                            'Overwhelmed',
                            'Bored'
                          ];
                          final index = value.toInt();
                          if (index < 0 || index >= emotions.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            emotions[index],
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  minX: 0,
                  maxX: _emotionHistory.length.toDouble() - 1,
                  minY: 0,
                  maxY: 8,
                  lineBarsData: [
                    LineChartBarData(
                      spots: _emotionHistory.asMap().entries.map((entry) {
                        return FlSpot(
                          entry.key.toDouble(),
                          _emotionToYValue(entry.value.emotion),
                        );
                      }).toList(),
                      isCurved: true,
                      color: Theme.of(context).colorScheme.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          final emotion = _emotionHistory[index].emotion;
                          final color = _getEmotionColor(emotion);
                          return FlDotCirclePainter(
                            radius: 4,
                            color: color,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          );
                        },
                      ),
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
          ],
        ),
      ),
    );
  }

  double _emotionToYValue(EmotionType emotion) {
    // Map emotions to Y values (positive at top, negative at bottom)
    switch (emotion) {
      case EmotionType.excited:
        return 8;
      case EmotionType.engaged:
        return 7;
      case EmotionType.confident:
        return 6;
      case EmotionType.confused:
        return 5;
      case EmotionType.frustrated:
        return 4;
      case EmotionType.tired:
        return 3;
      case EmotionType.anxious:
        return 2;
      case EmotionType.overwhelmed:
        return 1;
      case EmotionType.bored:
        return 0;
    }
  }

  Widget _buildMoodDistribution() {
    if (_emotionHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    // Count emotions
    final emotionCounts = <EmotionType, int>{};
    for (final state in _emotionHistory) {
      emotionCounts[state.emotion] = (emotionCounts[state.emotion] ?? 0) + 1;
    }

    // Sort by count
    final sortedEmotions = emotionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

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
                  'Mood Distribution',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...sortedEmotions.take(5).map((entry) {
              final emotion = entry.key;
              final count = entry.value;
              final percentage =
                  (count / _emotionHistory.length * 100).toStringAsFixed(1);
              final emotionInfo = _getEmotionInfo(emotion);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          emotionInfo['icon'] as IconData,
                          size: 20,
                          color: emotionInfo['color'] as Color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            emotionInfo['name'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '$percentage%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: emotionInfo['color'] as Color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: count / _emotionHistory.length,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        emotionInfo['color'] as Color,
                      ),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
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

  Widget _buildCognitiveLoadTrends() {
    if (_emotionHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    // Count cognitive loads
    int lowCount = 0;
    int mediumCount = 0;
    int highCount = 0;

    for (final state in _emotionHistory) {
      switch (state.cognitiveLoad) {
        case CognitiveLoad.low:
          lowCount++;
          break;
        case CognitiveLoad.medium:
          mediumCount++;
          break;
        case CognitiveLoad.high:
          highCount++;
          break;
      }
    }

    final total = _emotionHistory.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.psychology,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Cognitive Load Distribution',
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
                  child: _buildLoadCard(
                    'Low',
                    lowCount,
                    total,
                    Colors.green,
                    Icons.trending_down,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildLoadCard(
                    'Medium',
                    mediumCount,
                    total,
                    Colors.blue,
                    Icons.trending_flat,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildLoadCard(
                    'High',
                    highCount,
                    total,
                    Colors.red,
                    Icons.trending_up,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadCard(
      String label, int count, int total, Color color, IconData icon) {
    final percentage =
        total > 0 ? (count / total * 100).toStringAsFixed(0) : '0';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            '$percentage%',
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
    );
  }

  Widget _buildRecentEmotionsList() {
    if (_emotionHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    final recentEmotions = _emotionHistory.reversed.take(10).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.history,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Recent Emotions',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...recentEmotions.map((state) {
              final emotionInfo = _getEmotionInfo(state.emotion);
              final timeAgo = _getTimeAgo(state.timestamp);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (emotionInfo['color'] as Color)
                            .withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        emotionInfo['icon'] as IconData,
                        size: 20,
                        color: emotionInfo['color'] as Color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            emotionInfo['name'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(
                        _getCognitiveLoadLabel(state.cognitiveLoad),
                        style: const TextStyle(fontSize: 11),
                      ),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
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

  Map<String, dynamic> _getEmotionInfo(EmotionType emotion) {
    switch (emotion) {
      case EmotionType.confident:
        return {
          'name': 'Confident',
          'icon': Icons.emoji_emotions,
          'color': Colors.green,
          'gradient': [Colors.green.shade400, Colors.green.shade700],
        };
      case EmotionType.frustrated:
        return {
          'name': 'Frustrated',
          'icon': Icons.sentiment_dissatisfied,
          'color': Colors.red,
          'gradient': [Colors.red.shade400, Colors.red.shade700],
        };
      case EmotionType.tired:
        return {
          'name': 'Tired',
          'icon': Icons.bedtime,
          'color': Colors.blueGrey,
          'gradient': [Colors.blueGrey.shade400, Colors.blueGrey.shade700],
        };
      case EmotionType.confused:
        return {
          'name': 'Confused',
          'icon': Icons.help_outline,
          'color': Colors.orange,
          'gradient': [Colors.orange.shade400, Colors.orange.shade700],
        };
      case EmotionType.engaged:
        return {
          'name': 'Engaged',
          'icon': Icons.auto_awesome,
          'color': Colors.blue,
          'gradient': [Colors.blue.shade400, Colors.blue.shade700],
        };
      case EmotionType.bored:
        return {
          'name': 'Bored',
          'icon': Icons.sentiment_neutral,
          'color': Colors.grey,
          'gradient': [Colors.grey.shade400, Colors.grey.shade700],
        };
      case EmotionType.overwhelmed:
        return {
          'name': 'Overwhelmed',
          'icon': Icons.cloud,
          'color': Colors.purple,
          'gradient': [Colors.purple.shade400, Colors.purple.shade700],
        };
      case EmotionType.anxious:
        return {
          'name': 'Anxious',
          'icon': Icons.sentiment_very_dissatisfied,
          'color': Colors.deepOrange,
          'gradient': [Colors.deepOrange.shade400, Colors.deepOrange.shade700],
        };
      case EmotionType.excited:
        return {
          'name': 'Excited',
          'icon': Icons.celebration,
          'color': Colors.amber,
          'gradient': [Colors.amber.shade400, Colors.amber.shade700],
        };
    }
  }

  Color _getEmotionColor(EmotionType emotion) {
    return _getEmotionInfo(emotion)['color'] as Color;
  }

  String _getCognitiveLoadLabel(CognitiveLoad load) {
    switch (load) {
      case CognitiveLoad.low:
        return 'Low Load';
      case CognitiveLoad.medium:
        return 'Medium Load';
      case CognitiveLoad.high:
        return 'High Load';
    }
  }

  IconData _getCognitiveLoadIcon(CognitiveLoad load) {
    switch (load) {
      case CognitiveLoad.low:
        return Icons.trending_down;
      case CognitiveLoad.medium:
        return Icons.trending_flat;
      case CognitiveLoad.high:
        return Icons.trending_up;
    }
  }

  String _getRecommendationText(RecommendedAction action) {
    switch (action) {
      case RecommendedAction.continue_:
        return 'Keep up the great work!';
      case RecommendedAction.simplify:
        return 'Consider taking a simpler approach or breaking down the problem';
      case RecommendedAction.encourage:
        return 'Don\'t give up! You\'re making progress!';
      case RecommendedAction.takeBreak:
        return 'Time for a short break to refresh your mind';
      case RecommendedAction.increaseChallenge:
        return 'You might benefit from a more challenging task';
      case RecommendedAction.provideHint:
        return 'Need a hint? Check the study materials';
      case RecommendedAction.reviewFundamentals:
        return 'Review the fundamentals before continuing';
      case RecommendedAction.celebrateProgress:
        return 'Great job! Celebrate this achievement!';
    }
  }

  String _getTimeAgo(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Emotion Tracking Help'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'What is Emotion Tracking?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'FLAIRE tracks your emotional state during learning to provide '
                'personalized support when you need it most.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Emotion Types:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildHelpItem('Confident', 'Understanding well, ready for more'),
              _buildHelpItem('Engaged', 'Actively learning, in the flow'),
              _buildHelpItem('Confused', 'Needs clarification or examples'),
              _buildHelpItem('Frustrated', 'Struggling, needs encouragement'),
              _buildHelpItem('Tired', 'Needs a break or shorter session'),
              _buildHelpItem('Overwhelmed', 'Content needs simplification'),
              const SizedBox(height: 16),
              const Text(
                'Cognitive Load:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Measures mental effort. High load means you might need a '
                'break or simpler content. Low load suggests you\'re ready '
                'for more challenge.',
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/adaptive_difficulty_service.dart';
import '../../utils/animation_utils.dart';

/// Screen for managing adaptive difficulty settings per topic
class AdaptiveDifficultyScreen extends StatefulWidget {
  const AdaptiveDifficultyScreen({super.key});

  @override
  State<AdaptiveDifficultyScreen> createState() =>
      _AdaptiveDifficultyScreenState();
}

class _AdaptiveDifficultyScreenState extends State<AdaptiveDifficultyScreen> {
  final AdaptiveDifficultyService _difficultyService =
      AdaptiveDifficultyService();

  bool _isLoading = true;
  Map<String, String> _difficulties = {};
  Map<String, Map<String, dynamic>> _topicStats = {};
  bool _autoAdjustEnabled = true;
  String? _selectedTopic;

  // Difficulty levels with metadata
  static const List<Map<String, dynamic>> _difficultyLevels = [
    {
      'level': 'easy',
      'label': 'Easy',
      'color': Color(0xFF4CAF50),
      'icon': Icons.sentiment_very_satisfied,
      'description': 'Basic concepts, more hints, longer time limits',
    },
    {
      'level': 'medium',
      'label': 'Medium',
      'color': Color(0xFF2196F3),
      'icon': Icons.sentiment_satisfied,
      'description': 'Standard difficulty, balanced challenge',
    },
    {
      'level': 'hard',
      'label': 'Hard',
      'color': Color(0xFFFF9800),
      'icon': Icons.sentiment_neutral,
      'description': 'Advanced concepts, fewer hints, strict timing',
    },
    {
      'level': 'expert',
      'label': 'Expert',
      'color': Color(0xFFF44336),
      'icon': Icons.local_fire_department,
      'description': 'Master level, no hints, challenging content',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadDifficultyData();
  }

  Future<void> _loadDifficultyData() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      // Get all difficulty levels
      final difficulties =
          await _difficultyService.getAllAdaptiveDifficulties(userId);

      // Get stats for each topic
      final topicStats = <String, Map<String, dynamic>>{};
      for (final topic in difficulties.keys) {
        final stats = await _difficultyService.getTopicPerformanceStats(
          userId: userId,
          topic: topic,
        );
        topicStats[topic] = stats;
      }

      if (mounted) {
        setState(() {
          _difficulties = difficulties;
          _topicStats = topicStats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load difficulty data: $e')),
        );
      }
    }
  }

  Future<void> _setManualDifficulty(String topic, String difficulty) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      await _difficultyService.setManualDifficulty(
        userId: userId,
        topic: topic,
        difficulty: difficulty,
      );

      setState(() {
        _difficulties[topic] = difficulty;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Difficulty for $topic set to $difficulty'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update difficulty: $e')),
        );
      }
    }
  }

  Future<void> _resetTopicDifficulty(String topic) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Difficulty'),
        content: Text(
            'Reset $topic to medium difficulty? Your performance history will also be cleared.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _difficultyService.resetDifficulty(userId: userId, topic: topic);
      _loadDifficultyData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Difficulty reset to medium'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reset difficulty: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Adaptive Difficulty',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: context.overlayIconColor),
            onPressed: _loadDifficultyData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDifficultyData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAutoAdjustToggle(gradientProvider),
                    const SizedBox(height: 24),
                    _buildOverviewSection(gradientProvider),
                    const SizedBox(height: 24),
                    _buildTopicsList(gradientProvider),
                    if (_selectedTopic != null) ...[
                      const SizedBox(height: 24),
                      _buildTopicDetailCard(gradientProvider),
                    ],
                    const SizedBox(height: 24),
                    _buildDifficultyLegend(gradientProvider),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAutoAdjustToggle(GradientThemeProvider gradientProvider) {
    return SlideInWidget(
      direction: SlideDirection.top,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              gradientProvider.currentGradient.colors.first
                  .withValues(alpha: 0.1),
              gradientProvider.currentGradient.colors.last
                  .withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: gradientProvider.currentGradient.colors.first
                .withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: gradientProvider.currentGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Auto-Adjust Difficulty',
                    style: ResponsiveTypography.title2(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'System adjusts difficulty based on your performance',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: _autoAdjustEnabled,
              onChanged: (value) {
                setState(() => _autoAdjustEnabled = value);
              },
              activeTrackColor: gradientProvider.currentGradient.colors.first
                  .withValues(alpha: 0.5),
              activeThumbColor: gradientProvider.currentGradient.colors.first,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection(GradientThemeProvider gradientProvider) {
    // Calculate overall stats
    int totalTopics = _difficulties.length;
    int easyCount = _difficulties.values.where((d) => d == 'easy').length;
    int mediumCount = _difficulties.values.where((d) => d == 'medium').length;
    int hardCount = _difficulties.values.where((d) => d == 'hard').length;
    int expertCount = _difficulties.values.where((d) => d == 'expert').length;

    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Difficulty Overview',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 16),
          if (totalTopics == 0)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.school, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No topics yet',
                      style: ResponsiveTypography.title2(context),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Start learning to see your adaptive difficulty levels',
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              height: 180,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: [
                          if (easyCount > 0)
                            PieChartSectionData(
                              value: easyCount.toDouble(),
                              color: const Color(0xFF4CAF50),
                              title: '$easyCount',
                              radius: 30,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (mediumCount > 0)
                            PieChartSectionData(
                              value: mediumCount.toDouble(),
                              color: const Color(0xFF2196F3),
                              title: '$mediumCount',
                              radius: 30,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (hardCount > 0)
                            PieChartSectionData(
                              value: hardCount.toDouble(),
                              color: const Color(0xFFFF9800),
                              title: '$hardCount',
                              radius: 30,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (expertCount > 0)
                            PieChartSectionData(
                              value: expertCount.toDouble(),
                              color: const Color(0xFFF44336),
                              title: '$expertCount',
                              radius: 30,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$totalTopics',
                        style: ResponsiveTypography.headline1(context),
                      ),
                      Text(
                        'Total Topics',
                        style: ResponsiveTypography.body2(context).copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildStatRow('Easy', easyCount, const Color(0xFF4CAF50)),
                      _buildStatRow(
                          'Medium', mediumCount, const Color(0xFF2196F3)),
                      _buildStatRow('Hard', hardCount, const Color(0xFFFF9800)),
                      _buildStatRow(
                          'Expert', expertCount, const Color(0xFFF44336)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: $count',
            style: ResponsiveTypography.caption1(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicsList(GradientThemeProvider gradientProvider) {
    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Topics',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 16),
          if (_difficulties.isEmpty)
            Center(
              child: Text(
                'No topic data available',
                style: ResponsiveTypography.body1(context).copyWith(
                  color: Colors.grey[500],
                ),
              ),
            )
          else
            ...(_difficulties.entries.toList()
                  ..sort((a, b) => a.key.compareTo(b.key)))
                .map((entry) =>
                    _buildTopicCard(entry.key, entry.value, gradientProvider)),
        ],
      ),
    );
  }

  Widget _buildTopicCard(
      String topic, String difficulty, GradientThemeProvider gradientProvider) {
    final difficultyData = _difficultyLevels.firstWhere(
      (d) => d['level'] == difficulty,
      orElse: () => _difficultyLevels[1],
    );
    final stats = _topicStats[topic] ?? {};
    final accuracy = (stats['accuracy'] ?? 0.0) * 100;
    final isSelected = _selectedTopic == topic;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTopic = isSelected ? null : topic;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? (difficultyData['color'] as Color).withValues(alpha: 0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? difficultyData['color'] as Color
                : Colors.grey.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    (difficultyData['color'] as Color).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                difficultyData['icon'] as IconData,
                color: difficultyData['color'] as Color,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic,
                    style: ResponsiveTypography.title2(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: difficultyData['color'] as Color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          difficultyData['label'] as String,
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${accuracy.toStringAsFixed(1)}% accuracy',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicDetailCard(GradientThemeProvider gradientProvider) {
    if (_selectedTopic == null) return const SizedBox.shrink();

    final topic = _selectedTopic!;
    final currentDifficulty = _difficulties[topic] ?? 'medium';
    final stats = _topicStats[topic] ?? {};

    return SlideInWidget(
      direction: SlideDirection.bottom,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Difficulty Settings',
                  style: ResponsiveTypography.headline3(context),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _resetTopicDifficulty(topic),
                  tooltip: 'Reset difficulty',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Difficulty selector
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _difficultyLevels.map((level) {
                final isActive = level['level'] == currentDifficulty;
                return GestureDetector(
                  onTap: _autoAdjustEnabled
                      ? null
                      : () =>
                          _setManualDifficulty(topic, level['level'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? level['color'] as Color
                          : Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: level['color'] as Color,
                        width: isActive ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          level['icon'] as IconData,
                          size: 18,
                          color:
                              isActive ? Colors.white : level['color'] as Color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          level['label'] as String,
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: isActive
                                ? Colors.white
                                : level['color'] as Color,
                            fontWeight:
                                isActive ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            if (_autoAdjustEnabled) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: Colors.amber[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Auto-adjust is enabled. Disable it to manually set difficulty.',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.amber[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),

            // Performance stats
            Text(
              'Performance Stats',
              style: ResponsiveTypography.title2(context),
            ),
            const SizedBox(height: 12),
            _buildStatItem(
              'Total Attempts',
              '${stats['totalAttempts'] ?? 0}',
              Icons.quiz,
            ),
            _buildStatItem(
              'Correct Answers',
              '${stats['totalCorrect'] ?? 0}',
              Icons.check_circle,
            ),
            _buildStatItem(
              'Overall Accuracy',
              '${((stats['accuracy'] ?? 0.0) * 100).toStringAsFixed(1)}%',
              Icons.analytics,
            ),
            _buildStatItem(
              'Recent Accuracy',
              '${((stats['recentAccuracy'] ?? 0.0) * 100).toStringAsFixed(1)}%',
              Icons.trending_up,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[500]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: ResponsiveTypography.body2(context),
            ),
          ),
          Text(
            value,
            style: ResponsiveTypography.body1(context).copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyLegend(GradientThemeProvider gradientProvider) {
    return SlideInWidget(
      direction: SlideDirection.bottom,
      delay: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.help_outline, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  'Difficulty Levels',
                  style: ResponsiveTypography.title2(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...(_difficultyLevels.map((level) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: level['color'] as Color,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          level['icon'] as IconData,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              level['label'] as String,
                              style: ResponsiveTypography.body1(context)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              level['description'] as String,
                              style: ResponsiveTypography.caption1(context)
                                  .copyWith(
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ))),
          ],
        ),
      ),
    );
  }
}

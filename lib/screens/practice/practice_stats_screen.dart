import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math' as math;
import '../../providers/enhanced_battle_provider.dart';
import '../../services/practice_mode_service.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class PracticeStatsScreen extends StatefulWidget {
  const PracticeStatsScreen({super.key});

  @override
  State<PracticeStatsScreen> createState() => _PracticeStatsScreenState();
}

class _PracticeStatsScreenState extends State<PracticeStatsScreen> {
  String _selectedTimeframe = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().loadPracticeSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Practice Statistics',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedTimeframe = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'all',
                child: Text('All Time'),
              ),
              const PopupMenuItem(
                value: 'week',
                child: Text('This Week'),
              ),
              const PopupMenuItem(
                value: 'month',
                child: Text('This Month'),
              ),
            ],
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer<EnhancedBattleProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final filteredSessions =
                _filterSessionsByTimeframe(provider.practiceSessions);
            final stats = _calculateStats(filteredSessions);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOverviewCards(stats),
                  const SizedBox(height: 24),
                  _buildScoreChart(filteredSessions),
                  const SizedBox(height: 24),
                  _buildProgressChart(filteredSessions),
                  const SizedBox(height: 24),
                  _buildDetailedStats(stats),
                  const SizedBox(height: 24),
                  _buildAchievements(stats),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOverviewCards(PracticeStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Overview',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Sessions',
                stats.totalSessions.toString(),
                Icons.quiz,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Questions',
                stats.totalQuestions.toString(),
                Icons.help_outline,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Accuracy',
                '${stats.averageAccuracy.toStringAsFixed(1)}%',
                Icons.track_changes,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Best Score',
                '${stats.bestScore.toStringAsFixed(1)}%',
                Icons.emoji_events,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreChart(List<PracticeSession> sessions) {
    final completedSessions =
        sessions.where((s) => s.isComplete && s.result != null).toList();

    if (completedSessions.isEmpty) {
      return _buildEmptyChart(
          'Score Trend', 'No completed sessions to display');
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Score Trend',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}%',
                            style: const TextStyle(fontSize: 12),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}',
                            style: const TextStyle(fontSize: 12),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: completedSessions.asMap().entries.map((entry) {
                        return FlSpot(entry.key.toDouble(),
                            entry.value.result!.percentage);
                      }).toList(),
                      isCurved: true,
                      color: Colors.deepPurple,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.deepPurple.withValues(alpha: 0.1),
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

  Widget _buildProgressChart(List<PracticeSession> sessions) {
    final completedSessions =
        sessions.where((s) => s.isComplete && s.result != null).toList();

    if (completedSessions.isEmpty) {
      return _buildEmptyChart(
          'Progress Over Time', 'No completed sessions to display');
    }

    // Group sessions by week
    final weeklyData = <String, List<PracticeSession>>{};
    for (final session in completedSessions) {
      final weekKey = _getWeekKey(session.startTime);
      weeklyData.putIfAbsent(weekKey, () => []).add(session);
    }

    final weeks = weeklyData.keys.toList()..sort();
    final weeklyScores = weeks.map((week) {
      final weekSessions = weeklyData[week]!;
      final averageScore = weekSessions
              .map((s) => s.result!.percentage)
              .reduce((a, b) => a + b) /
          weekSessions.length;
      return averageScore;
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Progress',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}%',
                            style: const TextStyle(fontSize: 12),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < weeks.length) {
                            return Text(
                              'Week ${index + 1}',
                              style: const TextStyle(fontSize: 12),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  barGroups: weeklyScores.asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value,
                          color: Colors.deepPurple,
                          width: 20,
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

  Widget _buildEmptyChart(String title, String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.bar_chart,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedStats(PracticeStats stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detailed Statistics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildStatRow(
                'Total Study Time', _formatDuration(stats.totalStudyTime)),
            _buildStatRow('Average Session Duration',
                _formatDuration(stats.averageSessionDuration)),
            _buildStatRow('Perfect Scores', '${stats.perfectScores}'),
            _buildStatRow('Improvement Rate',
                '${stats.improvementRate.toStringAsFixed(1)}%'),
            _buildStatRow('Consistency Score',
                '${stats.consistencyScore.toStringAsFixed(1)}%'),
            _buildStatRow('Streak', '${stats.currentStreak} sessions'),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievements(PracticeStats stats) {
    final achievements = _getAchievements(stats);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Achievements',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (achievements.isEmpty)
              const Text('No achievements unlocked yet. Keep practicing!')
            else
              ...achievements
                  .map((achievement) => _buildAchievementItem(achievement)),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementItem(Achievement achievement) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.amber,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                achievement.icon,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  achievement.description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<PracticeSession> _filterSessionsByTimeframe(
      List<PracticeSession> sessions) {
    final now = DateTime.now();

    switch (_selectedTimeframe) {
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        return sessions.where((s) => s.startTime.isAfter(weekAgo)).toList();
      case 'month':
        final monthAgo = now.subtract(const Duration(days: 30));
        return sessions.where((s) => s.startTime.isAfter(monthAgo)).toList();
      default:
        return sessions;
    }
  }

  PracticeStats _calculateStats(List<PracticeSession> sessions) {
    final completedSessions =
        sessions.where((s) => s.isComplete && s.result != null).toList();

    if (completedSessions.isEmpty) {
      return PracticeStats.empty();
    }

    final totalSessions = completedSessions.length;
    final totalQuestions =
        completedSessions.fold(0, (sum, s) => sum + s.result!.totalQuestions);
    final totalCorrect =
        completedSessions.fold(0, (sum, s) => sum + s.result!.correctAnswers);
    final averageAccuracy =
        totalQuestions > 0 ? (totalCorrect / totalQuestions) * 100 : 0.0;
    final bestScore = completedSessions
        .map((s) => s.result!.percentage)
        .reduce((a, b) => a > b ? a : b);
    final totalStudyTime = completedSessions.fold(
        Duration.zero, (sum, s) => sum + s.result!.duration);
    final averageSessionDuration = Duration(
      milliseconds: totalStudyTime.inMilliseconds ~/ totalSessions,
    );
    final perfectScores =
        completedSessions.where((s) => s.result!.percentage == 100.0).length;

    // Calculate improvement rate
    double improvementRate = 0.0;
    if (completedSessions.length > 1) {
      final firstHalf =
          completedSessions.take(completedSessions.length ~/ 2).toList();
      final secondHalf =
          completedSessions.skip(completedSessions.length ~/ 2).toList();

      final firstHalfAvg =
          firstHalf.map((s) => s.result!.percentage).reduce((a, b) => a + b) /
              firstHalf.length;
      final secondHalfAvg =
          secondHalf.map((s) => s.result!.percentage).reduce((a, b) => a + b) /
              secondHalf.length;

      improvementRate = secondHalfAvg - firstHalfAvg;
    }

    // Calculate consistency score
    final scores = completedSessions.map((s) => s.result!.percentage).toList();
    final mean = scores.reduce((a, b) => a + b) / scores.length;
    final variance = scores
            .map((score) => (score - mean) * (score - mean))
            .reduce((a, b) => a + b) /
        scores.length;
    final standardDeviation = math.sqrt(variance);
    final consistencyScore = (100 - standardDeviation).clamp(0.0, 100.0);

    // Calculate current streak
    int currentStreak = 0;
    for (int i = completedSessions.length - 1; i >= 0; i--) {
      if (completedSessions[i].result!.percentage >= 70.0) {
        currentStreak++;
      } else {
        break;
      }
    }

    return PracticeStats(
      totalSessions: totalSessions,
      totalQuestions: totalQuestions,
      averageAccuracy: averageAccuracy,
      bestScore: bestScore,
      totalStudyTime: totalStudyTime,
      averageSessionDuration: averageSessionDuration,
      perfectScores: perfectScores,
      improvementRate: improvementRate,
      consistencyScore: consistencyScore,
      currentStreak: currentStreak,
    );
  }

  List<Achievement> _getAchievements(PracticeStats stats) {
    final achievements = <Achievement>[];

    if (stats.totalSessions >= 10) {
      achievements.add(const Achievement(
        id: 'dedicated_learner',
        name: 'Dedicated Learner',
        description: 'Completed 10 practice sessions',
        icon: '🎯',
      ));
    }

    if (stats.perfectScores >= 5) {
      achievements.add(const Achievement(
        id: 'perfectionist',
        name: 'Perfectionist',
        description: 'Achieved 5 perfect scores',
        icon: '⭐',
      ));
    }

    if (stats.currentStreak >= 5) {
      achievements.add(const Achievement(
        id: 'consistent',
        name: 'Consistent Performer',
        description: '5-session streak with 70%+ scores',
        icon: '🔥',
      ));
    }

    if (stats.totalStudyTime.inHours >= 10) {
      achievements.add(const Achievement(
        id: 'time_investor',
        name: 'Time Investor',
        description: 'Spent 10+ hours practicing',
        icon: '⏰',
      ));
    }

    return achievements;
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  String _getWeekKey(DateTime date) {
    final startOfWeek = date.subtract(Duration(days: date.weekday - 1));
    return '${startOfWeek.year}-${startOfWeek.month}-${startOfWeek.day}';
  }
}

class PracticeStats {
  const PracticeStats({
    required this.totalSessions,
    required this.totalQuestions,
    required this.averageAccuracy,
    required this.bestScore,
    required this.totalStudyTime,
    required this.averageSessionDuration,
    required this.perfectScores,
    required this.improvementRate,
    required this.consistencyScore,
    required this.currentStreak,
  });

  factory PracticeStats.empty() {
    return const PracticeStats(
      totalSessions: 0,
      totalQuestions: 0,
      averageAccuracy: 0.0,
      bestScore: 0.0,
      totalStudyTime: Duration.zero,
      averageSessionDuration: Duration.zero,
      perfectScores: 0,
      improvementRate: 0.0,
      consistencyScore: 0.0,
      currentStreak: 0,
    );
  }
  final int totalSessions;
  final int totalQuestions;
  final double averageAccuracy;
  final double bestScore;
  final Duration totalStudyTime;
  final Duration averageSessionDuration;
  final int perfectScores;
  final double improvementRate;
  final double consistencyScore;
  final int currentStreak;
}

class Achievement {
  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
  });
  final String id;
  final String name;
  final String description;
  final String icon;
}

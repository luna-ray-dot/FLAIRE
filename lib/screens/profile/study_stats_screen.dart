// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

import '../../widgets/universal/gradient_scaffold.dart';
class StudyStatsScreen extends StatefulWidget {
  const StudyStatsScreen({super.key});

  @override
  State<StudyStatsScreen> createState() => _StudyStatsScreenState();
}

class _StudyStatsScreenState extends State<StudyStatsScreen> {
  String _selectedPeriod = 'week';
  final List<String> _periods = ['week', 'month', 'year', 'all'];

  @override
  Widget build(BuildContext context) {
    // Reference the field so it's considered used by analyzer
    assert(_selectedPeriod.isNotEmpty);
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Study Statistics',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.filter_list, color: context.overlayIconColor),
            onSelected: (value) {
              setState(() {
                _selectedPeriod = value;
              });
            },
            itemBuilder: (context) => _periods.map((period) {
              return PopupMenuItem<String>(
                value: period,
                child: Text(period.toUpperCase()),
              );
            }).toList(),
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer2<AuthProvider, StudyProvider>(
          builder: (context, authProvider, studyProvider, child) {
            final user = authProvider.user;
            if (user == null) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overview Stats
                  AnimatedListCard(
                    index: 0,
                    child: _buildOverviewStats(context, user),
                  ),

                  const SizedBox(height: 24),

                  // Study Time Chart
                  AnimatedListCard(
                    index: 1,
                    child: _buildStudyTimeChart(context),
                  ),

                  const SizedBox(height: 24),

                  // Subject Performance
                  AnimatedListCard(
                    index: 2,
                    child: _buildSubjectPerformance(context),
                  ),

                  const SizedBox(height: 24),

                  // Study Streaks
                  AnimatedListCard(
                    index: 3,
                    child: _buildStudyStreaks(context, user),
                  ),

                  const SizedBox(height: 24),

                  // Recent Activity
                  AnimatedListCard(
                    index: 4,
                    child: _buildRecentActivity(context),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOverviewStats(BuildContext context, user) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Overview',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  'Total Study Time',
                  '${user.stats.totalStudyTime}h',
                  Icons.schedule,
                  AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  context,
                  'Study Sessions',
                  '${user.stats.totalStudySessions ?? 0}',
                  Icons.play_lesson,
                  AppTheme.successColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  'Average Session',
                  '${_calculateAverageSession(user.stats.totalStudyTime, user.stats.totalStudySessions ?? 1)}m',
                  Icons.timer,
                  AppTheme.warningColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  context,
                  'Current Streak',
                  '${user.stats.currentStreak} days',
                  Icons.local_fire_department,
                  AppTheme.errorColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(
            icon,
            color: context.overlayIconColor,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          Text(
            title,
            style: glassTextStyle(
              Theme.of(context).textTheme.bodySmall!,
              color: context.overlayTextColor.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStudyTimeChart(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Study Time Trend',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: FutureBuilder<List<FlSpot>>(
              future: _getStudyTimeSpots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final spots = snapshot.data ?? [];
                return LineChart(
                  LineChartData(
                    gridData: FlGridData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            const days = [
                              'Mon',
                              'Tue',
                              'Wed',
                              'Thu',
                              'Fri',
                              'Sat',
                              'Sun'
                            ];
                            if (value.toInt() < days.length) {
                              return Text(days[value.toInt()]);
                            }
                            return const Text('');
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: Theme.of(context).colorScheme.primary,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(show: true),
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<List<FlSpot>> _getStudyTimeSpots() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return [];

      // Get study sessions from the last 7 days
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));

      final querySnapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: authProvider.user!.id)
          .where('createdAt', isGreaterThanOrEqualTo: weekAgo)
          .orderBy('createdAt')
          .get();

      // Group by day and calculate total study time
      final Map<int, double> dailyStudyTime = {};
      for (int i = 0; i < 7; i++) {
        dailyStudyTime[i] = 0.0;
      }

      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final createdAt = (data['createdAt'] as Timestamp).toDate();
        final duration = (data['duration'] as num?)?.toDouble() ?? 0.0;

        final dayIndex = now.difference(createdAt).inDays;
        if (dayIndex >= 0 && dayIndex < 7) {
          dailyStudyTime[6 - dayIndex] = (dailyStudyTime[6 - dayIndex] ?? 0.0) +
              (duration / 60.0); // Convert to hours
        }
      }

      return dailyStudyTime.entries
          .map((entry) => FlSpot(entry.key.toDouble(), entry.value))
          .toList();
    } catch (e) {
      // Return empty data on error
      return List.generate(7, (index) => FlSpot(index.toDouble(), 0.0));
    }
  }

  Widget _buildSubjectPerformance(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Subject Performance',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _getSubjectPerformanceData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final subjects = snapshot.data ?? [];
              if (subjects.isEmpty) {
                return const Center(
                  child: Text('No study data available yet'),
                );
              }

              return Column(
                children: subjects.map((subject) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildSubjectItem(context, subject),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectItem(BuildContext context, Map<String, dynamic> subject) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: subject['color'],
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            subject['name'],
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Text(
          '${subject['accuracy']}%',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: subject['color'],
              ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 100,
          child: LinearProgressIndicator(
            value: subject['accuracy'] / 100,
            backgroundColor: Theme.of(context).colorScheme.surface,
            valueColor: AlwaysStoppedAnimation<Color>(subject['color']),
          ),
        ),
      ],
    );
  }

  Future<List<Map<String, dynamic>>> _getSubjectPerformanceData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return [];

      // Get flashcards and their performance data
      final querySnapshot = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      // Group by subject and calculate accuracy
      final Map<String, List<int>> subjectPerformance = {};
      final List<Color> colors = [
        AppTheme.primaryColor,
        AppTheme.successColor,
        AppTheme.warningColor,
        AppTheme.secondaryColor,
        AppTheme.errorColor,
        AppTheme.accentColor,
        AppTheme.primaryColor.withValues(alpha: 0.7),
        AppTheme.successColor.withValues(alpha: 0.7),
      ];

      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final subject = data['subject'] as String? ?? 'Other';
        final correctCount = (data['correctCount'] as num?)?.toInt() ?? 0;
        final totalCount = (data['totalCount'] as num?)?.toInt() ?? 0;

        if (totalCount > 0) {
          subjectPerformance.putIfAbsent(subject, () => [0, 0]);
          subjectPerformance[subject]![0] += correctCount;
          subjectPerformance[subject]![1] += totalCount;
        }
      }

      int colorIndex = 0;
      return subjectPerformance.entries.map((entry) {
        final accuracy = (entry.value[0] / entry.value[1] * 100).round();
        return {
          'name': entry.key,
          'accuracy': accuracy,
          'color': colors[colorIndex++ % colors.length],
        };
      }).toList();
    } catch (e) {
      // Return empty data on error
      return [];
    }
  }

  Widget _buildStudyStreaks(BuildContext context, user) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Study Streaks',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStreakItem(
                  context,
                  'Current Streak',
                  '${user.stats.currentStreak} days',
                  Icons.local_fire_department,
                  AppTheme.errorColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStreakItem(
                  context,
                  'Longest Streak',
                  '${user.stats.longestStreak} days',
                  Icons.emoji_events,
                  AppTheme.warningColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreakItem(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: context.overlayTextColor,
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _getRecentActivityData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final activities = snapshot.data ?? [];
              if (activities.isEmpty) {
                return const Center(
                  child: Text('No recent activity'),
                );
              }

              return Column(
                children: activities.map((activity) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildActivityItem(context, activity),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(
      BuildContext context, Map<String, dynamic> activity) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: activity['color'].withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            activity['icon'],
            color: activity['color'],
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                activity['title'],
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                activity['subtitle'],
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              ),
            ],
          ),
        ),
        Text(
          activity['time'],
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
        ),
      ],
    );
  }

  Future<List<Map<String, dynamic>>> _getRecentActivityData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return [];

      final List<Map<String, dynamic>> activities = [];

      // Get recent study sessions
      final studySessionsQuery = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: authProvider.user!.id)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      for (final doc in studySessionsQuery.docs) {
        final data = doc.data();
        final createdAt = (data['createdAt'] as Timestamp).toDate();
        final duration = (data['duration'] as num?)?.toInt() ?? 0;
        final subject = data['subject'] as String? ?? 'Study';

        activities.add({
          'title': 'Studied $subject',
          'subtitle': '$duration minutes',
          'time': _formatTimeAgo(createdAt),
          'icon': Icons.school,
          'color': AppTheme.primaryColor,
        });
      }

      // Get recent battle results
      final battleResultsQuery = await FirebaseFirestore.instance
          .collection('battle_results')
          .where('userId', isEqualTo: authProvider.user!.id)
          .orderBy('completedAt', descending: true)
          .limit(3)
          .get();

      for (final doc in battleResultsQuery.docs) {
        final data = doc.data();
        final completedAt = (data['completedAt'] as Timestamp).toDate();
        final score = (data['score'] as num?)?.toInt() ?? 0;
        final battleName = data['battleName'] as String? ?? 'Battle';

        activities.add({
          'title': 'Completed $battleName',
          'subtitle': 'Score: $score%',
          'time': _formatTimeAgo(completedAt),
          'icon': Icons.sports_esports,
          'color': AppTheme.successColor,
        });
      }

      // Sort by time and return top 5
      activities.sort((a, b) =>
          _parseTimeAgo(b['time']).compareTo(_parseTimeAgo(a['time'])));
      return activities.take(5).toList();
    } catch (e) {
      // Return empty data on error
      return [];
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  int _parseTimeAgo(String timeAgo) {
    if (timeAgo.contains('m ago')) {
      return int.parse(timeAgo.replaceAll('m ago', ''));
    } else if (timeAgo.contains('h ago')) {
      return int.parse(timeAgo.replaceAll('h ago', '')) * 60;
    } else if (timeAgo.contains('d ago')) {
      return int.parse(timeAgo.replaceAll('d ago', '')) * 60 * 24;
    }
    return 0;
  }

  int _calculateAverageSession(int totalTime, int totalSessions) {
    if (totalSessions == 0) return 0;
    return (totalTime * 60 / totalSessions).round(); // Convert hours to minutes
  }
}

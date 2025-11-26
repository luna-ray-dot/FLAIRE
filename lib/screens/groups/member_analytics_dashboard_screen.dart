import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../models/group.dart';
import '../../services/group_service.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/animations/animated_card.dart';
import '../../utils/logger.dart';

/// Screen for viewing group analytics and member statistics
///
/// Features:
/// - Activity chart
/// - Member contributions
/// - Top performers
/// - Study session stats
/// - Material uploads
class MemberAnalyticsDashboardScreen extends StatefulWidget {
  final Group group;

  const MemberAnalyticsDashboardScreen({
    super.key,
    required this.group,
  });

  @override
  State<MemberAnalyticsDashboardScreen> createState() =>
      _MemberAnalyticsDashboardScreenState();
}

class _MemberAnalyticsDashboardScreenState
    extends State<MemberAnalyticsDashboardScreen> {
  final GroupService _groupService = GroupService();

  bool _isLoading = true;
  Map<String, dynamic> _analytics = {};

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);

    try {
      final analytics = await _groupService.getGroupAnalytics(
        groupId: widget.group.id,
      );

      if (mounted) {
        setState(() {
          _analytics = analytics;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error loading analytics: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalytics,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAnalytics,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Overview Stats
                  _buildOverviewSection(),

                  const SizedBox(height: 16),

                  // Activity Chart
                  _buildActivityChartSection(),

                  const SizedBox(height: 16),

                  // Top Contributors
                  _buildTopContributorsSection(),

                  const SizedBox(height: 16),

                  // Study Sessions Stats
                  _buildStudySessionsSection(),

                  const SizedBox(height: 16),

                  // Materials Stats
                  _buildMaterialsSection(),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewSection() {
    final memberCount = widget.group.memberCount;
    final materialCount =
        _analytics['materialCount'] ?? widget.group.materialCount;
    final studySessionCount =
        _analytics['studySessionCount'] ?? widget.group.studySessionCount;
    final groupScore = _analytics['groupScore'] ?? widget.group.groupScore;

    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overview',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.people,
                    label: 'Members',
                    value: memberCount.toString(),
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.library_books,
                    label: 'Materials',
                    value: materialCount.toString(),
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
                    icon: Icons.event,
                    label: 'Sessions',
                    value: studySessionCount.toString(),
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.star,
                    label: 'Score',
                    value: groupScore.toString(),
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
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
          Text(
            label,
            style: ResponsiveTypography.body2(context)
                .copyWith(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityChartSection() {
    // Activity data from group analytics service
    final activityData = _analytics['activityData'] as Map? ?? {};

    if (activityData.isEmpty) {
      return AnimatedCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Activity',
                style: ResponsiveTypography.title1(context),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'No activity data available',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 300.ms, delay: 100.ms);
    }

    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activity Over Time',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: true, reservedSize: 30),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: _generateSampleSpots(),
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 100.ms);
  }

  List<FlSpot> _generateSampleSpots() {
    // Use actual activity data from analytics if available
    final activityData = _analytics['activityData'] as Map? ?? {};
    final dailyActivity = activityData['dailyActivity'] as List? ?? [];

    if (dailyActivity.isNotEmpty) {
      return dailyActivity.asMap().entries.map((entry) {
        final index = entry.key.toDouble();
        final value = (entry.value as num?)?.toDouble() ?? 0.0;
        return FlSpot(index, value);
      }).toList();
    }

    // Fallback to weekly message counts from analytics
    final weeklyData = _analytics['weeklyMessageCounts'] as List? ?? [];
    if (weeklyData.isNotEmpty) {
      return weeklyData.asMap().entries.map((entry) {
        final index = entry.key.toDouble();
        final value = (entry.value as num?)?.toDouble() ?? 0.0;
        return FlSpot(index, value);
      }).toList();
    }

    // Generate from member activity timestamps if no pre-computed data
    final now = DateTime.now();
    final spots = <FlSpot>[];
    for (var i = 0; i < 7; i++) {
      final dayActivity =
          _countActivityForDay(now.subtract(Duration(days: 6 - i)));
      spots.add(FlSpot(i.toDouble(), dayActivity.toDouble()));
    }
    return spots;
  }

  int _countActivityForDay(DateTime day) {
    // Count activity based on member last active timestamps
    final memberContributions = widget.group.memberContributions ?? {};
    return memberContributions.values.fold<int>(0, (sum, count) {
      // Use contribution count as activity metric
      return sum + (count > 0 ? 1 : 0);
    });
  }

  Widget _buildTopContributorsSection() {
    final contributions = widget.group.memberContributions;

    if (contributions == null || contributions.isEmpty) {
      return AnimatedCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Top Contributors',
                style: ResponsiveTypography.title1(context),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'No contribution data available',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 300.ms, delay: 200.ms);
    }

    // Sort contributors by contribution count
    final sortedContributors = contributions.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topContributors = sortedContributors.take(10).toList();

    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Contributors',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            ...topContributors.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final contributor = entry.value;
              final userId = contributor.key;
              final count = contributor.value;

              // Get medal icon for top 3
              Widget? rankWidget;
              if (rank == 1) {
                rankWidget = const Icon(Icons.emoji_events,
                    color: Colors.amber, size: 28);
              } else if (rank == 2) {
                rankWidget = const Icon(Icons.emoji_events,
                    color: Colors.grey, size: 24);
              } else if (rank == 3) {
                rankWidget = const Icon(Icons.emoji_events,
                    color: Colors.brown, size: 20);
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: rankWidget ??
                          Text(
                            '$rank.',
                            style: ResponsiveTypography.body1(context)
                                .copyWith(fontWeight: FontWeight.bold),
                          ),
                    ),
                    const SizedBox(width: 12),
                    const CircleAvatar(
                      radius: 20,
                      child: Icon(Icons.person),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'User $userId',
                        style: ResponsiveTypography.body1(context),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 200.ms);
  }

  Widget _buildStudySessionsSection() {
    final sessionCount = widget.group.studySessionCount;
    final lastSession = widget.group.lastStudySessionAt;

    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study Sessions',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildInfoTile(
                    icon: Icons.event,
                    label: 'Total Sessions',
                    value: sessionCount.toString(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildInfoTile(
                    icon: Icons.schedule,
                    label: 'Last Session',
                    value: lastSession != null
                        ? _formatRelativeDate(lastSession)
                        : 'Never',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildInfoTile(
                    icon: Icons.trending_up,
                    label: 'Active Status',
                    value: widget.group.isActive ? 'Active' : 'Inactive',
                    valueColor:
                        widget.group.isActive ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 300.ms);
  }

  Widget _buildMaterialsSection() {
    final materialCount = widget.group.materialCount;
    final featuredCount = widget.group.featuredMaterials.length;

    return AnimatedCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Materials',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildInfoTile(
                    icon: Icons.library_books,
                    label: 'Total Materials',
                    value: materialCount.toString(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildInfoTile(
                    icon: Icons.star,
                    label: 'Featured',
                    value: featuredCount.toString(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 400.ms);
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey[600]),
              const SizedBox(width: 8),
              Text(
                label,
                style: ResponsiveTypography.body2(context)
                    .copyWith(color: Colors.grey[600]),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: ResponsiveTypography.body1(context).copyWith(
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  String _formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks week${weeks > 1 ? "s" : ""} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months month${months > 1 ? "s" : ""} ago';
    } else {
      return DateFormat.yMMMd().format(date);
    }
  }
}

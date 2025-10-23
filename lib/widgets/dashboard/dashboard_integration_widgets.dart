import 'package:flutter/material.dart';
import '../../core/design/design_tokens.dart';
import '../../services/analytics_dashboard_integration_service.dart';
import '../../services/predictive_analytics_integration_service.dart';
import '../../services/ai_scheduler_integration_service.dart';
import '../../services/predictive_intervention_service.dart';
import '../../services/study_plan_service.dart';

/// Comprehensive analytics dashboard widget
class AnalyticsDashboard extends StatefulWidget {
  final String userId;

  const AnalyticsDashboard({
    super.key,
    required this.userId,
  });

  @override
  State<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends State<AnalyticsDashboard> {
  final _dashboardService = AnalyticsDashboardIntegrationService();
  bool _isLoading = true;
  Map<String, dynamic> _dashboardData = {};

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);

    final data = await _dashboardService.getCompleteDashboard(widget.userId);

    setState(() {
      _dashboardData = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final overview = _dashboardData['overview'] as Map<String, dynamic>? ?? {};
    final predictive =
        _dashboardData['predictive'] as Map<String, dynamic>? ?? {};
    final scheduler =
        _dashboardData['scheduler'] as Map<String, dynamic>? ?? {};
    final xpProgress =
        _dashboardData['xpProgress'] as Map<String, dynamic>? ?? {};
    final activityFeed = _dashboardData['activityFeed'] as List<dynamic>? ?? [];

    return RefreshIndicator(
      onRefresh: _loadDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Learning Dashboard',
              style: DesignTokens.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Your personalized learning analytics',
              style: DesignTokens.bodyMedium.copyWith(
                color: DesignTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 24),

            // Overview Cards
            _OverviewCards(overview: overview, xpProgress: xpProgress),
            const SizedBox(height: 24),

            // Performance Insights
            _PerformanceInsights(predictive: predictive),
            const SizedBox(height: 24),

            // Study Schedule
            _StudyScheduleWidget(scheduler: scheduler),
            const SizedBox(height: 24),

            // Activity Feed
            _ActivityFeedWidget(activities: activityFeed),
          ],
        ),
      ),
    );
  }
}

/// Overview metrics cards
class _OverviewCards extends StatelessWidget {
  final Map<String, dynamic> overview;
  final Map<String, dynamic> xpProgress;

  const _OverviewCards({
    required this.overview,
    required this.xpProgress,
  });

  @override
  Widget build(BuildContext context) {
    final accuracy = (overview['overallAccuracy'] ?? 0.0) as double;
    final todayMinutes = overview['todayStudyMinutes'] ?? 0;
    final weekMinutes = overview['weekStudyMinutes'] ?? 0;
    final currentLevel = xpProgress['currentLevel'] ?? 1;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _MetricCard(
          icon: '🎯',
          title: 'Accuracy',
          value: '${(accuracy * 100).toStringAsFixed(0)}%',
          color: accuracy >= 0.8 ? DesignTokens.success : DesignTokens.warning,
        ),
        _MetricCard(
          icon: '⏱️',
          title: 'Today',
          value: '${todayMinutes}m',
          color: DesignTokens.primary,
        ),
        _MetricCard(
          icon: '📅',
          title: 'This Week',
          value: '${(weekMinutes / 60).toStringAsFixed(1)}h',
          color: DesignTokens.secondary,
        ),
        _MetricCard(
          icon: '⭐',
          title: 'Level',
          value: '$currentLevel',
          color: DesignTokens.secondary,
        ),
      ],
    );
  }
}

/// Metric card widget
class _MetricCard extends StatelessWidget {
  final String icon;
  final String title;
  final String value;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text(
            value,
            style: DesignTokens.headlineMedium.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: DesignTokens.bodySmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Performance insights widget
class _PerformanceInsights extends StatelessWidget {
  final Map<String, dynamic> predictive;

  const _PerformanceInsights({required this.predictive});

  @override
  Widget build(BuildContext context) {
    final insights = predictive['insights'] as List<dynamic>? ?? [];

    if (insights.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.lightbulb_outline,
                    color: DesignTokens.warning),
                SizedBox(width: 8),
                Text(
                  'Performance Insights',
                  style: DesignTokens.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...insights.map((insight) {
              final data = insight as Map<String, dynamic>;
              return _InsightCard(
                icon: data['icon'] ?? '📊',
                title: data['title'] ?? '',
                value: data['value'] ?? '',
                sentiment: data['sentiment'] ?? 'neutral',
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Insight card widget
class _InsightCard extends StatelessWidget {
  final String icon;
  final String title;
  final String value;
  final String sentiment;

  const _InsightCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.sentiment,
  });

  Color _getSentimentColor() {
    switch (sentiment) {
      case 'positive':
        return DesignTokens.success;
      case 'negative':
        return DesignTokens.error;
      case 'warning':
        return DesignTokens.warning;
      default:
        return DesignTokens.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: DesignTokens.bodyMedium),
                Text(
                  value,
                  style: DesignTokens.titleSmall.copyWith(
                    color: _getSentimentColor(),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Study schedule widget
class _StudyScheduleWidget extends StatelessWidget {
  final Map<String, dynamic> scheduler;

  const _StudyScheduleWidget({required this.scheduler});

  @override
  Widget build(BuildContext context) {
    final hasActivePlan = scheduler['hasActivePlan'] ?? false;
    final recommendations =
        List<String>.from(scheduler['recommendations'] ?? []);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.calendar_today,
                        color: DesignTokens.primary),
                    SizedBox(width: 8),
                    Text(
                      'Study Schedule',
                      style: DesignTokens.titleMedium,
                    ),
                  ],
                ),
                if (hasActivePlan)
                  const Icon(Icons.check_circle,
                      color: DesignTokens.success, size: 20),
              ],
            ),
            const SizedBox(height: 16),
            if (!hasActivePlan)
              ElevatedButton.icon(
                onPressed: () {
                  // Navigate to create study plan
                },
                icon: const Icon(Icons.add),
                label: const Text('Create Study Plan'),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: recommendations.map((rec) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontSize: 16)),
                        Expanded(
                          child: Text(
                            rec,
                            style: DesignTokens.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

/// Activity feed widget
class _ActivityFeedWidget extends StatelessWidget {
  final List<dynamic> activities;

  const _ActivityFeedWidget({required this.activities});

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.history, color: DesignTokens.primary),
                SizedBox(width: 8),
                Text(
                  'Recent Activity',
                  style: DesignTokens.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...activities.take(10).map((activity) {
              final data = activity as Map<String, dynamic>;
              return _ActivityItem(data: data);
            }),
          ],
        ),
      ),
    );
  }
}

/// Activity item widget
class _ActivityItem extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ActivityItem({required this.data});

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = data['type'] ?? '';
    final icon = data['icon'] ?? '📋';
    final timestamp = data['timestamp'] as DateTime;

    String title;
    String subtitle;

    if (type == 'xp') {
      title = 'Earned ${data['xp']} XP';
      subtitle = data['event'] ?? 'Study activity';
    } else if (type == 'session') {
      title = '${data['subject']} study session';
      subtitle =
          '${data['duration']}min • ${(data['performance'] * 100).toStringAsFixed(0)}% performance';
    } else {
      title = 'Activity';
      subtitle = '';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: DesignTokens.bodyMedium),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: DesignTokens.bodySmall.copyWith(
                      color: DesignTokens.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            _formatTimestamp(timestamp),
            style: DesignTokens.bodySmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Intervention alerts widget
class InterventionAlertsWidget extends StatelessWidget {
  final String userId;

  const InterventionAlertsWidget({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Intervention>>(
      future: PredictiveInterventionService().getActiveInterventions(userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final interventions = snapshot.data!;
        final highPriority =
            interventions.where((i) => i.priority == 'high').toList();

        if (highPriority.isEmpty) {
          return const SizedBox.shrink();
        }

        return Card(
          elevation: 2,
          color: DesignTokens.error.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.warning, color: DesignTokens.error),
                    const SizedBox(width: 8),
                    Text(
                      'Action Required',
                      style: DesignTokens.titleMedium.copyWith(
                        color: DesignTokens.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...highPriority.map((intervention) {
                  return _InterventionCard(intervention: intervention);
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Intervention card widget
class _InterventionCard extends StatelessWidget {
  final Intervention intervention;

  const _InterventionCard({required this.intervention});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundPrimary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DesignTokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            intervention.title,
            style: DesignTokens.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            intervention.description,
            style: DesignTokens.bodySmall,
          ),
          if (intervention.actionItems.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...intervention.actionItems.take(3).map((action) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        action,
                        style: DesignTokens.bodySmall,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

/// Burnout risk indicator widget
class BurnoutRiskIndicator extends StatelessWidget {
  final String userId;

  const BurnoutRiskIndicator({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: PredictiveAnalyticsIntegrationService().getBurnoutRisk(userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!;
        final riskLevel = data['riskLevel'] ?? 'low';
        final score = (data['score'] ?? 0.0) as double;

        if (riskLevel == 'low') {
          return const SizedBox.shrink();
        }

        Color color;
        IconData icon;

        if (riskLevel == 'high') {
          color = DesignTokens.error;
          icon = Icons.warning;
        } else {
          color = DesignTokens.warning;
          icon = Icons.info_outline;
        }

        return Card(
          elevation: 2,
          color: color.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color),
                    const SizedBox(width: 8),
                    Text(
                      'Burnout Risk: ${riskLevel.toUpperCase()}',
                      style: DesignTokens.titleMedium.copyWith(color: color),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: score,
                  backgroundColor: color.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
                const SizedBox(height: 12),
                ...((data['recommendations'] as List<dynamic>?) ?? [])
                    .map((rec) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(fontSize: 16)),
                              Expanded(
                                child: Text(
                                  rec.toString(),
                                  style: DesignTokens.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ))
                    ,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Weekly schedule card widget
class WeeklyScheduleCard extends StatelessWidget {
  final String userId;

  const WeeklyScheduleCard({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: AISchedulerIntegrationService()
          .generateWeeklySchedule(userId: userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final data = snapshot.data!;
        final hasSchedule = data['hasSchedule'] ?? false;

        if (!hasSchedule) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.schedule,
                      size: 48, color: DesignTokens.textSecondary),
                  const SizedBox(height: 16),
                  Text(
                    data['message'] ?? 'No schedule available',
                    style: DesignTokens.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        final schedule = data['schedule'] as Map<String, dynamic>;

        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.calendar_view_week,
                        color: DesignTokens.primary),
                    SizedBox(width: 8),
                    Text(
                      'This Week\'s Schedule',
                      style: DesignTokens.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...schedule.entries.map((entry) {
                  final day = entry.key;
                  final tasks = entry.value as List<dynamic>;

                  if (tasks.isEmpty) return const SizedBox.shrink();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          day.toUpperCase(),
                          style: DesignTokens.labelMedium.copyWith(
                            color: DesignTokens.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...tasks.map((taskData) {
                          final task = taskData['task'] as StudyTask;
                          final time = taskData['suggestedTime'] as DateTime;

                          return Padding(
                            padding: const EdgeInsets.only(left: 12, bottom: 4),
                            child: Text(
                              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} - ${task.title} (${task.estimatedMinutes}min)',
                              style: DesignTokens.bodySmall,
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

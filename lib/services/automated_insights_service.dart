import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';
import 'advanced_reports_generation_service.dart';
import 'predictive_analytics_integration_service.dart';

/// Automated insights service
/// Handles automated delivery of insights, reports, and notifications
class AutomatedInsightsService {
  factory AutomatedInsightsService() => _instance;
  AutomatedInsightsService._internal();
  static final AutomatedInsightsService _instance =
      AutomatedInsightsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedReportsGenerationService _reportsService =
      AdvancedReportsGenerationService();
  final PredictiveAnalyticsIntegrationService _predictiveService =
      PredictiveAnalyticsIntegrationService();

  bool _isInitialized = false;
  Timer? _schedulerTimer;

  /// Initialize service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _reportsService.initialize();

      // Start automated scheduler
      _startScheduler();

      _isInitialized = true;
      Logger.info('Automated insights service initialized');
    } catch (e) {
      Logger.error('Error initializing automated insights service: $e');
      rethrow;
    }
  }

  /// Start the automated scheduler
  void _startScheduler() {
    // Check for scheduled insights every hour
    _schedulerTimer?.cancel();
    _schedulerTimer = Timer.periodic(const Duration(hours: 1), (_) {
      _processScheduledInsights();
    });

    Logger.info('Automated insights scheduler started');
  }

  /// Process scheduled insights
  Future<void> _processScheduledInsights() async {
    try {
      Logger.info('Processing scheduled insights');

      final now = DateTime.now();

      // Get all active schedules
      final schedules = await _firestore
          .collection('insight_schedules')
          .where('active', isEqualTo: true)
          .get();

      for (final doc in schedules.docs) {
        final schedule = InsightSchedule.fromMap(doc.data());

        if (_shouldTriggerSchedule(schedule, now)) {
          await _generateAndSendInsight(schedule);
          await _updateScheduleNextRun(doc.id, schedule);
        }
      }

      Logger.info('Scheduled insights processed');
    } catch (e) {
      Logger.error('Error processing scheduled insights: $e');
    }
  }

  /// Check if schedule should trigger
  bool _shouldTriggerSchedule(InsightSchedule schedule, DateTime now) {
    if (schedule.nextRun == null) return false;
    return now.isAfter(schedule.nextRun!);
  }

  /// Generate and send insight
  Future<void> _generateAndSendInsight(InsightSchedule schedule) async {
    try {
      Logger.info('Generating insight for schedule: ${schedule.id}');

      switch (schedule.type) {
        case 'weekly_summary':
          await _sendWeeklySummary(schedule.userId);
          break;
        case 'monthly_report':
          await _sendMonthlyReport(schedule.userId);
          break;
        case 'performance_alert':
          await _sendPerformanceAlert(schedule.userId);
          break;
        case 'goal_reminder':
          await _sendGoalReminder(schedule.userId);
          break;
        case 'achievement_digest':
          await _sendAchievementDigest(schedule.userId);
          break;
        default:
          Logger.warning('Unknown schedule type: ${schedule.type}');
      }

      Logger.info('Insight sent for schedule: ${schedule.id}');
    } catch (e) {
      Logger.error('Error generating insight: $e');
    }
  }

  /// Send weekly summary
  Future<void> _sendWeeklySummary(String userId) async {
    try {
      Logger.info('Sending weekly summary to: $userId');

      final endDate = DateTime.now();
      final startDate = endDate.subtract(const Duration(days: 7));

      // Generate weekly report
      final report = await _reportsService.generateCustomReport(
        userId: userId,
        templateId: 'weekly_summary',
        startDate: startDate,
        endDate: endDate,
      );

      // Extract key insights
      final insights = _extractWeeklyInsights(report);

      // Create notification
      await _createInsightNotification(
        userId: userId,
        title: 'Your Weekly Study Summary',
        message: insights['summary'] as String,
        type: 'weekly_summary',
        data: insights,
      );

      Logger.info('Weekly summary sent');
    } catch (e) {
      Logger.error('Error sending weekly summary: $e');
    }
  }

  /// Send monthly report
  Future<void> _sendMonthlyReport(String userId) async {
    try {
      Logger.info('Sending monthly report to: $userId');

      final endDate = DateTime.now();
      final startDate = DateTime(endDate.year, endDate.month - 1, endDate.day);

      // Generate monthly report
      final report = await _reportsService.generateCustomReport(
        userId: userId,
        templateId: 'monthly_progress',
        startDate: startDate,
        endDate: endDate,
      );

      // Extract key insights
      final insights = _extractMonthlyInsights(report);

      // Create notification
      await _createInsightNotification(
        userId: userId,
        title: 'Your Monthly Progress Report',
        message: insights['summary'] as String,
        type: 'monthly_report',
        data: insights,
      );

      Logger.info('Monthly report sent');
    } catch (e) {
      Logger.error('Error sending monthly report: $e');
    }
  }

  /// Send performance alert
  Future<void> _sendPerformanceAlert(String userId) async {
    try {
      Logger.info('Checking performance for alerts: $userId');

      // Get predictive insights (returns List<String>)
      final insights = await _predictiveService.getPerformanceInsights(userId);

      // Check for concerning keywords in insights
      final alerts = insights
          .where((insight) =>
              insight.toLowerCase().contains('burnout') ||
              insight.toLowerCase().contains('decline') ||
              insight.toLowerCase().contains('struggling'))
          .toList();

      if (alerts.isNotEmpty) {
        final message = alerts.join('\n');

        await _createInsightNotification(
          userId: userId,
          title: 'Performance Alert',
          message: message,
          type: 'performance_alert',
          data: {'alerts': alerts},
          priority: 'high',
        );

        Logger.info('Performance alert sent');
      }
    } catch (e) {
      Logger.error('Error sending performance alert: $e');
    }
  }

  /// Send goal reminder
  Future<void> _sendGoalReminder(String userId) async {
    try {
      Logger.info('Sending goal reminder to: $userId');

      // Get active goals
      final goals = await _firestore
          .collection('goals')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();

      if (goals.docs.isEmpty) return;

      // Check progress on goals
      final reminders = <Map<String, dynamic>>[];

      for (final doc in goals.docs) {
        final goal = doc.data();
        final progress = goal['progress'] as num? ?? 0;
        final target = goal['target'] as num? ?? 100;
        final deadline = (goal['deadline'] as Timestamp?)?.toDate();

        if (deadline != null && progress < target) {
          final daysLeft = deadline.difference(DateTime.now()).inDays;

          if (daysLeft <= 7 && daysLeft > 0) {
            reminders.add({
              'goalName': goal['name'],
              'progress': progress,
              'target': target,
              'daysLeft': daysLeft,
            });
          }
        }
      }

      if (reminders.isNotEmpty) {
        final message = _formatGoalReminders(reminders);

        await _createInsightNotification(
          userId: userId,
          title: 'Goal Progress Update',
          message: message,
          type: 'goal_reminder',
          data: {'reminders': reminders},
        );

        Logger.info('Goal reminder sent');
      }
    } catch (e) {
      Logger.error('Error sending goal reminder: $e');
    }
  }

  /// Send achievement digest
  Future<void> _sendAchievementDigest(String userId) async {
    try {
      Logger.info('Sending achievement digest to: $userId');

      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      // Get recent achievements
      final achievements = await _firestore
          .collection('achievements')
          .where('userId', isEqualTo: userId)
          .where('earnedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      if (achievements.docs.isEmpty) return;

      final achievementList =
          achievements.docs.map((doc) => doc.data()['name'] as String).toList();

      final message =
          'You earned ${achievementList.length} achievement(s) this week: ${achievementList.join(', ')}';

      await _createInsightNotification(
        userId: userId,
        title: 'Weekly Achievements',
        message: message,
        type: 'achievement_digest',
        data: {'achievements': achievementList},
      );

      Logger.info('Achievement digest sent');
    } catch (e) {
      Logger.error('Error sending achievement digest: $e');
    }
  }

  /// Extract weekly insights from report
  Map<String, dynamic> _extractWeeklyInsights(GeneratedReport report) {
    final data = report.data;

    final studyTime = data['study_time'] as Map<String, dynamic>? ?? {};
    final performance =
        data['performance_metrics'] as Map<String, dynamic>? ?? {};

    final totalMinutes = studyTime['totalMinutes'] as num? ?? 0;
    final accuracy = performance['averageAccuracy'] as num? ?? 0;
    final sessions = studyTime['sessionCount'] as num? ?? 0;

    return {
      'summary':
          'This week you studied for ${(totalMinutes / 60).toStringAsFixed(1)} hours across $sessions sessions with ${(accuracy * 100).toStringAsFixed(1)}% accuracy.',
      'totalMinutes': totalMinutes,
      'accuracy': accuracy,
      'sessions': sessions,
    };
  }

  /// Extract monthly insights from report
  Map<String, dynamic> _extractMonthlyInsights(GeneratedReport report) {
    final data = report.data;

    final studyTime = data['study_time'] as Map<String, dynamic>? ?? {};
    final performance =
        data['performance_metrics'] as Map<String, dynamic>? ?? {};

    final totalMinutes = studyTime['totalMinutes'] as num? ?? 0;
    final accuracy = performance['averageAccuracy'] as num? ?? 0;
    final sessions = studyTime['sessionCount'] as num? ?? 0;

    return {
      'summary':
          'This month you completed $sessions study sessions, totaling ${(totalMinutes / 60).toStringAsFixed(1)} hours with ${(accuracy * 100).toStringAsFixed(1)}% accuracy.',
      'totalMinutes': totalMinutes,
      'accuracy': accuracy,
      'sessions': sessions,
    };
  }

  /// Format goal reminders
  String _formatGoalReminders(List<Map<String, dynamic>> reminders) {
    if (reminders.length == 1) {
      final reminder = reminders[0];
      return 'Your goal "${reminder['goalName']}" is due in ${reminder['daysLeft']} days. Current progress: ${reminder['progress']}/${reminder['target']}';
    }

    return 'You have ${reminders.length} goals approaching their deadlines.';
  }

  /// Create insight notification
  Future<void> _createInsightNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    required Map<String, dynamic> data,
    String priority = 'normal',
  }) async {
    try {
      // Store in Firestore for persistence
      await _firestore.collection('notifications').add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'priority': priority,
        'data': data,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send push notification via NotificationIntegration
      await NotificationIntegration.aiInsightAvailable(
        userId: userId,
        insightTitle: title,
        insightId: data['insightId']?.toString() ??
            'insight_${DateTime.now().millisecondsSinceEpoch}',
      );

      Logger.info('Insight notification created: $type');
    } catch (e) {
      Logger.error('Error creating insight notification: $e');
    }
  }

  /// Update schedule next run time
  Future<void> _updateScheduleNextRun(
    String scheduleId,
    InsightSchedule schedule,
  ) async {
    try {
      final nextRun = _calculateNextRun(schedule);

      await _firestore.collection('insight_schedules').doc(scheduleId).update({
        'nextRun': Timestamp.fromDate(nextRun),
        'lastRun': FieldValue.serverTimestamp(),
      });

      Logger.info('Schedule updated: $scheduleId');
    } catch (e) {
      Logger.error('Error updating schedule: $e');
    }
  }

  /// Calculate next run time based on frequency
  DateTime _calculateNextRun(InsightSchedule schedule) {
    final now = DateTime.now();

    switch (schedule.frequency) {
      case 'daily':
        return now.add(const Duration(days: 1));
      case 'weekly':
        return now.add(const Duration(days: 7));
      case 'monthly':
        return DateTime(now.year, now.month + 1, now.day);
      default:
        return now.add(const Duration(days: 1));
    }
  }

  /// Create new insight schedule
  Future<void> createSchedule({
    required String userId,
    required String type,
    required String frequency,
    bool active = true,
  }) async {
    try {
      final schedule = InsightSchedule(
        id: '',
        userId: userId,
        type: type,
        frequency: frequency,
        active: active,
        nextRun: _calculateNextRun(
          InsightSchedule(
            id: '',
            userId: userId,
            type: type,
            frequency: frequency,
            active: active,
            nextRun: null,
            lastRun: null,
          ),
        ),
        lastRun: null,
      );

      await _firestore.collection('insight_schedules').add(schedule.toMap());

      Logger.info('Insight schedule created: $type');
    } catch (e) {
      Logger.error('Error creating schedule: $e');
      rethrow;
    }
  }

  /// Get user's schedules
  Future<List<InsightSchedule>> getUserSchedules(String userId) async {
    try {
      final schedules = await _firestore
          .collection('insight_schedules')
          .where('userId', isEqualTo: userId)
          .get();

      return schedules.docs
          .map((doc) => InsightSchedule.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting user schedules: $e');
      return [];
    }
  }

  /// Update schedule
  Future<void> updateSchedule(String scheduleId, {bool? active}) async {
    try {
      final updates = <String, dynamic>{};
      if (active != null) updates['active'] = active;

      await _firestore
          .collection('insight_schedules')
          .doc(scheduleId)
          .update(updates);

      Logger.info('Schedule updated: $scheduleId');
    } catch (e) {
      Logger.error('Error updating schedule: $e');
      rethrow;
    }
  }

  /// Delete schedule
  Future<void> deleteSchedule(String scheduleId) async {
    try {
      await _firestore.collection('insight_schedules').doc(scheduleId).delete();

      Logger.info('Schedule deleted: $scheduleId');
    } catch (e) {
      Logger.error('Error deleting schedule: $e');
      rethrow;
    }
  }

  /// Dispose service
  void dispose() {
    _schedulerTimer?.cancel();
    _isInitialized = false;
  }

  /// Get recent insights for a user
  ///
  /// Fetches insights/notifications that have been generated
  /// for the user within a specified limit
  Future<List<Map<String, dynamic>>> getRecentInsights(
    String userId, {
    int limit = 10,
  }) async {
    try {
      Logger.info('Fetching recent insights for user: $userId (limit: $limit)');

      // Query recent notifications/insights
      final querySnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      // Convert to list of maps
      final insights = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] as String? ?? '',
          'message': data['message'] as String? ?? '',
          'type': data['type'] as String? ?? 'general',
          'priority': data['priority'] as String? ?? 'normal',
          'data': data['data'] as Map<String, dynamic>? ?? {},
          'read': data['read'] as bool? ?? false,
          'createdAt':
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        };
      }).toList();

      // Return real insights or empty list
      if (insights.isEmpty) {
        Logger.info('No insights found in Firestore - user has no data yet');
      } else {
        Logger.info('Retrieved ${insights.length} recent insights');
      }

      return insights;
    } catch (e) {
      Logger.error('Error fetching recent insights: $e');

      // Return empty list on error - UI will show error state
      return [];
    }
  }
}

/// Insight schedule model
class InsightSchedule {
  final String id;
  final String userId;
  final String
      type; // 'weekly_summary', 'monthly_report', 'performance_alert', 'goal_reminder', 'achievement_digest'
  final String frequency; // 'daily', 'weekly', 'monthly'
  final bool active;
  final DateTime? nextRun;
  final DateTime? lastRun;

  InsightSchedule({
    required this.id,
    required this.userId,
    required this.type,
    required this.frequency,
    required this.active,
    this.nextRun,
    this.lastRun,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'frequency': frequency,
      'active': active,
      'nextRun': nextRun != null ? Timestamp.fromDate(nextRun!) : null,
      'lastRun': lastRun != null ? Timestamp.fromDate(lastRun!) : null,
    };
  }

  factory InsightSchedule.fromMap(Map<String, dynamic> map) {
    return InsightSchedule(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String,
      type: map['type'] as String,
      frequency: map['frequency'] as String,
      active: map['active'] as bool,
      nextRun: (map['nextRun'] as Timestamp?)?.toDate(),
      lastRun: (map['lastRun'] as Timestamp?)?.toDate(),
    );
  }
}

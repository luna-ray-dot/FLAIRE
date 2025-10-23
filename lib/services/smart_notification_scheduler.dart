import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/enhanced_analytics_service.dart';
import '../services/error_tracking_service.dart';

/// AI-powered smart notification scheduler
/// Analyzes user behavior to predict optimal notification times
class SmartNotificationScheduler {
  static final SmartNotificationScheduler _instance =
      SmartNotificationScheduler._internal();
  factory SmartNotificationScheduler() => _instance;
  SmartNotificationScheduler._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final EnhancedAnalyticsService _analytics = EnhancedAnalyticsService();
  final ErrorTrackingService _errorTracking = ErrorTrackingService();

  // Cache for user's optimal times
  Map<String, List<DateTime>>? _cachedOptimalTimes;
  DateTime? _cacheExpiry;

  /// Get user's optimal notification times based on study patterns
  Future<List<DateTime>> getOptimalNotificationTimes(String userId) async {
    try {
      // Check cache
      if (_cachedOptimalTimes != null &&
          _cacheExpiry != null &&
          DateTime.now().isBefore(_cacheExpiry!)) {
        return _cachedOptimalTimes![userId] ??
            await _calculateOptimalTimes(userId);
      }

      // Calculate fresh optimal times
      final times = await _calculateOptimalTimes(userId);

      // Cache for 1 hour
      _cachedOptimalTimes = {userId: times};
      _cacheExpiry = DateTime.now().add(const Duration(hours: 1));

      return times;
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Smart notification scheduling',
        category: 'notifications',
      );

      // Fallback to default times
      return _getDefaultTimes();
    }
  }

  /// Calculate optimal times based on user's study history
  Future<List<DateTime>> _calculateOptimalTimes(String userId) async {
    try {
      // Get user's study session history (last 30 days)
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final sessionsSnapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startedAt', isGreaterThan: thirtyDaysAgo)
          .orderBy('startedAt', descending: true)
          .limit(100)
          .get();

      if (sessionsSnapshot.docs.isEmpty) {
        return _getDefaultTimes();
      }

      // Analyze session patterns
      final hourFrequency = <int, int>{};
      final dayOfWeekFrequency = <int, int>{};

      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final startedAt = (data['startedAt'] as Timestamp).toDate();

        // Count hour frequency
        hourFrequency[startedAt.hour] =
            (hourFrequency[startedAt.hour] ?? 0) + 1;

        // Count day of week frequency
        dayOfWeekFrequency[startedAt.weekday] =
            (dayOfWeekFrequency[startedAt.weekday] ?? 0) + 1;
      }

      // Find top 3 hours with most activity
      final topHours = hourFrequency.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final optimalHours = topHours.take(3).map((e) => e.key).toList();

      // Generate notification times for next 7 days
      final times = <DateTime>[];
      final now = DateTime.now();

      for (int day = 0; day < 7; day++) {
        final targetDate = now.add(Duration(days: day));

        // Only add times for days user typically studies
        if (dayOfWeekFrequency[targetDate.weekday] != null &&
            dayOfWeekFrequency[targetDate.weekday]! > 0) {
          for (var hour in optimalHours) {
            final notificationTime = DateTime(
              targetDate.year,
              targetDate.month,
              targetDate.day,
              hour,
              0,
            );

            // Only add future times
            if (notificationTime.isAfter(now)) {
              times.add(notificationTime);
            }
          }
        }
      }

      // If no optimal times found, use defaults
      if (times.isEmpty) {
        return _getDefaultTimes();
      }

      // Track that we used smart scheduling
      await _analytics.trackScreenView(
        'Smart Notification Scheduling',
        'SmartNotificationScheduler',
      );

      return times;
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Calculating optimal notification times',
        category: 'notifications',
      );
      return _getDefaultTimes();
    }
  }

  /// Get default notification times (fallback)
  List<DateTime> _getDefaultTimes() {
    final times = <DateTime>[];
    final now = DateTime.now();

    // Default study reminder times: 9 AM, 2 PM, 7 PM for next 7 days
    final defaultHours = [9, 14, 19];

    for (int day = 0; day < 7; day++) {
      final targetDate = now.add(Duration(days: day));

      // Skip weekends for default schedule
      if (targetDate.weekday == DateTime.saturday ||
          targetDate.weekday == DateTime.sunday) {
        continue;
      }

      for (var hour in defaultHours) {
        final notificationTime = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          hour,
          0,
        );

        if (notificationTime.isAfter(now)) {
          times.add(notificationTime);
        }
      }
    }

    return times;
  }

  /// Schedule smart study reminder
  Future<void> scheduleStudyReminder({
    required String userId,
    String? deckId,
    String? subject,
  }) async {
    try {
      final optimalTimes = await getOptimalNotificationTimes(userId);

      // Schedule notification for the next optimal time
      if (optimalTimes.isNotEmpty) {
        final nextTime = optimalTimes.first;

        await _firestore.collection('scheduled_notifications').add({
          'userId': userId,
          'type': 'study_reminder',
          'scheduledFor': Timestamp.fromDate(nextTime),
          'title': '📚 Time to Study!',
          'body': subject != null
              ? 'Your $subject flashcards are waiting'
              : 'Ready to continue your learning streak?',
          'data': {
            'deckId': deckId,
            'subject': subject,
            'smartScheduled': true,
          },
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
        });

        // Track smart scheduling
        await _firestore.collection('analytics_events').add({
          'event_name': 'smart_notification_scheduled',
          'parameters': {
            'scheduled_for': nextTime.toIso8601String(),
            'type': 'study_reminder',
            'confidence': _calculateConfidence(optimalTimes),
          },
          'user_id': userId,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Scheduling smart study reminder',
        category: 'notifications',
      );
    }
  }

  /// Schedule re-engagement notification for inactive users
  Future<void> scheduleReEngagementCampaign(String userId) async {
    try {
      // Get user's last activity
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return;

      final lastActive =
          (userDoc.data()!['lastActive'] as Timestamp?)?.toDate();
      if (lastActive == null) return;

      final daysSinceActive = DateTime.now().difference(lastActive).inDays;

      // Trigger re-engagement based on inactivity duration
      String title, body;
      int daysUntilNotification;

      if (daysSinceActive >= 30) {
        // 30+ days inactive - urgent re-engagement
        title = '🎯 We Miss You!';
        body =
            'Your study streak is waiting! Come back and unlock new achievements.';
        daysUntilNotification = 1;
      } else if (daysSinceActive >= 14) {
        // 14-29 days inactive - moderate re-engagement
        title = '📚 Your Flashcards Miss You';
        body = 'Keep your learning momentum going! Study just 5 minutes today.';
        daysUntilNotification = 2;
      } else if (daysSinceActive >= 7) {
        // 7-13 days inactive - gentle reminder
        title = '🌟 Continue Your Journey';
        body =
            'You were making great progress! Let\'s pick up where you left off.';
        daysUntilNotification = 3;
      } else {
        // Still active, no re-engagement needed
        return;
      }

      // Schedule re-engagement notification
      final scheduledFor =
          DateTime.now().add(Duration(days: daysUntilNotification));

      await _firestore.collection('scheduled_notifications').add({
        'userId': userId,
        'type': 're_engagement',
        'scheduledFor': Timestamp.fromDate(scheduledFor),
        'title': title,
        'body': body,
        'data': {
          'campaign': 're_engagement',
          'inactiveDays': daysSinceActive,
          'priority': daysSinceActive >= 30 ? 'high' : 'normal',
        },
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      // Track re-engagement campaign
      await _firestore.collection('analytics_events').add({
        'event_name': 're_engagement_scheduled',
        'parameters': {
          'inactive_days': daysSinceActive,
          'scheduled_for': scheduledFor.toIso8601String(),
        },
        'user_id': userId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Scheduling re-engagement campaign',
        category: 'notifications',
      );
    }
  }

  /// Schedule achievement unlock notification with optimal timing
  Future<void> scheduleAchievementNotification({
    required String userId,
    required String achievementId,
    required String achievementName,
    required int pointsEarned,
  }) async {
    try {
      // Send immediately if user just earned it
      await _firestore.collection('scheduled_notifications').add({
        'userId': userId,
        'type': 'achievement_unlocked',
        'scheduledFor': Timestamp.now(),
        'title': '🏆 Achievement Unlocked!',
        'body': '$achievementName (+$pointsEarned pts)',
        'data': {
          'achievementId': achievementId,
          'achievementName': achievementName,
          'pointsEarned': pointsEarned,
          'imageUrl': 'achievements/$achievementId.png',
        },
        'priority': 'high',
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Scheduling achievement notification',
        category: 'notifications',
      );
    }
  }

  /// Schedule daily streak reminder
  Future<void> scheduleDailyStreakReminder(
      String userId, int currentStreak) async {
    try {
      final optimalTimes = await getOptimalNotificationTimes(userId);

      if (optimalTimes.isEmpty) return;

      // Find the best time for tomorrow's reminder
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowTimes = optimalTimes
          .where((t) =>
              t.year == tomorrow.year &&
              t.month == tomorrow.month &&
              t.day == tomorrow.day)
          .toList();

      if (tomorrowTimes.isEmpty) return;

      final scheduledFor = tomorrowTimes.first;

      await _firestore.collection('scheduled_notifications').add({
        'userId': userId,
        'type': 'daily_streak_reminder',
        'scheduledFor': Timestamp.fromDate(scheduledFor),
        'title': '🔥 Don\'t Break Your Streak!',
        'body':
            'You\'re on a $currentStreak day streak. Study today to keep it going!',
        'data': {
          'currentStreak': currentStreak,
          'smartScheduled': true,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Scheduling daily streak reminder',
        category: 'notifications',
      );
    }
  }

  /// Calculate confidence score for optimal time prediction
  double _calculateConfidence(List<DateTime> optimalTimes) {
    // Confidence based on number of data points
    if (optimalTimes.length >= 15) return 0.9;
    if (optimalTimes.length >= 10) return 0.7;
    if (optimalTimes.length >= 5) return 0.5;
    return 0.3;
  }

  /// Get user's notification preferences
  Future<Map<String, dynamic>> getUserNotificationPreferences(
      String userId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('notifications')
          .get();

      if (!doc.exists) {
        return _getDefaultPreferences();
      }

      return doc.data() ?? _getDefaultPreferences();
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Getting user notification preferences',
        category: 'notifications',
      );
      return _getDefaultPreferences();
    }
  }

  Map<String, dynamic> _getDefaultPreferences() {
    return {
      'enabled': true,
      'study_reminders': true,
      'achievements': true,
      're_engagement': true,
      'streak_reminders': true,
      'quiet_hours_enabled': false,
      'quiet_hours_start': 22, // 10 PM
      'quiet_hours_end': 8, // 8 AM
    };
  }

  /// Process pending notifications (called by Cloud Function or background task)
  Future<void> processPendingNotifications() async {
    try {
      final now = DateTime.now();

      final snapshot = await _firestore
          .collection('scheduled_notifications')
          .where('status', isEqualTo: 'pending')
          .where('scheduledFor', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .limit(50)
          .get();

      for (var doc in snapshot.docs) {
        try {
          // Send notification via FCM or local notification service
          // This would integrate with NotificationService

          // Mark as sent
          await doc.reference.update({
            'status': 'sent',
            'sentAt': FieldValue.serverTimestamp(),
          });
        } catch (e, stack) {
          // Mark as failed
          await doc.reference.update({
            'status': 'failed',
            'error': e.toString(),
            'failedAt': FieldValue.serverTimestamp(),
          });

          _errorTracking.recordError(
            error: e,
            stackTrace: stack,
            context: 'Processing notification: ${doc.id}',
            category: 'notifications',
          );
        }
      }
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Processing pending notifications',
        category: 'notifications',
      );
    }
  }

  /// Clear cache (useful for testing)
  void clearCache() {
    _cachedOptimalTimes = null;
    _cacheExpiry = null;
  }
}

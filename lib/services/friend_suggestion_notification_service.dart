import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../services/sound_service.dart';
import '../services/haptic_feedback_service.dart';
import '../widgets/notifications/in_app_notification_overlay.dart';

/// Enterprise-grade notification service for Friend Suggestions AI
///
/// Handles:
/// - In-app notifications with sound and haptic feedback
/// - Push notifications (daily digest only)
/// - Smart frequency capping (no spam)
/// - User engagement tracking
/// - A/B testing support
class FriendSuggestionNotificationService {
  static final FriendSuggestionNotificationService _instance =
      FriendSuggestionNotificationService._internal();

  factory FriendSuggestionNotificationService() => _instance;

  FriendSuggestionNotificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SoundService _soundService = SoundService();
  final HapticFeedbackService _hapticService = HapticFeedbackService();

  // Notification frequency caps (prevent spam)
  static const int maxPushPerDay = 1;
  static const int maxInAppPerSession = 3;
  static const Duration minTimeBetweenNotifications = Duration(hours: 4);

  // Track notification state
  int _inAppNotificationsThisSession = 0;
  DateTime? _lastNotificationTime;

  /// Show in-app notification when new high-quality suggestions are available
  Future<void> notifyNewSuggestions({
    required BuildContext context,
    required int count,
    int? perfectMatchCount,
  }) async {
    if (!_shouldShowInAppNotification()) return;

    try {
      String title;
      String message;

      if (perfectMatchCount != null && perfectMatchCount > 0) {
        title = '⭐ Perfect Matches Found!';
        message =
            '$perfectMatchCount perfect match${perfectMatchCount > 1 ? 'es' : ''} waiting for you';
        _soundService
            .playAchievementUnlock(); // Special sound for perfect matches
      } else {
        title = '🎯 New Friend Suggestions';
        message =
            '$count new study partner${count > 1 ? 's' : ''} match your interests';
        _soundService.playFriendChallenge();
      }

      _hapticService.notification();

      InAppNotificationOverlay().showSuccess(
        context,
        title: title,
        message: message,
        duration: const Duration(seconds: 4),
      );

      _inAppNotificationsThisSession++;
      _lastNotificationTime = DateTime.now();

      // Log analytics
      await _logNotificationEvent('new_suggestions_shown', {
        'count': count,
        'perfectMatchCount': perfectMatchCount ?? 0,
      });
    } catch (e) {
      Logger.error('Error showing new suggestions notification: $e');
    }
  }

  /// Show success notification when friend request is sent
  Future<void> notifyFriendRequestSent({
    required BuildContext context,
    required String friendName,
    required double matchScore,
  }) async {
    try {
      _soundService.playFriendOnline(); // Success sound
      _hapticService.success();

      String emoji = matchScore >= 0.9
          ? '⭐'
          : matchScore >= 0.8
              ? '✨'
              : '👍';

      InAppNotificationOverlay().showSuccess(
        context,
        title: '$emoji Friend Request Sent!',
        message: 'Sent to $friendName • ${(matchScore * 100).toInt()}% match',
        duration: const Duration(seconds: 3),
      );

      await _logNotificationEvent('friend_request_sent', {
        'friendName': friendName,
        'matchScore': matchScore,
      });
    } catch (e) {
      Logger.error('Error showing friend request sent notification: $e');
    }
  }

  /// Show notification when suggestion is dismissed
  Future<void> notifySuggestionDismissed({
    required BuildContext context,
    required String friendName,
  }) async {
    try {
      _soundService.playSwipe(); // Subtle swipe sound
      _hapticService.mediumImpact();

      InAppNotificationOverlay().showInfo(
        context,
        title: '👋 Suggestion Removed',
        message: '$friendName won\'t be suggested again',
        duration: const Duration(seconds: 2),
      );

      await _logNotificationEvent('suggestion_dismissed', {
        'friendName': friendName,
      });
    } catch (e) {
      Logger.error('Error showing dismissal notification: $e');
    }
  }

  /// Show notification when a suggested friend accepts your request
  Future<void> notifySuggestedFriendAccepted({
    required BuildContext context,
    required String friendName,
    required double matchScore,
  }) async {
    if (!_shouldShowInAppNotification()) return;

    try {
      _soundService.playLevelUp(); // Celebration sound
      _hapticService.success();

      InAppNotificationOverlay().showSuccess(
        context,
        title: '🎉 Connection Successful!',
        message:
            '$friendName accepted your request • ${(matchScore * 100).toInt()}% match confirmed!',
        duration: const Duration(seconds: 4),
      );

      _inAppNotificationsThisSession++;
      _lastNotificationTime = DateTime.now();

      await _logNotificationEvent('suggested_friend_accepted', {
        'friendName': friendName,
        'matchScore': matchScore,
      });
    } catch (e) {
      Logger.error('Error showing friend accepted notification: $e');
    }
  }

  /// Show notification when mutual friends connect with a suggestion
  Future<void> notifyMutualFriendConnection({
    required BuildContext context,
    required String suggestionName,
    required List<String> mutualFriendNames,
  }) async {
    if (!_shouldShowInAppNotification()) return;

    try {
      _soundService.playFriendOnline();
      _hapticService.notification();

      final friendList = mutualFriendNames.take(2).join(' and ');
      final othersCount = mutualFriendNames.length - 2;
      final others = othersCount > 0
          ? ' +$othersCount other${othersCount > 1 ? 's' : ''}'
          : '';

      InAppNotificationOverlay().showInfo(
        context,
        title: '👥 Trending Connection',
        message: '$friendList$others connected with $suggestionName',
        duration: const Duration(seconds: 4),
      );

      _inAppNotificationsThisSession++;
      _lastNotificationTime = DateTime.now();

      await _logNotificationEvent('mutual_friend_connection', {
        'suggestionName': suggestionName,
        'mutualFriendCount': mutualFriendNames.length,
      });
    } catch (e) {
      Logger.error('Error showing mutual friend connection notification: $e');
    }
  }

  /// Show reminder notification if user hasn't checked suggestions in a while
  Future<void> notifyUncheckSuggestionsReminder({
    required BuildContext context,
    required int daysUnchecked,
    required int newSuggestionsCount,
  }) async {
    if (!_shouldShowInAppNotification()) return;

    try {
      _soundService.playSound('notification');
      _hapticService.mediumImpact();

      InAppNotificationOverlay().showInfo(
        context,
        title: '💭 Friend Suggestions Waiting',
        message:
            '$newSuggestionsCount new matches in the past $daysUnchecked days',
        duration: const Duration(seconds: 4),
      );

      _inAppNotificationsThisSession++;
      _lastNotificationTime = DateTime.now();

      await _logNotificationEvent('unchecked_reminder', {
        'daysUnchecked': daysUnchecked,
        'newSuggestionsCount': newSuggestionsCount,
      });
    } catch (e) {
      Logger.error('Error showing reminder notification: $e');
    }
  }

  /// Show notification with social proof (FOMO)
  Future<void> notifySocialProof({
    required BuildContext context,
    required int connectionsToday,
  }) async {
    if (!_shouldShowInAppNotification()) return;

    try {
      _soundService.playSound('notification');
      _hapticService.mediumImpact();

      InAppNotificationOverlay().showInfo(
        context,
        title: '🔥 Active Community',
        message: '$connectionsToday students found study partners today!',
        duration: const Duration(seconds: 3),
      );

      _inAppNotificationsThisSession++;
      _lastNotificationTime = DateTime.now();

      await _logNotificationEvent('social_proof', {
        'connectionsToday': connectionsToday,
      });
    } catch (e) {
      Logger.error('Error showing social proof notification: $e');
    }
  }

  /// Show badge count on Suggestions tab
  Future<int> getSuggestionsBadgeCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('userSuggestions')
          .doc(userId)
          .collection('suggestions')
          .where('viewed', isEqualTo: false)
          .where('dismissed', isEqualTo: false)
          .where('matchScore', isGreaterThanOrEqualTo: 0.7)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      Logger.error('Error getting badge count: $e');
      return 0;
    }
  }

  /// Mark suggestions as viewed (clears badge)
  Future<void> markSuggestionsAsViewed(String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('userSuggestions')
          .doc(userId)
          .collection('suggestions')
          .where('viewed', isEqualTo: false)
          .get();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference,
            {'viewed': true, 'viewedAt': FieldValue.serverTimestamp()});
      }

      await batch.commit();
    } catch (e) {
      Logger.error('Error marking suggestions as viewed: $e');
    }
  }

  /// Schedule daily digest notification (Cloud Function trigger)
  Future<void> scheduleDailyDigest({
    required String userId,
    required int newSuggestionsCount,
    required int perfectMatchCount,
  }) async {
    try {
      // Check if user has enabled notifications
      final userPrefs = await _firestore
          .collection('users')
          .doc(userId)
          .collection('preferences')
          .doc('notifications')
          .get();

      final enabled = userPrefs.data()?['friendSuggestions'] ?? true;
      if (!enabled) return;

      // Check frequency cap
      final lastPush = await _getLastPushNotificationTime(userId);
      if (lastPush != null &&
          DateTime.now().difference(lastPush) < const Duration(hours: 20)) {
        return; // Don't spam
      }

      // Schedule push notification
      await _firestore.collection('scheduledNotifications').add({
        'userId': userId,
        'type': 'friend_suggestions_daily_digest',
        'title': perfectMatchCount > 0
            ? '⭐ $perfectMatchCount Perfect Matches Found!'
            : '🎯 New Friend Suggestions',
        'body': perfectMatchCount > 0
            ? '$perfectMatchCount perfect matches + ${newSuggestionsCount - perfectMatchCount} more suggestions'
            : '$newSuggestionsCount new study partners match your interests',
        'data': {
          'route': '/social/friend-suggestions',
          'newCount': newSuggestionsCount,
          'perfectCount': perfectMatchCount,
        },
        'scheduledFor': _getOptimalNotificationTime(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _logNotificationEvent('daily_digest_scheduled', {
        'newCount': newSuggestionsCount,
        'perfectCount': perfectMatchCount,
      });
    } catch (e) {
      Logger.error('Error scheduling daily digest: $e');
    }
  }

  /// Reset session counter (call on app restart)
  void resetSessionCounter() {
    _inAppNotificationsThisSession = 0;
  }

  /// Check if should show in-app notification (frequency cap)
  bool _shouldShowInAppNotification() {
    // Check session limit
    if (_inAppNotificationsThisSession >= maxInAppPerSession) {
      return false;
    }

    // Check time limit
    if (_lastNotificationTime != null) {
      final timeSince = DateTime.now().difference(_lastNotificationTime!);
      if (timeSince < minTimeBetweenNotifications) {
        return false;
      }
    }

    return true;
  }

  /// Get last push notification time
  Future<DateTime?> _getLastPushNotificationTime(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notificationHistory')
          .where('type', isEqualTo: 'friend_suggestions')
          .orderBy('sentAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      final timestamp = snapshot.docs.first.data()['sentAt'] as Timestamp?;
      return timestamp?.toDate();
    } catch (e) {
      Logger.error('Error getting last push time: $e');
      return null;
    }
  }

  /// Get optimal notification time (4pm-9pm user's local time)
  DateTime _getOptimalNotificationTime() {
    final now = DateTime.now();
    var scheduled =
        DateTime(now.year, now.month, now.day, 18, 0); // 6 PM default

    // If already past 6 PM today, schedule for tomorrow
    if (now.hour >= 18) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    return scheduled;
  }

  /// Log notification event for analytics
  Future<void> _logNotificationEvent(
      String event, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('analyticsEvents').add({
        'event': 'friend_suggestions_notification_$event',
        'data': data,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging notification event: $e');
    }
  }

  /// Get notification preferences for user
  Future<Map<String, bool>> getNotificationPreferences(String userId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('preferences')
          .doc('notifications')
          .get();

      return {
        'dailyDigest': doc.data()?['friendSuggestionsDailyDigest'] ?? true,
        'perfectMatches':
            doc.data()?['friendSuggestionsPerfectMatches'] ?? true,
        'mutualConnections':
            doc.data()?['friendSuggestionsMutualConnections'] ?? true,
        'weeklyReminder':
            doc.data()?['friendSuggestionsWeeklyReminder'] ?? false,
        'socialProof': doc.data()?['friendSuggestionsSocialProof'] ?? false,
      };
    } catch (e) {
      Logger.error('Error getting notification preferences: $e');
      return {
        'dailyDigest': true,
        'perfectMatches': true,
        'mutualConnections': true,
        'weeklyReminder': false,
        'socialProof': false,
      };
    }
  }

  /// Update notification preferences
  Future<void> updateNotificationPreferences(
    String userId,
    Map<String, bool> preferences,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('preferences')
          .doc('notifications')
          .set({
        'friendSuggestionsDailyDigest': preferences['dailyDigest'] ?? true,
        'friendSuggestionsPerfectMatches':
            preferences['perfectMatches'] ?? true,
        'friendSuggestionsMutualConnections':
            preferences['mutualConnections'] ?? true,
        'friendSuggestionsWeeklyReminder':
            preferences['weeklyReminder'] ?? false,
        'friendSuggestionsSocialProof': preferences['socialProof'] ?? false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info('Notification preferences updated successfully');
    } catch (e) {
      Logger.error('Error updating notification preferences: $e');
      rethrow;
    }
  }
}

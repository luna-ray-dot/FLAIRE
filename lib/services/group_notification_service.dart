import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/group_notification_settings.dart';
import '../utils/logger.dart';

/// Service for managing group notification settings
/// Each user can have different notification preferences per group
class GroupNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get notification settings for a specific group
  Future<GroupNotificationSettings> getSettings({
    required String userId,
    required String groupId,
  }) async {
    try {
      final doc = await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .get();

      if (doc.exists) {
        return GroupNotificationSettings.fromFirestore(doc);
      }

      // Return default settings if none exist
      return GroupNotificationSettings(
        userId: userId,
        groupId: groupId,
      );
    } catch (e) {
      Logger.error('Error getting notification settings: $e');
      rethrow;
    }
  }

  /// Update notification settings for a group
  Future<void> updateSettings({
    required String userId,
    required String groupId,
    required GroupNotificationSettings settings,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set(settings.toFirestore(), SetOptions(merge: true));

      Logger.info('Notification settings updated for group: $groupId');
    } catch (e) {
      Logger.error('Error updating notification settings: $e');
      rethrow;
    }
  }

  /// Mute a group for a specific duration
  Future<void> muteGroup({
    required String userId,
    required String groupId,
    required MuteDuration duration,
  }) async {
    try {
      DateTime? mutedUntil;

      final durationTime = duration.duration;
      if (durationTime != null) {
        mutedUntil = DateTime.now().add(durationTime);
      }

      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'muteDuration': duration.toString().split('.').last,
        'mutedUntil':
            mutedUntil != null ? Timestamp.fromDate(mutedUntil) : null,
      }, SetOptions(merge: true));

      Logger.info(
          'Group $groupId muted for ${duration.displayName} by user $userId');
    } catch (e) {
      Logger.error('Error muting group: $e');
      rethrow;
    }
  }

  /// Unmute a group
  Future<void> unmuteGroup({
    required String userId,
    required String groupId,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'muteDuration': 'unmuted',
        'mutedUntil': null,
      }, SetOptions(merge: true));

      Logger.info('Group $groupId unmuted by user $userId');
    } catch (e) {
      Logger.error('Error unmuting group: $e');
      rethrow;
    }
  }

  /// Check if a group is currently muted
  Future<bool> isGroupMuted({
    required String userId,
    required String groupId,
  }) async {
    try {
      final settings = await getSettings(userId: userId, groupId: groupId);
      return settings.isMuted;
    } catch (e) {
      Logger.error('Error checking mute status: $e');
      return false;
    }
  }

  /// Stream notification settings changes in real-time
  Stream<GroupNotificationSettings> streamSettings({
    required String userId,
    required String groupId,
  }) {
    return _firestore
        .collection('users/$userId/group_notification_settings')
        .doc(groupId)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return GroupNotificationSettings.fromFirestore(doc);
      }
      return GroupNotificationSettings(
        userId: userId,
        groupId: groupId,
      );
    });
  }

  /// Get all muted groups for a user
  Future<List<String>> getMutedGroups({required String userId}) async {
    try {
      final now = Timestamp.now();
      final snapshot = await _firestore
          .collection('users/$userId/group_notification_settings')
          .where('mutedUntil', isGreaterThan: now)
          .get();

      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      Logger.error('Error getting muted groups: $e');
      return [];
    }
  }

  /// Toggle show preview setting
  Future<void> toggleShowPreview({
    required String userId,
    required String groupId,
    required bool value,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'showPreview': value,
      }, SetOptions(merge: true));

      Logger.info('Show preview toggled to $value for group: $groupId');
    } catch (e) {
      Logger.error('Error toggling show preview: $e');
      rethrow;
    }
  }

  /// Toggle show sender name setting
  Future<void> toggleShowSenderName({
    required String userId,
    required String groupId,
    required bool value,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'showSenderName': value,
      }, SetOptions(merge: true));

      Logger.info('Show sender name toggled to $value for group: $groupId');
    } catch (e) {
      Logger.error('Error toggling show sender name: $e');
      rethrow;
    }
  }

  /// Toggle only mentions setting
  Future<void> toggleOnlyMentions({
    required String userId,
    required String groupId,
    required bool value,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'onlyMentions': value,
      }, SetOptions(merge: true));

      Logger.info('Only mentions toggled to $value for group: $groupId');
    } catch (e) {
      Logger.error('Error toggling only mentions: $e');
      rethrow;
    }
  }

  /// Toggle only replies setting
  Future<void> toggleOnlyReplies({
    required String userId,
    required String groupId,
    required bool value,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'onlyReplies': value,
      }, SetOptions(merge: true));

      Logger.info('Only replies toggled to $value for group: $groupId');
    } catch (e) {
      Logger.error('Error toggling only replies: $e');
      rethrow;
    }
  }

  /// Update notification sound
  Future<void> updateNotificationSound({
    required String userId,
    required String groupId,
    required String sound,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'notificationSound': sound,
      }, SetOptions(merge: true));

      Logger.info('Notification sound updated to $sound for group: $groupId');
    } catch (e) {
      Logger.error('Error updating notification sound: $e');
      rethrow;
    }
  }

  /// Update notification priority
  Future<void> updateNotificationPriority({
    required String userId,
    required String groupId,
    required NotificationPriority priority,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .set({
        'groupId': groupId,
        'userId': userId,
        'priority': priority.toString().split('.').last,
      }, SetOptions(merge: true));

      Logger.info(
          'Notification priority updated to ${priority.displayName} for group: $groupId');
    } catch (e) {
      Logger.error('Error updating notification priority: $e');
      rethrow;
    }
  }

  /// Delete notification settings for a group
  Future<void> deleteSettings({
    required String userId,
    required String groupId,
  }) async {
    try {
      await _firestore
          .collection('users/$userId/group_notification_settings')
          .doc(groupId)
          .delete();

      Logger.info('Notification settings deleted for group: $groupId');
    } catch (e) {
      Logger.error('Error deleting notification settings: $e');
      rethrow;
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../utils/logger.dart';

/// 📢 Admin Notification Service
/// Allows admins to send notifications to users with sound support
/// Supports individual, group, and broadcast notifications

enum AdminNotificationType {
  announcement, // General announcements
  systemUpdate, // System updates
  promotion, // Promotional messages
  warning, // User warnings
  accountUpdate, // Account-related updates
  featureUpdate, // New feature announcements
  maintenance, // Maintenance notifications
  custom, // Custom admin messages
}

enum NotificationTargetType {
  individual, // Single user
  multipleUsers, // Selected users
  allUsers, // All users (broadcast)
  verifiedCreators, // Only verified creators
  premiumUsers, // Premium/subscribed users
  adminOnly, // Other admins only
}

class AdminNotification {
  final String id;
  final String title;
  final String body;
  final AdminNotificationType type;
  final NotificationTargetType targetType;
  final List<String> targetUserIds;
  final String senderId;
  final String senderName;
  final DateTime sentAt;
  final bool withSound;
  final String? soundName;
  final Map<String, dynamic>? data;
  final NotificationPriority priority;
  final String? actionUrl;
  final bool isRead;

  AdminNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.targetType,
    required this.targetUserIds,
    required this.senderId,
    required this.senderName,
    required this.sentAt,
    this.withSound = true,
    this.soundName,
    this.data,
    this.priority = NotificationPriority.high,
    this.actionUrl,
    this.isRead = false,
  });

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'body': body,
        'type': type.name,
        'targetType': targetType.name,
        'targetUserIds': targetUserIds,
        'senderId': senderId,
        'senderName': senderName,
        'sentAt': Timestamp.fromDate(sentAt),
        'withSound': withSound,
        'soundName': soundName,
        'data': data,
        'priority': priority.name,
        'actionUrl': actionUrl,
        'isRead': isRead,
      };

  factory AdminNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AdminNotification(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: AdminNotificationType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => AdminNotificationType.custom,
      ),
      targetType: NotificationTargetType.values.firstWhere(
        (e) => e.name == data['targetType'],
        orElse: () => NotificationTargetType.individual,
      ),
      targetUserIds: List<String>.from(data['targetUserIds'] ?? []),
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? 'Admin',
      sentAt: (data['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      withSound: data['withSound'] ?? true,
      soundName: data['soundName'],
      data: data['data'] as Map<String, dynamic>?,
      priority: NotificationPriority.values.firstWhere(
        (e) => e.name == data['priority'],
        orElse: () => NotificationPriority.high,
      ),
      actionUrl: data['actionUrl'],
      isRead: data['isRead'] ?? false,
    );
  }
}

enum NotificationPriority {
  critical,
  high,
  normal,
  low,
}

class AdminNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // FCM instance for future direct push notification support
  // ignore: unused_field
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  // ============================================================================
  // SEND NOTIFICATIONS
  // ============================================================================

  /// Send notification to a single user
  Future<NotificationResult> sendToUser({
    required String userId,
    required String title,
    required String body,
    required String adminId,
    required String adminName,
    AdminNotificationType type = AdminNotificationType.custom,
    bool withSound = true,
    String? soundName,
    NotificationPriority priority = NotificationPriority.high,
    Map<String, dynamic>? data,
    String? actionUrl,
  }) async {
    try {
      Logger.info('Admin $adminId sending notification to user $userId');

      // Create notification record
      final notificationRef =
          _firestore.collection('admin_notifications').doc();
      final notification = AdminNotification(
        id: notificationRef.id,
        title: title,
        body: body,
        type: type,
        targetType: NotificationTargetType.individual,
        targetUserIds: [userId],
        senderId: adminId,
        senderName: adminName,
        sentAt: DateTime.now(),
        withSound: withSound,
        soundName: soundName ?? _getDefaultSound(type),
        data: data,
        priority: priority,
        actionUrl: actionUrl,
      );

      await notificationRef.set(notification.toFirestore());

      // Create in-app notification for user
      await _createUserNotification(
        userId: userId,
        notification: notification,
      );

      // Send push notification
      await _sendPushNotification(
        userId: userId,
        notification: notification,
      );

      // Log the action
      await _logNotificationSent(notification);

      return NotificationResult.success(
        message: 'Notification sent successfully',
        sentCount: 1,
      );
    } catch (e) {
      Logger.error('Error sending notification to user: $e');
      return NotificationResult.failure('Failed to send notification: $e');
    }
  }

  /// Send notification to multiple users
  Future<NotificationResult> sendToMultipleUsers({
    required List<String> userIds,
    required String title,
    required String body,
    required String adminId,
    required String adminName,
    AdminNotificationType type = AdminNotificationType.custom,
    bool withSound = true,
    String? soundName,
    NotificationPriority priority = NotificationPriority.high,
    Map<String, dynamic>? data,
    String? actionUrl,
  }) async {
    try {
      Logger.info(
          'Admin $adminId sending notification to ${userIds.length} users');

      final notificationRef =
          _firestore.collection('admin_notifications').doc();
      final notification = AdminNotification(
        id: notificationRef.id,
        title: title,
        body: body,
        type: type,
        targetType: NotificationTargetType.multipleUsers,
        targetUserIds: userIds,
        senderId: adminId,
        senderName: adminName,
        sentAt: DateTime.now(),
        withSound: withSound,
        soundName: soundName ?? _getDefaultSound(type),
        data: data,
        priority: priority,
        actionUrl: actionUrl,
      );

      await notificationRef.set(notification.toFirestore());

      int sentCount = 0;
      for (final userId in userIds) {
        try {
          await _createUserNotification(
              userId: userId, notification: notification);
          await _sendPushNotification(
              userId: userId, notification: notification);
          sentCount++;
        } catch (e) {
          Logger.error('Failed to send to user $userId: $e');
        }
      }

      await _logNotificationSent(notification);

      return NotificationResult.success(
        message: 'Notification sent to $sentCount/${userIds.length} users',
        sentCount: sentCount,
      );
    } catch (e) {
      Logger.error('Error sending notifications: $e');
      return NotificationResult.failure('Failed to send notifications: $e');
    }
  }

  /// Broadcast notification to all users
  Future<NotificationResult> broadcast({
    required String title,
    required String body,
    required String adminId,
    required String adminName,
    AdminNotificationType type = AdminNotificationType.announcement,
    bool withSound = true,
    String? soundName,
    NotificationPriority priority = NotificationPriority.high,
    Map<String, dynamic>? data,
    String? actionUrl,
  }) async {
    try {
      Logger.info('Admin $adminId broadcasting notification');

      // Get all user IDs
      final usersSnapshot = await _firestore
          .collection('users')
          .where('isActive', isEqualTo: true)
          .get();

      final userIds = usersSnapshot.docs.map((doc) => doc.id).toList();

      if (userIds.isEmpty) {
        return NotificationResult.failure('No active users found');
      }

      final notificationRef =
          _firestore.collection('admin_notifications').doc();
      final notification = AdminNotification(
        id: notificationRef.id,
        title: title,
        body: body,
        type: type,
        targetType: NotificationTargetType.allUsers,
        targetUserIds: userIds,
        senderId: adminId,
        senderName: adminName,
        sentAt: DateTime.now(),
        withSound: withSound,
        soundName: soundName ?? _getDefaultSound(type),
        data: data,
        priority: priority,
        actionUrl: actionUrl,
      );

      await notificationRef.set(notification.toFirestore());

      // Send to all users in batches
      int sentCount = 0;
      const batchSize = 50;
      for (var i = 0; i < userIds.length; i += batchSize) {
        final batch = userIds.skip(i).take(batchSize).toList();
        for (final userId in batch) {
          try {
            await _createUserNotification(
                userId: userId, notification: notification);
            await _sendPushNotification(
                userId: userId, notification: notification);
            sentCount++;
          } catch (e) {
            Logger.error('Failed to send to user $userId: $e');
          }
        }
      }

      await _logNotificationSent(notification);

      return NotificationResult.success(
        message: 'Broadcast sent to $sentCount/${userIds.length} users',
        sentCount: sentCount,
      );
    } catch (e) {
      Logger.error('Error broadcasting notification: $e');
      return NotificationResult.failure('Failed to broadcast: $e');
    }
  }

  /// Send notification to verified creators only
  Future<NotificationResult> sendToVerifiedCreators({
    required String title,
    required String body,
    required String adminId,
    required String adminName,
    AdminNotificationType type = AdminNotificationType.custom,
    bool withSound = true,
    NotificationPriority priority = NotificationPriority.high,
    Map<String, dynamic>? data,
  }) async {
    try {
      final creatorsSnapshot = await _firestore
          .collection('users')
          .where('isVerifiedCreator', isEqualTo: true)
          .get();

      final userIds = creatorsSnapshot.docs.map((doc) => doc.id).toList();

      if (userIds.isEmpty) {
        return NotificationResult.failure('No verified creators found');
      }

      return await sendToMultipleUsers(
        userIds: userIds,
        title: title,
        body: body,
        adminId: adminId,
        adminName: adminName,
        type: type,
        withSound: withSound,
        priority: priority,
        data: data,
      );
    } catch (e) {
      Logger.error('Error sending to verified creators: $e');
      return NotificationResult.failure('Failed to send to creators: $e');
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Create in-app notification for user
  Future<void> _createUserNotification({
    required String userId,
    required AdminNotification notification,
  }) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .add({
      'title': notification.title,
      'body': notification.body,
      'type': 'admin_${notification.type.name}',
      'senderId': notification.senderId,
      'senderName': notification.senderName,
      'adminNotificationId': notification.id,
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
      'withSound': notification.withSound,
      'soundName': notification.soundName,
      'priority': notification.priority.name,
      'actionUrl': notification.actionUrl,
      'data': notification.data,
    });
  }

  /// Send push notification via FCM
  Future<void> _sendPushNotification({
    required String userId,
    required AdminNotification notification,
  }) async {
    try {
      // Get user's FCM token
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final fcmToken = userDoc.data()?['fcmToken'] as String?;

      if (fcmToken == null || fcmToken.isEmpty) {
        Logger.warning('No FCM token for user $userId');
        return;
      }

      // Send via Firebase Cloud Functions (server-side) or direct FCM
      // For direct FCM, we store the notification data and let a Cloud Function send it
      await _firestore.collection('fcm_queue').add({
        'token': fcmToken,
        'userId': userId,
        'notification': {
          'title': notification.title,
          'body': notification.body,
        },
        'data': {
          'type': 'admin_notification',
          'notificationId': notification.id,
          'soundName': notification.soundName,
          'priority': notification.priority.name,
          'actionUrl': notification.actionUrl ?? '',
          ...?notification.data,
        },
        'android': {
          'notification': {
            'sound': notification.withSound
                ? (notification.soundName ?? 'notification')
                : null,
            'channelId': 'admin_notifications',
            'priority': _getPriorityString(notification.priority),
          },
        },
        'apns': {
          'payload': {
            'aps': {
              'sound': notification.withSound
                  ? '${notification.soundName ?? 'notification'}.aiff'
                  : null,
              'badge': 1,
            },
          },
        },
        'createdAt': FieldValue.serverTimestamp(),
        'processed': false,
      });
    } catch (e) {
      Logger.error('Error queuing push notification: $e');
    }
  }

  /// Log notification sent for audit
  Future<void> _logNotificationSent(AdminNotification notification) async {
    await _firestore.collection('admin_audit_logs').add({
      'action': 'notification_sent',
      'adminId': notification.senderId,
      'adminName': notification.senderName,
      'notificationId': notification.id,
      'notificationType': notification.type.name,
      'targetType': notification.targetType.name,
      'targetCount': notification.targetUserIds.length,
      'title': notification.title,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  String _getDefaultSound(AdminNotificationType type) {
    switch (type) {
      case AdminNotificationType.announcement:
        return 'announcement';
      case AdminNotificationType.systemUpdate:
        return 'system_update';
      case AdminNotificationType.warning:
        return 'alert';
      case AdminNotificationType.maintenance:
        return 'alert';
      case AdminNotificationType.promotion:
        return 'promotion';
      default:
        return 'notification';
    }
  }

  String _getPriorityString(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return 'max';
      case NotificationPriority.high:
        return 'high';
      case NotificationPriority.normal:
        return 'default';
      case NotificationPriority.low:
        return 'low';
    }
  }

  // ============================================================================
  // QUERY METHODS
  // ============================================================================

  /// Get all sent notifications (for admin history)
  Future<List<AdminNotification>> getSentNotifications({int limit = 50}) async {
    final snapshot = await _firestore
        .collection('admin_notifications')
        .orderBy('sentAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => AdminNotification.fromFirestore(doc))
        .toList();
  }

  /// Stream user's admin notifications
  Stream<List<AdminNotification>> streamUserNotifications(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .where('type', isGreaterThanOrEqualTo: 'admin_')
        .orderBy('type')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return AdminNotification(
                id: doc.id,
                title: data['title'] ?? '',
                body: data['body'] ?? '',
                type: AdminNotificationType.values.firstWhere(
                  (e) => 'admin_${e.name}' == data['type'],
                  orElse: () => AdminNotificationType.custom,
                ),
                targetType: NotificationTargetType.individual,
                targetUserIds: [userId],
                senderId: data['senderId'] ?? '',
                senderName: data['senderName'] ?? 'Admin',
                sentAt: (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
                withSound: data['withSound'] ?? true,
                soundName: data['soundName'],
                isRead: data['isRead'] ?? false,
              );
            }).toList());
  }

  /// Mark notification as read
  Future<void> markAsRead(String userId, String notificationId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  /// Get all users for selection
  Future<List<UserBasicInfo>> getAllUsers() async {
    final snapshot = await _firestore
        .collection('users')
        .orderBy('displayName')
        .limit(500)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return UserBasicInfo(
        id: doc.id,
        displayName: data['displayName'] ?? 'Unknown',
        email: data['email'] ?? '',
        avatarUrl: data['avatarUrl'],
        isVerifiedCreator: data['isVerifiedCreator'] ?? false,
      );
    }).toList();
  }

  /// Search users by name or email
  Future<List<UserBasicInfo>> searchUsers(String query) async {
    if (query.isEmpty) return [];

    final queryLower = query.toLowerCase();

    // Search by displayName
    final nameResults = await _firestore
        .collection('users')
        .where('displayNameLower', isGreaterThanOrEqualTo: queryLower)
        .where('displayNameLower', isLessThanOrEqualTo: '$queryLower\uf8ff')
        .limit(20)
        .get();

    // Search by email
    final emailResults = await _firestore
        .collection('users')
        .where('email', isGreaterThanOrEqualTo: queryLower)
        .where('email', isLessThanOrEqualTo: '$queryLower\uf8ff')
        .limit(20)
        .get();

    // Combine and deduplicate
    final Map<String, UserBasicInfo> usersMap = {};

    for (final doc in [...nameResults.docs, ...emailResults.docs]) {
      if (!usersMap.containsKey(doc.id)) {
        final data = doc.data();
        usersMap[doc.id] = UserBasicInfo(
          id: doc.id,
          displayName: data['displayName'] ?? 'Unknown',
          email: data['email'] ?? '',
          avatarUrl: data['avatarUrl'],
          isVerifiedCreator: data['isVerifiedCreator'] ?? false,
        );
      }
    }

    return usersMap.values.toList();
  }
}

/// Result of notification operation
class NotificationResult {
  final bool isSuccess;
  final String message;
  final int sentCount;

  NotificationResult._({
    required this.isSuccess,
    required this.message,
    this.sentCount = 0,
  });

  factory NotificationResult.success({
    required String message,
    required int sentCount,
  }) {
    return NotificationResult._(
      isSuccess: true,
      message: message,
      sentCount: sentCount,
    );
  }

  factory NotificationResult.failure(String message) {
    return NotificationResult._(
      isSuccess: false,
      message: message,
    );
  }
}

/// Basic user info for selection
class UserBasicInfo {
  final String id;
  final String displayName;
  final String email;
  final String? avatarUrl;
  final bool isVerifiedCreator;

  UserBasicInfo({
    required this.id,
    required this.displayName,
    required this.email,
    this.avatarUrl,
    this.isVerifiedCreator = false,
  });
}

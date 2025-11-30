import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/notifications/notification_service.dart';
import '../utils/logger.dart';

/// 🔔 User Notification Listener
/// Listens for new admin notifications and displays them with sound
/// Should be initialized when user logs in

class UserNotificationListener {
  static UserNotificationListener? _instance;
  static UserNotificationListener get instance {
    _instance ??= UserNotificationListener._();
    return _instance!;
  }

  UserNotificationListener._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _notificationSubscription;
  String? _currentUserId;
  DateTime? _lastNotificationTime;
  // ignore: unused_field - Reserved for future direct notification display
  final NotificationService _notificationService = NotificationService();

  /// Start listening for notifications for a user
  Future<void> startListening(String userId) async {
    if (_currentUserId == userId && _notificationSubscription != null) {
      Logger.info('Already listening for notifications for user $userId');
      return;
    }

    // Stop any existing subscription
    await stopListening();

    _currentUserId = userId;
    _lastNotificationTime = DateTime.now();

    Logger.info('Starting notification listener for user $userId');

    // Listen to new notifications
    _notificationSubscription = _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .where('createdAt',
            isGreaterThan: Timestamp.fromDate(_lastNotificationTime!))
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen(
      _handleNotificationSnapshot,
      onError: (error) {
        Logger.error('Notification listener error: $error');
      },
    );
  }

  /// Handle incoming notification snapshots
  void _handleNotificationSnapshot(QuerySnapshot snapshot) {
    for (final change in snapshot.docChanges) {
      if (change.type == DocumentChangeType.added) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data != null) {
          _showLocalNotification(data, change.doc.id);
        }
      }
    }
  }

  /// Show local notification with sound
  Future<void> _showLocalNotification(
      Map<String, dynamic> data, String docId) async {
    try {
      final title = data['title'] as String? ?? 'Notification';
      final body = data['body'] as String? ?? '';
      final type = data['type'] as String? ?? 'general';
      final withSound = data['withSound'] as bool? ?? true;
      final soundName = data['soundName'] as String?;
      final priority = data['priority'] as String? ?? 'high';

      Logger.info('Showing notification: $title (sound: $withSound)');

      // Determine notification type for the notification service
      NotificationType notificationType = _mapAdminTypeToNotificationType(type);
      NotificationPriority notificationPriority = _mapPriority(priority);

      // Show notification using the main notification service
      await NotificationService.sendNotification(
        userId: _currentUserId!,
        title: title,
        body: body,
        type: notificationType,
        priority: notificationPriority,
        data: {
          'docId': docId,
          'originalType': type,
          'soundName': soundName,
          ...data,
        },
      );

      // Update last notification time
      _lastNotificationTime = DateTime.now();
    } catch (e) {
      Logger.error('Error showing local notification: $e');
    }
  }

  /// Map admin notification type to general NotificationType
  NotificationType _mapAdminTypeToNotificationType(String type) {
    if (type.startsWith('admin_')) {
      final adminType = type.replaceFirst('admin_', '');
      switch (adminType) {
        case 'announcement':
        case 'systemUpdate':
        case 'maintenance':
          return NotificationType.systemUpdate;
        case 'warning':
          return NotificationType.securityAlert;
        case 'promotion':
        case 'featureUpdate':
          return NotificationType.general;
        case 'accountUpdate':
          return NotificationType.general;
        default:
          return NotificationType.general;
      }
    }
    return NotificationType.general;
  }

  /// Map priority string to NotificationPriority
  NotificationPriority _mapPriority(String priority) {
    switch (priority.toLowerCase()) {
      case 'critical':
        return NotificationPriority.critical;
      case 'high':
        return NotificationPriority.high;
      case 'normal':
        return NotificationPriority.normal;
      case 'low':
        return NotificationPriority.low;
      default:
        return NotificationPriority.normal;
    }
  }

  /// Stop listening for notifications
  Future<void> stopListening() async {
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
    _currentUserId = null;
    Logger.info('Stopped notification listener');
  }

  /// Get unread notification count
  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Mark notification as read
  Future<void> markAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      Logger.error('Error marking notification as read: $e');
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
    } catch (e) {
      Logger.error('Error marking all notifications as read: $e');
    }
  }

  /// Stream all notifications for display in UI
  Stream<List<UserNotificationItem>> streamNotifications(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserNotificationItem.fromFirestore(doc))
            .toList());
  }

  /// Delete old notifications (cleanup)
  Future<void> deleteOldNotifications(String userId, {int daysOld = 30}) async {
    try {
      final cutoff = DateTime.now().subtract(Duration(days: daysOld));
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('createdAt', isLessThan: Timestamp.fromDate(cutoff))
          .get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      Logger.info('Deleted ${snapshot.docs.length} old notifications');
    } catch (e) {
      Logger.error('Error deleting old notifications: $e');
    }
  }
}

/// User notification item model
class UserNotificationItem {
  final String id;
  final String title;
  final String body;
  final String type;
  final String? senderId;
  final String? senderName;
  final DateTime createdAt;
  final bool isRead;
  final bool withSound;
  final String? soundName;
  final String? actionUrl;
  final Map<String, dynamic>? data;

  UserNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.senderId,
    this.senderName,
    required this.createdAt,
    required this.isRead,
    this.withSound = true,
    this.soundName,
    this.actionUrl,
    this.data,
  });

  factory UserNotificationItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserNotificationItem(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: data['type'] ?? 'general',
      senderId: data['senderId'],
      senderName: data['senderName'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? false,
      withSound: data['withSound'] ?? true,
      soundName: data['soundName'],
      actionUrl: data['actionUrl'],
      data: data['data'] as Map<String, dynamic>?,
    );
  }

  /// Check if this is an admin notification
  bool get isAdminNotification => type.startsWith('admin_');

  /// Get display icon based on type
  IconData get icon {
    if (type.startsWith('admin_')) {
      final adminType = type.replaceFirst('admin_', '');
      switch (adminType) {
        case 'announcement':
          return Icons.campaign;
        case 'systemUpdate':
          return Icons.system_update;
        case 'promotion':
          return Icons.local_offer;
        case 'warning':
          return Icons.warning;
        case 'accountUpdate':
          return Icons.account_circle;
        case 'featureUpdate':
          return Icons.new_releases;
        case 'maintenance':
          return Icons.build;
        default:
          return Icons.notifications;
      }
    }
    return Icons.notifications;
  }

  /// Get display color based on type
  Color get color {
    if (type.startsWith('admin_')) {
      final adminType = type.replaceFirst('admin_', '');
      switch (adminType) {
        case 'announcement':
          return Colors.blue;
        case 'systemUpdate':
          return Colors.purple;
        case 'promotion':
          return Colors.orange;
        case 'warning':
          return Colors.red;
        case 'accountUpdate':
          return Colors.teal;
        case 'featureUpdate':
          return Colors.green;
        case 'maintenance':
          return Colors.amber;
        default:
          return Colors.grey;
      }
    }
    return Colors.blue;
  }
}

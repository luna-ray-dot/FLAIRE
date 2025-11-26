import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/notification_integration.dart';

/// System Admin Service
///
/// Handles admin broadcasts and system-wide notifications:
/// - System update announcements
/// - Maintenance notifications
/// - Feature announcements
/// - Emergency broadcasts
///
/// Only admins can send system broadcasts
class SystemAdminService {
  factory SystemAdminService() => _instance;
  SystemAdminService._internal();
  static final SystemAdminService _instance = SystemAdminService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Check if current user is an admin
  Future<bool> isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data();
      return userData?['role'] == 'admin' ||
          userData?['isAdmin'] == true ||
          userData?['roles']?.contains('admin') == true;
    } catch (e) {
      return false;
    }
  }

  /// Send a system-wide broadcast notification
  /// Only admins can call this
  Future<bool> sendSystemBroadcast({
    required String title,
    required String message,
    required BroadcastType type,
    String? actionUrl,
    DateTime? scheduledFor,
  }) async {
    // Verify admin
    if (!await isCurrentUserAdmin()) {
      return false;
    }

    try {
      final user = _auth.currentUser;

      // Save broadcast to history
      final broadcastRef =
          await _firestore.collection('system_broadcasts').add({
        'title': title,
        'message': message,
        'type': type.name,
        'actionUrl': actionUrl,
        'sentBy': user?.uid,
        'scheduledFor':
            scheduledFor != null ? Timestamp.fromDate(scheduledFor) : null,
        'sentAt': scheduledFor == null ? FieldValue.serverTimestamp() : null,
        'status': scheduledFor == null ? 'sent' : 'scheduled',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // If not scheduled, send immediately
      if (scheduledFor == null) {
        await _sendBroadcastToAllUsers(
          broadcastId: broadcastRef.id,
          title: title,
          message: message,
          type: type,
        );
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Send broadcast to all users
  Future<void> _sendBroadcastToAllUsers({
    required String broadcastId,
    required String title,
    required String message,
    required BroadcastType type,
  }) async {
    try {
      // Get all users in batches
      QueryDocumentSnapshot? lastDoc;
      const batchSize = 500;
      var hasMore = true;

      while (hasMore) {
        Query query = _firestore.collection('users').limit(batchSize);

        if (lastDoc != null) {
          query = query.startAfterDocument(lastDoc);
        }

        final usersSnapshot = await query.get();

        if (usersSnapshot.docs.isEmpty) {
          hasMore = false;
          break;
        }

        // Send notification to each user
        for (final userDoc in usersSnapshot.docs) {
          final userId = userDoc.id;
          final userData = userDoc.data() as Map<String, dynamic>? ?? {};

          // Check if user has system notifications enabled
          final notificationSettings =
              userData['notificationSettings'] as Map<String, dynamic>? ?? {};
          final systemNotificationsEnabled =
              notificationSettings['systemNotifications'] ?? true;

          if (systemNotificationsEnabled) {
            await NotificationIntegration.systemUpdate(
              userId: userId,
              version: _getVersionFromType(type),
              whatsNew: message,
            );
          }
        }

        if (usersSnapshot.docs.length < batchSize) {
          hasMore = false;
        } else {
          lastDoc = usersSnapshot.docs.last;
        }
      }

      // Update broadcast status
      await _firestore.collection('system_broadcasts').doc(broadcastId).update({
        'status': 'delivered',
        'deliveredAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Log error
    }
  }

  /// Send scheduled broadcasts (called by Cloud Function)
  static Future<void> sendScheduledBroadcasts() async {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();

    try {
      // Find broadcasts scheduled for now or earlier
      final scheduledSnapshot = await firestore
          .collection('system_broadcasts')
          .where('status', isEqualTo: 'scheduled')
          .where('scheduledFor', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      final service = SystemAdminService();

      for (final doc in scheduledSnapshot.docs) {
        final data = doc.data();

        await service._sendBroadcastToAllUsers(
          broadcastId: doc.id,
          title: data['title'] as String? ?? 'System Update',
          message: data['message'] as String? ?? '',
          type: BroadcastType.values.firstWhere(
            (t) => t.name == data['type'],
            orElse: () => BroadcastType.info,
          ),
        );

        // Mark as sent
        await doc.reference.update({
          'sentAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      // Log error
    }
  }

  /// Get broadcast history
  Future<List<Map<String, dynamic>>> getBroadcastHistory({
    int limit = 20,
  }) async {
    if (!await isCurrentUserAdmin()) {
      return [];
    }

    try {
      final snapshot = await _firestore
          .collection('system_broadcasts')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {
                ...doc.data(),
                'id': doc.id,
              })
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Cancel a scheduled broadcast
  Future<bool> cancelScheduledBroadcast(String broadcastId) async {
    if (!await isCurrentUserAdmin()) {
      return false;
    }

    try {
      await _firestore.collection('system_broadcasts').doc(broadcastId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      return false;
    }
  }
}

/// Types of system broadcasts
enum BroadcastType {
  /// General information
  info,

  /// New feature announcement
  feature,

  /// Scheduled maintenance
  maintenance,

  /// Emergency notification
  emergency,

  /// App update available
  update,

  /// Promotional content
  promotion,
}

/// Get version string for notification based on broadcast type
String _getVersionFromType(BroadcastType type) {
  switch (type) {
    case BroadcastType.feature:
      return 'New Feature';
    case BroadcastType.maintenance:
      return 'Maintenance';
    case BroadcastType.emergency:
      return 'Alert';
    case BroadcastType.update:
      return 'Update';
    case BroadcastType.promotion:
      return 'Special';
    case BroadcastType.info:
    default:
      return 'Info';
  }
}

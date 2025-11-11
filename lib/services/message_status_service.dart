import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_status.dart';
import '../utils/logger.dart';

/// Service for managing message delivery and read receipts
class MessageStatusService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Update message status
  Future<bool> updateMessageStatus({
    required String groupId,
    required String messageId,
    required MessageStatus status,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'status': status.name,
        if (status == MessageStatus.delivered)
          'deliveredAt': FieldValue.serverTimestamp(),
        if (status == MessageStatus.read)
          'readAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          'Updated message status to ${status.name} for message: $messageId');
      return true;
    } catch (e) {
      Logger.error('Error updating message status: $e');
      return false;
    }
  }

  /// Mark message as delivered by a user
  Future<bool> markAsDelivered({
    required String groupId,
    required String messageId,
    required String userId,
    required String userName,
  }) async {
    try {
      final receipt = MessageReceipt(
        messageId: messageId,
        userId: userId,
        userName: userName,
        type: ReceiptType.delivered,
        timestamp: DateTime.now(),
      );

      // Add receipt to subcollection
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .collection('receipts')
          .doc(userId)
          .set(receipt.toFirestore());

      // Update message delivered count
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'deliveredCount': FieldValue.increment(1),
        'status': MessageStatus.delivered.name,
        'deliveredAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Marked message as delivered: $messageId for user: $userId');
      return true;
    } catch (e) {
      Logger.error('Error marking message as delivered: $e');
      return false;
    }
  }

  /// Mark message as read by a user
  Future<bool> markAsRead({
    required String groupId,
    required String messageId,
    required String userId,
    required String userName,
  }) async {
    try {
      final receipt = MessageReceipt(
        messageId: messageId,
        userId: userId,
        userName: userName,
        type: ReceiptType.read,
        timestamp: DateTime.now(),
      );

      // Add or update receipt in subcollection
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .collection('receipts')
          .doc(userId)
          .set(receipt.toFirestore());

      // Update message read count
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'readCount': FieldValue.increment(1),
        'status': MessageStatus.read.name,
        'readAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Marked message as read: $messageId for user: $userId');
      return true;
    } catch (e) {
      Logger.error('Error marking message as read: $e');
      return false;
    }
  }

  /// Mark all messages in group as read by user
  Future<bool> markAllAsRead({
    required String groupId,
    required String userId,
    required String userName,
  }) async {
    try {
      // Get all unread messages
      final messagesSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .where('senderId', isNotEqualTo: userId)
          .orderBy('senderId')
          .orderBy('timestamp', descending: true)
          .limit(50) // Process in batches
          .get();

      // Mark each message as read
      final batch = _firestore.batch();
      for (final doc in messagesSnapshot.docs) {
        final messageId = doc.id;

        // Add read receipt
        final receiptRef = _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .doc(messageId)
            .collection('receipts')
            .doc(userId);

        batch.set(receiptRef, {
          'messageId': messageId,
          'userId': userId,
          'userName': userName,
          'type': ReceiptType.read.name,
          'timestamp': FieldValue.serverTimestamp(),
        });

        // Update message
        final messageRef = _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .doc(messageId);

        batch.update(messageRef, {
          'readCount': FieldValue.increment(1),
          'status': MessageStatus.read.name,
          'readAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      Logger.info(
          'Marked ${messagesSnapshot.docs.length} messages as read for user: $userId');
      return true;
    } catch (e) {
      Logger.error('Error marking all messages as read: $e');
      return false;
    }
  }

  /// Get message status information
  Future<MessageStatusInfo?> getMessageStatusInfo({
    required String groupId,
    required String messageId,
  }) async {
    try {
      // Get message document
      final messageDoc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        Logger.warning('Message not found: $messageId');
        return null;
      }

      // Get all receipts
      final receiptsSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .collection('receipts')
          .get();

      final receipts = receiptsSnapshot.docs
          .map((doc) => MessageReceipt.fromFirestore(doc))
          .toList();

      return MessageStatusInfo.fromFirestore(messageDoc, receipts);
    } catch (e) {
      Logger.error('Error getting message status info: $e');
      return null;
    }
  }

  /// Stream message status updates
  Stream<MessageStatusInfo> streamMessageStatus({
    required String groupId,
    required String messageId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .snapshots()
        .asyncMap((messageDoc) async {
      // Get receipts
      final receiptsSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .collection('receipts')
          .get();

      final receipts = receiptsSnapshot.docs
          .map((doc) => MessageReceipt.fromFirestore(doc))
          .toList();

      return MessageStatusInfo.fromFirestore(messageDoc, receipts);
    });
  }

  /// Get unread message count for user in group
  Future<int> getUnreadCount({
    required String groupId,
    required String userId,
  }) async {
    try {
      // Get all messages not sent by user
      final messagesSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .where('senderId', isNotEqualTo: userId)
          .orderBy('senderId')
          .get();

      int unreadCount = 0;

      // Check each message for read receipt
      for (final messageDoc in messagesSnapshot.docs) {
        final receiptDoc = await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .doc(messageDoc.id)
            .collection('receipts')
            .doc(userId)
            .get();

        // If no receipt or not read, count as unread
        if (!receiptDoc.exists ||
            (receiptDoc.data()?['type'] as String?) != ReceiptType.read.name) {
          unreadCount++;
        }
      }

      return unreadCount;
    } catch (e) {
      Logger.error('Error getting unread count: $e');
      return 0;
    }
  }

  /// Update user's last seen timestamp in group
  Future<bool> updateLastSeen({
    required String groupId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('presence')
          .doc(userId)
          .set({
        'lastSeen': FieldValue.serverTimestamp(),
        'isOnline': true,
        'isTyping': false,
      }, SetOptions(merge: true));

      Logger.info('Updated last seen for user: $userId in group: $groupId');
      return true;
    } catch (e) {
      Logger.error('Error updating last seen: $e');
      return false;
    }
  }

  /// Set user online/offline status
  Future<bool> setOnlineStatus({
    required String groupId,
    required String userId,
    required bool isOnline,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('presence')
          .doc(userId)
          .set({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
        if (!isOnline) 'isTyping': false,
      }, SetOptions(merge: true));

      Logger.info('Set online status to $isOnline for user: $userId');
      return true;
    } catch (e) {
      Logger.error('Error setting online status: $e');
      return false;
    }
  }

  /// Stream user presence for all members in group
  Stream<Map<String, UserPresence>> streamUserPresence({
    required String groupId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('presence')
        .snapshots()
        .map((snapshot) {
      final Map<String, UserPresence> presenceMap = {};

      for (final doc in snapshot.docs) {
        try {
          presenceMap[doc.id] = UserPresence.fromFirestore(doc);
        } catch (e) {
          Logger.warning('Error parsing presence for user ${doc.id}: $e');
        }
      }

      return presenceMap;
    });
  }

  /// Stream presence for specific user
  Stream<UserPresence?> streamUserPresenceById({
    required String groupId,
    required String userId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('presence')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return UserPresence.fromFirestore(doc);
    });
  }

  /// Get receipts for a message (for detailed view)
  Future<List<MessageReceipt>> getMessageReceipts({
    required String groupId,
    required String messageId,
  }) async {
    try {
      final receiptsSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .collection('receipts')
          .orderBy('timestamp', descending: true)
          .get();

      return receiptsSnapshot.docs
          .map((doc) => MessageReceipt.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting message receipts: $e');
      return [];
    }
  }

  /// Stream receipts for a message (real-time updates)
  Stream<List<MessageReceipt>> streamMessageReceipts({
    required String groupId,
    required String messageId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .collection('receipts')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageReceipt.fromFirestore(doc))
          .toList();
    });
  }
}

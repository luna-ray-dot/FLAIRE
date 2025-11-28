import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/groups/group_message.dart';
import '../utils/logger.dart';

/// Service for managing scheduled messages in groups
///
/// Features:
/// - Schedule messages for future delivery
/// - Cancel scheduled messages
/// - Edit scheduled messages
/// - List all scheduled messages for a group
/// - Automatic delivery via Cloud Functions (requires backend setup)
class ScheduledMessageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Schedule a message to be sent at a specific time
  ///
  /// Returns the scheduled message ID
  Future<String> scheduleMessage({
    required String groupId,
    required String senderId,
    required String senderName,
    required String content,
    required DateTime scheduledFor,
    MessageType messageType = MessageType.text,
    String? replyToId,
    List<String> mentionedUsers = const [],
    String? mediaUrl,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Validate scheduled time is in future
      if (scheduledFor.isBefore(DateTime.now())) {
        throw Exception('Scheduled time must be in the future');
      }

      // Create scheduled message document
      final scheduledMessageRef =
          _firestore.collection('groups/$groupId/scheduled_messages').doc();

      final scheduledMessage = {
        'id': scheduledMessageRef.id,
        'groupId': groupId,
        'senderId': senderId,
        'senderName': senderName,
        'content': content,
        'messageType': messageType.toString().split('.').last,
        'scheduledFor': Timestamp.fromDate(scheduledFor),
        'createdAt': Timestamp.now(),
        'status': 'pending', // pending, sent, cancelled, failed
        'replyToId': replyToId,
        'mentionedUsers': mentionedUsers,
        'mediaUrl': mediaUrl,
        'metadata': metadata,
      };

      await scheduledMessageRef.set(scheduledMessage);

      Logger.info(
          'Scheduled message created: ${scheduledMessageRef.id} for $scheduledFor');
      return scheduledMessageRef.id;
    } catch (e) {
      Logger.error('Error scheduling message: $e');
      rethrow;
    }
  }

  /// Get all pending scheduled messages for a group
  Future<List<Map<String, dynamic>>> getPendingScheduledMessages({
    required String groupId,
    String? userId, // If provided, filter by sender
  }) async {
    try {
      Query query = _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'pending')
          .orderBy('scheduledFor', descending: false);

      if (userId != null) {
        query = query.where('senderId', isEqualTo: userId);
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      Logger.error('Error getting scheduled messages: $e');
      return [];
    }
  }

  /// Stream scheduled messages for real-time updates
  Stream<List<Map<String, dynamic>>> streamScheduledMessages({
    required String groupId,
    String? userId,
  }) {
    try {
      Query query = _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'pending')
          .orderBy('scheduledFor', descending: false);

      if (userId != null) {
        query = query.where('senderId', isEqualTo: userId);
      }

      return query.snapshots().map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();
      });
    } catch (e) {
      Logger.error('Error streaming scheduled messages: $e');
      return Stream.value([]);
    }
  }

  /// Get a specific scheduled message
  Future<Map<String, dynamic>?> getScheduledMessage({
    required String groupId,
    required String messageId,
  }) async {
    try {
      final doc = await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      Logger.error('Error getting scheduled message: $e');
      return null;
    }
  }

  /// Cancel a scheduled message
  Future<void> cancelScheduledMessage({
    required String groupId,
    required String messageId,
    required String userId, // For permission check
  }) async {
    try {
      final messageDoc = await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Scheduled message not found');
      }

      final messageData = messageDoc.data()!;

      // Check if user is the sender or an admin
      if (messageData['senderId'] != userId) {
        // Check if user is admin (would need to fetch group data)
        // For now, only sender can cancel
        throw Exception('Only the sender can cancel a scheduled message');
      }

      // Update status to cancelled
      await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .update({
        'status': 'cancelled',
        'cancelledAt': Timestamp.now(),
        'cancelledBy': userId,
      });

      Logger.info('Scheduled message cancelled: $messageId');
    } catch (e) {
      Logger.error('Error cancelling scheduled message: $e');
      rethrow;
    }
  }

  /// Edit a scheduled message (only if not yet sent)
  Future<void> updateScheduledMessage({
    required String groupId,
    required String messageId,
    required String userId,
    String? newContent,
    DateTime? newScheduledFor,
    List<String>? newMentionedUsers,
  }) async {
    try {
      final messageDoc = await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Scheduled message not found');
      }

      final messageData = messageDoc.data()!;

      // Check if user is the sender
      if (messageData['senderId'] != userId) {
        throw Exception('Only the sender can edit a scheduled message');
      }

      // Check if message is still pending
      if (messageData['status'] != 'pending') {
        throw Exception(
            'Cannot edit a message that has already been sent or cancelled');
      }

      // Validate new scheduled time
      if (newScheduledFor != null && newScheduledFor.isBefore(DateTime.now())) {
        throw Exception('Scheduled time must be in the future');
      }

      // Build update map
      final Map<String, dynamic> updates = {
        'updatedAt': Timestamp.now(),
      };

      if (newContent != null) {
        updates['content'] = newContent;
      }

      if (newScheduledFor != null) {
        updates['scheduledFor'] = Timestamp.fromDate(newScheduledFor);
      }

      if (newMentionedUsers != null) {
        updates['mentionedUsers'] = newMentionedUsers;
      }

      await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .update(updates);

      Logger.info('Scheduled message updated: $messageId');
    } catch (e) {
      Logger.error('Error updating scheduled message: $e');
      rethrow;
    }
  }

  /// Delete a scheduled message permanently
  Future<void> deleteScheduledMessage({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      final messageDoc = await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Scheduled message not found');
      }

      final messageData = messageDoc.data()!;

      // Check if user is the sender
      if (messageData['senderId'] != userId) {
        throw Exception('Only the sender can delete a scheduled message');
      }

      await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .doc(messageId)
          .delete();

      Logger.info('Scheduled message deleted: $messageId');
    } catch (e) {
      Logger.error('Error deleting scheduled message: $e');
      rethrow;
    }
  }

  /// Get count of pending scheduled messages
  Future<int> getPendingCount({
    required String groupId,
    String? userId,
  }) async {
    try {
      Query query = _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'pending');

      if (userId != null) {
        query = query.where('senderId', isEqualTo: userId);
      }

      final snapshot = await query.count().get();
      return snapshot.count ?? 0;
    } catch (e) {
      Logger.error('Error getting pending count: $e');
      return 0;
    }
  }

  /// Get scheduled messages history (sent/cancelled)
  Future<List<Map<String, dynamic>>> getScheduledMessagesHistory({
    required String groupId,
    String? userId,
    int limit = 50,
  }) async {
    try {
      // Query for sent messages
      final sentQuery = _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'sent')
          .orderBy('scheduledFor', descending: true)
          .limit(limit);

      // Query for cancelled messages
      final cancelledQuery = _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'cancelled')
          .orderBy('scheduledFor', descending: true)
          .limit(limit);

      // Query for failed messages
      final failedQuery = _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'failed')
          .orderBy('scheduledFor', descending: true)
          .limit(limit);

      // Execute all queries
      final sentSnapshot = await sentQuery.get();
      final cancelledSnapshot = await cancelledQuery.get();
      final failedSnapshot = await failedQuery.get();

      // Combine results
      final allDocs = [
        ...sentSnapshot.docs,
        ...cancelledSnapshot.docs,
        ...failedSnapshot.docs,
      ];

      // Filter by userId if provided
      var results = allDocs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      if (userId != null) {
        results = results.where((doc) => doc['senderId'] == userId).toList();
      }

      // Sort by scheduledFor
      results.sort((a, b) {
        final aTime = (a['scheduledFor'] as Timestamp).toDate();
        final bTime = (b['scheduledFor'] as Timestamp).toDate();
        return bTime.compareTo(aTime);
      });

      // Return only the requested limit
      return results.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting scheduled messages history: $e');
      return [];
    }
  }

  /// Clean up old sent/cancelled messages (admin function)
  Future<int> cleanupOldScheduledMessages({
    required String groupId,
    int daysOld = 30,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));

      // Query for sent messages
      final sentSnapshot = await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'sent')
          .where('scheduledFor', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      // Query for cancelled messages
      final cancelledSnapshot = await _firestore
          .collection('groups/$groupId/scheduled_messages')
          .where('status', isEqualTo: 'cancelled')
          .where('scheduledFor', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      int deletedCount = 0;
      final batch = _firestore.batch();

      for (final doc in [...sentSnapshot.docs, ...cancelledSnapshot.docs]) {
        batch.delete(doc.reference);
        deletedCount++;
      }

      if (deletedCount > 0) {
        await batch.commit();
        Logger.info('Cleaned up $deletedCount old scheduled messages');
      }

      return deletedCount;
    } catch (e) {
      Logger.error('Error cleaning up scheduled messages: $e');
      return 0;
    }
  }
}

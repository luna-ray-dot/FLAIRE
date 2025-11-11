import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_thread.dart';
import '../utils/logger.dart';

/// Service for managing message threads and replies
///
/// Provides functionality for:
/// - Creating threads from messages
/// - Adding replies to threads
/// - Streaming thread updates
/// - Managing thread participants
class MessageThreadService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new thread from a message
  ///
  /// Returns the thread ID if successful, null otherwise
  Future<String?> createThread({
    required String groupId,
    required String parentMessageId,
    required String parentMessageContent,
    required String parentSenderId,
    required String parentSenderName,
    required DateTime parentTimestamp,
  }) async {
    try {
      // Check if thread already exists for this message
      final existingThread = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .where('parentMessageId', isEqualTo: parentMessageId)
          .limit(1)
          .get();

      if (existingThread.docs.isNotEmpty) {
        Logger.info('Thread already exists for message: $parentMessageId');
        return existingThread.docs.first.id;
      }

      // Create new thread
      final threadRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc();

      final thread = MessageThread(
        id: threadRef.id,
        groupId: groupId,
        parentMessageId: parentMessageId,
        parentMessageContent: parentMessageContent,
        parentSenderId: parentSenderId,
        parentSenderName: parentSenderName,
        parentTimestamp: parentTimestamp,
        replyCount: 0,
        participantIds: [parentSenderId],
        participantNames: [parentSenderName],
        lastReplyAt: DateTime.now(),
      );

      await threadRef.set(thread.toFirestore());

      Logger.info('Thread created: ${threadRef.id}');
      return threadRef.id;
    } catch (e) {
      Logger.error('Error creating thread: $e');
      return null;
    }
  }

  /// Add a reply to a thread
  Future<bool> addReply({
    required String groupId,
    required String threadId,
    required String parentMessageId,
    required String senderId,
    required String senderName,
    required String content,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final batch = _firestore.batch();

      // Create reply document
      final replyRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId)
          .collection('replies')
          .doc();

      final reply = ThreadReply(
        id: replyRef.id,
        threadId: threadId,
        groupId: groupId,
        parentMessageId: parentMessageId,
        senderId: senderId,
        senderName: senderName,
        content: content,
        timestamp: DateTime.now(),
        metadata: metadata,
      );

      batch.set(replyRef, reply.toFirestore());

      // Update thread metadata
      final threadRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId);

      // Get current thread data
      final threadDoc = await threadRef.get();
      if (!threadDoc.exists) {
        Logger.error('Thread not found: $threadId');
        return false;
      }

      final threadData = threadDoc.data()!;
      final participantIds =
          List<String>.from(threadData['participantIds'] ?? []);
      final participantNames =
          List<String>.from(threadData['participantNames'] ?? []);

      // Add new participant if not already in thread
      if (!participantIds.contains(senderId)) {
        participantIds.add(senderId);
        participantNames.add(senderName);
      }

      batch.update(threadRef, {
        'replyCount': FieldValue.increment(1),
        'lastReplyAt': Timestamp.fromDate(DateTime.now()),
        'lastReplyContent': content,
        'lastReplySenderId': senderId,
        'lastReplySenderName': senderName,
        'participantIds': participantIds,
        'participantNames': participantNames,
      });

      await batch.commit();

      Logger.info('Reply added to thread: $threadId');
      return true;
    } catch (e) {
      Logger.error('Error adding reply: $e');
      return false;
    }
  }

  /// Stream thread data
  Stream<MessageThread?> streamThread({
    required String groupId,
    required String threadId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('threads')
        .doc(threadId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return MessageThread.fromFirestore(doc);
    });
  }

  /// Stream replies for a thread
  Stream<List<ThreadReply>> streamReplies({
    required String groupId,
    required String threadId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('threads')
        .doc(threadId)
        .collection('replies')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ThreadReply.fromFirestore(doc))
          .where((reply) => !reply.isDeleted)
          .toList();
    });
  }

  /// Get thread for a message (if exists)
  Future<MessageThread?> getThreadForMessage({
    required String groupId,
    required String messageId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .where('parentMessageId', isEqualTo: messageId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return MessageThread.fromFirestore(snapshot.docs.first);
    } catch (e) {
      Logger.error('Error getting thread for message: $e');
      return null;
    }
  }

  /// Delete a reply
  Future<bool> deleteReply({
    required String groupId,
    required String threadId,
    required String replyId,
  }) async {
    try {
      final batch = _firestore.batch();

      // Mark reply as deleted
      final replyRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId)
          .collection('replies')
          .doc(replyId);

      batch.update(replyRef, {
        'isDeleted': true,
        'content': '[Deleted]',
      });

      // Decrement reply count
      final threadRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId);

      batch.update(threadRef, {
        'replyCount': FieldValue.increment(-1),
      });

      await batch.commit();

      Logger.info('Reply deleted: $replyId');
      return true;
    } catch (e) {
      Logger.error('Error deleting reply: $e');
      return false;
    }
  }

  /// Edit a reply
  Future<bool> editReply({
    required String groupId,
    required String threadId,
    required String replyId,
    required String newContent,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId)
          .collection('replies')
          .doc(replyId)
          .update({
        'content': newContent,
        'isEdited': true,
        'editedAt': Timestamp.fromDate(DateTime.now()),
      });

      Logger.info('Reply edited: $replyId');
      return true;
    } catch (e) {
      Logger.error('Error editing reply: $e');
      return false;
    }
  }

  /// Add reaction to reply
  Future<bool> addReactionToReply({
    required String groupId,
    required String threadId,
    required String replyId,
    required String userId,
    required String reaction,
  }) async {
    try {
      final replyRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId)
          .collection('replies')
          .doc(replyId);

      await replyRef.update({
        'reactions': FieldValue.arrayUnion([userId]),
        'reactionsByType.$reaction': FieldValue.arrayUnion([userId]),
      });

      Logger.info('Reaction added to reply: $replyId');
      return true;
    } catch (e) {
      Logger.error('Error adding reaction to reply: $e');
      return false;
    }
  }

  /// Remove reaction from reply
  Future<bool> removeReactionFromReply({
    required String groupId,
    required String threadId,
    required String replyId,
    required String userId,
  }) async {
    try {
      final replyRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('threads')
          .doc(threadId)
          .collection('replies')
          .doc(replyId);

      // Get current reactions
      final doc = await replyRef.get();
      if (!doc.exists) return false;

      final data = doc.data()!;
      final reactionsByType = Map<String, List<String>>.from(
        (data['reactionsByType'] as Map<String, dynamic>?)?.map(
              (key, value) => MapEntry(key, List<String>.from(value as List)),
            ) ??
            {},
      );

      // Remove user from all reaction types
      final updates = <String, dynamic>{
        'reactions': FieldValue.arrayRemove([userId]),
      };

      for (final entry in reactionsByType.entries) {
        if (entry.value.contains(userId)) {
          updates['reactionsByType.${entry.key}'] =
              FieldValue.arrayRemove([userId]);
        }
      }

      await replyRef.update(updates);

      Logger.info('Reaction removed from reply: $replyId');
      return true;
    } catch (e) {
      Logger.error('Error removing reaction from reply: $e');
      return false;
    }
  }

  /// Get reply count for a message
  Future<int> getReplyCount({
    required String groupId,
    required String messageId,
  }) async {
    try {
      final thread = await getThreadForMessage(
        groupId: groupId,
        messageId: messageId,
      );

      return thread?.replyCount ?? 0;
    } catch (e) {
      Logger.error('Error getting reply count: $e');
      return 0;
    }
  }
}

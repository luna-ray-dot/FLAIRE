import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/conversation.dart';
import '../utils/logger.dart';

class ConversationService {
  ConversationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  // Get reference to user's conversations collection
  CollectionReference _getUserConversationsRef(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('conversations');
  }

  // ============================================================================
  // CREATE
  // ============================================================================

  Future<Conversation> createConversation(String userId, String title) async {
    try {
      final now = DateTime.now();
      final docRef = _getUserConversationsRef(userId).doc();

      final conversation = Conversation(
        id: docRef.id,
        title: title,
        userId: userId,
        createdAt: now,
        updatedAt: now,
      );

      await docRef.set(conversation.toMap());
      Logger.info('Conversation created: ${conversation.id}');
      return conversation;
    } catch (e) {
      Logger.error('Error creating conversation: $e');
      rethrow;
    }
  }

  // ============================================================================
  // READ
  // ============================================================================

  Future<List<Conversation>> getUserConversations(String userId,
      {bool includeArchived = false}) async {
    try {
      Query query = _getUserConversationsRef(userId);

      if (!includeArchived) {
        query = query.where('isArchived', isEqualTo: false);
      }

      final snapshot = await query.get();
      final conversations = snapshot.docs
          .map(
              (doc) => Conversation.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Sort: pinned first, then by most recent
      conversations.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

      Logger.info(
          'Loaded ${conversations.length} conversations for user $userId');
      return conversations;
    } catch (e) {
      Logger.error('Error loading conversations: $e');
      return [];
    }
  }

  Stream<List<Conversation>> watchUserConversations(String userId,
      {bool includeArchived = false}) {
    try {
      Query query = _getUserConversationsRef(userId);

      if (!includeArchived) {
        query = query.where('isArchived', isEqualTo: false);
      }

      return query.snapshots().map((snapshot) {
        final conversations = snapshot.docs
            .map((doc) =>
                Conversation.fromMap(doc.data() as Map<String, dynamic>))
            .toList();

        // Sort: pinned first, then by most recent
        conversations.sort((a, b) {
          if (a.isPinned && !b.isPinned) return -1;
          if (!a.isPinned && b.isPinned) return 1;
          return b.updatedAt.compareTo(a.updatedAt);
        });

        return conversations;
      });
    } catch (e) {
      Logger.error('Error watching conversations: $e');
      return Stream.value([]);
    }
  }

  Future<Conversation?> getConversation(
      String userId, String conversationId) async {
    try {
      final doc =
          await _getUserConversationsRef(userId).doc(conversationId).get();
      if (doc.exists) {
        return Conversation.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting conversation: $e');
      return null;
    }
  }

  // ============================================================================
  // UPDATE
  // ============================================================================

  Future<void> updateConversationTitle(
      String userId, String conversationId, String title) async {
    try {
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'title': title,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      Logger.info('Conversation title updated: $conversationId');
    } catch (e) {
      Logger.error('Error updating conversation title: $e');
      rethrow;
    }
  }

  Future<void> updateLastMessage(
      String userId, String conversationId, String lastMessage) async {
    try {
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'lastMessage': lastMessage,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      Logger.error('Error updating last message: $e');
      // Don't rethrow - this is non-critical
    }
  }

  Future<void> incrementMessageCount(
      String userId, String conversationId) async {
    try {
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'messageCount': FieldValue.increment(1),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      Logger.error('Error incrementing message count: $e');
      // Don't rethrow - this is non-critical
    }
  }

  // ============================================================================
  // DELETE
  // ============================================================================

  Future<void> deleteConversation(String userId, String conversationId) async {
    try {
      // Delete the conversation document
      await _getUserConversationsRef(userId).doc(conversationId).delete();

      // Note: In a production app, you might also want to delete associated messages
      // or move them to an archive. For now, we just delete the conversation metadata.

      Logger.info('Conversation deleted: $conversationId');
    } catch (e) {
      Logger.error('Error deleting conversation: $e');
      rethrow;
    }
  }

  // ============================================================================
  // ACTIONS
  // ============================================================================

  Future<void> pinConversation(
      String userId, String conversationId, bool isPinned) async {
    try {
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'isPinned': isPinned,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      Logger.info(
          'Conversation ${isPinned ? 'pinned' : 'unpinned'}: $conversationId');
    } catch (e) {
      Logger.error('Error pinning conversation: $e');
      rethrow;
    }
  }

  Future<void> archiveConversation(
      String userId, String conversationId, bool isArchived) async {
    try {
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'isArchived': isArchived,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      Logger.info(
          'Conversation ${isArchived ? 'archived' : 'unarchived'}: $conversationId');
    } catch (e) {
      Logger.error('Error archiving conversation: $e');
      rethrow;
    }
  }

  // ============================================================================
  // SEARCH
  // ============================================================================

  List<Conversation> searchConversations(
      List<Conversation> conversations, String query) {
    if (query.isEmpty) return conversations;

    final lowerQuery = query.toLowerCase();
    return conversations.where((conv) {
      return conv.title.toLowerCase().contains(lowerQuery) ||
          (conv.lastMessage?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  // ============================================================================
  // BATCH OPERATIONS
  // ============================================================================

  Future<void> deleteMultipleConversations(
      String userId, List<String> conversationIds) async {
    try {
      final batch = _firestore.batch();
      for (final id in conversationIds) {
        batch.delete(_getUserConversationsRef(userId).doc(id));
      }
      await batch.commit();
      Logger.info('Deleted ${conversationIds.length} conversations');
    } catch (e) {
      Logger.error('Error deleting multiple conversations: $e');
      rethrow;
    }
  }

  Future<void> archiveMultipleConversations(
      String userId, List<String> conversationIds, bool isArchived) async {
    try {
      final batch = _firestore.batch();
      for (final id in conversationIds) {
        batch.update(
          _getUserConversationsRef(userId).doc(id),
          {
            'isArchived': isArchived,
            'updatedAt': Timestamp.fromDate(DateTime.now()),
          },
        );
      }
      await batch.commit();
      Logger.info(
          '${isArchived ? 'Archived' : 'Unarchived'} ${conversationIds.length} conversations');
    } catch (e) {
      Logger.error('Error archiving multiple conversations: $e');
      rethrow;
    }
  }
}

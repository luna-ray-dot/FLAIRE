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
      // Get all conversations first, then filter in memory
      // This is because Firestore doesn't support OR queries with null values
      final snapshot = await _getUserConversationsRef(userId).get();

      List<Conversation> conversations = snapshot.docs
          .map(
              (doc) => Conversation.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Filter archived if needed
      if (!includeArchived) {
        conversations = conversations.where((c) => !c.isArchived).toList();
      }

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
      // Watch all conversations and filter in memory to handle null isArchived
      return _getUserConversationsRef(userId).snapshots().map((snapshot) {
        List<Conversation> conversations = snapshot.docs
            .map((doc) =>
                Conversation.fromMap(doc.data() as Map<String, dynamic>))
            .toList();

        // Filter archived if needed
        if (!includeArchived) {
          conversations = conversations.where((c) => !c.isArchived).toList();
        }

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
      // First, delete all messages in this conversation
      final messagesSnapshot = await _getUserConversationsRef(userId)
          .doc(conversationId)
          .collection('messages')
          .get();

      // Delete messages in batches (Firestore allows up to 500 operations per batch)
      if (messagesSnapshot.docs.isNotEmpty) {
        final batch = _firestore.batch();
        for (final doc in messagesSnapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        Logger.info(
            'Deleted ${messagesSnapshot.docs.length} messages from conversation $conversationId');
      }

      // Then delete the conversation document itself
      await _getUserConversationsRef(userId).doc(conversationId).delete();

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

  // ============================================================================
  // CONVERSATION BRANCHING (ChatGPT Parity)
  // ============================================================================

  /// Create a new branch from a specific message in the conversation
  /// This allows users to explore alternative conversation paths
  Future<ConversationBranch> createBranch({
    required String userId,
    required String conversationId,
    required String parentMessageId,
    String? branchName,
  }) async {
    try {
      final now = DateTime.now();
      final branchId = '${conversationId}_branch_${now.millisecondsSinceEpoch}';
      final name = branchName ?? 'Branch ${now.millisecondsSinceEpoch % 1000}';

      final branch = ConversationBranch(
        id: branchId,
        name: name,
        parentMessageId: parentMessageId,
        createdAt: now,
      );

      // Update conversation with new branch
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'branches': FieldValue.arrayUnion([branch.toMap()]),
        'activeBranchId': branchId,
        'updatedAt': Timestamp.fromDate(now),
      });

      Logger.info('Created branch $branchId from message $parentMessageId');
      return branch;
    } catch (e) {
      Logger.error('Error creating branch: $e');
      rethrow;
    }
  }

  /// Switch to a different branch in the conversation
  Future<void> switchBranch({
    required String userId,
    required String conversationId,
    String? branchId, // null = main thread
  }) async {
    try {
      await _getUserConversationsRef(userId).doc(conversationId).update({
        'activeBranchId': branchId,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      Logger.info('Switched to branch: ${branchId ?? 'main'}');
    } catch (e) {
      Logger.error('Error switching branch: $e');
      rethrow;
    }
  }

  /// Rename a branch
  Future<void> renameBranch({
    required String userId,
    required String conversationId,
    required String branchId,
    required String newName,
  }) async {
    try {
      // Get current conversation
      final conv = await getConversation(userId, conversationId);
      if (conv == null) throw Exception('Conversation not found');

      // Update branch name
      final updatedBranches = conv.branches.map((b) {
        if (b.id == branchId) {
          return ConversationBranch(
            id: b.id,
            name: newName,
            parentMessageId: b.parentMessageId,
            createdAt: b.createdAt,
            messageCount: b.messageCount,
          );
        }
        return b;
      }).toList();

      await _getUserConversationsRef(userId).doc(conversationId).update({
        'branches': updatedBranches.map((b) => b.toMap()).toList(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      Logger.info('Renamed branch $branchId to $newName');
    } catch (e) {
      Logger.error('Error renaming branch: $e');
      rethrow;
    }
  }

  /// Delete a branch
  Future<void> deleteBranch({
    required String userId,
    required String conversationId,
    required String branchId,
  }) async {
    try {
      // Get current conversation
      final conv = await getConversation(userId, conversationId);
      if (conv == null) throw Exception('Conversation not found');

      // Remove branch
      final updatedBranches =
          conv.branches.where((b) => b.id != branchId).toList();

      // If active branch is deleted, switch to main
      final newActiveBranch =
          conv.activeBranchId == branchId ? null : conv.activeBranchId;

      await _getUserConversationsRef(userId).doc(conversationId).update({
        'branches': updatedBranches.map((b) => b.toMap()).toList(),
        'activeBranchId': newActiveBranch,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      Logger.info('Deleted branch $branchId');
    } catch (e) {
      Logger.error('Error deleting branch: $e');
      rethrow;
    }
  }

  /// Get all branches for a conversation
  Future<List<ConversationBranch>> getBranches(
      String userId, String conversationId) async {
    try {
      final conv = await getConversation(userId, conversationId);
      return conv?.branches ?? [];
    } catch (e) {
      Logger.error('Error getting branches: $e');
      return [];
    }
  }
}

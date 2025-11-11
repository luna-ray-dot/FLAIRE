import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Enterprise-grade Team Chat Service
///
/// Features:
/// - Real-time messaging with Firestore streams
/// - Message persistence and history
/// - Quick messages (predefined phrases)
/// - Typing indicators
/// - Read receipts
/// - Message reactions (emoji)
/// - Message editing and deletion
/// - User presence tracking
/// - Message pagination
/// - Spam prevention
class TeamChatService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  static final CollectionReference _messagesRef =
      _firestore.collection('teamMessages');
  static final CollectionReference _typingRef =
      _firestore.collection('teamTyping');
  static final CollectionReference _presenceRef =
      _firestore.collection('teamPresence');

  // Quick messages (pre-defined)
  static const List<String> quickMessages = [
    '👍 Nice!',
    '⚡ Go go go!',
    '🎯 Focus!',
    '🛡️ Defend!',
    '⚔️ Attack!',
    '💪 We got this!',
    '🔥 On fire!',
    '✅ Ready!',
    '❌ Not ready',
    '🤔 Thinking...',
  ];

  // Configuration
  static const Duration _typingTimeout = Duration(seconds: 3);

  // ============================================================================
  // MESSAGE MANAGEMENT
  // ============================================================================

  /// Send a message to team chat
  Future<String> sendMessage({
    required String teamId,
    required String userId,
    required String username,
    required String message,
    String? avatarUrl,
    MessageType type = MessageType.text,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Validate message
      if (message.trim().isEmpty) {
        throw Exception('Message cannot be empty');
      }

      if (message.length > 500) {
        throw Exception('Message too long (max 500 characters)');
      }

      // Create message document
      final messageDoc = _messagesRef.doc();
      final messageData = {
        'messageId': messageDoc.id,
        'teamId': teamId,
        'userId': userId,
        'username': username,
        'avatarUrl': avatarUrl,
        'message': message.trim(),
        'type': type.name,
        'metadata': metadata,
        'reactions': {}, // userId -> emoji
        'isEdited': false,
        'isDeleted': false,
        'timestamp': FieldValue.serverTimestamp(),
        'editedAt': null,
        'readBy': {userId: FieldValue.serverTimestamp()}, // Auto-read by sender
      };

      await messageDoc.set(messageData);

      // Clear typing indicator
      await stopTyping(teamId: teamId, userId: userId);

      Logger.info('Message sent to team $teamId by $userId');
      return messageDoc.id;
    } catch (e) {
      Logger.error('Failed to send message: $e');
      rethrow;
    }
  }

  /// Send quick message
  Future<String> sendQuickMessage({
    required String teamId,
    required String userId,
    required String username,
    required String quickMessage,
    String? avatarUrl,
  }) async {
    if (!quickMessages.contains(quickMessage)) {
      throw Exception('Invalid quick message');
    }

    return sendMessage(
      teamId: teamId,
      userId: userId,
      username: username,
      message: quickMessage,
      avatarUrl: avatarUrl,
      type: MessageType.quick,
    );
  }

  /// Edit message (user can only edit their own messages within 5 minutes)
  Future<void> editMessage({
    required String messageId,
    required String userId,
    required String newMessage,
  }) async {
    try {
      final doc = await _messagesRef.doc(messageId).get();

      if (!doc.exists) {
        throw Exception('Message not found');
      }

      final data = doc.data() as Map<String, dynamic>;

      // Verify ownership
      if (data['userId'] != userId) {
        throw Exception('Can only edit your own messages');
      }

      // Check if already deleted
      if (data['isDeleted'] == true) {
        throw Exception('Cannot edit deleted message');
      }

      // Check edit time limit (5 minutes)
      final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
      if (timestamp != null) {
        final timeSinceSent = DateTime.now().difference(timestamp);
        if (timeSinceSent.inMinutes > 5) {
          throw Exception('Can only edit messages within 5 minutes');
        }
      }

      // Update message
      await _messagesRef.doc(messageId).update({
        'message': newMessage.trim(),
        'isEdited': true,
        'editedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Message $messageId edited by $userId');
    } catch (e) {
      Logger.error('Failed to edit message: $e');
      rethrow;
    }
  }

  /// Delete message (user can only delete their own messages)
  Future<void> deleteMessage({
    required String messageId,
    required String userId,
  }) async {
    try {
      final doc = await _messagesRef.doc(messageId).get();

      if (!doc.exists) {
        throw Exception('Message not found');
      }

      final data = doc.data() as Map<String, dynamic>;

      // Verify ownership
      if (data['userId'] != userId) {
        throw Exception('Can only delete your own messages');
      }

      // Soft delete (keep for history)
      await _messagesRef.doc(messageId).update({
        'message': '[Message deleted]',
        'isDeleted': true,
        'editedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Message $messageId deleted by $userId');
    } catch (e) {
      Logger.error('Failed to delete message: $e');
      rethrow;
    }
  }

  /// Add reaction to message
  Future<void> addReaction({
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    try {
      await _messagesRef.doc(messageId).update({
        'reactions.$userId': emoji,
      });

      Logger.info('Reaction $emoji added to message $messageId by $userId');
    } catch (e) {
      Logger.error('Failed to add reaction: $e');
      rethrow;
    }
  }

  /// Remove reaction from message
  Future<void> removeReaction({
    required String messageId,
    required String userId,
  }) async {
    try {
      await _messagesRef.doc(messageId).update({
        'reactions.$userId': FieldValue.delete(),
      });

      Logger.info('Reaction removed from message $messageId by $userId');
    } catch (e) {
      Logger.error('Failed to remove reaction: $e');
      rethrow;
    }
  }

  // ============================================================================
  // READ RECEIPTS
  // ============================================================================

  /// Mark message as read
  Future<void> markMessageAsRead({
    required String messageId,
    required String userId,
  }) async {
    try {
      await _messagesRef.doc(messageId).update({
        'readBy.$userId': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Failed to mark message as read: $e');
      // Don't rethrow - read receipts are non-critical
    }
  }

  /// Mark all messages as read for user
  Future<void> markAllMessagesAsRead({
    required String teamId,
    required String userId,
  }) async {
    try {
      final snapshot = await _messagesRef
          .where('teamId', isEqualTo: teamId)
          .where('readBy.$userId', isNull: true)
          .limit(100) // Limit to prevent timeout
          .get();

      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {
          'readBy.$userId': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      Logger.info(
          'Marked ${snapshot.docs.length} messages as read for $userId');
    } catch (e) {
      Logger.error('Failed to mark all messages as read: $e');
      rethrow;
    }
  }

  /// Get unread message count
  Future<int> getUnreadCount({
    required String teamId,
    required String userId,
  }) async {
    try {
      final snapshot = await _messagesRef
          .where('teamId', isEqualTo: teamId)
          .where('readBy.$userId', isNull: true)
          .where('userId', isNotEqualTo: userId) // Exclude own messages
          .get();

      return snapshot.docs.length;
    } catch (e) {
      Logger.error('Failed to get unread count: $e');
      return 0;
    }
  }

  // ============================================================================
  // TYPING INDICATORS
  // ============================================================================

  /// Start typing indicator
  Future<void> startTyping({
    required String teamId,
    required String userId,
    required String username,
  }) async {
    try {
      await _typingRef.doc('${teamId}_$userId').set({
        'teamId': teamId,
        'userId': userId,
        'username': username,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Failed to start typing: $e');
      // Don't rethrow - typing indicators are non-critical
    }
  }

  /// Stop typing indicator
  Future<void> stopTyping({
    required String teamId,
    required String userId,
  }) async {
    try {
      await _typingRef.doc('${teamId}_$userId').delete();
    } catch (e) {
      Logger.error('Failed to stop typing: $e');
      // Don't rethrow - typing indicators are non-critical
    }
  }

  /// Watch typing indicators for team
  Stream<List<TypingUser>> watchTypingIndicators({
    required String teamId,
    required String excludeUserId,
  }) {
    return _typingRef
        .where('teamId', isEqualTo: teamId)
        .snapshots()
        .map((snapshot) {
      final now = DateTime.now();

      return snapshot.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final timestamp = (data['timestamp'] as Timestamp?)?.toDate();

            // Exclude current user
            if (data['userId'] == excludeUserId) return null;

            // Exclude old typing indicators (>3 seconds)
            if (timestamp != null) {
              final age = now.difference(timestamp);
              if (age > _typingTimeout) return null;
            }

            return TypingUser(
              userId: data['userId'],
              username: data['username'],
            );
          })
          .whereType<TypingUser>()
          .toList();
    });
  }

  // ============================================================================
  // MESSAGE HISTORY
  // ============================================================================

  /// Watch messages in real-time
  Stream<List<ChatMessage>> watchMessages({
    required String teamId,
    int limit = 50,
  }) {
    return _messagesRef
        .where('teamId', isEqualTo: teamId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) =>
              ChatMessage.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Get message history (paginated)
  Future<List<ChatMessage>> getMessageHistory({
    required String teamId,
    DocumentSnapshot? startAfter,
    int limit = 50,
  }) async {
    try {
      Query query = _messagesRef
          .where('teamId', isEqualTo: teamId)
          .orderBy('timestamp', descending: true);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.limit(limit).get();

      return snapshot.docs
          .map((doc) =>
              ChatMessage.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Failed to get message history: $e');
      return [];
    }
  }

  // ============================================================================
  // PRESENCE TRACKING
  // ============================================================================

  /// Update user presence
  Future<void> updatePresence({
    required String teamId,
    required String userId,
    required String username,
    required bool isOnline,
  }) async {
    try {
      await _presenceRef.doc('${teamId}_$userId').set({
        'teamId': teamId,
        'userId': userId,
        'username': username,
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Failed to update presence: $e');
      // Don't rethrow - presence is non-critical
    }
  }

  /// Watch online users
  Stream<List<OnlineUser>> watchOnlineUsers(String teamId) {
    return _presenceRef
        .where('teamId', isEqualTo: teamId)
        .where('isOnline', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) =>
              OnlineUser.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  // ============================================================================
  // UTILITY
  // ============================================================================

  /// Delete all messages for team (cleanup)
  Future<void> deleteTeamChat(String teamId) async {
    try {
      // Delete messages
      final messagesSnapshot =
          await _messagesRef.where('teamId', isEqualTo: teamId).get();

      final batch = _firestore.batch();

      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete typing indicators
      final typingSnapshot =
          await _typingRef.where('teamId', isEqualTo: teamId).get();

      for (final doc in typingSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete presence
      final presenceSnapshot =
          await _presenceRef.where('teamId', isEqualTo: teamId).get();

      for (final doc in presenceSnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      Logger.info('Team chat deleted for team $teamId');
    } catch (e) {
      Logger.error('Failed to delete team chat: $e');
      rethrow;
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// Chat message model
class ChatMessage {
  final String messageId;
  final String teamId;
  final String userId;
  final String username;
  final String? avatarUrl;
  final String message;
  final MessageType type;
  final Map<String, dynamic>? metadata;
  final Map<String, String> reactions; // userId -> emoji
  final bool isEdited;
  final bool isDeleted;
  final DateTime? timestamp;
  final DateTime? editedAt;
  final Map<String, DateTime> readBy; // userId -> timestamp

  ChatMessage({
    required this.messageId,
    required this.teamId,
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.message,
    required this.type,
    this.metadata,
    required this.reactions,
    required this.isEdited,
    required this.isDeleted,
    this.timestamp,
    this.editedAt,
    required this.readBy,
  });

  factory ChatMessage.fromFirestore(Map<String, dynamic> data) {
    return ChatMessage(
      messageId: data['messageId'] ?? '',
      teamId: data['teamId'] ?? '',
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      avatarUrl: data['avatarUrl'],
      message: data['message'] ?? '',
      type: MessageType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => MessageType.text,
      ),
      metadata: data['metadata'] as Map<String, dynamic>?,
      reactions: (data['reactions'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v.toString())) ??
          {},
      isEdited: data['isEdited'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
      editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
      readBy: (data['readBy'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, (v as Timestamp).toDate())) ??
          {},
    );
  }
}

/// Message types
enum MessageType {
  text,
  quick,
  system,
}

/// Typing user model
class TypingUser {
  final String userId;
  final String username;

  TypingUser({
    required this.userId,
    required this.username,
  });
}

/// Online user model
class OnlineUser {
  final String userId;
  final String username;
  final DateTime? lastSeen;

  OnlineUser({
    required this.userId,
    required this.username,
    this.lastSeen,
  });

  factory OnlineUser.fromFirestore(Map<String, dynamic> data) {
    return OnlineUser(
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate(),
    );
  }
}

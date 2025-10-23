import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import '../models/group.dart';
import '../models/group_message.dart';
import '../utils/logger.dart';

class AdvancedGroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Create a new study group with advanced features
  Future<Group> createAdvancedGroup({
    required String name,
    required String description,
    required String subject,
    required String adminId,
    required String adminName,
    String? iconUrl,
    GroupType type = GroupType.public,
    Map<String, dynamic>? settings,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc();
      final newGroup = Group(
        id: groupRef.id,
        name: name,
        description: description,
        subject: subject,
        icon: iconUrl ?? '📚',
        type: type,
        createdBy: adminId,
        createdAt: DateTime.now(),
        memberCount: 1,
        admins: [adminId],
        members: [adminId],
        settings: GroupSettings.fromMap(settings ?? _getDefaultGroupSettings()),
      );

      await groupRef.set(newGroup.toFirestore());

      // Create initial system message
      await _createSystemMessage(
        groupId: groupRef.id,
        content: '$adminName created the group "$name"',
        type: 'group_created',
      );

      Logger.info('Advanced group created: ${newGroup.id}');
      return newGroup;
    } catch (e) {
      Logger.error('Error creating advanced group: $e');
      rethrow;
    }
  }

  // Send text message with advanced features
  Future<void> sendTextMessage({
    required String groupId,
    required String senderId,
    required String senderName,
    required String content,
    String? replyToMessageId,
    String? replyToContent,
    List<String>? mentions,
  }) async {
    try {
      // Validate content length
      if (content.length > 5000) {
        throw Exception('Message too long. Maximum 5000 characters allowed.');
      }

      // Extract mentions from content
      final extractedMentions = _extractMentions(content);
      final allMentions = [...?mentions, ...extractedMentions];

      final message = GroupMessage(
        id: _firestore.collection('groups/$groupId/messages').doc().id,
        groupId: groupId,
        senderId: senderId,
        content: content,
        type: MessageType.text,
        timestamp: DateTime.now(),
        metadata: {
          if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
          if (replyToContent != null) 'replyToContent': replyToContent,
          if (allMentions.isNotEmpty) 'mentions': allMentions,
          'senderName': senderName,
        },
      );

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(message.id)
          .set(message.toFirestore());

      // Update group last message time
      await _updateGroupLastMessage(groupId);

      // Send notifications for mentions
      if (allMentions.isNotEmpty) {
        await _sendMentionNotifications(
            groupId, allMentions, senderName, content);
      }

      Logger.info('Text message sent to group $groupId');
    } catch (e) {
      Logger.error('Error sending text message: $e');
      rethrow;
    }
  }

  // Send voice message
  Future<void> sendVoiceMessage({
    required String groupId,
    required String senderId,
    required String senderName,
    required String voiceFilePath,
    required int duration,
  }) async {
    try {
      // Validate duration (max 2 minutes)
      if (duration > 120) {
        throw Exception('Voice message too long. Maximum 2 minutes allowed.');
      }

      // Upload voice file
      final voiceUrl = await _uploadVoiceFile(groupId, voiceFilePath);

      final message = GroupMessage(
        id: _firestore.collection('groups/$groupId/messages').doc().id,
        groupId: groupId,
        senderId: senderId,
        content: 'Voice message',
        type: MessageType.voice,
        timestamp: DateTime.now(),
        metadata: {
          'mediaType': 'voice',
          'voiceUrl': voiceUrl,
          'voiceDuration': duration,
          'senderName': senderName,
        },
      );

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(message.id)
          .set(message.toFirestore());

      await _updateGroupLastMessage(groupId);
      Logger.info('Voice message sent to group $groupId');
    } catch (e) {
      Logger.error('Error sending voice message: $e');
      rethrow;
    }
  }

  // Send file attachment
  Future<void> sendFileMessage({
    required String groupId,
    required String senderId,
    required String senderName,
    required String filePath,
    required String fileName,
    required int fileSize,
  }) async {
    try {
      // Validate file size (max 50MB)
      if (fileSize > 50 * 1024 * 1024) {
        throw Exception('File too large. Maximum 50MB allowed.');
      }

      // Upload file
      final fileUrl = await _uploadFile(groupId, filePath, fileName);

      final message = GroupMessage(
        id: _firestore.collection('groups/$groupId/messages').doc().id,
        groupId: groupId,
        senderId: senderId,
        content: 'File: $fileName',
        type: MessageType.file,
        timestamp: DateTime.now(),
        metadata: {
          'fileUrl': fileUrl,
          'fileName': fileName,
          'fileSize': fileSize,
          'senderName': senderName,
        },
      );

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(message.id)
          .set(message.toFirestore());

      await _updateGroupLastMessage(groupId);
      Logger.info('File message sent to group $groupId');
    } catch (e) {
      Logger.error('Error sending file message: $e');
      rethrow;
    }
  }

  // Share flashcard deck
  Future<void> shareFlashcardDeck({
    required String groupId,
    required String senderId,
    required String senderName,
    required String deckId,
    required String deckName,
  }) async {
    try {
      final message = GroupMessage(
        id: _firestore.collection('groups/$groupId/messages').doc().id,
        groupId: groupId,
        senderId: senderId,
        content: 'Shared flashcard deck: $deckName',
        type: MessageType.flashcard,
        timestamp: DateTime.now(),
        metadata: {
          'flashcardDeckId': deckId,
          'deckName': deckName,
          'kind': 'flashcard_share',
          'senderName': senderName,
        },
      );

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(message.id)
          .set(message.toFirestore());

      await _updateGroupLastMessage(groupId);
      Logger.info('Flashcard deck shared in group $groupId');
    } catch (e) {
      Logger.error('Error sharing flashcard deck: $e');
      rethrow;
    }
  }

  // Add reaction to message
  Future<void> addReaction({
    required String groupId,
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    try {
      final messageRef =
          _firestore.collection('groups/$groupId/messages').doc(messageId);

      await _firestore.runTransaction((transaction) async {
        final messageDoc = await transaction.get(messageRef);
        if (!messageDoc.exists) return;

        final messageData = messageDoc.data()!;
        final reactionsByType = Map<String, List<String>>.from(
            messageData['reactionsByType']?.map(
                    (key, value) => MapEntry(key, List<String>.from(value))) ??
                {});

        // Remove user from all other reactions for this message
        reactionsByType.forEach((emojiKey, userIds) {
          userIds.remove(userId);
        });
        reactionsByType.removeWhere((key, value) => value.isEmpty);

        // Add user to this reaction
        reactionsByType[emoji] ??= [];
        if (!reactionsByType[emoji]!.contains(userId)) {
          reactionsByType[emoji]!.add(userId);
        }

        transaction.update(messageRef, {
          'reactionsByType': reactionsByType,
          'reactions': reactionsByType.keys.toList(),
        });
      });

      Logger.info('Reaction added to message $messageId');
    } catch (e) {
      Logger.error('Error adding reaction: $e');
      rethrow;
    }
  }

  // Remove reaction from message
  Future<void> removeReaction({
    required String groupId,
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    try {
      final messageRef =
          _firestore.collection('groups/$groupId/messages').doc(messageId);

      await _firestore.runTransaction((transaction) async {
        final messageDoc = await transaction.get(messageRef);
        if (!messageDoc.exists) return;

        final messageData = messageDoc.data()!;
        final reactionsByType = Map<String, List<String>>.from(
            messageData['reactionsByType']?.map(
                    (key, value) => MapEntry(key, List<String>.from(value))) ??
                {});

        reactionsByType[emoji]?.remove(userId);
        if (reactionsByType[emoji]?.isEmpty ?? true) {
          reactionsByType.remove(emoji);
        }

        transaction.update(messageRef, {
          'reactionsByType': reactionsByType,
          'reactions': reactionsByType.keys.toList(),
        });
      });

      Logger.info('Reaction removed from message $messageId');
    } catch (e) {
      Logger.error('Error removing reaction: $e');
      rethrow;
    }
  }

  // Pin message
  Future<void> pinMessage({
    required String groupId,
    required String messageId,
    required String adminId,
  }) async {
    try {
      // Check if user is admin
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can pin messages');
      }

      // Check pin limit (max 10)
      final pinnedCount = await _getPinnedMessagesCount(groupId);
      if (pinnedCount >= 10) {
        throw Exception('Maximum 10 pinned messages allowed');
      }

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(messageId)
          .update({'isPinned': true});

      Logger.info('Message pinned in group $groupId');
    } catch (e) {
      Logger.error('Error pinning message: $e');
      rethrow;
    }
  }

  // Unpin message
  Future<void> unpinMessage({
    required String groupId,
    required String messageId,
    required String adminId,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can unpin messages');
      }

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(messageId)
          .update({'isPinned': false});

      Logger.info('Message unpinned in group $groupId');
    } catch (e) {
      Logger.error('Error unpinning message: $e');
      rethrow;
    }
  }

  // Edit message
  Future<void> editMessage({
    required String groupId,
    required String messageId,
    required String userId,
    required String newContent,
  }) async {
    try {
      // Check if user can edit this message
      final canEdit = await _canUserEditMessage(groupId, messageId, userId);
      if (!canEdit) {
        throw Exception('You cannot edit this message');
      }

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(messageId)
          .update({
        'content': newContent,
        'editedAt': DateTime.now(),
      });

      Logger.info('Message edited in group $groupId');
    } catch (e) {
      Logger.error('Error editing message: $e');
      rethrow;
    }
  }

  // Delete message
  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
    required String userId,
    String? reason,
  }) async {
    try {
      // Check if user can delete this message
      final canDelete = await _canUserDeleteMessage(groupId, messageId, userId);
      if (!canDelete) {
        throw Exception('You cannot delete this message');
      }

      await _firestore
          .collection('groups/$groupId/messages')
          .doc(messageId)
          .update({
        'isDeleted': true,
        'deleteReason': reason,
        'deletedAt': DateTime.now(),
        'deletedBy': userId,
      });

      Logger.info('Message deleted in group $groupId');
    } catch (e) {
      Logger.error('Error deleting message: $e');
      rethrow;
    }
  }

  // Stream group messages with advanced features
  Stream<List<GroupMessage>> streamGroupMessages(String groupId) {
    return _firestore
        .collection('groups/$groupId/messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupMessage.fromFirestore(doc))
            .toList());
  }

  // Stream pinned messages
  Stream<List<GroupMessage>> streamPinnedMessages(String groupId) {
    return _firestore
        .collection('groups/$groupId/messages')
        .where('isPinned', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupMessage.fromFirestore(doc))
            .toList());
  }

  // Helper methods
  Map<String, dynamic> _getDefaultGroupSettings() {
    return {
      'allowMemberInvites': true,
      'allowFileSharing': true,
      'allowVoiceMessages': true,
      'allowReactions': true,
      'allowMentions': true,
      'maxMessageLength': 5000,
      'maxVoiceDuration': 120,
      'maxFileSize': 50 * 1024 * 1024, // 50MB
      'maxPinnedMessages': 10,
      'autoDeleteMessages': false,
      'autoDeleteAfterDays': 30,
    };
  }

  List<String> _extractMentions(String content) {
    final mentionRegex = RegExp(r'@(\w+)');
    return mentionRegex
        .allMatches(content)
        .map((match) => match.group(1)!)
        .toList();
  }

  Future<void> _createSystemMessage({
    required String groupId,
    required String content,
    required String type,
  }) async {
    final message = GroupMessage(
      id: _firestore.collection('groups/$groupId/messages').doc().id,
      groupId: groupId,
      senderId: 'system',
      content: content,
      type: MessageType.system,
      timestamp: DateTime.now(),
      metadata: {'systemEvent': type},
    );

    await _firestore
        .collection('groups/$groupId/messages')
        .doc(message.id)
        .set(message.toFirestore());
  }

  Future<void> _updateGroupLastMessage(String groupId) async {
    await _firestore.collection('groups').doc(groupId).update({
      'lastMessageAt': DateTime.now(),
    });
  }

  Future<void> _sendMentionNotifications(
    String groupId,
    List<String> mentions,
    String senderName,
    String content,
  ) async {
    // Implementation for sending push notifications
    // This would integrate with your notification service
    Logger.info('Sending mention notifications for: $mentions');
  }

  Future<String> _uploadVoiceFile(String groupId, String filePath) async {
    final file = File(filePath);
    final fileName = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final ref = _storage.ref().child('groups/$groupId/voice/$fileName');

    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<String> _uploadFile(
      String groupId, String filePath, String fileName) async {
    final file = File(filePath);
    final fileExtension = path.extension(fileName);
    final uniqueFileName =
        '${DateTime.now().millisecondsSinceEpoch}$fileExtension';
    final ref = _storage.ref().child('groups/$groupId/files/$uniqueFileName');

    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<bool> _isUserAdmin(String groupId, String userId) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    if (!groupDoc.exists) return false;

    final adminIds = List<String>.from(groupDoc.data()!['admins'] ?? []);
    return adminIds.contains(userId);
  }

  Future<int> _getPinnedMessagesCount(String groupId) async {
    final snapshot = await _firestore
        .collection('groups/$groupId/messages')
        .where('isPinned', isEqualTo: true)
        .get();

    return snapshot.docs.length;
  }

  Future<bool> _canUserEditMessage(
      String groupId, String messageId, String userId) async {
    final messageDoc = await _firestore
        .collection('groups/$groupId/messages')
        .doc(messageId)
        .get();

    if (!messageDoc.exists) return false;

    final messageData = messageDoc.data()!;
    final senderId = messageData['senderId'];

    // User can edit their own text messages
    return senderId == userId && (messageData['type'] == 'text');
  }

  Future<bool> _canUserDeleteMessage(
      String groupId, String messageId, String userId) async {
    final isAdmin = await _isUserAdmin(groupId, userId);
    if (isAdmin) return true;

    final messageDoc = await _firestore
        .collection('groups/$groupId/messages')
        .doc(messageId)
        .get();

    if (!messageDoc.exists) return false;

    final messageData = messageDoc.data()!;
    final senderId = messageData['senderId'];

    // User can delete their own messages
    return senderId == userId;
  }
}

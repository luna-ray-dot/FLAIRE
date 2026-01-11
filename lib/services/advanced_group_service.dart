import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import '../models/group.dart';
import '../models/groups/group_message.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

class AdvancedGroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Create a new study group with advanced features
  // 🚀 FULLY WIRED: Creator automatically becomes OWNER with full permissions
  Future<Group> createAdvancedGroup({
    required String name,
    required String description,
    required String subject,
    required String adminId,
    required String adminName,
    String? iconUrl,
    String? profileImage,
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
        createdBy: adminId, // 🎯 CREATOR IS OWNER
        createdAt: DateTime.now(),
        memberCount: 1,
        admins: [adminId], // 🎯 CREATOR IN ADMINS LIST
        members: [adminId], // 🎯 CREATOR IN MEMBERS LIST
        settings: GroupSettings.fromMap(settings ?? _getDefaultGroupSettings()),
      );

      // 🚀 TRANSACTION: Atomic group creation with owner member record
      await _firestore.runTransaction((transaction) async {
        // Create group document
        transaction.set(groupRef, newGroup.toFirestore());

        // 🚀 CREATE ENHANCED MEMBER RECORD FOR OWNER
        final ownerMember = EnhancedGroupMember(
          userId: adminId,
          userName: adminName,
          profileImage: profileImage,
          role: MemberRole.owner, // 🎯 OWNER ROLE WITH FULL PERMISSIONS
          permissions: MemberPermissions.owner, // 🎯 ALL PERMISSIONS
          joinedAt: DateTime.now(),
          isOnline: true,
          messageCount: 0,
        );

        final memberRef =
            _firestore.collection('groups/${groupRef.id}/members').doc(adminId);
        transaction.set(memberRef, ownerMember.toFirestore());

        // 🔧 FIX: Add group to user's groups array for getUserGroups to work
        final userRef = _firestore.collection('users').doc(adminId);
        transaction.update(userRef, {
          'groups': FieldValue.arrayUnion([groupRef.id]),
        });
      });

      // Create initial system message
      await _createSystemMessage(
        groupId: groupRef.id,
        content: '$adminName created the group "$name"',
        type: 'group_created',
      );

      Logger.info(
          'Advanced group created: ${newGroup.id} with owner: $adminId');
      return newGroup;
    } catch (e) {
      Logger.error('Error creating advanced group: $e');
      rethrow;
    }
  }

  // 🚀 FULLY WIRED: Join group with automatic EnhancedGroupMember creation
  Future<void> joinGroup({
    required String groupId,
    required String userId,
    required String userName,
    String? profileImage,
    String? inviteCode,
  }) async {
    try {
      // Check if user is banned
      final isBanned = await isUserBanned(groupId, userId);
      if (isBanned) {
        throw Exception('You are banned from this group');
      }

      // Get group to check settings
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final groupData = groupDoc.data()!;
      final settings = GroupSettings.fromMap(groupData['settings'] ?? {});

      // Verify invite code for private groups
      if (groupData['type'] == 'private') {
        if (inviteCode == null || inviteCode != groupData['inviteCode']) {
          throw Exception('Invalid invite code');
        }
      }

      // Check if approval is required
      if (settings.requireAdminApproval) {
        // Add to pending requests
        await _firestore.collection('groups/$groupId/pending').doc(userId).set({
          'userId': userId,
          'userName': userName,
          'profileImage': profileImage,
          'requestedAt': Timestamp.now(),
        });

        Logger.info(
            'Join request submitted for user $userId to group $groupId');
        return; // Exit - waiting for approval
      }

      // Join immediately if no approval required
      await _addMemberToGroup(
        groupId: groupId,
        userId: userId,
        userName: userName,
        profileImage: profileImage,
        role: MemberRole.member,
      );

      await _createSystemMessage(
        groupId: groupId,
        content: '$userName joined the group',
        type: 'member_joined',
      );

      Logger.info('User $userId joined group $groupId');
    } catch (e) {
      Logger.error('Error joining group: $e');
      rethrow;
    }
  }

  // 🚀 HELPER: Add member to group (internal use)
  Future<void> _addMemberToGroup({
    required String groupId,
    required String userId,
    required String userName,
    String? profileImage,
    required MemberRole role,
  }) async {
    final groupRef = _firestore.collection('groups').doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final groupDoc = await transaction.get(groupRef);
      if (!groupDoc.exists) throw Exception('Group not found');

      final members = List<String>.from(groupDoc.data()!['members'] ?? []);
      final admins = List<String>.from(groupDoc.data()!['admins'] ?? []);

      // Add to members list
      if (!members.contains(userId)) {
        members.add(userId);
      }

      // Add to admins if role requires
      if (role == MemberRole.admin || role == MemberRole.owner) {
        if (!admins.contains(userId)) {
          admins.add(userId);
        }
      }

      // Update group
      transaction.update(groupRef, {
        'members': members,
        'admins': admins,
        'memberCount': members.length,
      });

      // Create EnhancedGroupMember record
      final member = EnhancedGroupMember(
        userId: userId,
        userName: userName,
        profileImage: profileImage,
        role: role,
        permissions: MemberPermissions.forRole(role),
        joinedAt: DateTime.now(),
        isOnline: true,
        messageCount: 0,
      );

      final memberRef =
          _firestore.collection('groups/$groupId/members').doc(userId);
      transaction.set(memberRef, member.toFirestore());

      // 🔧 FIX: Add group to user's groups array for getUserGroups to work
      final userRef = _firestore.collection('users').doc(userId);
      transaction.update(userRef, {
        'groups': FieldValue.arrayUnion([groupId]),
      });
    });
  }

  // 🚀 FULLY WIRED: Leave group
  Future<void> leaveGroup({
    required String groupId,
    required String userId,
    required String userName,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final createdBy = groupDoc.data()!['createdBy'];

      // Owner cannot leave - must transfer ownership first
      if (userId == createdBy) {
        throw Exception('Group owner cannot leave. Transfer ownership first.');
      }

      await _firestore.runTransaction((transaction) async {
        final members = List<String>.from(groupDoc.data()!['members'] ?? []);
        final admins = List<String>.from(groupDoc.data()!['admins'] ?? []);

        members.remove(userId);
        admins.remove(userId);

        transaction.update(groupRef, {
          'members': members,
          'admins': admins,
          'memberCount': members.length,
        });

        // Delete member record
        final memberRef =
            _firestore.collection('groups/$groupId/members').doc(userId);
        transaction.delete(memberRef);
      });

      await _createSystemMessage(
        groupId: groupId,
        content: '$userName left the group',
        type: 'member_left',
      );

      Logger.info('User $userId left group $groupId');
    } catch (e) {
      Logger.error('Error leaving group: $e');
      rethrow;
    }
  }

  // 🚀 FULLY WIRED: Delete group (owner only)
  Future<void> deleteGroup({
    required String groupId,
    required String userId,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final createdBy = groupDoc.data()!['createdBy'];

      // Only owner can delete
      if (userId != createdBy) {
        throw Exception('Only group owner can delete the group');
      }

      // Delete all subcollections and group
      final batch = _firestore.batch();

      // Delete messages
      final messages =
          await _firestore.collection('groups/$groupId/messages').get();
      for (final doc in messages.docs) {
        batch.delete(doc.reference);
      }

      // Delete members
      final members =
          await _firestore.collection('groups/$groupId/members').get();
      for (final doc in members.docs) {
        batch.delete(doc.reference);
      }

      // Delete banned
      final banned =
          await _firestore.collection('groups/$groupId/banned').get();
      for (final doc in banned.docs) {
        batch.delete(doc.reference);
      }

      // Delete pending
      final pending =
          await _firestore.collection('groups/$groupId/pending').get();
      for (final doc in pending.docs) {
        batch.delete(doc.reference);
      }

      // Delete group itself
      batch.delete(groupRef);

      await batch.commit();

      Logger.info('Group $groupId deleted by owner $userId');
    } catch (e) {
      Logger.error('Error deleting group: $e');
      rethrow;
    }
  }

  /// Send text message with advanced features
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

  // 🚀 PHASE 2: Search messages in group
  Future<List<GroupMessage>> searchMessages({
    required String groupId,
    String? searchQuery,
    String? senderId,
    DateTime? startDate,
    DateTime? endDate,
    MessageType? messageType,
  }) async {
    try {
      Logger.info(
          'Searching messages in group $groupId with query: $searchQuery');

      Query query = _firestore
          .collection('groups/$groupId/messages')
          .orderBy('timestamp', descending: true);

      // Filter by sender if specified
      if (senderId != null && senderId.isNotEmpty) {
        query = query.where('senderId', isEqualTo: senderId);
      }

      // Filter by date range
      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      // Filter by message type
      if (messageType != null) {
        query = query.where('type',
            isEqualTo: messageType.toString().split('.').last);
      }

      // Execute query
      final snapshot = await query.limit(100).get();
      List<GroupMessage> messages =
          snapshot.docs.map((doc) => GroupMessage.fromFirestore(doc)).toList();

      // Client-side text search if query is provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final lowerQuery = searchQuery.toLowerCase();
        messages = messages.where((message) {
          return message.content.toLowerCase().contains(lowerQuery) ||
              message.senderName.toLowerCase().contains(lowerQuery);
        }).toList();
      }

      Logger.info('Found ${messages.length} messages matching search criteria');
      return messages;
    } catch (e) {
      Logger.error('Error searching messages: $e');
      rethrow;
    }
  }

  // 🚀 PHASE 2: Mark message as read
  Future<void> markMessageAsRead({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      Logger.info('Marking message $messageId as read by $userId');

      final messageRef =
          _firestore.collection('groups/$groupId/messages').doc(messageId);

      await _firestore.runTransaction((transaction) async {
        final messageDoc = await transaction.get(messageRef);

        if (!messageDoc.exists) {
          throw Exception('Message not found');
        }

        final readBy = List<String>.from(messageDoc.data()?['readBy'] ?? []);

        // Add user to readBy list if not already present
        if (!readBy.contains(userId)) {
          readBy.add(userId);
          transaction.update(messageRef, {'readBy': readBy});
          Logger.info(
              'User $userId added to readBy list for message $messageId');
        }
      });
    } catch (e) {
      Logger.error('Error marking message as read: $e');
      rethrow;
    }
  }

  // Get read receipts for a message
  Future<List<Map<String, dynamic>>> getMessageReadReceipts({
    required String groupId,
    required String messageId,
  }) async {
    try {
      final messageDoc = await _firestore
          .collection('groups/$groupId/messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        return [];
      }

      final readBy = List<String>.from(messageDoc.data()?['readBy'] ?? []);

      // Get member details for each user who read the message
      final List<Map<String, dynamic>> receipts = [];
      for (final userId in readBy) {
        final memberDoc = await _firestore
            .collection('groups/$groupId/members')
            .doc(userId)
            .get();

        if (memberDoc.exists) {
          receipts.add({
            'userId': userId,
            'userName': memberDoc.data()?['userName'] ?? 'Unknown',
            'profileImage': memberDoc.data()?['profileImage'],
            'readAt': DateTime
                .now(), // In a full implementation, track actual read timestamp
          });
        }
      }

      return receipts;
    } catch (e) {
      Logger.error('Error getting read receipts: $e');
      return [];
    }
  }

  // 🚀 PHASE 2: Typing Indicators
  Future<void> setTypingStatus({
    required String groupId,
    required String userId,
    required String userName,
    required bool isTyping,
  }) async {
    try {
      final typingRef =
          _firestore.collection('groups/$groupId/typing').doc(userId);

      if (isTyping) {
        // Set typing status with timestamp
        await typingRef.set({
          'userId': userId,
          'userName': userName,
          'timestamp': FieldValue.serverTimestamp(),
          'isTyping': true,
        });

        Logger.info('User $userName is typing in group $groupId');
      } else {
        // Remove typing status
        await typingRef.delete();
        Logger.info('User $userName stopped typing in group $groupId');
      }
    } catch (e) {
      Logger.error('Error setting typing status: $e');
    }
  }

  // Stream typing users
  Stream<List<Map<String, dynamic>>> streamTypingUsers(String groupId) {
    return _firestore
        .collection('groups/$groupId/typing')
        .snapshots()
        .map((snapshot) {
      final now = DateTime.now();

      return snapshot.docs
          .map((doc) {
            final data = doc.data();
            final timestamp = (data['timestamp'] as Timestamp?)?.toDate();

            // Only include if typed within last 5 seconds
            if (timestamp != null && now.difference(timestamp).inSeconds < 5) {
              return {
                'userId': data['userId'] as String,
                'userName': data['userName'] as String,
                'timestamp': timestamp,
              };
            }
            return null;
          })
          .whereType<Map<String, dynamic>>()
          .toList();
    });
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

  // 🚀 PHASE 2: Get media files from group messages
  Future<List<Map<String, dynamic>>> getGroupMedia({
    required String groupId,
    int limit = 100,
  }) async {
    try {
      Logger.info('Fetching media files for group: $groupId');

      // Query messages with media types (image, video, file)
      final mediaQuery = await _firestore
          .collection('groups/$groupId/messages')
          .where('type', whereIn: ['image', 'video', 'file'])
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final mediaFiles = <Map<String, dynamic>>[];

      for (var doc in mediaQuery.docs) {
        final data = doc.data();
        mediaFiles.add({
          'id': doc.id,
          'type': data['type'] ?? 'file',
          'url': data['fileUrl'] ?? data['content'],
          'thumbnail': data['thumbnailUrl'],
          'senderId': data['senderId'] ?? '',
          'senderName': data['senderName'] ?? 'Unknown',
          'timestamp':
              (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          'fileName': data['fileName'] ?? 'Unknown',
          'fileSize': data['fileSize'] ?? 0,
        });
      }

      Logger.info('Retrieved ${mediaFiles.length} media files');
      return mediaFiles;
    } catch (e) {
      Logger.error('Error fetching group media: $e');
      return [];
    }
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

  // 🚀 ENTERPRISE P0: WHATSAPP-LEVEL ADMIN CONTROLS
  // ================================================

  /// Promote member to admin
  Future<void> promoteToAdmin({
    required String groupId,
    required String targetUserId,
    required String adminId,
  }) async {
    try {
      // Verify requester is owner or admin
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can promote members');
      }

      final groupRef = _firestore.collection('groups').doc(groupId);

      await _firestore.runTransaction((transaction) async {
        final groupDoc = await transaction.get(groupRef);
        if (!groupDoc.exists) {
          throw Exception('Group not found');
        }

        final admins = List<String>.from(groupDoc.data()!['admins'] ?? []);

        if (!admins.contains(targetUserId)) {
          admins.add(targetUserId);
          transaction.update(groupRef, {'admins': admins});

          // Update member role in members subcollection
          final memberRef = _firestore
              .collection('groups/$groupId/members')
              .doc(targetUserId);
          transaction.update(memberRef, {
            'role': 'admin',
            'permissions': MemberPermissions.admin.toMap(),
          });
        }
      });

      // Create system message
      await _createSystemMessage(
        groupId: groupId,
        content: 'Member promoted to admin',
        type: 'member_promoted',
      );

      // Get group name for notification
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      final groupName = groupDoc.data()?['name'] ?? 'Study Group';

      // Notify the user about their role change
      await NotificationIntegration.groupRoleChanged(
        userId: targetUserId,
        groupId: groupId,
        groupName: groupName,
        newRole: 'Admin',
      );

      Logger.info('Member $targetUserId promoted to admin in group $groupId');
    } catch (e) {
      Logger.error('Error promoting to admin: $e');
      rethrow;
    }
  }

  /// Demote admin to member
  Future<void> demoteFromAdmin({
    required String groupId,
    required String targetUserId,
    required String adminId,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final createdBy = groupDoc.data()!['createdBy'];

      // Only owner can demote admins
      if (adminId != createdBy) {
        throw Exception('Only group owner can demote admins');
      }

      // Cannot demote the owner
      if (targetUserId == createdBy) {
        throw Exception('Cannot demote group owner');
      }

      await _firestore.runTransaction((transaction) async {
        final admins = List<String>.from(groupDoc.data()!['admins'] ?? []);

        admins.remove(targetUserId);
        transaction.update(groupRef, {'admins': admins});

        // Update member role
        final memberRef =
            _firestore.collection('groups/$groupId/members').doc(targetUserId);
        transaction.update(memberRef, {
          'role': 'member',
          'permissions': MemberPermissions.member.toMap(),
        });
      });

      await _createSystemMessage(
        groupId: groupId,
        content: 'Admin demoted to member',
        type: 'member_demoted',
      );

      // Get group name for notification
      final groupName = groupDoc.data()?['name'] ?? 'Study Group';

      // Notify the user about their role change
      await NotificationIntegration.groupRoleChanged(
        userId: targetUserId,
        groupId: groupId,
        groupName: groupName,
        newRole: 'Member',
      );

      Logger.info('Admin $targetUserId demoted in group $groupId');
    } catch (e) {
      Logger.error('Error demoting admin: $e');
      rethrow;
    }
  }

  /// 🚀 DIRECT INVITE: Send a direct invitation to a user
  /// Unlike invite codes, this sends a notification directly to the user
  Future<void> sendDirectInvite({
    required String groupId,
    required String targetUserId,
    required String inviterId,
    required String inviterName,
  }) async {
    try {
      // Check if inviter is a member and has invite permission
      final inviterMemberDoc = await _firestore
          .collection('groups/$groupId/members')
          .doc(inviterId)
          .get();

      if (!inviterMemberDoc.exists) {
        throw Exception('You must be a member to invite others');
      }

      // Check group settings for invite permissions
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final groupData = groupDoc.data()!;
      final groupName = groupData['name'] ?? 'Study Group';
      final settings = groupData['settings'] as Map<String, dynamic>? ?? {};
      final allowMemberInvites = settings['allowMemberInvites'] ?? true;

      // Check permissions
      final inviterRole = inviterMemberDoc.data()?['role'] ?? 'member';
      final isAdmin = inviterRole == 'admin' || inviterRole == 'owner';

      if (!allowMemberInvites && !isAdmin) {
        throw Exception('Only admins can send invites in this group');
      }

      // Check if target is already a member
      final existingMembers = List<String>.from(groupData['members'] ?? []);
      if (existingMembers.contains(targetUserId)) {
        throw Exception('User is already a member of this group');
      }

      // Check for existing pending invite
      final existingInvite = await _firestore
          .collection('group_invites')
          .where('groupId', isEqualTo: groupId)
          .where('targetUserId', isEqualTo: targetUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (existingInvite.docs.isNotEmpty) {
        throw Exception('User already has a pending invite');
      }

      // Create invite record
      await _firestore.collection('group_invites').add({
        'groupId': groupId,
        'groupName': groupName,
        'targetUserId': targetUserId,
        'inviterId': inviterId,
        'inviterName': inviterName,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 7)),
        ),
      });

      // Send notification to target user
      await NotificationIntegration.groupInvite(
        userId: targetUserId,
        groupName: groupName,
        groupId: groupId,
        inviterName: inviterName,
      );

      Logger.info('Direct invite sent to $targetUserId for group $groupId');
    } catch (e) {
      Logger.error('Error sending direct invite: $e');
      rethrow;
    }
  }

  /// Accept a group invite
  Future<void> acceptGroupInvite({
    required String inviteId,
    required String userId,
    required String userName,
    String? profileImage,
  }) async {
    try {
      final inviteDoc =
          await _firestore.collection('group_invites').doc(inviteId).get();

      if (!inviteDoc.exists) {
        throw Exception('Invite not found');
      }

      final inviteData = inviteDoc.data()!;

      if (inviteData['targetUserId'] != userId) {
        throw Exception('This invite is not for you');
      }

      if (inviteData['status'] != 'pending') {
        throw Exception('This invite has already been ${inviteData['status']}');
      }

      final expiresAt = (inviteData['expiresAt'] as Timestamp).toDate();
      if (DateTime.now().isAfter(expiresAt)) {
        throw Exception('This invite has expired');
      }

      final groupId = inviteData['groupId'] as String;

      // Join the group
      await joinGroup(
        groupId: groupId,
        userId: userId,
        userName: userName,
        profileImage: profileImage,
      );

      // Update invite status
      await _firestore.collection('group_invites').doc(inviteId).update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $userId accepted invite to group $groupId');
    } catch (e) {
      Logger.error('Error accepting group invite: $e');
      rethrow;
    }
  }

  /// Decline a group invite
  Future<void> declineGroupInvite({
    required String inviteId,
    required String userId,
  }) async {
    try {
      final inviteDoc =
          await _firestore.collection('group_invites').doc(inviteId).get();

      if (!inviteDoc.exists) {
        throw Exception('Invite not found');
      }

      final inviteData = inviteDoc.data()!;

      if (inviteData['targetUserId'] != userId) {
        throw Exception('This invite is not for you');
      }

      await _firestore.collection('group_invites').doc(inviteId).update({
        'status': 'declined',
        'declinedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $userId declined invite');
    } catch (e) {
      Logger.error('Error declining group invite: $e');
      rethrow;
    }
  }

  /// Get pending invites for a user
  Future<List<Map<String, dynamic>>> getPendingInvites(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('group_invites')
          .where('targetUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => {
                ...doc.data(),
                'id': doc.id,
              })
          .toList();
    } catch (e) {
      Logger.error('Error getting pending invites: $e');
      return [];
    }
  }

  /// Remove member from group
  Future<void> removeMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
    String? reason,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can remove members');
      }

      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final createdBy = groupDoc.data()!['createdBy'];

      // Cannot remove the owner
      if (targetUserId == createdBy) {
        throw Exception('Cannot remove group owner');
      }

      await _firestore.runTransaction((transaction) async {
        final members = List<String>.from(groupDoc.data()!['members'] ?? []);
        final admins = List<String>.from(groupDoc.data()!['admins'] ?? []);

        members.remove(targetUserId);
        admins.remove(targetUserId);

        transaction.update(groupRef, {
          'members': members,
          'admins': admins,
          'memberCount': members.length,
        });

        // Delete member document
        final memberRef =
            _firestore.collection('groups/$groupId/members').doc(targetUserId);
        transaction.delete(memberRef);
      });

      await _createSystemMessage(
        groupId: groupId,
        content: reason != null
            ? 'Member removed: $reason'
            : 'Member removed from group',
        type: 'member_removed',
      );

      Logger.info('Member $targetUserId removed from group $groupId');
    } catch (e) {
      Logger.error('Error removing member: $e');
      rethrow;
    }
  }

  /// Mute member (prevent sending messages)
  Future<void> muteMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
    required Duration duration,
    String? reason,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can mute members');
      }

      final mutedUntil = DateTime.now().add(duration);

      await _firestore
          .collection('groups/$groupId/members')
          .doc(targetUserId)
          .update({
        'mutedUntil': Timestamp.fromDate(mutedUntil),
        'muteReason': reason,
        'role': 'muted',
        'permissions': MemberPermissions.muted.toMap(),
      });

      await _createSystemMessage(
        groupId: groupId,
        content:
            reason != null ? 'Member muted: $reason' : 'Member muted by admin',
        type: 'member_muted',
      );

      Logger.info(
          'Member $targetUserId muted in group $groupId until $mutedUntil');
    } catch (e) {
      Logger.error('Error muting member: $e');
      rethrow;
    }
  }

  /// Unmute member
  Future<void> unmuteMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can unmute members');
      }

      await _firestore
          .collection('groups/$groupId/members')
          .doc(targetUserId)
          .update({
        'mutedUntil': null,
        'muteReason': null,
        'role': 'member',
        'permissions': MemberPermissions.member.toMap(),
      });

      await _createSystemMessage(
        groupId: groupId,
        content: 'Member unmuted',
        type: 'member_unmuted',
      );

      Logger.info('Member $targetUserId unmuted in group $groupId');
    } catch (e) {
      Logger.error('Error unmuting member: $e');
      rethrow;
    }
  }

  /// Update group settings (WhatsApp-level control)
  Future<void> updateGroupSettings({
    required String groupId,
    required String adminId,
    required GroupSettings newSettings,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can update group settings');
      }

      await _firestore.collection('groups').doc(groupId).update({
        'settings': newSettings.toMap(),
      });

      await _createSystemMessage(
        groupId: groupId,
        content: 'Group settings updated',
        type: 'settings_updated',
      );

      Logger.info('Group settings updated for $groupId');
    } catch (e) {
      Logger.error('Error updating group settings: $e');
      rethrow;
    }
  }

  /// Update group info (name, description, icon)
  Future<void> updateGroupInfo({
    required String groupId,
    required String userId,
    String? name,
    String? description,
    String? icon,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final settings =
          GroupSettings.fromMap(groupDoc.data()!['settings'] ?? {});

      // Check permissions
      if (settings.whoCanChangeGroupInfo == 'admins') {
        final isAdmin = await _isUserAdmin(groupId, userId);
        if (!isAdmin) {
          throw Exception('Only admins can change group info');
        }
      }

      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (icon != null) updates['icon'] = icon;

      if (updates.isNotEmpty) {
        await groupRef.update(updates);

        await _createSystemMessage(
          groupId: groupId,
          content: 'Group info updated',
          type: 'info_updated',
        );
      }

      Logger.info('Group info updated for $groupId');
    } catch (e) {
      Logger.error('Error updating group info: $e');
      rethrow;
    }
  }

  /// Ban member (permanent removal with blacklist)
  Future<void> banMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
    required String reason,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can ban members');
      }

      // Remove member first
      await removeMember(
        groupId: groupId,
        targetUserId: targetUserId,
        adminId: adminId,
        reason: reason,
      );

      // Add to banned list
      await _firestore
          .collection('groups/$groupId/banned')
          .doc(targetUserId)
          .set({
        'userId': targetUserId,
        'bannedBy': adminId,
        'bannedAt': Timestamp.now(),
        'reason': reason,
      });

      await _createSystemMessage(
        groupId: groupId,
        content: 'Member banned: $reason',
        type: 'member_banned',
      );

      Logger.info('Member $targetUserId banned from group $groupId');
    } catch (e) {
      Logger.error('Error banning member: $e');
      rethrow;
    }
  }

  /// Unban member
  Future<void> unbanMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can unban members');
      }

      await _firestore
          .collection('groups/$groupId/banned')
          .doc(targetUserId)
          .delete();

      await _createSystemMessage(
        groupId: groupId,
        content: 'Member unbanned',
        type: 'member_unbanned',
      );

      Logger.info('Member $targetUserId unbanned from group $groupId');
    } catch (e) {
      Logger.error('Error unbanning member: $e');
      rethrow;
    }
  }

  /// Check if user is banned
  Future<bool> isUserBanned(String groupId, String userId) async {
    try {
      final banDoc = await _firestore
          .collection('groups/$groupId/banned')
          .doc(userId)
          .get();

      return banDoc.exists;
    } catch (e) {
      Logger.error('Error checking ban status: $e');
      return false;
    }
  }

  /// Get member permissions
  Future<MemberPermissions> getMemberPermissions({
    required String groupId,
    required String userId,
  }) async {
    try {
      final memberDoc = await _firestore
          .collection('groups/$groupId/members')
          .doc(userId)
          .get();

      if (!memberDoc.exists) {
        throw Exception('Member not found');
      }

      final memberData = memberDoc.data()!;
      return MemberPermissions.fromMap(memberData['permissions'] ?? {});
    } catch (e) {
      Logger.error('Error getting member permissions: $e');
      rethrow;
    }
  }

  /// Update specific member permissions
  Future<void> updateMemberPermissions({
    required String groupId,
    required String targetUserId,
    required String adminId,
    required MemberPermissions permissions,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can update permissions');
      }

      await _firestore
          .collection('groups/$groupId/members')
          .doc(targetUserId)
          .update({
        'permissions': permissions.toMap(),
      });

      Logger.info(
          'Permissions updated for member $targetUserId in group $groupId');
    } catch (e) {
      Logger.error('Error updating member permissions: $e');
      rethrow;
    }
  }

  /// Get list of admins
  Stream<List<EnhancedGroupMember>> streamGroupAdmins(String groupId) {
    return _firestore
        .collection('groups/$groupId/members')
        .where('role', whereIn: ['owner', 'admin'])
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EnhancedGroupMember.fromFirestore(doc))
            .toList());
  }

  /// Get list of all members with roles
  Stream<List<EnhancedGroupMember>> streamGroupMembers(String groupId) {
    return _firestore
        .collection('groups/$groupId/members')
        .orderBy('joinedAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EnhancedGroupMember.fromFirestore(doc))
            .toList());
  }

  /// Get banned members list
  Stream<List<Map<String, dynamic>>> streamBannedMembers(String groupId) {
    return _firestore
        .collection('groups/$groupId/banned')
        .orderBy('bannedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  /// Approve pending member (for groups with approval required)
  Future<void> approveMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can approve members');
      }

      // Move from pending to members
      final pendingRef =
          _firestore.collection('groups/$groupId/pending').doc(targetUserId);
      final pendingDoc = await pendingRef.get();

      if (!pendingDoc.exists) {
        throw Exception('No pending request found');
      }

      final userData = pendingDoc.data()!;

      // Add to members
      await _firestore
          .collection('groups/$groupId/members')
          .doc(targetUserId)
          .set({
        ...userData,
        'role': 'member',
        'permissions': MemberPermissions.member.toMap(),
        'joinedAt': Timestamp.now(),
      });

      // Update group
      final groupRef = _firestore.collection('groups').doc(groupId);
      await _firestore.runTransaction((transaction) async {
        final groupDoc = await transaction.get(groupRef);
        final members = List<String>.from(groupDoc.data()!['members'] ?? []);
        members.add(targetUserId);

        transaction.update(groupRef, {
          'members': members,
          'memberCount': members.length,
        });
      });

      // Delete pending request
      await pendingRef.delete();

      await _createSystemMessage(
        groupId: groupId,
        content: 'Member approved and joined',
        type: 'member_approved',
      );

      Logger.info('Member $targetUserId approved for group $groupId');
    } catch (e) {
      Logger.error('Error approving member: $e');
      rethrow;
    }
  }

  /// Reject pending member
  Future<void> rejectMember({
    required String groupId,
    required String targetUserId,
    required String adminId,
    String? reason,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can reject members');
      }

      await _firestore
          .collection('groups/$groupId/pending')
          .doc(targetUserId)
          .delete();

      Logger.info('Member $targetUserId rejected for group $groupId');
    } catch (e) {
      Logger.error('Error rejecting member: $e');
      rethrow;
    }
  }

  /// Stream pending member requests
  Stream<List<Map<String, dynamic>>> streamPendingRequests(String groupId) {
    return _firestore
        .collection('groups/$groupId/pending')
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
  }

  /// Delete multiple messages (bulk delete)
  Future<void> deleteMultipleMessages({
    required String groupId,
    required List<String> messageIds,
    required String adminId,
  }) async {
    try {
      final isAdmin = await _isUserAdmin(groupId, adminId);
      if (!isAdmin) {
        throw Exception('Only admins can bulk delete messages');
      }

      final batch = _firestore.batch();

      for (final messageId in messageIds) {
        final messageRef =
            _firestore.collection('groups/$groupId/messages').doc(messageId);
        batch.update(messageRef, {
          'isDeleted': true,
          'deletedAt': Timestamp.now(),
          'deletedBy': adminId,
        });
      }

      await batch.commit();

      Logger.info('${messageIds.length} messages deleted from group $groupId');
    } catch (e) {
      Logger.error('Error bulk deleting messages: $e');
      rethrow;
    }
  }

  /// Clear all messages (admin only)
  Future<void> clearAllMessages({
    required String groupId,
    required String adminId,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final createdBy = groupDoc.data()!['createdBy'];

      // Only owner can clear all messages
      if (adminId != createdBy) {
        throw Exception('Only group owner can clear all messages');
      }

      // Mark all messages as deleted
      final messagesSnapshot =
          await _firestore.collection('groups/$groupId/messages').get();

      final batch = _firestore.batch();
      for (final doc in messagesSnapshot.docs) {
        batch.update(doc.reference, {
          'isDeleted': true,
          'deletedAt': Timestamp.now(),
          'deletedBy': adminId,
        });
      }

      await batch.commit();

      await _createSystemMessage(
        groupId: groupId,
        content: 'All messages cleared by admin',
        type: 'messages_cleared',
      );

      Logger.info('All messages cleared from group $groupId');
    } catch (e) {
      Logger.error('Error clearing messages: $e');
      rethrow;
    }
  }

  /// Transfer group ownership
  Future<void> transferOwnership({
    required String groupId,
    required String newOwnerId,
    required String currentOwnerId,
  }) async {
    try {
      final groupRef = _firestore.collection('groups').doc(groupId);
      final groupDoc = await groupRef.get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final createdBy = groupDoc.data()!['createdBy'];

      // Only current owner can transfer
      if (currentOwnerId != createdBy) {
        throw Exception('Only group owner can transfer ownership');
      }

      // Check if new owner is a member
      final memberDoc = await _firestore
          .collection('groups/$groupId/members')
          .doc(newOwnerId)
          .get();

      if (!memberDoc.exists) {
        throw Exception('New owner must be a group member');
      }

      await _firestore.runTransaction((transaction) async {
        // Update group owner
        transaction.update(groupRef, {'createdBy': newOwnerId});

        // Update new owner role
        final newOwnerRef =
            _firestore.collection('groups/$groupId/members').doc(newOwnerId);
        transaction.update(newOwnerRef, {
          'role': 'owner',
          'permissions': MemberPermissions.owner.toMap(),
        });

        // Demote old owner to admin
        final oldOwnerRef = _firestore
            .collection('groups/$groupId/members')
            .doc(currentOwnerId);
        transaction.update(oldOwnerRef, {
          'role': 'admin',
          'permissions': MemberPermissions.admin.toMap(),
        });
      });

      await _createSystemMessage(
        groupId: groupId,
        content: 'Group ownership transferred',
        type: 'ownership_transferred',
      );

      Logger.info('Group $groupId ownership transferred to $newOwnerId');
    } catch (e) {
      Logger.error('Error transferring ownership: $e');
      rethrow;
    }
  }

  // ============================================================================
  // 🚀 PHASE 2.4: FORWARD MESSAGES
  // ============================================================================

  /// Forward a message to one or multiple groups
  /// Returns a map of groupId -> messageId for successfully forwarded messages
  Future<Map<String, String>> forwardMessage({
    required String originalMessageId,
    required String originalGroupId,
    required List<String> targetGroupIds,
    required String forwardedBy,
    required String forwardedByName,
  }) async {
    try {
      // Get the original message
      final originalMessageDoc = await _firestore
          .collection('groups/$originalGroupId/messages')
          .doc(originalMessageId)
          .get();

      if (!originalMessageDoc.exists) {
        throw Exception('Original message not found');
      }

      final originalMessage = GroupMessage.fromFirestore(originalMessageDoc);

      // Cannot forward deleted messages
      if (originalMessage.isDeleted) {
        throw Exception('Cannot forward deleted message');
      }

      final Map<String, String> forwardedMessageIds = {};
      final batch = _firestore.batch();

      for (final targetGroupId in targetGroupIds) {
        // Verify user is a member of target group
        final memberDoc = await _firestore
            .collection('groups/$targetGroupId/members')
            .doc(forwardedBy)
            .get();

        if (!memberDoc.exists) {
          Logger.warning(
              'User $forwardedBy is not a member of group $targetGroupId, skipping');
          continue;
        }

        // Create forwarded message
        final forwardedMessageRef =
            _firestore.collection('groups/$targetGroupId/messages').doc();

        final forwardedMessage = GroupMessage(
          id: forwardedMessageRef.id,
          groupId: targetGroupId,
          senderId: forwardedBy,
          senderName: forwardedByName,
          content: originalMessage.content,
          type: originalMessage.type,
          timestamp: DateTime.now(),
          status: MessageStatus.sent,
          voiceUrl: originalMessage.voiceUrl,
          voiceDuration: originalMessage.voiceDuration,
          metadata: {
            ...?originalMessage.metadata,
            'isForwarded': true,
            'originalMessageId': originalMessageId,
            'originalGroupId': originalGroupId,
            'originalSenderId': originalMessage.senderId,
            'originalSenderName': originalMessage.senderName,
            'forwardedAt': FieldValue.serverTimestamp(),
            'forwardedBy': forwardedBy,
            'forwardedByName': forwardedByName,
          },
        );

        batch.set(forwardedMessageRef, forwardedMessage.toFirestore());

        // Update last message in target group
        batch.update(
          _firestore.collection('groups').doc(targetGroupId),
          {
            'lastMessage': 'Forwarded message',
            'lastMessageAt': FieldValue.serverTimestamp(),
            'lastMessageBy': forwardedBy,
          },
        );

        forwardedMessageIds[targetGroupId] = forwardedMessageRef.id;
      }

      await batch.commit();

      Logger.info(
          'Message $originalMessageId forwarded to ${forwardedMessageIds.length} groups');
      return forwardedMessageIds;
    } catch (e) {
      Logger.error('Error forwarding message: $e');
      rethrow;
    }
  }

  /// Get all groups where user is a member (for forward dialog)
  Future<List<Group>> getUserGroupsForForwarding({
    required String userId,
    String? excludeGroupId,
  }) async {
    try {
      // Get all groups where user is a member
      final memberSnapshot = await _firestore
          .collectionGroup('members')
          .where('userId', isEqualTo: userId)
          .get();

      final groupIds = memberSnapshot.docs
          .map((doc) => doc.reference.parent.parent!.id)
          .where((id) => id != excludeGroupId) // Exclude current group
          .toSet()
          .toList();

      if (groupIds.isEmpty) {
        return [];
      }

      // Get group details (Firestore 'in' query limited to 10 items)
      final List<Group> groups = [];
      final batchSize = 10;

      for (var i = 0; i < groupIds.length; i += batchSize) {
        final batchIds = groupIds.sublist(
          i,
          i + batchSize > groupIds.length ? groupIds.length : i + batchSize,
        );

        final groupSnapshot = await _firestore
            .collection('groups')
            .where(FieldPath.documentId, whereIn: batchIds)
            .get();

        groups.addAll(
          groupSnapshot.docs.map((doc) => Group.fromFirestore(doc)).toList(),
        );
      }

      // Sort by name
      groups.sort((a, b) => a.name.compareTo(b.name));

      return groups;
    } catch (e) {
      Logger.error('Error getting user groups for forwarding: $e');
      rethrow;
    }
  }
}

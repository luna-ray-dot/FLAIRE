import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/group.dart';
import '../models/groups/group_message.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';
import 'input_sanitization_service.dart';
import 'rate_limiting_service.dart';

class GroupChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final InputSanitizationService _sanitizer = InputSanitizationService();
  final RateLimitingService _rateLimiter = RateLimitingService();

  // Message validation limits
  static const int maxMessageLength = 5000;
  static const int maxGroupNameLength = 100;
  static const int maxDescriptionLength = 500;

  // Public getters for accessing Firestore and Storage
  FirebaseFirestore get firestore => _firestore;
  FirebaseStorage get storage => _storage;

  // Create a new group
  Future<Group> createGroup({
    required String creatorId,
    required String groupName,
    required String description,
    required String subject,
    required String groupIcon,
    required GroupType type,
  }) async {
    try {
      // SECURITY: Validate and sanitize group inputs
      if (groupName.isEmpty || groupName.length > maxGroupNameLength) {
        throw ArgumentError(
            'Group name must be 1-$maxGroupNameLength characters');
      }
      if (description.length > maxDescriptionLength) {
        throw ArgumentError(
            'Description cannot exceed $maxDescriptionLength characters');
      }

      final sanitizedName = _sanitizer.sanitizeInput(groupName);
      final sanitizedDescription = _sanitizer.sanitizeInput(description);
      final sanitizedSubject = _sanitizer.sanitizeInput(subject);

      final Group group = Group(
        id: '',
        name: sanitizedName,
        description: sanitizedDescription,
        subject: sanitizedSubject,
        icon: groupIcon,
        type: type,
        createdBy: creatorId,
        createdAt: DateTime.now(),
        memberCount: 1,
        admins: [creatorId],
        members: [creatorId],
        settings: GroupSettings(
          whoCanMessage: 'all',
          whoCanShare: 'all',
          whoCanInvite: 'all',
        ),
      );

      final DocumentReference groupRef =
          await _firestore.collection('groups').add(group.toFirestore());

      final Group savedGroup = group.copyWith(id: groupRef.id);

      // Add creator to user's groups
      await _firestore.collection('users').doc(creatorId).update({
        'groups': FieldValue.arrayUnion([groupRef.id]),
      });

      Logger.info('Group created: ${savedGroup.id}');
      return savedGroup;
    } catch (e) {
      Logger.error('Error creating group: $e');
      rethrow;
    }
  }

  // Join a group
  Future<void> joinGroup({
    required String groupId,
    required String userId,
    required String username,
  }) async {
    try {
      // Get group data
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final Group group = Group.fromFirestore(groupDoc);

      // Check if group is full
      if (group.memberCount >= 50) {
        throw Exception('Group is full');
      }

      // Check if user is already in group
      if (group.members.contains(userId)) {
        throw Exception('Already in this group');
      }

      // Add user to group
      await _firestore.collection('groups').doc(groupId).update({
        'members': FieldValue.arrayUnion([userId]),
        'memberCount': FieldValue.increment(1),
      });

      // Add group to user's groups
      await _firestore.collection('users').doc(userId).update({
        'groups': FieldValue.arrayUnion([groupId]),
      });

      // Send join message
      await sendMessage(
        groupId: groupId,
        senderId: 'system',
        content: '$username joined the group',
        type: MessageType.system,
      );

      Logger.info('User $userId joined group $groupId');
    } catch (e) {
      Logger.error('Error joining group: $e');
      rethrow;
    }
  }

  // Leave a group
  Future<void> leaveGroup({
    required String groupId,
    required String userId,
  }) async {
    try {
      // Remove user from group
      await _firestore.collection('groups').doc(groupId).update({
        'members': FieldValue.arrayRemove([userId]),
        'memberCount': FieldValue.increment(-1),
        'admins': FieldValue.arrayRemove([userId]),
      });

      // Remove group from user's groups
      await _firestore.collection('users').doc(userId).update({
        'groups': FieldValue.arrayRemove([groupId]),
      });

      // Send leave message
      await sendMessage(
        groupId: groupId,
        senderId: 'system',
        content: 'User left the group',
        type: MessageType.system,
      );

      Logger.info('User $userId left group $groupId');
    } catch (e) {
      Logger.error('Error leaving group: $e');
      rethrow;
    }
  }

  // Send a message
  Future<void> sendMessage({
    required String groupId,
    required String senderId,
    required String content,
    required MessageType type,
    List<String>? attachments,
    String? replyToMessageId,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // SECURITY: Rate limiting for message sending (anti-spam)
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: senderId,
        operationType: 'message_send',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Message rate limit exceeded. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }

      // SECURITY: Check for burst/spam behavior
      if (_rateLimiter.isBurstBehavior(
        userId: senderId,
        operationType: 'message_send',
        burstThreshold: 10,
        burstWindow: const Duration(seconds: 5),
      )) {
        throw ArgumentError('Slow down! You are sending messages too quickly.');
      }

      // SECURITY: Validate and sanitize message content
      if (content.isEmpty) {
        throw ArgumentError('Message content cannot be empty');
      }
      if (content.length > maxMessageLength) {
        throw ArgumentError(
            'Message too long (max $maxMessageLength characters)');
      }

      // Sanitize content to prevent XSS and injection attacks
      final sanitizedContent = _sanitizer.sanitizeInput(content);

      // Check for malicious content patterns
      if (!_sanitizer.isSafeInput(content)) {
        Logger.warning(
            'Potentially malicious content detected in group message from $senderId');
        throw ArgumentError('Message contains invalid characters or patterns');
      }

      final extraMeta = <String, dynamic>{
        if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
        'reactionsByType': <String, List<String>>{},
        'isPinned': false,
      };
      if (metadata != null) {
        extraMeta.addAll(metadata);
      }

      final GroupMessage message = GroupMessage(
        id: '',
        groupId: groupId,
        senderId: senderId,
        content: sanitizedContent,
        type: type,
        timestamp: DateTime.now(),
        metadata: extraMeta.isEmpty ? null : extraMeta,
      );

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .add(message.toFirestore());

      // Notify other group members (fire and forget - non-blocking)
      _notifyGroupMembers(
        groupId: groupId,
        senderId: senderId,
        content: content,
        messageType: type,
      );

      Logger.info('Message sent to group $groupId');
    } catch (e) {
      Logger.error('Error sending message: $e');
      rethrow;
    }
  }

  // Share a flashcard to a group
  Future<void> shareFlashcard({
    required String groupId,
    required String senderId,
    required String flashcardId,
    required String deckId,
    required String deckName,
    required String subject,
    required String question,
    required int cardCount,
  }) async {
    try {
      await sendMessage(
        groupId: groupId,
        senderId: senderId,
        content: question,
        type: MessageType.flashcard,
        metadata: {
          'flashcardId': flashcardId,
          'deckId': deckId,
          'deckName': deckName,
          'subject': subject,
          'cardCount': cardCount,
        },
      );

      Logger.info('Flashcard $flashcardId shared to group $groupId');
    } catch (e) {
      Logger.error('Error sharing flashcard: $e');
      rethrow;
    }
  }

  // Upload file attachment
  Future<String> uploadAttachment({
    required String groupId,
    required String userId,
    required String fileName,
    required List<int> fileBytes,
  }) async {
    try {
      final String fileId =
          '${DateTime.now().millisecondsSinceEpoch}_$fileName';
      final Reference ref =
          _storage.ref().child('groups/$groupId/attachments/$fileId');

      final UploadTask uploadTask = ref.putData(Uint8List.fromList(fileBytes));
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      Logger.info('File uploaded: $fileName');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading attachment: $e');
      rethrow;
    }
  }

  // Pin a message
  Future<void> pinMessage({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      // Check if user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can pin messages');
      }

      // Update message
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'isPinned': true,
      });

      // Add to pinned messages
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('pinned')
          .add({
        'messageId': messageId,
        'pinnedBy': userId,
        'pinnedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Message pinned: $messageId');
    } catch (e) {
      Logger.error('Error pinning message: $e');
      rethrow;
    }
  }

  // Unpin a message
  Future<void> unpinMessage({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      // Check if user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can unpin messages');
      }

      // Update message
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'isPinned': false,
      });

      // Remove from pinned messages
      final QuerySnapshot pinnedSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('pinned')
          .where('messageId', isEqualTo: messageId)
          .get();

      for (final doc in pinnedSnapshot.docs) {
        await doc.reference.delete();
      }

      Logger.info('Message unpinned: $messageId');
    } catch (e) {
      Logger.error('Error unpinning message: $e');
      rethrow;
    }
  }

  // Add reaction to message
  Future<void> addReaction({
    required String groupId,
    required String messageId,
    required String userId,
    required String reaction,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'reactions.$userId': reaction,
      });

      Logger.info('Reaction added: $reaction');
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
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'reactions.$userId': FieldValue.delete(),
      });

      Logger.info('Reaction removed');
    } catch (e) {
      Logger.error('Error removing reaction: $e');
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
      // Check if user is the sender
      final DocumentSnapshot messageDoc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) return;

      final GroupMessage message = GroupMessage.fromFirestore(messageDoc);
      if (message.senderId != userId) {
        throw Exception('Can only edit your own messages');
      }

      // Check if message is within edit time limit (15 minutes - WhatsApp standard)
      final Duration timeSinceSent =
          DateTime.now().difference(message.timestamp);
      if (timeSinceSent.inMinutes > 15) {
        throw Exception('Message can only be edited within 15 minutes');
      }

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'content': newContent,
        'editedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Message edited: $messageId');
    } catch (e) {
      Logger.error('Error editing message: $e');
      rethrow;
    }
  }

  // Delete message (soft delete for "deleted for everyone" WhatsApp style)
  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
    required String userId,
    bool deleteForEveryone = true,
  }) async {
    try {
      // Check if user is admin or sender
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      final DocumentSnapshot messageDoc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) return;

      final GroupMessage message = GroupMessage.fromFirestore(messageDoc);

      if (message.senderId != userId && !group.admins.contains(userId)) {
        throw Exception('Can only delete your own messages or be an admin');
      }

      if (deleteForEveryone) {
        // Soft delete - WhatsApp style "This message was deleted"
        await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .doc(messageId)
            .update({
          'isDeleted': true,
          'deletedAt': FieldValue.serverTimestamp(),
          'deletedBy': userId,
          'content': '', // Clear content for privacy
        });
        Logger.info('Message soft deleted (for everyone): $messageId');
      } else {
        // Hard delete - only for the user (not visible to them anymore)
        await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .doc(messageId)
            .delete();
        Logger.info('Message hard deleted: $messageId');
      }
    } catch (e) {
      Logger.error('Error deleting message: $e');
      rethrow;
    }
  }

  // Listen to group messages
  Stream<List<GroupMessage>> listenToGroupMessages(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupMessage.fromFirestore(doc))
            .toList());
  }

  // Get pinned messages
  Future<List<GroupMessage>> getPinnedMessages(String groupId) async {
    try {
      final QuerySnapshot pinnedSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('pinned')
          .orderBy('pinnedAt', descending: true)
          .get();

      final List<GroupMessage> pinnedMessages = [];

      for (final doc in pinnedSnapshot.docs) {
        final String messageId =
            (doc.data() as Map<String, dynamic>)['messageId'];
        final DocumentSnapshot messageDoc = await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .doc(messageId)
            .get();

        if (messageDoc.exists) {
          pinnedMessages.add(GroupMessage.fromFirestore(messageDoc));
        }
      }

      return pinnedMessages;
    } catch (e) {
      Logger.error('Error getting pinned messages: $e');
      return [];
    }
  }

  // Get user's groups
  Future<List<Group>> getUserGroups(String userId) async {
    try {
      final DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) return [];

      final Map<String, dynamic> userData =
          userDoc.data() as Map<String, dynamic>;
      final List<String> groupIds = List<String>.from(userData['groups'] ?? []);

      if (groupIds.isEmpty) return [];

      final QuerySnapshot groupsSnapshot = await _firestore
          .collection('groups')
          .where(FieldPath.documentId, whereIn: groupIds)
          .get();

      return groupsSnapshot.docs
          .map((doc) => Group.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting user groups: $e');
      return [];
    }
  }

  // Get public groups
  Future<List<Group>> getPublicGroups({String? subject}) async {
    try {
      Query query = _firestore.collection('groups').where('type',
          isEqualTo: GroupType.public.toString().split('.').last);

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final QuerySnapshot snapshot =
          await query.orderBy('createdAt', descending: true).limit(20).get();

      return snapshot.docs.map((doc) => Group.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting public groups: $e');
      return [];
    }
  }

  // Update group settings
  Future<void> updateGroupSettings({
    required String groupId,
    required String userId,
    required GroupSettings settings,
  }) async {
    try {
      // Check if user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can update group settings');
      }

      await _firestore.collection('groups').doc(groupId).update({
        'settings': settings.toMap(),
      });

      Logger.info('Group settings updated: $groupId');
    } catch (e) {
      Logger.error('Error updating group settings: $e');
      rethrow;
    }
  }

  // Add admin
  Future<void> addAdmin({
    required String groupId,
    required String userId,
    required String targetUserId,
  }) async {
    try {
      // Check if user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can add other admins');
      }

      await _firestore.collection('groups').doc(groupId).update({
        'admins': FieldValue.arrayUnion([targetUserId]),
      });

      Logger.info('Admin added: $targetUserId');
    } catch (e) {
      Logger.error('Error adding admin: $e');
      rethrow;
    }
  }

  // Remove admin
  Future<void> removeAdmin({
    required String groupId,
    required String userId,
    required String targetUserId,
  }) async {
    try {
      // Check if user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can remove other admins');
      }

      // Can't remove the creator
      if (group.createdBy == targetUserId) {
        throw Exception('Cannot remove group creator');
      }

      await _firestore.collection('groups').doc(groupId).update({
        'admins': FieldValue.arrayRemove([targetUserId]),
      });

      Logger.info('Admin removed: $targetUserId');
    } catch (e) {
      Logger.error('Error removing admin: $e');
      rethrow;
    }
  }

  // Remove member
  Future<void> removeMember({
    required String groupId,
    required String userId,
    required String targetUserId,
  }) async {
    try {
      // Check if user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return;

      final Group group = Group.fromFirestore(groupDoc);
      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can remove members');
      }

      // Remove from group
      await _firestore.collection('groups').doc(groupId).update({
        'members': FieldValue.arrayRemove([targetUserId]),
        'admins': FieldValue.arrayRemove([targetUserId]),
        'memberCount': FieldValue.increment(-1),
      });

      // Remove group from user's groups
      await _firestore.collection('users').doc(targetUserId).update({
        'groups': FieldValue.arrayRemove([groupId]),
      });

      Logger.info('Member removed: $targetUserId');
    } catch (e) {
      Logger.error('Error removing member: $e');
      rethrow;
    }
  }

  // Search groups
  Future<List<Group>> searchGroups({
    required String query,
    String? subject,
    GroupType? type,
  }) async {
    try {
      Query queryRef = _firestore.collection('groups');

      // Filter by type if specified
      if (type != null) {
        queryRef =
            queryRef.where('type', isEqualTo: type.toString().split('.').last);
      }

      // Filter by subject if specified
      if (subject != null) {
        queryRef = queryRef.where('subject', isEqualTo: subject);
      }

      // Get all groups and filter by name/description
      final QuerySnapshot snapshot = await queryRef.get();
      final List<Group> groups =
          snapshot.docs.map((doc) => Group.fromFirestore(doc)).where((group) {
        final searchQuery = query.toLowerCase();
        return group.name.toLowerCase().contains(searchQuery) ||
            group.description.toLowerCase().contains(searchQuery);
      }).toList();

      // Sort by relevance (exact matches first, then partial matches)
      groups.sort((a, b) {
        final aName = a.name.toLowerCase();
        final bName = b.name.toLowerCase();
        final aDesc = a.description.toLowerCase();
        final bDesc = b.description.toLowerCase();
        final searchQuery = query.toLowerCase();

        // Exact name matches first
        if (aName == searchQuery && bName != searchQuery) return -1;
        if (bName == searchQuery && aName != searchQuery) return 1;

        // Name starts with query
        if (aName.startsWith(searchQuery) && !bName.startsWith(searchQuery)) {
          return -1;
        }
        if (bName.startsWith(searchQuery) && !aName.startsWith(searchQuery)) {
          return 1;
        }

        // Name contains query
        if (aName.contains(searchQuery) && !bName.contains(searchQuery)) {
          return -1;
        }
        if (bName.contains(searchQuery) && !aName.contains(searchQuery)) {
          return 1;
        }

        // Description contains query
        if (aDesc.contains(searchQuery) && !bDesc.contains(searchQuery)) {
          return -1;
        }
        if (bDesc.contains(searchQuery) && !aDesc.contains(searchQuery)) {
          return 1;
        }

        // Sort by member count (more popular first)
        return b.memberCount.compareTo(a.memberCount);
      });

      return groups;
    } catch (e) {
      Logger.error('Error searching groups: $e');
      return [];
    }
  }

  // ==================== MEMBER MANAGEMENT METHODS ====================

  /// Generate and set a new invite code for the group
  /// Only admins can generate invite codes
  Future<String> generateInviteCode({
    required String groupId,
    required String userId,
  }) async {
    try {
      // Verify user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final Group group = Group.fromFirestore(groupDoc);

      if (!group.admins.contains(userId)) {
        throw Exception('Only admins can generate invite codes');
      }

      // Generate unique invite code
      // Try up to 10 times to generate a unique code
      for (int i = 0; i < 10; i++) {
        final String inviteCode = _generateRandomCode();

        // Check if code is already in use
        final QuerySnapshot existingCode = await _firestore
            .collection('groups')
            .where('inviteCode', isEqualTo: inviteCode)
            .limit(1)
            .get();

        if (existingCode.docs.isEmpty) {
          // Update group with new invite code
          await _firestore.collection('groups').doc(groupId).update({
            'inviteCode': inviteCode,
            'lastActivityAt': FieldValue.serverTimestamp(),
          });

          Logger.info('Generated invite code for group $groupId: $inviteCode');
          return inviteCode;
        }
      }

      throw Exception('Failed to generate unique invite code');
    } catch (e) {
      Logger.error('Error generating invite code: $e');
      rethrow;
    }
  }

  /// Join a group using an invite code
  Future<void> joinWithInviteCode({
    required String inviteCode,
    required String userId,
    required String username,
  }) async {
    try {
      // Find group with this invite code
      final QuerySnapshot groupSnapshot = await _firestore
          .collection('groups')
          .where('inviteCode', isEqualTo: inviteCode)
          .limit(1)
          .get();

      if (groupSnapshot.docs.isEmpty) {
        throw Exception('Invalid invite code');
      }

      final Group group = Group.fromFirestore(groupSnapshot.docs.first);

      // Check if group is full
      if (group.memberCount >= 50) {
        throw Exception('Group is full');
      }

      // Check if user is already in group
      if (group.members.contains(userId)) {
        throw Exception('Already in this group');
      }

      // Add user to group
      await joinGroup(
        groupId: group.id,
        userId: userId,
        username: username,
      );

      Logger.info('User $userId joined group ${group.id} via invite code');
    } catch (e) {
      Logger.error('Error joining with invite code: $e');
      rethrow;
    }
  }

  /// Promote a member to admin
  /// Only existing admins can promote members
  Future<void> promoteMember({
    required String groupId,
    required String adminUserId,
    required String targetUserId,
  }) async {
    try {
      // Verify requesting user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final Group group = Group.fromFirestore(groupDoc);

      if (!group.admins.contains(adminUserId)) {
        throw Exception('Only admins can promote members');
      }

      // Check if target user is in group
      if (!group.members.contains(targetUserId)) {
        throw Exception('User is not a member of this group');
      }

      // Check if already admin
      if (group.admins.contains(targetUserId)) {
        throw Exception('User is already an admin');
      }

      // Update member roles map
      final Map<String, String> updatedRoles =
          Map<String, String>.from(group.memberRoles ?? {});
      updatedRoles[targetUserId] = 'admin';

      // Add to admins list and update roles
      await _firestore.collection('groups').doc(groupId).update({
        'admins': FieldValue.arrayUnion([targetUserId]),
        'memberRoles': updatedRoles,
        'lastActivityAt': FieldValue.serverTimestamp(),
      });

      // Send system message
      await sendMessage(
        groupId: groupId,
        senderId: 'system',
        content: 'User promoted to admin',
        type: MessageType.system,
      );

      Logger.info('Promoted user $targetUserId to admin in group $groupId');
    } catch (e) {
      Logger.error('Error promoting member: $e');
      rethrow;
    }
  }

  /// Demote an admin to regular member
  /// Only admins can demote other admins
  /// Cannot demote the group creator
  Future<void> demoteMember({
    required String groupId,
    required String adminUserId,
    required String targetUserId,
  }) async {
    try {
      // Verify requesting user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final Group group = Group.fromFirestore(groupDoc);

      if (!group.admins.contains(adminUserId)) {
        throw Exception('Only admins can demote members');
      }

      // Cannot demote group creator
      if (targetUserId == group.createdBy) {
        throw Exception('Cannot demote the group creator');
      }

      // Check if target is admin
      if (!group.admins.contains(targetUserId)) {
        throw Exception('User is not an admin');
      }

      // Update member roles map
      final Map<String, String> updatedRoles =
          Map<String, String>.from(group.memberRoles ?? {});
      updatedRoles[targetUserId] = 'member';

      // Remove from admins list and update roles
      await _firestore.collection('groups').doc(groupId).update({
        'admins': FieldValue.arrayRemove([targetUserId]),
        'memberRoles': updatedRoles,
        'lastActivityAt': FieldValue.serverTimestamp(),
      });

      // Send system message
      await sendMessage(
        groupId: groupId,
        senderId: 'system',
        content: 'Admin demoted to member',
        type: MessageType.system,
      );

      Logger.info('Demoted user $targetUserId to member in group $groupId');
    } catch (e) {
      Logger.error('Error demoting member: $e');
      rethrow;
    }
  }

  /// Remove a member from the group (kick)
  /// Only admins can remove members
  /// Admins can remove themselves (leave)
  Future<void> removeMemberByAdmin({
    required String groupId,
    required String adminUserId,
    required String targetUserId,
    required String targetUsername,
  }) async {
    try {
      // Verify requesting user is admin
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final Group group = Group.fromFirestore(groupDoc);

      if (!group.admins.contains(adminUserId)) {
        throw Exception('Only admins can remove members');
      }

      // Cannot remove group creator
      if (targetUserId == group.createdBy && targetUserId != adminUserId) {
        throw Exception('Cannot remove the group creator');
      }

      // Remove member
      await leaveGroup(
        groupId: groupId,
        userId: targetUserId,
      );

      // Send system message if not self-removal
      if (targetUserId != adminUserId) {
        await sendMessage(
          groupId: groupId,
          senderId: 'system',
          content: '$targetUsername was removed from the group',
          type: MessageType.system,
        );
      }

      Logger.info(
          'Admin $adminUserId removed user $targetUserId from group $groupId');
    } catch (e) {
      Logger.error('Error removing member by admin: $e');
      rethrow;
    }
  }

  /// Get detailed member information for a group
  /// Returns list of members with their roles and activity status
  Future<List<Map<String, dynamic>>> getGroupMembers({
    required String groupId,
  }) async {
    try {
      final DocumentSnapshot groupDoc =
          await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final Group group = Group.fromFirestore(groupDoc);

      // Fetch user data for all members
      final List<Map<String, dynamic>> membersData = [];

      for (final String memberId in group.members) {
        try {
          final DocumentSnapshot userDoc =
              await _firestore.collection('users').doc(memberId).get();

          if (userDoc.exists) {
            final userData = userDoc.data() as Map<String, dynamic>;
            membersData.add({
              'userId': memberId,
              'username': userData['username'] ?? 'Unknown',
              'avatar': userData['avatar'] ?? '',
              'role': group.getMemberRole(memberId),
              'isAdmin': group.isAdmin(memberId),
              'isCreator': memberId == group.createdBy,
              'lastSeen': userData['lastSeen'] != null
                  ? (userData['lastSeen'] as Timestamp).toDate()
                  : null,
              'isOnline': userData['isOnline'] ?? false,
            });
          }
        } catch (e) {
          Logger.error('Error fetching member data for $memberId: $e');
        }
      }

      // Sort: creator first, then admins, then members by username
      membersData.sort((a, b) {
        if (a['isCreator'] == true) return -1;
        if (b['isCreator'] == true) return 1;
        if (a['isAdmin'] && !b['isAdmin']) return -1;
        if (b['isAdmin'] && !a['isAdmin']) return 1;
        return (a['username'] as String)
            .toLowerCase()
            .compareTo((b['username'] as String).toLowerCase());
      });

      return membersData;
    } catch (e) {
      Logger.error('Error getting group members: $e');
      return [];
    }
  }

  // ==================== MESSAGE SEARCH (WHATSAPP PARITY) ====================

  /// Search messages in a group by content
  /// Returns list of messages matching the query with pagination
  Future<List<GroupMessage>> searchMessages({
    required String groupId,
    required String query,
    int limit = 50,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      if (query.trim().isEmpty) {
        return [];
      }

      final String searchQuery = query.toLowerCase();

      // Firestore client-side search with batched retrieval
      // Architecture Decision: Full-text search handled client-side for groups
      // because group message volume is bounded and avoids external dependencies
      Query messagesQuery = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .orderBy('timestamp', descending: true);

      if (startAfter != null) {
        messagesQuery = messagesQuery.startAfterDocument(startAfter);
      }

      final QuerySnapshot snapshot = await messagesQuery.limit(200).get();

      final List<GroupMessage> matchingMessages = [];

      for (final doc in snapshot.docs) {
        final GroupMessage message = GroupMessage.fromFirestore(doc);

        // Skip deleted messages
        if (message.isDeleted) continue;

        // Search in content
        if (message.content.toLowerCase().contains(searchQuery)) {
          matchingMessages.add(message);
          if (matchingMessages.length >= limit) break;
        }
      }

      Logger.info(
          'Found ${matchingMessages.length} messages matching "$query" in group $groupId');
      return matchingMessages;
    } catch (e) {
      Logger.error('Error searching messages: $e');
      return [];
    }
  }

  /// Get messages around a specific message (for "jump to message" feature)
  /// Returns messages before and after the target message
  Future<List<GroupMessage>> getMessagesAroundMessage({
    required String groupId,
    required String messageId,
    int beforeCount = 10,
    int afterCount = 10,
  }) async {
    try {
      // Get the target message
      final DocumentSnapshot targetDoc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!targetDoc.exists) {
        throw Exception('Message not found');
      }

      final GroupMessage targetMessage = GroupMessage.fromFirestore(targetDoc);
      final Timestamp targetTimestamp =
          Timestamp.fromDate(targetMessage.timestamp);

      // Get messages before
      final QuerySnapshot beforeSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .where('timestamp', isLessThan: targetTimestamp)
          .limit(beforeCount)
          .get();

      // Get messages after
      final QuerySnapshot afterSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .orderBy('timestamp')
          .where('timestamp', isGreaterThan: targetTimestamp)
          .limit(afterCount)
          .get();

      // Combine: before (reversed) + target + after
      final List<GroupMessage> result = [];

      // Add messages before (oldest first)
      final beforeMessages = beforeSnapshot.docs
          .map((doc) => GroupMessage.fromFirestore(doc))
          .toList()
          .reversed
          .toList();
      result.addAll(beforeMessages);

      // Add target message
      result.add(targetMessage);

      // Add messages after
      final afterMessages = afterSnapshot.docs
          .map((doc) => GroupMessage.fromFirestore(doc))
          .toList();
      result.addAll(afterMessages);

      Logger.info(
          'Retrieved ${result.length} messages around message $messageId');
      return result;
    } catch (e) {
      Logger.error('Error getting messages around message: $e');
      return [];
    }
  }

  // ==================== STAR/BOOKMARK MESSAGES (WHATSAPP PARITY) ====================

  /// Star a message for a user (personal bookmark)
  Future<void> starMessage({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      // Add to user's starred messages collection
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('starred_messages')
          .doc('${groupId}_$messageId')
          .set({
        'groupId': groupId,
        'messageId': messageId,
        'starredAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $userId starred message $messageId');
    } catch (e) {
      Logger.error('Error starring message: $e');
      rethrow;
    }
  }

  /// Unstar a message for a user
  Future<void> unstarMessage({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('starred_messages')
          .doc('${groupId}_$messageId')
          .delete();

      Logger.info('User $userId unstarred message $messageId');
    } catch (e) {
      Logger.error('Error unstarring message: $e');
      rethrow;
    }
  }

  /// Get all starred messages for a user
  Future<List<Map<String, dynamic>>> getStarredMessages({
    required String userId,
    int limit = 50,
  }) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('starred_messages')
          .orderBy('starredAt', descending: true)
          .limit(limit)
          .get();

      final List<Map<String, dynamic>> starredMessages = [];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final String groupId = data['groupId'];
        final String messageId = data['messageId'];

        // Fetch the actual message
        try {
          final messageDoc = await _firestore
              .collection('groups')
              .doc(groupId)
              .collection('messages')
              .doc(messageId)
              .get();

          if (messageDoc.exists) {
            final message = GroupMessage.fromFirestore(messageDoc);
            if (!message.isDeleted) {
              starredMessages.add({
                'message': message,
                'groupId': groupId,
                'starredAt': (data['starredAt'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
              });
            }
          }
        } catch (e) {
          Logger.error('Error fetching starred message $messageId: $e');
        }
      }

      return starredMessages;
    } catch (e) {
      Logger.error('Error getting starred messages: $e');
      return [];
    }
  }

  /// Check if a message is starred by a user
  Future<bool> isMessageStarred({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('starred_messages')
          .doc('${groupId}_$messageId')
          .get();

      return doc.exists;
    } catch (e) {
      Logger.error('Error checking starred status: $e');
      return false;
    }
  }

  // ==================== MESSAGE FORWARDING (WHATSAPP PARITY) ====================

  /// Forward a message to another group
  /// Marks the forwarded message with "Forwarded" indicator
  Future<void> forwardMessage({
    required String sourceGroupId,
    required String sourceMessageId,
    required String targetGroupId,
    required String senderId,
  }) async {
    try {
      // Get original message
      final DocumentSnapshot originalDoc = await _firestore
          .collection('groups')
          .doc(sourceGroupId)
          .collection('messages')
          .doc(sourceMessageId)
          .get();

      if (!originalDoc.exists) {
        throw Exception('Original message not found');
      }

      final GroupMessage originalMessage =
          GroupMessage.fromFirestore(originalDoc);

      // Create forwarded message with "isForwarded" flag
      await sendMessage(
        groupId: targetGroupId,
        senderId: senderId,
        content: originalMessage.content,
        type: originalMessage.type,
        metadata: {
          'isForwarded': true,
          'forwardedFrom': sourceGroupId,
          'originalSenderId': originalMessage.senderId,
          'originalTimestamp': originalMessage.timestamp.toIso8601String(),
          // Preserve original metadata if it exists
          ...?originalMessage.metadata,
        },
      );

      Logger.info('Message $sourceMessageId forwarded to group $targetGroupId');
    } catch (e) {
      Logger.error('Error forwarding message: $e');
      rethrow;
    }
  }

  // ==================== MESSAGE DRAFT (WHATSAPP PARITY) ====================

  /// Save draft message for a group (local + cloud backup)
  Future<void> saveDraft({
    required String groupId,
    required String userId,
    required String content,
  }) async {
    try {
      if (content.trim().isEmpty) {
        // Delete draft if empty
        await deleteDraft(groupId: groupId, userId: userId);
        return;
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('message_drafts')
          .doc(groupId)
          .set({
        'content': content,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Draft saved for group $groupId');
    } catch (e) {
      Logger.error('Error saving draft: $e');
      // Don't rethrow - drafts are non-critical
    }
  }

  /// Get draft message for a group
  Future<String?> getDraft({
    required String groupId,
    required String userId,
  }) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('message_drafts')
          .doc(groupId)
          .get();

      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['content'] as String?;
      }
      return null;
    } catch (e) {
      Logger.error('Error getting draft: $e');
      return null;
    }
  }

  /// Delete draft for a group
  Future<void> deleteDraft({
    required String groupId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('message_drafts')
          .doc(groupId)
          .delete();

      Logger.info('Draft deleted for group $groupId');
    } catch (e) {
      Logger.error('Error deleting draft: $e');
    }
  }

  // ==================== EXPORT CHAT (WHATSAPP PARITY) ====================

  /// Export chat history as text
  /// Returns formatted string of all messages
  Future<String> exportChatAsText({
    required String groupId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .orderBy('timestamp');

      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final QuerySnapshot snapshot = await query.get();

      // Get group info
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      final groupName = groupDoc.exists
          ? (groupDoc.data() as Map<String, dynamic>)['name'] ?? 'Unknown Group'
          : 'Unknown Group';

      final StringBuffer buffer = StringBuffer();
      buffer.writeln('Chat Export: $groupName');
      buffer.writeln('Exported: ${DateTime.now().toIso8601String()}');
      buffer.writeln('-' * 50);
      buffer.writeln();

      // Cache user names
      final Map<String, String> userNames = {};

      for (final doc in snapshot.docs) {
        final message = GroupMessage.fromFirestore(doc);

        if (message.isDeleted) {
          buffer.writeln(
              '[${_formatDateTime(message.timestamp)}] This message was deleted');
          continue;
        }

        // Get sender name (cached)
        String senderName =
            message.senderName.isNotEmpty ? message.senderName : 'Unknown';
        if (message.senderId != 'system' &&
            !userNames.containsKey(message.senderId)) {
          try {
            final userDoc = await _firestore
                .collection('users')
                .doc(message.senderId)
                .get();
            if (userDoc.exists) {
              senderName =
                  (userDoc.data() as Map<String, dynamic>)['username'] ??
                      'Unknown';
            }
            userNames[message.senderId] = senderName;
          } catch (e) {
            Logger.warning(
                'Failed to fetch username for ${message.senderId}: $e');
            userNames[message.senderId] = 'Unknown';
          }
        }
        senderName = userNames[message.senderId] ?? senderName;

        final String timestamp = _formatDateTime(message.timestamp);
        final String editedMarker = message.editedAt != null ? ' (edited)' : '';

        switch (message.type) {
          case MessageType.system:
            buffer.writeln('[$timestamp] 📢 ${message.content}');
            break;
          case MessageType.image:
            buffer.writeln('[$timestamp] $senderName: 📷 Image$editedMarker');
            break;
          case MessageType.voice:
            buffer.writeln(
                '[$timestamp] $senderName: 🎤 Voice message$editedMarker');
            break;
          case MessageType.video:
            buffer.writeln('[$timestamp] $senderName: 🎬 Video$editedMarker');
            break;
          case MessageType.file:
            buffer.writeln('[$timestamp] $senderName: 📎 File$editedMarker');
            break;
          case MessageType.flashcard:
            buffer.writeln(
                '[$timestamp] $senderName: 📚 Flashcard shared$editedMarker');
            break;
          default:
            buffer.writeln(
                '[$timestamp] $senderName: ${message.content}$editedMarker');
        }
      }

      buffer.writeln();
      buffer.writeln('-' * 50);
      buffer.writeln('Total messages: ${snapshot.docs.length}');

      Logger.info(
          'Exported ${snapshot.docs.length} messages from group $groupId');
      return buffer.toString();
    } catch (e) {
      Logger.error('Error exporting chat: $e');
      rethrow;
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  // Helper method to generate random invite code
  String _generateRandomCode() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final Random random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        6,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // READ RECEIPTS - WhatsApp Parity Feature
  // ═══════════════════════════════════════════════════════════════════════════

  /// Mark a message as delivered to a user
  /// Called when message is received by the client
  Future<void> markMessageDelivered({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'deliveredTo.$userId': FieldValue.serverTimestamp(),
        'deliveryStatus': 'delivered',
      });

      Logger.info('Message $messageId marked as delivered to $userId');
    } catch (e) {
      Logger.error('Error marking message as delivered: $e');
      // Don't rethrow - this is a non-critical operation
    }
  }

  /// Mark a message as read by a user
  /// Called when user views the message
  Future<void> markMessageRead({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'readBy.$userId': FieldValue.serverTimestamp(),
        'deliveryStatus': 'read',
      });

      Logger.info('Message $messageId marked as read by $userId');
    } catch (e) {
      Logger.error('Error marking message as read: $e');
      // Don't rethrow - this is a non-critical operation
    }
  }

  /// Mark all messages in a group as read by a user
  /// Called when user opens the chat
  Future<void> markAllMessagesRead({
    required String groupId,
    required String userId,
  }) async {
    try {
      // Get all unread messages for this user
      final messagesQuery = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .where('senderId', isNotEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      int updateCount = 0;

      for (final doc in messagesQuery.docs) {
        final data = doc.data();
        final readBy = Map<String, dynamic>.from(data['readBy'] ?? {});

        // Only update if not already read by this user
        if (!readBy.containsKey(userId)) {
          batch.update(doc.reference, {
            'readBy.$userId': FieldValue.serverTimestamp(),
            'deliveryStatus': 'read',
          });
          updateCount++;
        }
      }

      if (updateCount > 0) {
        await batch.commit();
        Logger.info(
            'Marked $updateCount messages as read in group $groupId for user $userId');
      }
    } catch (e) {
      Logger.error('Error marking all messages as read: $e');
      // Don't rethrow - this is a non-critical operation
    }
  }

  /// Mark all messages as delivered when user comes online
  Future<void> markAllMessagesDelivered({
    required String groupId,
    required String userId,
  }) async {
    try {
      final messagesQuery = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .where('senderId', isNotEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      int updateCount = 0;

      for (final doc in messagesQuery.docs) {
        final data = doc.data();
        final deliveredTo =
            Map<String, dynamic>.from(data['deliveredTo'] ?? {});

        // Only update if not already delivered to this user
        if (!deliveredTo.containsKey(userId)) {
          batch.update(doc.reference, {
            'deliveredTo.$userId': FieldValue.serverTimestamp(),
          });
          updateCount++;
        }
      }

      if (updateCount > 0) {
        await batch.commit();
        Logger.info(
            'Marked $updateCount messages as delivered in group $groupId for user $userId');
      }
    } catch (e) {
      Logger.error('Error marking all messages as delivered: $e');
    }
  }

  /// Get read receipt details for a message
  /// Returns who has read/received the message and when
  Future<Map<String, dynamic>> getReadReceipts({
    required String groupId,
    required String messageId,
  }) async {
    try {
      final doc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!doc.exists) {
        return {'readBy': {}, 'deliveredTo': {}};
      }

      final data = doc.data()!;
      return {
        'readBy': Map<String, dynamic>.from(data['readBy'] ?? {}),
        'deliveredTo': Map<String, dynamic>.from(data['deliveredTo'] ?? {}),
        'deliveryStatus': data['deliveryStatus'] ?? 'sent',
      };
    } catch (e) {
      Logger.error('Error getting read receipts: $e');
      return {'readBy': {}, 'deliveredTo': {}};
    }
  }

  /// Stream read receipts for real-time updates
  Stream<Map<String, dynamic>> streamReadReceipts({
    required String groupId,
    required String messageId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        return {'readBy': {}, 'deliveredTo': {}};
      }
      final data = doc.data()!;
      return {
        'readBy': Map<String, dynamic>.from(data['readBy'] ?? {}),
        'deliveredTo': Map<String, dynamic>.from(data['deliveredTo'] ?? {}),
        'deliveryStatus': data['deliveryStatus'] ?? 'sent',
      };
    });
  }

  // ============================================================================
  // NOTIFICATION HELPERS
  // ============================================================================

  /// Notify group members about a new message (fire and forget)
  void _notifyGroupMembers({
    required String groupId,
    required String senderId,
    required String content,
    required MessageType messageType,
  }) async {
    try {
      // Get group info
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) return;

      final groupData = groupDoc.data();
      final members = List<String>.from(groupData?['members'] ?? []);
      final groupName = groupData?['name'] ?? 'Group';

      // Get sender name
      final senderDoc =
          await _firestore.collection('users').doc(senderId).get();
      final senderName = senderDoc.data()?['displayName'] ?? 'Someone';

      // Truncate content for notification preview
      final preview =
          content.length > 50 ? '${content.substring(0, 50)}...' : content;

      // Determine message preview based on type
      String messagePreview;
      switch (messageType) {
        case MessageType.image:
          messagePreview = '📷 Sent an image';
          break;
        case MessageType.file:
          messagePreview = '📎 Sent a file';
          break;
        case MessageType.voice:
        case MessageType.audio:
          messagePreview = '🎤 Sent a voice message';
          break;
        case MessageType.video:
          messagePreview = '🎬 Sent a video';
          break;
        case MessageType.youtube:
          messagePreview = '📺 Shared a YouTube video';
          break;
        case MessageType.flashcard:
          messagePreview = '📚 Shared a flashcard';
          break;
        case MessageType.document:
          messagePreview = '📄 Sent a document';
          break;
        case MessageType.code:
          messagePreview = '💻 Shared code';
          break;
        case MessageType.poll:
          messagePreview = '📊 Created a poll';
          break;
        case MessageType.event:
          messagePreview = '📅 Shared an event';
          break;
        case MessageType.system:
          return; // Don't notify for system messages
        case MessageType.text:
          messagePreview = preview;
      }

      // Generate a message ID for notification tracking
      final messageId = '${groupId}_${DateTime.now().millisecondsSinceEpoch}';

      // Notify all members except sender
      for (final memberId in members) {
        if (memberId != senderId) {
          await NotificationIntegration.groupMessage(
            userId: memberId,
            groupId: groupId,
            groupName: groupName,
            senderName: senderName,
            messageContent: messagePreview,
            messageId: messageId,
          );
        }
      }

      Logger.info('Group message notifications sent for group $groupId');
    } catch (e) {
      Logger.error('Error sending group message notifications: $e');
      // Don't rethrow - notifications are non-critical
    }
  }
}

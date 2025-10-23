import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/group.dart';
import '../models/group_message.dart';
import '../utils/logger.dart';

class GroupChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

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
      final Group group = Group(
        id: '',
        name: groupName,
        description: description,
        subject: subject,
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
        content: content,
        type: type,
        timestamp: DateTime.now(),
        metadata: extraMeta.isEmpty ? null : extraMeta,
      );

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .add(message.toFirestore());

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

      // Check if message is within edit time limit (15 minutes)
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

  // Delete message
  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
    required String userId,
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

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .delete();

      Logger.info('Message deleted: $messageId');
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
}

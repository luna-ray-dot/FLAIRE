import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/groups/advanced_study_group.dart';
import '../../models/groups/group_member.dart';
import '../../models/groups/group_message.dart';
import '../../models/groups/group_channel.dart';
import '../../services/notifications/notification_service.dart';
import '../../services/sounds/sound_manager.dart';

class AdvancedGroupProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AdvancedStudyGroup? _currentGroup;
  AdvancedStudyGroup? get currentGroup => _currentGroup;

  List<AdvancedStudyGroup> _userGroups = [];
  List<AdvancedStudyGroup> get userGroups => _userGroups;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  // Stream of messages for current channel
  Stream<List<GroupMessage>>? _messagesStream;
  Stream<List<GroupMessage>>? get messagesStream => _messagesStream;

  // Load user's groups
  Future<void> loadUserGroups(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('study_groups')
          .where('members', arrayContains: {'userId': userId})
          .orderBy('lastActivity', descending: true)
          .get();

      _userGroups = snapshot.docs
          .map((doc) => AdvancedStudyGroup.fromFirestore(doc))
          .toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load specific group
  Future<void> loadGroup(String groupId) async {
    try {
      final doc =
          await _firestore.collection('study_groups').doc(groupId).get();
      _currentGroup = AdvancedStudyGroup.fromFirestore(doc);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Create new group
  Future<String?> createGroup({
    required String name,
    required String description,
    required String creatorId,
    String? avatar,
  }) async {
    try {
      final groupRef = _firestore.collection('study_groups').doc();

      final creator = GroupMember(
        userId: creatorId,
        displayName: 'Creator', // Get from user profile
        role: MemberRole.creator,
        joinedAt: DateTime.now(),
        permissions: GroupPermissions.forRole(MemberRole.creator),
        lastSeen: DateTime.now(),
      );

      // Create default channels
      final defaultChannels = [
        GroupChannel(
          id: _firestore.collection('channels').doc().id,
          name: 'general',
          description: 'General discussion',
          type: ChannelType.text,
          createdBy: creatorId,
          createdAt: DateTime.now(),
        ),
        GroupChannel(
          id: _firestore.collection('channels').doc().id,
          name: 'announcements',
          description: 'Important announcements',
          type: ChannelType.announcement,
          createdBy: creatorId,
          createdAt: DateTime.now(),
        ),
        GroupChannel(
          id: _firestore.collection('channels').doc().id,
          name: 'resources',
          description: 'Study materials and resources',
          type: ChannelType.resources,
          createdBy: creatorId,
          createdAt: DateTime.now(),
        ),
      ];

      final group = AdvancedStudyGroup(
        id: groupRef.id,
        name: name,
        description: description,
        avatar: avatar,
        creatorId: creatorId,
        createdAt: DateTime.now(),
        members: [creator],
        adminIds: [],
        moderatorIds: [],
        settings: GroupSettings(),
        channels: defaultChannels,
        analytics: GroupAnalytics(totalMembers: 1),
      );

      await groupRef.set(group.toFirestore());

      // Play sound
      await SoundManager.instance.playSound(SoundEvent.groupCreated);

      return groupRef.id;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  // Send message
  Future<void> sendMessage({
    required String groupId,
    required String channelId,
    required String senderId,
    required String senderName,
    required String content,
    MessageType type = MessageType.text,
    List<MessageMedia> media = const [],
    MessageCode? code,
    String? replyToMessageId,
    List<String> mentions = const [],
    MessagePriority priority = MessagePriority.normal,
  }) async {
    try {
      // Check permissions
      if (_currentGroup == null) {
        throw Exception('No group loaded');
      }

      if (!_currentGroup!.hasPermission(senderId, 'send_messages')) {
        throw Exception('No permission to send messages');
      }

      // Check if user is muted
      if (_currentGroup!.isUserMuted(senderId)) {
        throw Exception('You are muted in this group');
      }

      // Check slow mode
      final channel = _currentGroup!.getChannel(channelId);
      if (channel != null && !channel.canUserSendMessage(senderId)) {
        final cooldown = channel.getRemainingCooldown(senderId);
        throw Exception(
          'Slow mode: wait ${cooldown?.inSeconds}s before sending another message',
        );
      }

      final messageRef = _firestore
          .collection('study_groups')
          .doc(groupId)
          .collection('messages')
          .doc();

      final message = GroupMessage(
        id: messageRef.id,
        groupId: groupId,
        channelId: channelId,
        senderId: senderId,
        senderName: senderName,
        type: type,
        content: content,
        media: media,
        code: code,
        timestamp: DateTime.now(),
        replyToMessageId: replyToMessageId,
        mentions: mentions,
        priority: priority,
      );

      await messageRef.set(message.toFirestore());

      // Update group last activity
      await _firestore.collection('study_groups').doc(groupId).update({
        'lastActivity': FieldValue.serverTimestamp(),
        'totalMessages': FieldValue.increment(1),
      });

      // Update channel last message
      if (channel != null) {
        await _updateChannelLastMessage(
            groupId, channelId, messageRef.id, senderId);
      }

      // Send notifications to mentioned users
      for (final mentionedUserId in mentions) {
        await NotificationService.sendNotification(
          userId: mentionedUserId,
          title: '$senderName mentioned you',
          body: content,
          type: NotificationType.groupMention,
          data: {
            'groupId': groupId,
            'channelId': channelId,
            'messageId': messageRef.id,
          },
        );
      }

      // Play sound
      await SoundManager.instance.playSound(SoundEvent.messageSent);

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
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
      final messageRef = _firestore
          .collection('study_groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId);

      final messageDoc = await messageRef.get();
      final message = GroupMessage.fromFirestore(messageDoc);

      // Check if user owns the message or has admin rights
      if (message.senderId != userId && !_currentGroup!.isAdmin(userId)) {
        throw Exception('No permission to edit this message');
      }

      // Check if editing is allowed
      if (!_currentGroup!.settings.allowEditing &&
          !_currentGroup!.isAdmin(userId)) {
        throw Exception('Message editing is disabled');
      }

      await messageRef.update({
        'content': newContent,
        'isEdited': true,
        'editedAt': FieldValue.serverTimestamp(),
      });

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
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
      final messageRef = _firestore
          .collection('study_groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId);

      final messageDoc = await messageRef.get();
      final message = GroupMessage.fromFirestore(messageDoc);

      // Check permissions
      final canDelete =
          message.senderId == userId || _currentGroup!.isModerator(userId);

      if (!canDelete) {
        throw Exception('No permission to delete this message');
      }

      await messageRef.update({
        'isDeleted': true,
        'deletedBy': userId,
        'deletedAt': FieldValue.serverTimestamp(),
        'content': '[Message deleted]',
      });

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // React to message
  Future<void> reactToMessage({
    required String groupId,
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    try {
      final messageRef = _firestore
          .collection('study_groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId);

      final messageDoc = await messageRef.get();
      final message = GroupMessage.fromFirestore(messageDoc);

      // Find existing reaction
      final existingReaction = message.reactions.firstWhere(
        (r) => r.emoji == emoji,
        orElse: () => MessageReaction(emoji: emoji, userIds: []),
      );

      List<MessageReaction> updatedReactions = [...message.reactions];

      if (existingReaction.hasUserReacted(userId)) {
        // Remove reaction
        existingReaction.userIds.remove(userId);
        if (existingReaction.userIds.isEmpty) {
          updatedReactions.removeWhere((r) => r.emoji == emoji);
        }
      } else {
        // Add reaction
        if (existingReaction.userIds.isEmpty) {
          updatedReactions.add(
            MessageReaction(emoji: emoji, userIds: [userId]),
          );
        } else {
          existingReaction.userIds.add(userId);
        }
      }

      await messageRef.update({
        'reactions': updatedReactions.map((r) => r.toMap()).toList(),
      });

      // Play sound
      await SoundManager.instance.playSound(SoundEvent.reaction);

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Pin message
  Future<void> pinMessage({
    required String groupId,
    required String messageId,
    required String userId,
  }) async {
    try {
      if (!_currentGroup!.hasPermission(userId, 'pin_messages')) {
        throw Exception('No permission to pin messages');
      }

      await _firestore.collection('study_groups').doc(groupId).update({
        'pinnedMessageIds': FieldValue.arrayUnion([messageId]),
      });

      await _firestore
          .collection('study_groups')
          .doc(groupId)
          .collection('messages')
          .doc(messageId)
          .update({
        'isPinned': true,
        'pinnedAt': FieldValue.serverTimestamp(),
        'pinnedBy': userId,
      });

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Admin: Promote to admin
  Future<void> promoteToAdmin(
      String groupId, String userId, String currentUserId) async {
    try {
      if (!_currentGroup!.isAdmin(currentUserId)) {
        throw Exception('Only admins can promote members');
      }

      await _firestore.collection('study_groups').doc(groupId).update({
        'adminIds': FieldValue.arrayUnion([userId]),
      });

      await _updateMemberRole(groupId, userId, MemberRole.admin);

      // Send notification
      await NotificationService.sendNotification(
        userId: userId,
        title: 'Role Updated',
        body: 'You are now an admin in ${_currentGroup!.name}',
        type: NotificationType.groupRoleChanged,
      );

      await loadGroup(groupId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Admin: Remove member
  Future<void> removeMember({
    required String groupId,
    required String userId,
    required String currentUserId,
    String? reason,
  }) async {
    try {
      if (!_currentGroup!.hasPermission(currentUserId, 'remove')) {
        throw Exception('No permission to remove members');
      }

      if (userId == _currentGroup!.creatorId) {
        throw Exception('Cannot remove group creator');
      }

      final member = _currentGroup!.getMember(userId);
      if (member == null) return;

      await _firestore.collection('study_groups').doc(groupId).update({
        'members': FieldValue.arrayRemove([member.toMap()]),
      });

      // Log action
      await _firestore.collection('group_logs').add({
        'groupId': groupId,
        'action': 'member_removed',
        'performedBy': currentUserId,
        'targetUser': userId,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Notify removed user
      await NotificationService.sendNotification(
        userId: userId,
        title: 'Removed from Group',
        body:
            'You were removed from ${_currentGroup!.name}${reason != null ? ": $reason" : ""}',
        type: NotificationType.groupMemberLeft,
      );

      await loadGroup(groupId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Admin: Mute user
  Future<void> muteUser({
    required String groupId,
    required String userId,
    required String currentUserId,
    required Duration duration,
  }) async {
    try {
      if (!_currentGroup!.isModerator(currentUserId)) {
        throw Exception('Only moderators can mute members');
      }

      await _firestore.collection('study_groups').doc(groupId).update({
        'mutedUsers.$userId': Timestamp.fromDate(
          DateTime.now().add(duration),
        ),
      });

      await loadGroup(groupId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Admin: Create channel
  Future<void> createChannel({
    required String groupId,
    required String name,
    required String description,
    required ChannelType type,
    required String createdBy,
    bool isPrivate = false,
    List<String> allowedMemberIds = const [],
  }) async {
    try {
      if (!_currentGroup!.hasPermission(createdBy, 'create_channels')) {
        throw Exception('No permission to create channels');
      }

      final channel = GroupChannel(
        id: _firestore.collection('channels').doc().id,
        name: name,
        description: description,
        type: type,
        createdBy: createdBy,
        createdAt: DateTime.now(),
        isPrivate: isPrivate,
        allowedMemberIds: allowedMemberIds,
      );

      await _firestore.collection('study_groups').doc(groupId).update({
        'channels': FieldValue.arrayUnion([channel.toMap()]),
      });

      await loadGroup(groupId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Admin: Enable slow mode
  Future<void> enableSlowMode({
    required String groupId,
    required String channelId,
    required String currentUserId,
    required Duration cooldown,
  }) async {
    try {
      if (!_currentGroup!.isAdmin(currentUserId)) {
        throw Exception('Only admins can enable slow mode');
      }

      final updatedChannels = _currentGroup!.channels.map((c) {
        if (c.id == channelId) {
          return c.copyWith(slowMode: true, slowModeCooldown: cooldown);
        }
        return c;
      }).toList();

      await _firestore.collection('study_groups').doc(groupId).update({
        'channels': updatedChannels.map((c) => c.toMap()).toList(),
      });

      await loadGroup(groupId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Listen to messages for a channel
  void listenToMessages(String groupId, String channelId) {
    _messagesStream = _firestore
        .collection('study_groups')
        .doc(groupId)
        .collection('messages')
        .where('channelId', isEqualTo: channelId)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupMessage.fromFirestore(doc))
            .toList());

    notifyListeners();
  }

  // Helper methods
  Future<void> _updateMemberRole(
      String groupId, String userId, MemberRole role) async {
    final group = _currentGroup!;
    final updatedMembers = group.members.map((m) {
      if (m.userId == userId) {
        return m.copyWith(
          role: role,
          permissions: GroupPermissions.forRole(role),
        );
      }
      return m;
    }).toList();

    await _firestore.collection('study_groups').doc(groupId).update({
      'members': updatedMembers.map((m) => m.toMap()).toList(),
    });
  }

  Future<void> _updateChannelLastMessage(
    String groupId,
    String channelId,
    String messageId,
    String userId,
  ) async {
    final updatedChannels = _currentGroup!.channels.map((c) {
      if (c.id == channelId) {
        final updatedLastMessage = {...c.lastMessagePerUser};
        updatedLastMessage[userId] = DateTime.now();

        return c.copyWith(
          lastMessageId: messageId,
          lastMessageTime: DateTime.now(),
          lastMessagePerUser: updatedLastMessage,
        );
      }
      return c;
    }).toList();

    await _firestore.collection('study_groups').doc(groupId).update({
      'channels': updatedChannels.map((c) => c.toMap()).toList(),
    });
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _messagesStream = null;
    super.dispose();
  }
}

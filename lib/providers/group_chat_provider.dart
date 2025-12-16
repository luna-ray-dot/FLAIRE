import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/group_chat_service.dart';
import '../services/advanced_group_service.dart';
import '../models/groups/group_message.dart';
import '../models/group.dart';
import '../utils/logger.dart';

/// Group chat provider for managing group messaging
///
/// Enterprise-grade provider with proper resource management.
/// Stream subscriptions are tracked and properly disposed.
class GroupChatProvider extends ChangeNotifier {
  GroupChatProvider({required GroupChatService groupChatService})
      : _groupChatService = groupChatService,
        _advancedGroupService = AdvancedGroupService();
  final GroupChatService _groupChatService;
  final AdvancedGroupService _advancedGroupService;

  // Stream subscription tracking for proper cleanup
  StreamSubscription<List<GroupMessage>>? _messageSubscription;
  String? _currentGroupId;

  List<GroupMessage> _messages = [];
  List<GroupMessage> _pinnedMessages = [];
  final List<Group> _groups = [];
  List<Group> _userGroups = [];
  List<Group> _publicGroups = [];
  bool _isLoading = false;
  String? _currentUserId;

  List<GroupMessage> get messages => _messages;
  List<GroupMessage> get pinnedMessages => _pinnedMessages;
  bool get isLoading => _isLoading;
  List<Group> get userGroups => _userGroups;
  List<Group> get publicGroups => _publicGroups;
  String? get currentGroupId => _currentGroupId;

  set userId(String userId) {
    _currentUserId = userId;
  }

  // Load groups for current user and discoverable public groups
  Future<void> loadUserGroups() async {
    if (_currentUserId == null) {
      Logger.warning('Cannot load groups: userId is null');
      _userGroups = [];
      _publicGroups = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      notifyListeners();

      // Safely load with error handling
      try {
        _userGroups = await _groupChatService.getUserGroups(_currentUserId!);
      } catch (e) {
        Logger.error('Error loading user groups: $e');
        _userGroups = [];
      }

      try {
        _publicGroups = await _groupChatService.getPublicGroups();
      } catch (e) {
        Logger.error('Error loading public groups: $e');
        _publicGroups = [];
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load messages for a group
  ///
  /// IMPORTANT: This method properly manages stream subscriptions.
  /// The previous subscription is cancelled before creating a new one
  /// to prevent memory leaks.
  Future<void> loadMessages(String groupId) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Cancel existing subscription if switching groups or reloading
      await _cancelMessageSubscription();

      _currentGroupId = groupId;

      // Listen to messages stream with proper subscription tracking
      _messageSubscription =
          _groupChatService.listenToGroupMessages(groupId).listen(
        (messages) {
          _messages = messages;
          notifyListeners();
        },
        onError: (error) {
          Logger.error('Message stream error: $error');
        },
      );

      // Load pinned messages
      _pinnedMessages = await _groupChatService.getPinnedMessages(groupId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading messages: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cancel the current message subscription
  Future<void> _cancelMessageSubscription() async {
    if (_messageSubscription != null) {
      await _messageSubscription!.cancel();
      _messageSubscription = null;
      Logger.debug('📨 GroupChatProvider: Message subscription cancelled');
    }
  }

  /// Leave the current group chat and cleanup subscription
  Future<void> leaveCurrentGroupChat() async {
    await _cancelMessageSubscription();
    _currentGroupId = null;
    _messages.clear();
    _pinnedMessages.clear();
    notifyListeners();
  }

  // Send a message
  Future<void> sendMessage(
    String groupId,
    String content, {
    MessageType messageType = MessageType.text,
    Map<String, dynamic>? metadata,
  }) async {
    if (_currentUserId == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      await _groupChatService.sendMessage(
        groupId: groupId,
        senderId: _currentUserId!,
        content: content,
        type: messageType,
        metadata: metadata,
      );

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      Logger.error('Error sending message: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  // Pin a message
  Future<void> pinMessage(String groupId, String messageId) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.pinMessage(
        groupId: groupId,
        messageId: messageId,
        userId: _currentUserId!,
      );

      // Reload pinned messages
      _pinnedMessages = await _groupChatService.getPinnedMessages(groupId);
      notifyListeners();
    } catch (e) {
      Logger.error('Error pinning message: $e');
    }
  }

  // Unpin a message
  Future<void> unpinMessage(String groupId, String messageId) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.unpinMessage(
        groupId: groupId,
        messageId: messageId,
        userId: _currentUserId!,
      );

      // Reload pinned messages
      _pinnedMessages = await _groupChatService.getPinnedMessages(groupId);
      notifyListeners();
    } catch (e) {
      Logger.error('Error unpinning message: $e');
    }
  }

  // Add reaction to message
  Future<void> addReaction(
      String groupId, String messageId, String reaction) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.addReaction(
        groupId: groupId,
        messageId: messageId,
        userId: _currentUserId!,
        reaction: reaction,
      );
    } catch (e) {
      Logger.error('Error adding reaction: $e');
    }
  }

  // Remove reaction from message
  Future<void> removeReaction(String groupId, String messageId) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.removeReaction(
        groupId: groupId,
        messageId: messageId,
        userId: _currentUserId!,
      );
    } catch (e) {
      Logger.error('Error removing reaction: $e');
    }
  }

  // Edit message
  Future<void> editMessage(
      String groupId, String messageId, String newContent) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.editMessage(
        groupId: groupId,
        messageId: messageId,
        userId: _currentUserId!,
        newContent: newContent,
      );
    } catch (e) {
      Logger.error('Error editing message: $e');
    }
  }

  // Delete message
  Future<void> deleteMessage(String groupId, String messageId) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.deleteMessage(
        groupId: groupId,
        messageId: messageId,
        userId: _currentUserId!,
      );
    } catch (e) {
      Logger.error('Error deleting message: $e');
    }
  }

  // Leave group
  Future<void> leaveGroup(String groupId) async {
    if (_currentUserId == null) return;

    try {
      await _groupChatService.leaveGroup(
        groupId: groupId,
        userId: _currentUserId!,
      );
    } catch (e) {
      Logger.error('Error leaving group: $e');
    }
  }

  // Upload file attachment
  Future<String> uploadAttachment(
      String groupId, String fileName, List<int> fileBytes) async {
    try {
      return await _groupChatService.uploadAttachment(
        groupId: groupId,
        userId: _currentUserId!,
        fileName: fileName,
        fileBytes: fileBytes,
      );
    } catch (e) {
      Logger.error('Error uploading attachment: $e');
      rethrow;
    }
  }

  // Share flashcard deck
  Future<void> shareFlashcardDeck(
      String groupId, String deckId, String deckName) async {
    try {
      await _groupChatService.sendMessage(
        groupId: groupId,
        senderId: _currentUserId!,
        content: 'Shared flashcard deck: $deckName',
        type: MessageType.flashcard,
        attachments: [deckId],
      );
    } catch (e) {
      Logger.error('Error sharing flashcard deck: $e');
    }
  }

  // Search groups
  Future<List<Group>> searchGroups({
    required String query,
    String? subject,
    GroupType? type,
  }) async {
    try {
      return await _groupChatService.searchGroups(
        query: query,
        subject: subject,
        type: type,
      );
    } catch (e) {
      Logger.error('Error searching groups: $e');
      return [];
    }
  }

  /// Send text message
  Future<void> sendTextMessage(String groupId, String message) async {
    try {
      _isLoading = true;
      notifyListeners();

      if (_currentUserId == null) return;

      // Create message document in Firestore under groups/{groupId}/messages
      final messageRef = _groupChatService.firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc();
      final groupMessage = GroupMessage(
        id: messageRef.id,
        groupId: groupId,
        senderId: _currentUserId!,
        senderName: await _getCurrentUserName(),
        content: message,
        type: MessageType.text,
        timestamp: DateTime.now(),
        status: MessageStatus.sent,
        reactions: [],
        reactionsByType: {},
        mentions: _extractMentions(message),
        voiceUrl: null,
        voiceDuration: null,
        isPinned: false,
        isDeleted: false,
      );

      // Add message to Firestore
      await messageRef.set(groupMessage.toMap());

      // Update message status to sent
      await messageRef.update({'status': MessageStatus.sent.name});

      // Update group last message
      await _updateGroupLastMessage(groupId, message, groupMessage.timestamp);

      // Add to local state
      _addMessageToGroup(
          groupId, groupMessage.copyWith(status: MessageStatus.sent));
    } catch (e) {
      Logger.error('Error sending text message: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Send voice message
  Future<void> sendVoiceMessage(String groupId, String audioPath) async {
    try {
      _isLoading = true;
      notifyListeners();

      if (_currentUserId == null) return;

      // Upload audio file to Firebase Storage
      final audioFile = File(audioPath);
      final audioBytes = await audioFile.readAsBytes();
      final audioRef = _groupChatService.storage.ref().child(
          'group_voice_messages/$groupId/${DateTime.now().millisecondsSinceEpoch}.m4a');

      final uploadTask = audioRef.putData(audioBytes);
      final snapshot = await uploadTask;
      final audioUrl = await snapshot.ref.getDownloadURL();

      // Get audio duration (simplified)
      final duration = await _getAudioDuration(audioFile);

      // Create message document in Firestore under groups/{groupId}/messages
      final messageRef = _groupChatService.firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc();
      final groupMessage = GroupMessage(
        id: messageRef.id,
        groupId: groupId,
        senderId: _currentUserId!,
        senderName: await _getCurrentUserName(),
        content: 'Voice message',
        type: MessageType.voice,
        timestamp: DateTime.now(),
        status: MessageStatus.sent,
        reactions: [],
        reactionsByType: {},
        mentions: [],
        voiceUrl: audioUrl,
        voiceDuration: duration,
        isPinned: false,
        isDeleted: false,
      );

      // Add message to Firestore
      await messageRef.set(groupMessage.toMap());

      // Update message status to sent
      await messageRef.update({'status': MessageStatus.sent.name});

      // Update group last message
      await _updateGroupLastMessage(
          groupId, 'Voice message', groupMessage.timestamp);

      // Add to local state
      _addMessageToGroup(
          groupId, groupMessage.copyWith(status: MessageStatus.sent));
    } catch (e) {
      Logger.error('Error sending voice message: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Send file message
  Future<void> sendFileMessage(String groupId, String filePath) async {
    try {
      _isLoading = true;
      notifyListeners();

      if (_currentUserId == null) return;

      // Upload file to Firebase Storage
      final file = File(filePath);
      final fileBytes = await file.readAsBytes();
      final fileName = filePath.split('/').last;
      final fileRef = _groupChatService.storage.ref().child(
          'group_files/$groupId/${DateTime.now().millisecondsSinceEpoch}_$fileName');

      final uploadTask = fileRef.putData(fileBytes);
      final snapshot = await uploadTask;
      final fileUrl = await snapshot.ref.getDownloadURL();

      // Determine message type based on file extension
      final messageType = _getMessageTypeFromFile(fileName);

      // Create message document in Firestore under groups/{groupId}/messages
      final messageRef = _groupChatService.firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .doc();
      final groupMessage = GroupMessage(
        id: messageRef.id,
        groupId: groupId,
        senderId: _currentUserId!,
        senderName: await _getCurrentUserName(),
        content: fileName,
        type: messageType,
        timestamp: DateTime.now(),
        status: MessageStatus.sent,
        reactions: [],
        reactionsByType: {},
        mentions: [],
        voiceUrl: messageType == MessageType.voice ? fileUrl : null,
        voiceDuration: null,
        isPinned: false,
        isDeleted: false,
      );

      // Add message to Firestore
      await messageRef.set(groupMessage.toMap());

      // Update message status to sent
      await messageRef.update({'status': MessageStatus.sent.name});

      // Update group last message
      await _updateGroupLastMessage(groupId, fileName, groupMessage.timestamp);

      // Add to local state
      _addMessageToGroup(
          groupId, groupMessage.copyWith(status: MessageStatus.sent));
    } catch (e) {
      Logger.error('Error sending file message: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get group details
  Future<Group?> getGroup(String groupId) async {
    try {
      final doc = await _groupChatService.firestore
          .collection('groups')
          .doc(groupId)
          .get();
      if (doc.exists) {
        return Group.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting group: $e');
      return null;
    }
  }

  /// Get pinned messages
  Future<List<GroupMessage>> getPinnedMessages(String groupId) async {
    try {
      _pinnedMessages = await _groupChatService.getPinnedMessages(groupId);
      return _pinnedMessages;
    } catch (e) {
      Logger.error('Error getting pinned messages: $e');
      return [];
    }
  }

  /// Get group messages
  Future<List<GroupMessage>> getGroupMessages(String groupId) async {
    try {
      final querySnapshot = await _groupChatService.firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      _messages = querySnapshot.docs
          .map((doc) => GroupMessage.fromFirestore(doc))
          .toList();
      return _messages;
    } catch (e) {
      Logger.error('Error getting group messages: $e');
      return [];
    }
  }

  /// Create group
  Future<Group?> createGroup({
    required String name,
    required String subject,
    required List<String> memberIds,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      if (_currentUserId == null) return null;

      // Get current user's name and profile image
      final userName = await _getCurrentUserName();
      final profileImage = await _getCurrentUserProfileImage();

      // Use AdvancedGroupService to create group with full admin capabilities
      // 🚀 FULLY INTEGRATED: Creator automatically becomes OWNER with all permissions
      final group = await _advancedGroupService.createAdvancedGroup(
        name: name,
        subject: subject,
        description: 'Study group for $subject',
        adminId: _currentUserId!,
        adminName: userName,
        profileImage: profileImage,
      );

      // Add group to local state
      _groups.add(group);
      _userGroups.add(group);

      // Note: Initial members can be added later through admin controls
      // (invite system, member management, etc.)

      return group;
    } catch (e) {
      Logger.error('Error creating group: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Join group and refresh caches
  Future<bool> joinGroup(String groupId) async {
    if (_currentUserId == null) return false;
    try {
      await _groupChatService.joinGroup(
        groupId: groupId,
        userId: _currentUserId!,
        username: await _getCurrentUserName(),
      );
      // Refresh lists
      await loadUserGroups();
      return true;
    } catch (e) {
      Logger.error('Error joining group: $e');
      return false;
    }
  }

  // Helper methods
  Future<String> _getCurrentUserName() async {
    try {
      if (_currentUserId == null) return 'Unknown User';

      final userDoc = await _groupChatService.firestore
          .collection('users')
          .doc(_currentUserId!)
          .get();
      if (userDoc.exists) {
        final userData = userDoc.data();
        return userData?['displayName'] ?? userData?['email'] ?? 'Unknown User';
      }
      return 'Unknown User';
    } catch (e) {
      return 'Unknown User';
    }
  }

  Future<String?> _getCurrentUserProfileImage() async {
    try {
      if (_currentUserId == null) return null;

      final userDoc = await _groupChatService.firestore
          .collection('users')
          .doc(_currentUserId!)
          .get();
      if (userDoc.exists) {
        final userData = userDoc.data();
        return userData?['profileImage'] ?? userData?['photoURL'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  List<String> _extractMentions(String content) {
    final mentionRegex = RegExp(r'@(\w+)');
    final matches = mentionRegex.allMatches(content);
    return matches.map((match) => match.group(1)!).toList();
  }

  Future<void> _updateGroupLastMessage(
      String groupId, String message, DateTime timestamp) async {
    try {
      await _groupChatService.firestore
          .collection('groups')
          .doc(groupId)
          .update({
        'lastMessage': message,
        'lastMessageTime': Timestamp.fromDate(timestamp),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      Logger.error('Error updating group last message: $e');
    }
  }

  void _addMessageToGroup(String groupId, GroupMessage message) {
    _messages.insert(0, message);
    notifyListeners();
  }

  Future<Duration> _getAudioDuration(File audioFile) async {
    try {
      // This is a simplified implementation
      // In a real app, you would use a proper audio library
      return const Duration(seconds: 30); // Default duration
    } catch (e) {
      return Duration.zero;
    }
  }

  MessageType _getMessageTypeFromFile(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return MessageType.image;
      case 'mp4':
      case 'avi':
      case 'mov':
        return MessageType.video;
      case 'mp3':
      case 'wav':
      case 'm4a':
        return MessageType.voice;
      case 'pdf':
      case 'doc':
      case 'docx':
      case 'txt':
        return MessageType.file;
      default:
        return MessageType.file;
    }
  }

  /// Dispose of all resources
  ///
  /// IMPORTANT: This method MUST be called when the provider is no longer
  /// needed to prevent memory leaks from active stream subscriptions.
  @override
  void dispose() {
    Logger.debug('📨 GroupChatProvider: Disposing resources');

    // Cancel message subscription synchronously before dispose
    _messageSubscription?.cancel();
    _messageSubscription = null;

    super.dispose();
  }
}

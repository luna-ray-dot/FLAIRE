# 🎯 ADVANCED FEATURES - IMPLEMENTATION ROADMAP
## Step-by-Step Guide to Build Maximum Power Features

---

## 📅 IMPLEMENTATION TIMELINE

### **Phase 1: Foundation (Week 1-2)**
✅ Enhanced group system with admin controls
✅ Advanced notification system  
✅ Complete sound system
✅ Multi-language support

### **Phase 2: Rich Features (Week 3-4)**
✅ Advanced flashcard system
✅ Analytics dashboard
✅ Gamification & achievements
✅ Privacy controls

### **Phase 3: Polish (Week 5-6)**
✅ Performance optimization
✅ UI/UX refinements
✅ Testing & bug fixes
✅ Documentation

---

## 🚀 WEEK 1: ADVANCED STUDY GROUPS

### **Day 1-2: Group Infrastructure**

#### 1. **Update Group Model**
```dart
// lib/models/advanced_study_group.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class AdvancedStudyGroup {
  final String id;
  final String name;
  final String description;
  final String creatorId;
  final DateTime createdAt;
  
  // Members & roles
  final List<GroupMember> members;
  final List<String> adminIds;
  final List<String> moderatorIds;
  
  // Settings
  final GroupSettings settings;
  
  // Channels
  final List<GroupChannel> channels;
  
  // Media
  final GroupMediaGallery mediaGallery;
  
  // Features
  final List<GroupPoll> activePolls;
  final List<GroupEvent> upcomingEvents;
  
  AdvancedStudyGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.creatorId,
    required this.createdAt,
    required this.members,
    this.adminIds = const [],
    this.moderatorIds = const [],
    required this.settings,
    this.channels = const [],
    required this.mediaGallery,
    this.activePolls = const [],
    this.upcomingEvents = const [],
  });
  
  factory AdvancedStudyGroup.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return AdvancedStudyGroup(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      creatorId: data['creatorId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      members: (data['members'] as List? ?? [])
          .map((m) => GroupMember.fromMap(m))
          .toList(),
      adminIds: List<String>.from(data['adminIds'] ?? []),
      moderatorIds: List<String>.from(data['moderatorIds'] ?? []),
      settings: GroupSettings.fromMap(data['settings'] ?? {}),
      channels: (data['channels'] as List? ?? [])
          .map((c) => GroupChannel.fromMap(c))
          .toList(),
      mediaGallery: GroupMediaGallery.fromMap(data['mediaGallery'] ?? {}),
      activePolls: (data['activePolls'] as List? ?? [])
          .map((p) => GroupPoll.fromMap(p))
          .toList(),
      upcomingEvents: (data['upcomingEvents'] as List? ?? [])
          .map((e) => GroupEvent.fromMap(e))
          .toList(),
    );
  }
  
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'creatorId': creatorId,
      'createdAt': Timestamp.fromDate(createdAt),
      'members': members.map((m) => m.toMap()).toList(),
      'adminIds': adminIds,
      'moderatorIds': moderatorIds,
      'settings': settings.toMap(),
      'channels': channels.map((c) => c.toMap()).toList(),
      'mediaGallery': mediaGallery.toMap(),
      'activePolls': activePolls.map((p) => p.toMap()).toList(),
      'upcomingEvents': upcomingEvents.map((e) => e.toMap()).toList(),
    };
  }
  
  // Permission checks
  bool isAdmin(String userId) =>
      creatorId == userId || adminIds.contains(userId);
  
  bool isModerator(String userId) =>
      isAdmin(userId) || moderatorIds.contains(userId);
  
  bool hasPermission(String userId, String permission) {
    final member = members.firstWhere(
      (m) => m.userId == userId,
      orElse: () => throw Exception('User not in group'),
    );
    
    return member.permissions.hasPermission(permission);
  }
}

class GroupMember {
  final String userId;
  final String displayName;
  final String? customNickname;
  final MemberRole role;
  final DateTime joinedAt;
  final GroupPermissions permissions;
  final DateTime lastSeen;
  final bool isMuted;
  
  GroupMember({
    required this.userId,
    required this.displayName,
    this.customNickname,
    required this.role,
    required this.joinedAt,
    required this.permissions,
    required this.lastSeen,
    this.isMuted = false,
  });
  
  factory GroupMember.fromMap(Map<String, dynamic> map) {
    return GroupMember(
      userId: map['userId'],
      displayName: map['displayName'],
      customNickname: map['customNickname'],
      role: MemberRole.values.byName(map['role']),
      joinedAt: (map['joinedAt'] as Timestamp).toDate(),
      permissions: GroupPermissions.fromMap(map['permissions']),
      lastSeen: (map['lastSeen'] as Timestamp).toDate(),
      isMuted: map['isMuted'] ?? false,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'displayName': displayName,
      'customNickname': customNickname,
      'role': role.name,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'permissions': permissions.toMap(),
      'lastSeen': Timestamp.fromDate(lastSeen),
      'isMuted': isMuted,
    };
  }
}

enum MemberRole {
  creator,
  admin,
  moderator,
  contributor,
  member,
  restricted,
}

class GroupPermissions {
  final bool canSendMessages;
  final bool canSendMedia;
  final bool canSendPolls;
  final bool canDeleteOwnMessages;
  final bool canUploadDocuments;
  final bool canInviteMembers;
  final bool canRemoveMembers;
  final bool canEditGroupInfo;
  final bool canCreateChannels;
  final bool canPinMessages;
  
  GroupPermissions({
    this.canSendMessages = true,
    this.canSendMedia = true,
    this.canSendPolls = false,
    this.canDeleteOwnMessages = true,
    this.canUploadDocuments = true,
    this.canInviteMembers = false,
    this.canRemoveMembers = false,
    this.canEditGroupInfo = false,
    this.canCreateChannels = false,
    this.canPinMessages = false,
  });
  
  factory GroupPermissions.fromMap(Map<String, dynamic> map) {
    return GroupPermissions(
      canSendMessages: map['canSendMessages'] ?? true,
      canSendMedia: map['canSendMedia'] ?? true,
      canSendPolls: map['canSendPolls'] ?? false,
      canDeleteOwnMessages: map['canDeleteOwnMessages'] ?? true,
      canUploadDocuments: map['canUploadDocuments'] ?? true,
      canInviteMembers: map['canInviteMembers'] ?? false,
      canRemoveMembers: map['canRemoveMembers'] ?? false,
      canEditGroupInfo: map['canEditGroupInfo'] ?? false,
      canCreateChannels: map['canCreateChannels'] ?? false,
      canPinMessages: map['canPinMessages'] ?? false,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'canSendMessages': canSendMessages,
      'canSendMedia': canSendMedia,
      'canSendPolls': canSendPolls,
      'canDeleteOwnMessages': canDeleteOwnMessages,
      'canUploadDocuments': canUploadDocuments,
      'canInviteMembers': canInviteMembers,
      'canRemoveMembers': canRemoveMembers,
      'canEditGroupInfo': canEditGroupInfo,
      'canCreateChannels': canCreateChannels,
      'canPinMessages': canPinMessages,
    };
  }
  
  bool hasPermission(String permission) {
    switch (permission) {
      case 'send_messages': return canSendMessages;
      case 'send_media': return canSendMedia;
      case 'send_polls': return canSendPolls;
      case 'delete_own': return canDeleteOwnMessages;
      case 'upload_docs': return canUploadDocuments;
      case 'invite': return canInviteMembers;
      case 'remove': return canRemoveMembers;
      case 'edit_info': return canEditGroupInfo;
      case 'create_channels': return canCreateChannels;
      case 'pin_messages': return canPinMessages;
      default: return false;
    }
  }
  
  static GroupPermissions forRole(MemberRole role) {
    switch (role) {
      case MemberRole.creator:
      case MemberRole.admin:
        return GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: true,
          canDeleteOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: true,
          canRemoveMembers: true,
          canEditGroupInfo: true,
          canCreateChannels: true,
          canPinMessages: true,
        );
      
      case MemberRole.moderator:
        return GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: true,
          canDeleteOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: true,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: false,
          canPinMessages: true,
        );
      
      case MemberRole.contributor:
        return GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: true,
          canDeleteOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: false,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: true,
          canPinMessages: false,
        );
      
      case MemberRole.member:
        return GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: false,
          canDeleteOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: false,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: false,
          canPinMessages: false,
        );
      
      case MemberRole.restricted:
        return GroupPermissions(
          canSendMessages: false,
          canSendMedia: false,
          canSendPolls: false,
          canDeleteOwnMessages: false,
          canUploadDocuments: false,
          canInviteMembers: false,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: false,
          canPinMessages: false,
        );
    }
  }
}
```

#### 2. **Group Provider with Admin Controls**
```dart
// lib/providers/advanced_group_provider.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdvancedGroupProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  AdvancedStudyGroup? _currentGroup;
  AdvancedStudyGroup? get currentGroup => _currentGroup;
  
  // Admin actions
  Future<void> promoteToAdmin(String groupId, String userId) async {
    final group = await _getGroup(groupId);
    
    // Check permission
    if (!group.isAdmin(_currentUserId)) {
      throw Exception('No permission');
    }
    
    await _firestore.collection('study_groups').doc(groupId).update({
      'adminIds': FieldValue.arrayUnion([userId]),
    });
    
    // Update member role
    await _updateMemberRole(groupId, userId, MemberRole.admin);
    
    // Send notification
    await _sendNotification(
      userId: userId,
      title: 'Role Updated',
      body: 'You are now an admin in ${group.name}',
      type: NotificationType.groupRoleChanged,
    );
    
    notifyListeners();
  }
  
  Future<void> removeMember(String groupId, String userId, {String? reason}) async {
    final group = await _getGroup(groupId);
    
    // Check permission
    if (!group.hasPermission(_currentUserId, 'remove')) {
      throw Exception('No permission to remove members');
    }
    
    // Can't remove creator
    if (userId == group.creatorId) {
      throw Exception('Cannot remove group creator');
    }
    
    // Remove from group
    await _firestore.collection('study_groups').doc(groupId).update({
      'members': FieldValue.arrayRemove([
        group.members.firstWhere((m) => m.userId == userId).toMap()
      ]),
    });
    
    // Log action
    await _firestore.collection('group_logs').add({
      'groupId': groupId,
      'action': 'member_removed',
      'performedBy': _currentUserId,
      'targetUser': userId,
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
    });
    
    // Notify removed user
    await _sendNotification(
      userId: userId,
      title: 'Removed from Group',
      body: 'You were removed from ${group.name}${reason != null ? ": $reason" : ""}',
      type: NotificationType.groupMemberLeft,
    );
    
    notifyListeners();
  }
  
  Future<void> muteUser(String groupId, String userId, Duration duration) async {
    final group = await _getGroup(groupId);
    
    if (!group.isModerator(_currentUserId)) {
      throw Exception('No permission');
    }
    
    await _firestore.collection('study_groups').doc(groupId).update({
      'mutedUsers.$userId': Timestamp.fromDate(
        DateTime.now().add(duration)
      ),
    });
    
    notifyListeners();
  }
  
  Future<void> deleteMessage(String groupId, String messageId) async {
    final group = await _getGroup(groupId);
    
    if (!group.isModerator(_currentUserId)) {
      throw Exception('No permission');
    }
    
    await _firestore
        .collection('study_groups')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .update({
      'deleted': true,
      'deletedBy': _currentUserId,
      'deletedAt': FieldValue.serverTimestamp(),
    });
    
    notifyListeners();
  }
  
  Future<void> pinMessage(String groupId, String messageId) async {
    final group = await _getGroup(groupId);
    
    if (!group.hasPermission(_currentUserId, 'pin_messages')) {
      throw Exception('No permission');
    }
    
    await _firestore.collection('study_groups').doc(groupId).update({
      'pinnedMessages': FieldValue.arrayUnion([messageId]),
    });
    
    notifyListeners();
  }
  
  Future<void> createChannel(String groupId, String name, String topic) async {
    final group = await _getGroup(groupId);
    
    if (!group.hasPermission(_currentUserId, 'create_channels')) {
      throw Exception('No permission');
    }
    
    final channel = GroupChannel(
      id: _firestore.collection('channels').doc().id,
      name: name,
      description: topic,
      type: ChannelType.text,
      createdBy: _currentUserId,
      createdAt: DateTime.now(),
    );
    
    await _firestore.collection('study_groups').doc(groupId).update({
      'channels': FieldValue.arrayUnion([channel.toMap()]),
    });
    
    notifyListeners();
  }
  
  Future<void> enableSlowMode(String groupId, String channelId, Duration cooldown) async {
    final group = await _getGroup(groupId);
    
    if (!group.isAdmin(_currentUserId)) {
      throw Exception('Admin only');
    }
    
    await _firestore
        .collection('study_groups')
        .doc(groupId)
        .update({
      'channels': group.channels.map((c) {
        if (c.id == channelId) {
          return c.copyWith(
            slowMode: true,
            slowModeCooldown: cooldown,
          ).toMap();
        }
        return c.toMap();
      }).toList(),
    });
    
    notifyListeners();
  }
  
  // Helper methods
  Future<AdvancedStudyGroup> _getGroup(String groupId) async {
    final doc = await _firestore.collection('study_groups').doc(groupId).get();
    return AdvancedStudyGroup.fromFirestore(doc);
  }
  
  Future<void> _updateMemberRole(String groupId, String userId, MemberRole role) async {
    final group = await _getGroup(groupId);
    final members = group.members.map((m) {
      if (m.userId == userId) {
        return m.copyWith(
          role: role,
          permissions: GroupPermissions.forRole(role),
        );
      }
      return m;
    }).toList();
    
    await _firestore.collection('study_groups').doc(groupId).update({
      'members': members.map((m) => m.toMap()).toList(),
    });
  }
  
  String get _currentUserId => 'current_user_id'; // Get from AuthProvider
}
```

### **Day 3-4: Rich Messaging**

#### Group Message Widget
```dart
// lib/widgets/groups/group_message_widget.dart
import 'package:flutter/material.dart';
import 'dart:ui';

class GroupMessageWidget extends StatelessWidget {
  final GroupMessage message;
  final bool isMe;
  final VoidCallback? onReply;
  final VoidCallback? onReact;
  final VoidCallback? onDelete;
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) _buildAvatar(),
          SizedBox(width: 8),
          Flexible(
            child: GestureDetector(
              onLongPress: () => _showMessageOptions(context),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: isMe
                      ? AppTheme.primaryGradient
                      : LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.05),
                            Colors.white.withValues(alpha: 0.02),
                          ],
                        ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Reply preview
                      if (message.replyToMessageId != null)
                        _buildReplyPreview(message.replyToMessage!),
                      
                      // Sender name (if not me)
                      if (!isMe) ...[
                        Text(
                          message.senderName,
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(height: 4),
                      ],
                      
                      // Message content
                      _buildContent(),
                      
                      // Reactions
                      if (message.reactions.isNotEmpty)
                        _buildReactions(),
                      
                      // Timestamp & status
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(message.timestamp),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 10,
                            ),
                          ),
                          if (message.isEdited) ...[
                            SizedBox(width: 4),
                            Text(
                              '(edited)',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 10,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          if (isMe) ...[
                            SizedBox(width: 4),
                            Icon(
                              _getReadIcon(),
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ).animate()
              .fadeIn(duration: 200.ms)
              .slideY(begin: 0.1, end: 0),
          ),
        ],
      ),
    );
  }
  
  Widget _buildContent() {
    switch (message.type) {
      case MessageType.text:
        return SelectableText(
          message.content,
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
        );
      
      case MessageType.image:
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            message.media.first.url,
            fit: BoxFit.cover,
          ),
        );
      
      case MessageType.code:
        return Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectableText(
            message.code!.code,
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'monospace',
              fontSize: 12,
            ),
          ),
        );
      
      case MessageType.poll:
        return _buildPollPreview(message.poll!);
      
      default:
        return Text(message.content);
    }
  }
  
  Widget _buildReactions() {
    return Wrap(
      spacing: 4,
      children: message.reactions.map((reaction) {
        return Container(
          margin: EdgeInsets.only(top: 4),
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(reaction.emoji, style: TextStyle(fontSize: 14)),
              SizedBox(width: 4),
              Text(
                '${reaction.count}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
  
  void _showMessageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildOption(Icons.reply, 'Reply', onReply),
              _buildOption(Icons.add_reaction, 'React', onReact),
              if (isMe)
                _buildOption(Icons.delete, 'Delete', onDelete, isDestructive: true),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## 🔔 WEEK 2: NOTIFICATION & SOUND SYSTEMS

### **Notification Service**
```dart
// lib/services/advanced_notification_service.dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AdvancedNotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  
  // Initialize
  static Future<void> initialize() async {
    // Request permissions
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: true,
    );
    
    // Initialize local notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    
    await _localNotifications.initialize(
      InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
    
    // Listen to FCM messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
  }
  
  // Smart notification delivery
  static Future<void> sendNotification({
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    NotificationPriority priority = NotificationPriority.normal,
  }) async {
    // Check user preferences
    final prefs = await getNotificationPreferences();
    
    if (!prefs.isEnabled(type)) return;
    
    // Check quiet hours
    if (prefs.isQuietHours && priority != NotificationPriority.critical) {
      await scheduleForLater(title, body, type, data);
      return;
    }
    
    // Check context (is user in app?)
    if (await isUserInRelatedScreen(type)) {
      return; // Don't notify if already looking at it
    }
    
    // Send notification
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _getChannelId(type),
          _getChannelName(type),
          channelDescription: _getChannelDescription(type),
          importance: _getImportance(priority),
          priority: _getPriority(priority),
          sound: RawResourceAndroidNotificationSound(_getSound(type)),
          enableVibration: prefs.vibrationEnabled,
          playSound: prefs.soundEnabled,
        ),
        iOS: DarwinNotificationDetails(
          sound: '${_getSound(type)}.aiff',
          presentAlert: true,
          presentBadge: true,
          presentSound: prefs.soundEnabled,
        ),
      ),
      payload: jsonEncode(data ?? {}),
    );
    
    // Play custom sound
    if (prefs.soundEnabled) {
      await SoundManager.instance.playSound(_getSoundEvent(type));
    }
    
    // Haptic feedback
    if (prefs.vibrationEnabled) {
      await HapticFeedback.mediumImpact();
    }
  }
  
  // Batch similar notifications
  static Future<void> batchNotifications(List<PendingNotification> notifications) async {
    if (notifications.length == 1) {
      await sendNotification(
        title: notifications.first.title,
        body: notifications.first.body,
        type: notifications.first.type,
        data: notifications.first.data,
      );
      return;
    }
    
    // Group by type
    final grouped = <NotificationType, List<PendingNotification>>{};
    for (var notif in notifications) {
      grouped.putIfAbsent(notif.type, () => []).add(notif);
    }
    
    // Send batched notifications
    for (var entry in grouped.entries) {
      final type = entry.key;
      final items = entry.value;
      
      await sendNotification(
        title: _getBatchTitle(type, items.length),
        body: _getBatchBody(type, items),
        type: type,
        data: {'batch': true, 'count': items.length},
      );
    }
  }
}
```

### **Sound System**
```dart
// lib/services/sound_manager.dart
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class SoundManager {
  static final SoundManager instance = SoundManager._();
  SoundManager._();
  
  final AudioPlayer _player = AudioPlayer();
  final AudioCache _cache = AudioCache();
  
  SoundPreferences _prefs = SoundPreferences();
  
  // Sound library
  final Map<SoundEvent, String> _sounds = {
    SoundEvent.messageSent: 'sounds/message_sent.mp3',
    SoundEvent.messageReceived: 'sounds/message_received.mp3',
    SoundEvent.notificationHigh: 'sounds/notification_high.mp3',
    SoundEvent.flashcardCorrect: 'sounds/correct.mp3',
    SoundEvent.flashcardWrong: 'sounds/wrong.mp3',
    SoundEvent.achievementUnlocked: 'sounds/achievement.mp3',
    SoundEvent.levelUp: 'sounds/levelup.mp3',
    SoundEvent.buttonPress: 'sounds/click.mp3',
  };
  
  Future<void> playSound(SoundEvent event, {double? volume}) async {
    if (!_prefs.soundEnabled) return;
    
    final soundFile = _sounds[event];
    if (soundFile == null) return;
    
    final finalVolume = (volume ?? 1.0) * _prefs.masterVolume;
    
    await _player.play(
      AssetSource(soundFile),
      volume: finalVolume,
    );
  }
  
  Future<void> playSoundWithHaptic(SoundEvent event) async {
    await playSound(event);
    
    if (_prefs.enableHaptics) {
      await HapticFeedback.mediumImpact();
    }
  }
}
```

---

**Want me to continue with Week 3-6 implementation details?** 🚀

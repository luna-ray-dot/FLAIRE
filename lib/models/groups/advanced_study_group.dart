import 'package:cloud_firestore/cloud_firestore.dart';
import 'group_member.dart';
import 'group_channel.dart';

class AdvancedStudyGroup {
  final String id;
  final String name;
  final String description;
  final String? avatar;
  final String creatorId;
  final DateTime createdAt;
  final List<GroupMember> members;
  final List<String> adminIds;
  final List<String> moderatorIds;
  final GroupSettings settings;
  final List<GroupChannel> channels;
  final List<String> pinnedMessageIds;
  final GroupAnalytics analytics;
  final Map<String, DateTime> mutedUsers;
  final DateTime? lastActivity;
  final int totalMessages;
  final bool isActive;

  AdvancedStudyGroup({
    required this.id,
    required this.name,
    required this.description,
    this.avatar,
    required this.creatorId,
    required this.createdAt,
    required this.members,
    this.adminIds = const [],
    this.moderatorIds = const [],
    required this.settings,
    this.channels = const [],
    this.pinnedMessageIds = const [],
    required this.analytics,
    this.mutedUsers = const {},
    this.lastActivity,
    this.totalMessages = 0,
    this.isActive = true,
  });

  factory AdvancedStudyGroup.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return AdvancedStudyGroup(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      avatar: data['avatar'] as String?,
      creatorId: data['creatorId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      members: (data['members'] as List? ?? [])
          .map((m) => GroupMember.fromMap(m as Map<String, dynamic>))
          .toList(),
      adminIds: List<String>.from(data['adminIds'] ?? []),
      moderatorIds: List<String>.from(data['moderatorIds'] ?? []),
      settings: GroupSettings.fromMap(
        data['settings'] as Map<String, dynamic>? ?? {},
      ),
      channels: (data['channels'] as List? ?? [])
          .map((c) => GroupChannel.fromMap(c as Map<String, dynamic>))
          .toList(),
      pinnedMessageIds: List<String>.from(data['pinnedMessageIds'] ?? []),
      analytics: GroupAnalytics.fromMap(
        data['analytics'] as Map<String, dynamic>? ?? {},
      ),
      mutedUsers: Map<String, DateTime>.from(
        (data['mutedUsers'] as Map? ?? {}).map(
          (key, value) => MapEntry(
            key as String,
            (value as Timestamp).toDate(),
          ),
        ),
      ),
      lastActivity: data['lastActivity'] != null
          ? (data['lastActivity'] as Timestamp).toDate()
          : null,
      totalMessages: data['totalMessages'] as int? ?? 0,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'avatar': avatar,
      'creatorId': creatorId,
      'createdAt': Timestamp.fromDate(createdAt),
      'members': members.map((m) => m.toMap()).toList(),
      'adminIds': adminIds,
      'moderatorIds': moderatorIds,
      'settings': settings.toMap(),
      'channels': channels.map((c) => c.toMap()).toList(),
      'pinnedMessageIds': pinnedMessageIds,
      'analytics': analytics.toMap(),
      'mutedUsers': mutedUsers.map(
        (key, value) => MapEntry(key, Timestamp.fromDate(value)),
      ),
      'lastActivity':
          lastActivity != null ? Timestamp.fromDate(lastActivity!) : null,
      'totalMessages': totalMessages,
      'isActive': isActive,
    };
  }

  // Permission checks
  bool isCreator(String userId) => creatorId == userId;

  bool isAdmin(String userId) =>
      creatorId == userId || adminIds.contains(userId);

  bool isModerator(String userId) =>
      isAdmin(userId) || moderatorIds.contains(userId);

  bool hasPermission(String userId, String permission) {
    try {
      final member = members.firstWhere((m) => m.userId == userId);
      return member.permissions.hasPermission(permission);
    } catch (e) {
      return false;
    }
  }

  GroupMember? getMember(String userId) {
    try {
      return members.firstWhere((m) => m.userId == userId);
    } catch (e) {
      return null;
    }
  }

  bool isUserMuted(String userId) {
    if (!mutedUsers.containsKey(userId)) return false;
    final muteUntil = mutedUsers[userId]!;
    return DateTime.now().isBefore(muteUntil);
  }

  int get memberCount => members.length;

  List<GroupMember> get onlineMembers {
    final now = DateTime.now();
    return members
        .where((m) => now.difference(m.lastSeen).inMinutes < 5)
        .toList();
  }

  GroupChannel? getChannel(String channelId) {
    try {
      return channels.firstWhere((c) => c.id == channelId);
    } catch (e) {
      return null;
    }
  }

  GroupChannel? get defaultChannel {
    try {
      return channels.firstWhere((c) => c.type == ChannelType.text);
    } catch (e) {
      return channels.isNotEmpty ? channels.first : null;
    }
  }
}

class GroupSettings {
  final bool allowMemberInvites;
  final bool requireApprovalToJoin;
  final bool allowFileSharing;
  final bool allowPolls;
  final bool allowEvents;
  final bool showMemberList;
  final bool allowReactions;
  final bool allowReplies;
  final bool allowEditing;
  final bool allowDeletion;
  final int maxFileSize; // in MB
  final List<String> allowedFileTypes;
  final bool enableAutoModeration;
  final List<String> bannedWords;

  GroupSettings({
    this.allowMemberInvites = true,
    this.requireApprovalToJoin = false,
    this.allowFileSharing = true,
    this.allowPolls = true,
    this.allowEvents = true,
    this.showMemberList = true,
    this.allowReactions = true,
    this.allowReplies = true,
    this.allowEditing = true,
    this.allowDeletion = true,
    this.maxFileSize = 50,
    this.allowedFileTypes = const [
      'pdf',
      'doc',
      'docx',
      'ppt',
      'pptx',
      'jpg',
      'png'
    ],
    this.enableAutoModeration = false,
    this.bannedWords = const [],
  });

  factory GroupSettings.fromMap(Map<String, dynamic> map) {
    return GroupSettings(
      allowMemberInvites: map['allowMemberInvites'] as bool? ?? true,
      requireApprovalToJoin: map['requireApprovalToJoin'] as bool? ?? false,
      allowFileSharing: map['allowFileSharing'] as bool? ?? true,
      allowPolls: map['allowPolls'] as bool? ?? true,
      allowEvents: map['allowEvents'] as bool? ?? true,
      showMemberList: map['showMemberList'] as bool? ?? true,
      allowReactions: map['allowReactions'] as bool? ?? true,
      allowReplies: map['allowReplies'] as bool? ?? true,
      allowEditing: map['allowEditing'] as bool? ?? true,
      allowDeletion: map['allowDeletion'] as bool? ?? true,
      maxFileSize: map['maxFileSize'] as int? ?? 50,
      allowedFileTypes: List<String>.from(
        map['allowedFileTypes'] ??
            ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'jpg', 'png'],
      ),
      enableAutoModeration: map['enableAutoModeration'] as bool? ?? false,
      bannedWords: List<String>.from(map['bannedWords'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'allowMemberInvites': allowMemberInvites,
      'requireApprovalToJoin': requireApprovalToJoin,
      'allowFileSharing': allowFileSharing,
      'allowPolls': allowPolls,
      'allowEvents': allowEvents,
      'showMemberList': showMemberList,
      'allowReactions': allowReactions,
      'allowReplies': allowReplies,
      'allowEditing': allowEditing,
      'allowDeletion': allowDeletion,
      'maxFileSize': maxFileSize,
      'allowedFileTypes': allowedFileTypes,
      'enableAutoModeration': enableAutoModeration,
      'bannedWords': bannedWords,
    };
  }
}

class GroupAnalytics {
  final int totalMessages;
  final int totalMembers;
  final int activeMembers; // active in last 7 days
  final Map<String, int> messagesPerDay;
  final Map<String, int> messagesPerMember;
  final Map<String, int> reactionsPerMember;
  final DateTime? mostActiveTime;
  final String? mostActiveMember;

  GroupAnalytics({
    this.totalMessages = 0,
    this.totalMembers = 0,
    this.activeMembers = 0,
    this.messagesPerDay = const {},
    this.messagesPerMember = const {},
    this.reactionsPerMember = const {},
    this.mostActiveTime,
    this.mostActiveMember,
  });

  factory GroupAnalytics.fromMap(Map<String, dynamic> map) {
    return GroupAnalytics(
      totalMessages: map['totalMessages'] as int? ?? 0,
      totalMembers: map['totalMembers'] as int? ?? 0,
      activeMembers: map['activeMembers'] as int? ?? 0,
      messagesPerDay: Map<String, int>.from(map['messagesPerDay'] ?? {}),
      messagesPerMember: Map<String, int>.from(map['messagesPerMember'] ?? {}),
      reactionsPerMember:
          Map<String, int>.from(map['reactionsPerMember'] ?? {}),
      mostActiveTime: map['mostActiveTime'] != null
          ? (map['mostActiveTime'] as Timestamp).toDate()
          : null,
      mostActiveMember: map['mostActiveMember'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalMessages': totalMessages,
      'totalMembers': totalMembers,
      'activeMembers': activeMembers,
      'messagesPerDay': messagesPerDay,
      'messagesPerMember': messagesPerMember,
      'reactionsPerMember': reactionsPerMember,
      'mostActiveTime':
          mostActiveTime != null ? Timestamp.fromDate(mostActiveTime!) : null,
      'mostActiveMember': mostActiveMember,
    };
  }

  double get averageMessagesPerDay {
    if (messagesPerDay.isEmpty) return 0;
    final total = messagesPerDay.values.reduce((a, b) => a + b);
    return total / messagesPerDay.length;
  }

  double get engagementRate {
    if (totalMembers == 0) return 0;
    return (activeMembers / totalMembers) * 100;
  }
}

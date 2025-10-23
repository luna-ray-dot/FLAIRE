import 'package:cloud_firestore/cloud_firestore.dart';
import 'group_member.dart';

enum ChannelType {
  text,
  announcement,
  studySession,
  resources,
  questions,
  polls,
  media,
}

class GroupChannel {
  final String id;
  final String name;
  final String description;
  final ChannelType type;
  final String createdBy;
  final DateTime createdAt;
  final bool isPrivate;
  final List<String> allowedMemberIds;
  final bool slowMode;
  final Duration? slowModeCooldown;
  final Map<String, DateTime> lastMessagePerUser;
  final String? lastMessageId;
  final DateTime? lastMessageTime;
  final int unreadCount;

  GroupChannel({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.createdBy,
    required this.createdAt,
    this.isPrivate = false,
    this.allowedMemberIds = const [],
    this.slowMode = false,
    this.slowModeCooldown,
    this.lastMessagePerUser = const {},
    this.lastMessageId,
    this.lastMessageTime,
    this.unreadCount = 0,
  });

  factory GroupChannel.fromMap(Map<String, dynamic> map) {
    return GroupChannel(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      type: ChannelType.values.byName(map['type'] as String),
      createdBy: map['createdBy'] as String,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      isPrivate: map['isPrivate'] as bool? ?? false,
      allowedMemberIds: List<String>.from(map['allowedMemberIds'] ?? []),
      slowMode: map['slowMode'] as bool? ?? false,
      slowModeCooldown: map['slowModeCooldown'] != null
          ? Duration(seconds: map['slowModeCooldown'] as int)
          : null,
      lastMessagePerUser: Map<String, DateTime>.from(
        (map['lastMessagePerUser'] as Map? ?? {}).map(
          (key, value) => MapEntry(
            key as String,
            (value as Timestamp).toDate(),
          ),
        ),
      ),
      lastMessageId: map['lastMessageId'] as String?,
      lastMessageTime: map['lastMessageTime'] != null
          ? (map['lastMessageTime'] as Timestamp).toDate()
          : null,
      unreadCount: map['unreadCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.name,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'isPrivate': isPrivate,
      'allowedMemberIds': allowedMemberIds,
      'slowMode': slowMode,
      'slowModeCooldown': slowModeCooldown?.inSeconds,
      'lastMessagePerUser': lastMessagePerUser.map(
        (key, value) => MapEntry(key, Timestamp.fromDate(value)),
      ),
      'lastMessageId': lastMessageId,
      'lastMessageTime':
          lastMessageTime != null ? Timestamp.fromDate(lastMessageTime!) : null,
      'unreadCount': unreadCount,
    };
  }

  GroupChannel copyWith({
    String? name,
    String? description,
    bool? isPrivate,
    List<String>? allowedMemberIds,
    bool? slowMode,
    Duration? slowModeCooldown,
    Map<String, DateTime>? lastMessagePerUser,
    String? lastMessageId,
    DateTime? lastMessageTime,
    int? unreadCount,
  }) {
    return GroupChannel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type,
      createdBy: createdBy,
      createdAt: createdAt,
      isPrivate: isPrivate ?? this.isPrivate,
      allowedMemberIds: allowedMemberIds ?? this.allowedMemberIds,
      slowMode: slowMode ?? this.slowMode,
      slowModeCooldown: slowModeCooldown ?? this.slowModeCooldown,
      lastMessagePerUser: lastMessagePerUser ?? this.lastMessagePerUser,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }

  bool canUserSendMessage(String userId) {
    if (!slowMode) return true;
    if (slowModeCooldown == null) return true;

    final lastMessage = lastMessagePerUser[userId];
    if (lastMessage == null) return true;

    final elapsed = DateTime.now().difference(lastMessage);
    return elapsed >= slowModeCooldown!;
  }

  Duration? getRemainingCooldown(String userId) {
    if (!slowMode || slowModeCooldown == null) return null;

    final lastMessage = lastMessagePerUser[userId];
    if (lastMessage == null) return null;

    final elapsed = DateTime.now().difference(lastMessage);
    if (elapsed >= slowModeCooldown!) return null;

    return slowModeCooldown! - elapsed;
  }

  bool hasAccess(String userId, MemberRole role) {
    if (!isPrivate) return true;
    if (role == MemberRole.creator || role == MemberRole.admin) return true;
    return allowedMemberIds.contains(userId);
  }
}

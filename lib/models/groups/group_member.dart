import 'package:cloud_firestore/cloud_firestore.dart';

enum MemberRole {
  creator,
  admin,
  moderator,
  contributor,
  member,
  restricted,
}

class GroupMember {
  final String userId;
  final String displayName;
  final String? avatar;
  final String? customNickname;
  final MemberRole role;
  final DateTime joinedAt;
  final GroupPermissions permissions;
  final DateTime lastSeen;
  final bool isMuted;
  final DateTime? mutedUntil;
  final bool isVerifiedCreator;

  GroupMember({
    required this.userId,
    required this.displayName,
    this.avatar,
    this.customNickname,
    required this.role,
    required this.joinedAt,
    required this.permissions,
    required this.lastSeen,
    this.isMuted = false,
    this.mutedUntil,
    this.isVerifiedCreator = false,
  });

  factory GroupMember.fromMap(Map<String, dynamic> map) {
    return GroupMember(
      userId: map['userId'] as String,
      displayName: map['displayName'] as String,
      avatar: map['avatar'] as String?,
      customNickname: map['customNickname'] as String?,
      role: MemberRole.values.byName(map['role'] as String),
      joinedAt: (map['joinedAt'] as Timestamp).toDate(),
      permissions:
          GroupPermissions.fromMap(map['permissions'] as Map<String, dynamic>),
      lastSeen: (map['lastSeen'] as Timestamp).toDate(),
      isMuted: map['isMuted'] as bool? ?? false,
      mutedUntil: map['mutedUntil'] != null
          ? (map['mutedUntil'] as Timestamp).toDate()
          : null,
      isVerifiedCreator: map['isVerifiedCreator'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'displayName': displayName,
      'avatar': avatar,
      'customNickname': customNickname,
      'role': role.name,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'permissions': permissions.toMap(),
      'lastSeen': Timestamp.fromDate(lastSeen),
      'isMuted': isMuted,
      'mutedUntil': mutedUntil != null ? Timestamp.fromDate(mutedUntil!) : null,
      'isVerifiedCreator': isVerifiedCreator,
    };
  }

  GroupMember copyWith({
    String? userId,
    String? displayName,
    String? avatar,
    String? customNickname,
    MemberRole? role,
    DateTime? joinedAt,
    GroupPermissions? permissions,
    DateTime? lastSeen,
    bool? isMuted,
    DateTime? mutedUntil,
    bool? isVerifiedCreator,
  }) {
    return GroupMember(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      avatar: avatar ?? this.avatar,
      customNickname: customNickname ?? this.customNickname,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      permissions: permissions ?? this.permissions,
      lastSeen: lastSeen ?? this.lastSeen,
      isMuted: isMuted ?? this.isMuted,
      mutedUntil: mutedUntil ?? this.mutedUntil,
      isVerifiedCreator: isVerifiedCreator ?? this.isVerifiedCreator,
    );
  }

  String get displayNameOrNickname => customNickname ?? displayName;

  bool get isCurrentlyMuted {
    if (!isMuted) return false;
    if (mutedUntil == null) return true;
    return DateTime.now().isBefore(mutedUntil!);
  }
}

class GroupPermissions {
  final bool canSendMessages;
  final bool canSendMedia;
  final bool canSendPolls;
  final bool canDeleteOwnMessages;
  final bool canEditOwnMessages;
  final bool canUploadDocuments;
  final bool canInviteMembers;
  final bool canRemoveMembers;
  final bool canEditGroupInfo;
  final bool canCreateChannels;
  final bool canPinMessages;
  final bool canReactToMessages;
  final bool canReplyToMessages;
  final bool canMentionMembers;
  final bool canCreateEvents;

  const GroupPermissions({
    this.canSendMessages = true,
    this.canSendMedia = true,
    this.canSendPolls = false,
    this.canDeleteOwnMessages = true,
    this.canEditOwnMessages = true,
    this.canUploadDocuments = true,
    this.canInviteMembers = false,
    this.canRemoveMembers = false,
    this.canEditGroupInfo = false,
    this.canCreateChannels = false,
    this.canPinMessages = false,
    this.canReactToMessages = true,
    this.canReplyToMessages = true,
    this.canMentionMembers = true,
    this.canCreateEvents = false,
  });

  factory GroupPermissions.fromMap(Map<String, dynamic> map) {
    return GroupPermissions(
      canSendMessages: map['canSendMessages'] as bool? ?? true,
      canSendMedia: map['canSendMedia'] as bool? ?? true,
      canSendPolls: map['canSendPolls'] as bool? ?? false,
      canDeleteOwnMessages: map['canDeleteOwnMessages'] as bool? ?? true,
      canEditOwnMessages: map['canEditOwnMessages'] as bool? ?? true,
      canUploadDocuments: map['canUploadDocuments'] as bool? ?? true,
      canInviteMembers: map['canInviteMembers'] as bool? ?? false,
      canRemoveMembers: map['canRemoveMembers'] as bool? ?? false,
      canEditGroupInfo: map['canEditGroupInfo'] as bool? ?? false,
      canCreateChannels: map['canCreateChannels'] as bool? ?? false,
      canPinMessages: map['canPinMessages'] as bool? ?? false,
      canReactToMessages: map['canReactToMessages'] as bool? ?? true,
      canReplyToMessages: map['canReplyToMessages'] as bool? ?? true,
      canMentionMembers: map['canMentionMembers'] as bool? ?? true,
      canCreateEvents: map['canCreateEvents'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'canSendMessages': canSendMessages,
      'canSendMedia': canSendMedia,
      'canSendPolls': canSendPolls,
      'canDeleteOwnMessages': canDeleteOwnMessages,
      'canEditOwnMessages': canEditOwnMessages,
      'canUploadDocuments': canUploadDocuments,
      'canInviteMembers': canInviteMembers,
      'canRemoveMembers': canRemoveMembers,
      'canEditGroupInfo': canEditGroupInfo,
      'canCreateChannels': canCreateChannels,
      'canPinMessages': canPinMessages,
      'canReactToMessages': canReactToMessages,
      'canReplyToMessages': canReplyToMessages,
      'canMentionMembers': canMentionMembers,
      'canCreateEvents': canCreateEvents,
    };
  }

  bool hasPermission(String permission) {
    switch (permission) {
      case 'send_messages':
        return canSendMessages;
      case 'send_media':
        return canSendMedia;
      case 'send_polls':
        return canSendPolls;
      case 'delete_own':
        return canDeleteOwnMessages;
      case 'edit_own':
        return canEditOwnMessages;
      case 'upload_docs':
        return canUploadDocuments;
      case 'invite':
        return canInviteMembers;
      case 'remove':
        return canRemoveMembers;
      case 'edit_info':
        return canEditGroupInfo;
      case 'create_channels':
        return canCreateChannels;
      case 'pin_messages':
        return canPinMessages;
      case 'react':
        return canReactToMessages;
      case 'reply':
        return canReplyToMessages;
      case 'mention':
        return canMentionMembers;
      case 'create_events':
        return canCreateEvents;
      default:
        return false;
    }
  }

  static GroupPermissions forRole(MemberRole role) {
    switch (role) {
      case MemberRole.creator:
      case MemberRole.admin:
        return const GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: true,
          canDeleteOwnMessages: true,
          canEditOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: true,
          canRemoveMembers: true,
          canEditGroupInfo: true,
          canCreateChannels: true,
          canPinMessages: true,
          canReactToMessages: true,
          canReplyToMessages: true,
          canMentionMembers: true,
          canCreateEvents: true,
        );

      case MemberRole.moderator:
        return const GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: true,
          canDeleteOwnMessages: true,
          canEditOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: true,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: false,
          canPinMessages: true,
          canReactToMessages: true,
          canReplyToMessages: true,
          canMentionMembers: true,
          canCreateEvents: true,
        );

      case MemberRole.contributor:
        return const GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: true,
          canDeleteOwnMessages: true,
          canEditOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: false,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: true,
          canPinMessages: false,
          canReactToMessages: true,
          canReplyToMessages: true,
          canMentionMembers: true,
          canCreateEvents: false,
        );

      case MemberRole.member:
        return const GroupPermissions(
          canSendMessages: true,
          canSendMedia: true,
          canSendPolls: false,
          canDeleteOwnMessages: true,
          canEditOwnMessages: true,
          canUploadDocuments: true,
          canInviteMembers: false,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: false,
          canPinMessages: false,
          canReactToMessages: true,
          canReplyToMessages: true,
          canMentionMembers: true,
          canCreateEvents: false,
        );

      case MemberRole.restricted:
        return const GroupPermissions(
          canSendMessages: false,
          canSendMedia: false,
          canSendPolls: false,
          canDeleteOwnMessages: false,
          canEditOwnMessages: false,
          canUploadDocuments: false,
          canInviteMembers: false,
          canRemoveMembers: false,
          canEditGroupInfo: false,
          canCreateChannels: false,
          canPinMessages: false,
          canReactToMessages: false,
          canReplyToMessages: false,
          canMentionMembers: false,
          canCreateEvents: false,
        );
    }
  }
}

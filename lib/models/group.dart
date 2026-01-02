import 'package:cloud_firestore/cloud_firestore.dart';

/// 🆕 Group material type
enum MaterialType {
  pdf,
  document,
  video,
  link,
  note,
}

/// 🆕 Shared material in group library
class GroupMaterial {
  final String id;
  final String groupId;
  final String title;
  final String? description;
  final MaterialType type;
  final String? fileUrl;
  final String? content; // For notes/text
  final String uploadedBy;
  final DateTime uploadedAt;
  final List<String> subjects; // Tags for categorization
  final int downloads;
  final double rating;
  final List<String> ratedBy;

  GroupMaterial({
    required this.id,
    required this.groupId,
    required this.title,
    this.description,
    required this.type,
    this.fileUrl,
    this.content,
    required this.uploadedBy,
    required this.uploadedAt,
    this.subjects = const [],
    this.downloads = 0,
    this.rating = 0.0,
    this.ratedBy = const [],
  });

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'title': title,
      'description': description,
      'type': type.toString().split('.').last,
      'fileUrl': fileUrl,
      'content': content,
      'uploadedBy': uploadedBy,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'subjects': subjects,
      'downloads': downloads,
      'rating': rating,
      'ratedBy': ratedBy,
    };
  }

  factory GroupMaterial.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Safely parse uploadedAt timestamp
    DateTime uploadedAt;
    try {
      if (data['uploadedAt'] != null && data['uploadedAt'] is Timestamp) {
        uploadedAt = (data['uploadedAt'] as Timestamp).toDate();
      } else {
        uploadedAt = DateTime.now();
      }
    } catch (_) {
      uploadedAt = DateTime.now();
    }

    return GroupMaterial(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      type: MaterialType.values.firstWhere(
        (t) => t.toString().split('.').last == data['type'],
        orElse: () => MaterialType.document,
      ),
      fileUrl: data['fileUrl'],
      content: data['content'],
      uploadedBy: data['uploadedBy'] ?? '',
      uploadedAt: uploadedAt,
      subjects: List<String>.from(data['subjects'] ?? []),
      downloads: data['downloads'] ?? 0,
      rating: (data['rating'] ?? 0.0).toDouble(),
      ratedBy: List<String>.from(data['ratedBy'] ?? []),
    );
  }
}

class Group {
  final String id;
  final String name;
  final String description;
  final String subject;
  final String icon;
  final GroupType type;
  final String createdBy;
  final DateTime createdAt;
  final int memberCount;
  final List<String> admins;
  final List<String> members;
  final GroupSettings settings;
  final String? inviteCode;
  final Map<String, String>? memberRoles; // userId -> 'admin' or 'member'
  final DateTime? lastActivityAt;

  // 🆕 GROUPS 2.0 FIELDS
  final int materialCount; // Number of shared materials
  final int studySessionCount; // Group study sessions held
  final int battleCount; // Group battles participated
  final List<String> featuredMaterials; // Top materials (IDs)
  final Map<String, int>? memberContributions; // userId -> contribution count
  final double groupScore; // Average group performance
  final DateTime? lastStudySessionAt; // Last group study session
  final int maxMembers; // Maximum number of members allowed (default 500)

  Group({
    required this.id,
    required this.name,
    required this.description,
    required this.subject,
    required this.icon,
    required this.type,
    required this.createdBy,
    required this.createdAt,
    required this.memberCount,
    required this.admins,
    required this.members,
    required this.settings,
    this.inviteCode,
    this.memberRoles,
    this.lastActivityAt,
    // 🆕 Groups 2.0 fields
    this.materialCount = 0,
    this.studySessionCount = 0,
    this.battleCount = 0,
    this.featuredMaterials = const [],
    this.memberContributions,
    this.groupScore = 0.0,
    this.lastStudySessionAt,
    this.maxMembers = 500, // Default max group size
  });

  factory Group.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Safely parse createdAt timestamp
    DateTime createdAt;
    try {
      if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
        createdAt = (data['createdAt'] as Timestamp).toDate();
      } else {
        createdAt = DateTime.now();
      }
    } catch (_) {
      createdAt = DateTime.now();
    }

    return Group(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      subject: data['subject'] ?? '',
      icon: data['icon'] ?? '📚',
      type: GroupType.values.firstWhere(
        (type) => type.toString().split('.').last == data['type'],
        orElse: () => GroupType.public,
      ),
      createdBy: data['createdBy'] ?? '',
      createdAt: createdAt,
      memberCount: data['memberCount'] ?? 0,
      admins: List<String>.from(data['admins'] ?? []),
      members: List<String>.from(data['members'] ?? []),
      settings: GroupSettings.fromMap(data['settings'] ?? {}),
      inviteCode: data['inviteCode'] as String?,
      memberRoles: data['memberRoles'] != null
          ? Map<String, String>.from(data['memberRoles'] as Map)
          : null,
      lastActivityAt: data['lastActivityAt'] != null && data['lastActivityAt'] is Timestamp
          ? (data['lastActivityAt'] as Timestamp).toDate()
          : null,
      // 🆕 Groups 2.0 fields
      materialCount: data['materialCount'] ?? 0,
      studySessionCount: data['studySessionCount'] ?? 0,
      battleCount: data['battleCount'] ?? 0,
      featuredMaterials: List<String>.from(data['featuredMaterials'] ?? []),
      memberContributions: data['memberContributions'] != null
          ? Map<String, int>.from(data['memberContributions'] as Map)
          : null,
      groupScore: (data['groupScore'] ?? 0.0).toDouble(),
      lastStudySessionAt: data['lastStudySessionAt'] != null && data['lastStudySessionAt'] is Timestamp
          ? (data['lastStudySessionAt'] as Timestamp).toDate()
          : null,
      maxMembers: data['maxMembers'] ?? 500,
    );
  }

  Map<String, dynamic> toFirestore() {
    final Map<String, dynamic> data = {
      'name': name,
      'description': description,
      'subject': subject,
      'icon': icon,
      'type': type.toString().split('.').last,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'memberCount': memberCount,
      'admins': admins,
      'members': members,
      'settings': settings.toMap(),
      // 🆕 Groups 2.0 fields
      'materialCount': materialCount,
      'studySessionCount': studySessionCount,
      'battleCount': battleCount,
      'featuredMaterials': featuredMaterials,
      'groupScore': groupScore,
      'maxMembers': maxMembers,
    };

    if (inviteCode != null) {
      data['inviteCode'] = inviteCode;
    }
    if (memberRoles != null) {
      data['memberRoles'] = memberRoles;
    }
    if (lastActivityAt != null) {
      data['lastActivityAt'] = Timestamp.fromDate(lastActivityAt!);
    }
    if (memberContributions != null) {
      data['memberContributions'] = memberContributions;
    }
    if (lastStudySessionAt != null) {
      data['lastStudySessionAt'] = Timestamp.fromDate(lastStudySessionAt!);
    }

    return data;
  }

  Group copyWith({
    String? id,
    String? name,
    String? description,
    String? subject,
    String? icon,
    GroupType? type,
    String? createdBy,
    DateTime? createdAt,
    int? memberCount,
    List<String>? admins,
    List<String>? members,
    GroupSettings? settings,
    String? inviteCode,
    Map<String, String>? memberRoles,
    DateTime? lastActivityAt,
    int? materialCount,
    int? studySessionCount,
    int? battleCount,
    List<String>? featuredMaterials,
    Map<String, int>? memberContributions,
    double? groupScore,
    DateTime? lastStudySessionAt,
    int? maxMembers,
  }) {
    return Group(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      memberCount: memberCount ?? this.memberCount,
      admins: admins ?? this.admins,
      members: members ?? this.members,
      settings: settings ?? this.settings,
      inviteCode: inviteCode ?? this.inviteCode,
      memberRoles: memberRoles ?? this.memberRoles,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      materialCount: materialCount ?? this.materialCount,
      studySessionCount: studySessionCount ?? this.studySessionCount,
      battleCount: battleCount ?? this.battleCount,
      featuredMaterials: featuredMaterials ?? this.featuredMaterials,
      memberContributions: memberContributions ?? this.memberContributions,
      groupScore: groupScore ?? this.groupScore,
      lastStudySessionAt: lastStudySessionAt ?? this.lastStudySessionAt,
      maxMembers: maxMembers ?? this.maxMembers,
    );
  }

  // Helper method to check if a user is an admin
  bool isAdmin(String userId) {
    return admins.contains(userId);
  }

  // Helper method to get a member's role
  String getMemberRole(String userId) {
    if (memberRoles != null && memberRoles!.containsKey(userId)) {
      return memberRoles![userId]!;
    }
    return admins.contains(userId) ? 'admin' : 'member';
  }

  // 🆕 Get member's contribution count
  int getMemberContributions(String userId) {
    return memberContributions?[userId] ?? 0;
  }

  // 🆕 Check if group is active (study session in last 2 weeks)
  bool get isActive {
    if (lastStudySessionAt == null) return false;
    final daysSince = DateTime.now().difference(lastStudySessionAt!).inDays;
    return daysSince <= 14;
  }
}

class GroupSettings {
  GroupSettings({
    required this.whoCanMessage,
    required this.whoCanShare,
    required this.whoCanInvite,
    // 🆕 Groups 2.0 settings
    this.whoCanUploadMaterials = 'all',
    this.whoCanCreateBattles = 'all',
    this.whoCanScheduleSessions = 'admins',
    this.materialApprovalRequired = false,
    // 🚀 ENTERPRISE P0: WhatsApp-level Admin Controls
    this.whoCanChangeGroupInfo = 'admins',
    this.whoCanPinMessages = 'admins',
    this.requireAdminApproval = false,
    this.allowMemberRemoval = true,
    this.allowMemberReports = true,
    this.autoDeleteMessages = false,
    this.autoDeleteAfterDays = 30,
    this.muteNewMembers = false,
    this.allowReactions = true,
    this.allowVoiceMessages = true,
    this.allowFileSharing = true,
    this.allowMentions = true,
    this.maxMessageLength = 5000,
    this.maxVoiceDuration = 120,
    this.maxFileSize = 50 * 1024 * 1024,
    this.maxPinnedMessages = 10,
  });

  factory GroupSettings.fromMap(Map<String, dynamic> map) {
    return GroupSettings(
      whoCanMessage: map['whoCanMessage'] ?? 'all',
      whoCanShare: map['whoCanShare'] ?? 'all',
      whoCanInvite: map['whoCanInvite'] ?? 'all',
      whoCanUploadMaterials: map['whoCanUploadMaterials'] ?? 'all',
      whoCanCreateBattles: map['whoCanCreateBattles'] ?? 'all',
      whoCanScheduleSessions: map['whoCanScheduleSessions'] ?? 'admins',
      materialApprovalRequired: map['materialApprovalRequired'] ?? false,
      // Enterprise features
      whoCanChangeGroupInfo: map['whoCanChangeGroupInfo'] ?? 'admins',
      whoCanPinMessages: map['whoCanPinMessages'] ?? 'admins',
      requireAdminApproval: map['requireAdminApproval'] ?? false,
      allowMemberRemoval: map['allowMemberRemoval'] ?? true,
      allowMemberReports: map['allowMemberReports'] ?? true,
      autoDeleteMessages: map['autoDeleteMessages'] ?? false,
      autoDeleteAfterDays: map['autoDeleteAfterDays'] ?? 30,
      muteNewMembers: map['muteNewMembers'] ?? false,
      allowReactions: map['allowReactions'] ?? true,
      allowVoiceMessages: map['allowVoiceMessages'] ?? true,
      allowFileSharing: map['allowFileSharing'] ?? true,
      allowMentions: map['allowMentions'] ?? true,
      maxMessageLength: map['maxMessageLength'] ?? 5000,
      maxVoiceDuration: map['maxVoiceDuration'] ?? 120,
      maxFileSize: map['maxFileSize'] ?? 50 * 1024 * 1024,
      maxPinnedMessages: map['maxPinnedMessages'] ?? 10,
    );
  }
  final String whoCanMessage;
  final String whoCanShare;
  final String whoCanInvite;

  // 🆕 Groups 2.0 settings
  final String whoCanUploadMaterials; // 'all', 'admins', 'approved'
  final String whoCanCreateBattles; // 'all', 'admins'
  final String whoCanScheduleSessions; // 'all', 'admins'
  final bool materialApprovalRequired; // Require admin approval for uploads

  // 🚀 ENTERPRISE P0: WhatsApp-level Admin Controls
  final String whoCanChangeGroupInfo; // 'all', 'admins'
  final String whoCanPinMessages; // 'all', 'admins'
  final bool requireAdminApproval; // Require approval to join
  final bool allowMemberRemoval; // Allow admins to remove members
  final bool allowMemberReports; // Allow reporting members
  final bool autoDeleteMessages; // Auto-delete old messages
  final int autoDeleteAfterDays; // Days before auto-delete
  final bool muteNewMembers; // Mute new members initially
  final bool allowReactions; // Allow message reactions
  final bool allowVoiceMessages; // Allow voice messages
  final bool allowFileSharing; // Allow file uploads
  final bool allowMentions; // Allow @mentions
  final int maxMessageLength; // Max characters per message
  final int maxVoiceDuration; // Max voice message seconds
  final int maxFileSize; // Max file size in bytes
  final int maxPinnedMessages; // Max pinned messages

  Map<String, dynamic> toMap() {
    return {
      'whoCanMessage': whoCanMessage,
      'whoCanShare': whoCanShare,
      'whoCanInvite': whoCanInvite,
      'whoCanUploadMaterials': whoCanUploadMaterials,
      'whoCanCreateBattles': whoCanCreateBattles,
      'whoCanScheduleSessions': whoCanScheduleSessions,
      'materialApprovalRequired': materialApprovalRequired,
      // Enterprise features
      'whoCanChangeGroupInfo': whoCanChangeGroupInfo,
      'whoCanPinMessages': whoCanPinMessages,
      'requireAdminApproval': requireAdminApproval,
      'allowMemberRemoval': allowMemberRemoval,
      'allowMemberReports': allowMemberReports,
      'autoDeleteMessages': autoDeleteMessages,
      'autoDeleteAfterDays': autoDeleteAfterDays,
      'muteNewMembers': muteNewMembers,
      'allowReactions': allowReactions,
      'allowVoiceMessages': allowVoiceMessages,
      'allowFileSharing': allowFileSharing,
      'allowMentions': allowMentions,
      'maxMessageLength': maxMessageLength,
      'maxVoiceDuration': maxVoiceDuration,
      'maxFileSize': maxFileSize,
      'maxPinnedMessages': maxPinnedMessages,
    };
  }

  GroupSettings copyWith({
    String? whoCanMessage,
    String? whoCanShare,
    String? whoCanInvite,
    String? whoCanUploadMaterials,
    String? whoCanCreateBattles,
    String? whoCanScheduleSessions,
    bool? materialApprovalRequired,
    String? whoCanChangeGroupInfo,
    String? whoCanPinMessages,
    bool? requireAdminApproval,
    bool? allowMemberRemoval,
    bool? allowMemberReports,
    bool? autoDeleteMessages,
    int? autoDeleteAfterDays,
    bool? muteNewMembers,
    bool? allowReactions,
    bool? allowVoiceMessages,
    bool? allowFileSharing,
    bool? allowMentions,
    int? maxMessageLength,
    int? maxVoiceDuration,
    int? maxFileSize,
    int? maxPinnedMessages,
  }) {
    return GroupSettings(
      whoCanMessage: whoCanMessage ?? this.whoCanMessage,
      whoCanShare: whoCanShare ?? this.whoCanShare,
      whoCanInvite: whoCanInvite ?? this.whoCanInvite,
      whoCanUploadMaterials:
          whoCanUploadMaterials ?? this.whoCanUploadMaterials,
      whoCanCreateBattles: whoCanCreateBattles ?? this.whoCanCreateBattles,
      whoCanScheduleSessions:
          whoCanScheduleSessions ?? this.whoCanScheduleSessions,
      materialApprovalRequired:
          materialApprovalRequired ?? this.materialApprovalRequired,
      whoCanChangeGroupInfo:
          whoCanChangeGroupInfo ?? this.whoCanChangeGroupInfo,
      whoCanPinMessages: whoCanPinMessages ?? this.whoCanPinMessages,
      requireAdminApproval: requireAdminApproval ?? this.requireAdminApproval,
      allowMemberRemoval: allowMemberRemoval ?? this.allowMemberRemoval,
      allowMemberReports: allowMemberReports ?? this.allowMemberReports,
      autoDeleteMessages: autoDeleteMessages ?? this.autoDeleteMessages,
      autoDeleteAfterDays: autoDeleteAfterDays ?? this.autoDeleteAfterDays,
      muteNewMembers: muteNewMembers ?? this.muteNewMembers,
      allowReactions: allowReactions ?? this.allowReactions,
      allowVoiceMessages: allowVoiceMessages ?? this.allowVoiceMessages,
      allowFileSharing: allowFileSharing ?? this.allowFileSharing,
      allowMentions: allowMentions ?? this.allowMentions,
      maxMessageLength: maxMessageLength ?? this.maxMessageLength,
      maxVoiceDuration: maxVoiceDuration ?? this.maxVoiceDuration,
      maxFileSize: maxFileSize ?? this.maxFileSize,
      maxPinnedMessages: maxPinnedMessages ?? this.maxPinnedMessages,
    );
  }
}

enum GroupType {
  public,
  private,
}

// 🚀 ENTERPRISE P0: Member Role System
enum MemberRole {
  owner, // Creator - full control
  admin, // Can manage members, settings
  moderator, // Can delete messages, mute members
  member, // Regular member
  muted, // Temporarily muted
  restricted, // Limited permissions
}

/// Member permissions model
class MemberPermissions {
  final bool canSendMessages;
  final bool canSendMedia;
  final bool canSendVoice;
  final bool canInviteMembers;
  final bool canPinMessages;
  final bool canDeleteMessages;
  final bool canEditGroupInfo;
  final bool canManageMembers;
  final bool canChangeSettings;

  const MemberPermissions({
    this.canSendMessages = true,
    this.canSendMedia = true,
    this.canSendVoice = true,
    this.canInviteMembers = false,
    this.canPinMessages = false,
    this.canDeleteMessages = false,
    this.canEditGroupInfo = false,
    this.canManageMembers = false,
    this.canChangeSettings = false,
  });

  // Preset permissions for each role
  static const MemberPermissions owner = MemberPermissions(
    canSendMessages: true,
    canSendMedia: true,
    canSendVoice: true,
    canInviteMembers: true,
    canPinMessages: true,
    canDeleteMessages: true,
    canEditGroupInfo: true,
    canManageMembers: true,
    canChangeSettings: true,
  );

  static const MemberPermissions admin = MemberPermissions(
    canSendMessages: true,
    canSendMedia: true,
    canSendVoice: true,
    canInviteMembers: true,
    canPinMessages: true,
    canDeleteMessages: true,
    canEditGroupInfo: true,
    canManageMembers: true,
    canChangeSettings: false,
  );

  static const MemberPermissions moderator = MemberPermissions(
    canSendMessages: true,
    canSendMedia: true,
    canSendVoice: true,
    canInviteMembers: true,
    canPinMessages: true,
    canDeleteMessages: true,
    canEditGroupInfo: false,
    canManageMembers: false,
    canChangeSettings: false,
  );

  static const MemberPermissions member = MemberPermissions(
    canSendMessages: true,
    canSendMedia: true,
    canSendVoice: true,
    canInviteMembers: false,
    canPinMessages: false,
    canDeleteMessages: false,
    canEditGroupInfo: false,
    canManageMembers: false,
    canChangeSettings: false,
  );

  static const MemberPermissions muted = MemberPermissions(
    canSendMessages: false,
    canSendMedia: false,
    canSendVoice: false,
    canInviteMembers: false,
    canPinMessages: false,
    canDeleteMessages: false,
    canEditGroupInfo: false,
    canManageMembers: false,
    canChangeSettings: false,
  );

  static const MemberPermissions restricted = MemberPermissions(
    canSendMessages: true,
    canSendMedia: false,
    canSendVoice: false,
    canInviteMembers: false,
    canPinMessages: false,
    canDeleteMessages: false,
    canEditGroupInfo: false,
    canManageMembers: false,
    canChangeSettings: false,
  );

  static MemberPermissions forRole(MemberRole role) {
    switch (role) {
      case MemberRole.owner:
        return owner;
      case MemberRole.admin:
        return admin;
      case MemberRole.moderator:
        return moderator;
      case MemberRole.member:
        return member;
      case MemberRole.muted:
        return muted;
      case MemberRole.restricted:
        return restricted;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'canSendMessages': canSendMessages,
      'canSendMedia': canSendMedia,
      'canSendVoice': canSendVoice,
      'canInviteMembers': canInviteMembers,
      'canPinMessages': canPinMessages,
      'canDeleteMessages': canDeleteMessages,
      'canEditGroupInfo': canEditGroupInfo,
      'canManageMembers': canManageMembers,
      'canChangeSettings': canChangeSettings,
    };
  }

  factory MemberPermissions.fromMap(Map<String, dynamic> map) {
    return MemberPermissions(
      canSendMessages: map['canSendMessages'] ?? true,
      canSendMedia: map['canSendMedia'] ?? true,
      canSendVoice: map['canSendVoice'] ?? true,
      canInviteMembers: map['canInviteMembers'] ?? false,
      canPinMessages: map['canPinMessages'] ?? false,
      canDeleteMessages: map['canDeleteMessages'] ?? false,
      canEditGroupInfo: map['canEditGroupInfo'] ?? false,
      canManageMembers: map['canManageMembers'] ?? false,
      canChangeSettings: map['canChangeSettings'] ?? false,
    );
  }
}

/// Enhanced Group Member model with role and permissions
class EnhancedGroupMember {
  final String userId;
  final String userName;
  final String? profileImage;
  final MemberRole role;
  final MemberPermissions permissions;
  final DateTime joinedAt;
  final DateTime? mutedUntil;
  final bool isOnline;
  final DateTime? lastSeen;
  final int messageCount;
  final String? customTitle; // e.g., "Study Champion", "Top Contributor"

  EnhancedGroupMember({
    required this.userId,
    required this.userName,
    this.profileImage,
    required this.role,
    MemberPermissions? permissions,
    required this.joinedAt,
    this.mutedUntil,
    this.isOnline = false,
    this.lastSeen,
    this.messageCount = 0,
    this.customTitle,
  }) : permissions = permissions ?? MemberPermissions.forRole(role);

  bool get isMuted {
    if (mutedUntil == null) return false;
    return DateTime.now().isBefore(mutedUntil!);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'profileImage': profileImage,
      'role': role.toString().split('.').last,
      'permissions': permissions.toMap(),
      'joinedAt': Timestamp.fromDate(joinedAt),
      'mutedUntil': mutedUntil != null ? Timestamp.fromDate(mutedUntil!) : null,
      'isOnline': isOnline,
      'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
      'messageCount': messageCount,
      'customTitle': customTitle,
    };
  }

  factory EnhancedGroupMember.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Safely parse joinedAt timestamp
    DateTime joinedAt;
    try {
      if (data['joinedAt'] != null && data['joinedAt'] is Timestamp) {
        joinedAt = (data['joinedAt'] as Timestamp).toDate();
      } else {
        joinedAt = DateTime.now();
      }
    } catch (_) {
      joinedAt = DateTime.now();
    }

    return EnhancedGroupMember(
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      profileImage: data['profileImage'],
      role: MemberRole.values.firstWhere(
        (r) => r.toString().split('.').last == data['role'],
        orElse: () => MemberRole.member,
      ),
      permissions: MemberPermissions.fromMap(data['permissions'] ?? {}),
      joinedAt: joinedAt,
      mutedUntil: data['mutedUntil'] != null && data['mutedUntil'] is Timestamp
          ? (data['mutedUntil'] as Timestamp).toDate()
          : null,
      isOnline: data['isOnline'] ?? false,
      lastSeen: data['lastSeen'] != null && data['lastSeen'] is Timestamp
          ? (data['lastSeen'] as Timestamp).toDate()
          : null,
      messageCount: data['messageCount'] ?? 0,
      customTitle: data['customTitle'],
    );
  }

  EnhancedGroupMember copyWith({
    String? userId,
    String? userName,
    String? profileImage,
    MemberRole? role,
    MemberPermissions? permissions,
    DateTime? joinedAt,
    DateTime? mutedUntil,
    bool? isOnline,
    DateTime? lastSeen,
    int? messageCount,
    String? customTitle,
  }) {
    return EnhancedGroupMember(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      profileImage: profileImage ?? this.profileImage,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      joinedAt: joinedAt ?? this.joinedAt,
      mutedUntil: mutedUntil ?? this.mutedUntil,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      messageCount: messageCount ?? this.messageCount,
      customTitle: customTitle ?? this.customTitle,
    );
  }
}

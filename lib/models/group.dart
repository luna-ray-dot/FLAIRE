import 'package:cloud_firestore/cloud_firestore.dart';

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
  });

  factory Group.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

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
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      memberCount: data['memberCount'] ?? 0,
      admins: List<String>.from(data['admins'] ?? []),
      members: List<String>.from(data['members'] ?? []),
      settings: GroupSettings.fromMap(data['settings'] ?? {}),
      inviteCode: data['inviteCode'] as String?,
      memberRoles: data['memberRoles'] != null
          ? Map<String, String>.from(data['memberRoles'] as Map)
          : null,
      lastActivityAt: data['lastActivityAt'] != null
          ? (data['lastActivityAt'] as Timestamp).toDate()
          : null,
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
}

class GroupSettings {
  GroupSettings({
    required this.whoCanMessage,
    required this.whoCanShare,
    required this.whoCanInvite,
  });

  factory GroupSettings.fromMap(Map<String, dynamic> map) {
    return GroupSettings(
      whoCanMessage: map['whoCanMessage'] ?? 'all',
      whoCanShare: map['whoCanShare'] ?? 'all',
      whoCanInvite: map['whoCanInvite'] ?? 'all',
    );
  }
  final String whoCanMessage;
  final String whoCanShare;
  final String whoCanInvite;

  Map<String, dynamic> toMap() {
    return {
      'whoCanMessage': whoCanMessage,
      'whoCanShare': whoCanShare,
      'whoCanInvite': whoCanInvite,
    };
  }
}

enum GroupType {
  public,
  private,
}

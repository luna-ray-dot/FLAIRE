import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a team in team battles
class BattleTeam {
  final String teamId;
  final String teamName;
  final String? teamIcon; // Optional emoji/icon
  final List<TeamMember> members;
  final String captainId;
  final DateTime createdAt;
  final TeamType type;
  final TeamStatus status;
  final int teamSize; // 2, 3, or 4
  final bool isPermanent; // NEW: Permanent teams don't disband after battles
  final String? teamDescription; // NEW: Optional team description
  final Map<String, dynamic>? teamSettings; // NEW: Custom team settings
  final DateTime? lastActiveAt; // NEW: Last activity timestamp

  BattleTeam({
    required this.teamId,
    required this.teamName,
    this.teamIcon,
    required this.members,
    required this.captainId,
    required this.createdAt,
    required this.type,
    required this.status,
    required this.teamSize,
    this.isPermanent = false, // Default to temporary
    this.teamDescription,
    this.teamSettings,
    this.lastActiveAt,
  });

  /// Get list of member user IDs
  List<String> get memberIds => members.map((m) => m.userId).toList();

  /// Check if user is the captain
  bool isCaptain(String userId) => captainId == userId;

  /// Check if user is a member
  bool isMember(String userId) => memberIds.contains(userId);

  /// Check if team is full
  bool get isFull => members.length >= teamSize;

  /// Check if all members are ready
  bool get allReady => members.every((m) => m.isReady);

  /// Get count of ready members
  int get readyCount => members.where((m) => m.isReady).length;

  /// Create from Firestore document
  factory BattleTeam.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BattleTeam(
      teamId: doc.id,
      teamName: data['teamName'] ?? 'Unnamed Team',
      teamIcon: data['teamIcon'],
      members: (data['members'] as List<dynamic>?)
              ?.map((m) => TeamMember.fromMap(m as Map<String, dynamic>))
              .toList() ??
          [],
      captainId: data['captainId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: TeamType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => TeamType.casual,
      ),
      status: TeamStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => TeamStatus.forming,
      ),
      teamSize: data['teamSize'] ?? 2,
      isPermanent: data['isPermanent'] ?? false,
      teamDescription: data['teamDescription'],
      teamSettings: data['teamSettings'] as Map<String, dynamic>?,
      lastActiveAt: (data['lastActiveAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'teamName': teamName,
      'teamIcon': teamIcon,
      'members': members.map((m) => m.toMap()).toList(),
      'memberIds': memberIds, // For querying
      'captainId': captainId,
      'createdAt': Timestamp.fromDate(createdAt),
      'type': type.name,
      'status': status.name,
      'teamSize': teamSize,
      'isPermanent': isPermanent,
      'teamDescription': teamDescription,
      'teamSettings': teamSettings,
      'lastActiveAt': lastActiveAt != null
          ? Timestamp.fromDate(lastActiveAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with updated fields
  BattleTeam copyWith({
    String? teamName,
    String? teamIcon,
    List<TeamMember>? members,
    String? captainId,
    DateTime? createdAt,
    TeamType? type,
    TeamStatus? status,
    int? teamSize,
  }) {
    return BattleTeam(
      teamId: teamId,
      teamName: teamName ?? this.teamName,
      teamIcon: teamIcon ?? this.teamIcon,
      members: members ?? this.members,
      captainId: captainId ?? this.captainId,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
      status: status ?? this.status,
      teamSize: teamSize ?? this.teamSize,
    );
  }
}

/// Represents a member of a battle team
class TeamMember {
  final String userId;
  final String username;
  final String? avatarUrl;
  final TeamRole role;
  final DateTime joinedAt;
  final bool isReady;

  TeamMember({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.role,
    required this.joinedAt,
    this.isReady = false,
  });

  /// Create from map
  factory TeamMember.fromMap(Map<String, dynamic> map) {
    return TeamMember(
      userId: map['userId'] ?? '',
      username: map['username'] ?? 'Unknown',
      avatarUrl: map['avatarUrl'],
      role: TeamRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => TeamRole.member,
      ),
      joinedAt: map['joinedAt'] != null
          ? (map['joinedAt'] as Timestamp).toDate()
          : DateTime.now(),
      isReady: map['isReady'] ?? false,
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'avatarUrl': avatarUrl,
      'role': role.name,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'isReady': isReady,
    };
  }

  /// Create a copy with updated fields
  TeamMember copyWith({
    String? userId,
    String? username,
    String? avatarUrl,
    TeamRole? role,
    DateTime? joinedAt,
    bool? isReady,
  }) {
    return TeamMember(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      isReady: isReady ?? this.isReady,
    );
  }
}

/// Team member role
enum TeamRole {
  captain,
  member,
}

/// Team status
enum TeamStatus {
  forming, // Team is being formed
  ready, // All members ready, waiting to queue
  inQueue, // In matchmaking queue
  inBattle, // Currently in a battle
  disbanded, // Team has been disbanded
}

/// Team type
enum TeamType {
  casual, // Casual team battle (no rank impact)
  ranked, // Ranked team battle (affects rankings)
}

/// Represents a team in the matchmaking queue
class TeamQueue {
  final String queueId;
  final String teamId;
  final String subject;
  final String difficulty;
  final int teamSize;
  final DateTime queuedAt;
  final int? estimatedWaitTime; // seconds

  TeamQueue({
    required this.queueId,
    required this.teamId,
    required this.subject,
    required this.difficulty,
    required this.teamSize,
    required this.queuedAt,
    this.estimatedWaitTime,
  });

  /// Get time in queue (seconds)
  int get timeInQueue => DateTime.now().difference(queuedAt).inSeconds;

  /// Create from Firestore document
  factory TeamQueue.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TeamQueue(
      queueId: doc.id,
      teamId: data['teamId'] ?? '',
      subject: data['subject'] ?? '',
      difficulty: data['difficulty'] ?? 'medium',
      teamSize: data['teamSize'] ?? 2,
      queuedAt: (data['queuedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      estimatedWaitTime: data['estimatedWaitTime'],
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'teamId': teamId,
      'subject': subject,
      'difficulty': difficulty,
      'teamSize': teamSize,
      'queuedAt': Timestamp.fromDate(queuedAt),
      'estimatedWaitTime': estimatedWaitTime,
    };
  }

  /// Create a copy with updated fields
  TeamQueue copyWith({
    String? queueId,
    String? teamId,
    String? subject,
    String? difficulty,
    int? teamSize,
    DateTime? queuedAt,
    int? estimatedWaitTime,
  }) {
    return TeamQueue(
      queueId: queueId ?? this.queueId,
      teamId: teamId ?? this.teamId,
      subject: subject ?? this.subject,
      difficulty: difficulty ?? this.difficulty,
      teamSize: teamSize ?? this.teamSize,
      queuedAt: queuedAt ?? this.queuedAt,
      estimatedWaitTime: estimatedWaitTime ?? this.estimatedWaitTime,
    );
  }
}

/// Team invitation
class TeamInvitation {
  final String invitationId;
  final String teamId;
  final String teamName;
  final String fromUserId;
  final String fromUsername;
  final String toUserId;
  final DateTime sentAt;
  final DateTime? expiresAt;
  final InvitationStatus status;

  TeamInvitation({
    required this.invitationId,
    required this.teamId,
    required this.teamName,
    required this.fromUserId,
    required this.fromUsername,
    required this.toUserId,
    required this.sentAt,
    this.expiresAt,
    required this.status,
  });

  /// Check if invitation is expired
  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// Create from Firestore document
  factory TeamInvitation.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TeamInvitation(
      invitationId: doc.id,
      teamId: data['teamId'] ?? '',
      teamName: data['teamName'] ?? 'Unknown Team',
      fromUserId: data['fromUserId'] ?? '',
      fromUsername: data['fromUsername'] ?? 'Unknown',
      toUserId: data['toUserId'] ?? '',
      sentAt: (data['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      status: InvitationStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => InvitationStatus.pending,
      ),
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'teamId': teamId,
      'teamName': teamName,
      'fromUserId': fromUserId,
      'fromUsername': fromUsername,
      'toUserId': toUserId,
      'sentAt': Timestamp.fromDate(sentAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'status': status.name,
    };
  }
}

/// Invitation status
enum InvitationStatus {
  pending,
  accepted,
  declined,
  expired,
}

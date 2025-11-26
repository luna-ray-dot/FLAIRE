import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';
import '../utils/notification_integration.dart';

/// Group member data model
class GroupMember {
  final String userId;
  final String role; // admin, moderator, member
  final DateTime joinedAt;

  GroupMember({
    required this.userId,
    required this.role,
    required this.joinedAt,
  });
}

/// Group resource data model
class GroupResource {
  final String id;
  final String groupId;
  final String userId;
  final String resourceType;
  final String resourceId;
  final String title;
  final DateTime sharedAt;

  GroupResource({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.resourceType,
    required this.resourceId,
    required this.title,
    required this.sharedAt,
  });
}

/// Group activity data model
class GroupActivity {
  final String id;
  final String groupId;
  final String userId;
  final String activityType;
  final String description;
  final DateTime timestamp;

  GroupActivity({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.activityType,
    required this.description,
    required this.timestamp,
  });
}

/// Study group data model
class StudyGroup {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final bool isPrivate;
  final DateTime created;
  final List<GroupMember> members;

  StudyGroup({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.isPrivate = false,
    required this.created,
    List<GroupMember>? members,
  }) : members = members ?? [];
}

/// Group Service - Manages study groups and team collaboration
class GroupService implements Disposable {
  final Map<String, StudyGroup> _groups = {};
  final Map<String, List<GroupResource>> _groupResources = {};
  final Map<String, List<GroupActivity>> _groupActivities = {};

  GroupService();

  /// Create a new study group
  Future<String> createGroup({
    required String name,
    required String creatorId,
    String? description,
    String? imageUrl,
    bool isPrivate = false,
  }) async {
    debugPrint('GroupService: Creating group: $name');

    final groupId = 'group_${DateTime.now().millisecondsSinceEpoch}';
    final group = StudyGroup(
      id: groupId,
      name: name,
      description: description,
      imageUrl: imageUrl,
      isPrivate: isPrivate,
      created: DateTime.now(),
      members: [
        GroupMember(
          userId: creatorId,
          role: 'admin',
          joinedAt: DateTime.now(),
        ),
      ],
    );

    _groups[groupId] = group;
    _groupResources[groupId] = [];
    _groupActivities[groupId] = [];

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: creatorId,
      activityType: 'group_created',
      description: 'created the group',
    );

    return groupId;
  }

  /// Join a group
  Future<void> joinGroup(String groupId, String userId,
      {String? userName}) async {
    debugPrint('GroupService: User $userId joining group: $groupId');

    final group = _groups[groupId];
    if (group == null) {
      throw Exception('Group not found: $groupId');
    }

    // Check if already a member
    final isMember = group.members.any((m) => m.userId == userId);
    if (isMember) {
      throw Exception('User is already a member');
    }

    // Add member
    group.members.add(GroupMember(
      userId: userId,
      role: 'member',
      joinedAt: DateTime.now(),
    ));

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'member_joined',
      description: 'joined the group',
    );

    // 🔔 Notify the new member that they joined
    await NotificationIntegration.groupJoined(
      userId: userId,
      groupName: group.name,
      groupId: groupId,
    );

    // 🔔 Notify existing members about the new member
    final memberName = userName ?? 'A new member';
    for (final member in group.members) {
      if (member.userId != userId) {
        await NotificationIntegration.groupMemberJoined(
          userId: member.userId,
          memberName: memberName,
          groupName: group.name,
          groupId: groupId,
        );
      }
    }
  }

  /// Leave a group
  Future<void> leaveGroup(String groupId, String userId,
      {String? userName}) async {
    debugPrint('GroupService: User $userId leaving group: $groupId');

    final group = _groups[groupId];
    if (group == null) {
      throw Exception('Group not found: $groupId');
    }

    // Get group name before removing member
    final groupName = group.name;

    // Remove member
    group.members.removeWhere((m) => m.userId == userId);

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'member_left',
      description: 'left the group',
    );

    // 🔔 Notify remaining members that someone left
    final memberName = userName ?? 'A member';
    for (final member in group.members) {
      await NotificationIntegration.groupMemberLeft(
        userId: member.userId,
        memberName: memberName,
        groupName: groupName,
        groupId: groupId,
      );
    }

    // Delete group if no members left
    if (group.members.isEmpty) {
      _groups.remove(groupId);
      _groupResources.remove(groupId);
      _groupActivities.remove(groupId);
      debugPrint('GroupService: Group $groupId deleted (no members)');
    }
  }

  /// Get group members
  Future<List<Map<String, dynamic>>> getGroupMembers(String groupId) async {
    debugPrint('GroupService: Fetching members for group: $groupId');

    final group = _groups[groupId];
    if (group == null) {
      return [];
    }

    return group.members
        .map((m) => {
              'userId': m.userId,
              'role': m.role,
              'joinedAt': m.joinedAt.toIso8601String(),
            })
        .toList();
  }

  /// Share a resource with the group
  Future<void> shareResource({
    required String groupId,
    required String userId,
    required String resourceType,
    required String resourceId,
    required String title,
  }) async {
    debugPrint('GroupService: Sharing resource in group: $groupId');

    if (!_groups.containsKey(groupId)) {
      throw Exception('Group not found: $groupId');
    }

    final resource = GroupResource(
      id: 'resource_${DateTime.now().millisecondsSinceEpoch}',
      groupId: groupId,
      userId: userId,
      resourceType: resourceType,
      resourceId: resourceId,
      title: title,
      sharedAt: DateTime.now(),
    );

    _groupResources.putIfAbsent(groupId, () => []).add(resource);

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'resource_shared',
      description: 'shared a $resourceType: $title',
    );
  }

  /// Get group activity feed
  Future<List<Map<String, dynamic>>> getGroupActivity(String groupId) async {
    debugPrint('GroupService: Fetching activity for group: $groupId');

    final activities = _groupActivities[groupId] ?? [];

    // Sort by most recent first
    final sortedActivities = List<GroupActivity>.from(activities)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return sortedActivities
        .take(50)
        .map((a) => {
              'id': a.id,
              'userId': a.userId,
              'activityType': a.activityType,
              'description': a.description,
              'timestamp': a.timestamp.toIso8601String(),
            })
        .toList();
  }

  /// Get shared resources for a group
  Future<List<Map<String, dynamic>>> getGroupResources(String groupId) async {
    final resources = _groupResources[groupId] ?? [];

    return resources
        .map((r) => {
              'id': r.id,
              'userId': r.userId,
              'resourceType': r.resourceType,
              'resourceId': r.resourceId,
              'title': r.title,
              'sharedAt': r.sharedAt.toIso8601String(),
            })
        .toList();
  }

  /// Get all groups a user is a member of
  Future<List<Map<String, dynamic>>> getUserGroups(String userId) async {
    final userGroups = _groups.values
        .where((g) => g.members.any((m) => m.userId == userId))
        .toList();

    return userGroups
        .map((g) => {
              'id': g.id,
              'name': g.name,
              'description': g.description,
              'imageUrl': g.imageUrl,
              'isPrivate': g.isPrivate,
              'memberCount': g.members.length,
              'created': g.created.toIso8601String(),
            })
        .toList();
  }

  void _addActivity({
    required String groupId,
    required String userId,
    required String activityType,
    required String description,
  }) {
    final activity = GroupActivity(
      id: 'activity_${DateTime.now().millisecondsSinceEpoch}',
      groupId: groupId,
      userId: userId,
      activityType: activityType,
      description: description,
      timestamp: DateTime.now(),
    );

    _groupActivities.putIfAbsent(groupId, () => []).add(activity);
  }

  @override
  void dispose() {
    _groups.clear();
    _groupResources.clear();
    _groupActivities.clear();
    debugPrint('GroupService: Disposed');
  }

  // 🆕 =============== GROUPS 2.0 - MATERIAL LIBRARY & TEAM BATTLES ===============

  /// Upload material to group library
  Future<String> uploadGroupMaterial({
    required String groupId,
    required String userId,
    required String title,
    required String materialType, // pdf, document, video, link, note
    String? description,
    String? fileUrl,
    String? content,
    List<String> subjects = const [],
  }) async {
    debugPrint('GroupService: Uploading material to group $groupId');

    // Check permissions
    // In real implementation, check GroupSettings.whoCanUploadMaterials

    final materialId = 'material_${DateTime.now().millisecondsSinceEpoch}';

    // This would save to Firestore /groups/{groupId}/materials/{materialId}

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'material_uploaded',
      description: 'uploaded $materialType: $title',
    );

    return materialId;
  }

  /// Get group materials (library)
  Future<List<Map<String, dynamic>>> getGroupMaterials({
    required String groupId,
    String? filterBySubject,
    String? filterByType,
  }) async {
    debugPrint('GroupService: Fetching materials for group $groupId');

    // This would query Firestore /groups/{groupId}/materials
    // Apply filters if provided

    return [
      {
        'id': 'mat123',
        'title': 'Calculus Notes - Chapter 5',
        'type': 'pdf',
        'description': 'Integration techniques and applications',
        'fileUrl': 'https://...',
        'uploadedBy': 'user123',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 2)),
        'subjects': ['Mathematics'],
        'downloads': 15,
        'rating': 4.5,
      },
    ];
  }

  /// Download group material
  Future<void> downloadGroupMaterial({
    required String groupId,
    required String materialId,
    required String userId,
  }) async {
    debugPrint('GroupService: User $userId downloading material $materialId');

    // Increment download count
    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'material_downloaded',
      description: 'downloaded a material',
    );
  }

  /// Rate group material
  Future<void> rateGroupMaterial({
    required String groupId,
    required String materialId,
    required String userId,
    required int rating, // 1-5
  }) async {
    debugPrint('GroupService: Rating material $materialId');

    // Update material rating
    // Add userId to ratedBy list
    // Recalculate average rating
  }

  /// Create group battle (team battle)
  Future<String> createGroupBattle({
    required String groupId,
    required String creatorId,
    required String subject,
    required int questionCount,
    int? timeLimit,
    List<String>? teamMembers,
  }) async {
    debugPrint('GroupService: Creating group battle');

    // Check permissions (GroupSettings.whoCanCreateBattles)

    // Create battle with BattleService
    // Set battle mode to teamBattle
    // Assign group members to teams

    final battleId = 'battle_${DateTime.now().millisecondsSinceEpoch}';

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: creatorId,
      activityType: 'battle_created',
      description: 'created a team battle on $subject',
    );

    return battleId;
  }

  /// Schedule group study session
  Future<String> scheduleGroupStudySession({
    required String groupId,
    required String scheduledBy,
    required String subject,
    required DateTime scheduledAt,
    required int durationMinutes,
    String? description,
  }) async {
    debugPrint('GroupService: Scheduling group study session');

    // Check permissions (GroupSettings.whoCanScheduleSessions)

    final sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';

    // Save to Firestore /groups/{groupId}/study_sessions/{sessionId}

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: scheduledBy,
      activityType: 'session_scheduled',
      description: 'scheduled a study session on $subject',
    );

    return sessionId;
  }

  /// Get group study sessions
  Future<List<Map<String, dynamic>>> getGroupStudySessions({
    required String groupId,
    bool upcomingOnly = true,
  }) async {
    debugPrint('GroupService: Fetching study sessions for group $groupId');

    // Query Firestore /groups/{groupId}/study_sessions
    // Filter by upcoming if upcomingOnly = true

    return [
      {
        'id': 'session123',
        'subject': 'Physics',
        'scheduledAt': DateTime.now().add(const Duration(days: 1)),
        'durationMinutes': 60,
        'description': 'Quantum Mechanics review',
        'scheduledBy': 'user123',
        'participants': ['user123', 'user456'],
        'participantCount': 2,
      },
    ];
  }

  /// Join group study session
  Future<void> joinStudySession({
    required String groupId,
    required String sessionId,
    required String userId,
  }) async {
    debugPrint('GroupService: User $userId joining study session $sessionId');

    // Add userId to session participants
    // Send notification to session creator

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'session_joined',
      description: 'joined a study session',
    );
  }

  /// Get group battle leaderboard
  Future<List<Map<String, dynamic>>> getGroupBattleLeaderboard({
    required String groupId,
    String? timeRange, // 'week', 'month', 'allTime'
  }) async {
    debugPrint('GroupService: Fetching battle leaderboard for group $groupId');

    // Query all battles where participants are in group
    // Aggregate scores and wins
    // Sort by performance

    return [
      {
        'rank': 1,
        'userId': 'user123',
        'username': 'MathWhiz',
        'battlesWon': 15,
        'battlesPlayed': 20,
        'averageScore': 850,
        'winRate': 0.75,
      },
    ];
  }

  /// Get group performance analytics
  Future<Map<String, dynamic>> getGroupAnalytics({
    required String groupId,
  }) async {
    debugPrint('GroupService: Fetching analytics for group $groupId');

    return {
      'memberCount': 25,
      'activeMembers': 18, // Active in last week
      'totalMaterials': 45,
      'totalStudySessions': 12,
      'totalBattles': 8,
      'averageGroupScore': 785,
      'mostActiveSubject': 'Mathematics',
      'topContributors': [
        {'userId': 'user123', 'contributions': 15},
        {'userId': 'user456', 'contributions': 12},
      ],
      'growthRate': 0.15, // 15% member growth
    };
  }

  /// Update member contribution count
  Future<void> incrementMemberContribution({
    required String groupId,
    required String userId,
  }) async {
    debugPrint('GroupService: Incrementing contribution for user $userId');

    // Update Group.memberContributions map
    // Increment count for userId
  }

  /// Remove group material (admin only)
  Future<void> removeGroupMaterial({
    required String groupId,
    required String materialId,
    required String requesterId,
  }) async {
    debugPrint('GroupService: Removing material $materialId');

    // Check if requester is admin
    // Delete material from Firestore
    // Delete file from Storage if fileUrl exists

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: requesterId,
      activityType: 'material_removed',
      description: 'removed a material',
    );
  }

  // 🆕 =============== END OF GROUPS 2.0 ===============
}

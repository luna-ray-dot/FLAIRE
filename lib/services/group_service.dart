import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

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
  Future<void> joinGroup(String groupId, String userId) async {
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
  }

  /// Leave a group
  Future<void> leaveGroup(String groupId, String userId) async {
    debugPrint('GroupService: User $userId leaving group: $groupId');

    final group = _groups[groupId];
    if (group == null) {
      throw Exception('Group not found: $groupId');
    }

    // Remove member
    group.members.removeWhere((m) => m.userId == userId);

    // Log activity
    _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'member_left',
      description: 'left the group',
    );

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
}

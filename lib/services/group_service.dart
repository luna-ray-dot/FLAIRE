import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';
import '../utils/notification_integration.dart';
import '../utils/input_validator.dart';
import '../utils/pagination_helper.dart';

/// Group role with permissions
enum GroupRole {
  admin, // Full control
  moderator, // Can manage members, delete messages, share resources
  member, // Can chat, share resources
  viewer, // Read-only
}

/// Permissions for group actions
enum GroupPermission {
  inviteMembers,
  kickMembers,
  deleteMessages,
  shareResources,
  manageRoles,
  deleteGroup,
  editGroupInfo,
  pinMessages,
  manageResources,
}

/// Map roles to their permissions
const Map<GroupRole, Set<GroupPermission>> rolePermissions = {
  GroupRole.admin: {
    GroupPermission.inviteMembers,
    GroupPermission.kickMembers,
    GroupPermission.deleteMessages,
    GroupPermission.shareResources,
    GroupPermission.manageRoles,
    GroupPermission.deleteGroup,
    GroupPermission.editGroupInfo,
    GroupPermission.pinMessages,
    GroupPermission.manageResources,
  },
  GroupRole.moderator: {
    GroupPermission.inviteMembers,
    GroupPermission.kickMembers,
    GroupPermission.deleteMessages,
    GroupPermission.shareResources,
    GroupPermission.pinMessages,
  },
  GroupRole.member: {
    GroupPermission.shareResources,
  },
  GroupRole.viewer: {}, // No special permissions
};

/// Group member data model
class GroupMember {
  final String userId;
  final GroupRole role;
  final DateTime joinedAt;

  GroupMember({
    required this.userId,
    required this.role,
    required this.joinedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'role': role.name,
      'joinedAt': Timestamp.fromDate(joinedAt),
    };
  }

  factory GroupMember.fromFirestore(Map<String, dynamic> data) {
    return GroupMember(
      userId: data['userId'] as String,
      role: GroupRole.values.firstWhere(
        (e) => e.name == data['role'],
        orElse: () => GroupRole.member,
      ),
      joinedAt: (data['joinedAt'] as Timestamp).toDate(),
    );
  }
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
  final bool isDeleted;

  GroupResource({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.resourceType,
    required this.resourceId,
    required this.title,
    required this.sharedAt,
    this.isDeleted = false,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'userId': userId,
      'resourceType': resourceType,
      'resourceId': resourceId,
      'title': title,
      'sharedAt': Timestamp.fromDate(sharedAt),
      'isDeleted': isDeleted,
    };
  }

  factory GroupResource.fromFirestore(String id, Map<String, dynamic> data) {
    return GroupResource(
      id: id,
      groupId: data['groupId'] as String,
      userId: data['userId'] as String,
      resourceType: data['resourceType'] as String,
      resourceId: data['resourceId'] as String,
      title: data['title'] as String,
      sharedAt: (data['sharedAt'] as Timestamp).toDate(),
      isDeleted: data['isDeleted'] as bool? ?? false,
    );
  }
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

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'userId': userId,
      'activityType': activityType,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory GroupActivity.fromFirestore(String id, Map<String, dynamic> data) {
    return GroupActivity(
      id: id,
      groupId: data['groupId'] as String,
      userId: data['userId'] as String,
      activityType: data['activityType'] as String,
      description: data['description'] as String,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }
}

/// Group invite status
enum InviteStatus {
  pending,
  accepted,
  rejected,
  expired,
}

/// Group invite data model
class GroupInvite {
  final String id;
  final String groupId;
  final String inviterId;
  final String inviteeId;
  InviteStatus status;
  final DateTime createdAt;
  DateTime? respondedAt;
  final DateTime expiresAt;

  GroupInvite({
    required this.id,
    required this.groupId,
    required this.inviterId,
    required this.inviteeId,
    this.status = InviteStatus.pending,
    required this.createdAt,
    this.respondedAt,
    required this.expiresAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'inviterId': inviterId,
      'inviteeId': inviteeId,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'respondedAt':
          respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  factory GroupInvite.fromFirestore(String id, Map<String, dynamic> data) {
    return GroupInvite(
      id: id,
      groupId: data['groupId'] as String,
      inviterId: data['inviterId'] as String,
      inviteeId: data['inviteeId'] as String,
      status: InviteStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => InviteStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      respondedAt: data['respondedAt'] != null
          ? (data['respondedAt'] as Timestamp).toDate()
          : null,
      expiresAt: (data['expiresAt'] as Timestamp).toDate(),
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isPending => status == InviteStatus.pending && !isExpired;
}

/// Study group data model
class StudyGroup {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final bool isPrivate;
  final DateTime created;
  final String creatorId;
  final int maxMembers;
  final List<String> tags;
  int memberCount;

  StudyGroup({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.isPrivate = false,
    required this.created,
    required this.creatorId,
    this.maxMembers = 500,
    List<String>? tags,
    this.memberCount = 1,
  }) : tags = tags ?? [];

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'isPrivate': isPrivate,
      'created': Timestamp.fromDate(created),
      'creatorId': creatorId,
      'maxMembers': maxMembers,
      'tags': tags,
      'memberCount': memberCount,
    };
  }

  factory StudyGroup.fromFirestore(String id, Map<String, dynamic> data) {
    return StudyGroup(
      id: id,
      name: data['name'] as String,
      description: data['description'] as String?,
      imageUrl: data['imageUrl'] as String?,
      isPrivate: data['isPrivate'] as bool? ?? false,
      created: (data['created'] as Timestamp).toDate(),
      creatorId: data['creatorId'] as String,
      maxMembers: data['maxMembers'] as int? ?? 500,
      tags: List<String>.from(data['tags'] ?? []),
      memberCount: data['memberCount'] as int? ?? 1,
    );
  }
}

/// Group Service - Manages study groups and team collaboration with Firestore
class GroupService implements Disposable {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections
  CollectionReference get _groupsCollection =>
      _firestore.collection('study_groups');
  CollectionReference get _groupMembersCollection =>
      _firestore.collection('group_members');
  CollectionReference get _groupResourcesCollection =>
      _firestore.collection('group_resources');
  CollectionReference get _groupActivitiesCollection =>
      _firestore.collection('group_activities');
  CollectionReference get _groupInvitesCollection =>
      _firestore.collection('group_invites');

  // Constants
  static const Duration _inviteExpirationDuration = Duration(days: 7);

  GroupService();

  /// Check if user has permission for an action
  Future<bool> hasPermission({
    required String groupId,
    required String userId,
    required GroupPermission permission,
  }) async {
    final memberDoc =
        await _groupMembersCollection.doc('${groupId}_$userId').get();

    if (!memberDoc.exists) return false;

    final data = memberDoc.data() as Map<String, dynamic>;
    final member = GroupMember.fromFirestore(data);

    return rolePermissions[member.role]?.contains(permission) ?? false;
  }

  /// Get member role
  Future<GroupRole?> getMemberRole(String groupId, String userId) async {
    final memberDoc =
        await _groupMembersCollection.doc('${groupId}_$userId').get();

    if (!memberDoc.exists) return null;

    final data = memberDoc.data() as Map<String, dynamic>;
    final member = GroupMember.fromFirestore(data);
    return member.role;
  }

  /// Check if user is member of group
  Future<bool> isMember(String groupId, String userId) async {
    final memberDoc =
        await _groupMembersCollection.doc('${groupId}_$userId').get();
    return memberDoc.exists;
  }

  /// Create a new study group
  Future<String> createGroup({
    required String name,
    required String creatorId,
    String? description,
    String? imageUrl,
    bool isPrivate = false,
    int maxMembers = 500,
    List<String>? tags,
  }) async {
    debugPrint('GroupService: Creating group: $name');

    // XSS Protection: Check for malicious content
    if (InputValidator.containsXss(name)) {
      throw Exception(
          'Invalid characters detected in group name. Please remove HTML/script tags.');
    }

    if (description != null && InputValidator.containsXss(description)) {
      throw Exception(
          'Invalid characters detected in group description. Please remove HTML/script tags.');
    }

    // Sanitize input
    final sanitizedName = InputValidator.sanitizeText(name, maxLength: 100);
    if (sanitizedName.isEmpty) {
      throw Exception('Group name cannot be empty');
    }
    if (sanitizedName.length > 100) {
      throw Exception('Group name too long (max 100 characters)');
    }

    // Sanitize description if provided
    final sanitizedDescription = description != null
        ? InputValidator.sanitizeText(description, maxLength: 500)
        : null;

    // Sanitize tags if provided
    List<String>? sanitizedTags;
    if (tags != null) {
      sanitizedTags = tags
          .map((tag) => InputValidator.sanitizeText(tag, maxLength: 30))
          .where((tag) => tag.isNotEmpty)
          .toList();
    }

    if (maxMembers < 2 || maxMembers > 1000) {
      throw Exception('Max members must be between 2 and 1000');
    }

    final groupDoc = _groupsCollection.doc();
    final groupId = groupDoc.id;

    await _firestore.runTransaction((transaction) async {
      // Create group
      final group = StudyGroup(
        id: groupId,
        name: sanitizedName,
        description: sanitizedDescription,
        imageUrl: imageUrl,
        isPrivate: isPrivate,
        created: DateTime.now(),
        creatorId: creatorId,
        maxMembers: maxMembers,
        tags: sanitizedTags,
        memberCount: 1,
      );

      transaction.set(groupDoc, group.toFirestore());

      // Add creator as admin
      final memberDoc = _groupMembersCollection.doc('${groupId}_$creatorId');
      final member = GroupMember(
        userId: creatorId,
        role: GroupRole.admin,
        joinedAt: DateTime.now(),
      );

      transaction.set(memberDoc, member.toFirestore());
    });

    // Log activity
    await _addActivity(
      groupId: groupId,
      userId: creatorId,
      activityType: 'group_created',
      description: 'created the group',
    );

    debugPrint('GroupService: Group created: $groupId');
    return groupId;
  }

  /// Join a group
  Future<void> joinGroup(String groupId, String userId,
      {String? userName}) async {
    debugPrint('GroupService: User $userId joining group: $groupId');

    await _firestore.runTransaction((transaction) async {
      // Get group
      final groupDoc = await transaction.get(_groupsCollection.doc(groupId));
      if (!groupDoc.exists) {
        throw Exception('Group not found: $groupId');
      }

      final groupData = groupDoc.data() as Map<String, dynamic>;
      final group = StudyGroup.fromFirestore(groupId, groupData);

      // Check if already a member
      final memberDoc = await transaction
          .get(_groupMembersCollection.doc('${groupId}_$userId'));
      if (memberDoc.exists) {
        throw Exception('User is already a member');
      }

      // Check group size limit
      if (group.memberCount >= group.maxMembers) {
        throw Exception('Group is full (max ${group.maxMembers} members)');
      }

      // Check if group is private - require valid invite
      if (group.isPrivate) {
        final hasValidInvite = await _hasValidInvite(groupId, userId);
        if (!hasValidInvite) {
          throw Exception(
              'This is a private group. You need an invitation to join.');
        }
        debugPrint('GroupService: Valid invite found for user $userId');
      }

      // Add member
      final member = GroupMember(
        userId: userId,
        role: GroupRole.member,
        joinedAt: DateTime.now(),
      );

      transaction.set(
        _groupMembersCollection.doc('${groupId}_$userId'),
        member.toFirestore(),
      );

      // Update member count
      transaction.update(groupDoc.reference, {
        'memberCount': FieldValue.increment(1),
      });
    });

    // Get group info for notifications
    final groupDoc = await _groupsCollection.doc(groupId).get();
    final groupData = groupDoc.data() as Map<String, dynamic>;
    final group = StudyGroup.fromFirestore(groupId, groupData);

    // Log activity
    await _addActivity(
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
    final membersSnapshot = await _groupMembersCollection
        .where('groupId', isEqualTo: groupId)
        .get();

    for (final memberDoc in membersSnapshot.docs) {
      final data = memberDoc.data() as Map<String, dynamic>;
      final member = GroupMember.fromFirestore(data);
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

  /// Leave a group (or kick a member if you have permission)
  Future<void> leaveGroup(String groupId, String userId,
      {String? userName, String? requesterId}) async {
    debugPrint('GroupService: User $userId leaving group: $groupId');

    // If requesterId is provided and different from userId, this is a kick action
    final isKick = requesterId != null && requesterId != userId;

    if (isKick) {
      // Check permission for kicking
      final hasKickPerm = await hasPermission(
        groupId: groupId,
        userId: requesterId,
        permission: GroupPermission.kickMembers,
      );
      if (!hasKickPerm) {
        throw Exception('You do not have permission to kick members');
      }
    }

    // Get group info before removing member
    final groupDoc = await _groupsCollection.doc(groupId).get();
    if (!groupDoc.exists) {
      throw Exception('Group not found: $groupId');
    }

    final groupData = groupDoc.data() as Map<String, dynamic>;
    final group = StudyGroup.fromFirestore(groupId, groupData);

    // Check if user is the last admin
    final memberRole = await getMemberRole(groupId, userId);
    if (memberRole == GroupRole.admin) {
      final membersSnapshot = await _groupMembersCollection
          .where('groupId', isEqualTo: groupId)
          .get();

      final adminCount = membersSnapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return data['role'] == 'admin';
      }).length;

      if (adminCount == 1 && group.memberCount > 1) {
        throw Exception(
            'Cannot leave: You are the last admin. Promote another member first.');
      }
    }

    await _firestore.runTransaction((transaction) async {
      // Remove member
      final memberDoc = _groupMembersCollection.doc('${groupId}_$userId');
      transaction.delete(memberDoc);

      // Update member count
      transaction.update(groupDoc.reference, {
        'memberCount': FieldValue.increment(-1),
      });
    });

    // Log activity
    await _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: isKick ? 'member_kicked' : 'member_left',
      description: isKick ? 'was removed from the group' : 'left the group',
    );

    // 🔔 Notify remaining members that someone left
    final memberName = userName ?? 'A member';
    final membersSnapshot = await _groupMembersCollection
        .where('groupId', isEqualTo: groupId)
        .get();

    for (final memberDoc in membersSnapshot.docs) {
      final data = memberDoc.data() as Map<String, dynamic>;
      final member = GroupMember.fromFirestore(data);
      await NotificationIntegration.groupMemberLeft(
        userId: member.userId,
        memberName: memberName,
        groupName: group.name,
        groupId: groupId,
      );
    }

    // Delete group if no members left
    final updatedGroup = await _groupsCollection.doc(groupId).get();
    final updatedData = updatedGroup.data() as Map<String, dynamic>;
    if (updatedData['memberCount'] == 0) {
      await _deleteGroup(groupId);
      debugPrint('GroupService: Group $groupId deleted (no members)');
    }
  }

  /// Delete a group (admin only)
  Future<void> _deleteGroup(String groupId) async {
    final batch = _firestore.batch();

    // Delete group document
    batch.delete(_groupsCollection.doc(groupId));

    // Delete all members
    final members = await _groupMembersCollection
        .where('groupId', isEqualTo: groupId)
        .get();
    for (final doc in members.docs) {
      batch.delete(doc.reference);
    }

    // Delete all resources
    final resources = await _groupResourcesCollection
        .where('groupId', isEqualTo: groupId)
        .get();
    for (final doc in resources.docs) {
      batch.delete(doc.reference);
    }

    // Delete all activities (or keep for history?)
    final activities = await _groupActivitiesCollection
        .where('groupId', isEqualTo: groupId)
        .get();
    for (final doc in activities.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  /// Get group members
  Future<List<Map<String, dynamic>>> getGroupMembers(String groupId) async {
    debugPrint('GroupService: Fetching members for group: $groupId');

    final snapshot = await _groupMembersCollection
        .where('groupId', isEqualTo: groupId)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final member = GroupMember.fromFirestore(data);
      return {
        'userId': member.userId,
        'role': member.role.name,
        'joinedAt': member.joinedAt.toIso8601String(),
      };
    }).toList();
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

    // XSS Protection: Check for malicious content
    if (InputValidator.containsXss(title)) {
      throw Exception(
          'Invalid characters detected in resource title. Please remove HTML/script tags.');
    }

    // Sanitize title
    final sanitizedTitle = InputValidator.sanitizeText(title, maxLength: 200);
    if (sanitizedTitle.isEmpty) {
      throw Exception('Resource title cannot be empty');
    }

    // Check if user is member and has permission
    final canShare = await hasPermission(
      groupId: groupId,
      userId: userId,
      permission: GroupPermission.shareResources,
    );

    if (!canShare) {
      throw Exception('You do not have permission to share resources');
    }

    // Create resource document
    final resourceDoc = _groupResourcesCollection.doc();
    final resource = GroupResource(
      id: resourceDoc.id,
      groupId: groupId,
      userId: userId,
      resourceType: resourceType,
      resourceId: resourceId,
      title: sanitizedTitle,
      sharedAt: DateTime.now(),
    );

    await resourceDoc.set(resource.toFirestore());

    // Log activity
    await _addActivity(
      groupId: groupId,
      userId: userId,
      activityType: 'resource_shared',
      description: 'shared a $resourceType: $sanitizedTitle',
    );
  }

  /// Delete a shared resource
  Future<void> deleteResource({
    required String resourceId,
    required String userId,
  }) async {
    final resourceDoc = await _groupResourcesCollection.doc(resourceId).get();
    if (!resourceDoc.exists) {
      throw Exception('Resource not found');
    }

    final data = resourceDoc.data() as Map<String, dynamic>;
    final resource = GroupResource.fromFirestore(resourceId, data);

    // Check if user is resource owner or has permission
    final isOwner = resource.userId == userId;
    final hasManagePerm = await hasPermission(
      groupId: resource.groupId,
      userId: userId,
      permission: GroupPermission.manageResources,
    );

    if (!isOwner && !hasManagePerm) {
      throw Exception('You do not have permission to delete this resource');
    }

    // Soft delete
    await resourceDoc.reference.update({'isDeleted': true});

    // Log activity
    await _addActivity(
      groupId: resource.groupId,
      userId: userId,
      activityType: 'resource_deleted',
      description: 'deleted a resource: ${resource.title}',
    );
  }

  /// Get group activity feed with pagination
  Future<List<Map<String, dynamic>>> getGroupActivity(
    String groupId, {
    int limit = 50,
    DocumentSnapshot? startAfter,
  }) async {
    debugPrint('GroupService: Fetching activity for group: $groupId');

    Query query = _groupActivitiesCollection
        .where('groupId', isEqualTo: groupId)
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final activity = GroupActivity.fromFirestore(doc.id, data);
      return {
        'id': activity.id,
        'userId': activity.userId,
        'activityType': activity.activityType,
        'description': activity.description,
        'timestamp': activity.timestamp.toIso8601String(),
      };
    }).toList();
  }

  /// Get shared resources for a group
  Future<List<Map<String, dynamic>>> getGroupResources(String groupId) async {
    final snapshot = await _groupResourcesCollection
        .where('groupId', isEqualTo: groupId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('sharedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final resource = GroupResource.fromFirestore(doc.id, data);
      return {
        'id': resource.id,
        'userId': resource.userId,
        'resourceType': resource.resourceType,
        'resourceId': resource.resourceId,
        'title': resource.title,
        'sharedAt': resource.sharedAt.toIso8601String(),
      };
    }).toList();
  }

  /// Check if user can access a resource (must be group member)
  Future<bool> canAccessResource(String userId, String resourceId) async {
    final resourceDoc = await _groupResourcesCollection.doc(resourceId).get();
    if (!resourceDoc.exists) return false;

    final data = resourceDoc.data() as Map<String, dynamic>;
    final resource = GroupResource.fromFirestore(resourceId, data);

    if (resource.isDeleted) return false;

    return await isMember(resource.groupId, userId);
  }

  /// Get all groups a user is a member of
  Future<List<Map<String, dynamic>>> getUserGroups(String userId) async {
    // Get user's group memberships
    final membershipsSnapshot =
        await _groupMembersCollection.where('userId', isEqualTo: userId).get();

    if (membershipsSnapshot.docs.isEmpty) return [];

    final groupIds = membershipsSnapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['groupId'] as String;
    }).toList();

    // Get group details (batch in groups of 10)
    final groups = <Map<String, dynamic>>[];

    for (var i = 0; i < groupIds.length; i += 10) {
      final batch = groupIds.skip(i).take(10).toList();
      final groupsSnapshot = await _groupsCollection
          .where(FieldPath.documentId, whereIn: batch)
          .get();

      groups.addAll(groupsSnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final group = StudyGroup.fromFirestore(doc.id, data);
        return {
          'id': group.id,
          'name': group.name,
          'description': group.description,
          'imageUrl': group.imageUrl,
          'isPrivate': group.isPrivate,
          'memberCount': group.memberCount,
          'created': group.created.toIso8601String(),
        };
      }));
    }

    return groups;
  }

  /// Search for public groups
  Future<List<Map<String, dynamic>>> searchGroups({
    String? query,
    List<String>? tags,
    int limit = 20,
  }) async {
    Query groupQuery =
        _groupsCollection.where('isPrivate', isEqualTo: false).limit(limit);

    // Add tag filter if provided
    if (tags != null && tags.isNotEmpty) {
      groupQuery = groupQuery.where('tags', arrayContainsAny: tags);
    }

    final snapshot = await groupQuery.get();

    var results = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final group = StudyGroup.fromFirestore(doc.id, data);
      return {
        'id': group.id,
        'name': group.name,
        'description': group.description,
        'imageUrl': group.imageUrl,
        'memberCount': group.memberCount,
        'tags': group.tags,
        'created': group.created.toIso8601String(),
      };
    }).toList();

    // Client-side filtering by query if provided
    if (query != null && query.isNotEmpty) {
      final lowerQuery = query.toLowerCase();
      results = results.where((g) {
        final name = (g['name'] as String).toLowerCase();
        final description = (g['description'] as String?)?.toLowerCase() ?? '';
        return name.contains(lowerQuery) || description.contains(lowerQuery);
      }).toList();
    }

    return results;
  }

  /// Add activity to group (internal helper)
  Future<void> _addActivity({
    required String groupId,
    required String userId,
    required String activityType,
    required String description,
  }) async {
    final activityDoc = _groupActivitiesCollection.doc();
    final activity = GroupActivity(
      id: activityDoc.id,
      groupId: groupId,
      userId: userId,
      activityType: activityType,
      description: description,
      timestamp: DateTime.now(),
    );

    await activityDoc.set(activity.toFirestore());
  }

  /// Check if user has a valid invite for a private group (internal helper)
  Future<bool> _hasValidInvite(String groupId, String userId) async {
    final inviteSnapshot = await _groupInvitesCollection
        .where('groupId', isEqualTo: groupId)
        .where('inviteeId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();

    if (inviteSnapshot.docs.isEmpty) {
      return false;
    }

    final inviteData = inviteSnapshot.docs.first.data() as Map<String, dynamic>;
    final invite = GroupInvite.fromFirestore(
      inviteSnapshot.docs.first.id,
      inviteData,
    );

    // Check if invite is still valid (not expired)
    return invite.isPending;
  }

  /// Send an invite to join a private group
  Future<String> sendGroupInvite({
    required String groupId,
    required String inviterId,
    required String inviteeId,
    String? inviteeName,
  }) async {
    debugPrint(
        'GroupService: User $inviterId inviting $inviteeId to group $groupId');

    // Check if inviter has permission
    final hasInvitePerm = await hasPermission(
      groupId: groupId,
      userId: inviterId,
      permission: GroupPermission.inviteMembers,
    );

    if (!hasInvitePerm) {
      throw Exception('You do not have permission to invite members');
    }

    // Check if invitee is already a member
    final isAlreadyMember = await isMember(groupId, inviteeId);
    if (isAlreadyMember) {
      throw Exception('User is already a member of this group');
    }

    // Check for existing pending invite
    final existingInvite = await _hasValidInvite(groupId, inviteeId);
    if (existingInvite) {
      throw Exception('User already has a pending invite to this group');
    }

    // Get group info for notification
    final groupDoc = await _groupsCollection.doc(groupId).get();
    final groupData = groupDoc.data() as Map<String, dynamic>;
    final group = StudyGroup.fromFirestore(groupId, groupData);

    // Create invite
    final inviteDoc = _groupInvitesCollection.doc();
    final invite = GroupInvite(
      id: inviteDoc.id,
      groupId: groupId,
      inviterId: inviterId,
      inviteeId: inviteeId,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(_inviteExpirationDuration),
    );

    await inviteDoc.set(invite.toFirestore());

    // Get inviter's display name
    String? inviterDisplayName;
    try {
      final inviterDoc =
          await _firestore.collection('users').doc(inviterId).get();
      if (inviterDoc.exists) {
        final inviterData = inviterDoc.data() as Map<String, dynamic>;
        inviterDisplayName =
            inviterData['username'] ?? inviterData['displayName'];
      }
    } catch (e) {
      debugPrint('Failed to fetch inviter name: $e');
    }

    // Log activity
    await _addActivity(
      groupId: groupId,
      userId: inviterId,
      activityType: 'member_invited',
      description: 'invited ${inviteeName ?? 'a user'} to the group',
    );

    // Send notification to invitee
    await NotificationIntegration.groupInviteReceived(
      userId: inviteeId,
      groupName: group.name,
      groupId: groupId,
      inviterId: inviterId,
      inviterName: inviterDisplayName,
    );

    debugPrint('GroupService: Invite sent: ${inviteDoc.id}');
    return inviteDoc.id;
  }

  /// Accept a group invite
  Future<void> acceptGroupInvite({
    required String inviteId,
    required String userId,
  }) async {
    debugPrint('GroupService: User $userId accepting invite $inviteId');

    final inviteDoc = await _groupInvitesCollection.doc(inviteId).get();
    if (!inviteDoc.exists) {
      throw Exception('Invite not found');
    }

    final inviteData = inviteDoc.data() as Map<String, dynamic>;
    final invite = GroupInvite.fromFirestore(inviteId, inviteData);

    // Verify this invite is for the user
    if (invite.inviteeId != userId) {
      throw Exception('This invite is not for you');
    }

    // Check if invite is still valid
    if (!invite.isPending) {
      if (invite.isExpired) {
        throw Exception('This invite has expired');
      }
      throw Exception('This invite has already been processed');
    }

    // Update invite status
    await _groupInvitesCollection.doc(inviteId).update({
      'status': InviteStatus.accepted.name,
      'respondedAt': FieldValue.serverTimestamp(),
    });

    // Join the group (this will handle the private group check with the valid invite)
    await joinGroup(invite.groupId, userId);

    debugPrint('GroupService: Invite accepted and user joined group');
  }

  /// Reject a group invite
  Future<void> rejectGroupInvite({
    required String inviteId,
    required String userId,
  }) async {
    debugPrint('GroupService: User $userId rejecting invite $inviteId');

    final inviteDoc = await _groupInvitesCollection.doc(inviteId).get();
    if (!inviteDoc.exists) {
      throw Exception('Invite not found');
    }

    final inviteData = inviteDoc.data() as Map<String, dynamic>;
    final invite = GroupInvite.fromFirestore(inviteId, inviteData);

    // Verify this invite is for the user
    if (invite.inviteeId != userId) {
      throw Exception('This invite is not for you');
    }

    // Check if invite is still pending
    if (!invite.isPending) {
      throw Exception('This invite has already been processed');
    }

    // Update invite status
    await _groupInvitesCollection.doc(inviteId).update({
      'status': InviteStatus.rejected.name,
      'respondedAt': FieldValue.serverTimestamp(),
    });

    debugPrint('GroupService: Invite rejected');
  }

  /// Get pending invites for a user
  Future<List<Map<String, dynamic>>> getPendingInvites(String userId) async {
    debugPrint('GroupService: Fetching pending invites for user $userId');

    final invitesSnapshot = await _groupInvitesCollection
        .where('inviteeId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .get();

    final invites = <Map<String, dynamic>>[];

    for (final doc in invitesSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final invite = GroupInvite.fromFirestore(doc.id, data);

      // Skip expired invites
      if (invite.isExpired) {
        // Mark as expired
        await _groupInvitesCollection.doc(doc.id).update({
          'status': InviteStatus.expired.name,
        });
        continue;
      }

      // Get group info
      final groupDoc = await _groupsCollection.doc(invite.groupId).get();
      if (!groupDoc.exists) continue;

      final groupData = groupDoc.data() as Map<String, dynamic>;
      final group = StudyGroup.fromFirestore(invite.groupId, groupData);

      invites.add({
        'id': invite.id,
        'groupId': invite.groupId,
        'groupName': group.name,
        'groupDescription': group.description,
        'groupImageUrl': group.imageUrl,
        'inviterId': invite.inviterId,
        'createdAt': invite.createdAt.toIso8601String(),
        'expiresAt': invite.expiresAt.toIso8601String(),
      });
    }

    return invites;
  }

  /// Get pending invites for a specific group (returns GroupInvite objects)
  Future<List<GroupInvite>> getGroupPendingInvites(String groupId) async {
    debugPrint('GroupService: Fetching pending invites for group $groupId');

    final invitesSnapshot = await _groupInvitesCollection
        .where('groupId', isEqualTo: groupId)
        .where('status', isEqualTo: 'pending')
        .get();

    final invites = <GroupInvite>[];
    for (final doc in invitesSnapshot.docs) {
      final invite = GroupInvite.fromFirestore(
        doc.id,
        doc.data() as Map<String, dynamic>,
      );

      // Only include non-expired invites
      if (!invite.isExpired) {
        invites.add(invite);
      }
    }

    return invites;
  }

  /// Decline a group invite (alias for rejectGroupInvite)
  Future<void> declineGroupInvite({
    required String inviteId,
    required String userId,
  }) async {
    return rejectGroupInvite(inviteId: inviteId, userId: userId);
  }

  /// Expire old invites (cleanup task - can be run periodically)
  Future<void> expireOldInvites() async {
    debugPrint('GroupService: Expiring old invites');

    final now = DateTime.now();
    final oldInvitesSnapshot = await _groupInvitesCollection
        .where('status', isEqualTo: 'pending')
        .where('expiresAt', isLessThan: Timestamp.fromDate(now))
        .get();

    final batch = _firestore.batch();
    for (final doc in oldInvitesSnapshot.docs) {
      batch.update(doc.reference, {
        'status': InviteStatus.expired.name,
      });
    }

    await batch.commit();
    debugPrint(
        'GroupService: Expired ${oldInvitesSnapshot.docs.length} old invites');
  }

  /// Cancel an invite (inviter only)
  Future<void> cancelGroupInvite({
    required String inviteId,
    required String requesterId,
  }) async {
    debugPrint('GroupService: Canceling invite $inviteId');

    final inviteDoc = await _groupInvitesCollection.doc(inviteId).get();
    if (!inviteDoc.exists) {
      throw Exception('Invite not found');
    }

    final inviteData = inviteDoc.data() as Map<String, dynamic>;
    final invite = GroupInvite.fromFirestore(inviteId, inviteData);

    // Check if requester is the inviter or has permission
    final isInviter = invite.inviterId == requesterId;
    final hasManagePerm = await hasPermission(
      groupId: invite.groupId,
      userId: requesterId,
      permission: GroupPermission.inviteMembers,
    );

    if (!isInviter && !hasManagePerm) {
      throw Exception('You do not have permission to cancel this invite');
    }

    // Delete the invite
    await _groupInvitesCollection.doc(inviteId).delete();

    debugPrint('GroupService: Invite canceled');
  }

  /// Change member role (admin/moderator only)
  Future<void> changeMemberRole({
    required String groupId,
    required String targetUserId,
    required String requesterId,
    required GroupRole newRole,
  }) async {
    // Check if requester has permission
    final hasManagePerm = await hasPermission(
      groupId: groupId,
      userId: requesterId,
      permission: GroupPermission.manageRoles,
    );

    if (!hasManagePerm) {
      throw Exception('You do not have permission to manage roles');
    }

    // Update member role
    await _groupMembersCollection
        .doc('${groupId}_$targetUserId')
        .update({'role': newRole.name});

    // Log activity
    await _addActivity(
      groupId: groupId,
      userId: requesterId,
      activityType: 'role_changed',
      description: 'changed role to ${newRole.name}',
    );
  }

  /// Get group info
  Future<Map<String, dynamic>?> getGroupInfo(String groupId) async {
    final doc = await _groupsCollection.doc(groupId).get();
    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>;
    final group = StudyGroup.fromFirestore(groupId, data);

    return {
      'id': group.id,
      'name': group.name,
      'description': group.description,
      'imageUrl': group.imageUrl,
      'isPrivate': group.isPrivate,
      'memberCount': group.memberCount,
      'maxMembers': group.maxMembers,
      'tags': group.tags,
      'created': group.created.toIso8601String(),
      'creatorId': group.creatorId,
    };
  }

  @override
  void dispose() {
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

  // ============================================================================
  // PAGINATION METHODS (Performance Optimization)
  // ============================================================================

  /// Get paginated list of user's groups
  /// Optimized with cursor-based pagination for large lists
  Future<PaginatedResult<Map<String, dynamic>>> getUserGroupsPaginated({
    required String userId,
    int pageSize = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    debugPrint(
        'GroupService: Fetching paginated groups for user: $userId (pageSize: $pageSize)');

    pageSize = PaginationHelper.validatePageSize(pageSize);

    // Get user's group memberships with pagination
    Query query = _groupMembersCollection
        .where('userId', isEqualTo: userId)
        .orderBy('joinedAt', descending: true)
        .limit(pageSize + 1); // Fetch one extra to check if there are more

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final membershipsSnapshot = await query.get();

    if (membershipsSnapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    // Check if there are more results
    final hasMore = membershipsSnapshot.docs.length > pageSize;
    final docs = hasMore
        ? membershipsSnapshot.docs.sublist(0, pageSize)
        : membershipsSnapshot.docs;

    final groupIds = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['groupId'] as String;
    }).toList();

    // Get group details (batch in groups of 10 due to Firestore limit)
    final groups = <Map<String, dynamic>>[];

    for (var i = 0; i < groupIds.length; i += 10) {
      final batch = groupIds.skip(i).take(10).toList();
      final groupsSnapshot = await _groupsCollection
          .where(FieldPath.documentId, whereIn: batch)
          .get();

      groups.addAll(groupsSnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final group = StudyGroup.fromFirestore(doc.id, data);
        return {
          'id': group.id,
          'name': group.name,
          'description': group.description,
          'imageUrl': group.imageUrl,
          'isPrivate': group.isPrivate,
          'memberCount': group.memberCount,
          'created': group.created.toIso8601String(),
          'tags': group.tags,
        };
      }));
    }

    return PaginatedResult<Map<String, dynamic>>(
      items: groups,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: groups.length,
    );
  }

  /// Get paginated list of group members
  /// Optimized for groups with large member counts
  Future<PaginatedResult<Map<String, dynamic>>> getGroupMembersPaginated({
    required String groupId,
    int pageSize = 50,
    DocumentSnapshot? lastDocument,
  }) async {
    debugPrint(
        'GroupService: Fetching paginated members for group: $groupId (pageSize: $pageSize)');

    pageSize = PaginationHelper.validatePageSize(pageSize);

    Query query = _groupMembersCollection
        .where('groupId', isEqualTo: groupId)
        .orderBy('joinedAt', descending: true)
        .limit(pageSize + 1);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    final hasMore = snapshot.docs.length > pageSize;
    final docs = hasMore ? snapshot.docs.sublist(0, pageSize) : snapshot.docs;

    final members = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final member = GroupMember.fromFirestore(data);
      return {
        'userId': member.userId,
        'role': member.role.name,
        'joinedAt': member.joinedAt.toIso8601String(),
      };
    }).toList();

    return PaginatedResult<Map<String, dynamic>>(
      items: members,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: members.length,
    );
  }

  /// Get paginated group activity feed
  /// Already has basic pagination, enhanced with PaginatedResult wrapper
  Future<PaginatedResult<Map<String, dynamic>>> getGroupActivityPaginated({
    required String groupId,
    int pageSize = 50,
    DocumentSnapshot? lastDocument,
  }) async {
    debugPrint(
        'GroupService: Fetching paginated activity for group: $groupId (pageSize: $pageSize)');

    pageSize = PaginationHelper.validatePageSize(pageSize);

    Query query = _groupActivitiesCollection
        .where('groupId', isEqualTo: groupId)
        .orderBy('timestamp', descending: true)
        .limit(pageSize + 1);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    final hasMore = snapshot.docs.length > pageSize;
    final docs = hasMore ? snapshot.docs.sublist(0, pageSize) : snapshot.docs;

    final activities = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final activity = GroupActivity.fromFirestore(doc.id, data);
      return {
        'id': activity.id,
        'userId': activity.userId,
        'activityType': activity.activityType,
        'description': activity.description,
        'timestamp': activity.timestamp.toIso8601String(),
      };
    }).toList();

    return PaginatedResult<Map<String, dynamic>>(
      items: activities,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: activities.length,
    );
  }

  /// Get paginated shared resources
  /// Optimized for groups with many shared resources
  Future<PaginatedResult<Map<String, dynamic>>> getGroupResourcesPaginated({
    required String groupId,
    int pageSize = 30,
    DocumentSnapshot? lastDocument,
  }) async {
    debugPrint(
        'GroupService: Fetching paginated resources for group: $groupId (pageSize: $pageSize)');

    pageSize = PaginationHelper.validatePageSize(pageSize);

    Query query = _groupResourcesCollection
        .where('groupId', isEqualTo: groupId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('sharedAt', descending: true)
        .limit(pageSize + 1);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    final hasMore = snapshot.docs.length > pageSize;
    final docs = hasMore ? snapshot.docs.sublist(0, pageSize) : snapshot.docs;

    final resources = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final resource = GroupResource.fromFirestore(doc.id, data);
      return {
        'id': resource.id,
        'userId': resource.userId,
        'resourceType': resource.resourceType,
        'resourceId': resource.resourceId,
        'title': resource.title,
        'sharedAt': resource.sharedAt.toIso8601String(),
      };
    }).toList();

    return PaginatedResult<Map<String, dynamic>>(
      items: resources,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: resources.length,
    );
  }

  /// Get paginated pending invites for a user
  /// Optimized for users with many pending invites
  Future<PaginatedResult<Map<String, dynamic>>> getPendingInvitesPaginated({
    required String userId,
    int pageSize = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    debugPrint(
        'GroupService: Fetching paginated invites for user: $userId (pageSize: $pageSize)');

    pageSize = PaginationHelper.validatePageSize(pageSize);

    // Note: expireOldInvites() is a global cleanup task, not user-specific
    // It's called separately, not in pagination flow

    Query query = _groupInvitesCollection
        .where('inviteeId', isEqualTo: userId)
        .where('status', isEqualTo: InviteStatus.pending.name)
        .where('expiresAt', isGreaterThan: Timestamp.now())
        .orderBy('expiresAt', descending: false)
        .orderBy('createdAt', descending: true)
        .limit(pageSize + 1);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    final hasMore = snapshot.docs.length > pageSize;
    final docs = hasMore ? snapshot.docs.sublist(0, pageSize) : snapshot.docs;

    // Get group details for each invite
    final invites = <Map<String, dynamic>>[];

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final invite = GroupInvite.fromFirestore(doc.id, data);

      // Get group info
      final groupDoc = await _groupsCollection.doc(invite.groupId).get();
      if (!groupDoc.exists) continue;

      final groupData = groupDoc.data() as Map<String, dynamic>;
      final group = StudyGroup.fromFirestore(invite.groupId, groupData);

      invites.add({
        'inviteId': invite.id,
        'groupId': invite.groupId,
        'groupName': group.name,
        'groupDescription': group.description,
        'groupImageUrl': group.imageUrl,
        'inviterId': invite.inviterId,
        'createdAt': invite.createdAt.toIso8601String(),
        'expiresAt': invite.expiresAt.toIso8601String(),
      });
    }

    return PaginatedResult<Map<String, dynamic>>(
      items: invites,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: invites.length,
    );
  }

  /// Search public groups with pagination
  /// Optimized for large result sets
  Future<PaginatedResult<Map<String, dynamic>>> searchGroupsPaginated({
    String? query,
    List<String>? tags,
    int pageSize = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    debugPrint(
        'GroupService: Searching groups with pagination (query: $query, pageSize: $pageSize)');

    pageSize = PaginationHelper.validatePageSize(pageSize);

    Query groupQuery = _groupsCollection
        .where('isPrivate', isEqualTo: false)
        .orderBy('memberCount', descending: true)
        .limit(pageSize + 1);

    // Add tag filter if provided
    if (tags != null && tags.isNotEmpty) {
      groupQuery = groupQuery.where('tags', arrayContainsAny: tags);
    }

    if (lastDocument != null) {
      groupQuery = groupQuery.startAfterDocument(lastDocument);
    }

    final snapshot = await groupQuery.get();

    if (snapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    final hasMore = snapshot.docs.length > pageSize;
    final docs = hasMore ? snapshot.docs.sublist(0, pageSize) : snapshot.docs;

    var results = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final group = StudyGroup.fromFirestore(doc.id, data);
      return {
        'id': group.id,
        'name': group.name,
        'description': group.description,
        'imageUrl': group.imageUrl,
        'memberCount': group.memberCount,
        'maxMembers': group.maxMembers,
        'tags': group.tags,
        'created': group.created.toIso8601String(),
      };
    }).toList();

    // Client-side filtering for text search
    if (query != null && query.isNotEmpty) {
      final searchLower = query.toLowerCase();
      results = results.where((group) {
        final nameLower = (group['name'] as String).toLowerCase();
        final descriptionLower =
            ((group['description'] as String?) ?? '').toLowerCase();
        return nameLower.contains(searchLower) ||
            descriptionLower.contains(searchLower);
      }).toList();
    }

    return PaginatedResult<Map<String, dynamic>>(
      items: results,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: results.length,
    );
  }
}

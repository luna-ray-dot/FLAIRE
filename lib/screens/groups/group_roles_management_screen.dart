import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/group_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

/// Screen for managing group member roles and permissions
class GroupRolesManagementScreen extends StatefulWidget {
  const GroupRolesManagementScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  final String groupId;
  final String groupName;

  @override
  State<GroupRolesManagementScreen> createState() =>
      _GroupRolesManagementScreenState();
}

class _GroupRolesManagementScreenState
    extends State<GroupRolesManagementScreen> {
  final GroupService _groupService = GroupService();
  GroupRole? _currentUserRole;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserRole();
  }

  Future<void> _loadCurrentUserRole() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      final role = await _groupService.getMemberRole(widget.groupId, userId);
      if (mounted) {
        setState(() {
          _currentUserRole = role;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Roles & Permissions',
              style: ResponsiveTypography.headline2(context),
            ),
            Text(
              widget.groupName,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Role overview cards
                  _buildRoleOverviewSection(),

                  const SizedBox(height: 24),

                  // Members list by role
                  if (_canManageRoles())
                    _buildMembersSection()
                  else
                    _buildPermissionDeniedCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildRoleOverviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Role Overview',
          style: ResponsiveTypography.headline3(context),
        ),
        const SizedBox(height: 12),
        Text(
          'Understanding group roles and their permissions',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        _buildRoleCard(
          role: GroupRole.admin,
          icon: Icons.shield,
          color: Colors.red,
        ),
        const SizedBox(height: 12),
        _buildRoleCard(
          role: GroupRole.moderator,
          icon: Icons.verified_user,
          color: Colors.orange,
        ),
        const SizedBox(height: 12),
        _buildRoleCard(
          role: GroupRole.member,
          icon: Icons.person,
          color: Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildRoleCard(
          role: GroupRole.viewer,
          icon: Icons.visibility,
          color: Colors.grey,
        ),
      ],
    );
  }

  Widget _buildRoleCard({
    required GroupRole role,
    required IconData icon,
    required Color color,
  }) {
    final permissions = rolePermissions[role] ?? {};

    return GlassCard(
      child: ExpansionTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          _getRoleDisplayName(role),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          '${permissions.length} permissions',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 13,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getRoleDescription(role),
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Permissions:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                ...permissions.map((permission) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: color,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getPermissionDisplayName(permission),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )),
                if (permissions.isEmpty)
                  Text(
                    'No special permissions',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Manage Member Roles',
          style: ResponsiveTypography.headline3(context),
        ),
        const SizedBox(height: 12),
        Text(
          'Click on a member to change their role',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _loadMembersWithUserData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('No members found'),
                ),
              );
            }

            final membersData = snapshot.data!;
            final members = membersData
                .map((data) => _MemberWithUser.fromMap(data))
                .toList();

            // Group members by role
            final adminMembers = members
                .where((m) => m.groupMember.role == GroupRole.admin)
                .toList();
            final moderatorMembers = members
                .where((m) => m.groupMember.role == GroupRole.moderator)
                .toList();
            final regularMembers = members
                .where((m) => m.groupMember.role == GroupRole.member)
                .toList();
            final viewerMembers = members
                .where((m) => m.groupMember.role == GroupRole.viewer)
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (adminMembers.isNotEmpty) ...[
                  _buildRoleSection('Admins', adminMembers, Colors.red),
                  const SizedBox(height: 16),
                ],
                if (moderatorMembers.isNotEmpty) ...[
                  _buildRoleSection(
                      'Moderators', moderatorMembers, Colors.orange),
                  const SizedBox(height: 16),
                ],
                if (regularMembers.isNotEmpty) ...[
                  _buildRoleSection('Members', regularMembers, Colors.blue),
                  const SizedBox(height: 16),
                ],
                if (viewerMembers.isNotEmpty)
                  _buildRoleSection('Viewers', viewerMembers, Colors.grey),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildRoleSection(
    String title,
    List<_MemberWithUser> members,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$title (${members.length})',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...members.map((member) => _buildMemberCard(member, color)),
      ],
    );
  }

  Widget _buildMemberCard(_MemberWithUser memberWithUser, Color roleColor) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isCurrentUser =
        memberWithUser.groupMember.userId == authProvider.user?.id;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: roleColor.withValues(alpha: 0.1),
          child: Text(
            memberWithUser.username[0].toUpperCase(),
            style: TextStyle(
              color: roleColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Text(memberWithUser.username),
            if (isCurrentUser) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'You',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          _getRoleDisplayName(memberWithUser.groupMember.role),
          style: TextStyle(
            color: roleColor,
            fontSize: 12,
          ),
        ),
        trailing: _canManageRoles() && !isCurrentUser
            ? IconButton(
                icon: const Icon(Icons.edit),
                iconSize: 20,
                onPressed: () => _showRoleChangeDialog(memberWithUser),
              )
            : null,
      ),
    );
  }

  Widget _buildPermissionDeniedCard() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.lock,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Permission Denied',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You need admin privileges to manage member roles',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRoleChangeDialog(_MemberWithUser memberWithUser) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Change Role for ${memberWithUser.username}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: GroupRole.values.map((role) {
            final isCurrentRole = role == memberWithUser.groupMember.role;
            return ListTile(
              leading: Icon(
                _getRoleIcon(role),
                color: isCurrentRole ? _getRoleColor(role) : null,
              ),
              title: Text(_getRoleDisplayName(role)),
              subtitle: Text(
                _getRoleDescription(role),
                style: const TextStyle(fontSize: 12),
              ),
              selected: isCurrentRole,
              onTap: isCurrentRole
                  ? null
                  : () {
                      Navigator.pop(context);
                      _changeUserRole(memberWithUser, role);
                    },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _changeUserRole(
      _MemberWithUser memberWithUser, GroupRole newRole) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.id;

    if (currentUserId == null) return;

    try {
      await _groupService.changeMemberRole(
        groupId: widget.groupId,
        targetUserId: memberWithUser.groupMember.userId,
        requesterId: currentUserId,
        newRole: newRole,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Updated ${memberWithUser.username}\'s role to ${_getRoleDisplayName(newRole)}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        // Reload members to reflect changes
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update role: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  bool _canManageRoles() {
    return _currentUserRole == GroupRole.admin;
  }

  String _getRoleDisplayName(GroupRole role) {
    switch (role) {
      case GroupRole.admin:
        return 'Admin';
      case GroupRole.moderator:
        return 'Moderator';
      case GroupRole.member:
        return 'Member';
      case GroupRole.viewer:
        return 'Viewer';
    }
  }

  String _getRoleDescription(GroupRole role) {
    switch (role) {
      case GroupRole.admin:
        return 'Full control over the group including all permissions';
      case GroupRole.moderator:
        return 'Can manage members, delete messages, and moderate content';
      case GroupRole.member:
        return 'Can participate in discussions and share resources';
      case GroupRole.viewer:
        return 'Read-only access to group content';
    }
  }

  String _getPermissionDisplayName(GroupPermission permission) {
    switch (permission) {
      case GroupPermission.inviteMembers:
        return 'Invite new members';
      case GroupPermission.kickMembers:
        return 'Remove members';
      case GroupPermission.deleteMessages:
        return 'Delete messages';
      case GroupPermission.shareResources:
        return 'Share resources';
      case GroupPermission.manageRoles:
        return 'Manage member roles';
      case GroupPermission.deleteGroup:
        return 'Delete the group';
      case GroupPermission.editGroupInfo:
        return 'Edit group information';
      case GroupPermission.pinMessages:
        return 'Pin important messages';
      case GroupPermission.manageResources:
        return 'Manage shared resources';
    }
  }

  IconData _getRoleIcon(GroupRole role) {
    switch (role) {
      case GroupRole.admin:
        return Icons.shield;
      case GroupRole.moderator:
        return Icons.verified_user;
      case GroupRole.member:
        return Icons.person;
      case GroupRole.viewer:
        return Icons.visibility;
    }
  }

  Color _getRoleColor(GroupRole role) {
    switch (role) {
      case GroupRole.admin:
        return Colors.red;
      case GroupRole.moderator:
        return Colors.orange;
      case GroupRole.member:
        return Colors.blue;
      case GroupRole.viewer:
        return Colors.grey;
    }
  }

  Future<List<Map<String, dynamic>>> _loadMembersWithUserData() async {
    // Get group members
    final members = await _groupService.getGroupMembers(widget.groupId);

    // Fetch user data for each member
    final results = <Map<String, dynamic>>[];
    for (final memberData in members) {
      final userId = memberData['userId'] as String;
      final role = GroupRole.values.firstWhere(
        (r) => r.name == memberData['role'],
        orElse: () => GroupRole.member,
      );
      final joinedAt = DateTime.parse(memberData['joinedAt'] as String);

      // Fetch user profile
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      String username = 'Unknown User';
      if (userDoc.exists) {
        username = userDoc.data()?['username'] as String? ??
            userDoc.data()?['displayName'] as String? ??
            'User';
      }

      results.add({
        'userId': userId,
        'role': role,
        'joinedAt': joinedAt,
        'username': username,
      });
    }

    return results;
  }
}

/// Helper class combining GroupMember and user display data
class _MemberWithUser {
  final GroupMember groupMember;
  final String username;

  _MemberWithUser({
    required this.groupMember,
    required this.username,
  });

  factory _MemberWithUser.fromMap(Map<String, dynamic> map) {
    return _MemberWithUser(
      groupMember: GroupMember(
        userId: map['userId'] as String,
        role: map['role'] as GroupRole,
        joinedAt: map['joinedAt'] as DateTime,
      ),
      username: map['username'] as String,
    );
  }
}

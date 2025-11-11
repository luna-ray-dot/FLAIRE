import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/group.dart';
import '../../services/advanced_group_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';

/// 🚀 ENTERPRISE P0: WhatsApp-Level Admin Control Center
/// Complete admin dashboard with all group management features
class GroupAdminControlScreen extends StatefulWidget {
  const GroupAdminControlScreen({
    super.key,
    required this.group,
    required this.currentUserId,
  });

  final Group group;
  final String currentUserId;

  @override
  State<GroupAdminControlScreen> createState() =>
      _GroupAdminControlScreenState();
}

class _GroupAdminControlScreenState extends State<GroupAdminControlScreen>
    with SingleTickerProviderStateMixin {
  final AdvancedGroupService _groupService = AdvancedGroupService();
  late TabController _tabController;

  List<EnhancedGroupMember> _members = [];
  List<Map<String, dynamic>> _bannedMembers = [];
  List<Map<String, dynamic>> _pendingRequests = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load members, banned users, and pending requests in parallel
      await Future.wait([
        _loadMembers(),
        _loadBannedMembers(),
        _loadPendingRequests(),
      ]);

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error loading admin data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMembers() async {
    try {
      _groupService.streamGroupMembers(widget.group.id).listen((members) {
        if (mounted) {
          setState(() {
            _members = members;
          });
        }
      });
    } catch (e) {
      Logger.error('Error loading members: $e');
    }
  }

  Future<void> _loadBannedMembers() async {
    try {
      _groupService.streamBannedMembers(widget.group.id).listen((banned) {
        if (mounted) {
          setState(() {
            _bannedMembers = banned;
          });
        }
      });
    } catch (e) {
      Logger.error('Error loading banned members: $e');
    }
  }

  Future<void> _loadPendingRequests() async {
    try {
      _groupService.streamPendingRequests(widget.group.id).listen((pending) {
        if (mounted) {
          setState(() {
            _pendingRequests = pending;
          });
        }
      });
    } catch (e) {
      Logger.error('Error loading pending requests: $e');
    }
  }

  bool get _isOwner => widget.group.createdBy == widget.currentUserId;
  bool get _isAdmin => widget.group.isAdmin(widget.currentUserId);

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Admin Control'),
        ),
        body: const Center(
          child: Text('You need admin privileges to access this page'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Control Center'),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(
              text: 'Members',
              icon: Badge(
                label: Text('${_members.length}'),
                child: const Icon(Icons.people),
              ),
            ),
            Tab(
              text: 'Pending',
              icon: Badge(
                label: Text('${_pendingRequests.length}'),
                isLabelVisible: _pendingRequests.isNotEmpty,
                child: const Icon(Icons.pending),
              ),
            ),
            Tab(
              text: 'Banned',
              icon: Badge(
                label: Text('${_bannedMembers.length}'),
                isLabelVisible: _bannedMembers.isNotEmpty,
                child: const Icon(Icons.block),
              ),
            ),
            const Tab(
              text: 'Settings',
              icon: Icon(Icons.settings),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildMembersTab(),
                _buildPendingTab(),
                _buildBannedTab(),
                _buildSettingsTab(),
              ],
            ),
    );
  }

  // ==================== MEMBERS TAB ====================
  Widget _buildMembersTab() {
    final filteredMembers = _members.where((m) {
      if (_searchQuery.isEmpty) return true;
      return m.userName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.grey[100],
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search members...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
        ),

        // Members list
        Expanded(
          child: filteredMembers.isEmpty
              ? const Center(child: Text('No members found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredMembers.length,
                  itemBuilder: (context, index) {
                    final member = filteredMembers[index];
                    return _buildMemberCard(member);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMemberCard(EnhancedGroupMember member) {
    final isCurrentUser = member.userId == widget.currentUserId;

    Color roleColor;
    IconData roleIcon;

    switch (member.role) {
      case MemberRole.owner:
        roleColor = Colors.amber;
        roleIcon = Icons.star;
        break;
      case MemberRole.admin:
        roleColor = AppTheme.primaryColor;
        roleIcon = Icons.admin_panel_settings;
        break;
      case MemberRole.moderator:
        roleColor = Colors.blue;
        roleIcon = Icons.shield;
        break;
      case MemberRole.muted:
        roleColor = Colors.orange;
        roleIcon = Icons.volume_off;
        break;
      case MemberRole.restricted:
        roleColor = Colors.red;
        roleIcon = Icons.warning;
        break;
      default:
        roleColor = Colors.grey;
        roleIcon = Icons.person;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundImage: member.profileImage != null
                  ? NetworkImage(member.profileImage!)
                  : null,
              child: member.profileImage == null
                  ? Text(
                      member.userName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: member.isOnline ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                member.userName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            Icon(
              roleIcon,
              color: roleColor,
              size: 20,
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              member.role.toString().split('.').last.toUpperCase(),
              style: TextStyle(
                color: roleColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            if (member.customTitle != null) ...[
              const SizedBox(height: 2),
              Text(
                member.customTitle!,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.message, size: 12, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${member.messageCount} messages',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.calendar_today, size: 12, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Joined ${_formatDate(member.joinedAt)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            if (member.isMuted) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Muted until ${_formatDate(member.mutedUntil!)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        trailing: !isCurrentUser
            ? PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) => _handleMemberAction(value, member),
                itemBuilder: (context) => _buildMemberActions(member),
              )
            : null,
      ),
    );
  }

  List<PopupMenuEntry<String>> _buildMemberActions(EnhancedGroupMember member) {
    final actions = <PopupMenuEntry<String>>[];
    final isMemberOwner = member.role == MemberRole.owner;
    final isMemberAdmin =
        member.role == MemberRole.admin || member.role == MemberRole.owner;

    // Promote/Demote
    if (!isMemberOwner) {
      if (!isMemberAdmin) {
        actions.add(
          const PopupMenuItem(
            value: 'promote',
            child: Row(
              children: [
                Icon(Icons.arrow_upward, color: Colors.green),
                SizedBox(width: 8),
                Text('Promote to Admin'),
              ],
            ),
          ),
        );
      } else if (_isOwner) {
        actions.add(
          const PopupMenuItem(
            value: 'demote',
            child: Row(
              children: [
                Icon(Icons.arrow_downward, color: Colors.orange),
                SizedBox(width: 8),
                Text('Demote to Member'),
              ],
            ),
          ),
        );
      }
    }

    // Mute/Unmute
    if (member.isMuted) {
      actions.add(
        const PopupMenuItem(
          value: 'unmute',
          child: Row(
            children: [
              Icon(Icons.volume_up, color: Colors.blue),
              SizedBox(width: 8),
              Text('Unmute'),
            ],
          ),
        ),
      );
    } else if (!isMemberOwner) {
      actions.add(
        const PopupMenuItem(
          value: 'mute',
          child: Row(
            children: [
              Icon(Icons.volume_off, color: Colors.orange),
              SizedBox(width: 8),
              Text('Mute Member'),
            ],
          ),
        ),
      );
    }

    // Transfer ownership (owner only)
    if (_isOwner && !isMemberOwner) {
      actions.add(
        const PopupMenuItem(
          value: 'transfer_ownership',
          child: Row(
            children: [
              Icon(Icons.swap_horiz, color: Colors.purple),
              SizedBox(width: 8),
              Text('Transfer Ownership'),
            ],
          ),
        ),
      );
    }

    // Remove/Ban
    if (!isMemberOwner) {
      actions.add(const PopupMenuDivider());
      actions.add(
        const PopupMenuItem(
          value: 'remove',
          child: Row(
            children: [
              Icon(Icons.person_remove, color: Colors.red),
              SizedBox(width: 8),
              Text('Remove'),
            ],
          ),
        ),
      );
      actions.add(
        const PopupMenuItem(
          value: 'ban',
          child: Row(
            children: [
              Icon(Icons.block, color: Colors.red),
              SizedBox(width: 8),
              Text('Ban'),
            ],
          ),
        ),
      );
    }

    return actions;
  }

  Future<void> _handleMemberAction(
      String action, EnhancedGroupMember member) async {
    try {
      switch (action) {
        case 'promote':
          await _groupService.promoteToAdmin(
            groupId: widget.group.id,
            targetUserId: member.userId,
            adminId: widget.currentUserId,
          );
          _showSuccess('${member.userName} promoted to admin');
          break;

        case 'demote':
          await _groupService.demoteFromAdmin(
            groupId: widget.group.id,
            targetUserId: member.userId,
            adminId: widget.currentUserId,
          );
          _showSuccess('${member.userName} demoted to member');
          break;

        case 'mute':
          await _showMuteDialog(member);
          break;

        case 'unmute':
          await _groupService.unmuteMember(
            groupId: widget.group.id,
            targetUserId: member.userId,
            adminId: widget.currentUserId,
          );
          _showSuccess('${member.userName} unmuted');
          break;

        case 'remove':
          await _showRemoveDialog(member);
          break;

        case 'ban':
          await _showBanDialog(member);
          break;

        case 'transfer_ownership':
          await _showTransferOwnershipDialog(member);
          break;
      }
    } catch (e) {
      _showError('Failed to perform action: $e');
      Logger.error('Error performing member action: $e');
    }
  }

  // ==================== PENDING REQUESTS TAB ====================
  Widget _buildPendingTab() {
    if (_pendingRequests.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No pending requests'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingRequests.length,
      itemBuilder: (context, index) {
        final request = _pendingRequests[index];
        return _buildPendingRequestCard(request);
      },
    );
  }

  Widget _buildPendingRequestCard(Map<String, dynamic> request) {
    final userId = request['userId'] ?? '';
    final userName = request['userName'] ?? 'Unknown';
    final requestedAt = (request['requestedAt'] as Timestamp?)?.toDate();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 28,
          child: Text(
            userName[0].toUpperCase(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          userName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: requestedAt != null
            ? Text('Requested ${_formatDate(requestedAt)}')
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.check, color: Colors.green),
              onPressed: () =>
                  _handlePendingAction('approve', userId, userName),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.red),
              onPressed: () => _handlePendingAction('reject', userId, userName),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePendingAction(
      String action, String userId, String userName) async {
    try {
      if (action == 'approve') {
        await _groupService.approveMember(
          groupId: widget.group.id,
          targetUserId: userId,
          adminId: widget.currentUserId,
        );
        _showSuccess('$userName approved');
      } else {
        await _groupService.rejectMember(
          groupId: widget.group.id,
          targetUserId: userId,
          adminId: widget.currentUserId,
        );
        _showSuccess('$userName rejected');
      }
    } catch (e) {
      _showError('Failed to $action member: $e');
      Logger.error('Error handling pending request: $e');
    }
  }

  // ==================== BANNED MEMBERS TAB ====================
  Widget _buildBannedTab() {
    if (_bannedMembers.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No banned members'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _bannedMembers.length,
      itemBuilder: (context, index) {
        final banned = _bannedMembers[index];
        return _buildBannedMemberCard(banned);
      },
    );
  }

  Widget _buildBannedMemberCard(Map<String, dynamic> banned) {
    final userId = banned['userId'] ?? '';
    final reason = banned['reason'] ?? 'No reason provided';
    final bannedAt = (banned['bannedAt'] as Timestamp?)?.toDate();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: const CircleAvatar(
          radius: 28,
          backgroundColor: Colors.red,
          child: Icon(Icons.block, color: Colors.white),
        ),
        title: Text(
          userId,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Reason: $reason'),
            if (bannedAt != null) Text('Banned ${_formatDate(bannedAt)}'),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.restore, color: AppTheme.primaryColor),
          onPressed: () => _handleUnban(userId),
        ),
      ),
    );
  }

  Future<void> _handleUnban(String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unban Member'),
        content: const Text('Are you sure you want to unban this member?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unban'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _groupService.unbanMember(
        groupId: widget.group.id,
        targetUserId: userId,
        adminId: widget.currentUserId,
      );
      _showSuccess('Member unbanned');
    } catch (e) {
      _showError('Failed to unban member: $e');
      Logger.error('Error unbanning member: $e');
    }
  }

  // ==================== SETTINGS TAB ====================
  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSettingsSection(
          title: 'Message Permissions',
          children: [
            _buildSettingsTile(
              title: 'Who can send messages',
              subtitle: widget.group.settings.whoCanMessage,
              onTap: () => _showPermissionDialog('whoCanMessage'),
            ),
            _buildSettingsTile(
              title: 'Who can share files',
              subtitle: widget.group.settings.whoCanShare,
              onTap: () => _showPermissionDialog('whoCanShare'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSettingsSection(
          title: 'Admin Controls',
          children: [
            _buildSettingsTile(
              title: 'Who can pin messages',
              subtitle: widget.group.settings.whoCanPinMessages,
              onTap: () => _showPermissionDialog('whoCanPinMessages'),
            ),
            _buildSettingsTile(
              title: 'Who can change group info',
              subtitle: widget.group.settings.whoCanChangeGroupInfo,
              onTap: () => _showPermissionDialog('whoCanChangeGroupInfo'),
            ),
            _buildSwitchTile(
              title: 'Require admin approval',
              subtitle: 'New members need approval to join',
              value: widget.group.settings.requireAdminApproval,
              onChanged: (value) =>
                  _updateSetting('requireAdminApproval', value),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSettingsSection(
          title: 'Message Settings',
          children: [
            _buildSwitchTile(
              title: 'Allow reactions',
              value: widget.group.settings.allowReactions,
              onChanged: (value) => _updateSetting('allowReactions', value),
            ),
            _buildSwitchTile(
              title: 'Allow voice messages',
              value: widget.group.settings.allowVoiceMessages,
              onChanged: (value) => _updateSetting('allowVoiceMessages', value),
            ),
            _buildSwitchTile(
              title: 'Allow mentions',
              value: widget.group.settings.allowMentions,
              onChanged: (value) => _updateSetting('allowMentions', value),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSettingsSection(
          title: 'Auto-Delete',
          children: [
            _buildSwitchTile(
              title: 'Auto-delete messages',
              subtitle: 'Automatically delete old messages',
              value: widget.group.settings.autoDeleteMessages,
              onChanged: (value) => _updateSetting('autoDeleteMessages', value),
            ),
            if (widget.group.settings.autoDeleteMessages)
              _buildSettingsTile(
                title: 'Delete after',
                subtitle: '${widget.group.settings.autoDeleteAfterDays} days',
                onTap: () => _showAutoDeleteDialog(),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (_isOwner)
          ElevatedButton.icon(
            onPressed: () => _showClearMessagesDialog(),
            icon: const Icon(Icons.delete_forever),
            label: const Text('Clear All Messages'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),
      ],
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
        ),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppTheme.primaryColor,
    );
  }

  // ==================== DIALOGS ====================
  Future<void> _showMuteDialog(EnhancedGroupMember member) async {
    final result = await showDialog<Duration>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mute ${member.userName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('15 minutes'),
              onTap: () => Navigator.pop(context, const Duration(minutes: 15)),
            ),
            ListTile(
              title: const Text('1 hour'),
              onTap: () => Navigator.pop(context, const Duration(hours: 1)),
            ),
            ListTile(
              title: const Text('8 hours'),
              onTap: () => Navigator.pop(context, const Duration(hours: 8)),
            ),
            ListTile(
              title: const Text('24 hours'),
              onTap: () => Navigator.pop(context, const Duration(hours: 24)),
            ),
            ListTile(
              title: const Text('1 week'),
              onTap: () => Navigator.pop(context, const Duration(days: 7)),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await _groupService.muteMember(
        groupId: widget.group.id,
        targetUserId: member.userId,
        adminId: widget.currentUserId,
        duration: result,
        reason: 'Muted by admin',
      );
      _showSuccess('${member.userName} muted');
    }
  }

  Future<void> _showRemoveDialog(EnhancedGroupMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Are you sure you want to remove ${member.userName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _groupService.removeMember(
        groupId: widget.group.id,
        targetUserId: member.userId,
        adminId: widget.currentUserId,
        reason: 'Removed by admin',
      );
      _showSuccess('${member.userName} removed');
    }
  }

  Future<void> _showBanDialog(EnhancedGroupMember member) async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ban ${member.userName}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Enter reason for ban',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Ban'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      await _groupService.banMember(
        groupId: widget.group.id,
        targetUserId: member.userId,
        adminId: widget.currentUserId,
        reason: result,
      );
      _showSuccess('${member.userName} banned');
    }
  }

  Future<void> _showTransferOwnershipDialog(EnhancedGroupMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transfer Ownership'),
        content: Text(
          'Are you sure you want to transfer group ownership to ${member.userName}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Transfer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _groupService.transferOwnership(
        groupId: widget.group.id,
        newOwnerId: member.userId,
        currentOwnerId: widget.currentUserId,
      );
      _showSuccess('Ownership transferred to ${member.userName}');
      Navigator.pop(context); // Exit admin screen
    }
  }

  Future<void> _showPermissionDialog(String settingKey) async {
    final options = ['all', 'admins', 'none'];

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Permission'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((option) {
            final isSelected = _getSettingValue(settingKey) == option;
            return InkWell(
              onTap: () => Navigator.pop(context, option),
              child: ListTile(
                leading: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primaryColor, width: 2),
                    color:
                        isSelected ? AppTheme.primaryColor : Colors.transparent,
                  ),
                  child: isSelected
                      ? const Center(
                          child:
                              Icon(Icons.check, size: 16, color: Colors.white),
                        )
                      : null,
                ),
                title: Text(option.toUpperCase()),
              ),
            );
          }).toList(),
        ),
      ),
    );

    if (result != null) {
      await _updateSetting(settingKey, result);
    }
  }

  Future<void> _showAutoDeleteDialog() async {
    final controller = TextEditingController(
      text: widget.group.settings.autoDeleteAfterDays.toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Auto-Delete After'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Days',
            suffixText: 'days',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, int.tryParse(controller.text)),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result > 0) {
      await _updateSetting('autoDeleteAfterDays', result);
    }
  }

  Future<void> _showClearMessagesDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Messages'),
        content: const Text(
          'Are you sure you want to clear all messages? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _groupService.clearAllMessages(
        groupId: widget.group.id,
        adminId: widget.currentUserId,
      );
      _showSuccess('All messages cleared');
    }
  }

  // ==================== HELPERS ====================
  dynamic _getSettingValue(String key) {
    switch (key) {
      case 'whoCanMessage':
        return widget.group.settings.whoCanMessage;
      case 'whoCanShare':
        return widget.group.settings.whoCanShare;
      case 'whoCanPinMessages':
        return widget.group.settings.whoCanPinMessages;
      case 'whoCanChangeGroupInfo':
        return widget.group.settings.whoCanChangeGroupInfo;
      default:
        return null;
    }
  }

  Future<void> _updateSetting(String key, dynamic value) async {
    try {
      final newSettings = widget.group.settings.copyWith(
        whoCanMessage: key == 'whoCanMessage' ? value : null,
        whoCanShare: key == 'whoCanShare' ? value : null,
        whoCanPinMessages: key == 'whoCanPinMessages' ? value : null,
        whoCanChangeGroupInfo: key == 'whoCanChangeGroupInfo' ? value : null,
        requireAdminApproval: key == 'requireAdminApproval' ? value : null,
        allowReactions: key == 'allowReactions' ? value : null,
        allowVoiceMessages: key == 'allowVoiceMessages' ? value : null,
        allowMentions: key == 'allowMentions' ? value : null,
        autoDeleteMessages: key == 'autoDeleteMessages' ? value : null,
        autoDeleteAfterDays: key == 'autoDeleteAfterDays' ? value : null,
      );

      await _groupService.updateGroupSettings(
        groupId: widget.group.id,
        adminId: widget.currentUserId,
        newSettings: newSettings,
      );

      _showSuccess('Settings updated');

      // Refresh group data
      setState(() {});
    } catch (e) {
      _showError('Failed to update settings: $e');
      Logger.error('Error updating settings: $e');
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${difference.inDays ~/ 7}w ago';
    } else {
      return '${difference.inDays ~/ 30}mo ago';
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

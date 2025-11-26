import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/group.dart';
import '../../services/group_chat_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';

class GroupMemberManagementScreen extends StatefulWidget {
  const GroupMemberManagementScreen({
    super.key,
    required this.group,
    required this.currentUserId,
  });

  final Group group;
  final String currentUserId;

  @override
  State<GroupMemberManagementScreen> createState() =>
      _GroupMemberManagementScreenState();
}

class _GroupMemberManagementScreenState
    extends State<GroupMemberManagementScreen> {
  final GroupChatService _groupService = GroupChatService();

  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;
  String _selectedFilter = 'all'; // 'all', 'admins', 'members'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final members = await _groupService.getGroupMembers(
        groupId: widget.group.id,
      );

      if (mounted) {
        setState(() {
          _members = members;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error loading members: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load members: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _generateInviteCode() async {
    try {
      final inviteCode = await _groupService.generateInviteCode(
        groupId: widget.group.id,
        userId: widget.currentUserId,
      );

      if (mounted) {
        // Refresh group data
        await _loadMembers();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('New invite code generated: $inviteCode'),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error generating invite code: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate invite code: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _copyInviteCode() async {
    if (widget.group.inviteCode != null) {
      await Clipboard.setData(ClipboardData(text: widget.group.inviteCode!));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invite code copied to clipboard'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _promoteMember(String targetUserId) async {
    try {
      await _groupService.promoteMember(
        groupId: widget.group.id,
        adminUserId: widget.currentUserId,
        targetUserId: targetUserId,
      );

      if (mounted) {
        await _loadMembers();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Member promoted to admin'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error promoting member: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to promote member: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _demoteMember(String targetUserId) async {
    try {
      await _groupService.demoteMember(
        groupId: widget.group.id,
        adminUserId: widget.currentUserId,
        targetUserId: targetUserId,
      );

      if (mounted) {
        await _loadMembers();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Admin demoted to member'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error demoting member: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to demote member: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _removeMember(String targetUserId, String targetUsername) async {
    // Show confirmation dialog
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
            'Are you sure you want to remove $targetUsername from the group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _groupService.removeMemberByAdmin(
        groupId: widget.group.id,
        adminUserId: widget.currentUserId,
        targetUserId: targetUserId,
        targetUsername: targetUsername,
      );

      if (mounted) {
        await _loadMembers();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$targetUsername removed from group'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error removing member: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove member: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredMembers {
    List<Map<String, dynamic>> filtered = _members;

    // Apply role filter
    if (_selectedFilter == 'admins') {
      filtered = filtered.where((m) => m['isAdmin'] == true).toList();
    } else if (_selectedFilter == 'members') {
      filtered = filtered.where((m) => m['isAdmin'] == false).toList();
    }

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((m) {
        final username = (m['username'] as String).toLowerCase();
        return username.contains(query);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = widget.group.isAdmin(widget.currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Members'),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withValues(alpha: 0.1),
              Colors.white,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            // Invite Code Card (only visible to admins)
            if (isAdmin) _buildInviteCodeCard(),

            // Search Bar
            if (_members.length > 5) _buildSearchBar(),

            // Filter Tabs
            _buildFilterTabs(),

            // Member Count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(
                    '${_filteredMembers.length} ${_filteredMembers.length == 1 ? 'member' : 'members'}',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Members List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredMembers.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: _loadMembers,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _filteredMembers.length,
                            itemBuilder: (context, index) {
                              final member = _filteredMembers[index];
                              return _buildMemberTile(member, isAdmin);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInviteCodeCard() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.link,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Invite Code',
                style: AppTheme.headline6.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.group.inviteCode != null) ...[
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatInviteCode(widget.group.inviteCode!),
                          style: AppTheme.headline4.copyWith(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _copyInviteCode,
                  icon: const Icon(Icons.copy),
                  tooltip: 'Copy code',
                  style: IconButton.styleFrom(
                    backgroundColor:
                        AppTheme.primaryColor.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _generateInviteCode,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Generate New Code'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ] else ...[
            ElevatedButton.icon(
              onPressed: _generateInviteCode,
              icon: const Icon(Icons.add_link),
              label: const Text('Generate Invite Code'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search members...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildFilterTab('All', 'all'),
          _buildFilterTab('Admins', 'admins'),
          _buildFilterTab('Members', 'members'),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, String value) {
    final bool isSelected = _selectedFilter == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = value;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.primaryGradient : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTheme.labelLarge.copyWith(
              color: isSelected ? Colors.white : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  void _viewMemberProfile(String userId) {
    Navigator.pushNamed(
      context,
      AppRouter.userProfileRoute,
      arguments: {'userId': userId},
    );
  }

  Widget _buildMemberTile(
      Map<String, dynamic> member, bool currentUserIsAdmin) {
    final bool isCurrentUser = member['userId'] == widget.currentUserId;
    final bool isCreator = member['isCreator'] == true;
    final bool isMemberAdmin = member['isAdmin'] == true;
    final bool isOnline = member['isOnline'] == true;
    final DateTime? lastSeen = member['lastSeen'] as DateTime?;

    return InkWell(
      onTap: () => _viewMemberProfile(member['userId']),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                child: Text(
                  member['username'].toString()[0].toUpperCase(),
                  style: AppTheme.headline6.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isOnline)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppTheme.successColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  member['username'],
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (isCreator)
                _buildRoleBadge('Creator', AppTheme.warningColor)
              else if (isMemberAdmin)
                _buildRoleBadge('Admin', AppTheme.primaryColor),
            ],
          ),
          subtitle: Text(
            isOnline
                ? 'Online'
                : lastSeen != null
                    ? _formatLastSeen(lastSeen)
                    : 'Offline',
            style: AppTheme.bodySmall.copyWith(
              color: isOnline ? AppTheme.successColor : Colors.grey[600],
            ),
          ),
          trailing: currentUserIsAdmin && !isCurrentUser && !isCreator
              ? PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    if (value == 'promote') {
                      _promoteMember(member['userId']);
                    } else if (value == 'demote') {
                      _demoteMember(member['userId']);
                    } else if (value == 'remove') {
                      _removeMember(member['userId'], member['username']);
                    }
                  },
                  itemBuilder: (context) => [
                    if (!isMemberAdmin)
                      const PopupMenuItem(
                        value: 'promote',
                        child: Row(
                          children: [
                            Icon(Icons.arrow_upward, size: 18),
                            SizedBox(width: 8),
                            Text('Promote to Admin'),
                          ],
                        ),
                      ),
                    if (isMemberAdmin)
                      const PopupMenuItem(
                        value: 'demote',
                        child: Row(
                          children: [
                            Icon(Icons.arrow_downward, size: 18),
                            SizedBox(width: 8),
                            Text('Demote to Member'),
                          ],
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'remove',
                      child: Row(
                        children: [
                          Icon(Icons.person_remove,
                              size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Remove from Group',
                              style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildRoleBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: AppTheme.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No members found',
            style: AppTheme.headline6.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters',
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  String _formatInviteCode(String code) {
    if (code.length == 6) {
      return '${code.substring(0, 3)}-${code.substring(3)}';
    }
    return code;
  }

  String _formatLastSeen(DateTime lastSeen) {
    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return 'Last seen ${lastSeen.day}/${lastSeen.month}';
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/group_service.dart';
import '../../services/social_service_firestore.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/social/online_status_widgets.dart';

/// Screen to invite friends to a group
class InviteFriendsToGroupScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const InviteFriendsToGroupScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<InviteFriendsToGroupScreen> createState() =>
      _InviteFriendsToGroupScreenState();
}

class _InviteFriendsToGroupScreenState
    extends State<InviteFriendsToGroupScreen> {
  final GroupService _groupService = GroupService();
  final SocialServiceFirestore _socialService = SocialServiceFirestore();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allFriends = [];
  List<Map<String, dynamic>> _filteredFriends = [];
  Set<String> _selectedFriends = {};
  Set<String> _currentMembers = {};
  Set<String> _pendingInvites = {};
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final userId = authProvider.user!.id;

      // Load friends, group members, and pending invites in parallel
      final results = await Future.wait([
        _socialService.getFriends(userId),
        _groupService.getGroupMembers(widget.groupId),
        _groupService.getGroupPendingInvites(widget.groupId),
      ]);

      final friends = results[0] as List<Map<String, dynamic>>;
      final members = results[1] as List<Map<String, dynamic>>;
      final invites = results[2] as List<GroupInvite>;

      setState(() {
        _allFriends = friends;
        _filteredFriends = friends;
        _currentMembers = members.map((m) => m['userId'] as String).toSet();
        _pendingInvites = invites.map((i) => i.inviteeId).toSet();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Failed to load friends: $e');
      }
    }
  }

  void _filterFriends(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredFriends = _allFriends;
      } else {
        _filteredFriends = _allFriends.where((friend) {
          final name = (friend['displayName'] as String).toLowerCase();
          final searchQuery = query.toLowerCase();
          return name.contains(searchQuery);
        }).toList();
      }
    });
  }

  Future<void> _sendInvites() async {
    if (_selectedFriends.isEmpty) {
      _showError('Please select at least one friend');
      return;
    }

    setState(() => _isSending = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final userId = authProvider.user!.id;
      int successCount = 0;
      int failCount = 0;

      for (final friendId in _selectedFriends) {
        try {
          await _groupService.sendGroupInvite(
            groupId: widget.groupId,
            inviterId: userId,
            inviteeId: friendId,
          );
          successCount++;
        } catch (e) {
          failCount++;
          print('Failed to invite $friendId: $e');
        }
      }

      if (mounted) {
        if (successCount > 0) {
          Navigator.pop(context, successCount);
          final message = failCount > 0
              ? 'Sent $successCount invite(s)! $failCount failed.'
              : 'Sent $successCount invite(s)!';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppTheme.successColor,
            ),
          );
        } else {
          _showError('Failed to send all invites');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        _showError('Failed to send invites: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text('Invite to ${widget.groupName}'),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          if (_selectedFriends.isNotEmpty)
            TextButton(
              onPressed: _isSending ? null : _sendInvites,
              child: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Send (${_selectedFriends.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterFriends,
              decoration: InputDecoration(
                hintText: 'Search friends...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterFriends('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          // Selection Counter
          if (_selectedFriends.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_selectedFriends.length} friend(s) selected',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() => _selectedFriends.clear()),
                    child: const Text('Clear All'),
                  ),
                ],
              ),
            ),

          // Friends List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredFriends.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filteredFriends.length,
                        itemBuilder: (context, index) {
                          return _buildFriendTile(_filteredFriends[index]);
                        },
                      ),
          ),
        ],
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
            _searchController.text.isEmpty
                ? 'No Friends Yet'
                : 'No Results Found',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchController.text.isEmpty
                ? 'Add friends to invite them to groups'
                : 'Try a different search term',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendTile(Map<String, dynamic> friend) {
    final userId = friend['userId'] as String;
    final displayName = friend['displayName'] as String;
    final photoUrl = friend['photoUrl'] as String?;

    final isAlreadyMember = _currentMembers.contains(userId);
    final hasPendingInvite = _pendingInvites.contains(userId);
    final isSelected = _selectedFriends.contains(userId);
    final isDisabled = isAlreadyMember || hasPendingInvite;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: UserAvatarWithStatus(
          userId: userId,
          photoUrl: photoUrl,
          displayName: displayName,
          radius: 24,
        ),
        title: Text(
          displayName,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: isDisabled ? Colors.grey : null,
          ),
        ),
        subtitle: isAlreadyMember
            ? const Text(
                'Already a member',
                style: TextStyle(color: Colors.grey),
              )
            : hasPendingInvite
                ? const Text(
                    'Invite pending',
                    style: TextStyle(color: Colors.orange),
                  )
                : null,
        trailing: isDisabled
            ? Icon(
                isAlreadyMember ? Icons.check_circle : Icons.schedule,
                color: isAlreadyMember ? AppTheme.successColor : Colors.orange,
              )
            : Checkbox(
                value: isSelected,
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _selectedFriends.add(userId);
                    } else {
                      _selectedFriends.remove(userId);
                    }
                  });
                },
                activeColor: AppTheme.primaryColor,
              ),
        onTap: isDisabled
            ? null
            : () {
                setState(() {
                  if (isSelected) {
                    _selectedFriends.remove(userId);
                  } else {
                    _selectedFriends.add(userId);
                  }
                });
              },
      ),
    );
  }
}

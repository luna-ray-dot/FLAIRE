import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../services/group_service.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/social/online_status_widgets.dart';

/// Screen to view and manage group invites
class GroupInvitesScreen extends StatefulWidget {
  const GroupInvitesScreen({super.key});

  @override
  State<GroupInvitesScreen> createState() => _GroupInvitesScreenState();
}

class _GroupInvitesScreenState extends State<GroupInvitesScreen>
    with SingleTickerProviderStateMixin {
  final GroupService _groupService = GroupService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) {
      return GradientScaffold(
        appBar: AppBar(title: const Text('Group Invites')),
        body: const Center(child: Text('Please log in')),
      );
    }

    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Group Invites'),
        backgroundColor: AppTheme.primaryColor,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Received', icon: Icon(Icons.inbox)),
            Tab(text: 'Sent', icon: Icon(Icons.send)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ReceivedInvitesTab(
            userId: authProvider.user!.id,
            groupService: _groupService,
          ),
          _SentInvitesTab(
            userId: authProvider.user!.id,
            groupService: _groupService,
          ),
        ],
      ),
    );
  }
}

/// Tab showing invites received by the user
class _ReceivedInvitesTab extends StatelessWidget {
  final String userId;
  final GroupService groupService;

  const _ReceivedInvitesTab({
    required this.userId,
    required this.groupService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('group_invites')
          .where('inviteeId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final invites = snapshot.data!.docs
            .map((doc) => GroupInvite.fromFirestore(
                  doc.id,
                  doc.data() as Map<String, dynamic>,
                ))
            .where((invite) => invite.isPending)
            .toList();

        if (invites.isEmpty) {
          return _buildEmptyState(
            icon: Icons.inbox_outlined,
            title: 'No Pending Invites',
            subtitle: 'You\'ll see group invitations here',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: invites.length,
          itemBuilder: (context, index) {
            return _ReceivedInviteCard(
              invite: invites[index],
              groupService: groupService,
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}

/// Card for a received invite
class _ReceivedInviteCard extends StatefulWidget {
  final GroupInvite invite;
  final GroupService groupService;

  const _ReceivedInviteCard({
    required this.invite,
    required this.groupService,
  });

  @override
  State<_ReceivedInviteCard> createState() => _ReceivedInviteCardState();
}

class _ReceivedInviteCardState extends State<_ReceivedInviteCard> {
  bool _isProcessing = false;

  Future<void> _acceptInvite() async {
    setState(() => _isProcessing = true);

    try {
      await widget.groupService.acceptGroupInvite(
        inviteId: widget.invite.id,
        userId: widget.invite.inviteeId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Joined group successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to accept: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _declineInvite() async {
    setState(() => _isProcessing = true);

    try {
      await widget.groupService.declineGroupInvite(
        inviteId: widget.invite.id,
        userId: widget.invite.inviteeId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invite declined'),
            backgroundColor: Colors.grey,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to decline: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _loadInviteData(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Card(
            child: ListTile(
              title: const Text('Loading...'),
              leading: CircularProgressIndicator(),
            ),
          );
        }

        final data = snapshot.data!;
        final group = data['group'] as StudyGroup?;
        final inviter = data['inviter'] as Map<String, dynamic>?;

        if (group == null || inviter == null) {
          return const SizedBox.shrink();
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Group Info
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundImage: group.imageUrl != null
                          ? CachedNetworkImageProvider(group.imageUrl!)
                          : null,
                      child: group.imageUrl == null
                          ? Text(group.name[0].toUpperCase())
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (group.description != null)
                            Text(
                              group.description!,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Inviter Info
                Row(
                  children: [
                    const Text('Invited by: ',
                        style: TextStyle(color: Colors.grey)),
                    UserAvatarWithStatus(
                      userId: widget.invite.inviterId,
                      photoUrl: inviter['photoUrl'] as String?,
                      displayName: inviter['displayName'] as String,
                      radius: 12,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      inviter['displayName'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Expiry Warning
                if (_getHoursUntilExpiry() < 24)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time, size: 16, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text(
                          'Expires in ${_getHoursUntilExpiry()}h',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Action Buttons
                if (_isProcessing)
                  const Center(child: CircularProgressIndicator())
                else
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _acceptInvite,
                          icon: const Icon(Icons.check),
                          label: const Text('Accept'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _declineInvite,
                          icon: const Icon(Icons.close),
                          label: const Text('Decline'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _getHoursUntilExpiry() {
    final now = DateTime.now();
    final diff = widget.invite.expiresAt.difference(now);
    return diff.inHours;
  }

  Future<Map<String, dynamic>> _loadInviteData() async {
    final group = await widget.groupService.getGroupInfo(widget.invite.groupId);
    final inviterDoc = await FirebaseFirestore.instance
        .collection('user_profiles')
        .doc(widget.invite.inviterId)
        .get();

    return {
      'group': group,
      'inviter': inviterDoc.data(),
    };
  }
}

/// Tab showing invites sent by the user
class _SentInvitesTab extends StatelessWidget {
  final String userId;
  final GroupService groupService;

  const _SentInvitesTab({
    required this.userId,
    required this.groupService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('group_invites')
          .where('inviterId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final invites = snapshot.data!.docs
            .map((doc) => GroupInvite.fromFirestore(
                  doc.id,
                  doc.data() as Map<String, dynamic>,
                ))
            .toList();

        if (invites.isEmpty) {
          return _buildEmptyState(
            icon: Icons.send_outlined,
            title: 'No Sent Invites',
            subtitle: 'Invite friends to your groups',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: invites.length,
          itemBuilder: (context, index) {
            return _SentInviteCard(invite: invites[index]);
          },
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}

/// Card for a sent invite
class _SentInviteCard extends StatelessWidget {
  final GroupInvite invite;

  const _SentInviteCard({required this.invite});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _loadInviteData(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Card(
            child: ListTile(
              title: const Text('Loading...'),
              leading: CircularProgressIndicator(),
            ),
          );
        }

        final data = snapshot.data!;
        final group = data['group'] as StudyGroup?;
        final invitee = data['invitee'] as Map<String, dynamic>?;

        if (group == null || invitee == null) {
          return const SizedBox.shrink();
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: invitee['photoUrl'] != null
                  ? CachedNetworkImageProvider(invitee['photoUrl'] as String)
                  : null,
              child: invitee['photoUrl'] == null
                  ? Text((invitee['displayName'] as String)[0].toUpperCase())
                  : null,
            ),
            title: Text(invitee['displayName'] as String),
            subtitle: Text('Invited to ${group.name}'),
            trailing: _buildStatusChip(),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip() {
    Color color;
    IconData icon;
    String label;

    switch (invite.status) {
      case InviteStatus.pending:
        if (invite.isExpired) {
          color = Colors.grey;
          icon = Icons.schedule;
          label = 'Expired';
        } else {
          color = Colors.orange;
          icon = Icons.schedule;
          label = 'Pending';
        }
        break;
      case InviteStatus.accepted:
        color = AppTheme.successColor;
        icon = Icons.check_circle;
        label = 'Accepted';
        break;
      case InviteStatus.rejected:
        color = AppTheme.errorColor;
        icon = Icons.cancel;
        label = 'Declined';
        break;
      case InviteStatus.expired:
        color = Colors.grey;
        icon = Icons.event_busy;
        label = 'Expired';
        break;
    }

    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      labelStyle: TextStyle(color: color, fontSize: 12),
      backgroundColor: color.withValues(alpha: 0.1),
    );
  }

  Future<Map<String, dynamic>> _loadInviteData() async {
    final groupDoc = await FirebaseFirestore.instance
        .collection('groups')
        .doc(invite.groupId)
        .get();

    final inviteeDoc = await FirebaseFirestore.instance
        .collection('user_profiles')
        .doc(invite.inviteeId)
        .get();

    StudyGroup? group;
    if (groupDoc.exists) {
      group = StudyGroup.fromFirestore(groupDoc.id, groupDoc.data()!);
    }

    return {
      'group': group,
      'invitee': inviteeDoc.data(),
    };
  }
}

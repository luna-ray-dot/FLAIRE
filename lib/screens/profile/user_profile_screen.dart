import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';
import '../../providers/gradient_theme_provider.dart';
import '../messages/direct_message_screen.dart';
import 'package:share_plus/share_plus.dart';
import '../../widgets/common/verified_badge.dart';

import '../../widgets/universal/gradient_scaffold.dart';
/// User Profile Screen
/// Shows detailed information about a user including:
/// - Profile picture and basic info
/// - Statistics (battles, wins, XP)
/// - Recent activity
/// - Friend status and actions
/// - Study groups in common
///
/// 🚀 PHASE 4.3: Integrated with Mentions System
class UserProfileScreen extends StatefulWidget {
  final String userId;
  final String? userName;

  const UserProfileScreen({
    super.key,
    required this.userId,
    this.userName,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  User? _user;
  bool _isFriend = false;
  bool _isPendingRequest = false;
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _commonGroups = [];
  List<Map<String, dynamic>> _recentActivity = [];
  List<Map<String, dynamic>> _achievements = [];
  List<Map<String, dynamic>> _friends = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      // Load user data
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();

      if (userDoc.exists) {
        _user = User.fromFirestore(userDoc);
      }

      // Load friendship status
      final currentUser = context.read<AuthProvider>().user;
      if (currentUser != null) {
        await _loadFriendshipStatus(currentUser.id);
        await _loadUserStats();
        await _loadCommonGroups(currentUser.id);
        await _loadRecentActivity();
        await _loadAchievements();
        await _loadFriends();
      }
    } catch (e) {
      Logger.error('Error loading user profile: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadFriendshipStatus(String currentUserId) async {
    try {
      // Check if already friends
      final friendDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('friends')
          .doc(widget.userId)
          .get();

      _isFriend = friendDoc.exists;

      // Check for pending friend request
      if (!_isFriend) {
        final requestDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .collection('friend_requests')
            .doc(currentUserId)
            .get();

        _isPendingRequest = requestDoc.exists;
      }
    } catch (e) {
      Logger.error('Error loading friendship status: $e');
    }
  }

  Future<void> _loadUserStats() async {
    try {
      // Load battle statistics
      final battlesQuery = await FirebaseFirestore.instance
          .collection('battles')
          .where('participants', arrayContains: widget.userId)
          .get();

      int totalBattles = battlesQuery.docs.length;
      int wins = 0;
      int totalXP = 0;

      for (var doc in battlesQuery.docs) {
        final data = doc.data();
        if (data['winnerId'] == widget.userId) {
          wins++;
        }
        if (data['participants'] != null) {
          final participants = data['participants'] as Map<String, dynamic>;
          if (participants[widget.userId] != null) {
            totalXP += (participants[widget.userId]['xpEarned'] as int?) ?? 0;
          }
        }
      }

      setState(() {
        _stats = {
          'totalBattles': totalBattles,
          'wins': wins,
          'losses': totalBattles - wins,
          'winRate': totalBattles > 0 ? (wins / totalBattles * 100) : 0,
          'totalXP': totalXP,
        };
      });
    } catch (e) {
      Logger.error('Error loading user stats: $e');
    }
  }

  Future<void> _loadCommonGroups(String currentUserId) async {
    try {
      // Get current user's groups
      final currentUserGroups = await FirebaseFirestore.instance
          .collection('study_groups')
          .where('members', arrayContains: currentUserId)
          .get();

      final currentUserGroupIds =
          currentUserGroups.docs.map((doc) => doc.id).toSet();

      // Get other user's groups
      final otherUserGroups = await FirebaseFirestore.instance
          .collection('study_groups')
          .where('members', arrayContains: widget.userId)
          .get();

      // Find common groups
      final common = <Map<String, dynamic>>[];
      for (var doc in otherUserGroups.docs) {
        if (currentUserGroupIds.contains(doc.id)) {
          common.add({
            'id': doc.id,
            'name': doc.data()['name'] ?? 'Unknown Group',
            'memberCount': (doc.data()['members'] as List?)?.length ?? 0,
          });
        }
      }

      setState(() {
        _commonGroups = common;
      });
    } catch (e) {
      Logger.error('Error loading common groups: $e');
    }
  }

  Future<void> _loadRecentActivity() async {
    try {
      // Load recent battles
      final battlesQuery = await FirebaseFirestore.instance
          .collection('battles')
          .where('participants', arrayContains: widget.userId)
          .orderBy('createdAt', descending: true)
          .limit(10)
          .get();

      final activities = <Map<String, dynamic>>[];

      for (var doc in battlesQuery.docs) {
        final data = doc.data();
        final isWinner = data['winnerId'] == widget.userId;

        activities.add({
          'type': 'battle',
          'title': isWinner ? 'Won a Battle!' : 'Battle Completed',
          'description': 'Subject: ${data['subject'] ?? 'Unknown'}',
          'timestamp': data['createdAt'],
          'icon': isWinner ? Icons.emoji_events : Icons.military_tech,
          'iconColor': isWinner ? Colors.yellow : Colors.blue,
        });
      }

      // Load recent study sessions (if available)
      try {
        final studyQuery = await FirebaseFirestore.instance
            .collection('study_sessions')
            .where('userId', isEqualTo: widget.userId)
            .orderBy('endTime', descending: true)
            .limit(5)
            .get();

        for (var doc in studyQuery.docs) {
          final data = doc.data();
          final duration = data['duration'] as int? ?? 0;

          activities.add({
            'type': 'study',
            'title': 'Study Session',
            'description':
                '${(duration ~/ 60)} minutes - ${data['subject'] ?? 'General'}',
            'timestamp': data['endTime'],
            'icon': Icons.menu_book,
            'iconColor': Colors.green,
          });
        }
      } catch (e) {
        Logger.warning('Study sessions not available: $e');
      }

      // Sort all activities by timestamp
      activities.sort((a, b) {
        final aTime = a['timestamp'] as Timestamp?;
        final bTime = b['timestamp'] as Timestamp?;
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

      setState(() {
        _recentActivity = activities.take(15).toList();
      });
    } catch (e) {
      Logger.error('Error loading recent activity: $e');
    }
  }

  Future<void> _loadAchievements() async {
    try {
      // Check if user has achievements collection
      final achievementsQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('achievements')
          .get();

      final achievementsList = <Map<String, dynamic>>[];

      // Add earned achievements
      for (var doc in achievementsQuery.docs) {
        final data = doc.data();
        achievementsList.add({
          'id': doc.id,
          'title': data['title'] ?? 'Achievement',
          'description': data['description'] ?? '',
          'icon': _getAchievementIcon(data['type'] as String?),
          'earnedAt': data['earnedAt'],
          'progress': 1.0,
          'isEarned': true,
        });
      }

      // Add default achievements if none exist
      if (achievementsList.isEmpty) {
        achievementsList.addAll([
          {
            'id': 'first_battle',
            'title': 'First Battle',
            'description': 'Complete your first battle',
            'icon': Icons.military_tech,
            'progress':
                _stats != null && _stats!['totalBattles'] > 0 ? 1.0 : 0.0,
            'isEarned': _stats != null && _stats!['totalBattles'] > 0,
          },
          {
            'id': 'first_win',
            'title': 'First Victory',
            'description': 'Win your first battle',
            'icon': Icons.emoji_events,
            'progress': _stats != null && _stats!['wins'] > 0 ? 1.0 : 0.0,
            'isEarned': _stats != null && _stats!['wins'] > 0,
          },
          {
            'id': 'battle_veteran',
            'title': 'Battle Veteran',
            'description': 'Complete 10 battles',
            'icon': Icons.shield,
            'progress': _stats != null
                ? (_stats!['totalBattles'] / 10).clamp(0.0, 1.0)
                : 0.0,
            'isEarned': _stats != null && _stats!['totalBattles'] >= 10,
          },
          {
            'id': 'champion',
            'title': 'Champion',
            'description': 'Win 5 battles',
            'icon': Icons.star,
            'progress':
                _stats != null ? (_stats!['wins'] / 5).clamp(0.0, 1.0) : 0.0,
            'isEarned': _stats != null && _stats!['wins'] >= 5,
          },
          {
            'id': 'xp_master',
            'title': 'XP Master',
            'description': 'Earn 1000 XP',
            'icon': Icons.trending_up,
            'progress': _stats != null
                ? (_stats!['totalXP'] / 1000).clamp(0.0, 1.0)
                : 0.0,
            'isEarned': _stats != null && _stats!['totalXP'] >= 1000,
          },
        ]);
      }

      setState(() {
        _achievements = achievementsList;
      });
    } catch (e) {
      Logger.error('Error loading achievements: $e');
    }
  }

  IconData _getAchievementIcon(String? type) {
    switch (type) {
      case 'battle':
        return Icons.military_tech;
      case 'win':
        return Icons.emoji_events;
      case 'study':
        return Icons.menu_book;
      case 'social':
        return Icons.people;
      default:
        return Icons.star;
    }
  }

  Future<void> _loadFriends() async {
    try {
      final friendsQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('friends')
          .get();

      final friendsList = <Map<String, dynamic>>[];

      for (var doc in friendsQuery.docs) {
        final friendId = doc.id;

        // Load friend's user data
        final friendDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(friendId)
            .get();

        if (friendDoc.exists) {
          final friendData = friendDoc.data()!;
          friendsList.add({
            'id': friendId,
            'name': friendData['displayName'] ?? 'Unknown',
            'email': friendData['email'] ?? '',
            'photo': friendData['profilePhoto'],
            'since': doc.data()['timestamp'],
          });
        }
      }

      setState(() {
        _friends = friendsList;
      });
    } catch (e) {
      Logger.error('Error loading friends: $e');
    }
  }

  Future<void> _sendFriendRequest() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    try {
      // Create friend request
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('friend_requests')
          .doc(currentUser.id)
          .set({
        'fromUserId': currentUser.id,
        'fromUserName': currentUser.displayName,
        'fromUserPhotoUrl': currentUser.profilePhoto,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      setState(() {
        _isPendingRequest = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Friend request sent!')),
        );
      }
    } catch (e) {
      Logger.error('Error sending friend request: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send friend request')),
        );
      }
    }
  }

  Future<void> _removeFriend() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Friend'),
        content:
            Text('Remove ${_user?.displayName ?? 'this user'} from friends?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Remove from both users' friend lists
      final batch = FirebaseFirestore.instance.batch();

      batch.delete(
        FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.id)
            .collection('friends')
            .doc(widget.userId),
      );

      batch.delete(
        FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .collection('friends')
            .doc(currentUser.id),
      );

      await batch.commit();

      setState(() {
        _isFriend = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Friend removed')),
        );
      }
    } catch (e) {
      Logger.error('Error removing friend: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to remove friend')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthProvider>().user;
    final isOwnProfile = currentUser?.id == widget.userId;
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _user == null
                  ? _buildErrorState()
                  : CustomScrollView(
                      slivers: [
                        _buildAppBar(isOwnProfile),
                        SliverToBoxAdapter(
                          child: Column(
                            children: [
                              _buildProfileHeader(isOwnProfile),
                              const SizedBox(height: 16),
                              if (!isOwnProfile) _buildActionButtons(),
                              const SizedBox(height: 16),
                              _buildStatsSection(),
                              const SizedBox(height: 16),
                              if (_commonGroups.isNotEmpty)
                                _buildCommonGroupsSection(),
                            ],
                          ),
                        ),
                        SliverFillRemaining(
                          child: _buildTabContent(),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.person_off, size: 64, color: Colors.white54),
          const SizedBox(height: 16),
          Text(
            'User not found',
            style: ResponsiveTypography.title1(context),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(bool isOwnProfile) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blue.withValues(alpha: 0.3),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
      title: Text(
        isOwnProfile ? 'My Profile' : _user?.displayName ?? 'User Profile',
        style: ResponsiveTypography.title1(context),
      ),
      actions: [
        if (!isOwnProfile)
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: _showMoreOptions,
          ),
      ],
    );
  }

  Widget _buildProfileHeader(bool isOwnProfile) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Profile Picture
          Hero(
            tag: 'profile_${widget.userId}',
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipOval(
                child: _user?.profilePhoto != null
                    ? CachedNetworkImage(
                        imageUrl: _user!.profilePhoto!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => _buildDefaultAvatar(),
                        errorWidget: (context, url, error) =>
                            _buildDefaultAvatar(),
                      )
                    : _buildDefaultAvatar(),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Display Name with Verified Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _user?.displayName ?? 'Unknown User',
                style: ResponsiveTypography.title1(context).copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
              if (_user?.isVerifiedCreator == true)
                const VerifiedBadge.xlarge(),
            ],
          ),
          const SizedBox(height: 4),

          // Email
          Text(
            _user?.email ?? '',
            style: ResponsiveTypography.body2(context).copyWith(
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildDefaultAvatar() {
    return Container(
      color: Colors.blue,
      child: Center(
        child: Text(
          (_user != null && _user!.displayName.isNotEmpty)
              ? _user!.displayName.substring(0, 1).toUpperCase()
              : '?',
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isFriend
                  ? _removeFriend
                  : _isPendingRequest
                      ? null
                      : _sendFriendRequest,
              icon: Icon(
                _isFriend
                    ? Icons.person_remove
                    : _isPendingRequest
                        ? Icons.hourglass_empty
                        : Icons.person_add,
              ),
              label: Text(
                _isFriend
                    ? 'Remove Friend'
                    : _isPendingRequest
                        ? 'Request Sent'
                        : 'Add Friend',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isFriend
                    ? Colors.red.withValues(alpha: 0.3)
                    : Colors.blue.withValues(alpha: 0.3),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () {
              // 🚀 Navigate to direct message screen
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DirectMessageScreen(
                    otherUserId: widget.userId,
                    otherUserName:
                        _user?.displayName ?? widget.userName ?? 'User',
                    otherUserPhoto: _user?.profilePhoto,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.message),
            label: const Text('Message'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    if (_stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistics',
              style: ResponsiveTypography.title2(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Battles',
                  _stats!['totalBattles'].toString(),
                  Icons.military_tech,
                  Colors.orange,
                ),
                _buildStatItem(
                  'Wins',
                  _stats!['wins'].toString(),
                  Icons.emoji_events,
                  Colors.yellow,
                ),
                _buildStatItem(
                  'Win Rate',
                  '${_stats!['winRate'].toStringAsFixed(0)}%',
                  Icons.trending_up,
                  Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: _buildStatItem(
                'Total XP',
                _stats!['totalXP'].toString(),
                Icons.stars,
                Colors.purple,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 32),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: ResponsiveTypography.title1(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: ResponsiveTypography.caption1(context).copyWith(
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildCommonGroupsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Groups in Common (${_commonGroups.length})',
              style: ResponsiveTypography.title2(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...(_commonGroups.take(3).map((group) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.group, color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          group['name'],
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Text(
                        '${group['memberCount']} members',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ))),
            if (_commonGroups.length > 3)
              TextButton(
                onPressed: () {
                  // Show all common groups
                },
                child: Text('Show all ${_commonGroups.length} groups'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: 'Activity'),
            Tab(text: 'Achievements'),
            Tab(text: 'Friends'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildActivityTab(),
              _buildAchievementsTab(),
              _buildFriendsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTab() {
    if (_recentActivity.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.history, size: 64, color: Colors.white54),
            const SizedBox(height: 16),
            Text(
              'No Recent Activity',
              style: ResponsiveTypography.title2(context).copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Activities will appear here',
              style: ResponsiveTypography.body2(context).copyWith(
                color: Colors.white54,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _recentActivity.length,
      itemBuilder: (context, index) {
        final activity = _recentActivity[index];
        final timestamp = activity['timestamp'] as Timestamp?;
        final timeAgo =
            timestamp != null ? _formatTimeAgo(timestamp.toDate()) : 'Recently';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      (activity['iconColor'] as Color).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  activity['icon'] as IconData,
                  color: activity['iconColor'] as Color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity['title'],
                      style: ResponsiveTypography.body1(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activity['description'],
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                timeAgo,
                style: ResponsiveTypography.caption1(context).copyWith(
                  color: Colors.white54,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 7) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildAchievementsTab() {
    if (_achievements.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 64, color: Colors.white54),
            const SizedBox(height: 16),
            Text(
              'No Achievements Yet',
              style: ResponsiveTypography.title2(context).copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete battles to earn achievements',
              style: ResponsiveTypography.body2(context).copyWith(
                color: Colors.white54,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.0,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _achievements.length,
      itemBuilder: (context, index) {
        final achievement = _achievements[index];
        final isEarned = achievement['isEarned'] as bool;
        final progress = achievement['progress'] as double;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isEarned
                ? Colors.yellow.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEarned
                  ? Colors.yellow.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.2),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                achievement['icon'] as IconData,
                size: 48,
                color: isEarned ? Colors.yellow : Colors.white54,
              ),
              const SizedBox(height: 12),
              Text(
                achievement['title'],
                textAlign: TextAlign.center,
                style: ResponsiveTypography.body1(context).copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                achievement['description'],
                textAlign: TextAlign.center,
                style: ResponsiveTypography.caption1(context).copyWith(
                  color: Colors.white70,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (!isEarned) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.yellow),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: Colors.white54,
                  ),
                ),
              ],
              if (isEarned && achievement['earnedAt'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Earned ${_formatTimeAgo((achievement['earnedAt'] as Timestamp).toDate())}',
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: Colors.yellow,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildFriendsTab() {
    if (_friends.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.people, size: 64, color: Colors.white54),
            const SizedBox(height: 16),
            Text(
              'No Friends Yet',
              style: ResponsiveTypography.title2(context).copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add friends to see them here',
              style: ResponsiveTypography.body2(context).copyWith(
                color: Colors.white54,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _friends.length,
      itemBuilder: (context, index) {
        final friend = _friends[index];
        final since = friend['since'] as Timestamp?;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              // Friend avatar
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: ClipOval(
                  child: friend['photo'] != null
                      ? CachedNetworkImage(
                          imageUrl: friend['photo'],
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              _buildFriendAvatar(friend['name']),
                          errorWidget: (context, url, error) =>
                              _buildFriendAvatar(friend['name']),
                        )
                      : _buildFriendAvatar(friend['name']),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      friend['name'],
                      style: ResponsiveTypography.body1(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      since != null
                          ? 'Friends since ${_formatTimeAgo(since.toDate())}'
                          : 'Friends',
                      style: ResponsiveTypography.caption1(context).copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chat, color: Colors.white),
                onPressed: () {
                  // Navigate to direct message
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DirectMessageScreen(
                        otherUserId: friend['id'],
                        otherUserName: friend['name'],
                        otherUserPhoto: friend['photo'],
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.person, color: Colors.white),
                onPressed: () {
                  // Navigate to friend's profile
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UserProfileScreen(
                        userId: friend['id'],
                        userName: friend['name'],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFriendAvatar(String name) {
    return Container(
      color: Colors.blue,
      child: Center(
        child: Text(
          name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.block),
              title: const Text('Block User'),
              onTap: () {
                Navigator.pop(context);
                _blockUser();
              },
            ),
            ListTile(
              leading: const Icon(Icons.report),
              title: const Text('Report User'),
              onTap: () {
                Navigator.pop(context);
                _reportUser();
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share Profile'),
              onTap: () {
                Navigator.pop(context);
                _shareProfile();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _blockUser() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text(
          'Are you sure you want to block ${_user?.displayName ?? 'this user'}? '
          'They will not be able to message you or see your activity.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Add to blocked users list
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.id)
          .collection('blocked_users')
          .doc(widget.userId)
          .set({
        'blockedUserId': widget.userId,
        'blockedUserName': _user?.displayName ?? 'Unknown',
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Remove from friends if they are friends
      if (_isFriend) {
        final batch = FirebaseFirestore.instance.batch();

        batch.delete(
          FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.id)
              .collection('friends')
              .doc(widget.userId),
        );

        batch.delete(
          FirebaseFirestore.instance
              .collection('users')
              .doc(widget.userId)
              .collection('friends')
              .doc(currentUser.id),
        );

        await batch.commit();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_user?.displayName ?? 'User'} has been blocked'),
          ),
        );
        Navigator.pop(context); // Go back to previous screen
      }
    } catch (e) {
      Logger.error('Error blocking user: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to block user')),
        );
      }
    }
  }

  Future<void> _reportUser() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    final reasons = [
      'Spam or misleading',
      'Harassment or bullying',
      'Inappropriate content',
      'Impersonation',
      'Other',
    ];

    String? selectedReason;
    final TextEditingController detailsController = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Report User'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why are you reporting ${_user?.displayName ?? 'this user'}?',
                  style: ResponsiveTypography.body2(context),
                ),
                const SizedBox(height: 16),
                // Use RadioGroup to manage radio buttons (Flutter 3.32+)
                RadioGroup<String>(
                  groupValue: selectedReason,
                  onChanged: (value) {
                    setState(() => selectedReason = value);
                  },
                  child: Column(
                    children: reasons
                        .map((reason) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Radio<String>(value: reason),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() => selectedReason = reason);
                                      },
                                      child: Text(
                                        reason,
                                        style:
                                            ResponsiveTypography.body2(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: detailsController,
                  decoration: const InputDecoration(
                    labelText: 'Additional details (optional)',
                    hintText: 'Provide more information...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: selectedReason != null
                  ? () => Navigator.pop(context, true)
                  : null,
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );

    if (confirm != true || selectedReason == null) {
      detailsController.dispose();
      return;
    }

    try {
      // Create report
      await FirebaseFirestore.instance.collection('user_reports').add({
        'reportedUserId': widget.userId,
        'reportedUserName': _user?.displayName ?? 'Unknown',
        'reportedByUserId': currentUser.id,
        'reportedByUserName': currentUser.displayName,
        'reason': selectedReason,
        'details': detailsController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Report submitted. Thank you for helping keep our community safe.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error reporting user: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit report')),
        );
      }
    } finally {
      detailsController.dispose();
    }
  }

  Future<void> _shareProfile() async {
    try {
      // Create shareable profile link
      final profileUrl = 'https://flaire.app/profile/${widget.userId}';
      final shareText =
          'Check out ${_user?.displayName ?? 'this user'}\'s profile on FLAIRE!\n$profileUrl';

      // Use share_plus package to share
      await Share.share(
        shareText,
        subject: '${_user?.displayName ?? 'User'} on FLAIRE',
      );
    } catch (e) {
      Logger.error('Error sharing profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to share profile')),
        );
      }
    }
  }
}

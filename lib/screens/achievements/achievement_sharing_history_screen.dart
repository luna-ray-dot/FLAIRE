import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/achievement_sharing_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

/// Screen showing user's achievement sharing history and statistics
class AchievementSharingHistoryScreen extends StatefulWidget {
  const AchievementSharingHistoryScreen({super.key});

  @override
  State<AchievementSharingHistoryScreen> createState() =>
      _AchievementSharingHistoryScreenState();
}

class _AchievementSharingHistoryScreenState
    extends State<AchievementSharingHistoryScreen>
    with SingleTickerProviderStateMixin {
  final AchievementSharingService _sharingService = AchievementSharingService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in')),
      );
    }

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Sharing History',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'All', icon: Icon(Icons.list)),
            Tab(text: 'Shared', icon: Icon(Icons.share)),
            Tab(text: 'Challenges', icon: Icon(Icons.sports_esports)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAllTab(user.id),
          _buildSharedTab(user.id),
          _buildChallengesTab(user.id),
        ],
      ),
    );
  }

  Widget _buildAllTab(String userId) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _sharingService.watchUserShares(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState(
            icon: Icons.history,
            title: 'No Sharing History',
            subtitle: 'Start sharing your achievements with friends!',
          );
        }

        final shares = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: shares.length,
          itemBuilder: (context, index) {
            final share = shares[index];
            return _buildShareCard(share);
          },
        );
      },
    );
  }

  Widget _buildSharedTab(String userId) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _sharingService.watchUserShares(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData) {
          return _buildEmptyState(
            icon: Icons.share,
            title: 'No Shares Yet',
            subtitle: 'Share your achievements to see them here',
          );
        }

        final shares = snapshot.data!
            .where((s) =>
                s['shareType'] == 'text' ||
                s['shareType'] == 'activity_feed' ||
                s['shareType'] == 'friends')
            .toList();

        if (shares.isEmpty) {
          return _buildEmptyState(
            icon: Icons.share,
            title: 'No Shares Yet',
            subtitle: 'Share your achievements to see them here',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: shares.length,
          itemBuilder: (context, index) => _buildShareCard(shares[index]),
        );
      },
    );
  }

  Widget _buildChallengesTab(String userId) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _sharingService.watchUserShares(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData) {
          return _buildEmptyState(
            icon: Icons.sports_esports,
            title: 'No Challenges',
            subtitle: 'Challenge friends to unlock achievements!',
          );
        }

        final challenges =
            snapshot.data!.where((s) => s['shareType'] == 'challenge').toList();

        if (challenges.isEmpty) {
          return _buildEmptyState(
            icon: Icons.sports_esports,
            title: 'No Challenges',
            subtitle: 'Challenge friends to unlock achievements!',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: challenges.length,
          itemBuilder: (context, index) => _buildShareCard(challenges[index]),
        );
      },
    );
  }

  Widget _buildShareCard(Map<String, dynamic> share) {
    final shareType = share['shareType'] ?? '';
    final recipientCount = share['recipientCount'] ?? 0;
    final sharedAt = share['sharedAt'];

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _getShareTypeIcon(shareType),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getShareTypeTitle(shareType),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (recipientCount > 0)
                        Text(
                          'Shared with $recipientCount ${recipientCount == 1 ? 'person' : 'people'}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                if (sharedAt != null)
                  Text(
                    _formatTimeAgo(sharedAt.toDate()),
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Achievement ID: ${share['achievementId'] ?? 'Unknown'}',
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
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

  Widget _getShareTypeIcon(String shareType) {
    IconData icon;
    Color color;

    switch (shareType) {
      case 'text':
        icon = Icons.ios_share;
        color = Colors.green;
        break;
      case 'activity_feed':
        icon = Icons.feed;
        color = Colors.blue;
        break;
      case 'friends':
        icon = Icons.people;
        color = Colors.purple;
        break;
      case 'challenge':
        icon = Icons.sports_esports;
        color = Colors.orange;
        break;
      default:
        icon = Icons.share;
        color = Colors.grey;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  String _getShareTypeTitle(String shareType) {
    switch (shareType) {
      case 'text':
        return 'Shared via Apps';
      case 'activity_feed':
        return 'Shared to Feed';
      case 'friends':
        return 'Shared with Friends';
      case 'challenge':
        return 'Friend Challenge';
      default:
        return 'Shared';
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '${weeks}w ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '${months}mo ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '${years}y ago';
    }
  }
}

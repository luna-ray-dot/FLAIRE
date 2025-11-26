import 'package:flutter/material.dart';
import '../../models/dashboard_widget_data.dart';
import '../../navigation/app_router.dart';

/// 🆕 Friend Activity Feed Widget
/// Displays recent friend activities (battles, study sessions, achievements)
class FriendActivityFeedWidget extends StatelessWidget {
  final List<FriendActivityWidgetData> activities;
  final VoidCallback? onViewAll;
  final Function(String userId)? onUserTap;

  const FriendActivityFeedWidget({
    super.key,
    required this.activities,
    this.onViewAll,
    this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.people,
                    color: Theme.of(context).primaryColor, size: 24),
                const SizedBox(width: 10),
                const Text(
                  'Friend Activity',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (onViewAll != null)
                  TextButton(
                    onPressed: onViewAll,
                    child: const Text('View All'),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Activity list
            ...activities
                .take(5)
                .map((activity) => _buildActivityItem(context, activity)),
          ],
        ),
      ),
    );
  }

  void _navigateToUserProfile(BuildContext context, String userId) {
    if (onUserTap != null) {
      onUserTap!(userId);
    } else {
      Navigator.pushNamed(
        context,
        AppRouter.userProfileRoute,
        arguments: {'userId': userId},
      );
    }
  }

  Widget _buildActivityItem(
      BuildContext context, FriendActivityWidgetData activity) {
    return InkWell(
      onTap: () => _navigateToUserProfile(context, activity.friendId),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar with activity icon badge
            Stack(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: activity.friendAvatarUrl.isNotEmpty
                      ? NetworkImage(activity.friendAvatarUrl)
                      : null,
                  child: activity.friendAvatarUrl.isEmpty
                      ? Text(
                          activity.friendUsername[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: activity.getActivityColor(),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      activity.getActivityIcon(),
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            // Activity content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Username and time
                  Row(
                    children: [
                      Text(
                        activity.friendUsername,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        activity.getTimeAgoText(),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Description
                  Text(
                    activity.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[800],
                    ),
                  ),

                  // Metadata (if available)
                  if (activity.metadata.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildMetadata(context, activity),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadata(
      BuildContext context, FriendActivityWidgetData activity) {
    switch (activity.activityType) {
      case 'battle_won':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.amber[50],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.amber[200]!),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star, size: 14, color: Colors.amber[700]),
              const SizedBox(width: 4),
              Text(
                '+${activity.metadata['xp'] ?? 0} XP',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber[900],
                ),
              ),
              if (activity.metadata.containsKey('subject')) ...[
                const SizedBox(width: 8),
                Text(
                  '• ${activity.metadata['subject']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ],
          ),
        );

      case 'level_up':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.purple[50],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.purple[200]!),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star, size: 14, color: Colors.purple[700]),
              const SizedBox(width: 4),
              Text(
                'Level ${activity.metadata['level'] ?? '?'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple[900],
                ),
              ),
            ],
          ),
        );

      case 'achievement':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.military_tech, size: 14, color: Colors.green[700]),
              const SizedBox(width: 4),
              Text(
                activity.metadata['achievementName'] ?? 'Achievement',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[900],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );

      case 'study_session':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer, size: 14, color: Colors.blue[700]),
              const SizedBox(width: 4),
              Text(
                '${activity.metadata['duration'] ?? 0} min',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[900],
                ),
              ),
            ],
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }
}

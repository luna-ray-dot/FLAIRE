import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Widget that displays real-time online status badge
/// Shows green dot when user is online, gray when offline
class OnlineStatusBadge extends StatelessWidget {
  final String userId;
  final double size;
  final Color? onlineColor;
  final Color? offlineColor;

  const OnlineStatusBadge({
    super.key,
    required this.userId,
    this.size = 14,
    this.onlineColor,
    this.offlineColor,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        bool isOnline = false;

        if (snapshot.hasData && snapshot.data != null) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          isOnline = data?['isOnline'] ?? false;
        }

        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isOnline
                ? (onlineColor ?? const Color(0xFF4CAF50))
                : (offlineColor ?? Colors.grey),
            border: Border.all(
              color: Theme.of(context).cardColor,
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

/// Widget that displays last seen time for offline users
class LastSeenText extends StatelessWidget {
  final String userId;
  final TextStyle? style;

  const LastSeenText({
    super.key,
    required this.userId,
    this.style,
  });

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
      return 'Long time ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final isOnline = data?['isOnline'] ?? false;

        if (isOnline) {
          return Text(
            'Online',
            style: style?.copyWith(color: const Color(0xFF4CAF50)) ??
                TextStyle(
                  fontSize: 12,
                  color: const Color(0xFF4CAF50),
                ),
          );
        }

        final lastSeenTimestamp = data?['lastSeen'] as Timestamp?;
        if (lastSeenTimestamp == null) {
          return Text(
            'Offline',
            style: style?.copyWith(color: Colors.grey) ??
                const TextStyle(fontSize: 12, color: Colors.grey),
          );
        }

        final lastSeen = lastSeenTimestamp.toDate();
        return Text(
          _formatLastSeen(lastSeen),
          style: style?.copyWith(color: Colors.grey) ??
              const TextStyle(fontSize: 12, color: Colors.grey),
        );
      },
    );
  }
}

/// Combined widget with avatar, online badge, and last seen
class UserAvatarWithStatus extends StatelessWidget {
  final String userId;
  final String? photoUrl;
  final String displayName;
  final double radius;
  final bool showLastSeen;

  const UserAvatarWithStatus({
    super.key,
    required this.userId,
    this.photoUrl,
    required this.displayName,
    this.radius = 30,
    this.showLastSeen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: radius,
              backgroundImage:
                  photoUrl != null ? NetworkImage(photoUrl!) : null,
              child: photoUrl == null
                  ? Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : '?',
                      style: TextStyle(fontSize: radius * 0.6),
                    )
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: OnlineStatusBadge(
                userId: userId,
                size: radius * 0.4,
              ),
            ),
          ],
        ),
        if (showLastSeen) ...[
          const SizedBox(height: 4),
          LastSeenText(
            userId: userId,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ],
    );
  }
}

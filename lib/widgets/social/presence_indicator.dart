import 'package:flutter/material.dart';
import '../../providers/social_provider.dart';
import 'package:provider/provider.dart';

/// Presence Indicator Widget
/// Shows online/offline/away status with animated dot
class PresenceIndicator extends StatelessWidget {
  final String userId;
  final double size;
  final bool showBorder;

  const PresenceIndicator({
    super.key,
    required this.userId,
    this.size = 12,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<SocialProvider>(
      builder: (context, socialProvider, child) {
        // Check cached presence first from friendPresences map
        final presence = socialProvider.friendPresences[userId];

        return _PresenceDot(
          status: presence?.status ?? PresenceStatus.offline,
          size: size,
          showBorder: showBorder,
        );
      },
    );
  }
}

/// Animated presence dot
class _PresenceDot extends StatefulWidget {
  final PresenceStatus status;
  final double size;
  final bool showBorder;

  const _PresenceDot({
    required this.status,
    required this.size,
    required this.showBorder,
  });

  @override
  State<_PresenceDot> createState() => _PresenceDotState();
}

class _PresenceDotState extends State<_PresenceDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.status == PresenceStatus.online) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_PresenceDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == PresenceStatus.online &&
        !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (widget.status != PresenceStatus.online &&
        _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor();

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: widget.showBorder
                ? Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 2,
                  )
                : null,
            boxShadow: widget.status == PresenceStatus.online
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: widget.size * (_pulseAnimation.value - 1) * 5,
                      spreadRadius:
                          widget.size * (_pulseAnimation.value - 1) * 0.5,
                    ),
                  ]
                : null,
          ),
        );
      },
    );
  }

  Color _getStatusColor() {
    switch (widget.status) {
      case PresenceStatus.online:
        return Colors.green;
      case PresenceStatus.away:
        return Colors.amber;
      case PresenceStatus.studying:
        return Colors.blue;
      case PresenceStatus.inBattle:
        return Colors.purple;
      case PresenceStatus.offline:
        return Colors.grey;
    }
  }
}

/// Presence Status Label
/// Shows status text with icon
class PresenceStatusLabel extends StatelessWidget {
  final String userId;
  final bool showIcon;

  const PresenceStatusLabel({
    super.key,
    required this.userId,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<SocialProvider>(
      builder: (context, socialProvider, child) {
        final presence = socialProvider.friendPresences[userId];
        final status = presence?.status ?? PresenceStatus.offline;

        String label = 'Offline';
        IconData icon = Icons.circle_outlined;
        Color color = Colors.grey;

        switch (status) {
          case PresenceStatus.online:
            label = 'Online';
            icon = Icons.circle;
            color = Colors.green;
            break;
          case PresenceStatus.away:
            label = 'Away';
            icon = Icons.schedule;
            color = Colors.amber;
            break;
          case PresenceStatus.studying:
            label = 'Studying';
            icon = Icons.menu_book;
            color = Colors.blue;
            break;
          case PresenceStatus.inBattle:
            label = 'In Battle';
            icon = Icons.sports_esports;
            color = Colors.purple;
            break;
          case PresenceStatus.offline:
            final lastSeen = presence?.lastSeen;
            label = lastSeen != null ? _formatLastSeen(lastSeen) : 'Offline';
            icon = Icons.circle_outlined;
            color = Colors.grey;
            break;
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              Icon(icon, color: color, size: 12),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatLastSeen(DateTime lastSeen) {
    final now = DateTime.now();
    final diff = now.difference(lastSeen);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return 'Long time ago';
  }
}

/// Avatar with presence indicator overlay
class AvatarWithPresence extends StatelessWidget {
  final String userId;
  final String? avatarUrl;
  final String? displayName;
  final double size;

  const AvatarWithPresence({
    super.key,
    required this.userId,
    this.avatarUrl,
    this.displayName,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Avatar
        CircleAvatar(
          radius: size / 2,
          backgroundColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
          backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null,
          child: avatarUrl == null
              ? Text(
                  (displayName?.isNotEmpty == true ? displayName![0] : '?')
                      .toUpperCase(),
                  style: TextStyle(
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                )
              : null,
        ),

        // Presence indicator
        Positioned(
          right: 0,
          bottom: 0,
          child: PresenceIndicator(
            userId: userId,
            size: size * 0.3,
            showBorder: true,
          ),
        ),
      ],
    );
  }
}

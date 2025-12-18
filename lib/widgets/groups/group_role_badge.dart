import 'package:flutter/material.dart';
import '../../services/group_service.dart';

/// Widget to display a role badge for group members
class GroupRoleBadge extends StatelessWidget {
  const GroupRoleBadge({
    super.key,
    required this.role,
    this.size = BadgeSize.normal,
    this.showIcon = true,
  });

  final GroupRole role;
  final BadgeSize size;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final color = _getRoleColor();
    final iconData = _getRoleIcon();
    final displayName = _getRoleDisplayName();

    final fontSize = size == BadgeSize.small ? 10.0 : 12.0;
    final iconSize = size == BadgeSize.small ? 12.0 : 14.0;
    final padding = size == BadgeSize.small
        ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
        : const EdgeInsets.symmetric(horizontal: 8, vertical: 4);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              iconData,
              size: iconSize,
              color: color,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            displayName,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getRoleColor() {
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

  IconData _getRoleIcon() {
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

  String _getRoleDisplayName() {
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
}

/// Size options for role badges
enum BadgeSize {
  small,
  normal,
}

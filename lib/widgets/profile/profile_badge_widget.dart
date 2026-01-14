import 'package:flutter/material.dart';
import '../../models/achievement.dart';
import '../../theme/app_theme.dart';

/// Visual badge representation for achievements displayed on profiles
class ProfileBadge extends StatelessWidget {
  final Achievement achievement;
  final BadgeSize size;
  final bool showLabel;
  final bool isLocked;
  final VoidCallback? onTap;

  const ProfileBadge({
    super.key,
    required this.achievement,
    this.size = BadgeSize.medium,
    this.showLabel = true,
    this.isLocked = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dimensions = _getBadgeDimensions();

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Badge icon
          Container(
            width: dimensions.iconSize,
            height: dimensions.iconSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isLocked
                  ? LinearGradient(
                      colors: [Colors.grey[400]!, Colors.grey[600]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : _getBadgeGradient(),
              boxShadow: isLocked
                  ? []
                  : [
                      BoxShadow(
                        color: _getBadgeColor().withValues(alpha: 0.3),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
              border: Border.all(
                color: isLocked ? Colors.grey[300]! : Colors.white,
                width: dimensions.borderWidth,
              ),
            ),
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    _getBadgeIcon(),
                    size: dimensions.iconInnerSize,
                    color: isLocked ? Colors.grey[600] : Colors.white,
                  ),
                  if (isLocked)
                    Icon(
                      Icons.lock,
                      size: dimensions.iconInnerSize * 0.5,
                      color: Colors.grey[700],
                    ),
                ],
              ),
            ),
          ),

          // Badge label
          if (showLabel) ...[
            SizedBox(height: dimensions.labelSpacing),
            SizedBox(
              width: dimensions.iconSize,
              child: Text(
                achievement.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: dimensions.labelFontSize,
                  fontWeight: FontWeight.w600,
                  color: isLocked ? Colors.grey[600] : Colors.black87,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  _BadgeDimensions _getBadgeDimensions() {
    switch (size) {
      case BadgeSize.small:
        return _BadgeDimensions(
          iconSize: 40,
          iconInnerSize: 20,
          borderWidth: 2,
          labelFontSize: 10,
          labelSpacing: 4,
        );
      case BadgeSize.medium:
        return _BadgeDimensions(
          iconSize: 60,
          iconInnerSize: 30,
          borderWidth: 3,
          labelFontSize: 12,
          labelSpacing: 6,
        );
      case BadgeSize.large:
        return _BadgeDimensions(
          iconSize: 80,
          iconInnerSize: 40,
          borderWidth: 4,
          labelFontSize: 14,
          labelSpacing: 8,
        );
      case BadgeSize.xlarge:
        return _BadgeDimensions(
          iconSize: 120,
          iconInnerSize: 60,
          borderWidth: 5,
          labelFontSize: 16,
          labelSpacing: 12,
        );
    }
  }

  LinearGradient _getBadgeGradient() {
    final color = _getBadgeColor();
    return LinearGradient(
      colors: [
        color.withValues(alpha: 0.8),
        color,
        color.withValues(alpha: 0.6),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  Color _getBadgeColor() {
    // Use difficulty as tier (1-5 scale)
    switch (achievement.difficulty) {
      case 1:
        return const Color(0xFFCD7F32); // Bronze - Easy
      case 2:
        return const Color(0xFFC0C0C0); // Silver - Normal
      case 3:
        return const Color(0xFFFFD700); // Gold - Hard
      case 4:
        return const Color(0xFFE5E4E2); // Platinum - Very Hard
      case 5:
        return const Color(0xFFFF6B35); // Legendary - Expert
      default:
        return AppTheme.primaryColor;
    }
  }

  IconData _getBadgeIcon() {
    // Use category string to determine icon
    switch (achievement.category.toLowerCase()) {
      case 'study':
      case 'learning':
        return Icons.school;
      case 'social':
      case 'friend':
        return Icons.people;
      case 'mastery':
      case 'master':
        return Icons.emoji_events;
      case 'streak':
      case 'daily':
        return Icons.local_fire_department;
      case 'marketplace':
      case 'shop':
        return Icons.shopping_bag;
      case 'battle':
      case 'combat':
        return Icons.sports_esports;
      case 'contribution':
      case 'creator':
        return Icons.volunteer_activism;
      case 'special':
      case 'event':
        return Icons.star;
      default:
        return Icons.emoji_events;
    }
  }
}

class _BadgeDimensions {
  final double iconSize;
  final double iconInnerSize;
  final double borderWidth;
  final double labelFontSize;
  final double labelSpacing;

  _BadgeDimensions({
    required this.iconSize,
    required this.iconInnerSize,
    required this.borderWidth,
    required this.labelFontSize,
    required this.labelSpacing,
  });
}

enum BadgeSize {
  small,
  medium,
  large,
  xlarge,
}

/// Horizontal scrollable badge showcase for profile display
class ProfileBadgeShowcase extends StatelessWidget {
  final List<Achievement> achievements;
  final int maxDisplay;
  final VoidCallback? onViewAll;

  const ProfileBadgeShowcase({
    super.key,
    required this.achievements,
    this.maxDisplay = 5,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final displayAchievements = achievements.take(maxDisplay).toList();

    if (displayAchievements.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Badges',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (achievements.length > maxDisplay && onViewAll != null)
              TextButton(
                onPressed: onViewAll,
                child: Text('View All (${achievements.length})'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: displayAchievements.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: ProfileBadge(
                  achievement: displayAchievements[index],
                  size: BadgeSize.medium,
                  showLabel: true,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.emoji_events, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text(
            'No badges yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Complete achievements to earn badges',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid view of badges for badge collection screen
class BadgeGrid extends StatelessWidget {
  final List<Achievement> achievements;
  final List<Achievement> lockedAchievements;
  final Function(Achievement) onBadgeTap;
  final bool showLocked;

  const BadgeGrid({
    super.key,
    required this.achievements,
    this.lockedAchievements = const [],
    required this.onBadgeTap,
    this.showLocked = true,
  });

  @override
  Widget build(BuildContext context) {
    final allAchievements = [
      ...achievements,
      if (showLocked) ...lockedAchievements,
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.8,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: allAchievements.length,
      itemBuilder: (context, index) {
        final achievement = allAchievements[index];
        final isLocked = lockedAchievements.contains(achievement);

        return ProfileBadge(
          achievement: achievement,
          size: BadgeSize.medium,
          showLabel: true,
          isLocked: isLocked,
          onTap: () => onBadgeTap(achievement),
        );
      },
    );
  }
}

/// Badge tier indicator with color and label based on difficulty
class BadgeTierIndicator extends StatelessWidget {
  final int difficulty; // 1-5 scale
  final double size;

  const BadgeTierIndicator({
    super.key,
    required this.difficulty,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: size * 0.5,
        vertical: size * 0.25,
      ),
      decoration: BoxDecoration(
        color: _getTierColor().withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(size * 0.5),
        border: Border.all(color: _getTierColor(), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getTierIcon(),
            size: size * 0.8,
            color: _getTierColor(),
          ),
          SizedBox(width: size * 0.2),
          Text(
            _getTierLabel(),
            style: TextStyle(
              fontSize: size * 0.6,
              fontWeight: FontWeight.bold,
              color: _getTierColor(),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTierColor() {
    switch (difficulty) {
      case 1:
        return const Color(0xFFCD7F32); // Bronze
      case 2:
        return const Color(0xFF808080); // Silver
      case 3:
        return const Color(0xFFFFD700); // Gold
      case 4:
        return const Color(0xFF7F7F7F); // Platinum
      case 5:
        return const Color(0xFFFF6B35); // Legendary
      default:
        return Colors.grey;
    }
  }

  IconData _getTierIcon() {
    switch (difficulty) {
      case 1:
      case 2:
      case 3:
        return Icons.emoji_events;
      case 4:
        return Icons.workspace_premium;
      case 5:
        return Icons.stars;
      default:
        return Icons.emoji_events;
    }
  }

  String _getTierLabel() {
    switch (difficulty) {
      case 1:
        return 'BRONZE';
      case 2:
        return 'SILVER';
      case 3:
        return 'GOLD';
      case 4:
        return 'PLATINUM';
      case 5:
        return 'LEGENDARY';
      default:
        return 'COMMON';
    }
  }
}

/// Badge progress indicator for achievements in progress
class BadgeProgressIndicator extends StatelessWidget {
  final Achievement achievement;
  final int currentProgress;
  final int targetProgress;

  const BadgeProgressIndicator({
    super.key,
    required this.achievement,
    required this.currentProgress,
    required this.targetProgress,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (currentProgress / targetProgress).clamp(0.0, 1.0);
    final percentage = (progress * 100).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              achievement.title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '$percentage%',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(
              AppTheme.primaryColor,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$currentProgress / $targetProgress',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

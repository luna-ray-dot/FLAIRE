import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/design/design_tokens.dart';
import '../../services/advanced_xp_service.dart';

/// XP system UI widgets
///
/// Features:
/// - Level progress bar
/// - XP notifications
/// - Achievement cards
/// - Streak counter
/// - Combo multiplier display

/// Level progress widget
class LevelProgressWidget extends StatelessWidget {
  final bool compact;

  const LevelProgressWidget({
    super.key,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final xpService = Provider.of<AdvancedXPService>(context);
    final levelInfo = xpService.getLevelInfo();

    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LevelBadge(level: levelInfo.level),
          SizedBox(width: DesignTokens.space2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  levelInfo.title,
                  style: DesignTokens.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                ClipRRect(
                  borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
                  child: LinearProgressIndicator(
                    value: levelInfo.progress,
                    backgroundColor: DesignTokens.neutral200,
                    valueColor: AlwaysStoppedAnimation(DesignTokens.primary),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            DesignTokens.primary,
            DesignTokens.primary.withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationLG,
      ),
      child: Column(
        children: [
          Row(
            children: [
              _LevelBadge(level: levelInfo.level, large: true),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      levelInfo.title,
                      style: DesignTokens.titleLarge.copyWith(
                        color: DesignTokens.neutral0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: DesignTokens.space1),
                    Text(
                      '${levelInfo.currentXP} / ${levelInfo.xpForNextLevel} XP',
                      style: DesignTokens.bodyMedium.copyWith(
                        color: DesignTokens.neutral0.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space3),
          ClipRRect(
            borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
            child: LinearProgressIndicator(
              value: levelInfo.progress,
              backgroundColor: DesignTokens.neutral0.withValues(alpha: 0.3),
              valueColor: AlwaysStoppedAnimation(DesignTokens.neutral0),
              minHeight: 8,
            ),
          ),
          SizedBox(height: DesignTokens.space2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(levelInfo.progress * 100).toInt()}% to next level',
                style: DesignTokens.bodySmall.copyWith(
                  color: DesignTokens.neutral0.withValues(alpha: 0.8),
                ),
              ),
              Text(
                'Level ${levelInfo.level + 1}',
                style: DesignTokens.bodySmall.copyWith(
                  color: DesignTokens.neutral0.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final int level;
  final bool large;

  const _LevelBadge({

    required this.level,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = large ? 56.0 : 40.0;
    final fontSize = large ? 20.0 : 14.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: DesignTokens.neutral0,
        shape: BoxShape.circle,
        boxShadow: const [DesignTokens.shadowMD],
      ),
      child: Center(
        child: Text(
          level.toString(),
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: DesignTokens.primary,
          ),
        ),
      ),
    );
  }
}

/// Streak counter widget
class StreakCounter extends StatelessWidget {
  const StreakCounter({super.key});

  @override
  Widget build(BuildContext context) {
    final xpService = Provider.of<AdvancedXPService>(context);
    final streak = xpService.currentStreak;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: DesignTokens.space3,
        vertical: DesignTokens.space2,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            DesignTokens.warning,
            Colors.orange.shade700,
          ],
        ),
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
        boxShadow: const [DesignTokens.shadowSM],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department,
            color: DesignTokens.neutral0,
            size: 20,
          ),
          SizedBox(width: DesignTokens.space2),
          Text(
            '$streak day${streak != 1 ? 's' : ''}',
            style: DesignTokens.bodyMedium.copyWith(
              color: DesignTokens.neutral0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Combo multiplier display
class ComboMultiplierDisplay extends StatefulWidget {
  const ComboMultiplierDisplay({super.key});

  @override
  State<ComboMultiplierDisplay> createState() => _ComboMultiplierDisplayState();
}

class _ComboMultiplierDisplayState extends State<ComboMultiplierDisplay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final xpService = Provider.of<AdvancedXPService>(context);
    final combo = xpService.currentCombo;

    // Trigger animation when combo changes
    if (combo > 0) {
      _controller.forward(from: 0);
    }

    if (combo == 0) return const SizedBox();

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: DesignTokens.space3,
          vertical: DesignTokens.space2,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              DesignTokens.success,
              Colors.green.shade700,
            ],
          ),
          borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
          boxShadow: const [DesignTokens.shadowMD],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.flash_on,
              color: DesignTokens.neutral0,
              size: 20,
            ),
            SizedBox(width: DesignTokens.space2),
            Text(
              '${combo}x COMBO',
              style: DesignTokens.bodyMedium.copyWith(
                color: DesignTokens.neutral0,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Achievement card
class AchievementCard extends StatelessWidget {
  final Achievement achievement;
  final bool unlocked;
  final double progress;

  const AchievementCard({
    super.key,
    required this.achievement,
    required this.unlocked,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: unlocked
            ? DesignTokens.success.withValues(alpha: 0.1)
            : DesignTokens.neutral100,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        border: Border.all(
          color: unlocked ? DesignTokens.success : DesignTokens.neutral300,
          width: unlocked ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: unlocked ? DesignTokens.success : DesignTokens.neutral300,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getIcon(achievement.iconName),
              color:
                  unlocked ? DesignTokens.neutral0 : DesignTokens.textSecondary,
              size: 24,
            ),
          ),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.title,
                  style: DesignTokens.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: unlocked
                        ? DesignTokens.textPrimary
                        : DesignTokens.textSecondary,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                Text(
                  achievement.description,
                  style: DesignTokens.bodySmall.copyWith(
                    color: DesignTokens.textSecondary,
                  ),
                ),
                if (!unlocked) ...[
                  SizedBox(height: DesignTokens.space2),
                  ClipRRect(
                    borderRadius:
                        BorderRadius.circular(DesignTokens.radiusFull),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: DesignTokens.neutral200,
                      valueColor: AlwaysStoppedAnimation(DesignTokens.primary),
                      minHeight: 4,
                    ),
                  ),
                  SizedBox(height: DesignTokens.space1),
                  Text(
                    '${(progress * 100).toInt()}% complete',
                    style: DesignTokens.labelSmall.copyWith(
                      color: DesignTokens.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (unlocked)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: DesignTokens.space2,
                vertical: DesignTokens.space1,
              ),
              decoration: BoxDecoration(
                color: DesignTokens.success,
                borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
              ),
              child: Text(
                '+${achievement.xpReward} XP',
                style: DesignTokens.labelSmall.copyWith(
                  color: DesignTokens.neutral0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'fire':
        return Icons.local_fire_department;
      case 'calendar':
        return Icons.calendar_today;
      case 'flash':
        return Icons.flash_on;
      case 'star':
        return Icons.star;
      case 'book':
        return Icons.menu_book;
      case 'trophy':
        return Icons.emoji_events;
      default:
        return Icons.emoji_events;
    }
  }
}

/// XP notification widget (floating)
class XPNotification extends StatefulWidget {
  final int xpGained;
  final String description;

  const XPNotification({
    super.key,
    required this.xpGained,
    required this.description,
  });

  @override
  State<XPNotification> createState() => _XPNotificationState();
}

class _XPNotificationState extends State<XPNotification>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: const Offset(0, -0.5),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.6, 1.0),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: EdgeInsets.all(DesignTokens.space2),
          padding: EdgeInsets.symmetric(
            horizontal: DesignTokens.space4,
            vertical: DesignTokens.space3,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                DesignTokens.primary,
                DesignTokens.primary.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
            boxShadow: DesignTokens.elevationLG,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_circle,
                color: DesignTokens.neutral0,
                size: 24,
              ),
              SizedBox(width: DesignTokens.space2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '+${widget.xpGained} XP',
                    style: DesignTokens.titleMedium.copyWith(
                      color: DesignTokens.neutral0,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    widget.description,
                    style: DesignTokens.bodySmall.copyWith(
                      color: DesignTokens.neutral0.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Achievements grid
class AchievementsGrid extends StatelessWidget {
  const AchievementsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final xpService = Provider.of<AdvancedXPService>(context);
    final achievements = xpService.getAchievements();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 1,
        childAspectRatio: 3,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: achievements.length,
      itemBuilder: (context, index) {
        final item = achievements[index];
        return AchievementCard(
          achievement: item['achievement'],
          unlocked: item['unlocked'],
          progress: item['progress'],
        );
      },
    );
  }
}

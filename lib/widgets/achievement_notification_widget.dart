import 'package:flutter/material.dart';
import '../models/achievement.dart';
import '../theme/flaire_design_system.dart';

class AchievementNotificationWidget extends StatefulWidget {
  const AchievementNotificationWidget({
    super.key,
    required this.achievement,
    this.onDismiss,
    this.duration = const Duration(seconds: 4),
  });
  final Achievement achievement;
  final VoidCallback? onDismiss;
  final Duration duration;

  @override
  State<AchievementNotificationWidget> createState() =>
      _AchievementNotificationWidgetState();
}

class _AchievementNotificationWidgetState
    extends State<AchievementNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideAnimation = Tween<double>(
      begin: -1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    ));

    _showNotification();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showNotification() async {
    await _controller.forward();

    // Auto-dismiss after duration
    await Future.delayed(widget.duration);

    if (mounted) {
      await _controller.reverse();
      widget.onDismiss?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value * 100),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: _buildNotification(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotification() {
    return Container(
      margin: EdgeInsets.all(FlaireSpacing.md),
      padding: EdgeInsets.all(FlaireSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.amber.shade400,
            Colors.orange.shade600,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Achievement Icon
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              _getAchievementIcon(widget.achievement.icon),
              color: Colors.amber.shade600,
              size: 24,
            ),
          ),

          const SizedBox(width: 16),

          // Achievement Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Achievement Unlocked!',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.achievement.title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '+${widget.achievement.xpReward} XP',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                ),
              ],
            ),
          ),

          // Close Button
          GestureDetector(
            onTap: () {
              _controller.reverse().then((_) {
                widget.onDismiss?.call();
              });
            },
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getAchievementIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'study_streak':
        return Icons.local_fire_department;
      case 'flashcard_master':
        return Icons.quiz;
      case 'battle_champion':
        return Icons.sports_esports;
      case 'exam_expert':
        return Icons.school;
      case 'time_master':
        return Icons.timer;
      case 'subject_expert':
        return Icons.subject;
      case 'social_learner':
        return Icons.people;
      case 'ai_tutor_fan':
        return Icons.smart_toy;
      case 'document_processor':
        return Icons.description;
      case 'milestone':
        return Icons.flag;
      default:
        return Icons.workspace_premium;
    }
  }
}

class AchievementNotificationOverlay extends StatefulWidget {
  const AchievementNotificationOverlay({
    super.key,
    required this.child,
    required this.achievements,
  });
  final Widget child;
  final List<Achievement> achievements;

  @override
  State<AchievementNotificationOverlay> createState() =>
      _AchievementNotificationOverlayState();
}

class _AchievementNotificationOverlayState
    extends State<AchievementNotificationOverlay> {
  final List<Achievement> _pendingAchievements = [];
  bool _isShowingNotification = false;

  @override
  void initState() {
    super.initState();
    _checkForNewAchievements();
  }

  @override
  void didUpdateWidget(AchievementNotificationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.achievements != oldWidget.achievements) {
      _checkForNewAchievements();
    }
  }

  void _checkForNewAchievements() {
    final newAchievements = widget.achievements
        .where((achievement) =>
            achievement.isEarned && achievement.earnedAt != null)
        .toList();

    for (final achievement in newAchievements) {
      if (!_pendingAchievements.contains(achievement)) {
        _pendingAchievements.add(achievement);
        _showNextNotification();
      }
    }
  }

  void _showNextNotification() {
    if (_isShowingNotification || _pendingAchievements.isEmpty) return;

    setState(() {
      _isShowingNotification = true;
    });

    // Show notification
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AchievementNotificationWidget(
        achievement: _pendingAchievements.first,
        onDismiss: () {
          _pendingAchievements.removeAt(0);
          _isShowingNotification = false;
          Navigator.of(context).pop();
          _showNextNotification();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

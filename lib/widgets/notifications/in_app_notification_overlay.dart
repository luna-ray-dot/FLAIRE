import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/haptic_feedback_service.dart';

/// In-App Notification Overlay
/// Shows beautiful, non-intrusive notifications within the app
/// Supports multiple notification types with custom styling
class InAppNotificationOverlay {
  static final InAppNotificationOverlay _instance =
      InAppNotificationOverlay._internal();
  factory InAppNotificationOverlay() => _instance;
  InAppNotificationOverlay._internal();

  OverlayEntry? _currentEntry;
  Timer? _dismissTimer;

  /// Global navigator key for showing notifications without direct context
  static GlobalKey<NavigatorState>? _navigatorKey;

  /// Set the navigator key during app initialization
  static void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  /// Get context from navigator key if available
  BuildContext? get _globalContext => _navigatorKey?.currentContext;

  // ============================================================================
  // PUBLIC API
  // ============================================================================

  /// Show a success notification
  void showSuccess(
    BuildContext context, {
    required String title,
    String? message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onTap,
  }) {
    _show(
      context,
      title: title,
      message: message,
      type: InAppNotificationType.success,
      duration: duration,
      onTap: onTap,
    );
  }

  /// Show an error notification
  void showError(
    BuildContext context, {
    required String title,
    String? message,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onTap,
  }) {
    _show(
      context,
      title: title,
      message: message,
      type: InAppNotificationType.error,
      duration: duration,
      onTap: onTap,
    );
  }

  /// Show a warning notification
  void showWarning(
    BuildContext context, {
    required String title,
    String? message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onTap,
  }) {
    _show(
      context,
      title: title,
      message: message,
      type: InAppNotificationType.warning,
      duration: duration,
      onTap: onTap,
    );
  }

  /// Show an info notification
  void showInfo(
    BuildContext context, {
    required String title,
    String? message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onTap,
  }) {
    _show(
      context,
      title: title,
      message: message,
      type: InAppNotificationType.info,
      duration: duration,
      onTap: onTap,
    );
  }

  /// Show a battle notification
  void showBattle(
    BuildContext context, {
    required String title,
    String? message,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onTap,
  }) {
    _show(
      context,
      title: title,
      message: message,
      type: InAppNotificationType.battle,
      duration: duration,
      onTap: onTap,
    );
    HapticFeedbackService().battleStart();
  }

  /// Show an achievement notification
  void showAchievement(
    BuildContext context, {
    required String title,
    String? message,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onTap,
  }) {
    _show(
      context,
      title: title,
      message: message,
      type: InAppNotificationType.achievement,
      duration: duration,
      onTap: onTap,
    );
    HapticFeedbackService().achievementUnlocked();
  }

  /// Show an XP earned notification
  void showXP(
    BuildContext context, {
    required int amount,
    String? source,
    Duration duration = const Duration(seconds: 2),
  }) {
    _show(
      context,
      title: '+$amount XP',
      message: source,
      type: InAppNotificationType.xp,
      duration: duration,
    );
    HapticFeedbackService().success();
  }

  /// Show a streak notification
  void showStreak(
    BuildContext context, {
    required int days,
    bool atRisk = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (atRisk) {
      _show(
        context,
        title: '🔥 Streak at Risk!',
        message: 'Study today to protect your $days-day streak!',
        type: InAppNotificationType.warning,
        duration: duration,
      );
      HapticFeedbackService().warning();
    } else {
      _show(
        context,
        title: '🔥 $days Day Streak!',
        message: 'Keep it going!',
        type: InAppNotificationType.success,
        duration: duration,
      );
      HapticFeedbackService().streakMilestone();
    }
  }

  /// Show a level up notification
  void showLevelUp(
    BuildContext context, {
    required int level,
    Duration duration = const Duration(seconds: 4),
  }) {
    _show(
      context,
      title: '⬆️ Level Up!',
      message: 'You are now Level $level!',
      type: InAppNotificationType.levelUp,
      duration: duration,
    );
    HapticFeedbackService().levelUp();
  }

  // ============================================================================
  // GLOBAL METHODS (No context required)
  // ============================================================================

  /// Show level up notification globally
  void showLevelUpGlobal({required int level}) {
    final context = _globalContext;
    if (context != null) {
      showLevelUp(context, level: level);
    }
  }

  /// Show XP earned notification globally
  void showXPGlobal({required int amount, String? source}) {
    final context = _globalContext;
    if (context != null) {
      showXP(context, amount: amount, source: source);
    }
  }

  /// Show achievement notification globally
  void showAchievementGlobal({required String title, String? message}) {
    final context = _globalContext;
    if (context != null) {
      showAchievement(context, title: title, message: message);
    }
  }

  /// Show streak notification globally
  void showStreakGlobal({required int days, bool atRisk = false}) {
    final context = _globalContext;
    if (context != null) {
      showStreak(context, days: days, atRisk: atRisk);
    }
  }

  /// Show success notification globally
  void showSuccessGlobal({required String title, String? message}) {
    final context = _globalContext;
    if (context != null) {
      showSuccess(context, title: title, message: message);
    }
  }

  /// Show error notification globally
  void showErrorGlobal({required String title, String? message}) {
    final context = _globalContext;
    if (context != null) {
      showError(context, title: title, message: message);
    }
  }

  /// Dismiss current notification
  void dismiss() {
    _dismissTimer?.cancel();
    _currentEntry?.remove();
    _currentEntry = null;
  }

  // ============================================================================
  // PRIVATE METHODS
  // ============================================================================

  void _show(
    BuildContext context, {
    required String title,
    String? message,
    required InAppNotificationType type,
    required Duration duration,
    VoidCallback? onTap,
  }) {
    // Dismiss existing notification
    dismiss();

    final overlay = Overlay.of(context);

    _currentEntry = OverlayEntry(
      builder: (context) => _InAppNotificationWidget(
        title: title,
        message: message,
        type: type,
        onTap: onTap,
        onDismiss: dismiss,
      ),
    );

    overlay.insert(_currentEntry!);

    // Auto-dismiss after duration
    _dismissTimer = Timer(duration, dismiss);
  }
}

// ============================================================================
// NOTIFICATION TYPES
// ============================================================================

enum InAppNotificationType {
  success,
  error,
  warning,
  info,
  battle,
  achievement,
  xp,
  levelUp,
}

// ============================================================================
// NOTIFICATION WIDGET
// ============================================================================

class _InAppNotificationWidget extends StatefulWidget {
  final String title;
  final String? message;
  final InAppNotificationType type;
  final VoidCallback? onTap;
  final VoidCallback onDismiss;

  const _InAppNotificationWidget({
    required this.title,
    this.message,
    required this.type,
    this.onTap,
    required this.onDismiss,
  });

  @override
  State<_InAppNotificationWidget> createState() =>
      _InAppNotificationWidgetState();
}

class _InAppNotificationWidgetState extends State<_InAppNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_controller);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 8,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            onTap: () {
              widget.onTap?.call();
              widget.onDismiss();
            },
            onHorizontalDragEnd: (details) {
              if (details.velocity.pixelsPerSecond.dx.abs() > 100) {
                widget.onDismiss();
              }
            },
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _getBackgroundColor(),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _buildIcon(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (widget.message != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.message!,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: widget.onDismiss,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (widget.type) {
      case InAppNotificationType.success:
        return Colors.green.shade700;
      case InAppNotificationType.error:
        return Colors.red.shade700;
      case InAppNotificationType.warning:
        return Colors.orange.shade700;
      case InAppNotificationType.info:
        return Colors.blue.shade700;
      case InAppNotificationType.battle:
        return Colors.purple.shade700;
      case InAppNotificationType.achievement:
        return Colors.amber.shade700;
      case InAppNotificationType.xp:
        return Colors.teal.shade700;
      case InAppNotificationType.levelUp:
        return Colors.indigo.shade700;
    }
  }

  Widget _buildIcon() {
    IconData icon;
    switch (widget.type) {
      case InAppNotificationType.success:
        icon = Icons.check_circle;
      case InAppNotificationType.error:
        icon = Icons.error;
      case InAppNotificationType.warning:
        icon = Icons.warning;
      case InAppNotificationType.info:
        icon = Icons.info;
      case InAppNotificationType.battle:
        icon = Icons.sports_esports;
      case InAppNotificationType.achievement:
        icon = Icons.emoji_events;
      case InAppNotificationType.xp:
        icon = Icons.star;
      case InAppNotificationType.levelUp:
        icon = Icons.arrow_upward;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }
}

/// Global instance
final inAppNotification = InAppNotificationOverlay();

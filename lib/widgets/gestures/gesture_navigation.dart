import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// Gesture-Based Navigation System
///
/// Provides:
/// - Swipe gestures for common actions
/// - Pull-to-refresh with custom animations
/// - Long-press for contextual menus
/// - Haptic feedback for all interactions
/// - Edge swipe navigation
class GestureNavigation {
  /// Swipe to dismiss with haptic feedback
  static Widget swipeToDismiss({
    required Widget child,
    required VoidCallback onDismiss,
    String? confirmText,
    Color? backgroundColor,
  }) {
    return Dismissible(
      key: UniqueKey(),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: backgroundColor ?? AppTheme.errorColor,
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        child: Icon(
          Icons.delete,
          color: Colors.white,
          size: 24,
        ),
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (confirmText != null) {
          return await _showConfirmDialog(confirmText);
        }
        return true;
      },
      onDismissed: (direction) {
        HapticFeedback.heavyImpact();
        onDismiss();
      },
      child: child,
    );
  }

  /// Swipe to reveal actions
  static Widget swipeToReveal({
    required Widget child,
    required List<SwipeAction> actions,
  }) {
    return Dismissible(
      key: UniqueKey(),
      direction: DismissDirection.horizontal,
      background: Container(
        decoration: BoxDecoration(
          color: AppTheme.primaryColor,
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: actions.map((action) {
            return GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                action.onTap();
              },
              child: Container(
                width: 60,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: action.color,
                  borderRadius:
                      BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                ),
                child: Icon(
                  action.icon,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            );
          }).toList(),
        ),
      ),
      child: child,
    );
  }

  /// Pull to refresh with custom indicator
  static Widget pullToRefresh({
    required Widget child,
    required Future<void> Function() onRefresh,
    String? refreshText,
  }) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.primaryColor,
      backgroundColor: Colors.white,
      strokeWidth: 2.0,
      child: child,
    );
  }

  /// Long press for contextual menu
  static Widget longPressMenu({
    required Widget child,
    required List<ContextMenuAction> actions,
  }) {
    return GestureDetector(
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _showContextMenu(actions);
      },
      child: child,
    );
  }

  /// Edge swipe navigation
  static Widget edgeSwipeNavigation({
    required Widget child,
    required VoidCallback onSwipeLeft,
    required VoidCallback onSwipeRight,
  }) {
    return GestureDetector(
      onPanEnd: (details) {
        if (details.velocity.pixelsPerSecond.dx > 500) {
          HapticFeedback.lightImpact();
          onSwipeRight();
        } else if (details.velocity.pixelsPerSecond.dx < -500) {
          HapticFeedback.lightImpact();
          onSwipeLeft();
        }
      },
      child: child,
    );
  }

  /// Double tap to like/favorite
  static Widget doubleTapToLike({
    required Widget child,
    required VoidCallback onLike,
    bool isLiked = false,
  }) {
    return GestureDetector(
      onDoubleTap: () {
        HapticFeedback.mediumImpact();
        onLike();
      },
      child: child,
    );
  }

  /// Pinch to zoom
  static Widget pinchToZoom({
    required Widget child,
    double minScale = 1.0,
    double maxScale = 3.0,
  }) {
    return InteractiveViewer(
      minScale: minScale,
      maxScale: maxScale,
      child: child,
    );
  }

  /// Helper methods
  static Future<bool> _showConfirmDialog(String message) async {
    // This would show a confirmation dialog
    // For now, return true
    return true;
  }

  static void _showContextMenu(List<ContextMenuAction> actions) {
    // This would show a context menu
    // Implementation depends on your context
  }
}

/// Swipe Action Data Model
class SwipeAction {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? tooltip;

  const SwipeAction({
    required this.icon,
    required this.color,
    required this.onTap,
    this.tooltip,
  });
}

/// Context Menu Action Data Model
class ContextMenuAction {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;

  const ContextMenuAction({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });
}

/// Enhanced Gesture Detector with Haptic Feedback
class HapticGestureDetector extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDoubleTap;
  final HapticFeedbackType hapticType;
  final bool enableHaptic;

  const HapticGestureDetector({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.onDoubleTap,
    this.hapticType = HapticFeedbackType.light,
    this.enableHaptic = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (enableHaptic) {
          _triggerHaptic();
        }
        onTap?.call();
      },
      onLongPress: () {
        if (enableHaptic) {
          _triggerHaptic();
        }
        onLongPress?.call();
      },
      onDoubleTap: () {
        if (enableHaptic) {
          _triggerHaptic();
        }
        onDoubleTap?.call();
      },
      child: child,
    );
  }

  void _triggerHaptic() {
    switch (hapticType) {
      case HapticFeedbackType.light:
        HapticFeedback.lightImpact();
        break;
      case HapticFeedbackType.medium:
        HapticFeedback.mediumImpact();
        break;
      case HapticFeedbackType.heavy:
        HapticFeedback.heavyImpact();
        break;
      case HapticFeedbackType.selection:
        HapticFeedback.selectionClick();
        break;
    }
  }
}

/// Haptic Feedback Types
enum HapticFeedbackType {
  light,
  medium,
  heavy,
  selection,
}

/// Swipeable Card with Actions
class SwipeableCard extends StatefulWidget {
  final Widget child;
  final List<SwipeAction> leftActions;
  final List<SwipeAction> rightActions;
  final double threshold;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;

  const SwipeableCard({
    super.key,
    required this.child,
    this.leftActions = const [],
    this.rightActions = const [],
    this.threshold = 100.0,
    this.onSwipeLeft,
    this.onSwipeRight,
  });

  @override
  State<SwipeableCard> createState() => _SwipeableCardState();
}

class _SwipeableCardState extends State<SwipeableCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  double _dragExtent = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) {
        setState(() {
          _isDragging = true;
        });
      },
      onPanUpdate: (details) {
        setState(() {
          _dragExtent += details.delta.dx;
        });
      },
      onPanEnd: (details) {
        setState(() {
          _isDragging = false;
        });

        if (_dragExtent.abs() > widget.threshold) {
          if (_dragExtent > 0 && widget.rightActions.isNotEmpty) {
            HapticFeedback.mediumImpact();
            widget.onSwipeRight?.call();
          } else if (_dragExtent < 0 && widget.leftActions.isNotEmpty) {
            HapticFeedback.mediumImpact();
            widget.onSwipeLeft?.call();
          }
        }

        _dragExtent = 0.0;
      },
      child: Stack(
        children: [
          // Background actions
          if (_isDragging) _buildBackgroundActions(),

          // Main content
          Transform.translate(
            offset: Offset(_dragExtent, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundActions() {
    if (_dragExtent > 0 && widget.rightActions.isNotEmpty) {
      return Positioned(
        right: 0,
        top: 0,
        bottom: 0,
        child: Container(
          width: _dragExtent,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: widget.rightActions.map((action) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  action.onTap();
                },
                child: Container(
                  width: 60,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: action.color,
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                  ),
                  child: Icon(
                    action.icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );
    } else if (_dragExtent < 0 && widget.leftActions.isNotEmpty) {
      return Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        child: Container(
          width: _dragExtent.abs(),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius:
                BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: widget.leftActions.map((action) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  action.onTap();
                },
                child: Container(
                  width: 60,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: action.color,
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                  ),
                  child: Icon(
                    action.icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Pull to Refresh with Custom Animation
class CustomPullToRefresh extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  final String? refreshText;
  final Color? color;
  final Color? backgroundColor;

  const CustomPullToRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.refreshText,
    this.color,
    this.backgroundColor,
  });

  @override
  State<CustomPullToRefresh> createState() => _CustomPullToRefreshState();
}

class _CustomPullToRefreshState extends State<CustomPullToRefresh>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        _animationController.repeat();
        await widget.onRefresh();
        _animationController.stop();
      },
      color: widget.color ?? AppTheme.primaryColor,
      backgroundColor: widget.backgroundColor ?? Colors.white,
      strokeWidth: 2.0,
      child: widget.child,
    );
  }
}

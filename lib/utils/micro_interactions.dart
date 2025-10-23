import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Utility class for adding micro-interactions throughout the UI
/// Provides button press animations, haptic feedback, and smooth transitions
class MicroInteractions {
  MicroInteractions._();

  /// Scale animation for button press (0.95x scale)
  static Widget pressableScale({
    required Widget child,
    required VoidCallback? onPressed,
    double scale = 0.95,
    Duration duration = const Duration(milliseconds: 100),
    Curve curve = Curves.easeInOut,
    bool hapticFeedback = true,
  }) {
    return _PressableScale(
      onPressed: onPressed,
      scale: scale,
      duration: duration,
      curve: curve,
      hapticFeedback: hapticFeedback,
      child: child,
    );
  }

  /// Elevated card with hover animation
  static Widget elevatedCard({
    required Widget child,
    VoidCallback? onTap,
    double baseElevation = 2.0,
    double hoverElevation = 6.0,
    double borderRadius = 12.0,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Color? backgroundColor,
    Duration duration = const Duration(milliseconds: 200),
  }) {
    return _ElevatedCard(
      onTap: onTap,
      baseElevation: baseElevation,
      hoverElevation: hoverElevation,
      borderRadius: borderRadius,
      padding: padding,
      margin: margin,
      backgroundColor: backgroundColor,
      duration: duration,
      child: child,
    );
  }

  /// Animated progress bar with pulse effect
  static Widget pulsingProgress({
    required double progress,
    double height = 8.0,
    Color? backgroundColor,
    Color? progressColor,
    BorderRadius? borderRadius,
    bool showPulse = true,
    Duration pulseDuration = const Duration(milliseconds: 1000),
  }) {
    return _PulsingProgress(
      progress: progress,
      height: height,
      backgroundColor: backgroundColor,
      progressColor: progressColor,
      borderRadius: borderRadius,
      showPulse: showPulse,
      pulseDuration: pulseDuration,
    );
  }

  /// Smooth toggle switch with transition animation
  static Widget smoothToggle({
    required bool value,
    required ValueChanged<bool> onChanged,
    Color? trackActiveColor,
    Color? trackInactiveColor,
    Color? thumbColor,
    Duration duration = const Duration(milliseconds: 200),
    bool hapticFeedback = true,
  }) {
    return _SmoothToggle(
      value: value,
      onChanged: onChanged,
      activeColor: trackActiveColor,
      inactiveColor: trackInactiveColor,
      thumbColor: thumbColor,
      duration: duration,
      hapticFeedback: hapticFeedback,
    );
  }

  /// Trigger haptic feedback
  static void haptic(HapticFeedbackType type) {
    switch (type) {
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
      case HapticFeedbackType.vibrate:
        HapticFeedback.vibrate();
        break;
    }
  }
}

/// Haptic feedback types
enum HapticFeedbackType {
  light,
  medium,
  heavy,
  selection,
  vibrate,
}

/// Internal: Pressable scale widget
class _PressableScale extends StatefulWidget {
  const _PressableScale({
    required this.child,
    required this.onPressed,
    required this.scale,
    required this.duration,
    required this.curve,
    required this.hapticFeedback,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final double scale;
  final Duration duration;
  final Curve curve;
  final bool hapticFeedback;

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scale,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null) {
      _controller.forward();
      if (widget.hapticFeedback) {
        HapticFeedback.lightImpact();
      }
    }
  }

  void _handleTapUp(TapUpDetails details) {
    _handleRelease();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  void _handleRelease() {
    _controller.reverse();
    if (widget.hapticFeedback) {
      HapticFeedback.mediumImpact();
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}

/// Internal: Elevated card with hover
class _ElevatedCard extends StatefulWidget {
  const _ElevatedCard({
    required this.child,
    required this.onTap,
    required this.baseElevation,
    required this.hoverElevation,
    required this.borderRadius,
    required this.padding,
    required this.margin,
    required this.backgroundColor,
    required this.duration,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double baseElevation;
  final double hoverElevation;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Duration duration;

  @override
  State<_ElevatedCard> createState() => _ElevatedCardState();
}

class _ElevatedCardState extends State<_ElevatedCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: widget.duration,
        margin: widget.margin,
        child: Material(
          elevation: _isHovered ? widget.hoverElevation : widget.baseElevation,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          color: widget.backgroundColor ?? Theme.of(context).cardColor,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: Padding(
              padding: widget.padding ?? const EdgeInsets.all(16.0),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Internal: Pulsing progress bar
class _PulsingProgress extends StatefulWidget {
  const _PulsingProgress({
    required this.progress,
    required this.height,
    required this.backgroundColor,
    required this.progressColor,
    required this.borderRadius,
    required this.showPulse,
    required this.pulseDuration,
  });

  final double progress;
  final double height;
  final Color? backgroundColor;
  final Color? progressColor;
  final BorderRadius? borderRadius;
  final bool showPulse;
  final Duration pulseDuration;

  @override
  State<_PulsingProgress> createState() => _PulsingProgressState();
}

class _PulsingProgressState extends State<_PulsingProgress>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.pulseDuration,
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    if (widget.showPulse && widget.progress < 1.0) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_PulsingProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showPulse && widget.progress < 1.0) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultProgressColor = theme.colorScheme.primary;
    final defaultBackgroundColor = theme.colorScheme.surfaceContainerHighest;

    return ClipRRect(
      borderRadius:
          widget.borderRadius ?? BorderRadius.circular(widget.height / 2),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            // Background
            Container(
              color: widget.backgroundColor ?? defaultBackgroundColor,
            ),
            // Progress
            FractionallySizedBox(
              widthFactor: widget.progress.clamp(0.0, 1.0),
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      color: widget.showPulse
                          ? (widget.progressColor ?? defaultProgressColor)
                              .withOpacity(_pulseAnimation.value)
                          : (widget.progressColor ?? defaultProgressColor),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Internal: Smooth toggle switch
class _SmoothToggle extends StatefulWidget {
  const _SmoothToggle({
    required this.value,
    required this.onChanged,
    required this.activeColor,
    required this.inactiveColor,
    required this.thumbColor,
    required this.duration,
    required this.hapticFeedback,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? thumbColor;
  final Duration duration;
  final bool hapticFeedback;

  @override
  State<_SmoothToggle> createState() => _SmoothToggleState();
}

class _SmoothToggleState extends State<_SmoothToggle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    if (widget.value) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(_SmoothToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      if (widget.value) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.hapticFeedback) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = widget.activeColor ?? theme.colorScheme.primary;
    final inactiveColor =
        widget.inactiveColor ?? theme.colorScheme.surfaceContainerHighest;
    final thumbColor = widget.thumbColor ?? Colors.white;

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Container(
            width: 50,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: Color.lerp(inactiveColor, activeColor, _animation.value),
            ),
            padding: const EdgeInsets.all(3),
            child: Align(
              alignment: Alignment.lerp(
                Alignment.centerLeft,
                Alignment.centerRight,
                _animation.value,
              )!,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: thumbColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

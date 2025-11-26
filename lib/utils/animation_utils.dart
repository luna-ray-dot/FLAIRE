import 'package:flutter/material.dart';
import 'dart:math' show sin, pi;

/// Animation Utilities and Custom Curves
/// Provides consistent, polished animations across the app

/// Custom animation curves for different interaction types
class FlaireCurves {
  /// Smooth ease for general animations
  static const Curve smooth = Curves.easeInOutCubic;

  /// Snappy for quick interactions (taps, toggles)
  static const Curve snappy = Curves.easeOutCubic;

  /// Bouncy for playful feedback (achievements, rewards)
  static const Curve bouncy = Curves.elasticOut;

  /// Gentle for subtle transitions (fades, opacity)
  static const Curve gentle = Curves.easeInOut;

  /// Overshoot for attention-grabbing animations
  static const Curve overshoot = Curves.easeOutBack;

  /// Decelerate for elements entering view
  static const Curve decelerate = Curves.decelerate;

  /// Accelerate for elements leaving view
  static const Curve accelerate = Curves.easeIn;

  /// Spring-like for interactive feedback
  static const Curve spring = Curves.elasticInOut;
}

/// Standard animation durations
class FlaireDurations {
  /// Instant (50ms) - micro-interactions, haptic response
  static const Duration instant = Duration(milliseconds: 50);

  /// Fast (150ms) - button presses, toggles
  static const Duration fast = Duration(milliseconds: 150);

  /// Normal (250ms) - standard transitions
  static const Duration normal = Duration(milliseconds: 250);

  /// Medium (350ms) - page transitions, modals
  static const Duration medium = Duration(milliseconds: 350);

  /// Slow (500ms) - complex animations
  static const Duration slow = Duration(milliseconds: 500);

  /// Extra slow (750ms) - emphasis animations
  static const Duration extraSlow = Duration(milliseconds: 750);

  /// Long (1000ms) - celebration animations
  static const Duration long = Duration(milliseconds: 1000);
}

/// Animated scale wrapper for tap feedback
class AnimatedTapScale extends StatefulWidget {
  const AnimatedTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.95,
    this.duration = const Duration(milliseconds: 100),
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final Duration duration;
  final bool enabled;

  @override
  State<AnimatedTapScale> createState() => _AnimatedTapScaleState();
}

class _AnimatedTapScaleState extends State<AnimatedTapScale>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scale,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: FlaireCurves.snappy,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.enabled) {
      _controller.forward();
    }
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.enabled ? widget.onTap : null,
      onLongPress: widget.enabled ? widget.onLongPress : null,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Fade-in animation wrapper
class FadeInWidget extends StatefulWidget {
  const FadeInWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.delay = Duration.zero,
    this.curve = Curves.easeOut,
  });

  final Widget child;
  final Duration duration;
  final Duration delay;
  final Curve curve;

  @override
  State<FadeInWidget> createState() => _FadeInWidgetState();
}

class _FadeInWidgetState extends State<FadeInWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: widget.child,
    );
  }
}

/// Slide-in animation wrapper
class SlideInWidget extends StatefulWidget {
  const SlideInWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.delay = Duration.zero,
    this.direction = SlideDirection.bottom,
    this.distance = 20.0,
    this.curve = Curves.easeOut,
    this.fade = true,
  });

  final Widget child;
  final Duration duration;
  final Duration delay;
  final SlideDirection direction;
  final double distance;
  final Curve curve;
  final bool fade;

  @override
  State<SlideInWidget> createState() => _SlideInWidgetState();
}

class _SlideInWidgetState extends State<SlideInWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    final curved = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    _slideAnimation = Tween<Offset>(
      begin: _getBeginOffset(),
      end: Offset.zero,
    ).animate(curved);

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(curved);

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  Offset _getBeginOffset() {
    final normalized = widget.distance / 100;
    switch (widget.direction) {
      case SlideDirection.left:
        return Offset(-normalized, 0);
      case SlideDirection.right:
        return Offset(normalized, 0);
      case SlideDirection.top:
        return Offset(0, -normalized);
      case SlideDirection.bottom:
        return Offset(0, normalized);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = SlideTransition(
      position: _slideAnimation,
      child: widget.child,
    );

    if (widget.fade) {
      child = FadeTransition(
        opacity: _fadeAnimation,
        child: child,
      );
    }

    return child;
  }
}

enum SlideDirection { left, right, top, bottom }

/// Staggered list animation
class StaggeredListView extends StatelessWidget {
  const StaggeredListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.staggerDelay = const Duration(milliseconds: 50),
    this.animationDuration = const Duration(milliseconds: 300),
    this.direction = SlideDirection.bottom,
    this.shrinkWrap = false,
    this.physics,
    this.padding,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final Duration staggerDelay;
  final Duration animationDuration;
  final SlideDirection direction;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: physics,
      padding: padding,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return SlideInWidget(
          duration: animationDuration,
          delay: staggerDelay * index,
          direction: direction,
          child: itemBuilder(context, index),
        );
      },
    );
  }
}

/// Pulse animation for notifications/alerts
class PulseWidget extends StatefulWidget {
  const PulseWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1500),
    this.minScale = 0.95,
    this.maxScale = 1.05,
  });

  final Widget child;
  final Duration duration;
  final double minScale;
  final double maxScale;

  @override
  State<PulseWidget> createState() => _PulseWidgetState();
}

class _PulseWidgetState extends State<PulseWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat(reverse: true);

    _animation = Tween<double>(
      begin: widget.minScale,
      end: widget.maxScale,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _animation,
      child: widget.child,
    );
  }
}

/// Shake animation for errors/warnings
class ShakeWidget extends StatefulWidget {
  const ShakeWidget({
    super.key,
    required this.child,
    this.controller,
    this.shakeOffset = 10.0,
    this.shakeDuration = const Duration(milliseconds: 500),
  });

  final Widget child;
  final AnimationController? controller;
  final double shakeOffset;
  final Duration shakeDuration;

  @override
  State<ShakeWidget> createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ??
        AnimationController(
          vsync: this,
          duration: widget.shakeDuration,
        );

    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticIn,
    ));
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  /// Trigger shake animation
  void shake() {
    _controller.forward(from: 0);
  }

  double _getShakeOffset(double progress) {
    return sin(progress * 3 * pi) * widget.shakeOffset * (1 - progress);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_getShakeOffset(_animation.value), 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Bounce-in animation
class BounceInWidget extends StatefulWidget {
  const BounceInWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration duration;
  final Duration delay;

  @override
  State<BounceInWidget> createState() => _BounceInWidgetState();
}

class _BounceInWidgetState extends State<BounceInWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: FlaireCurves.bouncy,
    ));

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _animation,
      child: FadeTransition(
        opacity: _animation,
        child: widget.child,
      ),
    );
  }
}

/// Hero-style page transition
class FlairePageRoute<T> extends PageRouteBuilder<T> {
  FlairePageRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            final tween = Tween(begin: begin, end: end);
            final curve = CurvedAnimation(
              parent: animation,
              curve: FlaireCurves.smooth,
            );

            return SlideTransition(
              position: tween.animate(curve),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
          transitionDuration: FlaireDurations.medium,
          settings: settings,
        );
}

/// Modal slide-up transition
class FlaireModalRoute<T> extends PageRouteBuilder<T> {
  FlaireModalRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
    bool barrierDismissible = true,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(0.0, 1.0);
            const end = Offset.zero;
            final tween = Tween(begin: begin, end: end);
            final curve = CurvedAnimation(
              parent: animation,
              curve: FlaireCurves.decelerate,
            );

            return SlideTransition(
              position: tween.animate(curve),
              child: child,
            );
          },
          transitionDuration: FlaireDurations.medium,
          opaque: false,
          barrierColor: Colors.black54,
          barrierDismissible: barrierDismissible,
          settings: settings,
        );
}

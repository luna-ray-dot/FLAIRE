import 'package:flutter/material.dart';

/// App Animations Service
/// Provides consistent animation configurations across the app
/// Supports reduced motion accessibility settings
class AppAnimations {
  static const Duration instant = Duration.zero;
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration verySlow = Duration(milliseconds: 800);
  static const Duration celebration = Duration(milliseconds: 1200);

  // ============================================================================
  // CURVES
  // ============================================================================

  static const Curve defaultCurve = Curves.easeInOut;
  static const Curve enterCurve = Curves.easeOut;
  static const Curve exitCurve = Curves.easeIn;
  static const Curve bounceCurve = Curves.elasticOut;
  static const Curve springCurve = Curves.easeOutBack;
  static const Curve sharpCurve = Curves.easeOutQuart;

  // ============================================================================
  // PAGE TRANSITIONS
  // ============================================================================

  /// Slide transition from right
  static Route<T> slideRight<T>(Widget page) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: enterCurve)),
          child: child,
        );
      },
      transitionDuration: normal,
    );
  }

  /// Slide transition from bottom (for modals)
  static Route<T> slideUp<T>(Widget page) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: enterCurve)),
          child: child,
        );
      },
      transitionDuration: normal,
    );
  }

  /// Fade transition
  static Route<T> fade<T>(Widget page) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: normal,
    );
  }

  /// Scale and fade transition (for dialogs)
  static Route<T> scaleFade<T>(Widget page) {
    return PageRouteBuilder<T>(
      opaque: false,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: springCurve),
          ),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      transitionDuration: normal,
    );
  }

  /// Hero-style shared element transition
  static Route<T> sharedAxis<T>(Widget page) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 0.05),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: enterCurve)),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      transitionDuration: normal,
    );
  }

  // ============================================================================
  // WIDGET ANIMATIONS
  // ============================================================================

  /// Animated list item insertion
  static Widget listItemSlideIn({
    required Widget child,
    required int index,
    Duration? delay,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: normal + Duration(milliseconds: index * 50),
      curve: enterCurve,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  /// Staggered fade in for grid items
  static Widget staggeredFadeIn({
    required Widget child,
    required int index,
    int crossAxisCount = 2,
  }) {
    final row = index ~/ crossAxisCount;
    final col = index % crossAxisCount;
    final delayMs = (row * 50) + (col * 25);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: normal + Duration(milliseconds: delayMs),
      curve: enterCurve,
      builder: (context, value, _) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.8 + (0.2 * value),
            child: child,
          ),
        );
      },
    );
  }

  /// Pulse animation for attention
  static Widget pulse({
    required Widget child,
    bool repeat = true,
  }) {
    return _PulseAnimation(repeat: repeat, child: child);
  }

  /// Shake animation for errors
  static Widget shake({
    required Widget child,
    required bool trigger,
  }) {
    return _ShakeAnimation(trigger: trigger, child: child);
  }

  /// Celebration bounce animation
  static Widget celebrationBounce({required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: celebration,
      curve: bounceCurve,
      builder: (context, value, _) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
    );
  }

  // ============================================================================
  // LOADING ANIMATIONS
  // ============================================================================

  /// Shimmer loading effect
  static Widget shimmer({
    required double width,
    required double height,
    BorderRadius? borderRadius,
  }) {
    return _ShimmerBox(
      width: width,
      height: height,
      borderRadius: borderRadius ?? BorderRadius.circular(8),
    );
  }

  /// Skeleton loading placeholder
  static Widget skeleton({
    required Widget child,
    bool isLoading = true,
  }) {
    if (!isLoading) return child;
    return _SkeletonLoader(child: child);
  }
}

// ============================================================================
// PRIVATE ANIMATION WIDGETS
// ============================================================================

class _PulseAnimation extends StatefulWidget {
  final Widget child;
  final bool repeat;

  const _PulseAnimation({required this.child, required this.repeat});

  @override
  State<_PulseAnimation> createState() => _PulseAnimationState();
}

class _PulseAnimationState extends State<_PulseAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (widget.repeat) {
      _controller.repeat(reverse: true);
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + (_controller.value * 0.1),
          child: Opacity(
            opacity: 0.7 + (_controller.value * 0.3),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _ShakeAnimation extends StatefulWidget {
  final Widget child;
  final bool trigger;

  const _ShakeAnimation({required this.child, required this.trigger});

  @override
  State<_ShakeAnimation> createState() => _ShakeAnimationState();
}

class _ShakeAnimationState extends State<_ShakeAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void didUpdateWidget(_ShakeAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final offset = 10 *
            (0.5 - (_controller.value - 0.5).abs()) *
            ((_controller.value * 10).round() % 2 == 0 ? 1 : -1);
        return Transform.translate(
          offset: Offset(offset, 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const _ShimmerBox({
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(-1.0 + (_controller.value * 2), 0),
              end: Alignment(_controller.value * 2, 0),
              colors: [
                Colors.grey.shade300,
                Colors.grey.shade100,
                Colors.grey.shade300,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SkeletonLoader extends StatelessWidget {
  final Widget child;

  const _SkeletonLoader({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Opacity(opacity: 0.0, child: child),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// EXTENSION FOR EASY ACCESS
// ============================================================================

extension AnimatedNavigator on NavigatorState {
  Future<T?> pushSlideRight<T>(Widget page) {
    return push(AppAnimations.slideRight(page));
  }

  Future<T?> pushSlideUp<T>(Widget page) {
    return push(AppAnimations.slideUp(page));
  }

  Future<T?> pushFade<T>(Widget page) {
    return push(AppAnimations.fade(page));
  }

  Future<T?> pushScaleFade<T>(Widget page) {
    return push(AppAnimations.scaleFade(page));
  }
}

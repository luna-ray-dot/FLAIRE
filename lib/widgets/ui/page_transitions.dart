import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Enhanced Page Transitions
/// Provides smooth, polished transitions between screens

// ============================================================================
// PAGE ROUTE TRANSITIONS
// ============================================================================

/// Fade transition for subtle page changes
class FadePageRoute<T> extends PageRouteBuilder<T> {
  FadePageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 300),
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
}

/// Slide transition from right (standard navigation)
class SlideRightPageRoute<T> extends PageRouteBuilder<T> {
  SlideRightPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 300),
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            final tween = Tween(begin: begin, end: end);
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            // Also apply a subtle fade
            return SlideTransition(
              position: tween.animate(curvedAnimation),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
                ),
                child: child,
              ),
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
}

/// Slide transition from bottom (modal presentation)
class SlideUpPageRoute<T> extends PageRouteBuilder<T> {
  SlideUpPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 350),
    bool opaque = true,
    Color? barrierColor,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(0.0, 1.0);
            const end = Offset.zero;
            final tween = Tween(begin: begin, end: end);
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return SlideTransition(
              position: tween.animate(curvedAnimation),
              child: child,
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          opaque: opaque,
          barrierColor: barrierColor,
        );

  final Widget page;
  final Duration duration;
}

/// Scale transition for emphasis (dialogs, important content)
class ScalePageRoute<T> extends PageRouteBuilder<T> {
  ScalePageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 300),
    this.alignment = Alignment.center,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final scaleAnimation = Tween<double>(
              begin: 0.9,
              end: 1.0,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));

            return ScaleTransition(
              scale: scaleAnimation,
              alignment: alignment,
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
  final Alignment alignment;
}

/// Shared axis transition (horizontal, for tabs/sections)
class SharedAxisHorizontalPageRoute<T> extends PageRouteBuilder<T> {
  SharedAxisHorizontalPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 300),
    this.forward = true,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final direction = forward ? 1.0 : -1.0;

            final slideAnimation = Tween<Offset>(
              begin: Offset(0.3 * direction, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));

            final scaleAnimation = Tween<double>(
              begin: 0.95,
              end: 1.0,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));

            return SlideTransition(
              position: slideAnimation,
              child: ScaleTransition(
                scale: scaleAnimation,
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              ),
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
  final bool forward;
}

/// Shared axis transition (vertical, for drill-down navigation)
class SharedAxisVerticalPageRoute<T> extends PageRouteBuilder<T> {
  SharedAxisVerticalPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 300),
    this.forward = true,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final direction = forward ? 1.0 : -1.0;

            final slideAnimation = Tween<Offset>(
              begin: Offset(0.0, 0.15 * direction),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));

            final scaleAnimation = Tween<double>(
              begin: 0.95,
              end: 1.0,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));

            return SlideTransition(
              position: slideAnimation,
              child: ScaleTransition(
                scale: scaleAnimation,
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              ),
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
  final bool forward;
}

/// Container transform transition (hero-like card expansion)
class ContainerTransformPageRoute<T> extends PageRouteBuilder<T> {
  ContainerTransformPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 400),
    this.containerColor,
    this.scrimColor = Colors.black54,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return Stack(
              children: [
                // Scrim
                FadeTransition(
                  opacity: Tween<double>(begin: 0, end: 1).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: const Interval(0.0, 0.3),
                    ),
                  ),
                  child: Container(color: scrimColor),
                ),
                // Content with scale + fade
                ScaleTransition(
                  scale: Tween<double>(begin: 0.8, end: 1.0)
                      .animate(curvedAnimation),
                  child: FadeTransition(
                    opacity: curvedAnimation,
                    child: child,
                  ),
                ),
              ],
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          opaque: false,
        );

  final Widget page;
  final Duration duration;
  final Color? containerColor;
  final Color scrimColor;
}

/// Zoom transition (for important state changes)
class ZoomPageRoute<T> extends PageRouteBuilder<T> {
  ZoomPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 350),
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.fastOutSlowIn,
            );

            return ScaleTransition(
              scale:
                  Tween<double>(begin: 0.0, end: 1.0).animate(curvedAnimation),
              child: FadeTransition(
                opacity: curvedAnimation,
                child: child,
              ),
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
}

/// Circular reveal transition (for dramatic reveals)
class CircularRevealPageRoute<T> extends PageRouteBuilder<T> {
  CircularRevealPageRoute({
    required this.page,
    super.settings,
    this.duration = const Duration(milliseconds: 500),
    this.centerOffset,
  }) : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _CircularRevealTransition(
              animation: animation,
              centerOffset: centerOffset,
              child: child,
            );
          },
          transitionDuration: duration,
          reverseTransitionDuration: duration,
        );

  final Widget page;
  final Duration duration;
  final Offset? centerOffset;
}

class _CircularRevealTransition extends StatelessWidget {
  const _CircularRevealTransition({
    required this.animation,
    required this.child,
    this.centerOffset,
  });

  final Animation<double> animation;
  final Widget child;
  final Offset? centerOffset;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return ClipPath(
          clipper: _CircularRevealClipper(
            progress: Curves.easeOutCubic.transform(animation.value),
            centerOffset: centerOffset,
          ),
          child: child,
        );
      },
      child: child,
    );
  }
}

class _CircularRevealClipper extends CustomClipper<Path> {
  _CircularRevealClipper({
    required this.progress,
    this.centerOffset,
  });

  final double progress;
  final Offset? centerOffset;

  @override
  Path getClip(Size size) {
    final center = centerOffset ?? Offset(size.width / 2, size.height / 2);
    final maxRadius = math.sqrt(
      math.pow(math.max(center.dx, size.width - center.dx), 2) +
          math.pow(math.max(center.dy, size.height - center.dy), 2),
    );

    final radius = maxRadius * progress;

    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..close();
  }

  @override
  bool shouldReclip(_CircularRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}

// ============================================================================
// HERO TRANSITIONS
// ============================================================================

/// Custom hero flight shuttle for smoother transitions
class FlaireHeroFlightShuttleBuilder {
  static Widget flightShuttleBuilder(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection flightDirection,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final Hero toHero = toHeroContext.widget as Hero;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );

        return Material(
          color: Colors.transparent,
          child: Transform.scale(
            scale: 1.0 + math.sin(curvedAnimation.value * math.pi) * 0.05,
            child: Opacity(
              opacity: curvedAnimation.value.clamp(0.5, 1.0),
              child: toHero.child,
            ),
          ),
        );
      },
    );
  }
}

/// Rect tween for hero animations that provides smooth morphing
class FlaireRectTween extends RectTween {
  FlaireRectTween({
    super.begin,
    super.end,
  });

  @override
  Rect lerp(double t) {
    final curvedT = Curves.easeOutCubic.transform(t);
    return Rect.lerp(begin, end, curvedT)!;
  }
}

// ============================================================================
// TRANSITION UTILITIES
// ============================================================================

/// Navigator extension for easy transition usage
extension NavigatorTransitions on NavigatorState {
  /// Push with fade transition
  Future<T?> pushFade<T>(Widget page, {RouteSettings? settings}) {
    return push<T>(FadePageRoute(page: page, settings: settings));
  }

  /// Push with slide from right
  Future<T?> pushSlideRight<T>(Widget page, {RouteSettings? settings}) {
    return push<T>(SlideRightPageRoute(page: page, settings: settings));
  }

  /// Push with slide from bottom
  Future<T?> pushSlideUp<T>(Widget page, {RouteSettings? settings}) {
    return push<T>(SlideUpPageRoute(page: page, settings: settings));
  }

  /// Push with scale
  Future<T?> pushScale<T>(Widget page,
      {RouteSettings? settings, Alignment alignment = Alignment.center}) {
    return push<T>(
        ScalePageRoute(page: page, settings: settings, alignment: alignment));
  }

  /// Push with zoom
  Future<T?> pushZoom<T>(Widget page, {RouteSettings? settings}) {
    return push<T>(ZoomPageRoute(page: page, settings: settings));
  }

  /// Push with circular reveal
  Future<T?> pushCircularReveal<T>(Widget page,
      {RouteSettings? settings, Offset? centerOffset}) {
    return push<T>(CircularRevealPageRoute(
        page: page, settings: settings, centerOffset: centerOffset));
  }
}

/// BuildContext extension for navigation
extension ContextNavigatorTransitions on BuildContext {
  NavigatorState get _navigator => Navigator.of(this);

  /// Push with fade transition
  Future<T?> pushFade<T>(Widget page, {RouteSettings? settings}) {
    return _navigator.pushFade<T>(page, settings: settings);
  }

  /// Push with slide from right
  Future<T?> pushSlideRight<T>(Widget page, {RouteSettings? settings}) {
    return _navigator.pushSlideRight<T>(page, settings: settings);
  }

  /// Push with slide from bottom (modal style)
  Future<T?> pushSlideUp<T>(Widget page, {RouteSettings? settings}) {
    return _navigator.pushSlideUp<T>(page, settings: settings);
  }

  /// Push with scale
  Future<T?> pushScale<T>(Widget page,
      {RouteSettings? settings, Alignment alignment = Alignment.center}) {
    return _navigator.pushScale<T>(page,
        settings: settings, alignment: alignment);
  }

  /// Push replacement with fade
  Future<T?> pushReplacementFade<T, TO>(Widget page,
      {RouteSettings? settings, TO? result}) {
    return _navigator.pushReplacement<T, TO>(
        FadePageRoute(page: page, settings: settings),
        result: result);
  }
}

// ============================================================================
// ANIMATED SWITCHER TRANSITIONS
// ============================================================================

/// Reusable transitions for AnimatedSwitcher
class SwitcherTransitions {
  /// Fade transition
  static Widget fade(Widget child, Animation<double> animation) {
    return FadeTransition(opacity: animation, child: child);
  }

  /// Scale transition
  static Widget scale(Widget child, Animation<double> animation) {
    return ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      child: FadeTransition(opacity: animation, child: child),
    );
  }

  /// Slide up transition
  static Widget slideUp(Widget child, Animation<double> animation) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: FadeTransition(opacity: animation, child: child),
    );
  }

  /// Slide horizontal transition
  static Widget slideHorizontal(Widget child, Animation<double> animation) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: FadeTransition(opacity: animation, child: child),
    );
  }

  /// Size transition (height)
  static Widget size(Widget child, Animation<double> animation) {
    return SizeTransition(
      sizeFactor:
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      child: FadeTransition(opacity: animation, child: child),
    );
  }
}

/// Pre-configured AnimatedSwitcher for common use cases
class FlaireAnimatedSwitcher extends StatelessWidget {
  const FlaireAnimatedSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
    this.transitionType = SwitcherTransitionType.fade,
    this.switchInCurve = Curves.easeOut,
    this.switchOutCurve = Curves.easeIn,
  });

  final Widget child;
  final Duration duration;
  final SwitcherTransitionType transitionType;
  final Curve switchInCurve;
  final Curve switchOutCurve;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: switchInCurve,
      switchOutCurve: switchOutCurve,
      transitionBuilder: (child, animation) {
        switch (transitionType) {
          case SwitcherTransitionType.fade:
            return SwitcherTransitions.fade(child, animation);
          case SwitcherTransitionType.scale:
            return SwitcherTransitions.scale(child, animation);
          case SwitcherTransitionType.slideUp:
            return SwitcherTransitions.slideUp(child, animation);
          case SwitcherTransitionType.slideHorizontal:
            return SwitcherTransitions.slideHorizontal(child, animation);
          case SwitcherTransitionType.size:
            return SwitcherTransitions.size(child, animation);
        }
      },
      child: child,
    );
  }
}

enum SwitcherTransitionType {
  fade,
  scale,
  slideUp,
  slideHorizontal,
  size,
}

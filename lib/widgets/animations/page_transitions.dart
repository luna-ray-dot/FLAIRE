import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Custom page transition animations
class PageTransitions {
  /// Fade transition
  static Widget fadeTransition({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }

  /// Slide transition from right
  static Widget slideFromRight({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: child,
    );
  }

  /// Slide transition from left
  static Widget slideFromLeft({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: child,
    );
  }

  /// Slide transition from bottom
  static Widget slideFromBottom({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.0, 1.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: child,
    );
  }

  /// Slide transition from top
  static Widget slideFromTop({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.0, -1.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: child,
    );
  }

  /// Scale transition
  static Widget scaleTransition({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return ScaleTransition(
      scale: Tween<double>(
        begin: 0.0,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.elasticOut,
      )),
      child: child,
    );
  }

  /// Rotation transition
  static Widget rotationTransition({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return RotationTransition(
      turns: Tween<double>(
        begin: 0.0,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeInOut,
      )),
      child: child,
    );
  }

  /// Slide and fade transition
  static Widget slideAndFadeTransition({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
    Offset begin = const Offset(1.0, 0.0),
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: begin,
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  /// Scale and fade transition
  static Widget scaleAndFadeTransition({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
  }) {
    return ScaleTransition(
      scale: Tween<double>(
        begin: 0.8,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  /// Custom transition with multiple effects
  static Widget customTransition({
    required Widget child,
    required Animation<double> animation,
    Animation<double>? secondaryAnimation,
    List<TransitionEffect> effects = const [],
  }) {
    Widget result = child;

    for (final effect in effects) {
      result = _applyTransitionEffect(result, animation, effect);
    }

    return result;
  }

  static Widget _applyTransitionEffect(
    Widget child,
    Animation<double> animation,
    TransitionEffect effect,
  ) {
    switch (effect) {
      case TransitionEffect.fade:
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      case TransitionEffect.slideFromRight:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      case TransitionEffect.slideFromLeft:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-1.0, 0.0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      case TransitionEffect.slideFromBottom:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      case TransitionEffect.slideFromTop:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, -1.0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      case TransitionEffect.scale:
        return ScaleTransition(
          scale: Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).animate(animation),
          child: child,
        );
      case TransitionEffect.rotation:
        return RotationTransition(
          turns: Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).animate(animation),
          child: child,
        );
    }
  }
}

/// Transition effects enum
enum TransitionEffect {
  fade,
  slideFromRight,
  slideFromLeft,
  slideFromBottom,
  slideFromTop,
  scale,
  rotation,
}

/// Custom page route builder
class CustomPageRoute<T> extends PageRouteBuilder<T> {
  CustomPageRoute({
    required this.child,
    this.transitionType = TransitionType.slideFromRight,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeOutCubic,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: duration,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _buildTransitionStatic(
              transitionType,
              animation,
              secondaryAnimation,
              child,
            );
          },
        );
  final Widget child;
  final TransitionType transitionType;
  final Duration duration;
  final Curve curve;

  static Widget _buildTransitionStatic(
    TransitionType transitionType,
    Animation<double> animation,
    Animation<double>? secondaryAnimation,
    Widget child,
  ) {
    switch (transitionType) {
      case TransitionType.fade:
        return PageTransitions.fadeTransition(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.slideFromRight:
        return PageTransitions.slideFromRight(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.slideFromLeft:
        return PageTransitions.slideFromLeft(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.slideFromBottom:
        return PageTransitions.slideFromBottom(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.slideFromTop:
        return PageTransitions.slideFromTop(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.scale:
        return PageTransitions.scaleTransition(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.rotation:
        return PageTransitions.rotationTransition(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.slideAndFade:
        return PageTransitions.slideAndFadeTransition(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
      case TransitionType.scaleAndFade:
        return PageTransitions.scaleAndFadeTransition(
          child: child,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
        );
    }
  }
}

/// Transition types enum
enum TransitionType {
  fade,
  slideFromRight,
  slideFromLeft,
  slideFromBottom,
  slideFromTop,
  scale,
  rotation,
  slideAndFade,
  scaleAndFade,
}

/// Animated route observer
class AnimatedRouteObserver extends RouteObserver<PageRoute> {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _logRouteChange('PUSH', route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _logRouteChange('POP', route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _logRouteChange('REPLACE', newRoute);
  }

  void _logRouteChange(String action, Route<dynamic>? route) {
    if (route != null) {
      print('Route $action: ${route.settings.name}');
    }
  }
}

/// Hero transition wrapper
class HeroTransitionWrapper extends StatelessWidget {
  const HeroTransitionWrapper({
    super.key,
    required this.child,
    required this.heroTag,
    this.duration = const Duration(milliseconds: 300),
  });
  final Widget child;
  final String heroTag;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: heroTag,
      transitionOnUserGestures: true,
      child: child,
    );
  }
}

/// Staggered animation for lists
class StaggeredListAnimation extends StatelessWidget {
  const StaggeredListAnimation({
    super.key,
    required this.children,
    this.staggerDelay = const Duration(milliseconds: 100),
    this.animationDuration = const Duration(milliseconds: 600),
    this.curve = Curves.easeOutCubic,
  });
  final List<Widget> children;
  final Duration staggerDelay;
  final Duration animationDuration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: children.asMap().entries.map((entry) {
        final index = entry.key;
        final child = entry.value;

        return child
            .animate()
            .fadeIn(
              duration: animationDuration,
              delay:
                  Duration(milliseconds: index * staggerDelay.inMilliseconds),
            )
            .slideX(
              begin: 0.3,
              end: 0,
              duration: animationDuration,
              delay:
                  Duration(milliseconds: index * staggerDelay.inMilliseconds),
              curve: curve,
            );
      }).toList(),
    );
  }
}

/// Staggered grid animation
class StaggeredGridAnimation extends StatelessWidget {
  const StaggeredGridAnimation({
    super.key,
    required this.children,
    this.crossAxisCount = 2,
    this.staggerDelay = const Duration(milliseconds: 100),
    this.animationDuration = const Duration(milliseconds: 600),
    this.curve = Curves.easeOutCubic,
  });
  final List<Widget> children;
  final int crossAxisCount;
  final Duration staggerDelay;
  final Duration animationDuration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 1.2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: children.length,
      itemBuilder: (context, index) {
        final row = index ~/ crossAxisCount;
        final col = index % crossAxisCount;
        final delay =
            Duration(milliseconds: (row + col) * staggerDelay.inMilliseconds);

        return children[index]
            .animate()
            .fadeIn(
              duration: animationDuration,
              delay: delay,
            )
            .scale(
              begin: const Offset(0.8, 0.8),
              end: const Offset(1.0, 1.0),
              duration: animationDuration,
              delay: delay,
              curve: Curves.elasticOut,
            )
            .slideY(
              begin: 0.3,
              end: 0,
              duration: animationDuration,
              delay: delay,
              curve: curve,
            );
      },
    );
  }
}

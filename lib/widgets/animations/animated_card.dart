import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/haptic_feedback_service.dart';

/// A beautiful animated card with hover and tap effects
class AnimatedCard extends StatefulWidget {
  const AnimatedCard({
    super.key,
    required this.child,
    this.onTap,
    this.margin,
    this.padding,
    this.color,
    this.elevation,
    this.borderRadius,
    this.shadows,
    this.animationDuration = const Duration(milliseconds: 200),
    this.enableHover = true,
    this.enableTap = true,
    this.hoverScale = 1.02,
    this.tapScale = 0.98,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? elevation;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? shadows;
  final Duration animationDuration;
  final bool enableHover;
  final bool enableTap;
  final double hoverScale;
  final double tapScale;

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard>
    with TickerProviderStateMixin {
  late AnimationController _hoverController;
  late AnimationController _tapController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _elevationAnimation;
  late Animation<Color?> _colorAnimation;

  bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _hoverController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _tapController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.hoverScale,
    ).animate(CurvedAnimation(
      parent: _hoverController,
      curve: Curves.easeInOut,
    ));

    _elevationAnimation = Tween<double>(
      begin: widget.elevation ?? 2.0,
      end: (widget.elevation ?? 2.0) * 2,
    ).animate(CurvedAnimation(
      parent: _hoverController,
      curve: Curves.easeInOut,
    ));

    _colorAnimation = ColorTween(
      begin: widget.color ?? Colors.white,
      end: (widget.color ?? Colors.white).withValues(alpha: 0.95),
    ).animate(CurvedAnimation(
      parent: _hoverController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _hoverController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _onHoverEnter() {
    if (widget.enableHover) {
      setState(() => _isHovered = true);
      _hoverController.forward();
    }
  }

  void _onHoverExit() {
    if (widget.enableHover) {
      setState(() => _isHovered = false);
      _hoverController.reverse();
    }
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.enableTap) {
      setState(() => _isPressed = true);
      _tapController.forward();
    }
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.enableTap) {
      setState(() => _isPressed = false);
      _tapController.reverse();
    }
  }

  void _onTapCancel() {
    if (widget.enableTap) {
      setState(() => _isPressed = false);
      _tapController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _onHoverEnter(),
      onExit: (_) => _onHoverExit(),
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: widget.onTap != null
            ? () {
                HapticFeedbackService().buttonPress();
                widget.onTap!();
              }
            : null,
        child: AnimatedBuilder(
          animation: Listenable.merge([_hoverController, _tapController]),
          builder: (context, child) {
            final currentScale =
                _isPressed ? widget.tapScale : _scaleAnimation.value;

            return Transform.scale(
              scale: currentScale,
              child: Container(
                margin: widget.margin,
                decoration: BoxDecoration(
                  color: _colorAnimation.value,
                  borderRadius:
                      widget.borderRadius ?? BorderRadius.circular(12),
                  boxShadow: _getShadows(),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onTap != null
                        ? () {
                            HapticFeedbackService().buttonPress();
                            widget.onTap!();
                          }
                        : null,
                    borderRadius:
                        widget.borderRadius ?? BorderRadius.circular(12),
                    child: Container(
                      padding: widget.padding ?? const EdgeInsets.all(16),
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<BoxShadow> _getShadows() {
    if (widget.shadows != null) {
      return widget.shadows!
          .map((shadow) => BoxShadow(
                color: shadow.color.withValues(
                  alpha: _isHovered ? 1.0 : 0.5,
                ),
                blurRadius: shadow.blurRadius * (_isHovered ? 1.5 : 1.0),
                spreadRadius: shadow.spreadRadius,
                offset: shadow.offset,
              ))
          .toList();
    }

    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: _isHovered ? 0.15 : 0.08),
        blurRadius: _elevationAnimation.value,
        spreadRadius: _isHovered ? 1.0 : 0.0,
        offset: Offset(0, _elevationAnimation.value / 2),
      ),
    ];
  }
}

/// Animated list card with staggered animation
class AnimatedListCard extends StatelessWidget {
  const AnimatedListCard({
    super.key,
    required this.child,
    this.onTap,
    this.margin,
    this.padding,
    this.color,
    this.elevation,
    this.borderRadius,
    this.index = 0,
    this.delay = const Duration(milliseconds: 100),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? elevation;
  final BorderRadius? borderRadius;
  final int index;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return AnimatedCard(
      onTap: onTap,
      margin: margin,
      padding: padding,
      color: color,
      elevation: elevation,
      borderRadius: borderRadius,
      child: child,
    )
        .animate()
        .fadeIn(
          duration: 600.ms,
          delay: Duration(milliseconds: index * 100),
        )
        .slideX(
          begin: 0.3,
          end: 0,
          duration: 600.ms,
          delay: Duration(milliseconds: index * 100),
          curve: Curves.easeOutCubic,
        )
        .shimmer(
          duration: 1000.ms,
          delay: Duration(milliseconds: index * 100 + 200),
          color: Colors.white.withValues(alpha: 0.3),
        );
  }
}

/// Animated grid card with staggered animation
class AnimatedGridCard extends StatelessWidget {
  const AnimatedGridCard({
    super.key,
    required this.child,
    this.onTap,
    this.margin,
    this.padding,
    this.color,
    this.elevation,
    this.borderRadius,
    this.index = 0,
    this.crossAxisCount = 2,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? elevation;
  final BorderRadius? borderRadius;
  final int index;
  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    final row = index ~/ crossAxisCount;
    final col = index % crossAxisCount;
    final delay = Duration(milliseconds: (row + col) * 100);

    return AnimatedCard(
      onTap: onTap,
      margin: margin,
      padding: padding,
      color: color,
      elevation: elevation,
      borderRadius: borderRadius,
      child: child,
    )
        .animate()
        .fadeIn(
          duration: 600.ms,
          delay: delay,
        )
        .scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1.0, 1.0),
          duration: 600.ms,
          delay: delay,
          curve: Curves.elasticOut,
        )
        .slideY(
          begin: 0.3,
          end: 0,
          duration: 600.ms,
          delay: delay,
          curve: Curves.easeOutCubic,
        );
  }
}

/// Animated expansion card
class AnimatedExpansionCard extends StatefulWidget {
  const AnimatedExpansionCard({
    super.key,
    required this.header,
    required this.content,
    this.isExpanded = false,
    this.animationDuration = const Duration(milliseconds: 300),
    this.margin,
    this.padding,
    this.color,
    this.elevation,
    this.borderRadius,
  });
  final Widget header;
  final Widget content;
  final bool isExpanded;
  final Duration animationDuration;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? elevation;
  final BorderRadius? borderRadius;

  @override
  State<AnimatedExpansionCard> createState() => _AnimatedExpansionCardState();
}

class _AnimatedExpansionCardState extends State<AnimatedExpansionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );

    if (widget.isExpanded) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(AnimatedExpansionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExpanded != oldWidget.isExpanded) {
      if (widget.isExpanded) {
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

  @override
  Widget build(BuildContext context) {
    return AnimatedCard(
      margin: widget.margin,
      padding: widget.padding,
      color: widget.color,
      elevation: widget.elevation,
      borderRadius: widget.borderRadius,
      child: Column(
        children: [
          widget.header,
          SizeTransition(
            sizeFactor: _expandAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: widget.content,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated shimmer card for loading states
class AnimatedShimmerCard extends StatelessWidget {
  const AnimatedShimmerCard({
    super.key,
    this.width,
    this.height = 100,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1500),
  });
  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor ?? Colors.grey[300],
        borderRadius: borderRadius ?? BorderRadius.circular(12),
      ),
    )
        .animate()
        .shimmer(
          duration: duration,
          color: highlightColor ?? Colors.grey[100],
        )
        .fadeIn(duration: 300.ms);
  }
}

import 'package:flutter/material.dart';

/// MEDIUM #4: Animated Progress Indicator with smooth transitions
///
/// Provides smooth animations for progress bars to prevent jarring jumps.
/// Uses AnimatedContainer and Tween animations for natural progress updates.
class AnimatedProgressIndicator extends StatefulWidget {
  final double value; // 0.0 to 1.0
  final Color? color;
  final Color? backgroundColor;
  final double height;
  final Duration animationDuration;
  final Curve animationCurve;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final bool showPercentage;
  final TextStyle? percentageStyle;

  const AnimatedProgressIndicator({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor,
    this.height = 4.0,
    this.animationDuration = const Duration(milliseconds: 800),
    this.animationCurve = Curves.easeInOutCubic,
    this.borderRadius,
    this.semanticLabel,
    this.showPercentage = false,
    this.percentageStyle,
  });

  @override
  State<AnimatedProgressIndicator> createState() =>
      _AnimatedProgressIndicatorState();
}

class _AnimatedProgressIndicatorState extends State<AnimatedProgressIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _previousValue = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: widget.value.clamp(0.0, 1.0),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.animationCurve,
    ));

    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Only animate if value changed significantly (> 0.5%)
    if ((widget.value - oldWidget.value).abs() > 0.005) {
      _previousValue = oldWidget.value.clamp(0.0, 1.0);
      final newValue = widget.value.clamp(0.0, 1.0);

      _animation = Tween<double>(
        begin: _previousValue,
        end: newValue,
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: widget.animationCurve,
      ));

      _controller
        ..reset()
        ..forward();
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
    final progressColor = widget.color ?? theme.colorScheme.primary;
    final bgColor = widget.backgroundColor ?? progressColor.withValues(alpha: 0.2);

    return Semantics(
      label: widget.semanticLabel ??
          'Progress: ${(widget.value * 100).toStringAsFixed(0)}%',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius:
                widget.borderRadius ?? BorderRadius.circular(widget.height / 2),
            child: Stack(
              children: [
                // Background
                Container(
                  height: widget.height,
                  decoration: BoxDecoration(
                    color: bgColor,
                  ),
                ),
                // Animated foreground
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return FractionallySizedBox(
                      widthFactor: _animation.value,
                      child: Container(
                        height: widget.height,
                        decoration: BoxDecoration(
                          color: progressColor,
                          // Add subtle gradient for depth
                          gradient: LinearGradient(
                            colors: [
                              progressColor,
                              progressColor.withValues(alpha: 0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          if (widget.showPercentage) ...[
            const SizedBox(height: 4),
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Text(
                  '${(_animation.value * 100).toStringAsFixed(0)}%',
                  style: widget.percentageStyle ??
                      theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                  textAlign: TextAlign.end,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Circular animated progress indicator with smooth transitions
class AnimatedCircularProgressIndicator extends StatefulWidget {
  final double value; // 0.0 to 1.0
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? backgroundColor;
  final Duration animationDuration;
  final Curve animationCurve;
  final Widget? center;
  final bool showPercentage;
  final TextStyle? percentageStyle;

  const AnimatedCircularProgressIndicator({
    super.key,
    required this.value,
    this.size = 100,
    this.strokeWidth = 8.0,
    this.color,
    this.backgroundColor,
    this.animationDuration = const Duration(milliseconds: 800),
    this.animationCurve = Curves.easeInOutCubic,
    this.center,
    this.showPercentage = true,
    this.percentageStyle,
  });

  @override
  State<AnimatedCircularProgressIndicator> createState() =>
      _AnimatedCircularProgressIndicatorState();
}

class _AnimatedCircularProgressIndicatorState
    extends State<AnimatedCircularProgressIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: widget.value.clamp(0.0, 1.0),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.animationCurve,
    ));

    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedCircularProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    if ((widget.value - oldWidget.value).abs() > 0.005) {
      final previousValue = oldWidget.value.clamp(0.0, 1.0);
      final newValue = widget.value.clamp(0.0, 1.0);

      _animation = Tween<double>(
        begin: previousValue,
        end: newValue,
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: widget.animationCurve,
      ));

      _controller
        ..reset()
        ..forward();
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
    final progressColor = widget.color ?? theme.colorScheme.primary;
    final bgColor = widget.backgroundColor ?? progressColor.withValues(alpha: 0.2);

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Background circle
              SizedBox(
                width: widget.size,
                height: widget.size,
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: widget.strokeWidth,
                  valueColor: AlwaysStoppedAnimation<Color>(bgColor),
                ),
              ),
              // Animated foreground
              SizedBox(
                width: widget.size,
                height: widget.size,
                child: CircularProgressIndicator(
                  value: _animation.value,
                  strokeWidth: widget.strokeWidth,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              // Center content
              if (widget.center != null)
                widget.center!
              else if (widget.showPercentage)
                Text(
                  '${(_animation.value * 100).toStringAsFixed(0)}%',
                  style: widget.percentageStyle ??
                      theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: progressColor,
                      ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Animated linear progress indicator optimized for course progress
class AnimatedCourseProgressBar extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final int completedLessons;
  final int totalLessons;
  final bool showStats;
  final Duration animationDuration;

  const AnimatedCourseProgressBar({
    super.key,
    required this.progress,
    required this.completedLessons,
    required this.totalLessons,
    this.showStats = true,
    this.animationDuration = const Duration(milliseconds: 800),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showStats) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progress',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '$completedLessons / $totalLessons lessons',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        AnimatedProgressIndicator(
          value: progress,
          height: 8,
          animationDuration: animationDuration,
          animationCurve: Curves.easeInOutCubic,
          showPercentage: true,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

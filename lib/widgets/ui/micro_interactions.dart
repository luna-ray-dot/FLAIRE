import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/design_tokens.dart';

// Yellow/Gold color for XP/LP displays
const Color _xpGoldColor = Color(0xFFFFD700);

/// Micro-Interactions Library
/// Provides polished, delightful interactions across the app

// ============================================================================
// HAPTIC FEEDBACK TYPES
// ============================================================================

/// Types of haptic feedback for various interactions
enum HapticFeedbackType {
  light,
  medium,
  heavy,
  selection,
  impact,
  success,
  warning,
  error,
  soft,
  rigid,
}

// ============================================================================
// MICRO INTERACTIONS UTILITY CLASS
// ============================================================================

/// Static utility class for common micro-interactions
class MicroInteractions {
  MicroInteractions._();

  /// Perform haptic feedback based on type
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
      case HapticFeedbackType.impact:
        HapticFeedback.mediumImpact();
        break;
      case HapticFeedbackType.success:
        HapticFeedback.lightImpact();
        break;
      case HapticFeedbackType.warning:
        HapticFeedback.mediumImpact();
        break;
      case HapticFeedbackType.error:
        HapticFeedback.heavyImpact();
        break;
      case HapticFeedbackType.soft:
        HapticFeedback.lightImpact();
        break;
      case HapticFeedbackType.rigid:
        HapticFeedback.heavyImpact();
        break;
    }
  }

  /// Creates a pressable scale effect widget
  static Widget pressableScale({
    required Widget child,
    required VoidCallback onPressed,
    double scaleAmount = 0.95,
    Duration duration = const Duration(milliseconds: 100),
    bool hapticFeedback = true,
  }) {
    return _PressableScale(
      onPressed: onPressed,
      scaleAmount: scaleAmount,
      duration: duration,
      hapticFeedback: hapticFeedback,
      child: child,
    );
  }

  /// Creates a smooth toggle switch
  static Widget smoothToggle({
    required bool value,
    required ValueChanged<bool> onChanged,
    Color? activeColor,
    Color? inactiveColor,
    bool hapticFeedback = true,
  }) {
    return _SmoothToggle(
      value: value,
      onChanged: onChanged,
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      hapticFeedback: hapticFeedback,
    );
  }

  /// Creates an elevated card with interaction effects
  static Widget elevatedCard({
    required Widget child,
    VoidCallback? onTap,
    EdgeInsets? padding,
    BorderRadius? borderRadius,
    Color? backgroundColor,
    double elevation = 2,
    double pressedElevation = 0,
  }) {
    return _ElevatedCard(
      onTap: onTap,
      padding: padding,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      elevation: elevation,
      pressedElevation: pressedElevation,
      child: child,
    );
  }
}

/// Internal pressable scale widget
class _PressableScale extends StatefulWidget {
  const _PressableScale({
    required this.child,
    required this.onPressed,
    this.scaleAmount = 0.95,
    this.duration = const Duration(milliseconds: 100),
    this.hapticFeedback = true,
  });

  final Widget child;
  final VoidCallback onPressed;
  final double scaleAmount;
  final Duration duration;
  final bool hapticFeedback;

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        if (widget.hapticFeedback) {
          HapticFeedback.lightImpact();
        }
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? widget.scaleAmount : 1.0,
        duration: widget.duration,
        child: widget.child,
      ),
    );
  }
}

/// Internal smooth toggle widget
class _SmoothToggle extends StatelessWidget {
  const _SmoothToggle({
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.hapticFeedback = true,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final Color? inactiveColor;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (hapticFeedback) {
          HapticFeedback.selectionClick();
        }
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: value
              ? (activeColor ?? DesignTokens.primary)
              : (inactiveColor ?? DesignTokens.neutral400),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Internal elevated card widget
class _ElevatedCard extends StatefulWidget {
  const _ElevatedCard({
    required this.child,
    this.onTap,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.elevation = 2,
    this.pressedElevation = 0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final double elevation;
  final double pressedElevation;

  @override
  State<_ElevatedCard> createState() => _ElevatedCardState();
}

class _ElevatedCardState extends State<_ElevatedCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onTap != null
          ? (_) => setState(() => _isPressed = true)
          : null,
      onTapUp: widget.onTap != null
          ? (_) {
              setState(() => _isPressed = false);
              widget.onTap!();
            }
          : null,
      onTapCancel: widget.onTap != null
          ? () => setState(() => _isPressed = false)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: widget.padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: widget.backgroundColor ?? Theme.of(context).cardColor,
          borderRadius: widget.borderRadius ?? BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: _isPressed
                  ? widget.pressedElevation * 2
                  : widget.elevation * 4,
              offset: Offset(
                  0, _isPressed ? widget.pressedElevation : widget.elevation),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

// ============================================================================
// ANIMATED BUTTONS
// ============================================================================

/// Enhanced animated button with multiple effects
class AnimatedButton extends StatefulWidget {
  const AnimatedButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.onLongPress,
    this.style = AnimatedButtonStyle.scale,
    this.enabled = true,
    this.hapticFeedback = true,
    this.backgroundColor,
    this.borderRadius = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    this.elevation = 2,
    this.pressedElevation = 0,
    this.duration = const Duration(milliseconds: 150),
  });

  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final AnimatedButtonStyle style;
  final bool enabled;
  final bool hapticFeedback;
  final Color? backgroundColor;
  final double borderRadius;
  final EdgeInsets padding;
  final double elevation;
  final double pressedElevation;
  final Duration duration;

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

enum AnimatedButtonStyle {
  scale,
  bounce,
  glow,
  shimmer,
  press3D,
}

class _AnimatedButtonState extends State<AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _elevationAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.style == AnimatedButtonStyle.bounce ? 0.92 : 0.96,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.style == AnimatedButtonStyle.bounce
          ? Curves.easeOutBack
          : Curves.easeOutCubic,
    ));

    _elevationAnimation = Tween<double>(
      begin: widget.elevation,
      end: widget.pressedElevation,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (!widget.enabled) return;
    setState(() => _isPressed = true);
    _controller.forward();
    if (widget.hapticFeedback) {
      HapticFeedback.lightImpact();
    }
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = widget.backgroundColor ??
        (isDark ? DesignTokens.primaryDark : DesignTokens.primaryBase);

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.enabled ? widget.onPressed : null,
      onLongPress: widget.enabled ? widget.onLongPress : null,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          Widget button = Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              color: widget.enabled ? bgColor : bgColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: widget.style == AnimatedButtonStyle.press3D
                  ? [
                      BoxShadow(
                        color: bgColor.withValues(alpha: 0.3),
                        offset: Offset(0, _elevationAnimation.value * 2),
                        blurRadius: _elevationAnimation.value * 4,
                      ),
                    ]
                  : null,
            ),
            child: widget.child,
          );

          // Apply style-specific effects
          switch (widget.style) {
            case AnimatedButtonStyle.scale:
            case AnimatedButtonStyle.bounce:
            case AnimatedButtonStyle.press3D:
              return Transform.scale(
                scale: _scaleAnimation.value,
                child: button,
              );
            case AnimatedButtonStyle.glow:
              return AnimatedContainer(
                duration: widget.duration,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: _isPressed
                      ? [
                          BoxShadow(
                            color: bgColor.withValues(alpha: 0.6),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ]
                      : [],
                ),
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: button,
                ),
              );
            case AnimatedButtonStyle.shimmer:
              return _ShimmerButton(
                isPressed: _isPressed,
                scale: _scaleAnimation.value,
                borderRadius: widget.borderRadius,
                child: button,
              );
          }
        },
      ),
    );
  }
}

class _ShimmerButton extends StatefulWidget {
  const _ShimmerButton({
    required this.child,
    required this.isPressed,
    required this.scale,
    required this.borderRadius,
  });

  final Widget child;
  final bool isPressed;
  final double scale;
  final double borderRadius;

  @override
  State<_ShimmerButton> createState() => _ShimmerButtonState();
}

class _ShimmerButtonState extends State<_ShimmerButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: widget.scale,
      child: Stack(
        children: [
          widget.child,
          if (widget.isPressed)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                child: AnimatedBuilder(
                  animation: _shimmerController,
                  builder: (context, child) {
                    return ShaderMask(
                      shaderCallback: (bounds) {
                        return LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.3),
                            Colors.white.withValues(alpha: 0),
                          ],
                          stops: [
                            _shimmerController.value - 0.3,
                            _shimmerController.value,
                            _shimmerController.value + 0.3,
                          ].map((e) => e.clamp(0.0, 1.0)).toList(),
                        ).createShader(bounds);
                      },
                      blendMode: BlendMode.srcATop,
                      child: Container(color: Colors.white),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// ANIMATED COUNTERS
// ============================================================================

/// Animated number counter with smooth transitions
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.duration = const Duration(milliseconds: 500),
    this.curve = Curves.easeOutCubic,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.decimalPlaces = 0,
    this.separator = ',',
  });

  final num value;
  final Duration duration;
  final Curve curve;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final int decimalPlaces;
  final String separator;

  String _formatNumber(num value) {
    String numStr;
    if (decimalPlaces > 0) {
      numStr = value.toStringAsFixed(decimalPlaces);
    } else {
      numStr = value.round().toString();
    }

    // Add thousand separators
    if (separator.isNotEmpty) {
      final parts = numStr.split('.');
      parts[0] = parts[0].replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (match) => '${match[1]}$separator',
      );
      numStr = parts.join('.');
    }

    return '$prefix$numStr$suffix';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<num>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: curve,
      builder: (context, animatedValue, child) {
        return Text(
          _formatNumber(animatedValue),
          style: style ?? Theme.of(context).textTheme.headlineMedium,
        );
      },
    );
  }
}

/// XP counter with glow effect on change
class AnimatedXPCounter extends StatefulWidget {
  const AnimatedXPCounter({
    super.key,
    required this.value,
    this.style,
    this.showPlus = false,
  });

  final int value;
  final TextStyle? style;
  final bool showPlus;

  @override
  State<AnimatedXPCounter> createState() => _AnimatedXPCounterState();
}

class _AnimatedXPCounterState extends State<AnimatedXPCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  int _previousValue = 0;

  @override
  void initState() {
    super.initState();
    _previousValue = widget.value;
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void didUpdateWidget(AnimatedXPCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _previousValue = oldWidget.value;
      if (widget.value > oldWidget.value) {
        _glowController.forward(from: 0);
        HapticFeedback.mediumImpact();
      }
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final glowValue = Curves.easeOut.transform(_glowController.value);
        final isGlowing = _glowController.isAnimating;

        return Container(
          decoration: isGlowing
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color:
                          _xpGoldColor.withValues(alpha: 0.5 * (1 - glowValue)),
                      blurRadius: 20 * (1 - glowValue),
                      spreadRadius: 5 * (1 - glowValue),
                    ),
                  ],
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.showPlus && widget.value > _previousValue)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, -10 * (1 - value)),
                        child: Text(
                          '+',
                          style: (widget.style ??
                                  Theme.of(context).textTheme.headlineMedium)
                              ?.copyWith(
                            color: _xpGoldColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              AnimatedCounter(
                value: widget.value,
                style: widget.style,
                suffix: ' XP',
              ),
            ],
          ),
        );
      },
    );
  }
}

/// LP (Learning Points) counter with coin flip animation
class AnimatedLPCounter extends StatefulWidget {
  const AnimatedLPCounter({
    super.key,
    required this.value,
    this.style,
    this.iconSize = 20,
  });

  final int value;
  final TextStyle? style;
  final double iconSize;

  @override
  State<AnimatedLPCounter> createState() => _AnimatedLPCounterState();
}

class _AnimatedLPCounterState extends State<AnimatedLPCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _coinController;

  @override
  void initState() {
    super.initState();
    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void didUpdateWidget(AnimatedLPCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value > oldWidget.value) {
      _coinController.forward(from: 0);
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void dispose() {
    _coinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _coinController,
          builder: (context, child) {
            final rotation = _coinController.value * 2 * math.pi;
            return Transform(
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(rotation),
              alignment: Alignment.center,
              child: Container(
                width: widget.iconSize,
                height: widget.iconSize,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _xpGoldColor,
                      _xpGoldColor.withValues(alpha: 0.8),
                    ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _xpGoldColor.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'LP',
                    style: TextStyle(
                      fontSize: widget.iconSize * 0.4,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        AnimatedCounter(
          value: widget.value,
          style: widget.style,
          separator: ',',
        ),
      ],
    );
  }
}

// ============================================================================
// ANIMATED PROGRESS
// ============================================================================

/// Animated circular progress with percentage
class AnimatedCircularProgress extends StatelessWidget {
  const AnimatedCircularProgress({
    super.key,
    required this.value,
    this.size = 60,
    this.strokeWidth = 6,
    this.backgroundColor,
    this.progressColor,
    this.duration = const Duration(milliseconds: 800),
    this.showPercentage = true,
    this.child,
  });

  final double value;
  final double size;
  final double strokeWidth;
  final Color? backgroundColor;
  final Color? progressColor;
  final Duration duration;
  final bool showPercentage;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        backgroundColor ?? (isDark ? Colors.grey[800] : Colors.grey[300]);
    final pColor = progressColor ?? DesignTokens.primaryBase;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: animatedValue,
                strokeWidth: strokeWidth,
                backgroundColor: bgColor,
                valueColor: AlwaysStoppedAnimation(pColor),
                strokeCap: StrokeCap.round,
              ),
              Center(
                child: child ??
                    (showPercentage
                        ? Text(
                            '${(animatedValue * 100).round()}%',
                            style: TextStyle(
                              fontSize: size * 0.22,
                              fontWeight: FontWeight.bold,
                              color: pColor,
                            ),
                          )
                        : null),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Animated linear progress bar
class AnimatedLinearProgress extends StatelessWidget {
  const AnimatedLinearProgress({
    super.key,
    required this.value,
    this.height = 8,
    this.backgroundColor,
    this.progressColor,
    this.borderRadius = 4,
    this.duration = const Duration(milliseconds: 600),
    this.showGlow = true,
  });

  final double value;
  final double height;
  final Color? backgroundColor;
  final Color? progressColor;
  final double borderRadius;
  final Duration duration;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        backgroundColor ?? (isDark ? Colors.grey[800] : Colors.grey[300]);
    final pColor = progressColor ?? DesignTokens.primaryBase;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth * animatedValue;
              return Stack(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    width: width,
                    height: height,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          pColor,
                          pColor.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(borderRadius),
                      boxShadow: showGlow && animatedValue > 0.1
                          ? [
                              BoxShadow(
                                color: pColor.withValues(alpha: 0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED CHECKMARK
// ============================================================================

/// Animated checkmark with draw effect
class AnimatedCheckmark extends StatefulWidget {
  const AnimatedCheckmark({
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 3,
    this.duration = const Duration(milliseconds: 400),
    this.autoPlay = true,
  });

  final double size;
  final Color? color;
  final double strokeWidth;
  final Duration duration;
  final bool autoPlay;

  @override
  State<AnimatedCheckmark> createState() => AnimatedCheckmarkState();
}

class AnimatedCheckmarkState extends State<AnimatedCheckmark>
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
      curve: Curves.easeOutCubic,
    );

    if (widget.autoPlay) {
      _controller.forward();
    }
  }

  void play() {
    _controller.forward(from: 0);
    HapticFeedback.mediumImpact();
  }

  void reset() {
    _controller.reset();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) {
          return CustomPaint(
            painter: _CheckmarkPainter(
              progress: _animation.value,
              color: widget.color ?? DesignTokens.successBase,
              strokeWidth: widget.strokeWidth,
            ),
          );
        },
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  _CheckmarkPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Checkmark path: starts at left, goes down, then up-right
    final path = Path();
    final startX = size.width * 0.2;
    final startY = size.height * 0.5;
    final midX = size.width * 0.4;
    final midY = size.height * 0.7;
    final endX = size.width * 0.8;
    final endY = size.height * 0.3;

    // Calculate which part of the path to draw based on progress
    if (progress <= 0.5) {
      // First half: draw from start to mid
      final t = progress * 2;
      path.moveTo(startX, startY);
      path.lineTo(
        startX + (midX - startX) * t,
        startY + (midY - startY) * t,
      );
    } else {
      // Second half: complete first segment and draw to end
      path.moveTo(startX, startY);
      path.lineTo(midX, midY);

      final t = (progress - 0.5) * 2;
      path.lineTo(
        midX + (endX - midX) * t,
        midY + (endY - midY) * t,
      );
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ============================================================================
// ANIMATED SUCCESS/CELEBRATION
// ============================================================================

/// Success animation with checkmark and particles
class AnimatedSuccess extends StatefulWidget {
  const AnimatedSuccess({
    super.key,
    this.size = 80,
    this.color,
    this.showParticles = true,
    this.autoPlay = true,
    this.onComplete,
  });

  final double size;
  final Color? color;
  final bool showParticles;
  final bool autoPlay;
  final VoidCallback? onComplete;

  @override
  State<AnimatedSuccess> createState() => AnimatedSuccessState();
}

class AnimatedSuccessState extends State<AnimatedSuccess>
    with TickerProviderStateMixin {
  late AnimationController _circleController;
  late AnimationController _checkController;
  late AnimationController _particleController;
  late Animation<double> _circleAnimation;
  late Animation<double> _checkAnimation;

  @override
  void initState() {
    super.initState();

    _circleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _circleAnimation = CurvedAnimation(
      parent: _circleController,
      curve: Curves.easeOutBack,
    );
    _checkAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeOutCubic,
    );

    _circleController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _checkController.forward();
        if (widget.showParticles) {
          _particleController.forward();
        }
      }
    });

    _checkController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    if (widget.autoPlay) {
      play();
    }
  }

  void play() {
    _circleController.forward(from: 0);
    HapticFeedback.heavyImpact();
  }

  void reset() {
    _circleController.reset();
    _checkController.reset();
    _particleController.reset();
  }

  @override
  void dispose() {
    _circleController.dispose();
    _checkController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? DesignTokens.successBase;

    return SizedBox(
      width: widget.size * 1.5,
      height: widget.size * 1.5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Particles
          if (widget.showParticles)
            AnimatedBuilder(
              animation: _particleController,
              builder: (context, _) {
                return CustomPaint(
                  size: Size(widget.size * 1.5, widget.size * 1.5),
                  painter: _ParticlePainter(
                    progress: _particleController.value,
                    color: color,
                  ),
                );
              },
            ),
          // Circle background
          AnimatedBuilder(
            animation: _circleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _circleAnimation.value,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color,
                      width: 3,
                    ),
                  ),
                ),
              );
            },
          ),
          // Checkmark
          AnimatedBuilder(
            animation: _checkAnimation,
            builder: (context, _) {
              return SizedBox(
                width: widget.size * 0.5,
                height: widget.size * 0.5,
                child: CustomPaint(
                  painter: _CheckmarkPainter(
                    progress: _checkAnimation.value,
                    color: color,
                    strokeWidth: 4,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * 0.8)
      ..style = PaintingStyle.fill;

    // Draw 8 particles radiating outward
    for (int i = 0; i < 8; i++) {
      final angle = (i / 8) * 2 * math.pi;
      final distance = size.width * 0.4 * progress;
      final particleSize = 4.0 * (1 - progress);

      final offset = Offset(
        center.dx + math.cos(angle) * distance,
        center.dy + math.sin(angle) * distance,
      );

      canvas.drawCircle(offset, particleSize, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ============================================================================
// ANIMATED STREAK FIRE
// ============================================================================

/// Animated fire icon for streaks
class AnimatedStreakFire extends StatefulWidget {
  const AnimatedStreakFire({
    super.key,
    required this.streakCount,
    this.size = 32,
    this.animate = true,
  });

  final int streakCount;
  final double size;
  final bool animate;

  @override
  State<AnimatedStreakFire> createState() => _AnimatedStreakFireState();
}

class _AnimatedStreakFireState extends State<AnimatedStreakFire>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    if (widget.animate && widget.streakCount > 0) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(AnimatedStreakFire oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.streakCount > oldWidget.streakCount) {
      HapticFeedback.mediumImpact();
    }
    if (widget.animate && widget.streakCount > 0) {
      if (!_controller.isAnimating) {
        _controller.repeat();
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

  Color _getFireColor() {
    if (widget.streakCount >= 30) return Colors.blue;
    if (widget.streakCount >= 14) return Colors.purple;
    if (widget.streakCount >= 7) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final fireColor = _getFireColor();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1.0 + math.sin(_controller.value * 2 * math.pi) * 0.1;

        return Transform.scale(
          scale: scale,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Glow effect
              if (widget.streakCount > 0)
                Container(
                  width: widget.size * 1.5,
                  height: widget.size * 1.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: fireColor.withValues(
                            alpha: 0.3 +
                                math.sin(_controller.value * 4 * math.pi) *
                                    0.2),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              // Fire icon
              Icon(
                Icons.local_fire_department,
                size: widget.size,
                color: widget.streakCount > 0 ? fireColor : Colors.grey,
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// TOUCH RIPPLE EFFECT
// ============================================================================

/// Custom ripple effect that expands from touch point
class TouchRipple extends StatefulWidget {
  const TouchRipple({
    super.key,
    required this.child,
    this.onTap,
    this.rippleColor,
    this.borderRadius = BorderRadius.zero,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? rippleColor;
  final BorderRadius borderRadius;

  @override
  State<TouchRipple> createState() => _TouchRippleState();
}

class _TouchRippleState extends State<TouchRipple>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset? _tapPosition;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() => _tapPosition = details.localPosition);
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final rippleColor = widget.rippleColor ??
        Theme.of(context).primaryColor.withValues(alpha: 0.2);

    return GestureDetector(
      onTapDown: _onTapDown,
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: Stack(
          children: [
            widget.child,
            if (_tapPosition != null)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _RipplePainter(
                        center: _tapPosition!,
                        progress: _controller.value,
                        color: rippleColor,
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

class _RipplePainter extends CustomPainter {
  _RipplePainter({
    required this.center,
    required this.progress,
    required this.color,
  });

  final Offset center;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final maxRadius = math.sqrt(
      math.pow(math.max(center.dx, size.width - center.dx), 2) +
          math.pow(math.max(center.dy, size.height - center.dy), 2),
    );

    final paint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * color.opacity)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      center,
      maxRadius * progress,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RipplePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ============================================================================
// HOVER SCALE EFFECT
// ============================================================================

/// Widget that scales slightly on hover/focus
class HoverScale extends StatefulWidget {
  const HoverScale({
    super.key,
    required this.child,
    this.scale = 1.05,
    this.duration = const Duration(milliseconds: 200),
  });

  final Widget child;
  final double scale;
  final Duration duration;

  @override
  State<HoverScale> createState() => _HoverScaleState();
}

class _HoverScaleState extends State<HoverScale> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? widget.scale : 1.0,
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

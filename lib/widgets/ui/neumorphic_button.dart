import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Neumorphic button with soft shadows and tactile feel
/// Creates depth through dual shadows (light and dark)
class NeumorphicButton extends StatefulWidget {
  const NeumorphicButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.width,
    this.height = 56.0,
    this.borderRadius = 12.0,
    this.intensity = 0.7,
    this.padding = const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
    this.backgroundColor,
    this.style = NeumorphicStyle.flat,
    this.hapticFeedback = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final double? width;
  final double height;
  final double borderRadius;
  final double intensity;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final NeumorphicStyle style;
  final bool hapticFeedback;

  @override
  State<NeumorphicButton> createState() => _NeumorphicButtonState();
}

class _NeumorphicButtonState extends State<NeumorphicButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null) {
      setState(() => _isPressed = true);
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
    _handleRelease();
  }

  void _handleRelease() {
    if (_isPressed) {
      setState(() => _isPressed = false);
      _controller.reverse();
      widget.onPressed?.call();
      if (widget.hapticFeedback) {
        HapticFeedback.mediumImpact();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = widget.backgroundColor ??
        (isDark ? theme.colorScheme.surface : const Color(0xFFE0E5EC));

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            color: baseColor,
            boxShadow: _isPressed
                ? _getPressedShadows(baseColor, isDark)
                : _getDefaultShadows(baseColor, isDark),
          ),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: widget.padding,
              child: Center(
                child: DefaultTextStyle(
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: widget.onPressed == null
                        ? theme.disabledColor
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<BoxShadow> _getDefaultShadows(Color baseColor, bool isDark) {
    final lightShadow = isDark
        ? baseColor.withValues(alpha: 0.1)
        : const Color(0xFFFFFFFF).withValues(alpha: widget.intensity);
    final darkShadow = isDark
        ? Colors.black.withValues(alpha: widget.intensity * 0.5)
        : const Color(0xFFA3B1C6).withValues(alpha: widget.intensity);

    switch (widget.style) {
      case NeumorphicStyle.flat:
        return [
          BoxShadow(
            color: lightShadow,
            offset: const Offset(-6, -6),
            blurRadius: 12,
          ),
          BoxShadow(
            color: darkShadow,
            offset: const Offset(6, 6),
            blurRadius: 12,
          ),
        ];
      case NeumorphicStyle.convex:
        return [
          BoxShadow(
            color: lightShadow,
            offset: const Offset(-8, -8),
            blurRadius: 16,
          ),
          BoxShadow(
            color: darkShadow,
            offset: const Offset(8, 8),
            blurRadius: 16,
          ),
        ];
      case NeumorphicStyle.concave:
        return [
          BoxShadow(
            color: darkShadow,
            offset: const Offset(-6, -6),
            blurRadius: 12,
          ),
          BoxShadow(
            color: lightShadow,
            offset: const Offset(6, 6),
            blurRadius: 12,
          ),
        ];
    }
  }

  List<BoxShadow> _getPressedShadows(Color baseColor, bool isDark) {
    final lightShadow = isDark
        ? baseColor.withValues(alpha: 0.05)
        : const Color(0xFFFFFFFF).withValues(alpha: widget.intensity * 0.5);
    final darkShadow = isDark
        ? Colors.black.withValues(alpha: widget.intensity * 0.3)
        : const Color(0xFFA3B1C6).withValues(alpha: widget.intensity * 0.7);

    return [
      BoxShadow(
        color: darkShadow,
        offset: const Offset(-2, -2),
        blurRadius: 6,
        spreadRadius: -2,
      ),
      BoxShadow(
        color: lightShadow,
        offset: const Offset(2, 2),
        blurRadius: 6,
        spreadRadius: -2,
      ),
    ];
  }
}

/// Neumorphic style variants
enum NeumorphicStyle {
  /// Flat appearance with balanced shadows
  flat,

  /// Raised appearance with prominent shadows
  convex,

  /// Pressed/inset appearance with inverted shadows
  concave,
}

/// Neumorphic card with soft elevation
class NeumorphicCard extends StatelessWidget {
  const NeumorphicCard({
    super.key,
    required this.child,
    this.onTap,
    this.width,
    this.height,
    this.borderRadius = 16.0,
    this.intensity = 0.6,
    this.padding = const EdgeInsets.all(16.0),
    this.margin,
    this.backgroundColor,
    this.style = NeumorphicStyle.flat,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final double borderRadius;
  final double intensity;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final NeumorphicStyle style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = backgroundColor ??
        (isDark ? theme.colorScheme.surface : const Color(0xFFE0E5EC));

    final lightShadow = isDark
        ? baseColor.withValues(alpha: 0.1)
        : const Color(0xFFFFFFFF).withValues(alpha: intensity);
    final darkShadow = isDark
        ? Colors.black.withValues(alpha: intensity * 0.5)
        : const Color(0xFFA3B1C6).withValues(alpha: intensity);

    List<BoxShadow> shadows;
    switch (style) {
      case NeumorphicStyle.flat:
        shadows = [
          BoxShadow(
            color: lightShadow,
            offset: const Offset(-6, -6),
            blurRadius: 12,
          ),
          BoxShadow(
            color: darkShadow,
            offset: const Offset(6, 6),
            blurRadius: 12,
          ),
        ];
        break;
      case NeumorphicStyle.convex:
        shadows = [
          BoxShadow(
            color: lightShadow,
            offset: const Offset(-8, -8),
            blurRadius: 16,
          ),
          BoxShadow(
            color: darkShadow,
            offset: const Offset(8, 8),
            blurRadius: 16,
          ),
        ];
        break;
      case NeumorphicStyle.concave:
        shadows = [
          BoxShadow(
            color: darkShadow,
            offset: const Offset(-6, -6),
            blurRadius: 12,
          ),
          BoxShadow(
            color: lightShadow,
            offset: const Offset(6, 6),
            blurRadius: 12,
          ),
        ];
        break;
    }

    final container = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows,
      ),
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: container,
      );
    }

    return container;
  }
}

/// Neumorphic icon button
class NeumorphicIconButton extends StatelessWidget {
  const NeumorphicIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 48.0,
    this.iconSize = 24.0,
    this.borderRadius = 12.0,
    this.intensity = 0.7,
    this.backgroundColor,
    this.iconColor,
    this.hapticFeedback = true,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final double borderRadius;
  final double intensity;
  final Color? backgroundColor;
  final Color? iconColor;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return NeumorphicButton(
      onPressed: onPressed,
      width: size,
      height: size,
      borderRadius: borderRadius,
      intensity: intensity,
      padding: EdgeInsets.zero,
      backgroundColor: backgroundColor,
      hapticFeedback: hapticFeedback,
      child: Icon(
        icon,
        size: iconSize,
        color: iconColor ?? Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

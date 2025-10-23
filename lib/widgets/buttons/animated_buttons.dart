import 'package:flutter/material.dart';
import '../../core/design/design_tokens.dart';
import '../haptic/haptic_widgets.dart';

/// Animated button components with scale animations, loading states, and haptic feedback.
///
/// Provides:
/// - PrimaryButton: Main CTA with gradient background
/// - SecondaryButton: Secondary actions with outline style
/// - TertiaryButton: Low-emphasis text button
/// - IconButton: Icon-only button with haptics
/// - FloatingButton: Floating action button with animation
///
/// All buttons include:
/// - Scale animation on press (0.95x scale)
/// - Loading state with spinner
/// - Haptic feedback integration
/// - Design token compliance
/// - Disabled state handling

/// Primary button with gradient background and scale animation
class PrimaryButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget? icon;
  final bool fullWidth;
  final EdgeInsetsGeometry? padding;
  final double? fontSize;

  const PrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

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
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: isEnabled
            ? () {
                HapticService.feedback(HapticType.medium);
                widget.onPressed!();
              }
            : null,
        child: Container(
          width: widget.fullWidth ? double.infinity : null,
          padding: widget.padding ??
              EdgeInsets.symmetric(
                horizontal: DesignTokens.space6,
                vertical: DesignTokens.space4,
              ),
          decoration: BoxDecoration(
            gradient: isEnabled
                ? LinearGradient(
                    colors: [
                      DesignTokens.primary,
                      DesignTokens.primary.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isEnabled ? null : DesignTokens.neutral300,
            borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
            boxShadow: isEnabled ? [DesignTokens.shadowMD] : null,
          ),
          child: Row(
            mainAxisSize:
                widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      DesignTokens.neutral0,
                    ),
                  ),
                )
              else if (widget.icon != null) ...[
                widget.icon!,
                SizedBox(width: DesignTokens.space2),
              ],
              if (!widget.isLoading)
                Text(
                  widget.text,
                  style: DesignTokens.bodyLarge.copyWith(
                    color: isEnabled
                        ? DesignTokens.neutral0
                        : DesignTokens.neutral500,
                    fontWeight: FontWeight.w600,
                    fontSize: widget.fontSize,
                  ),
                ),
              if (widget.isLoading) ...[
                SizedBox(width: DesignTokens.space2),
                Text(
                  'Loading...',
                  style: DesignTokens.bodyMedium.copyWith(
                    color: DesignTokens.neutral0,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Secondary button with outline style and scale animation
class SecondaryButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget? icon;
  final bool fullWidth;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final Color? textColor;

  const SecondaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.fullWidth = false,
    this.padding,
    this.borderColor,
    this.textColor,
  });

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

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
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;
    final Color borderColor = widget.borderColor ?? DesignTokens.primary;
    final Color textColor = widget.textColor ?? DesignTokens.primary;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: isEnabled
            ? () {
                HapticService.feedback(HapticType.light);
                widget.onPressed!();
              }
            : null,
        child: Container(
          width: widget.fullWidth ? double.infinity : null,
          padding: widget.padding ??
              EdgeInsets.symmetric(
                horizontal: DesignTokens.space6,
                vertical: DesignTokens.space4,
              ),
          decoration: BoxDecoration(
            color: DesignTokens.neutral0,
            border: Border.all(
              color: isEnabled ? borderColor : DesignTokens.neutral300,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
          ),
          child: Row(
            mainAxisSize:
                widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(textColor),
                  ),
                )
              else if (widget.icon != null) ...[
                widget.icon!,
                SizedBox(width: DesignTokens.space2),
              ],
              if (!widget.isLoading)
                Text(
                  widget.text,
                  style: DesignTokens.bodyLarge.copyWith(
                    color: isEnabled ? textColor : DesignTokens.neutral500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (widget.isLoading) ...[
                SizedBox(width: DesignTokens.space2),
                Text(
                  'Loading...',
                  style: DesignTokens.bodyMedium.copyWith(
                    color: textColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tertiary button with text-only style and scale animation
class TertiaryButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget? icon;
  final Color? textColor;
  final double? fontSize;

  const TertiaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.textColor,
    this.fontSize,
  });

  @override
  State<TertiaryButton> createState() => _TertiaryButtonState();
}

class _TertiaryButtonState extends State<TertiaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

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
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;
    final Color textColor = widget.textColor ?? DesignTokens.primary;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: isEnabled
            ? () {
                HapticService.feedback(HapticType.light);
                widget.onPressed!();
              }
            : null,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: DesignTokens.space3,
            vertical: DesignTokens.space2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(textColor),
                  ),
                )
              else if (widget.icon != null) ...[
                widget.icon!,
                SizedBox(width: DesignTokens.space2),
              ],
              Text(
                widget.text,
                style: DesignTokens.bodyMedium.copyWith(
                  color: isEnabled ? textColor : DesignTokens.neutral500,
                  fontWeight: FontWeight.w600,
                  fontSize: widget.fontSize,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated icon button with haptic feedback
class AnimatedIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final Color? backgroundColor;
  final double size;
  final String? tooltip;
  final bool isLoading;

  const AnimatedIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.iconColor,
    this.backgroundColor,
    this.size = 48,
    this.tooltip,
    this.isLoading = false,
  });

  @override
  State<AnimatedIconButton> createState() => _AnimatedIconButtonState();
}

class _AnimatedIconButtonState extends State<AnimatedIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;

    Widget button = ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: isEnabled
            ? () {
                HapticService.feedback(HapticType.medium);
                widget.onPressed!();
              }
            : null,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.backgroundColor ?? DesignTokens.neutral100,
            shape: BoxShape.circle,
            boxShadow: isEnabled ? [DesignTokens.shadowSM] : null,
          ),
          child: Center(
            child: widget.isLoading
                ? SizedBox(
                    width: widget.size * 0.5,
                    height: widget.size * 0.5,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.iconColor ?? DesignTokens.primary,
                      ),
                    ),
                  )
                : Icon(
                    widget.icon,
                    color: isEnabled
                        ? (widget.iconColor ?? DesignTokens.primary)
                        : DesignTokens.neutral400,
                    size: widget.size * 0.5,
                  ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(
        message: widget.tooltip!,
        child: button,
      );
    }

    return button;
  }
}

/// Floating action button with scale animation and haptic feedback
class AnimatedFloatingButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? iconColor;
  final String? tooltip;
  final bool mini;
  final bool isLoading;

  const AnimatedFloatingButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.backgroundColor,
    this.iconColor,
    this.tooltip,
    this.mini = false,
    this.isLoading = false,
  });

  @override
  State<AnimatedFloatingButton> createState() => _AnimatedFloatingButtonState();
}

class _AnimatedFloatingButtonState extends State<AnimatedFloatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        child: FloatingActionButton(
          onPressed: widget.isLoading
              ? null
              : () {
                  context.haptic(HapticType.medium);
                  widget.onPressed?.call();
                },
          backgroundColor: isEnabled
              ? (widget.backgroundColor ?? DesignTokens.primary)
              : DesignTokens.neutral300,
          elevation: isEnabled ? 6 : 0,
          mini: widget.mini,
          tooltip: widget.tooltip,
          child: widget.isLoading
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      widget.iconColor ?? DesignTokens.neutral0,
                    ),
                  ),
                )
              : Icon(
                  widget.icon,
                  color: isEnabled
                      ? (widget.iconColor ?? DesignTokens.neutral0)
                      : DesignTokens.neutral500,
                ),
        ),
      ),
    );
  }
}

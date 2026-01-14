import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';

/// FLAIRE Button Component System
/// Beautiful, consistent buttons with multiple variants and states
class FlaireButton extends StatefulWidget {
  const FlaireButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.variant = FlaireButtonVariant.primary,
    this.size = FlaireButtonSize.medium,
    this.isLoading = false,
    this.isDisabled = false,
    this.fullWidth = false,
    this.leadingIcon,
    this.trailingIcon,
    this.gradient,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final FlaireButtonVariant variant;
  final FlaireButtonSize size;
  final bool isLoading;
  final bool isDisabled;
  final bool fullWidth;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Gradient? gradient;

  @override
  State<FlaireButton> createState() => _FlaireButtonState();
}

class _FlaireButtonState extends State<FlaireButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: DesignTokens.durationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: DesignTokens.curveEaseOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = true);
      _animationController.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = false);
      _animationController.reverse();
      widget.onPressed?.call();
    }
  }

  void _handleTapCancel() {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = false);
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.isDisabled || widget.isLoading;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: isDisabled ? 0.5 : 1.0,
              child: Container(
                width: widget.fullWidth ? double.infinity : null,
                height: _getHeight(),
                padding: _getPadding(),
                decoration: _getDecoration(),
                child: Row(
                  mainAxisSize:
                      widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.leadingIcon != null && !widget.isLoading) ...[
                      Icon(
                        widget.leadingIcon,
                        size: _getIconSize(),
                        color: _getContentColor(),
                      ),
                      SizedBox(width: DesignTokens.spaceSm),
                    ],
                    if (widget.isLoading)
                      SizedBox(
                        width: _getIconSize(),
                        height: _getIconSize(),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getContentColor(),
                          ),
                        ),
                      )
                    else
                      DefaultTextStyle(
                        style: TextStyle(
                          fontSize: _getFontSize(),
                          fontWeight: DesignTokens.fontWeightSemibold,
                          color: _getContentColor(),
                        ),
                        child: widget.child,
                      ),
                    if (widget.trailingIcon != null && !widget.isLoading) ...[
                      SizedBox(width: DesignTokens.spaceSm),
                      Icon(
                        widget.trailingIcon,
                        size: _getIconSize(),
                        color: _getContentColor(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  double _getHeight() {
    switch (widget.size) {
      case FlaireButtonSize.small:
        return 36;
      case FlaireButtonSize.medium:
        return 44;
      case FlaireButtonSize.large:
        return 52;
    }
  }

  EdgeInsets _getPadding() {
    switch (widget.size) {
      case FlaireButtonSize.small:
        return const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceMd,
          vertical: DesignTokens.spaceSm,
        );
      case FlaireButtonSize.medium:
        return const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceBase,
          vertical: DesignTokens.spaceMd,
        );
      case FlaireButtonSize.large:
        return const EdgeInsets.symmetric(
          horizontal: DesignTokens.spaceLg,
          vertical: DesignTokens.spaceBase,
        );
    }
  }

  double _getFontSize() {
    switch (widget.size) {
      case FlaireButtonSize.small:
        return DesignTokens.fontSizeSm;
      case FlaireButtonSize.medium:
        return DesignTokens.fontSizeBase;
      case FlaireButtonSize.large:
        return DesignTokens.fontSizeLg;
    }
  }

  double _getIconSize() {
    switch (widget.size) {
      case FlaireButtonSize.small:
        return DesignTokens.iconSm;
      case FlaireButtonSize.medium:
        return DesignTokens.iconBase;
      case FlaireButtonSize.large:
        return DesignTokens.iconMd;
    }
  }

  BoxDecoration _getDecoration() {
    switch (widget.variant) {
      case FlaireButtonVariant.primary:
        return BoxDecoration(
          gradient: widget.gradient ?? DesignTokens.primaryGradient,
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowMd,
        );
      case FlaireButtonVariant.secondary:
        return BoxDecoration(
          color: DesignTokens.secondaryBase,
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowMd,
        );
      case FlaireButtonVariant.outlined:
        return BoxDecoration(
          color: Colors.transparent,
          border: Border.all(
            color: DesignTokens.primaryBase,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
        );
      case FlaireButtonVariant.ghost:
        return BoxDecoration(
          color: _isPressed
              ? DesignTokens.primaryBase.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
        );
      case FlaireButtonVariant.danger:
        return BoxDecoration(
          gradient: DesignTokens.errorGradient,
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowMd,
        );
    }
  }

  Color _getContentColor() {
    switch (widget.variant) {
      case FlaireButtonVariant.primary:
      case FlaireButtonVariant.secondary:
      case FlaireButtonVariant.danger:
        return Colors.white;
      case FlaireButtonVariant.outlined:
      case FlaireButtonVariant.ghost:
        return DesignTokens.primaryBase;
    }
  }
}

/// Button variants
enum FlaireButtonVariant {
  primary,
  secondary,
  outlined,
  ghost,
  danger,
}

/// Button sizes
enum FlaireButtonSize {
  small,
  medium,
  large,
}

/// Icon Button - Circular or Square
class FlaireIconButton extends StatefulWidget {
  const FlaireIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = FlaireIconButtonSize.medium,
    this.variant = FlaireIconButtonVariant.primary,
    this.shape = FlaireIconButtonShape.circular,
    this.isLoading = false,
    this.isDisabled = false,
    this.badge,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final FlaireIconButtonSize size;
  final FlaireIconButtonVariant variant;
  final FlaireIconButtonShape shape;
  final bool isLoading;
  final bool isDisabled;
  final Widget? badge;

  @override
  State<FlaireIconButton> createState() => _FlaireIconButtonState();
}

class _FlaireIconButtonState extends State<FlaireIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: DesignTokens.durationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: DesignTokens.curveEaseOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = true);
      _animationController.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = false);
      _animationController.reverse();
      widget.onPressed?.call();
    }
  }

  void _handleTapCancel() {
    if (!widget.isDisabled && !widget.isLoading) {
      setState(() => _isPressed = false);
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.isDisabled || widget.isLoading;
    final double size = _getSize();

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Opacity(
                  opacity: isDisabled ? 0.5 : 1.0,
                  child: Container(
                    width: size,
                    height: size,
                    decoration: _getDecoration(),
                    child: Center(
                      child: widget.isLoading
                          ? SizedBox(
                              width: _getIconSize() * 0.8,
                              height: _getIconSize() * 0.8,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _getIconColor(),
                                ),
                              ),
                            )
                          : Icon(
                              widget.icon,
                              size: _getIconSize(),
                              color: _getIconColor(),
                            ),
                    ),
                  ),
                ),
                if (widget.badge != null)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: widget.badge!,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  double _getSize() {
    switch (widget.size) {
      case FlaireIconButtonSize.small:
        return 36;
      case FlaireIconButtonSize.medium:
        return 44;
      case FlaireIconButtonSize.large:
        return 52;
    }
  }

  double _getIconSize() {
    switch (widget.size) {
      case FlaireIconButtonSize.small:
        return DesignTokens.iconSm;
      case FlaireIconButtonSize.medium:
        return DesignTokens.iconBase;
      case FlaireIconButtonSize.large:
        return DesignTokens.iconMd;
    }
  }

  BoxDecoration _getDecoration() {
    final BorderRadius borderRadius =
        widget.shape == FlaireIconButtonShape.circular
            ? BorderRadius.circular(DesignTokens.radiusFull)
            : BorderRadius.circular(DesignTokens.radiusLg);

    switch (widget.variant) {
      case FlaireIconButtonVariant.primary:
        return BoxDecoration(
          gradient: DesignTokens.primaryGradient,
          borderRadius: borderRadius,
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowMd,
        );
      case FlaireIconButtonVariant.secondary:
        return BoxDecoration(
          color: DesignTokens.secondaryBase,
          borderRadius: borderRadius,
          boxShadow: _isPressed ? DesignTokens.shadowSm : DesignTokens.shadowMd,
        );
      case FlaireIconButtonVariant.outlined:
        return BoxDecoration(
          color: Colors.transparent,
          border: Border.all(
            color: DesignTokens.primaryBase,
            width: 2,
          ),
          borderRadius: borderRadius,
        );
      case FlaireIconButtonVariant.ghost:
        return BoxDecoration(
          color: _isPressed
              ? DesignTokens.primaryBase.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: borderRadius,
        );
    }
  }

  Color _getIconColor() {
    switch (widget.variant) {
      case FlaireIconButtonVariant.primary:
      case FlaireIconButtonVariant.secondary:
        return Colors.white;
      case FlaireIconButtonVariant.outlined:
      case FlaireIconButtonVariant.ghost:
        return DesignTokens.primaryBase;
    }
  }
}

enum FlaireIconButtonSize {
  small,
  medium,
  large,
}

enum FlaireIconButtonVariant {
  primary,
  secondary,
  outlined,
  ghost,
}

enum FlaireIconButtonShape {
  circular,
  square,
}

/// Floating Action Button with Animation
class FlaireFAB extends StatefulWidget {
  const FlaireFAB({
    super.key,
    required this.icon,
    required this.onPressed,
    this.label,
    this.gradient,
    this.isExtended = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? label;
  final Gradient? gradient;
  final bool isExtended;

  @override
  State<FlaireFAB> createState() => _FlaireFABState();
}

class _FlaireFABState extends State<FlaireFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: DesignTokens.durationNormal,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: DesignTokens.curveSpring,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: Container(
          height: 56,
          padding: widget.isExtended
              ? const EdgeInsets.symmetric(
                  horizontal: DesignTokens.spaceLg,
                  vertical: DesignTokens.spaceBase,
                )
              : null,
          decoration: BoxDecoration(
            gradient: widget.gradient ?? DesignTokens.accentGradient,
            borderRadius: BorderRadius.circular(
              widget.isExtended
                  ? DesignTokens.radius3xl
                  : DesignTokens.radiusFull,
            ),
            boxShadow: DesignTokens.shadowLg,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!widget.isExtended)
                SizedBox(
                  width: 56,
                  child: Center(
                    child: Icon(
                      widget.icon,
                      color: Colors.white,
                      size: DesignTokens.iconMd,
                    ),
                  ),
                )
              else ...[
                Icon(
                  widget.icon,
                  color: Colors.white,
                  size: DesignTokens.iconMd,
                ),
                if (widget.label != null) ...[
                  const SizedBox(width: DesignTokens.spaceSm),
                  Text(
                    widget.label!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: DesignTokens.fontSizeBase,
                      fontWeight: DesignTokens.fontWeightSemibold,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

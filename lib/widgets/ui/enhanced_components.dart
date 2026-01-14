import 'package:flutter/material.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// Enhanced Core Components with Mobile-First Design
///
/// Provides:
/// - Modern card designs with better spacing
/// - Enhanced buttons with loading states
/// - Improved input fields with better UX
/// - Accessible touch targets
/// - Consistent visual hierarchy

/// Enhanced Card Component
class EnhancedCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final double? elevation;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final bool isInteractive;
  final Widget? header;
  final Widget? footer;
  final List<BoxShadow>? shadows;

  const EnhancedCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.elevation,
    this.borderRadius,
    this.onTap,
    this.isInteractive = false,
    this.header,
    this.footer,
    this.shadows,
  });

  @override
  State<EnhancedCard> createState() => _EnhancedCardState();
}

class _EnhancedCardState extends State<EnhancedCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget cardContent = Container(
      padding: widget.padding ??
          const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.white,
        borderRadius: widget.borderRadius ??
            BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: widget.shadows ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.header != null) ...[
            widget.header!,
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ],
          widget.child,
          if (widget.footer != null) ...[
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
            widget.footer!,
          ],
        ],
      ),
    );

    if (widget.isInteractive || widget.onTap != null) {
      return AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: GestureDetector(
              onTap: widget.onTap,
              onTapDown: (_) => _animationController.forward(),
              onTapUp: (_) => _animationController.reverse(),
              onTapCancel: () => _animationController.reverse(),
              child: Container(
                margin: widget.margin ??
                    const EdgeInsets.all(MobileFirstDesignSystem.spacingS),
                child: cardContent,
              ),
            ),
          );
        },
      );
    }

    return Container(
      margin: widget.margin ??
          const EdgeInsets.all(MobileFirstDesignSystem.spacingS),
      child: cardContent,
    );
  }
}

/// Enhanced Button Component
class EnhancedButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ButtonType type;
  final ButtonSize size;
  final bool isLoading;
  final bool isFullWidth;
  final Color? backgroundColor;
  final Color? textColor;
  final EdgeInsetsGeometry? padding;

  const EnhancedButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.type = ButtonType.primary,
    this.size = ButtonSize.medium,
    this.isLoading = false,
    this.isFullWidth = false,
    this.backgroundColor,
    this.textColor,
    this.padding,
  });

  @override
  State<EnhancedButton> createState() => _EnhancedButtonState();
}

class _EnhancedButtonState extends State<EnhancedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final buttonStyle = _getButtonStyle();
    final buttonChild = _getButtonChild();

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTapDown: (_) => _animationController.forward(),
            onTapUp: (_) => _animationController.reverse(),
            onTapCancel: () => _animationController.reverse(),
            child: SizedBox(
              width: widget.isFullWidth ? double.infinity : null,
              child: ElevatedButton(
                onPressed: widget.isLoading ? null : widget.onPressed,
                style: buttonStyle,
                child: buttonChild,
              ),
            ),
          ),
        );
      },
    );
  }

  ButtonStyle _getButtonStyle() {
    final size = _getButtonSize();
    final colors = _getButtonColors();

    return ElevatedButton.styleFrom(
      backgroundColor: colors.backgroundColor,
      foregroundColor: colors.textColor,
      elevation: widget.type == ButtonType.primary ? 2 : 0,
      padding: widget.padding ?? size.padding,
      minimumSize: size.minimumSize,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        side: widget.type == ButtonType.outline
            ? BorderSide(color: colors.backgroundColor, width: 1.5)
            : BorderSide.none,
      ),
      textStyle: size.textStyle,
    );
  }

  Widget _getButtonChild() {
    if (widget.isLoading) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                widget.textColor ?? Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Text('Loading...'),
        ],
      );
    }

    if (widget.icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(widget.icon, size: 18),
          const SizedBox(width: 8),
          Text(widget.text),
        ],
      );
    }

    return Text(widget.text);
  }

  _ButtonSize _getButtonSize() {
    switch (widget.size) {
      case ButtonSize.small:
        return _ButtonSize(
          minimumSize: const Size(
            MobileFirstDesignSystem.touchTargetMin,
            MobileFirstDesignSystem.touchTargetMin,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: MobileFirstDesignSystem.spacingM,
            vertical: MobileFirstDesignSystem.spacingS,
          ),
          textStyle: MobileFirstTypography.labelMedium,
        );
      case ButtonSize.medium:
        return _ButtonSize(
          minimumSize: const Size(
            MobileFirstDesignSystem.touchTargetComfortable,
            MobileFirstDesignSystem.touchTargetComfortable,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: MobileFirstDesignSystem.spacingL,
            vertical: MobileFirstDesignSystem.spacingM,
          ),
          textStyle: MobileFirstTypography.labelLarge,
        );
      case ButtonSize.large:
        return _ButtonSize(
          minimumSize: const Size(
            MobileFirstDesignSystem.touchTargetLarge,
            MobileFirstDesignSystem.touchTargetLarge,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: MobileFirstDesignSystem.spacingXL,
            vertical: MobileFirstDesignSystem.spacingL,
          ),
          textStyle: MobileFirstTypography.labelLarge.copyWith(
            fontSize: MobileFirstDesignSystem.fontSizeL,
          ),
        );
    }
  }

  _ButtonColors _getButtonColors() {
    final backgroundColor = widget.backgroundColor;
    final textColor = widget.textColor;

    switch (widget.type) {
      case ButtonType.primary:
        return _ButtonColors(
          backgroundColor: backgroundColor ?? AppTheme.primaryColor,
          textColor: textColor ?? Colors.white,
        );
      case ButtonType.secondary:
        return _ButtonColors(
          backgroundColor: backgroundColor ?? Colors.grey[100] ?? Colors.grey,
          textColor: textColor ?? AppTheme.textPrimary,
        );
      case ButtonType.outline:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          textColor: textColor ?? AppTheme.primaryColor,
        );
      case ButtonType.text:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          textColor: textColor ?? AppTheme.primaryColor,
        );
    }
  }
}

/// Enhanced Input Field Component
class EnhancedInputField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final bool enabled;
  final int? maxLines;
  final int? maxLength;
  final InputType type;

  const EnhancedInputField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.type = InputType.standard,
  });

  @override
  State<EnhancedInputField> createState() => _EnhancedInputFieldState();
}

class _EnhancedInputFieldState extends State<EnhancedInputField>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _focusAnimation;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _focusAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: MobileFirstTypography.labelLarge.copyWith(
              color: _isFocused ? AppTheme.primaryColor : AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
        ],
        AnimatedBuilder(
          animation: _focusAnimation,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                boxShadow: _isFocused
                    ? [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: TextFormField(
                controller: widget.controller,
                keyboardType: widget.keyboardType,
                obscureText: widget.obscureText,
                enabled: widget.enabled,
                maxLines: widget.maxLines,
                maxLength: widget.maxLength,
                validator: widget.validator,
                onChanged: widget.onChanged,
                onFieldSubmitted: widget.onSubmitted,
                onTap: () {
                  setState(() {
                    _isFocused = true;
                  });
                  _animationController.forward();
                },
                onTapOutside: (_) {
                  setState(() {
                    _isFocused = false;
                  });
                  _animationController.reverse();
                },
                decoration: InputDecoration(
                  hintText: widget.hint,
                  errorText: widget.errorText,
                  prefixIcon: widget.prefixIcon,
                  suffixIcon: widget.suffixIcon,
                  filled: true,
                  fillColor: widget.enabled
                      ? Colors.grey.withValues(alpha: 0.05)
                      : Colors.grey.withValues(alpha: 0.1),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                    borderSide: BorderSide(
                      color: Colors.grey.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                    borderSide: BorderSide(
                      color: Colors.grey.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                    borderSide: const BorderSide(
                      color: AppTheme.primaryColor,
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                    borderSide: const BorderSide(
                      color: AppTheme.errorColor,
                      width: 1,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                    borderSide: const BorderSide(
                      color: AppTheme.errorColor,
                      width: 2,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: MobileFirstDesignSystem.spacingM,
                    vertical: MobileFirstDesignSystem.spacingM,
                  ),
                  hintStyle: MobileFirstTypography.bodyMedium.copyWith(
                    color: Colors.grey[500],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Enhanced List Tile Component
class EnhancedListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isSelected;
  final EdgeInsetsGeometry? contentPadding;

  const EnhancedListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.isSelected = false,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: MobileFirstDesignSystem.spacingM,
        vertical: MobileFirstDesignSystem.spacingXS,
      ),
      decoration: BoxDecoration(
        color: isSelected
            ? AppTheme.primaryColor.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
      ),
      child: ListTile(
        contentPadding: contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: MobileFirstDesignSystem.spacingM,
              vertical: MobileFirstDesignSystem.spacingS,
            ),
        leading: leading,
        title: Text(
          title,
          style: MobileFirstTypography.bodyLarge.copyWith(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle!,
                style: MobileFirstTypography.bodyMedium.copyWith(
                  color: isSelected
                      ? AppTheme.primaryColor.withValues(alpha: 0.8)
                      : AppTheme.textSecondary,
                ),
              )
            : null,
        trailing: trailing,
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
      ),
    );
  }
}

// Helper Classes
class _ButtonSize {
  final Size minimumSize;
  final EdgeInsetsGeometry padding;
  final TextStyle textStyle;

  _ButtonSize({
    required this.minimumSize,
    required this.padding,
    required this.textStyle,
  });
}

class _ButtonColors {
  final Color backgroundColor;
  final Color textColor;

  _ButtonColors({
    required this.backgroundColor,
    required this.textColor,
  });
}

// Enums
enum ButtonType {
  primary,
  secondary,
  outline,
  text,
}

enum ButtonSize {
  small,
  medium,
  large,
}

enum InputType {
  standard,
  search,
  password,
  email,
  number,
}

import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Social login button widget
class SocialLoginButton extends StatelessWidget {

  const SocialLoginButton({
    super.key,
    required this.onPressed,
    required this.text,
    required this.icon,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.width,
    this.height,
    this.padding,
    this.borderRadius = AppTheme.radiusM,
  });
  final VoidCallback onPressed;
  final String text;
  final IconData icon;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ?? AppTheme.surfaceColor;
    final effectiveTextColor = textColor ?? AppTheme.textPrimary;
    final effectiveBorderColor = borderColor ?? AppTheme.borderColor;

    return SizedBox(
      width: width,
      height: height ?? 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: effectiveBackgroundColor,
          foregroundColor: effectiveTextColor,
          side: BorderSide(color: effectiveBorderColor),
          padding: padding ??
              const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingL,
                vertical: AppTheme.spacingM,
              ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: effectiveTextColor,
            ),
            const SizedBox(width: AppTheme.spacingM),
            Text(
              text,
              style: AppTheme.labelLarge.copyWith(color: effectiveTextColor),
            ),
          ],
        ),
      ),
    );
  }
}

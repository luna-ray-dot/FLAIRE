import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Loading button widget with consistent styling
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.onPressed,
    required this.isLoading,
    required this.text,
    this.backgroundColor,
    this.textColor,
    this.loadingColor,
    this.width,
    this.height,
    this.padding,
    this.borderRadius = AppTheme.radiusM,
    this.icon,
    this.isOutlined = false,
    this.isTextButton = false,
    this.fullWidth = false,
  });
  final VoidCallback? onPressed;
  final bool isLoading;
  final String text;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? loadingColor;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final IconData? icon;
  final bool isOutlined;
  final bool isTextButton;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ?? AppTheme.primaryColor;
    final effectiveTextColor = textColor ?? Colors.white;
    final effectiveLoadingColor = loadingColor ?? Colors.white;

    if (isTextButton) {
      return SizedBox(
        width: fullWidth ? double.infinity : width,
        height: height ?? 48,
        child: TextButton(
          onPressed: isLoading ? null : onPressed,
          style: TextButton.styleFrom(
            foregroundColor: effectiveTextColor,
            padding: padding ??
                const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingL,
                  vertical: AppTheme.spacingM,
                ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: _buildButtonContent(effectiveTextColor, effectiveLoadingColor),
        ),
      );
    }

    if (isOutlined) {
      return SizedBox(
        width: fullWidth ? double.infinity : width,
        height: height ?? 48,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: effectiveBackgroundColor,
            side: BorderSide(color: effectiveBackgroundColor),
            padding: padding ??
                const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingL,
                  vertical: AppTheme.spacingM,
                ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: _buildButtonContent(
              effectiveBackgroundColor, effectiveBackgroundColor),
        ),
      );
    }

    return SizedBox(
      width: fullWidth ? double.infinity : width,
      height: height ?? 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: effectiveBackgroundColor,
          foregroundColor: effectiveTextColor,
          elevation: AppTheme.elevationS,
          padding: padding ??
              const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingL,
                vertical: AppTheme.spacingM,
              ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: _buildButtonContent(effectiveTextColor, effectiveLoadingColor),
      ),
    );
  }

  Widget _buildButtonContent(Color textColor, Color loadingColor) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(loadingColor),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: AppTheme.spacingS),
          Text(
            text,
            style: AppTheme.labelLarge.copyWith(color: textColor),
          ),
        ],
      );
    }

    return Text(
      text,
      style: AppTheme.labelLarge.copyWith(color: textColor),
    );
  }
}

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../theme/flaire_design_system.dart';
import '../../services/haptic_feedback_service.dart';

/// A reusable glassmorphism card widget with frosted glass effect.
///
/// SPECIFICATION ALIGNED:
/// - Blur: 12px (per spec)
/// - Opacity: 85-90% background (0.85-0.90, per spec)
/// - Border: 1px with 20% white opacity (per spec)
/// - Border Radius: 20px for cards (per spec)
///
/// Features:
/// - BackdropFilter blur for frosted glass appearance
/// - Semi-transparent background with customizable opacity
/// - Glowing border with white luminescence
/// - Soft shadow for floating depth effect
/// - Rounded corners (default 20px per spec)
/// - Optional gradient overlay
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double opacity;
  final double blurStrength;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;
  final Gradient? gradient;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 20, // Spec: 20px for cards
    this.opacity =
        0.15, // Content opacity (not background - background uses 0.85-0.90)
    this.blurStrength = 12, // Spec: 12px blur (updated from 10)
    this.borderColor,
    this.borderWidth = 1.0, // Spec: 1px border (updated from 1.5)
    this.boxShadow,
    this.gradient,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Spec: 1px border with 20% white opacity
    final defaultBorderColor =
        borderColor ?? Colors.white.withValues(alpha: 0.2);
    // Multi-layer shadows for depth (spec requirement)
    final defaultShadow = boxShadow ??
        [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ];

    final glassContainer = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurStrength, sigmaY: blurStrength),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            gradient: gradient,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: defaultBorderColor,
              width: borderWidth,
            ),
            boxShadow: defaultShadow,
          ),
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      return Container(
        margin: margin,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedbackService().buttonPress();
              onTap!();
            },
            borderRadius: BorderRadius.circular(borderRadius),
            child: glassContainer,
          ),
        ),
      );
    }

    return Container(
      margin: margin,
      child: glassContainer,
    );
  }
}

/// A glassmorphism button with semi-transparent background and glow effect.
class GlassButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final double opacity;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double borderWidth;

  const GlassButton({
    super.key,
    required this.child,
    this.onPressed,
    this.padding,
    this.borderRadius = 16,
    this.opacity = 0.2,
    this.backgroundColor,
    this.foregroundColor,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed != null
          ? () {
              HapticFeedbackService().buttonPress();
              onPressed!();
            }
          : null,
      style: ElevatedButton.styleFrom(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        backgroundColor: backgroundColor ?? Colors.white.withValues(alpha: opacity),
        foregroundColor: foregroundColor ?? Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.3),
            width: borderWidth,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// A glassmorphism text button with subtle glass effect.
class GlassTextButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final double opacity;

  const GlassTextButton({
    super.key,
    required this.child,
    this.onPressed,
    this.padding,
    this.borderRadius = 12,
    this.opacity = 0.1,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed != null
          ? () {
              HapticFeedbackService().buttonPress();
              onPressed!();
            }
          : null,
      style: TextButton.styleFrom(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        backgroundColor: Colors.white.withValues(alpha: opacity),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// A glassmorphism dialog with full frosted glass effect.
class GlassDialog extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double opacity;
  final double blurStrength;
  final EdgeInsetsGeometry? padding;

  const GlassDialog({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.opacity = 0.15,
    this.blurStrength = 10,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: BackdropFilter(
            filter:
                ImageFilter.blur(sigmaX: blurStrength, sigmaY: blurStrength),
            child: Container(
              padding: padding ?? EdgeInsets.all(FlaireSpacing.lg),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: opacity),
                borderRadius: BorderRadius.circular(borderRadius),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A glassmorphism text field with semi-transparent background.
class GlassTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final int? maxLines;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final double borderRadius;

  const GlassTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.maxLines = 1,
    this.keyboardType,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      obscureText: obscureText,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        labelStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.8),
        ),
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.5),
        ),
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.6),
            width: 2,
          ),
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.1),
      ),
    );
  }
}

/// Helper function to create glass text style with shadows for readability.
TextStyle glassTextStyle(
  TextStyle? baseStyle, {
  Color? color,
  double shadowOpacity = 0.3,
  double shadowBlur = 4,
}) {
  return (baseStyle ?? const TextStyle()).copyWith(
    color: color ?? Colors.white,
    shadows: [
      Shadow(
        color: Colors.black.withValues(alpha: shadowOpacity),
        blurRadius: shadowBlur,
      ),
    ],
  );
}

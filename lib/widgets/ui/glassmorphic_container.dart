import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../theme/flaire_design_system.dart';

/// Glassmorphic container with frosted glass effect
/// Provides backdrop blur, gradient borders, and semi-transparent backgrounds
/// Perfect for modals, dialogs, bottom sheets, and floating panels
///
/// SPECIFICATION ALIGNED:
/// - Blur: 12px (default, per spec)
/// - Opacity: 85-90% (0.85-0.90, per spec)
/// - Border: 1px with 20% white opacity (per spec)
/// - Border Radius: 20px for cards (per spec)
class GlasmorphicContainer extends StatelessWidget {
  const GlasmorphicContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.borderRadius = 20.0, // Spec: 20px for cards
    this.blur = 12.0, // Spec: 12px blur (updated from 20px)
    this.opacity = 0.87, // Spec: 85-90% (updated from 0.6 to 0.87)
    this.border = 1.0, // Spec: 1px border
    this.gradient,
    this.borderGradient,
    this.padding,
    this.margin,
    this.shadowColor,
    this.shadowBlur = 20.0,
    this.shadowOffset = const Offset(0, 10),
  });

  final Widget child;
  final double? width;
  final double? height;
  final double borderRadius;
  final double blur;
  final double opacity;
  final double border;
  final Gradient? gradient;
  final Gradient? borderGradient;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Default gradient for glassmorphic effect
    final defaultGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              theme.colorScheme.surface.withValues(alpha: opacity),
              theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: opacity * 0.8),
            ]
          : [
              Colors.white.withValues(alpha: opacity),
              Colors.white.withValues(alpha: opacity * 0.7),
            ],
    );

    // Default border gradient (Spec: 1px border with 20% white opacity)
    final defaultBorderGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              Colors.white.withValues(alpha: 0.2), // Spec: 20% white opacity
              Colors.white.withValues(alpha: 0.1),
            ]
          : [
              Colors.white.withValues(alpha: 0.2), // Spec: 20% white opacity
              Colors.white.withValues(alpha: 0.15),
            ],
    );

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: shadowColor ??
                (isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.1)),
            blurRadius: shadowBlur,
            offset: shadowOffset,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            decoration: BoxDecoration(
              gradient: gradient ?? defaultGradient,
              borderRadius: BorderRadius.circular(borderRadius),
              border: border > 0
                  ? Border.all(
                      width: border,
                      color: Colors.transparent,
                    )
                  : null,
            ),
            // Add border gradient overlay
            foregroundDecoration: border > 0
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadius),
                    border: Border.all(
                      width: border,
                      color: Colors.transparent,
                    ),
                    gradient: borderGradient ?? defaultBorderGradient,
                  )
                : null,
            padding: padding ?? EdgeInsets.all(FlaireSpacing.md),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Glassmorphic card variant with elevation
class GlasmorphicCard extends StatelessWidget {
  const GlasmorphicCard({
    super.key,
    required this.child,
    this.onTap,
    this.width,
    this.height,
    this.borderRadius = 16.0,
    this.blur = 15.0,
    this.opacity = 0.7,
    this.padding,
    this.margin,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final double borderRadius;
  final double blur;
  final double opacity;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final container = GlasmorphicContainer(
      width: width,
      height: height,
      borderRadius: borderRadius,
      blur: blur,
      opacity: opacity,
      padding: padding,
      margin: margin,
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

/// Glassmorphic bottom sheet
class GlasmorphicBottomSheet extends StatelessWidget {
  const GlasmorphicBottomSheet({
    super.key,
    required this.child,
    this.height,
    this.blur = 25.0,
    this.opacity = 0.85,
    this.borderRadius = 28.0,
  });

  final Widget child;
  final double? height;
  final double blur;
  final double opacity;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return GlasmorphicContainer(
      width: double.infinity,
      height: height,
      borderRadius: borderRadius,
      blur: blur,
      opacity: opacity,
      border: 1.5,
      shadowBlur: 30.0,
      shadowOffset: const Offset(0, -10),
      padding: EdgeInsets.only(
        left: 24.0,
        right: 24.0,
        top: 24.0,
        bottom: MediaQuery.of(context).padding.bottom + 24.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle indicator
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(child: child),
        ],
      ),
    );
  }

  /// Show glassmorphic bottom sheet
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    double? height,
    double blur = 25.0,
    double opacity = 0.85,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      isScrollControlled: true,
      builder: (context) => GlasmorphicBottomSheet(
        height: height,
        blur: blur,
        opacity: opacity,
        child: child,
      ),
    );
  }
}

/// Glassmorphic dialog
class GlasmorphicDialog extends StatelessWidget {
  const GlasmorphicDialog({
    super.key,
    this.title,
    required this.content,
    this.actions,
    this.width,
    this.blur = 20.0,
    this.opacity = 0.8,
  });

  final Widget? title;
  final Widget content;
  final List<Widget>? actions;
  final double? width;
  final double blur;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: GlasmorphicContainer(
        width: width ?? 340,
        borderRadius: 24.0,
        blur: blur,
        opacity: opacity,
        border: 1.5,
        padding: EdgeInsets.all(FlaireSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              DefaultTextStyle(
                style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                child: title!,
              ),
              const SizedBox(height: 16),
            ],
            Flexible(
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.bodyMedium!,
                child: content,
              ),
            ),
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions!
                    .map((action) => Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: action,
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Show glassmorphic dialog
  static Future<T?> show<T>({
    required BuildContext context,
    Widget? title,
    required Widget content,
    List<Widget>? actions,
    double? width,
    double blur = 20.0,
    double opacity = 0.8,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => GlasmorphicDialog(
        title: title,
        content: content,
        actions: actions,
        width: width,
        blur: blur,
        opacity: opacity,
      ),
    );
  }
}

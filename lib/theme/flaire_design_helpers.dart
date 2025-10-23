import 'dart:math' show pow;
import 'package:flutter/material.dart';
import 'flaire_design_system.dart';

/// Helper utilities for FLAIRE Design System
///
/// Provides convenient methods and extensions for working with
/// the design system in a consistent way.

// ============================================================================
// CONTEXT EXTENSIONS
// ============================================================================

extension FlaireContextExtensions on BuildContext {
  /// Get current theme mode (light/dark)
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  /// Get text theme
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Get color scheme
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Get screen size
  Size get screenSize => MediaQuery.of(this).size;

  /// Get screen width
  double get screenWidth => MediaQuery.of(this).size.width;

  /// Get screen height
  double get screenHeight => MediaQuery.of(this).size.height;

  /// Check if mobile
  bool get isMobile => FlaireBreakpoints.isMobile(this);

  /// Check if tablet
  bool get isTablet => FlaireBreakpoints.isTablet(this);

  /// Check if desktop
  bool get isDesktop => FlaireBreakpoints.isDesktop(this);

  /// Check if animations should be reduced (accessibility)
  bool get reduceMotions => MediaQuery.of(this).disableAnimations;

  /// Show snackbar with design system styling
  void showFlaireSnackbar(
    String message, {
    Color? backgroundColor,
    Color? textColor,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
    IconData? icon,
  }) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: textColor ?? FlaireColors.white, size: 20),
              SizedBox(width: FlaireSpacing.sm),
            ],
            Expanded(
              child: Text(
                message,
                style: FlaireTypography.bodyMedium.copyWith(
                  color: textColor ?? FlaireColors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor ?? FlaireColors.neutral800,
        duration: duration,
        action: action,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: FlaireBorderRadius.mdRadius,
        ),
        margin: EdgeInsets.all(FlaireSpacing.md),
      ),
    );
  }

  /// Show success snackbar
  void showSuccessSnackbar(String message) {
    showFlaireSnackbar(
      message,
      backgroundColor: FlaireColors.success,
      icon: Icons.check_circle,
    );
  }

  /// Show error snackbar
  void showErrorSnackbar(String message) {
    showFlaireSnackbar(
      message,
      backgroundColor: FlaireColors.error,
      icon: Icons.error,
    );
  }

  /// Show warning snackbar
  void showWarningSnackbar(String message) {
    showFlaireSnackbar(
      message,
      backgroundColor: FlaireColors.warning,
      icon: Icons.warning,
    );
  }

  /// Show info snackbar
  void showInfoSnackbar(String message) {
    showFlaireSnackbar(
      message,
      backgroundColor: FlaireColors.info,
      icon: Icons.info,
    );
  }
}

// ============================================================================
// TEXT STYLE EXTENSIONS
// ============================================================================

extension FlaireTextStyleExtensions on TextStyle {
  /// Apply primary color
  TextStyle get primary => copyWith(color: FlaireColors.primary);

  /// Apply secondary color
  TextStyle get secondary => copyWith(color: FlaireColors.secondary);

  /// Apply accent color
  TextStyle get accent => copyWith(color: FlaireColors.accent);

  /// Apply success color
  TextStyle get success => copyWith(color: FlaireColors.success);

  /// Apply warning color
  TextStyle get warning => copyWith(color: FlaireColors.warning);

  /// Apply error color
  TextStyle get error => copyWith(color: FlaireColors.error);

  /// Apply info color
  TextStyle get info => copyWith(color: FlaireColors.info);

  /// Make text bold
  TextStyle get bold => copyWith(fontWeight: FontWeight.bold);

  /// Make text semi-bold
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);

  /// Make text italic
  TextStyle get italic => copyWith(fontStyle: FontStyle.italic);

  /// Add underline
  TextStyle get underline => copyWith(decoration: TextDecoration.underline);

  /// Apply custom color
  TextStyle withColor(Color color) => copyWith(color: color);

  /// Apply custom size
  TextStyle withSize(double size) => copyWith(fontSize: size);

  /// Apply custom weight
  TextStyle withWeight(FontWeight weight) => copyWith(fontWeight: weight);
}

// ============================================================================
// ANIMATION HELPERS
// ============================================================================

class FlaireAnimationHelper {
  FlaireAnimationHelper._();

  /// Get animation duration based on context (reduced motion support)
  static Duration getDuration(Duration standard, BuildContext context) {
    return context.reduceMotions ? Duration.zero : standard;
  }

  /// Create a curved animation
  static Animation<double> createCurvedAnimation({
    required AnimationController controller,
    Curve curve = Curves.easeOut,
  }) {
    return CurvedAnimation(
      parent: controller,
      curve: curve,
    );
  }
}

// ============================================================================
// SPACING HELPERS
// ============================================================================

class FlaireSpacingHelpers {
  FlaireSpacingHelpers._();

  /// Horizontal spacing
  static Widget horizontalXs() => SizedBox(width: FlaireSpacing.xs);
  static Widget horizontalSm() => SizedBox(width: FlaireSpacing.sm);
  static Widget horizontalMd() => SizedBox(width: FlaireSpacing.md);
  static Widget horizontalLg() => SizedBox(width: FlaireSpacing.lg);
  static Widget horizontalXl() => SizedBox(width: FlaireSpacing.xl);
  static Widget horizontal(double width) => SizedBox(width: width);

  /// Vertical spacing
  static Widget verticalXs() => SizedBox(height: FlaireSpacing.xs);
  static Widget verticalSm() => SizedBox(height: FlaireSpacing.sm);
  static Widget verticalMd() => SizedBox(height: FlaireSpacing.md);
  static Widget verticalLg() => SizedBox(height: FlaireSpacing.lg);
  static Widget verticalXl() => SizedBox(height: FlaireSpacing.xl);
  static Widget vertical(double height) => SizedBox(height: height);
}

// Short aliases
Widget get spaceXs => FlaireSpacingHelpers.verticalXs();
Widget get spaceSm => FlaireSpacingHelpers.verticalSm();
Widget get spaceMd => FlaireSpacingHelpers.verticalMd();
Widget get spaceLg => FlaireSpacingHelpers.verticalLg();
Widget get spaceXl => FlaireSpacingHelpers.verticalXl();

Widget get hSpaceXs => FlaireSpacingHelpers.horizontalXs();
Widget get hSpaceSm => FlaireSpacingHelpers.horizontalSm();
Widget get hSpaceMd => FlaireSpacingHelpers.horizontalMd();
Widget get hSpaceLg => FlaireSpacingHelpers.horizontalLg();
Widget get hSpaceXl => FlaireSpacingHelpers.horizontalXl();

// ============================================================================
// COLOR HELPERS
// ============================================================================

class FlaireColorHelpers {
  FlaireColorHelpers._();

  /// Get text color based on theme
  static Color textPrimary(BuildContext context) {
    return context.isDarkMode
        ? FlaireColors.textPrimaryDark
        : FlaireColors.textPrimary;
  }

  static Color textSecondary(BuildContext context) {
    return context.isDarkMode
        ? FlaireColors.textSecondaryDark
        : FlaireColors.textSecondary;
  }

  static Color textTertiary(BuildContext context) {
    return context.isDarkMode
        ? FlaireColors.textTertiaryDark
        : FlaireColors.textTertiary;
  }

  /// Get surface color based on theme
  static Color surface(BuildContext context) {
    return context.isDarkMode ? FlaireColors.surfaceDark : FlaireColors.surface;
  }

  static Color background(BuildContext context) {
    return context.isDarkMode
        ? FlaireColors.backgroundDark
        : FlaireColors.background;
  }

  static Color card(BuildContext context) {
    return context.isDarkMode ? FlaireColors.cardDark : FlaireColors.card;
  }

  /// Get border color based on theme
  static Color border(BuildContext context) {
    return context.isDarkMode ? FlaireColors.borderDark : FlaireColors.border;
  }

  static Color divider(BuildContext context) {
    return context.isDarkMode ? FlaireColors.dividerDark : FlaireColors.divider;
  }

  /// Check contrast ratio (WCAG compliance)
  static double calculateContrastRatio(Color foreground, Color background) {
    final fgLuminance = _calculateLuminance(foreground);
    final bgLuminance = _calculateLuminance(background);

    final lighter = fgLuminance > bgLuminance ? fgLuminance : bgLuminance;
    final darker = fgLuminance > bgLuminance ? bgLuminance : fgLuminance;

    return (lighter + 0.05) / (darker + 0.05);
  }

  static double _calculateLuminance(Color color) {
    final r = _linearize(color.red / 255.0);
    final g = _linearize(color.green / 255.0);
    final b = _linearize(color.blue / 255.0);

    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double _linearize(double value) {
    if (value <= 0.03928) {
      return value / 12.92;
    }
    return pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  /// Check if color contrast meets WCAG AA (4.5:1 for normal text)
  static bool meetsWcagAa(Color foreground, Color background) {
    return calculateContrastRatio(foreground, background) >= 4.5;
  }

  /// Check if color contrast meets WCAG AAA (7:1 for normal text)
  static bool meetsWcagAaa(Color foreground, Color background) {
    return calculateContrastRatio(foreground, background) >= 7.0;
  }
}

// ============================================================================
// RESPONSIVE LAYOUT BUILDER
// ============================================================================

class FlaireResponsiveLayout extends StatelessWidget {
  const FlaireResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
    this.wide,
  });

  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;
  final Widget? wide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        if (width >= FlaireBreakpoints.wide && wide != null) {
          return wide!;
        } else if (width >= FlaireBreakpoints.desktop && desktop != null) {
          return desktop!;
        } else if (width >= FlaireBreakpoints.tablet && tablet != null) {
          return tablet!;
        }
        return mobile;
      },
    );
  }
}

// ============================================================================
// ORIENTATION AWARE LAYOUT
// ============================================================================

class FlaireOrientationLayout extends StatelessWidget {
  const FlaireOrientationLayout({
    super.key,
    required this.portrait,
    required this.landscape,
  });

  final Widget portrait;
  final Widget landscape;

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        if (orientation == Orientation.landscape) {
          return landscape;
        }
        return portrait;
      },
    );
  }
}

// ============================================================================
// SAFE AREA HELPERS
// ============================================================================

class FlaireSafeArea {
  FlaireSafeArea._();

  /// Get safe area padding
  static EdgeInsets getPadding(BuildContext context) {
    return MediaQuery.of(context).padding;
  }

  /// Get safe area top
  static double getTop(BuildContext context) {
    return MediaQuery.of(context).padding.top;
  }

  /// Get safe area bottom
  static double getBottom(BuildContext context) {
    return MediaQuery.of(context).padding.bottom;
  }
}

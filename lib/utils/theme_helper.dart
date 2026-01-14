import 'package:flutter/material.dart';

/// Extension to provide theme-aware colors throughout the app
///
/// This ensures all colors adapt properly to light/dark mode.
/// Usage: context.primaryColor, context.textPrimary, etc.
extension ThemeColorExtension on BuildContext {
  /// Get the current color scheme
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Get the current text theme
  TextTheme get textTheme => Theme.of(this).textTheme;

  // ============================================================
  // PRIMARY COLORS
  // ============================================================

  /// Primary brand color
  Color get primaryColor => colorScheme.primary;

  /// Color for text/icons on primary color
  Color get onPrimaryColor => colorScheme.onPrimary;

  /// Secondary brand color
  Color get secondaryColor => colorScheme.secondary;

  /// Color for text/icons on secondary color
  Color get onSecondaryColor => colorScheme.onSecondary;

  // ============================================================
  // SURFACE & BACKGROUND COLORS
  // ============================================================

  /// Surface color (cards, dialogs, etc.)
  Color get surfaceColor => colorScheme.surface;

  /// Color for text/icons on surface
  Color get onSurfaceColor => colorScheme.onSurface;

  /// Background color (scaffold background)
  Color get backgroundColor => colorScheme.background;

  /// Color for text/icons on background
  Color get onBackgroundColor => colorScheme.onBackground;

  // ============================================================
  // ERROR COLORS
  // ============================================================

  /// Error color (red)
  Color get errorColor => colorScheme.error;

  /// Color for text/icons on error color
  Color get onErrorColor => colorScheme.onError;

  // ============================================================
  // TEXT COLORS (Theme-aware)
  // ============================================================

  /// Primary text color (high emphasis)
  /// Light mode: dark text, Dark mode: light text
  Color get textPrimary => isDarkMode
      ? const Color(0xFFE0E0E0) // Light gray in dark mode
      : const Color(0xFF1F2937); // Dark gray in light mode

  /// Secondary text color (medium emphasis)
  /// Light mode: medium gray, Dark mode: medium light gray
  Color get textSecondary => isDarkMode
      ? const Color(0xFFB0B0B0) // Medium light in dark mode
      : const Color(0xFF6B7280); // Medium dark in light mode

  /// Tertiary text color (low emphasis)
  /// Light mode: light gray, Dark mode: dim white
  Color get textTertiary => isDarkMode
      ? const Color(0xFF808080) // Dim white in dark mode
      : const Color(0xFF9CA3AF); // Light gray in light mode

  /// Disabled text color
  Color get textDisabled =>
      isDarkMode ? const Color(0xFF666666) : const Color(0xFFD1D5DB);

  // ============================================================
  // ICON COLORS (Theme-aware)
  // ============================================================

  /// Primary icon color
  Color get iconPrimary =>
      isDarkMode ? const Color(0xFFE0E0E0) : const Color(0xFF1F2937);

  /// Secondary icon color
  Color get iconSecondary =>
      isDarkMode ? const Color(0xFFB0B0B0) : const Color(0xFF6B7280);

  /// Icon color for colored backgrounds (always white)
  Color get iconOnColor => Colors.white;

  // ============================================================
  // OVERLAY COLORS (For gradients, images, etc.)
  // ============================================================

  /// Icon color for overlays (always white for readability)
  Color get overlayIconColor => Colors.white;

  /// Text color for overlays (always white for readability)
  Color get overlayTextColor => Colors.white;

  /// Shadow color for overlays
  Color get overlayShadowColor => Colors.black.withValues(alpha: 0.3);

  // ============================================================
  // DIVIDER & BORDER COLORS
  // ============================================================

  /// Divider color
  Color get dividerColor =>
      isDarkMode ? const Color(0xFF404040) : const Color(0xFFE5E7EB);

  /// Border color
  Color get borderColor =>
      isDarkMode ? const Color(0xFF404040) : const Color(0xFFD1D5DB);

  // ============================================================
  // CARD COLORS
  // ============================================================

  /// Card background color
  Color get cardColor => isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;

  /// Card text color
  Color get cardTextColor =>
      isDarkMode ? const Color(0xFFE0E0E0) : const Color(0xFF1F2937);

  // ============================================================
  // SUCCESS & WARNING COLORS
  // ============================================================

  /// Success color (green)
  Color get successColor =>
      isDarkMode ? const Color(0xFF4CAF50) : const Color(0xFF10B981);

  /// Warning color (orange)
  Color get warningColor =>
      isDarkMode ? const Color(0xFFFFA726) : const Color(0xFFF59E0B);

  /// Info color (blue)
  Color get infoColor =>
      isDarkMode ? const Color(0xFF42A5F5) : const Color(0xFF3B82F6);

  // ============================================================
  // UTILITY PROPERTIES
  // ============================================================

  /// Check if current theme is dark mode
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  /// Check if current theme is light mode
  bool get isLightMode => Theme.of(this).brightness == Brightness.light;

  /// Get theme brightness
  Brightness get brightness => Theme.of(this).brightness;

  // ============================================================
  // OPACITY HELPERS
  // ============================================================

  /// Get surface color with opacity
  Color surfaceWithOpacity(double opacity) {
    return surfaceColor.withValues(alpha: opacity);
  }

  /// Get primary color with opacity
  Color primaryWithOpacity(double opacity) {
    return primaryColor.withValues(alpha: opacity);
  }

  /// Get text primary with opacity
  Color textPrimaryWithOpacity(double opacity) {
    return textPrimary.withValues(alpha: opacity);
  }

  // ============================================================
  // GRADIENT HELPERS
  // ============================================================

  /// Primary gradient (theme-aware)
  LinearGradient get primaryGradient => LinearGradient(
        colors: isDarkMode
            ? [
                const Color(0xFF448AFF),
                const Color(0xFF2979FF),
              ]
            : [
                const Color(0xFF0052CC),
                const Color(0xFF0747A6),
              ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  /// Surface gradient (subtle)
  LinearGradient get surfaceGradient => LinearGradient(
        colors: isDarkMode
            ? [
                const Color(0xFF1E1E1E),
                const Color(0xFF2C2C2C),
              ]
            : [
                Colors.white,
                const Color(0xFFF9FAFB),
              ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  // ============================================================
  // APP BAR HELPERS
  // ============================================================

  /// AppBar foreground color (title, icons)
  Color get appBarForegroundColor =>
      isDarkMode ? Colors.white : const Color(0xFF1F2937);

  /// AppBar background color
  Color get appBarBackgroundColor =>
      isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
}

/// Extension for quick theme styling on Text widgets
extension ThemedTextExtension on Text {
  /// Style with primary text color
  Text primaryText(BuildContext context) {
    return Text(
      data!,
      style: (style ?? const TextStyle()).copyWith(
        color: context.textPrimary,
      ),
    );
  }

  /// Style with secondary text color
  Text secondaryText(BuildContext context) {
    return Text(
      data!,
      style: (style ?? const TextStyle()).copyWith(
        color: context.textSecondary,
      ),
    );
  }

  /// Style for overlays (always white)
  Text overlayText(BuildContext context) {
    return Text(
      data!,
      style: (style ?? const TextStyle()).copyWith(
        color: context.overlayTextColor,
      ),
    );
  }
}

/// Extension for quick theme styling on Icon widgets
extension ThemedIconExtension on Icon {
  /// Style with primary icon color
  Icon primaryIcon(BuildContext context) {
    return Icon(
      icon,
      color: context.iconPrimary,
      size: size,
    );
  }

  /// Style with secondary icon color
  Icon secondaryIcon(BuildContext context) {
    return Icon(
      icon,
      color: context.iconSecondary,
      size: size,
    );
  }

  /// Style for colored backgrounds (white)
  Icon onColorIcon(BuildContext context) {
    return Icon(
      icon,
      color: context.iconOnColor,
      size: size,
    );
  }

  /// Style for overlays (always white)
  Icon overlayIcon(BuildContext context) {
    return Icon(
      icon,
      color: context.overlayIconColor,
      size: size,
    );
  }
}

/// Helper class for theme-related utilities
class ThemeHelper {
  ThemeHelper._();

  /// Get adaptive color based on brightness
  static Color adaptiveColor(
    BuildContext context, {
    required Color lightColor,
    required Color darkColor,
  }) {
    return context.isDarkMode ? darkColor : lightColor;
  }

  /// Get text style with adaptive color
  static TextStyle adaptiveTextStyle(
    BuildContext context, {
    required TextStyle baseStyle,
    Color? lightColor,
    Color? darkColor,
  }) {
    final color = adaptiveColor(
      context,
      lightColor: lightColor ?? context.textPrimary,
      darkColor: darkColor ?? context.textPrimary,
    );
    return baseStyle.copyWith(color: color);
  }

  /// Get icon theme data with adaptive color
  static IconThemeData adaptiveIconTheme(
    BuildContext context, {
    Color? lightColor,
    Color? darkColor,
    double? size,
  }) {
    final color = adaptiveColor(
      context,
      lightColor: lightColor ?? context.iconPrimary,
      darkColor: darkColor ?? context.iconPrimary,
    );
    return IconThemeData(color: color, size: size);
  }

  /// Get safe color for any background
  /// Returns white for dark backgrounds, black for light backgrounds
  static Color safeTextColor(Color backgroundColor) {
    final luminance = backgroundColor.computeLuminance();
    return luminance > 0.5 ? Colors.black87 : Colors.white;
  }

  /// Get contrasting color
  static Color contrastingColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance > 0.5
        ? const Color(0xFF1F2937) // Dark text
        : Colors.white; // Light text
  }
}

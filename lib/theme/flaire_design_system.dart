import 'package:flutter/material.dart';

/// FLAIRE Design System - Single Source of Truth
///
/// This is the ONLY design system file to use throughout the app.
/// Consolidates app_theme.dart and design_tokens.dart into one unified system.
///
/// Version: 2.0
/// Last Updated: October 16, 2025
///
/// Usage:
/// ```dart
/// import 'package:flaire/theme/flaire_design_system.dart';
///
/// // Colors
/// color: FlaireColors.primary
///
/// // Spacing
/// padding: EdgeInsets.all(FlaireSpacing.md)
///
/// // Typography
/// style: FlaireTypography.h1
/// ```

class FlaireDesignSystem {
  FlaireDesignSystem._();
}

// ============================================================================
// COLORS - Brand & Semantic Colors
// ============================================================================

class FlaireColors {
  FlaireColors._();

  // PRIMARY BRAND COLORS (Teal - Main Brand)
  static const Color primary = Color(0xFF009688); // Teal
  static const Color primaryLight = Color(0xFF52C7B8);
  static const Color primaryLighter = Color(0xFF80CBC4);
  static const Color primaryDark = Color(0xFF00796B);
  static const Color primaryDarker = Color(0xFF00695C);

  // SECONDARY BRAND COLORS (Deep Blue - Accent)
  static const Color secondary = Color(0xFF3F51B5); // Deep Blue
  static const Color secondaryLight = Color(0xFF7986CB);
  static const Color secondaryLighter = Color(0xFF9FA8DA);
  static const Color secondaryDark = Color(0xFF303F9F);
  static const Color secondaryDarker = Color(0xFF283593);

  // ACCENT COLORS (Amber - Call to Action)
  static const Color accent = Color(0xFFF59E0B); // Amber
  static const Color accentLight = Color(0xFFFBBF24);
  static const Color accentLighter = Color(0xFFFCD34D);
  static const Color accentDark = Color(0xFFD97706);
  static const Color accentDarker = Color(0xFFB45309);

  // SEMANTIC COLORS
  static const Color success = Color(0xFF10B981); // Emerald
  static const Color successLight = Color(0xFF34D399);
  static const Color successDark = Color(0xFF059669);

  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color warningLight = Color(0xFFFBBF24);
  static const Color warningDark = Color(0xFFD97706);

  static const Color error = Color(0xFFEF4444); // Red
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorDark = Color(0xFFDC2626);

  static const Color info = Color(0xFF3B82F6); // Blue
  static const Color infoLight = Color(0xFF60A5FA);
  static const Color infoDark = Color(0xFF2563EB);

  // DIFFICULTY/STATUS COLORS
  static const Color easy = Color(0xFF10B981); // Green
  static const Color medium = Color(0xFFF59E0B); // Amber
  static const Color hard = Color(0xFFEF4444); // Red
  static const Color review = Color(0xFF8B5CF6); // Purple

  // NEUTRAL COLORS (Light Mode)
  static const Color neutral50 = Color(0xFFFAFAFA);
  static const Color neutral100 = Color(0xFFF5F5F5);
  static const Color neutral200 = Color(0xFFE5E5E5);
  static const Color neutral300 = Color(0xFFD4D4D4);
  static const Color neutral400 = Color(0xFFA3A3A3);
  static const Color neutral500 = Color(0xFF737373);
  static const Color neutral600 = Color(0xFF525252);
  static const Color neutral700 = Color(0xFF404040);
  static const Color neutral800 = Color(0xFF262626);
  static const Color neutral900 = Color(0xFF171717);

  // NEUTRAL COLORS (Dark Mode)
  static const Color neutralDark50 = Color(0xFF18181B);
  static const Color neutralDark100 = Color(0xFF27272A);
  static const Color neutralDark200 = Color(0xFF3F3F46);
  static const Color neutralDark300 = Color(0xFF52525B);
  static const Color neutralDark400 = Color(0xFF71717A);
  static const Color neutralDark500 = Color(0xFFA1A1AA);
  static const Color neutralDark600 = Color(0xFFD4D4D8);
  static const Color neutralDark700 = Color(0xFFE4E4E7);
  static const Color neutralDark800 = Color(0xFFF4F4F5);
  static const Color neutralDark900 = Color(0xFFFAFAFA);

  // SURFACE COLORS (Light Mode)
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);

  // SURFACE COLORS (Dark Mode)
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color cardDark = Color(0xFF2C2C2C);

  // BORDER & DIVIDER COLORS
  static const Color border = Color(0xFFD1D5DB);
  static const Color borderDark = Color(0xFF3F3F46);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color dividerDark = Color(0xFF3F3F46);

  // TEXT COLORS (Light Mode)
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);
  static const Color textDisabled = Color(0xFFD1D5DB);

  // TEXT COLORS (Dark Mode)
  static const Color textPrimaryDark = Color(0xFFFAFAFA);
  static const Color textSecondaryDark = Color(0xFFD4D4D8);
  static const Color textTertiaryDark = Color(0xFFA1A1AA);
  static const Color textDisabledDark = Color(0xFF52525B);

  // OVERLAY COLORS
  static const Color overlayLight = Color(0x0F000000); // 6% black
  static const Color overlayMedium = Color(0x29000000); // 16% black
  static const Color overlayHeavy = Color(0x52000000); // 32% black
  static const Color overlayDark = Color(0x85000000); // 52% black

  // WHITE & BLACK
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
}

// ============================================================================
// GRADIENTS - Beautiful gradient combinations
// ============================================================================

class FlaireGradients {
  FlaireGradients._();

  // BRAND GRADIENTS
  static const LinearGradient primary = LinearGradient(
    colors: [FlaireColors.primary, FlaireColors.primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondary = LinearGradient(
    colors: [FlaireColors.secondary, FlaireColors.secondaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accent = LinearGradient(
    colors: [FlaireColors.accent, FlaireColors.accentDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // SEMANTIC GRADIENTS
  static const LinearGradient success = LinearGradient(
    colors: [FlaireColors.success, FlaireColors.successDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warning = LinearGradient(
    colors: [FlaireColors.warning, FlaireColors.warningDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient error = LinearGradient(
    colors: [FlaireColors.error, FlaireColors.errorDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient info = LinearGradient(
    colors: [FlaireColors.info, FlaireColors.infoDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // SPECIAL GRADIENTS
  static const LinearGradient sunset = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient ocean = LinearGradient(
    colors: [Color(0xFF06B6D4), Color(0xFF3B82F6), Color(0xFF6366F1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient forest = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669), Color(0xFF047857)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient twilight = LinearGradient(
    colors: [Color(0xFF4338CA), Color(0xFF7C3AED), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient fire = LinearGradient(
    colors: [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFFFBBF24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// ============================================================================
// SPACING - Consistent spacing scale (4px base)
// ============================================================================

class FlaireSpacing {
  FlaireSpacing._();

  static const double none = 0.0;
  static const double xxs = 2.0; // 2px
  static const double xs = 4.0; // 4px
  static const double sm = 8.0; // 8px
  static const double md = 16.0; // 16px (base)
  static const double lg = 24.0; // 24px
  static const double xl = 32.0; // 32px
  static const double xxl = 48.0; // 48px
  static const double xxxl = 64.0; // 64px

  // Aliases for common use cases
  static const double padding = md; // Default padding
  static const double margin = md; // Default margin
  static const double gap = sm; // Default gap between elements
  static const double section = xl; // Between major sections
}

// ============================================================================
// BORDER RADIUS - Consistent rounded corners
// ============================================================================

class FlaireBorderRadius {
  FlaireBorderRadius._();

  static const double none = 0.0;
  static const double xs = 4.0; // Chips, tags
  static const double sm = 8.0; // Input fields, small cards
  static const double md = 12.0; // Standard cards
  static const double lg = 16.0; // Buttons, modals
  static const double xl = 20.0; // Large cards, sheets
  static const double xxl = 24.0; // Hero cards
  static const double xxxl = 32.0; // Special elements
  static const double full = 9999.0; // Pills, avatars (fully rounded)

  // Border Radius objects
  static BorderRadius get noneRadius => BorderRadius.circular(none);
  static BorderRadius get xsRadius => BorderRadius.circular(xs);
  static BorderRadius get smRadius => BorderRadius.circular(sm);
  static BorderRadius get mdRadius => BorderRadius.circular(md);
  static BorderRadius get lgRadius => BorderRadius.circular(lg);
  static BorderRadius get xlRadius => BorderRadius.circular(xl);
  static BorderRadius get xxlRadius => BorderRadius.circular(xxl);
  static BorderRadius get xxxlRadius => BorderRadius.circular(xxxl);
  static BorderRadius get fullRadius => BorderRadius.circular(full);
}

// ============================================================================
// ELEVATION/SHADOWS - Consistent depth
// ============================================================================

class FlaireElevation {
  FlaireElevation._();

  static const double none = 0.0;
  static const double xs = 1.0;
  static const double sm = 2.0;
  static const double md = 4.0;
  static const double lg = 8.0;
  static const double xl = 16.0;
  static const double xxl = 24.0;

  // Shadow definitions
  static List<BoxShadow> get shadowNone => [];

  static List<BoxShadow> get shadowXs => [
        BoxShadow(
          color: FlaireColors.black.withValues(alpha: 0.05),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get shadowSm => [
        BoxShadow(
          color: FlaireColors.black.withValues(alpha: 0.1),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get shadowMd => [
        BoxShadow(
          color: FlaireColors.black.withValues(alpha: 0.1),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get shadowLg => [
        BoxShadow(
          color: FlaireColors.black.withValues(alpha: 0.15),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get shadowXl => [
        BoxShadow(
          color: FlaireColors.black.withValues(alpha: 0.2),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ];

  static List<BoxShadow> get shadowXxl => [
        BoxShadow(
          color: FlaireColors.black.withValues(alpha: 0.25),
          blurRadius: 32,
          offset: const Offset(0, 16),
        ),
      ];
}

// ============================================================================
// TYPOGRAPHY - Text styles with responsive scaling
// ============================================================================

class FlaireTypography {
  FlaireTypography._();

  static const String _fontFamily = 'Inter';

  // DISPLAY STYLES (Large headings)
  static const TextStyle display1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 56,
    fontWeight: FontWeight.w800,
    height: 1.1,
    letterSpacing: -0.02,
  );

  static const TextStyle display2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 48,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.015,
  );

  static const TextStyle display3 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 40,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.01,
  );

  // HEADING STYLES
  static const TextStyle h1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.bold,
    height: 1.2,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    height: 1.2,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.bold,
    height: 1.3,
  );

  static const TextStyle h4 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const TextStyle h5 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle h6 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  // BODY STYLES
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.normal,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.normal,
    height: 1.5,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.normal,
    height: 1.4,
  );

  // LABEL STYLES
  static const TextStyle labelLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  // UTILITY STYLES
  static const TextStyle caption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.normal,
    height: 1.4,
    color: FlaireColors.textSecondary,
  );

  static const TextStyle overline = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 1.5,
    color: FlaireColors.textTertiary,
  );

  static const TextStyle button = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0.5,
  );
}

// ============================================================================
// ANIMATION DURATIONS - Consistent timing
// ============================================================================

class FlaireAnimations {
  FlaireAnimations._();

  static const Duration instant =
      Duration(milliseconds: 100); // Micro-interactions
  static const Duration fast = Duration(milliseconds: 200); // Buttons, hovers
  static const Duration normal =
      Duration(milliseconds: 300); // Standard transitions
  static const Duration slow = Duration(milliseconds: 500); // Page transitions
  static const Duration verySlow =
      Duration(milliseconds: 800); // Special effects

  // Animation curves
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve elasticOut = Curves.elasticOut;
  static const Curve bounceOut = Curves.bounceOut;
}

// ============================================================================
// BREAKPOINTS - Responsive design
// ============================================================================

class FlaireBreakpoints {
  FlaireBreakpoints._();

  static const double mobile = 600; // < 600px
  static const double tablet = 900; // 600-900px
  static const double desktop = 1200; // 900-1200px
  static const double wide = 1536; // > 1200px

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < mobile;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= mobile && width < desktop;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= desktop;

  static bool isWide(BuildContext context) =>
      MediaQuery.of(context).size.width >= wide;
}

// ============================================================================
// TOUCH TARGETS - Accessibility minimum sizes
// ============================================================================

class FlaireTouchTargets {
  FlaireTouchTargets._();

  static const double minimum = 44.0; // WCAG recommended minimum
  static const double comfortable = 48.0; // Comfortable touch size
  static const double large = 56.0; // Large buttons

  /// Ensures a widget meets minimum touch target size
  static Widget ensureMinimumSize(Widget child, {double size = minimum}) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: size,
        minHeight: size,
      ),
      child: child,
    );
  }
}

// ============================================================================
// ICON SIZES - Consistent icon sizing
// ============================================================================

class FlaireIconSizes {
  FlaireIconSizes._();

  static const double xs = 12.0;
  static const double sm = 16.0;
  static const double md = 20.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

// ============================================================================
// Z-INDEX - Stacking order
// ============================================================================

class FlaireZIndex {
  FlaireZIndex._();

  static const double dropdown = 1000;
  static const double sticky = 1020;
  static const double fixed = 1030;
  static const double modalBackdrop = 1040;
  static const double modal = 1050;
  static const double popover = 1060;
  static const double tooltip = 1070;
}

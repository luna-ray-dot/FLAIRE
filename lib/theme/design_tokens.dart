import 'package:flutter/material.dart';

/// FLAIRE Design Tokens - Single source of truth for all design values
/// Use these tokens throughout the app for consistency
class DesignTokens {
  // ============================================================================
  // COMPATIBILITY ALIASES (for legacy code)
  // ============================================================================

  /// Color aliases for backward compatibility
  static const Color primary = primaryBase;
  static const Color secondary = secondaryBase;
  static const Color error = errorBase;
  static const Color success = successBase;
  static const Color warning = warningBase;
  static const Color info = infoBase;

  /// Neutral aliases (mapping to light/dark mode values)
  static const Color neutral0 = Colors.white;
  // neutral100, neutral200, neutral300 are defined below in the main section

  /// Background aliases
  static const Color backgroundPrimary = neutral50;
  static const Color backgroundElevated = Colors.white;

  /// Text color aliases
  static const Color textPrimary = neutral900;
  static const Color textSecondary = neutral600;
  static const Color textTertiary = neutral400;

  /// Spacing aliases (numbered)
  static const double space1 = 4.0;
  static const double space2 = spaceXxs;
  static const double space3 = spaceXs;
  static const double space4 = spaceSm;
  static const double space5 = spaceMd;
  static const double space6 = spaceMd;
  static const double space8 = spaceBase;

  /// Icon size alias
  static const double iconMD = iconMd;

  /// Radius aliases (case compatibility)
  static const double radiusMD = radiusMd;
  static const double radiusSM = radiusSm;
  static const double radiusLG = radiusLg;
  static const double radiusXL = radiusXl;
  static const double radiusNone = 0.0;

  /// Container color aliases
  static const Color primaryContainer = primaryLighter;
  static const Color secondaryContainer = secondaryLight;

  /// Elevation values - numeric (for Material elevation parameter)
  static const double elevationXS = 1.0;
  static const double elevationSMValue = 2.0;
  static const double elevationMDValue = 4.0;
  static const double elevationLGValue = 8.0;
  static const double elevationXLValue = 12.0;

  /// Elevation aliases - as BoxShadow lists for boxShadow parameter
  static const List<BoxShadow> elevationMD = shadowMd;
  static const List<BoxShadow> elevationSM = shadowSm;
  static const List<BoxShadow> elevationLG = shadowLg;
  static const List<BoxShadow> elevationXL = [
    BoxShadow(
      color: Color(0x33000000),
      blurRadius: 24,
      offset: Offset(0, 12),
    ),
  ];

  /// Legacy aliases for backward compatibility
  static const List<BoxShadow> elevationShadowSM = shadowSm;
  static const List<BoxShadow> elevationShadowLG = shadowLg;

  /// Shadow aliases - return first shadow for single shadow usage
  static BoxShadow get shadowSM => shadowSm.first;
  static BoxShadow get shadowMD => shadowMd.first;
  static BoxShadow get shadowLG => shadowLg.first;

  /// Border color alias
  static const Color borderDefault = neutral200;

  /// Typography style getters for ThemeData
  static TextStyle get displayLarge => const TextStyle(
        fontSize: fontSize6xl,
        fontWeight: fontWeightBold,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingTight,
      );

  static TextStyle get displayMedium => const TextStyle(
        fontSize: fontSize5xl,
        fontWeight: fontWeightBold,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingTight,
      );

  static TextStyle get displaySmall => const TextStyle(
        fontSize: fontSize4xl,
        fontWeight: fontWeightSemibold,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingTight,
      );

  static TextStyle get headlineLarge => const TextStyle(
        fontSize: fontSize3xl,
        fontWeight: fontWeightSemibold,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
      );

  static TextStyle get headlineMedium => const TextStyle(
        fontSize: fontSize2xl,
        fontWeight: fontWeightSemibold,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
      );

  static TextStyle get headlineSmall => const TextStyle(
        fontSize: fontSizeXl,
        fontWeight: fontWeightSemibold,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
      );

  static TextStyle get titleLarge => const TextStyle(
        fontSize: fontSizeLg,
        fontWeight: fontWeightMedium,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
      );

  static TextStyle get titleMedium => const TextStyle(
        fontSize: fontSizeBase,
        fontWeight: fontWeightMedium,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
      );

  static TextStyle get titleSmall => const TextStyle(
        fontSize: fontSizeSm,
        fontWeight: fontWeightMedium,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
      );

  static TextStyle get bodyLarge => const TextStyle(
        fontSize: fontSizeLg,
        fontWeight: fontWeightRegular,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
        height: lineHeightNormal,
      );

  static TextStyle get bodyMedium => const TextStyle(
        fontSize: fontSizeBase,
        fontWeight: fontWeightRegular,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
        height: lineHeightNormal,
      );

  static TextStyle get bodySmall => const TextStyle(
        fontSize: fontSizeSm,
        fontWeight: fontWeightRegular,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingNormal,
        height: lineHeightNormal,
      );

  static TextStyle get labelLarge => const TextStyle(
        fontSize: fontSizeSm,
        fontWeight: fontWeightMedium,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingWide,
      );

  static TextStyle get labelMedium => const TextStyle(
        fontSize: fontSizeXs,
        fontWeight: fontWeightMedium,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingWide,
      );

  static TextStyle get labelSmall => const TextStyle(
        fontSize: 11.0,
        fontWeight: fontWeightMedium,
        fontFamily: fontFamilyPrimary,
        letterSpacing: letterSpacingWider,
      );

  // ============================================================================
  // COLOR PALETTE
  // ============================================================================

  /// Primary Colors - Main brand colors
  static const Color primaryBase = Color(0xFF6366F1); // Indigo
  static const Color primaryLight = Color(0xFF818CF8);
  static const Color primaryLighter = Color(0xFFA5B4FC);
  static const Color primaryDark = Color(0xFF4F46E5);
  static const Color primaryDarker = Color(0xFF4338CA);

  /// Secondary Colors - Accent colors
  static const Color secondaryBase = Color(0xFF8B5CF6); // Purple
  static const Color secondaryLight = Color(0xFFA78BFA);
  static const Color secondaryLighter = Color(0xFFC4B5FD);
  static const Color secondaryDark = Color(0xFF7C3AED);
  static const Color secondaryDarker = Color(0xFF6D28D9);

  /// Accent Colors - Call-to-action
  static const Color accentBase = Color(0xFFEC4899); // Pink
  static const Color accentLight = Color(0xFFF472B6);
  static const Color accentLighter = Color(0xFFF9A8D4);
  static const Color accentDark = Color(0xFFDB2777);
  static const Color accentDarker = Color(0xFFBE185D);

  /// Success Colors
  static const Color successBase = Color(0xFF10B981); // Emerald
  static const Color successLight = Color(0xFF34D399);
  static const Color successLighter = Color(0xFF6EE7B7);
  static const Color successDark = Color(0xFF059669);
  static const Color successDarker = Color(0xFF047857);

  /// Warning Colors
  static const Color warningBase = Color(0xFFF59E0B); // Amber
  static const Color warningLight = Color(0xFFFBBF24);
  static const Color warningLighter = Color(0xFFFCD34D);
  static const Color warningDark = Color(0xFFD97706);
  static const Color warningDarker = Color(0xFFB45309);

  /// Error Colors
  static const Color errorBase = Color(0xFFEF4444); // Red
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorLighter = Color(0xFFFCA5A5);
  static const Color errorDark = Color(0xFFDC2626);
  static const Color errorDarker = Color(0xFFB91C1C);

  /// Info Colors
  static const Color infoBase = Color(0xFF3B82F6); // Blue
  static const Color infoLight = Color(0xFF60A5FA);
  static const Color infoLighter = Color(0xFF93C5FD);
  static const Color infoDark = Color(0xFF2563EB);
  static const Color infoDarker = Color(0xFF1D4ED8);

  /// Neutral Colors (Light Mode)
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

  /// Neutral Colors (Dark Mode)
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

  /// Overlay Colors
  static const Color overlayLight = Color(0x0F000000); // 6% black
  static const Color overlayMedium = Color(0x29000000); // 16% black
  static const Color overlayHeavy = Color(0x52000000); // 32% black
  static const Color overlayDark = Color(0x85000000); // 52% black

  // ============================================================================
  // GRADIENTS
  // ============================================================================

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryBase, secondaryBase],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [accentBase, secondaryBase],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [successBase, Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warningGradient = LinearGradient(
    colors: [warningBase, Color(0xFFFB923C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient errorGradient = LinearGradient(
    colors: [errorBase, accentBase],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient infoGradient = LinearGradient(
    colors: [infoBase, primaryBase],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient sunsetGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient oceanGradient = LinearGradient(
    colors: [Color(0xFF06B6D4), Color(0xFF3B82F6), Color(0xFF6366F1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient forestGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669), Color(0xFF047857)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient twilightGradient = LinearGradient(
    colors: [Color(0xFF4338CA), Color(0xFF7C3AED), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient auroraGradient = LinearGradient(
    colors: [
      Color(0xFF06B6D4),
      Color(0xFF8B5CF6),
      Color(0xFFEC4899),
      Color(0xFFF59E0B),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ============================================================================
  // TYPOGRAPHY
  // ============================================================================

  /// Font Families
  static const String fontFamilyPrimary = 'Inter';
  static const String fontFamilySecondary = 'Poppins';
  static const String fontFamilyMonospace = 'JetBrains Mono';

  /// Font Sizes (Type Scale)
  static const double fontSizeXs = 12.0;
  static const double fontSizeSm = 14.0;
  static const double fontSizeBase = 16.0;
  static const double fontSizeLg = 18.0;
  static const double fontSizeXl = 20.0;
  static const double fontSize2xl = 24.0;
  static const double fontSize3xl = 30.0;
  static const double fontSize4xl = 36.0;
  static const double fontSize5xl = 48.0;
  static const double fontSize6xl = 60.0;

  /// Font Weights
  static const FontWeight fontWeightLight = FontWeight.w300;
  static const FontWeight fontWeightRegular = FontWeight.w400;
  static const FontWeight fontWeightMedium = FontWeight.w500;
  static const FontWeight fontWeightSemibold = FontWeight.w600;
  static const FontWeight fontWeightBold = FontWeight.w700;
  static const FontWeight fontWeightExtrabold = FontWeight.w800;

  /// Line Heights
  static const double lineHeightTight = 1.2;
  static const double lineHeightNormal = 1.5;
  static const double lineHeightRelaxed = 1.75;

  /// Letter Spacing
  static const double letterSpacingTight = -0.5;
  static const double letterSpacingNormal = 0.0;
  static const double letterSpacingWide = 0.5;
  static const double letterSpacingWider = 1.0;

  // ============================================================================
  // SPACING (8pt Grid System)
  // ============================================================================

  static const double spaceXxs = 2.0;
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceBase = 16.0;
  static const double spaceLg = 20.0;
  static const double spaceXl = 24.0;
  static const double space2xl = 32.0;
  static const double space3xl = 40.0;
  static const double space4xl = 48.0;
  static const double space5xl = 64.0;
  static const double space6xl = 80.0;
  static const double space7xl = 96.0;

  // ============================================================================
  // BORDER RADIUS
  // ============================================================================

  static const double radiusXs = 2.0;
  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;
  static const double radius2xl = 20.0;
  static const double radius3xl = 24.0;
  static const double radiusFull = 9999.0;

  // ============================================================================
  // SHADOWS
  // ============================================================================

  static const List<BoxShadow> shadowXs = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> shadowSm = [
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> shadowMd = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 6,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> shadowLg = [
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 15,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 6,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> shadowXl = [
    BoxShadow(
      color: Color(0x29000000),
      blurRadius: 25,
      offset: Offset(0, 20),
    ),
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 10,
      offset: Offset(0, 8),
    ),
  ];

  /// Colored shadows for special effects
  static List<BoxShadow> shadowColored(Color color, {double opacity = 0.3}) {
    return [
      BoxShadow(
        color: color.withValues(alpha: opacity),
        blurRadius: 20,
        offset: const Offset(0, 10),
      ),
    ];
  }

  // ============================================================================
  // ANIMATION
  // ============================================================================

  /// Duration presets
  static const Duration durationInstant = Duration(milliseconds: 100);
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationNormal = Duration(milliseconds: 250);
  static const Duration durationSlow = Duration(milliseconds: 350);
  static const Duration durationSlower = Duration(milliseconds: 500);

  /// Easing curves
  static const Curve curveEaseIn = Curves.easeIn;
  static const Curve curveEaseOut = Curves.easeOut;
  static const Curve curveEaseInOut = Curves.easeInOut;
  static const Curve curveSpring = Curves.elasticOut;
  static const Curve curveBounce = Curves.bounceOut;
  static const Curve curveDecelerate = Curves.decelerate;

  // ============================================================================
  // BREAKPOINTS (Responsive Design)
  // ============================================================================

  static const double breakpointXs = 320.0; // Small phones
  static const double breakpointSm = 375.0; // Standard phones
  static const double breakpointMd = 428.0; // Large phones
  static const double breakpointLg = 768.0; // Tablets
  static const double breakpointXl = 1024.0; // Desktops

  // ============================================================================
  // ICON SIZES
  // ============================================================================

  static const double iconXs = 12.0;
  static const double iconSm = 16.0;
  static const double iconBase = 20.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;
  static const double iconXl = 40.0;
  static const double icon2xl = 48.0;

  // ============================================================================
  // TOUCH TARGETS (Accessibility)
  // ============================================================================

  static const double minTouchTarget = 44.0; // iOS HIG minimum
  static const double minTouchTargetAndroid = 48.0; // Material minimum

  // ============================================================================
  // Z-INDEX (Layering)
  // ============================================================================

  static const int zIndexBase = 0;
  static const int zIndexDropdown = 1000;
  static const int zIndexSticky = 1020;
  static const int zIndexFixed = 1030;
  static const int zIndexModalBackdrop = 1040;
  static const int zIndexModal = 1050;
  static const int zIndexPopover = 1060;
  static const int zIndexTooltip = 1070;
  static const int zIndexNotification = 1080;

  // ============================================================================
  // GLASSMORPHISM
  // ============================================================================

  static BoxDecoration glassDecoration({
    Color? color,
    double blur = 20.0,
    double opacity = 0.1,
    BorderRadius? borderRadius,
    List<BoxShadow>? boxShadow,
  }) {
    return BoxDecoration(
      color: (color ?? Colors.white).withValues(alpha: opacity),
      borderRadius: borderRadius ?? BorderRadius.circular(radiusLg),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.2),
        width: 1.5,
      ),
      boxShadow: boxShadow ?? shadowMd,
    );
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Get responsive spacing based on screen width
  static double responsiveSpacing(double width, double baseSpacing) {
    if (width < breakpointSm) {
      return baseSpacing * 0.75;
    } else if (width < breakpointMd) {
      return baseSpacing;
    } else if (width < breakpointLg) {
      return baseSpacing * 1.25;
    } else {
      return baseSpacing * 1.5;
    }
  }

  /// Get responsive font size
  static double responsiveFontSize(double width, double baseFontSize) {
    if (width < breakpointSm) {
      return baseFontSize * 0.9;
    } else if (width < breakpointMd) {
      return baseFontSize;
    } else {
      return baseFontSize * 1.1;
    }
  }

  /// Check if screen is small
  static bool isSmallScreen(double width) => width < breakpointSm;

  /// Check if screen is medium
  static bool isMediumScreen(double width) =>
      width >= breakpointSm && width < breakpointLg;

  /// Check if screen is large
  static bool isLargeScreen(double width) => width >= breakpointLg;
}

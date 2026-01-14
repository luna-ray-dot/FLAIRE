import 'package:flutter/material.dart';

/// Mobile-First Design System for FLAIRE
///
/// Implements modern mobile design principles:
/// - Touch-first interactions
/// - Thumb-zone optimization
/// - Consistent spacing system
/// - Accessible design patterns
class MobileFirstDesignSystem {
  // Touch Target Sizes (iOS HIG + Material Design)
  static const double touchTargetMin = 44.0; // Minimum touch target
  static const double touchTargetComfortable = 48.0; // Comfortable touch target
  static const double touchTargetLarge =
      56.0; // Large touch target for primary actions

  // Spacing System (8px grid system)
  static const double spacingXS = 4.0; // 4px
  static const double spacingS = 8.0; // 8px
  static const double spacingM = 16.0; // 16px
  static const double spacingL = 24.0; // 24px
  static const double spacingXL = 32.0; // 32px
  static const double spacingXXL = 48.0; // 48px

  // Border Radius (Consistent rounded corners)
  static const double radiusXS = 4.0; // 4px
  static const double radiusS = 8.0; // 8px
  static const double radiusM = 12.0; // 12px
  static const double radiusL = 16.0; // 16px
  static const double radiusXL = 20.0; // 20px
  static const double radiusXXL = 24.0; // 24px

  // Typography Scale (Mobile-optimized)
  static const double fontSizeXS = 12.0; // 12px
  static const double fontSizeS = 14.0; // 14px
  static const double fontSizeM = 16.0; // 16px (base)
  static const double fontSizeL = 18.0; // 18px
  static const double fontSizeXL = 20.0; // 20px
  static const double fontSizeXXL = 24.0; // 24px
  static const double fontSizeXXXL = 32.0; // 32px

  // Line Heights (Improved readability)
  static const double lineHeightTight = 1.2;
  static const double lineHeightNormal = 1.4;
  static const double lineHeightRelaxed = 1.6;

  // Screen Breakpoints
  static const double mobileSmall = 320.0; // iPhone SE
  static const double mobileMedium = 375.0; // iPhone 12/13
  static const double mobileLarge = 414.0; // iPhone 12/13 Pro Max
  static const double tablet = 768.0; // iPad
  static const double desktop = 1024.0; // Desktop

  // Thumb Zone Areas (Safe areas for thumb navigation)
  static const double thumbZoneTop = 0.0;
  static const double thumbZoneBottom = 0.33; // Bottom 1/3 of screen
  static const double thumbZoneLeft = 0.0;
  static const double thumbZoneRight = 0.33; // Left 1/3 of screen

  // Animation Durations
  static const Duration animationFast = Duration(milliseconds: 150);
  static const Duration animationMedium = Duration(milliseconds: 300);
  static const Duration animationSlow = Duration(milliseconds: 500);

  // Elevation Levels
  static const double elevationNone = 0.0;
  static const double elevationS = 2.0;
  static const double elevationM = 4.0;
  static const double elevationL = 8.0;
  static const double elevationXL = 16.0;
}

/// Mobile-First Button Styles
class MobileFirstButtonStyles {
  /// Primary Button - Large touch target, prominent styling
  static ButtonStyle get primary => ElevatedButton.styleFrom(
        minimumSize: const Size(
          MobileFirstDesignSystem.touchTargetLarge,
          MobileFirstDesignSystem.touchTargetLarge,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: MobileFirstDesignSystem.spacingL,
          vertical: MobileFirstDesignSystem.spacingM,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        textStyle: const TextStyle(
          fontSize: MobileFirstDesignSystem.fontSizeM,
          fontWeight: FontWeight.w600,
        ),
      );

  /// Secondary Button - Medium touch target
  static ButtonStyle get secondary => OutlinedButton.styleFrom(
        minimumSize: const Size(
          MobileFirstDesignSystem.touchTargetComfortable,
          MobileFirstDesignSystem.touchTargetComfortable,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: MobileFirstDesignSystem.spacingM,
          vertical: MobileFirstDesignSystem.spacingS,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        textStyle: const TextStyle(
          fontSize: MobileFirstDesignSystem.fontSizeM,
          fontWeight: FontWeight.w500,
        ),
      );

  /// Text Button - Minimum touch target
  static ButtonStyle get text => TextButton.styleFrom(
        minimumSize: const Size(
          MobileFirstDesignSystem.touchTargetMin,
          MobileFirstDesignSystem.touchTargetMin,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: MobileFirstDesignSystem.spacingM,
          vertical: MobileFirstDesignSystem.spacingS,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusS),
        ),
        textStyle: const TextStyle(
          fontSize: MobileFirstDesignSystem.fontSizeM,
          fontWeight: FontWeight.w500,
        ),
      );
}

/// Mobile-First Card Styles
class MobileFirstCardStyles {
  /// Standard Card - Consistent padding and radius
  static BoxDecoration get standard => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      );

  /// Elevated Card - More prominent shadow
  static BoxDecoration get elevated => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      );

  /// Interactive Card - Hover/press states
  static BoxDecoration get interactive => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      );
}

/// Mobile-First Input Styles
class MobileFirstInputStyles {
  /// Standard Input - Large touch target, clear focus states
  static InputDecorationTheme get standard => InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.withValues(alpha: 0.05),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: MobileFirstDesignSystem.spacingM,
          vertical: MobileFirstDesignSystem.spacingM,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          borderSide: BorderSide(
            color: Colors.grey.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          borderSide: BorderSide(
            color: Colors.grey.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          borderSide: const BorderSide(
            color: Colors.blue,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 1,
          ),
        ),
        labelStyle: const TextStyle(
          fontSize: MobileFirstDesignSystem.fontSizeM,
          color: Colors.grey,
        ),
        hintStyle: const TextStyle(
          fontSize: MobileFirstDesignSystem.fontSizeM,
          color: Colors.grey,
        ),
      );
}

/// Mobile-First Typography
class MobileFirstTypography {
  /// Display Large - For hero text
  static const TextStyle displayLarge = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeXXXL,
    fontWeight: FontWeight.bold,
    height: MobileFirstDesignSystem.lineHeightTight,
    letterSpacing: -0.5,
  );

  /// Display Medium - For section headers
  static const TextStyle displayMedium = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeXXL,
    fontWeight: FontWeight.bold,
    height: MobileFirstDesignSystem.lineHeightTight,
    letterSpacing: -0.25,
  );

  /// Headline Large - For page titles
  static const TextStyle headlineLarge = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeXL,
    fontWeight: FontWeight.w600,
    height: MobileFirstDesignSystem.lineHeightNormal,
  );

  /// Headline Medium - For card titles
  static const TextStyle headlineMedium = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeL,
    fontWeight: FontWeight.w600,
    height: MobileFirstDesignSystem.lineHeightNormal,
  );

  /// Headline Small - For subheadings
  static const TextStyle headlineSmall = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeM,
    fontWeight: FontWeight.w600,
    height: MobileFirstDesignSystem.lineHeightNormal,
  );

  /// Body Large - For important text
  static const TextStyle bodyLarge = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeM,
    fontWeight: FontWeight.normal,
    height: MobileFirstDesignSystem.lineHeightRelaxed,
  );

  /// Body Medium - For regular text
  static const TextStyle bodyMedium = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeS,
    fontWeight: FontWeight.normal,
    height: MobileFirstDesignSystem.lineHeightRelaxed,
  );

  /// Body Small - For secondary text
  static const TextStyle bodySmall = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeXS,
    fontWeight: FontWeight.normal,
    height: MobileFirstDesignSystem.lineHeightNormal,
  );

  /// Label Large - For buttons
  static const TextStyle labelLarge = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeM,
    fontWeight: FontWeight.w600,
    height: MobileFirstDesignSystem.lineHeightNormal,
  );

  /// Label Medium - For small buttons
  static const TextStyle labelMedium = TextStyle(
    fontSize: MobileFirstDesignSystem.fontSizeS,
    fontWeight: FontWeight.w500,
    height: MobileFirstDesignSystem.lineHeightNormal,
  );
}

/// Responsive Helper Functions
class ResponsiveHelper {
  /// Check if screen is mobile
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < MobileFirstDesignSystem.tablet;
  }

  /// Check if screen is tablet
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= MobileFirstDesignSystem.tablet &&
        width < MobileFirstDesignSystem.desktop;
  }

  /// Check if screen is desktop
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= MobileFirstDesignSystem.desktop;
  }

  /// Get responsive padding
  static EdgeInsets getResponsivePadding(BuildContext context) {
    if (isMobile(context)) {
      return const EdgeInsets.all(MobileFirstDesignSystem.spacingM);
    } else if (isTablet(context)) {
      return const EdgeInsets.all(MobileFirstDesignSystem.spacingL);
    } else {
      return const EdgeInsets.all(MobileFirstDesignSystem.spacingXL);
    }
  }

  /// Get responsive columns for grid
  static int getResponsiveColumns(BuildContext context) {
    if (isMobile(context)) {
      return 2;
    } else if (isTablet(context)) {
      return 3;
    } else {
      return 4;
    }
  }

  /// Check if element is in thumb zone
  static bool isInThumbZone(BuildContext context, Offset position) {
    final size = MediaQuery.of(context).size;
    final relativeY = position.dy / size.height;
    final relativeX = position.dx / size.width;

    return relativeY >= MobileFirstDesignSystem.thumbZoneBottom ||
        relativeX <= MobileFirstDesignSystem.thumbZoneRight;
  }
}

/// Accessibility Helper Functions
class AccessibilityHelper {
  /// Get minimum touch target size
  static double getMinTouchTarget() {
    return MobileFirstDesignSystem.touchTargetMin;
  }

  /// Check if touch target is accessible
  static bool isAccessibleTouchTarget(Size size) {
    return size.width >= MobileFirstDesignSystem.touchTargetMin &&
        size.height >= MobileFirstDesignSystem.touchTargetMin;
  }

  /// Get accessible padding
  static EdgeInsets getAccessiblePadding() {
    return const EdgeInsets.all(MobileFirstDesignSystem.spacingS);
  }

  /// Get accessible spacing between elements
  static double getAccessibleSpacing() {
    return MobileFirstDesignSystem.spacingS;
  }
}

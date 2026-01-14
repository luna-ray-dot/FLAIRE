import 'package:flutter/material.dart';
import '../utils/safe_font_loader.dart';

/// Responsive Typography System
/// Provides adaptive text styles that scale based on screen size
///
/// Breakpoints:
/// - Mobile: < 600px
/// - Tablet: 600-900px
/// - Desktop: > 900px
///
/// Usage:
/// ```dart
/// Text(
///   'Heading',
///   style: ResponsiveTypography.display1(context),
/// )
/// ```
class ResponsiveTypography {
  // Breakpoint definitions
  static const double _mobileBreakpoint = 600;
  static const double _tabletBreakpoint = 900;

  /// Helper to get current device category
  static DeviceCategory _getDeviceCategory(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < _mobileBreakpoint) return DeviceCategory.mobile;
    if (width < _tabletBreakpoint) return DeviceCategory.tablet;
    return DeviceCategory.desktop;
  }

  /// Helper to get responsive font size
  static double _getResponsiveFontSize(
    BuildContext context, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) {
    final category = _getDeviceCategory(context);
    switch (category) {
      case DeviceCategory.mobile:
        return mobile;
      case DeviceCategory.tablet:
        return tablet;
      case DeviceCategory.desktop:
        return desktop;
    }
  }

  // ==================== Display Styles ====================

  /// Display 1 - Largest heading
  /// Mobile: 48px | Tablet: 56px | Desktop: 64px
  /// Use for: Hero sections, landing pages
  static TextStyle display1(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 48.0,
      tablet: 56.0,
      desktop: 64.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.1,
      letterSpacing: -0.02 * fontSize,
    );
  }

  /// Display 2 - Secondary large heading
  /// Mobile: 40px | Tablet: 48px | Desktop: 56px
  /// Use for: Section headers, feature titles
  static TextStyle display2(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 40.0,
      tablet: 48.0,
      desktop: 56.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: -0.015 * fontSize,
    );
  }

  /// Display 3 - Tertiary large heading
  /// Mobile: 32px | Tablet: 36px | Desktop: 40px
  /// Use for: Card titles, dialog headers
  static TextStyle display3(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 32.0,
      tablet: 36.0,
      desktop: 40.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.01 * fontSize,
    );
  }

  // ==================== Headline Styles ====================

  /// Headline 1 - Primary heading
  /// Mobile: 28px | Tablet: 32px | Desktop: 36px
  /// Use for: Screen titles, major sections
  static TextStyle headline1(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 28.0,
      tablet: 32.0,
      desktop: 36.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: -0.005 * fontSize,
    );
  }

  /// Headline 2 - Secondary heading
  /// Mobile: 24px | Tablet: 26px | Desktop: 28px
  /// Use for: Subsection titles, card headers
  static TextStyle headline2(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 24.0,
      tablet: 26.0,
      desktop: 28.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0,
    );
  }

  /// Headline 3 - Tertiary heading
  /// Mobile: 20px | Tablet: 22px | Desktop: 24px
  /// Use for: List section headers, dialog subtitles
  static TextStyle headline3(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 20.0,
      tablet: 22.0,
      desktop: 24.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.35,
      letterSpacing: 0,
    );
  }

  // ==================== Title Styles ====================

  /// Title 1 - Primary title
  /// Mobile: 18px | Tablet: 19px | Desktop: 20px
  /// Use for: Card titles, list item titles
  static TextStyle title1(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 18.0,
      tablet: 19.0,
      desktop: 20.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.4,
      letterSpacing: 0.005 * fontSize,
    );
  }

  /// Title 2 - Secondary title
  /// Mobile: 16px | Tablet: 17px | Desktop: 18px
  /// Use for: Subtitles, secondary labels
  static TextStyle title2(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 16.0,
      tablet: 17.0,
      desktop: 18.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
      height: 1.4,
      letterSpacing: 0.01 * fontSize,
    );
  }

  /// Title 3 - Tertiary title
  /// Mobile: 14px | Tablet: 15px | Desktop: 16px
  /// Use for: Small titles, emphasized text
  static TextStyle title3(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 14.0,
      tablet: 15.0,
      desktop: 16.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
      height: 1.45,
      letterSpacing: 0.01 * fontSize,
    );
  }

  // ==================== Body Styles ====================

  /// Body 1 - Primary body text
  /// Mobile: 16px | Tablet: 17px | Desktop: 18px
  /// Use for: Main content, paragraphs
  static TextStyle body1(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 16.0,
      tablet: 17.0,
      desktop: 18.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.5,
      letterSpacing: 0.005 * fontSize,
    );
  }

  /// Body 2 - Secondary body text
  /// Mobile: 14px | Tablet: 15px | Desktop: 16px
  /// Use for: Supporting text, descriptions
  static TextStyle body2(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 14.0,
      tablet: 15.0,
      desktop: 16.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.5,
      letterSpacing: 0.01 * fontSize,
    );
  }

  /// Body 3 - Tertiary body text
  /// Mobile: 12px | Tablet: 13px | Desktop: 14px
  /// Use for: Captions, metadata
  static TextStyle body3(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 12.0,
      tablet: 13.0,
      desktop: 14.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.5,
      letterSpacing: 0.01 * fontSize,
    );
  }

  // ==================== Label Styles ====================

  /// Label 1 - Primary label
  /// Mobile: 14px | Tablet: 15px | Desktop: 16px
  /// Use for: Button text, input labels
  static TextStyle label1(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 14.0,
      tablet: 15.0,
      desktop: 16.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0.015 * fontSize,
    );
  }

  /// Label 2 - Secondary label
  /// Mobile: 12px | Tablet: 13px | Desktop: 14px
  /// Use for: Small button text, tags
  static TextStyle label2(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 12.0,
      tablet: 13.0,
      desktop: 14.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0.02 * fontSize,
    );
  }

  /// Label 3 - Tertiary label
  /// Mobile: 11px | Tablet: 12px | Desktop: 13px
  /// Use for: Tiny labels, status indicators
  static TextStyle label3(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 11.0,
      tablet: 12.0,
      desktop: 13.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0.025 * fontSize,
    );
  }

  // ==================== Caption Styles ====================

  /// Caption 1 - Primary caption
  /// Mobile: 12px | Tablet: 13px | Desktop: 14px
  /// Use for: Image captions, hints
  static TextStyle caption1(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 12.0,
      tablet: 13.0,
      desktop: 14.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.4,
      letterSpacing: 0.015 * fontSize,
    );
  }

  /// Caption 2 - Secondary caption
  /// Mobile: 11px | Tablet: 12px | Desktop: 13px
  /// Use for: Timestamps, metadata
  static TextStyle caption2(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 11.0,
      tablet: 12.0,
      desktop: 13.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.4,
      letterSpacing: 0.02 * fontSize,
    );
  }

  /// Overline - All caps label
  /// Mobile: 10px | Tablet: 11px | Desktop: 12px
  /// Use for: Eyebrow text, categories
  static TextStyle overline(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 10.0,
      tablet: 11.0,
      desktop: 12.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.2,
      letterSpacing: 0.1 * fontSize,
    );
  }

  // ==================== Specialized Styles ====================

  /// Code - Monospace for code snippets
  /// Mobile: 14px | Tablet: 15px | Desktop: 16px
  static TextStyle code(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 14.0,
      tablet: 15.0,
      desktop: 16.0,
    );
    return SafeFontLoader.robotoMono(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.6,
      letterSpacing: 0,
    );
  }

  /// Number - For displaying large numbers/scores
  /// Mobile: 48px | Tablet: 56px | Desktop: 64px
  static TextStyle number(BuildContext context) {
    final fontSize = _getResponsiveFontSize(
      context,
      mobile: 48.0,
      tablet: 56.0,
      desktop: 64.0,
    );
    return SafeFontLoader.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.0,
      letterSpacing: -0.02 * fontSize,
      fontFeatures: const [
        FontFeature.tabularFigures(), // Monospaced digits
      ],
    );
  }

  // ==================== Utility Methods ====================

  /// Apply color to text style
  static TextStyle withColor(TextStyle style, Color color) {
    return style.copyWith(color: color);
  }

  /// Apply custom weight to text style
  static TextStyle withWeight(TextStyle style, FontWeight weight) {
    return style.copyWith(fontWeight: weight);
  }

  /// Apply custom height to text style
  static TextStyle withHeight(TextStyle style, double height) {
    return style.copyWith(height: height);
  }

  /// Apply italic style
  static TextStyle italic(TextStyle style) {
    return style.copyWith(fontStyle: FontStyle.italic);
  }

  /// Apply underline
  static TextStyle underline(TextStyle style) {
    return style.copyWith(decoration: TextDecoration.underline);
  }

  /// Apply strikethrough
  static TextStyle strikethrough(TextStyle style) {
    return style.copyWith(decoration: TextDecoration.lineThrough);
  }
}

/// Device category based on screen width
enum DeviceCategory {
  mobile,
  tablet,
  desktop,
}

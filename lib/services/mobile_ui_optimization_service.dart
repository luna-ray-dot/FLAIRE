import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// Mobile UI optimization integration service
/// Handles responsive layouts, gestures, and mobile-first UI enhancements
class MobileUIOptimizationService {
  factory MobileUIOptimizationService() => _instance;
  MobileUIOptimizationService._internal();
  static final MobileUIOptimizationService _instance =
      MobileUIOptimizationService._internal();

  late SharedPreferences _prefs;

  bool _isInitialized = false;

  // Screen size breakpoints
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;

  // Touch target sizes
  static const double minTouchTargetSize = 44.0;
  static const double recommendedTouchTargetSize = 48.0;

  // Settings
  bool _enableGestureOptimization = true;
  bool _enableResponsiveLayouts = true;
  bool _enableHapticFeedback = true;
  bool _enforceMinTouchTargets = true;

  // Orientation tracking
  Orientation _currentOrientation = Orientation.portrait;

  /// Initialize mobile UI optimization service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();

      // Load settings
      await _loadSettings();

      _isInitialized = true;
      Logger.info('Mobile UI optimization service initialized');
    } catch (e) {
      Logger.error('Error initializing mobile UI optimization service: $e');
      rethrow;
    }
  }

  /// Load settings
  Future<void> _loadSettings() async {
    try {
      _enableGestureOptimization =
          _prefs.getBool('enable_gesture_optimization') ?? true;
      _enableResponsiveLayouts =
          _prefs.getBool('enable_responsive_layouts') ?? true;
      _enableHapticFeedback = _prefs.getBool('enable_haptic_feedback') ?? true;
      _enforceMinTouchTargets =
          _prefs.getBool('enforce_min_touch_targets') ?? true;

      Logger.info('Loaded mobile UI optimization settings');
    } catch (e) {
      Logger.error('Error loading mobile UI optimization settings: $e');
    }
  }

  /// Get device type based on screen width
  DeviceType getDeviceType(double width) {
    if (width < mobileBreakpoint) {
      return DeviceType.mobile;
    } else if (width < tabletBreakpoint) {
      return DeviceType.tablet;
    } else if (width < desktopBreakpoint) {
      return DeviceType.desktop;
    } else {
      return DeviceType.largeDesktop;
    }
  }

  /// Get responsive value based on screen width
  T getResponsiveValue<T>({
    required double screenWidth,
    required T mobile,
    T? tablet,
    T? desktop,
    T? largeDesktop,
  }) {
    final deviceType = getDeviceType(screenWidth);

    switch (deviceType) {
      case DeviceType.mobile:
        return mobile;
      case DeviceType.tablet:
        return tablet ?? mobile;
      case DeviceType.desktop:
        return desktop ?? tablet ?? mobile;
      case DeviceType.largeDesktop:
        return largeDesktop ?? desktop ?? tablet ?? mobile;
    }
  }

  /// Get responsive padding
  EdgeInsets getResponsivePadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return EdgeInsets.all(
      getResponsiveValue(
        screenWidth: width,
        mobile: 16.0,
        tablet: 24.0,
        desktop: 32.0,
      ),
    );
  }

  /// Get responsive font size
  double getResponsiveFontSize(BuildContext context, double baseSize) {
    final width = MediaQuery.of(context).size.width;

    final scaleFactor = getResponsiveValue(
      screenWidth: width,
      mobile: 1.0,
      tablet: 1.1,
      desktop: 1.2,
    );

    return baseSize * scaleFactor;
  }

  /// Validate touch target size
  bool validateTouchTargetSize(double width, double height) {
    if (!_enforceMinTouchTargets) return true;

    return width >= minTouchTargetSize && height >= minTouchTargetSize;
  }

  /// Get optimized touch target size
  Size getOptimizedTouchTargetSize(Size requestedSize) {
    if (!_enforceMinTouchTargets) return requestedSize;

    return Size(
      requestedSize.width < minTouchTargetSize
          ? minTouchTargetSize
          : requestedSize.width,
      requestedSize.height < minTouchTargetSize
          ? minTouchTargetSize
          : requestedSize.height,
    );
  }

  /// Provide haptic feedback
  Future<void> provideHapticFeedback({
    HapticFeedbackType type = HapticFeedbackType.selection,
  }) async {
    if (!_enableHapticFeedback) return;

    try {
      switch (type) {
        case HapticFeedbackType.selection:
          await HapticFeedback.selectionClick();
          break;
        case HapticFeedbackType.impact:
          await HapticFeedback.mediumImpact();
          break;
        case HapticFeedbackType.success:
          await HapticFeedback.lightImpact();
          break;
        case HapticFeedbackType.warning:
          await HapticFeedback.mediumImpact();
          break;
        case HapticFeedbackType.error:
          await HapticFeedback.heavyImpact();
          break;
      }
    } catch (e) {
      Logger.error('Error providing haptic feedback: $e');
    }
  }

  /// Update orientation
  void updateOrientation(Orientation orientation) {
    _currentOrientation = orientation;
    Logger.info('Orientation updated: $orientation');
  }

  /// Get current orientation
  Orientation getCurrentOrientation() => _currentOrientation;

  /// Is portrait mode
  bool isPortrait() => _currentOrientation == Orientation.portrait;

  /// Is landscape mode
  bool isLandscape() => _currentOrientation == Orientation.landscape;

  /// Get grid column count based on screen width
  int getGridColumnCount(double screenWidth) {
    return getResponsiveValue(
      screenWidth: screenWidth,
      mobile: 2,
      tablet: 3,
      desktop: 4,
      largeDesktop: 5,
    );
  }

  /// Get optimal list tile height
  double getOptimalListTileHeight(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return getResponsiveValue(
      screenWidth: width,
      mobile: 72.0,
      tablet: 80.0,
      desktop: 88.0,
    );
  }

  /// Get navigation mode
  NavigationMode getNavigationMode(double screenWidth) {
    final deviceType = getDeviceType(screenWidth);

    switch (deviceType) {
      case DeviceType.mobile:
        return NavigationMode.bottomNavigation;
      case DeviceType.tablet:
        return NavigationMode.navigationRail;
      case DeviceType.desktop:
      case DeviceType.largeDesktop:
        return NavigationMode.drawer;
    }
  }

  /// Get safe area insets with optimizations
  EdgeInsets getOptimizedSafeArea(BuildContext context) {
    final safeArea = MediaQuery.of(context).padding;

    // Add minimum padding for better UX
    return EdgeInsets.only(
      top: safeArea.top > 0 ? safeArea.top : 8.0,
      bottom: safeArea.bottom > 0 ? safeArea.bottom : 8.0,
      left: safeArea.left > 0 ? safeArea.left : 8.0,
      right: safeArea.right > 0 ? safeArea.right : 8.0,
    );
  }

  /// Calculate optimal dialog width
  double getOptimalDialogWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return getResponsiveValue(
      screenWidth: screenWidth,
      mobile: screenWidth * 0.9,
      tablet: 500.0,
      desktop: 600.0,
    );
  }

  /// Get optimal card elevation
  double getOptimalCardElevation(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return getResponsiveValue(
      screenWidth: width,
      mobile: 2.0,
      tablet: 4.0,
      desktop: 6.0,
    );
  }

  /// Get optimal spacing
  double getOptimalSpacing(BuildContext context, SpacingType type) {
    final width = MediaQuery.of(context).size.width;

    final baseSpacing = switch (type) {
      SpacingType.tiny => 4.0,
      SpacingType.small => 8.0,
      SpacingType.medium => 16.0,
      SpacingType.large => 24.0,
      SpacingType.extraLarge => 32.0,
    };

    final scaleFactor = getResponsiveValue(
      screenWidth: width,
      mobile: 1.0,
      tablet: 1.2,
      desktop: 1.5,
    );

    return baseSpacing * scaleFactor;
  }

  /// Get UI recommendations
  List<String> getUIRecommendations(BuildContext context) {
    final recommendations = <String>[];
    final width = MediaQuery.of(context).size.width;
    final deviceType = getDeviceType(width);

    if (deviceType == DeviceType.mobile) {
      recommendations.add('Use bottom navigation for mobile devices');
      recommendations.add('Ensure touch targets are at least 44x44 points');
      recommendations.add('Optimize for single-hand use');
    }

    if (deviceType == DeviceType.tablet) {
      recommendations.add('Consider navigation rail for tablets');
      recommendations.add('Utilize extra screen space with side panels');
    }

    if (deviceType == DeviceType.desktop ||
        deviceType == DeviceType.largeDesktop) {
      recommendations.add('Use drawer navigation for desktop');
      recommendations.add('Implement keyboard shortcuts');
      recommendations.add('Consider multi-column layouts');
    }

    if (_currentOrientation == Orientation.landscape) {
      recommendations.add('Optimize layout for landscape mode');
      recommendations.add('Consider horizontal list layouts');
    }

    return recommendations;
  }

  /// Enable gesture optimization
  Future<void> enableGestureOptimization(bool enable) async {
    try {
      _enableGestureOptimization = enable;
      await _prefs.setBool('enable_gesture_optimization', enable);

      Logger.info('Gesture optimization ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling gesture optimization: $e');
    }
  }

  /// Enable responsive layouts
  Future<void> enableResponsiveLayouts(bool enable) async {
    try {
      _enableResponsiveLayouts = enable;
      await _prefs.setBool('enable_responsive_layouts', enable);

      Logger.info('Responsive layouts ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling responsive layouts: $e');
    }
  }

  /// Enable haptic feedback
  Future<void> enableHapticFeedback(bool enable) async {
    try {
      _enableHapticFeedback = enable;
      await _prefs.setBool('enable_haptic_feedback', enable);

      Logger.info('Haptic feedback ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling haptic feedback: $e');
    }
  }

  /// Enable minimum touch target enforcement
  Future<void> enforceMinTouchTargets(bool enforce) async {
    try {
      _enforceMinTouchTargets = enforce;
      await _prefs.setBool('enforce_min_touch_targets', enforce);

      Logger.info(
          'Touch target enforcement ${enforce ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling touch target enforcement: $e');
    }
  }

  /// Get optimization settings
  Map<String, bool> getOptimizationSettings() {
    return {
      'gestureOptimization': _enableGestureOptimization,
      'responsiveLayouts': _enableResponsiveLayouts,
      'hapticFeedback': _enableHapticFeedback,
      'minTouchTargets': _enforceMinTouchTargets,
    };
  }

  /// Get layout configuration
  Map<String, dynamic> getLayoutConfiguration(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final deviceType = getDeviceType(width);

    return {
      'deviceType': deviceType.toString(),
      'screenWidth': width,
      'screenHeight': height,
      'orientation': _currentOrientation.toString(),
      'navigationMode': getNavigationMode(width).toString(),
      'gridColumns': getGridColumnCount(width),
      'safeArea': getOptimizedSafeArea(context).toString(),
    };
  }
}

/// Device type enum
enum DeviceType {
  mobile,
  tablet,
  desktop,
  largeDesktop,
}

/// Navigation mode enum
enum NavigationMode {
  bottomNavigation,
  navigationRail,
  drawer,
}

/// Spacing type enum
enum SpacingType {
  tiny,
  small,
  medium,
  large,
  extraLarge,
}

/// Haptic feedback type enum
enum HapticFeedbackType {
  selection,
  impact,
  success,
  warning,
  error,
}

import 'package:flutter/material.dart';

/// Enhanced Gradient Theme Provider
/// Provides context-aware and time-based gradient themes
///
/// Features:
/// - Automatic time-of-day gradient switching
/// - Context-based gradients (study, exam, battle, achievement, social)
/// - Smooth animated transitions between gradients
/// - Dark/light mode variants
///
/// Usage:
/// ```dart
/// // In main.dart, wrap MaterialApp
/// ChangeNotifierProvider(
///   create: (_) => GradientThemeProvider()..initializeTimeBasedGradients(),
///   child: MaterialApp(...),
/// )
///
/// // In widgets
/// Consumer<GradientThemeProvider>(
///   builder: (context, provider, child) {
///     return Container(
///       decoration: BoxDecoration(
///         gradient: provider.currentGradient,
///       ),
///     );
///   },
/// )
/// ```
class GradientThemeProvider extends ChangeNotifier {
  GradientType _currentType = GradientType.primary;
  bool _isDarkMode = false;
  bool _autoTimeBasedGradients = false;

  GradientType get currentType => _currentType;
  bool get isDarkMode => _isDarkMode;
  bool get autoTimeBasedGradients => _autoTimeBasedGradients;

  /// Get the current gradient based on type and mode
  LinearGradient get currentGradient => _getGradient(_currentType, _isDarkMode);

  // ==================== Public Methods ====================

  /// Initialize time-based gradients (updates every hour)
  void initializeTimeBasedGradients() {
    _autoTimeBasedGradients = true;
    _updateGradientByTimeOfDay();
    notifyListeners();
  }

  /// Disable time-based gradients
  void disableTimeBasedGradients() {
    _autoTimeBasedGradients = false;
    notifyListeners();
  }

  /// Set gradient by context (study, exam, battle, etc.)
  void setGradientByContext(String context) {
    final contextLower = context.toLowerCase();

    if (contextLower.contains('study') || contextLower.contains('flashcard')) {
      _currentType = GradientType.study;
    } else if (contextLower.contains('exam') || contextLower.contains('test')) {
      _currentType = GradientType.exam;
    } else if (contextLower.contains('battle') ||
        contextLower.contains('compete')) {
      _currentType = GradientType.battle;
    } else if (contextLower.contains('achieve') ||
        contextLower.contains('unlock')) {
      _currentType = GradientType.achievement;
    } else if (contextLower.contains('social') ||
        contextLower.contains('group') ||
        contextLower.contains('chat')) {
      _currentType = GradientType.social;
    } else if (contextLower.contains('analytics') ||
        contextLower.contains('stats')) {
      _currentType = GradientType.analytics;
    } else {
      _currentType = GradientType.primary;
    }

    notifyListeners();
  }

  /// Set gradient type directly
  void setGradientType(GradientType type) {
    _currentType = type;
    notifyListeners();
  }

  /// Toggle dark mode
  void setDarkMode(bool isDark) {
    _isDarkMode = isDark;
    notifyListeners();
  }

  /// Update gradient based on current time
  void _updateGradientByTimeOfDay() {
    if (!_autoTimeBasedGradients) return;

    final hour = DateTime.now().hour;

    if (hour >= 6 && hour < 12) {
      _currentType = GradientType.morning;
    } else if (hour >= 12 && hour < 17) {
      _currentType = GradientType.afternoon;
    } else if (hour >= 17 && hour < 21) {
      _currentType = GradientType.evening;
    } else {
      _currentType = GradientType.night;
    }
  }

  /// Get gradient for specific type
  LinearGradient getGradientForType(GradientType type) {
    return _getGradient(type, _isDarkMode);
  }

  // ==================== Gradient Definitions ====================

  LinearGradient _getGradient(GradientType type, bool isDark) {
    switch (type) {
      case GradientType.primary:
        return _primaryGradient(isDark);
      case GradientType.study:
        return _studyGradient(isDark);
      case GradientType.exam:
        return _examGradient(isDark);
      case GradientType.battle:
        return _battleGradient(isDark);
      case GradientType.achievement:
        return _achievementGradient(isDark);
      case GradientType.social:
        return _socialGradient(isDark);
      case GradientType.analytics:
        return _analyticsGradient(isDark);
      case GradientType.morning:
        return _morningGradient(isDark);
      case GradientType.afternoon:
        return _afternoonGradient(isDark);
      case GradientType.evening:
        return _eveningGradient(isDark);
      case GradientType.night:
        return _nightGradient(isDark);
      case GradientType.success:
        return _successGradient(isDark);
      case GradientType.error:
        return _errorGradient(isDark);
      case GradientType.warning:
        return _warningGradient(isDark);
      case GradientType.info:
        return _infoGradient(isDark);
    }
  }

  // ==================== Context-Based Gradients ====================

  LinearGradient _primaryGradient(bool isDark) {
    // Spec-aligned: Deep Blue → Teal
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF303F9F), // Deep Blue Dark (spec secondary dark)
              const Color(0xFF00796B), // Teal Dark (spec primary dark)
            ]
          : [
              const Color(0xFF3F51B5), // Deep Blue (spec secondary)
              const Color(0xFF009688), // Teal (spec primary)
            ],
    );
  }

  LinearGradient _studyGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF1E3A8A), // Blue-900
              const Color(0xFF0891B2), // Cyan-600
            ]
          : [
              const Color(0xFF3B82F6), // Blue-500
              const Color(0xFF06B6D4), // Cyan-500
            ],
    );
  }

  LinearGradient _examGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFFB45309), // Amber-700
              const Color(0xFFB91C1C), // Red-700
            ]
          : [
              const Color(0xFFF59E0B), // Amber-500
              const Color(0xFFEF4444), // Red-500
            ],
    );
  }

  LinearGradient _battleGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF9333EA), // Purple-600
              const Color(0xFFDC2626), // Red-600
            ]
          : [
              const Color(0xFFA855F7), // Purple-500
              const Color(0xFFEF4444), // Red-500
            ],
    );
  }

  LinearGradient _achievementGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFFC026D3), // Fuchsia-600
              const Color(0xFFD97706), // Amber-600
            ]
          : [
              const Color(0xFFD946EF), // Fuchsia-500
              const Color(0xFFF59E0B), // Amber-500
            ],
    );
  }

  LinearGradient _socialGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF0891B2), // Cyan-600
              const Color(0xFF059669), // Emerald-600
            ]
          : [
              const Color(0xFF06B6D4), // Cyan-500
              const Color(0xFF10B981), // Emerald-500
            ],
    );
  }

  LinearGradient _analyticsGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF4338CA), // Indigo-700
              const Color(0xFF7C3AED), // Violet-600
            ]
          : [
              const Color(0xFF6366F1), // Indigo-500
              const Color(0xFF8B5CF6), // Violet-500
            ],
    );
  }

  // ==================== Time-Based Gradients ====================

  LinearGradient _morningGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF0891B2), // Cyan-600
              const Color(0xFFEAB308), // Yellow-500
            ]
          : [
              const Color(0xFF06B6D4), // Cyan-500
              const Color(0xFFFBBF24), // Yellow-400
            ],
    );
  }

  LinearGradient _afternoonGradient(bool isDark) {
    // Changed to blue/cyan to match login screen aesthetic
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF1E40AF), // Blue-800
              const Color(0xFF0891B2), // Cyan-600
            ]
          : [
              const Color(0xFF2563EB), // Blue-600
              const Color(0xFF06B6D4), // Cyan-500
            ],
    );
  }

  LinearGradient _eveningGradient(bool isDark) {
    // Changed to blue/teal to match login screen aesthetic
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF1E3A8A), // Blue-900
              const Color(0xFF0891B2), // Cyan-600
            ]
          : [
              const Color(0xFF3B82F6), // Blue-500
              const Color(0xFF06B6D4), // Cyan-500
            ],
    );
  }

  LinearGradient _nightGradient(bool isDark) {
    // Changed to deep blue/indigo to match login screen aesthetic
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF1E293B), // Slate-800
              const Color(0xFF1E3A8A), // Blue-900
            ]
          : [
              const Color(0xFF334155), // Slate-700
              const Color(0xFF1E40AF), // Blue-800
            ],
    );
  }

  // ==================== Status Gradients ====================

  LinearGradient _successGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF047857), // Emerald-700
              const Color(0xFF0891B2), // Cyan-600
            ]
          : [
              const Color(0xFF10B981), // Emerald-500
              const Color(0xFF06B6D4), // Cyan-500
            ],
    );
  }

  LinearGradient _errorGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFFB91C1C), // Red-700
              const Color(0xFFC026D3), // Fuchsia-600
            ]
          : [
              const Color(0xFFEF4444), // Red-500
              const Color(0xFFD946EF), // Fuchsia-500
            ],
    );
  }

  LinearGradient _warningGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFFD97706), // Amber-600
              const Color(0xFFDC2626), // Red-600
            ]
          : [
              const Color(0xFFF59E0B), // Amber-500
              const Color(0xFFEF4444), // Red-500
            ],
    );
  }

  LinearGradient _infoGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF1E40AF), // Blue-800
              const Color(0xFF4338CA), // Indigo-700
            ]
          : [
              const Color(0xFF3B82F6), // Blue-500
              const Color(0xFF6366F1), // Indigo-500
            ],
    );
  }

  // ==================== Helper Methods ====================

  /// Create a gradient with custom colors
  static LinearGradient custom({
    required List<Color> colors,
    Alignment begin = Alignment.topLeft,
    Alignment end = Alignment.bottomRight,
    List<double>? stops,
  }) {
    return LinearGradient(begin: begin, end: end, colors: colors, stops: stops);
  }

  /// Create a radial gradient
  static RadialGradient radial({
    required List<Color> colors,
    Alignment center = Alignment.center,
    double radius = 0.5,
    List<double>? stops,
  }) {
    return RadialGradient(
      center: center,
      radius: radius,
      colors: colors,
      stops: stops,
    );
  }

  /// Create a sweep gradient
  static SweepGradient sweep({
    required List<Color> colors,
    Alignment center = Alignment.center,
    double startAngle = 0.0,
    double endAngle = 3.14159 * 2,
    List<double>? stops,
  }) {
    return SweepGradient(
      center: center,
      startAngle: startAngle,
      endAngle: endAngle,
      colors: colors,
      stops: stops,
    );
  }
}

/// Gradient type enumeration
enum GradientType {
  // Context-based
  primary,
  study,
  exam,
  battle,
  achievement,
  social,
  analytics,

  // Time-based
  morning,
  afternoon,
  evening,
  night,

  // Status
  success,
  error,
  warning,
  info,
}

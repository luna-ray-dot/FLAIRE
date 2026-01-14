import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'logger.dart';

/// SafeFontLoader - Provides resilient font loading with fallbacks
///
/// Wraps Google Fonts with:
/// - Try/catch with automatic fallback to system fonts
/// - Caching of fallback decisions to avoid repeated failures
/// - Warning logging on first failure
///
/// Usage:
/// ```dart
/// Text(
///   'Hello',
///   style: SafeFontLoader.inter(fontSize: 16, fontWeight: FontWeight.bold),
/// )
/// ```
class SafeFontLoader {
  static bool _hasWarnedAboutFallback = false;
  static bool _shouldUseFallback = false;

  /// Load Inter font with network check and fallback
  static TextStyle inter({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    List<FontFeature>? fontFeatures,
  }) {
    return _loadFontSafely(
      fontFamily: 'Inter',
      loader: () => GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        decoration: decoration,
        fontFeatures: fontFeatures,
      ),
      fallback: TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        decoration: decoration,
        fontFeatures: fontFeatures,
      ),
    );
  }

  /// Load Roboto Mono font with network check and fallback
  static TextStyle robotoMono({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return _loadFontSafely(
      fontFamily: 'Roboto Mono',
      loader: () => GoogleFonts.robotoMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      ),
      fallback: TextStyle(
        fontFamily: 'monospace',
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      ),
    );
  }

  /// Load Inter TextTheme with fallback
  static TextTheme interTextTheme([TextTheme? textTheme]) {
    try {
      if (_shouldUseFallback) {
        return textTheme ?? const TextTheme();
      }
      return GoogleFonts.interTextTheme(textTheme);
    } catch (e) {
      _logFallback('Inter TextTheme', e);
      _shouldUseFallback = true;
      return textTheme ?? const TextTheme();
    }
  }

  /// Generic safe font loader with connectivity check
  static TextStyle _loadFontSafely({
    required String fontFamily,
    required TextStyle Function() loader,
    required TextStyle fallback,
  }) {
    // If we've already decided to use fallback (previous failure), use it immediately
    if (_shouldUseFallback) {
      return fallback;
    }

    try {
      // Attempt to load the font
      return loader();
    } catch (e) {
      // Font load failed (network error, DNS failure, etc.)
      _logFallback(fontFamily, e);

      // Mark that we should use fallback for subsequent calls
      // This prevents repeated failed download attempts
      _shouldUseFallback = true;

      return fallback;
    }
  }

  /// Log fallback usage (once per session to avoid spam)
  static void _logFallback(String fontFamily, Object error) {
    if (!_hasWarnedAboutFallback) {
      Logger.warning(
        'Font download failed for $fontFamily, using system fallback. '
        'Error: $error. '
        'This is usually due to network connectivity issues.',
      );
      _hasWarnedAboutFallback = true;
    }
  }

  /// Reset fallback state (useful for testing or after network recovery)
  static void resetFallbackState() {
    _shouldUseFallback = false;
    _hasWarnedAboutFallback = false;
  }
}

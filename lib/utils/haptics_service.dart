import 'package:flutter/services.dart';
import 'logger.dart';

/// Haptics Service
/// Provides haptic feedback throughout the app
class HapticsService {
  factory HapticsService() => _instance;
  HapticsService._internal();
  static final HapticsService _instance = HapticsService._internal();

  bool _isEnabled = true;

  /// Enable or disable haptics
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
  }

  /// Light impact (subtle feedback)
  /// Use for: selection changes, minor actions
  Future<void> lightImpact() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.lightImpact();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Medium impact (moderate feedback)
  /// Use for: button presses, navigation
  Future<void> mediumImpact() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.mediumImpact();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Heavy impact (strong feedback)
  /// Use for: important actions, confirmations
  Future<void> heavyImpact() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.heavyImpact();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Selection click (light tick)
  /// Use for: picker wheels, toggles
  Future<void> selectionClick() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.selectionClick();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Success feedback (double light tap)
  /// Use for: successful operations, LP earned
  Future<void> success() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.lightImpact();
      await Future.delayed(const Duration(milliseconds: 50));
      await HapticFeedback.lightImpact();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Warning feedback (medium-heavy pattern)
  /// Use for: warnings, important notifications
  Future<void> warning() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 100));
      await HapticFeedback.heavyImpact();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Error feedback (heavy-heavy pattern)
  /// Use for: errors, failures
  Future<void> error() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 100));
      await HapticFeedback.heavyImpact();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }

  /// Vibrate device (long vibration)
  /// Use for: notifications, alarms
  Future<void> vibrate() async {
    if (!_isEnabled) return;
    try {
      await HapticFeedback.vibrate();
    } catch (e) {
      Logger.error('Haptic error: $e');
    }
  }
}

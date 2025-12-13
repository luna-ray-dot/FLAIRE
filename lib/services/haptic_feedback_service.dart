import 'package:flutter/services.dart';

/// Haptic Feedback Service
/// Provides consistent haptic feedback patterns across the app
/// Respects user preferences and platform capabilities
class HapticFeedbackService {
  static final HapticFeedbackService _instance =
      HapticFeedbackService._internal();
  factory HapticFeedbackService() => _instance;
  HapticFeedbackService._internal();

  bool _enabled = true;

  /// Enable or disable haptic feedback globally
  void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  /// Check if haptic feedback is enabled
  bool get isEnabled => _enabled;

  /// Light impact - for subtle interactions (toggles, selections)
  Future<void> lightImpact() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
  }

  /// Medium impact - for confirmations, button presses
  Future<void> mediumImpact() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Heavy impact - for important actions, completions
  Future<void> heavyImpact() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
  }

  /// Selection click - for picker selections, tab changes
  Future<void> selectionClick() async {
    if (!_enabled) return;
    await HapticFeedback.selectionClick();
  }

  /// Vibrate - general notification
  Future<void> vibrate() async {
    if (!_enabled) return;
    await HapticFeedback.vibrate();
  }

  // === Semantic haptic patterns ===

  /// Success feedback - task completed, achievement unlocked
  Future<void> success() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }

  /// Error feedback - validation error, failed action
  Future<void> error() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.heavyImpact();
  }

  /// Warning feedback - cautionary action
  Future<void> warning() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Notification feedback - new message, alert
  Future<void> notification() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.lightImpact();
  }

  /// Button press feedback
  Future<void> buttonPress() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
  }

  /// Long press feedback
  Future<void> longPress() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Swipe feedback
  Future<void> swipe() async {
    if (!_enabled) return;
    await HapticFeedback.selectionClick();
  }

  /// Pull to refresh feedback
  Future<void> pullToRefresh() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Card flip feedback
  Future<void> cardFlip() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
  }

  /// Achievement unlocked feedback
  Future<void> achievementUnlocked() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }

  /// Level up feedback
  Future<void> levelUp() async {
    if (!_enabled) return;
    for (int i = 0; i < 3; i++) {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 80));
    }
  }

  /// Correct answer feedback
  Future<void> correctAnswer() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Wrong answer feedback
  Future<void> wrongAnswer() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
  }

  /// Timer tick feedback (for countdown)
  Future<void> timerTick() async {
    if (!_enabled) return;
    await HapticFeedback.selectionClick();
  }

  /// Message sent feedback
  Future<void> messageSent() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
  }

  // === A+ BATTLE & GAMIFICATION HAPTICS ===

  /// Battle start feedback - dramatic countdown
  Future<void> battleStart() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 200));
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 200));
    await HapticFeedback.heavyImpact();
  }

  /// Battle victory feedback
  Future<void> battleVictory() async {
    if (!_enabled) return;
    for (int i = 0; i < 4; i++) {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 100));
    }
    await HapticFeedback.mediumImpact();
  }

  /// Battle defeat feedback
  Future<void> battleDefeat() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 300));
    await HapticFeedback.mediumImpact();
  }

  /// ELO rating change feedback
  Future<void> eloChange({required bool isPositive}) async {
    if (!_enabled) return;
    if (isPositive) {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 80));
      await HapticFeedback.lightImpact();
    } else {
      await HapticFeedback.heavyImpact();
    }
  }

  /// Streak milestone feedback
  Future<void> streakMilestone() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }

  /// Streak at risk warning
  Future<void> streakAtRisk() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 150));
    await HapticFeedback.heavyImpact();
  }

  /// LP earned feedback
  Future<void> lpEarned() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 60));
    await HapticFeedback.lightImpact();
  }

  /// Review submitted feedback
  Future<void> reviewSubmitted() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }

  /// League promotion feedback
  Future<void> leaguePromotion() async {
    if (!_enabled) return;
    for (int i = 0; i < 5; i++) {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 60));
    }
    await HapticFeedback.heavyImpact();
  }

  /// Daily goal completed
  Future<void> dailyGoalComplete() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.mediumImpact();
  }

  /// Freeze purchased feedback
  Future<void> freezePurchased() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.mediumImpact();
  }
}

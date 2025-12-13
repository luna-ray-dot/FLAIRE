import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/haptic_feedback_service.dart';
import '../../services/notifications/notification_service.dart';

/// Unified Feedback Service
/// Centralizes all user feedback: haptics, sounds, in-app notifications, push notifications
/// Ensures consistent feedback patterns across the app
class UnifiedFeedbackService {
  static final UnifiedFeedbackService _instance =
      UnifiedFeedbackService._internal();
  factory UnifiedFeedbackService() => _instance;
  UnifiedFeedbackService._internal();

  final HapticFeedbackService _haptics = HapticFeedbackService();
  final NotificationService _notifications = NotificationService();

  // ============================================================================
  // A+ FEATURE FEEDBACK PATTERNS
  // ============================================================================

  /// Battle started - haptic + sound + in-app notification
  Future<void> battleStarted(BuildContext context,
      {String? opponentName}) async {
    _haptics.battleStart();
    _showInAppNotification(
      context,
      title: '⚔️ Battle Started!',
      message: opponentName != null ? 'vs $opponentName' : 'Good luck!',
      type: FeedbackType.info,
      playSound: true,
    );
  }

  /// Battle victory - dramatic feedback
  Future<void> battleVictory(BuildContext context,
      {int? eloChange, int? xpEarned}) async {
    _haptics.battleVictory();
    String message = 'Congratulations!';
    if (eloChange != null && eloChange > 0) message += ' +$eloChange ELO';
    if (xpEarned != null) message += ' +$xpEarned XP';

    _showInAppNotification(
      context,
      title: '🏆 Victory!',
      message: message,
      type: FeedbackType.success,
      playSound: true,
      duration: const Duration(seconds: 4),
    );
  }

  /// Battle defeat
  Future<void> battleDefeat(BuildContext context, {int? eloChange}) async {
    _haptics.battleDefeat();
    _showInAppNotification(
      context,
      title: '😔 Defeat',
      message: eloChange != null ? '$eloChange ELO' : 'Better luck next time!',
      type: FeedbackType.warning,
      playSound: true,
    );
  }

  /// Achievement unlocked
  Future<void> achievementUnlocked(BuildContext context,
      {required String achievementName, int? xpReward}) async {
    _haptics.achievementUnlocked();
    _showInAppNotification(
      context,
      title: '🎉 Achievement Unlocked!',
      message: '$achievementName${xpReward != null ? " +$xpReward XP" : ""}',
      type: FeedbackType.success,
      playSound: true,
      duration: const Duration(seconds: 4),
    );

    // Also send push notification for when user is away
    await _notifications.showLocalNotification(
      title: '🎉 Achievement Unlocked!',
      body: achievementName,
    );
  }

  /// Level up
  Future<void> levelUp(BuildContext context, {required int newLevel}) async {
    _haptics.levelUp();
    _showInAppNotification(
      context,
      title: '⬆️ Level Up!',
      message: 'You are now Level $newLevel!',
      type: FeedbackType.success,
      playSound: true,
      duration: const Duration(seconds: 4),
    );
  }

  /// Streak milestone
  Future<void> streakMilestone(BuildContext context,
      {required int streakDays}) async {
    _haptics.streakMilestone();
    _showInAppNotification(
      context,
      title: '🔥 Streak Milestone!',
      message: '$streakDays day streak!',
      type: FeedbackType.success,
      playSound: true,
    );
  }

  /// Streak at risk warning
  Future<void> streakAtRisk(BuildContext context,
      {required int currentStreak}) async {
    _haptics.streakAtRisk();
    _showInAppNotification(
      context,
      title: '⚠️ Streak at Risk!',
      message: 'Study today to protect your $currentStreak-day streak!',
      type: FeedbackType.warning,
      playSound: true,
      duration: const Duration(seconds: 5),
    );
  }

  /// Daily goal completed
  Future<void> dailyGoalCompleted(BuildContext context,
      {String? goalType}) async {
    _haptics.dailyGoalComplete();
    _showInAppNotification(
      context,
      title: '✅ Goal Complete!',
      message: goalType ?? 'Daily goal achieved!',
      type: FeedbackType.success,
      playSound: true,
    );
  }

  /// LP earned
  Future<void> lpEarned(BuildContext context,
      {required int amount, String? source}) async {
    _haptics.lpEarned();
    _showInAppNotification(
      context,
      title: '💎 +$amount LP',
      message: source ?? 'Keep learning!',
      type: FeedbackType.info,
      playSound: true,
    );
  }

  /// Review submitted
  Future<void> reviewSubmitted(BuildContext context) async {
    _haptics.reviewSubmitted();
    _showInAppNotification(
      context,
      title: '⭐ Review Submitted',
      message: '+10 LP earned!',
      type: FeedbackType.success,
      playSound: true,
    );
  }

  /// League promotion
  Future<void> leaguePromotion(BuildContext context,
      {required String newLeague}) async {
    _haptics.leaguePromotion();
    _showInAppNotification(
      context,
      title: '🏅 Promoted!',
      message: 'Welcome to $newLeague League!',
      type: FeedbackType.success,
      playSound: true,
      duration: const Duration(seconds: 4),
    );
  }

  /// Freeze purchased
  Future<void> freezePurchased(BuildContext context) async {
    _haptics.freezePurchased();
    _showInAppNotification(
      context,
      title: '❄️ Streak Freeze',
      message: 'Your streak is protected!',
      type: FeedbackType.info,
      playSound: true,
    );
  }

  /// Correct answer
  Future<void> correctAnswer(BuildContext context) async {
    _haptics.correctAnswer();
    // Light visual feedback only, no full notification
  }

  /// Wrong answer
  Future<void> wrongAnswer(BuildContext context) async {
    _haptics.wrongAnswer();
    // Haptic only for immediate feedback
  }

  /// Card flip
  Future<void> cardFlip() async {
    _haptics.cardFlip();
  }

  /// Button press
  Future<void> buttonPress() async {
    _haptics.buttonPress();
  }

  /// Selection changed
  Future<void> selectionChanged() async {
    _haptics.selectionClick();
  }

  // ============================================================================
  // PUSH NOTIFICATIONS (OUT OF APP)
  // ============================================================================

  /// Send push notification for battle invite
  Future<void> notifyBattleInvite({
    required String opponentName,
    required String battleId,
  }) async {
    await _notifications.showLocalNotification(
      title: '⚔️ Battle Invite!',
      body: '$opponentName challenged you to a battle!',
      payload: 'battle:$battleId',
    );
  }

  /// Send push notification for friend request
  Future<void> notifyFriendRequest({required String fromName}) async {
    await _notifications.showLocalNotification(
      title: '👋 Friend Request',
      body: '$fromName wants to be your friend!',
    );
  }

  /// Send push notification for streak warning
  Future<void> notifyStreakWarning({required int currentStreak}) async {
    await _notifications.showLocalNotification(
      title: '🔥 Don\'t lose your streak!',
      body: 'Study today to keep your $currentStreak-day streak!',
    );
  }

  /// Send push notification for due cards
  Future<void> notifyDueCards({required int count}) async {
    await _notifications.showLocalNotification(
      title: '📚 Time to study!',
      body: 'You have $count cards due for review',
    );
  }

  /// Send push notification for marketplace purchase
  Future<void> notifyPurchase(
      {required String itemName, required int price}) async {
    await _notifications.showLocalNotification(
      title: '🛒 New Purchase!',
      body: 'Someone bought "$itemName" for $price LP!',
    );
  }

  // ============================================================================
  // IN-APP NOTIFICATION HELPER
  // ============================================================================

  void _showInAppNotification(
    BuildContext context, {
    required String title,
    required String message,
    required FeedbackType type,
    bool playSound = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    final overlayEntry = OverlayEntry(
      builder: (context) => _InAppNotificationWidget(
        title: title,
        message: message,
        type: type,
        duration: duration,
      ),
    );

    overlay.insert(overlayEntry);
    Future.delayed(duration + const Duration(milliseconds: 500), () {
      overlayEntry.remove();
    });

    // Play system sound for notification
    if (playSound) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  // ============================================================================
  // SIMPLE FEEDBACK METHODS
  // ============================================================================

  /// Show success snackbar with haptic
  void showSuccess(BuildContext context, String message) {
    _haptics.success();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show error snackbar with haptic
  void showError(BuildContext context, String message) {
    _haptics.error();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show warning snackbar with haptic
  void showWarning(BuildContext context, String message) {
    _haptics.warning();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show info snackbar with haptic
  void showInfo(BuildContext context, String message) {
    _haptics.notification();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.blue.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ============================================================================
// FEEDBACK TYPE ENUM
// ============================================================================

enum FeedbackType { success, error, warning, info }

// ============================================================================
// IN-APP NOTIFICATION WIDGET
// ============================================================================

class _InAppNotificationWidget extends StatefulWidget {
  final String title;
  final String message;
  final FeedbackType type;
  final Duration duration;

  const _InAppNotificationWidget({
    required this.title,
    required this.message,
    required this.type,
    required this.duration,
  });

  @override
  State<_InAppNotificationWidget> createState() =>
      _InAppNotificationWidgetState();
}

class _InAppNotificationWidgetState extends State<_InAppNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_controller);

    _controller.forward();

    // Start dismiss animation before removal
    Future.delayed(widget.duration - const Duration(milliseconds: 300), () {
      if (mounted) _controller.reverse();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 8,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _getGradientColors(),
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: _getPrimaryColor().withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(_getIcon(), color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          widget.message,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Color> _getGradientColors() {
    switch (widget.type) {
      case FeedbackType.success:
        return [Colors.green.shade600, Colors.green.shade800];
      case FeedbackType.error:
        return [Colors.red.shade600, Colors.red.shade800];
      case FeedbackType.warning:
        return [Colors.orange.shade600, Colors.orange.shade800];
      case FeedbackType.info:
        return [Colors.blue.shade600, Colors.blue.shade800];
    }
  }

  Color _getPrimaryColor() {
    switch (widget.type) {
      case FeedbackType.success:
        return Colors.green;
      case FeedbackType.error:
        return Colors.red;
      case FeedbackType.warning:
        return Colors.orange;
      case FeedbackType.info:
        return Colors.blue;
    }
  }

  IconData _getIcon() {
    switch (widget.type) {
      case FeedbackType.success:
        return Icons.check_circle;
      case FeedbackType.error:
        return Icons.error;
      case FeedbackType.warning:
        return Icons.warning_amber;
      case FeedbackType.info:
        return Icons.info;
    }
  }
}

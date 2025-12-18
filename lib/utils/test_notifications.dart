import 'package:firebase_auth/firebase_auth.dart';
import '../services/notifications/notification_service.dart';

/// Utility class for creating test notifications during development.
/// This helps verify that the notification system is working correctly.
class TestNotifications {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Send a test group invite notification to the current user
  static Future<void> sendTestGroupInvite() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    await NotificationService.sendNotification(
      userId: user.uid,
      title: 'Test: Group Invite',
      body: 'TestUser invited you to join Study Group #1',
      type: NotificationType.groupInvite,
      data: {
        'groupId': 'test_group_123',
        'groupName': 'Study Group #1',
        'inviterId': 'test_user_456',
        'inviterName': 'TestUser',
      },
    );
  }

  /// Send a test friend request notification to the current user
  static Future<void> sendTestFriendRequest() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    await NotificationService.sendNotification(
      userId: user.uid,
      title: 'Test: Friend Request',
      body: 'TestFriend sent you a friend request',
      type: NotificationType.friendRequest,
      data: {
        'senderId': 'test_sender_789',
        'senderName': 'TestFriend',
      },
    );
  }

  /// Send a test battle challenge notification to the current user
  static Future<void> sendTestBattleChallenge() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    await NotificationService.sendNotification(
      userId: user.uid,
      title: 'Test: Battle Challenge',
      body: 'BattleMaster challenged you to a Math battle!',
      type: NotificationType.battleInvite,
      data: {
        'battleId': 'test_battle_abc',
        'challengerId': 'test_challenger_999',
        'challengerName': 'BattleMaster',
        'subject': 'Math',
      },
    );
  }

  /// Send a test study reminder notification to the current user
  static Future<void> sendTestStudyReminder() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    await NotificationService.sendNotification(
      userId: user.uid,
      title: 'Test: Study Reminder',
      body: 'You have 15 flashcards due for review',
      type: NotificationType.flashcardDue,
      data: {
        'deckId': 'test_deck_xyz',
        'deckName': 'Biology Chapter 5',
        'dueCount': 15,
      },
    );
  }

  /// Send a test achievement notification to the current user
  static Future<void> sendTestAchievement() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    await NotificationService.sendNotification(
      userId: user.uid,
      title: 'Test: Achievement Unlocked!',
      body: '🎉 You earned the "Week Streak" badge!',
      type: NotificationType.achievementUnlocked,
      data: {
        'achievementId': 'test_achievement_001',
        'achievementName': 'Week Streak',
        'achievementIcon': '🔥',
      },
    );
  }

  /// Send all test notifications at once
  static Future<void> sendAllTestNotifications() async {
    await sendTestGroupInvite();
    await Future.delayed(const Duration(milliseconds: 200));
    await sendTestFriendRequest();
    await Future.delayed(const Duration(milliseconds: 200));
    await sendTestBattleChallenge();
    await Future.delayed(const Duration(milliseconds: 200));
    await sendTestStudyReminder();
    await Future.delayed(const Duration(milliseconds: 200));
    await sendTestAchievement();
  }

  /// Clear all test notifications
  /// Note: This clears from local notifications only.
  /// Firestore notifications are not stored by this test utility.
  static Future<void> clearTestNotifications() async {
    // Test notifications are sent via NotificationService which handles
    // local notifications. They don't persist in Firestore unless
    // explicitly saved there by the service.
    await NotificationService.cancelAllNotifications();
  }
}

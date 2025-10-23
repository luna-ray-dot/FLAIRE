import 'package:flutter/material.dart';
import '../core/services/service_registry.dart';
import '../services/notifications/notification_service.dart';

/// Notification Testing Helper
///
/// Comprehensive testing utilities for the notification system:
/// - Test all notification types defined in NotificationType enum
/// - Test foreground/background/terminated states
/// - Test deep linking navigation
/// - Test sounds on real device
/// - Test quiet hours
/// - Test batching
/// - Test context-awareness
///
/// Usage:
/// ```dart
/// // In debug screen or dev mode
/// await NotificationTestingHelper.testAllNotificationTypes('testUserId');
/// await NotificationTestingHelper.testDeepLinking();
/// await NotificationTestingHelper.testBatching();
/// ```
class NotificationTestingHelper {
  static const String _testUserId = 'test_user_123';
  static const String _testContentId = 'test_content_456';
  static const String _testGroupId = 'test_group_789';

  /// Test all notification types from the NotificationType enum
  static Future<void> testAllNotificationTypes([String? userId]) async {
    final uid = userId ?? _testUserId;
    debugPrint(
        '🧪 Testing all notification types from NotificationType enum...');

    // MESSAGES (4)
    await _testNotification('Group Message', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupMessage,
        title: 'Physics Study Group',
        body: 'Bob: Anyone want to study for the quiz tomorrow?',
        data: {'groupId': _testGroupId},
      );
    });

    await _testNotification('Direct Message', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.directMessage,
        title: 'Test Message',
        body: 'This is a test message from John Doe',
        data: {'senderId': 'sender123', 'conversationId': 'conv456'},
      );
    });

    await _testNotification('Group Mention', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupMention,
        title: '@You in Study Group',
        body: 'Alice mentioned you in Math Study Group',
        data: {'groupId': _testGroupId, 'messageId': 'msg789'},
      );
    });

    await _testNotification('Direct Mention', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.directMention,
        title: '@You in Direct Message',
        body: 'Bob mentioned you in a private conversation',
        data: {'conversationId': 'conv789'},
      );
    });

    // GROUPS (5)
    await _testNotification('Group Invite', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupInvite,
        title: 'Group Invitation',
        body: 'You\'ve been invited to join "Advanced Physics" group',
        data: {'groupId': _testGroupId, 'inviterId': 'prof123'},
      );
    });

    await _testNotification('Group Joined', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupJoined,
        title: 'Welcome!',
        body: 'You joined "Math Study Group"',
        data: {'groupId': _testGroupId},
      );
    });

    await _testNotification('Group Member Joined', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupMemberJoined,
        title: 'New Member',
        body: 'Sarah joined "Chemistry Study Group"',
        data: {'groupId': _testGroupId, 'memberId': 'sarah123'},
      );
    });

    await _testNotification('Group Member Left', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupMemberLeft,
        title: 'Member Left',
        body: 'Mike left "Physics Study Group"',
        data: {'groupId': _testGroupId, 'memberId': 'mike456'},
      );
    });

    await _testNotification('Group Role Changed', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.groupRoleChanged,
        title: 'Role Updated',
        body: 'You\'ve been promoted to Moderator in Physics Study Group',
        data: {'groupId': _testGroupId, 'newRole': 'moderator'},
      );
    });

    // STUDY (4)
    await _testNotification('Study Session Starting', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.studySessionStarting,
        title: 'Session Starting',
        body: 'Your scheduled Biology study session is starting now',
        data: {'sessionId': 'session123'},
      );
    });

    await _testNotification('Study Session Reminder', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.studySessionReminder,
        title: 'Study Reminder',
        body: 'Your Biology study session starts in 15 minutes',
        data: {'sessionId': 'session123'},
      );
    });

    await _testNotification('Flashcard Due', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.flashcardDue,
        title: 'Flashcards Due',
        body: 'You have 15 flashcards due for review in Chemistry',
        data: {'subjectId': 'chem101'},
      );
    });

    await _testNotification('Quiz Available', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.quizAvailable,
        title: 'New Quiz Available',
        body: 'Test your knowledge: World War II History Quiz',
        data: {'quizId': 'quiz123', 'subjectId': 'history101'},
      );
    });

    // SOCIAL (4)
    await _testNotification('Friend Request', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.friendRequest,
        title: 'New Friend Request',
        body: 'Sarah wants to connect with you',
        data: {'requesterId': 'sarah123'},
      );
    });

    await _testNotification('Achievement Unlocked', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.achievementUnlocked,
        title: 'Achievement Unlocked! 🏆',
        body: 'Speed Learner: Complete 10 study sessions in one week',
        data: {'achievementId': 'ach123'},
      );
    });

    await _testNotification('Level Up', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.levelUp,
        title: 'Level Up! ⭐',
        body: 'You reached Level 15! Unlock new features',
        data: {'newLevel': '15', 'xpEarned': '500'},
      );
    });

    await _testNotification('Leaderboard Update', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.leaderboardUpdate,
        title: 'Leaderboard Update',
        body: 'You moved up to #12 in the weekly leaderboard!',
        data: {'newPosition': '12', 'oldPosition': '18'},
      );
    });

    // CONTENT (4)
    await _testNotification('Document Shared', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.documentShared,
        title: 'Document Shared',
        body: 'Taylor shared "Calculus Notes" with you',
        data: {'contentId': _testContentId, 'sharerId': 'taylor456'},
      );
    });

    await _testNotification('Poll Created', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.pollCreated,
        title: 'New Poll',
        body: 'Vote now: "What time should we study tomorrow?"',
        data: {'pollId': 'poll123', 'groupId': _testGroupId},
      );
    });

    await _testNotification('Event Created', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.eventCreated,
        title: 'New Event',
        body: 'Group study session scheduled for Friday at 3 PM',
        data: {'eventId': 'event123', 'groupId': _testGroupId},
      );
    });

    await _testNotification('Event Reminder', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.eventReminder,
        title: 'Event Starting Soon',
        body: 'Group study session starts in 1 hour',
        data: {'eventId': 'event123', 'groupId': _testGroupId},
      );
    });

    // AI (7)
    await _testNotification('AI Tutor Ready', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiTutorReady,
        title: 'AI Tutor Ready',
        body: 'Your AI tutor has analyzed your learning patterns',
        data: {'tutorId': 'tutor123'},
      );
    });

    await _testNotification('AI Insight Available', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiInsightAvailable,
        title: 'AI Study Insight',
        body:
            'You learn best in the morning. Try scheduling study sessions before 11 AM',
        data: {'insightId': 'insight456'},
      );
    });

    await _testNotification('AI Suggestion', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiSuggestion,
        title: 'AI Recommendation',
        body: 'Based on your progress, we recommend reviewing Chapter 3',
        data: {'suggestionId': 'sugg789'},
      );
    });

    await _testNotification('AI Image Generated', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiImageGenerated,
        title: 'Image Ready',
        body: 'Your AI-generated diagram for "Cell Structure" is ready',
        data: {'imageId': 'img789'},
      );
    });

    await _testNotification('AI Video Generated', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiVideoGenerated,
        title: 'Video Ready',
        body:
            'Your AI explanation video for "Photosynthesis" is ready to watch',
        data: {'videoId': 'vid456'},
      );
    });

    await _testNotification('AI Generation Started', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiGenerationStarted,
        title: 'Generating...',
        body: 'Your AI content is being generated. This may take a minute.',
        data: {'generationId': 'gen123'},
      );
    });

    await _testNotification('AI Generation Error', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.aiGenerationError,
        title: 'Generation Failed',
        body: 'Failed to generate content. Please try again.',
        data: {'generationId': 'gen123', 'error': 'timeout'},
      );
    });

    // SYSTEM (3)
    await _testNotification('System Update', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.systemUpdate,
        title: 'App Updated',
        body: 'FLAIRE has been updated to v2.0 with new features!',
        data: {'version': '2.0.0'},
      );
    });

    await _testNotification('Maintenance Scheduled', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.maintenanceScheduled,
        title: 'Scheduled Maintenance',
        body: 'FLAIRE will be down for maintenance on Sunday 2-4 AM',
        data: {'startTime': '2024-12-15T02:00:00Z'},
      );
    });

    await _testNotification('Security Alert', () async {
      await ServiceRegistry.sendNotification(
        userId: uid,
        type: NotificationType.securityAlert,
        title: 'Security Alert',
        body: 'New login detected from iPhone in New York',
        data: {'device': 'iPhone', 'location': 'New York'},
      );
    });

    debugPrint('✅ All notification types tested!');
  }

  /// Test a single notification with error handling
  static Future<void> _testNotification(
    String name,
    Future<void> Function() sendFunction,
  ) async {
    try {
      debugPrint('Testing: $name');
      await sendFunction();
      await Future.delayed(
          const Duration(milliseconds: 500)); // Space out tests
    } catch (e) {
      debugPrint('❌ Error testing $name: $e');
    }
  }

  /// Test deep linking navigation for all screen types
  static Future<void> testDeepLinking() async {
    debugPrint('🧪 Testing deep linking...');

    final testCases = [
      ('Home', 'home', null),
      ('Profile', 'profile', {'userId': 'user123'}),
      ('Messages', 'messages', null),
      ('Conversation', 'conversation', {'conversationId': 'conv456'}),
      ('Group', 'group', {'groupId': _testGroupId}),
      ('Study Session', 'study', {'sessionId': 'session123'}),
      ('Flashcards', 'flashcards', {'subjectId': 'math101'}),
      ('Quiz', 'quiz', {'quizId': 'quiz123'}),
      ('Content', 'content', {'contentId': _testContentId}),
      ('Leaderboard', 'leaderboard', null),
      ('Achievements', 'achievements', null),
      ('Settings', 'settings', null),
      ('AI Tutor', 'ai_tutor', null),
    ];

    for (final testCase in testCases) {
      final (name, screen, data) = testCase;
      await _testNotification('Deep Link: $name', () async {
        await ServiceRegistry.sendNotification(
          userId: _testUserId,
          type: NotificationType.systemUpdate,
          title: 'Test Deep Link: $name',
          body: 'Tap to navigate to $screen',
          data: {'screen': screen, ...?data},
        );
      });
    }

    debugPrint('✅ Deep linking tests complete!');
  }

  /// Test notification batching
  static Future<void> testBatching() async {
    debugPrint('🧪 Testing notification batching...');

    // Send multiple notifications of same type rapidly
    for (int i = 1; i <= 5; i++) {
      await ServiceRegistry.sendNotification(
        userId: _testUserId,
        type: NotificationType.directMessage,
        title: 'Message $i',
        body: 'This is test message number $i',
        data: {'messageId': 'msg$i'},
      );
      await Future.delayed(const Duration(milliseconds: 100));
    }

    debugPrint(
        '✅ Batching test complete! Check if 5 messages were batched into 1 notification');
  }

  /// Test quiet hours functionality
  static Future<void> testQuietHours() async {
    debugPrint('🧪 Testing quiet hours...');

    // Send a low-priority notification (should respect quiet hours)
    await ServiceRegistry.sendNotification(
      userId: _testUserId,
      type: NotificationType.pollCreated,
      title: 'Test Quiet Hours',
      body: 'This should be silent during quiet hours',
      data: {},
      priority: NotificationPriority.low,
    );

    // Send a critical notification (should ignore quiet hours)
    await Future.delayed(const Duration(seconds: 1));
    await ServiceRegistry.sendNotification(
      userId: _testUserId,
      type: NotificationType.securityAlert,
      title: 'Critical Alert',
      body: 'This should always show, even during quiet hours',
      data: {},
      priority: NotificationPriority.critical,
    );

    debugPrint('✅ Quiet hours test complete! Check notification behavior');
  }

  /// Test sound playback for all notification types
  static Future<void> testSounds() async {
    debugPrint('🧪 Testing notification sounds...');

    final soundTests = [
      ('Message Sound', NotificationType.directMessage),
      ('Mention Sound', NotificationType.groupMention),
      ('Achievement Sound', NotificationType.achievementUnlocked),
      ('Level Up Sound', NotificationType.levelUp),
      ('Alert Sound', NotificationType.securityAlert),
      ('Generic Sound', NotificationType.studySessionReminder),
    ];

    for (final (name, type) in soundTests) {
      await _testNotification(name, () async {
        await ServiceRegistry.sendNotification(
          userId: _testUserId,
          type: type,
          title: 'Sound Test: $name',
          body: 'Testing sound for ${type.name}',
          data: {},
        );
      });
      await Future.delayed(const Duration(seconds: 2)); // Wait to hear sound
    }

    debugPrint('✅ Sound tests complete! Check if you heard 6 different sounds');
  }

  /// Test context-aware notifications (no spam when viewing content)
  static Future<void> testContextAwareness() async {
    debugPrint('🧪 Testing context-awareness...');

    debugPrint('⚠️ Manual Test Required:');
    debugPrint('1. Open a conversation with someone');
    debugPrint('2. Have them send you a message');
    debugPrint(
        '3. You should NOT see a notification (you\'re already viewing it)');
    debugPrint('4. Navigate away from the conversation');
    debugPrint('5. Have them send another message');
    debugPrint('6. You SHOULD see a notification now');
  }

  /// Test FCM foreground/background/terminated states
  static Future<void> testFCMStates() async {
    debugPrint('🧪 Testing FCM states...');

    debugPrint('⚠️ Manual Test Required:');
    debugPrint(
        '1. FOREGROUND: App open, send notification → should appear as banner');
    debugPrint(
        '2. BACKGROUND: Press home, send notification → should appear in system tray');
    debugPrint(
        '3. TERMINATED: Force quit app, send notification → should appear in system tray');
    debugPrint(
        '4. Tap each notification and verify deep linking works in all 3 states');
  }

  /// Run all tests
  static Future<void> runAllTests([String? userId]) async {
    debugPrint('🚀 Running comprehensive notification tests...\n');

    await testAllNotificationTypes(userId);
    await Future.delayed(const Duration(seconds: 2));

    await testDeepLinking();
    await Future.delayed(const Duration(seconds: 2));

    await testBatching();
    await Future.delayed(const Duration(seconds: 2));

    await testQuietHours();
    await Future.delayed(const Duration(seconds: 2));

    await testSounds();
    await Future.delayed(const Duration(seconds: 2));

    testContextAwareness();
    debugPrint('');
    testFCMStates();

    debugPrint('\n✅ All automated tests complete!');
    debugPrint(
        '⚠️ Please complete manual tests for context-awareness and FCM states');
  }

  /// Quick test: Send one notification of each priority level
  static Future<void> testPriorityLevels() async {
    debugPrint('🧪 Testing priority levels...');

    await _testNotification('Critical Priority', () async {
      await ServiceRegistry.sendNotification(
        userId: _testUserId,
        type: NotificationType.securityAlert,
        title: 'Critical Alert',
        body: 'This is a critical priority notification',
        data: {},
        priority: NotificationPriority.critical,
      );
    });

    await _testNotification('High Priority', () async {
      await ServiceRegistry.sendNotification(
        userId: _testUserId,
        type: NotificationType.directMessage,
        title: 'High Priority Message',
        body: 'This is a high priority notification',
        data: {},
        priority: NotificationPriority.high,
      );
    });

    await _testNotification('Normal Priority', () async {
      await ServiceRegistry.sendNotification(
        userId: _testUserId,
        type: NotificationType.studySessionReminder,
        title: 'Normal Priority',
        body: 'This is a normal priority notification',
        data: {},
        priority: NotificationPriority.normal,
      );
    });

    await _testNotification('Low Priority', () async {
      await ServiceRegistry.sendNotification(
        userId: _testUserId,
        type: NotificationType.pollCreated,
        title: 'Low Priority',
        body: 'This is a low priority notification',
        data: {},
        priority: NotificationPriority.low,
      );
    });

    await _testNotification('Silent Priority', () async {
      await ServiceRegistry.sendNotification(
        userId: _testUserId,
        type: NotificationType.leaderboardUpdate,
        title: 'Silent Notification',
        body: 'This is a silent notification (no sound/vibration)',
        data: {},
        priority: NotificationPriority.silent,
      );
    });

    debugPrint('✅ Priority level tests complete!');
  }
}

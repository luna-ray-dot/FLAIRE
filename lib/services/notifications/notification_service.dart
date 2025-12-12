import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

enum NotificationType {
  // General
  general, // For backward compatibility

  // Messages
  groupMessage,
  directMessage,
  groupMention,
  directMention,

  // Groups
  groupInvite,
  groupJoined,
  groupMemberJoined,
  groupMemberLeft,
  groupRoleChanged,

  // Study
  studySessionStarting,
  studySessionReminder,
  flashcardDue,
  quizAvailable,

  // Social
  friendRequest,
  friendRequestAccepted,
  achievementUnlocked,
  levelUp,
  leaderboardUpdate,

  // Content
  documentShared,
  pollCreated,
  eventCreated,
  eventReminder,

  // AI
  aiTutorReady,
  aiInsightAvailable,
  aiSuggestion,
  aiImageGenerated,
  aiVideoGenerated,
  aiGenerationStarted,
  aiGenerationError,

  // Marketplace
  itemPublished,
  itemPurchased,
  itemUnlocked,
  itemComment,
  itemRating,
  itemFollowed,
  itemWishlisted,
  itemVersionUpdate,
  itemPriceChanged,
  creatorNewItem,
  revenueMilestone,
  qualityScoreUpdated,
  itemModerated,
  itemTrending,
  similarItemsAvailable,

  // Battles & Tournaments
  battleInvite,
  battleInviteAccepted,
  battleInviteDeclined,
  battleStarted,
  battleEnded,
  battleWon,
  battleLost,
  battleTied,
  battleRematchRequested,
  tournamentCreated,
  tournamentStarting,
  tournamentRoundStarted,
  tournamentEliminated,
  tournamentWon,
  tournamentUpdate,

  // Gamification & XP
  xpEarned,
  xpMilestone,
  streakAchieved,
  streakAtRisk,
  streakLost,
  dailyRewardAvailable,
  dailyRewardClaimed,
  weeklyChallenge,
  weeklyChallengeComplete,
  questAssigned,
  questProgress,
  questCompleted,
  badgeEarned,
  rankUp,
  seasonReward,

  // System
  systemUpdate,
  maintenanceScheduled,
  securityAlert,
}

enum NotificationPriority {
  critical,
  high,
  normal,
  low,
  silent,
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  static NotificationPreferences? _preferences;

  // ============================================================================
  // COMPATIBILITY WRAPPER METHODS
  // ============================================================================

  /// Compatibility wrapper for showLocalNotification
  /// Shows a local notification directly without requiring userId
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
    Map<String, dynamic>? data,
  }) async {
    final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await _localNotifications.show(
      notificationId,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'general_channel',
          'General',
          channelDescription: 'General notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload ?? (data != null ? jsonEncode(data) : null),
    );
  }

  /// Compatibility wrapper for scheduling daily content notifications
  Future<void> scheduleDailyContentNotifications({
    String? userId,
    List<dynamic>? dailyContent,
  }) async {
    // No-op for compatibility - daily scheduling is handled by BackgroundNotificationScheduler
    // Parameters accepted for API compatibility but not used
  }

  /// Send an exam notification
  Future<void> sendExamNotification({
    required String userId,
    required String examTitle,
    required DateTime examTime,
  }) async {
    await showLocalNotification(
      title: '📝 Exam Reminder',
      body: '$examTitle scheduled for ${examTime.toString().substring(0, 16)}',
      data: {
        'type': 'exam',
        'userId': userId,
        'examTitle': examTitle,
        'examTime': examTime.toIso8601String(),
      },
    );
  }

  // Initialize notification service
  static Future<void> initialize() async {
    // Request permissions
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: true,
      criticalAlert: true,
    );

    // Android notification channels
    const androidChannels = [
      AndroidNotificationChannel(
        'messages',
        'Messages',
        description: 'Group and direct messages',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      ),
      AndroidNotificationChannel(
        'study',
        'Study Reminders',
        description: 'Study sessions and flashcard reminders',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'social',
        'Social',
        description: 'Friend requests, achievements, leaderboard',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'battles',
        'Battles & Tournaments',
        description: 'Battle invites, results, and tournament updates',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      ),
      AndroidNotificationChannel(
        'gamification',
        'Gamification',
        description: 'XP, streaks, quests, badges, and rewards',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'marketplace',
        'Marketplace',
        description: 'Purchases, sales, ratings, and updates',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'system',
        'System',
        description: 'System updates and alerts',
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
      ),
    ];

    // Create channels
    for (var channel in androidChannels) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    // Initialize local notifications
    const androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Load preferences
    _preferences = await NotificationPreferences.load();

    // Listen to FCM messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  // Send notification
  static Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    NotificationPriority priority = NotificationPriority.normal,
  }) async {
    // Check if user has notifications enabled for this type
    if (_preferences != null && !_preferences!.isEnabled(type)) {
      return;
    }

    // Check quiet hours
    if (_preferences != null &&
        _preferences!.isQuietHours() &&
        priority != NotificationPriority.critical) {
      await _scheduleForLater(title, body, type, data, priority);
      return;
    }

    // Check context (don't notify if user is already looking at it)
    if (await _isUserInRelatedScreen(type, data)) {
      return;
    }

    // Send notification
    final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await _localNotifications.show(
      notificationId,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _getChannelId(type),
          _getChannelName(type),
          channelDescription: _getChannelDescription(type),
          importance: _getImportance(priority),
          priority: _getPriority(priority),
          sound: RawResourceAndroidNotificationSound(_getSound(type)),
          enableVibration: _preferences?.vibrationEnabled ?? true,
          playSound: _preferences?.soundEnabled ?? true,
          styleInformation: _getStyleInformation(title, body, type),
          color: _getColor(type),
          largeIcon:
              const DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
        ),
        iOS: DarwinNotificationDetails(
          sound: '${_getSound(type)}.aiff',
          presentAlert: true,
          presentBadge: true,
          presentSound: _preferences?.soundEnabled ?? true,
          categoryIdentifier: type.name,
        ),
      ),
      payload: jsonEncode(data ?? {}),
    );

    // Update badge count
    await _updateBadgeCount();
  }

  // Batch similar notifications
  static Future<void> batchNotifications(
    List<PendingNotification> notifications,
  ) async {
    if (notifications.length == 1) {
      await sendNotification(
        userId: notifications.first.userId,
        title: notifications.first.title,
        body: notifications.first.body,
        type: notifications.first.type,
        data: notifications.first.data,
        priority: notifications.first.priority,
      );
      return;
    }

    // Group by type
    final grouped = <NotificationType, List<PendingNotification>>{};
    for (var notif in notifications) {
      grouped.putIfAbsent(notif.type, () => []).add(notif);
    }

    // Send batched notifications
    for (var entry in grouped.entries) {
      final type = entry.key;
      final items = entry.value;

      await sendNotification(
        userId: items.first.userId,
        title: _getBatchTitle(type, items.length),
        body: _getBatchBody(type, items),
        type: type,
        data: {'batch': true, 'count': items.length},
        priority: _getHighestPriority(items),
      );
    }
  }

  // Cancel notification
  static Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id);
  }

  // Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
  }

  // Update notification preferences
  static Future<void> updatePreferences(NotificationPreferences prefs) async {
    _preferences = prefs;
    await prefs.save();
  }

  // Helper methods
  static String _getChannelId(NotificationType type) {
    switch (type) {
      case NotificationType.groupMessage:
      case NotificationType.directMessage:
      case NotificationType.groupMention:
      case NotificationType.directMention:
        return 'messages';

      case NotificationType.studySessionStarting:
      case NotificationType.studySessionReminder:
      case NotificationType.flashcardDue:
      case NotificationType.quizAvailable:
        return 'study';

      case NotificationType.friendRequest:
      case NotificationType.achievementUnlocked:
      case NotificationType.levelUp:
      case NotificationType.leaderboardUpdate:
        return 'social';

      case NotificationType.systemUpdate:
      case NotificationType.maintenanceScheduled:
      case NotificationType.securityAlert:
        return 'system';

      default:
        return 'default';
    }
  }

  static String _getChannelName(NotificationType type) {
    return _getChannelId(type).capitalize();
  }

  static String _getChannelDescription(NotificationType type) {
    switch (_getChannelId(type)) {
      case 'messages':
        return 'Messages and mentions';
      case 'study':
        return 'Study reminders and flashcards';
      case 'social':
        return 'Social interactions and achievements';
      case 'system':
        return 'System notifications';
      default:
        return 'General notifications';
    }
  }

  static Importance _getImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Importance.max;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.normal:
        return Importance.defaultImportance;
      case NotificationPriority.low:
        return Importance.low;
      case NotificationPriority.silent:
        return Importance.min;
    }
  }

  static Priority _getPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Priority.max;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.normal:
        return Priority.defaultPriority;
      case NotificationPriority.low:
        return Priority.low;
      case NotificationPriority.silent:
        return Priority.min;
    }
  }

  static String _getSound(NotificationType type) {
    switch (type) {
      // Messages
      case NotificationType.groupMessage:
      case NotificationType.directMessage:
        return 'message_received';
      case NotificationType.groupMention:
      case NotificationType.directMention:
        return 'mention';

      // Groups
      case NotificationType.groupInvite:
      case NotificationType.groupJoined:
      case NotificationType.groupMemberJoined:
      case NotificationType.groupMemberLeft:
      case NotificationType.groupRoleChanged:
        return 'notification';

      // Study
      case NotificationType.studySessionStarting:
      case NotificationType.studySessionReminder:
      case NotificationType.flashcardDue:
      case NotificationType.quizAvailable:
        return 'notification';

      // Social
      case NotificationType.friendRequest:
      case NotificationType.friendRequestAccepted:
        return 'notification';
      case NotificationType.achievementUnlocked:
      case NotificationType.badgeEarned:
        return 'achievement';
      case NotificationType.levelUp:
      case NotificationType.rankUp:
        return 'levelup';
      case NotificationType.leaderboardUpdate:
        return 'notification';

      // Content
      case NotificationType.documentShared:
      case NotificationType.pollCreated:
      case NotificationType.eventCreated:
      case NotificationType.eventReminder:
        return 'notification';

      // AI
      case NotificationType.aiTutorReady:
      case NotificationType.aiInsightAvailable:
      case NotificationType.aiSuggestion:
      case NotificationType.aiImageGenerated:
      case NotificationType.aiVideoGenerated:
      case NotificationType.aiGenerationStarted:
        return 'notification';
      case NotificationType.aiGenerationError:
        return 'alert';

      // Marketplace
      case NotificationType.itemPublished:
      case NotificationType.itemPurchased:
      case NotificationType.itemUnlocked:
        return 'achievement';
      case NotificationType.itemComment:
      case NotificationType.itemRating:
      case NotificationType.itemFollowed:
      case NotificationType.itemWishlisted:
      case NotificationType.itemVersionUpdate:
      case NotificationType.itemPriceChanged:
      case NotificationType.creatorNewItem:
      case NotificationType.similarItemsAvailable:
        return 'notification';
      case NotificationType.revenueMilestone:
      case NotificationType.itemTrending:
        return 'achievement';
      case NotificationType.qualityScoreUpdated:
      case NotificationType.itemModerated:
        return 'alert';

      // Battles & Tournaments
      case NotificationType.battleInvite:
      case NotificationType.battleInviteAccepted:
      case NotificationType.battleInviteDeclined:
      case NotificationType.battleStarted:
      case NotificationType.battleRematchRequested:
        return 'alert';
      case NotificationType.battleEnded:
      case NotificationType.battleWon:
      case NotificationType.tournamentWon:
        return 'achievement';
      case NotificationType.battleLost:
      case NotificationType.battleTied:
      case NotificationType.tournamentEliminated:
        return 'notification';
      case NotificationType.tournamentCreated:
      case NotificationType.tournamentStarting:
      case NotificationType.tournamentRoundStarted:
      case NotificationType.tournamentUpdate:
        return 'alert';

      // Gamification & XP
      case NotificationType.xpEarned:
      case NotificationType.xpMilestone:
      case NotificationType.streakAchieved:
      case NotificationType.dailyRewardClaimed:
      case NotificationType.weeklyChallengeComplete:
      case NotificationType.questCompleted:
      case NotificationType.seasonReward:
        return 'achievement';
      case NotificationType.streakAtRisk:
      case NotificationType.streakLost:
        return 'alert';
      case NotificationType.dailyRewardAvailable:
      case NotificationType.weeklyChallenge:
      case NotificationType.questAssigned:
      case NotificationType.questProgress:
        return 'notification';

      // System
      case NotificationType.systemUpdate:
      case NotificationType.maintenanceScheduled:
        return 'system_update';
      case NotificationType.securityAlert:
        return 'alert';

      // Default
      case NotificationType.general:
        return 'notification';
    }
  }

  static Color _getColor(NotificationType type) {
    switch (type) {
      case NotificationType.groupMessage:
      case NotificationType.directMessage:
        return const Color(0xFF6366F1); // Primary gradient color
      case NotificationType.achievementUnlocked:
        return const Color(0xFFFBBF24); // Gold
      case NotificationType.securityAlert:
        return const Color(0xFFEF4444); // Red
      default:
        return const Color(0xFF6366F1);
    }
  }

  static StyleInformation _getStyleInformation(
    String title,
    String body,
    NotificationType type,
  ) {
    return BigTextStyleInformation(
      body,
      htmlFormatBigText: true,
      contentTitle: title,
      htmlFormatContentTitle: true,
      summaryText: _getSummaryText(type),
      htmlFormatSummaryText: false,
    );
  }

  static String _getSummaryText(NotificationType type) {
    switch (type) {
      case NotificationType.groupMessage:
        return 'Group Message';
      case NotificationType.directMessage:
        return 'Direct Message';
      case NotificationType.achievementUnlocked:
        return 'Achievement';
      default:
        return 'FLAIRE';
    }
  }

  static String _getBatchTitle(NotificationType type, int count) {
    switch (type) {
      case NotificationType.groupMessage:
        return '$count new group messages';
      case NotificationType.directMessage:
        return '$count new messages';
      case NotificationType.achievementUnlocked:
        return '$count achievements unlocked';
      default:
        return '$count new notifications';
    }
  }

  static String _getBatchBody(
    NotificationType type,
    List<PendingNotification> items,
  ) {
    return items.take(3).map((n) => n.body).join('\n');
  }

  static NotificationPriority _getHighestPriority(
    List<PendingNotification> items,
  ) {
    var highest = NotificationPriority.silent;
    for (var item in items) {
      if (item.priority.index > highest.index) {
        highest = item.priority;
      }
    }
    return highest;
  }

  static Future<bool> _isUserInRelatedScreen(
    NotificationType type,
    Map<String, dynamic>? data,
  ) async {
    // Check if user is currently viewing the content this notification is about
    if (data == null) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentScreen = prefs.getString('current_screen');

      if (currentScreen == null) return false;

      // Check if notification is about current screen
      switch (type) {
        case NotificationType.groupMessage:
        case NotificationType.groupMention:
          final groupId = data['groupId'] as String?;
          return currentScreen == 'group_chat' &&
              prefs.getString('current_group_id') == groupId;

        case NotificationType.directMessage:
        case NotificationType.directMention:
          final chatId = data['chatId'] as String?;
          return currentScreen == 'chat' &&
              prefs.getString('current_chat_id') == chatId;

        case NotificationType.flashcardDue:
          return currentScreen == 'flashcard_session';

        case NotificationType.studySessionStarting:
        case NotificationType.studySessionReminder:
          final sessionId = data['sessionId'] as String?;
          return currentScreen == 'study_session' &&
              prefs.getString('current_session_id') == sessionId;

        default:
          return false;
      }
    } catch (e) {
      return false;
    }
  }

  static Future<void> _scheduleForLater(
    String title,
    String body,
    NotificationType type,
    Map<String, dynamic>? data,
    NotificationPriority priority,
  ) async {
    if (_preferences == null) return;

    // Calculate when to show notification (after quiet hours end)
    final now = DateTime.now();
    final quietEnd = _preferences!.quietHoursEnd;

    if (quietEnd == null) return;

    // Calculate scheduled time
    DateTime scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      quietEnd.hour,
      quietEnd.minute,
    );

    // If quiet hours end is before current time, schedule for tomorrow
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    // Schedule the notification
    await _localNotifications.zonedSchedule(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      _convertToTZDateTime(scheduledTime),
      NotificationDetails(
        android: AndroidNotificationDetails(
          _getChannelId(type),
          _getChannelName(type),
          channelDescription: _getChannelDescription(type),
          importance: _getImportance(priority),
          priority: _getPriority(priority),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: jsonEncode(data ?? {}),
    );
  }

  static Future<void> _updateBadgeCount() async {
    try {
      // Get current badge count from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      int currentBadgeCount = prefs.getInt('notification_badge_count') ?? 0;

      // Increment badge count
      currentBadgeCount++;
      await prefs.setInt('notification_badge_count', currentBadgeCount);

      // Update badge on iOS using flutter_app_badger or similar
      // For now, just store the count - actual badge update would need platform-specific plugin
    } catch (e) {
      // Silently fail badge update
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    if (response.payload == null) return;

    try {
      final data = jsonDecode(response.payload!);
      final type = data['type'] as String?;

      if (type == null) return;

      // Navigate based on notification type
      final notificationType = NotificationType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => NotificationType.systemUpdate,
      );

      _navigateToScreen(notificationType, data);
    } catch (e) {
      // Failed to parse or navigate
    }
  }

  static void _navigateToScreen(
    NotificationType type,
    Map<String, dynamic> data,
  ) {
    // Store navigation intent for the app to handle
    SharedPreferences.getInstance().then((prefs) {
      switch (type) {
        case NotificationType.groupMessage:
        case NotificationType.groupMention:
          final groupId = data['groupId'] as String?;
          if (groupId != null) {
            prefs.setString('pending_navigation', 'group_chat');
            prefs.setString('pending_group_id', groupId);
          }
          break;

        case NotificationType.directMessage:
        case NotificationType.directMention:
          final chatId = data['chatId'] as String?;
          if (chatId != null) {
            prefs.setString('pending_navigation', 'chat');
            prefs.setString('pending_chat_id', chatId);
          }
          break;

        case NotificationType.flashcardDue:
          final subjectId = data['subjectId'] as String?;
          prefs.setString('pending_navigation', 'flashcard_session');
          if (subjectId != null) {
            prefs.setString('pending_subject_id', subjectId);
          }
          break;

        case NotificationType.studySessionStarting:
        case NotificationType.studySessionReminder:
          final sessionId = data['sessionId'] as String?;
          prefs.setString('pending_navigation', 'study_session');
          if (sessionId != null) {
            prefs.setString('pending_session_id', sessionId);
          }
          break;

        case NotificationType.friendRequest:
          final userId = data['userId'] as String?;
          prefs.setString('pending_navigation', 'friends');
          if (userId != null) {
            prefs.setString('pending_user_id', userId);
          }
          break;

        case NotificationType.friendRequestAccepted:
          final userId = data['userId'] as String?;
          prefs.setString('pending_navigation', 'friends');
          if (userId != null) {
            prefs.setString('pending_user_id', userId);
          }
          break;

        case NotificationType.achievementUnlocked:
          final achievementId = data['achievementId'] as String?;
          prefs.setString('pending_navigation', 'achievements');
          if (achievementId != null) {
            prefs.setString('pending_achievement_id', achievementId);
          }
          break;

        case NotificationType.levelUp:
          prefs.setString('pending_navigation', 'profile');
          prefs.setString('pending_show_level_up', 'true');
          break;

        case NotificationType.leaderboardUpdate:
          prefs.setString('pending_navigation', 'leaderboard');
          break;

        case NotificationType.documentShared:
          final documentId = data['documentId'] as String?;
          prefs.setString('pending_navigation', 'documents');
          if (documentId != null) {
            prefs.setString('pending_document_id', documentId);
          }
          break;

        case NotificationType.pollCreated:
          final pollId = data['pollId'] as String?;
          final groupId = data['groupId'] as String?;
          prefs.setString('pending_navigation', 'poll');
          if (pollId != null) prefs.setString('pending_poll_id', pollId);
          if (groupId != null) prefs.setString('pending_group_id', groupId);
          break;

        case NotificationType.eventCreated:
        case NotificationType.eventReminder:
          final eventId = data['eventId'] as String?;
          prefs.setString('pending_navigation', 'events');
          if (eventId != null) {
            prefs.setString('pending_event_id', eventId);
          }
          break;

        case NotificationType.aiTutorReady:
        case NotificationType.aiInsightAvailable:
        case NotificationType.aiSuggestion:
          prefs.setString('pending_navigation', 'ai_tutor');
          final insightId = data['insightId'] as String?;
          if (insightId != null) {
            prefs.setString('pending_insight_id', insightId);
          }
          break;

        case NotificationType.groupInvite:
          final groupId = data['groupId'] as String?;
          prefs.setString('pending_navigation', 'group_invite');
          if (groupId != null) {
            prefs.setString('pending_group_id', groupId);
          }
          break;

        case NotificationType.groupJoined:
        case NotificationType.groupMemberJoined:
        case NotificationType.groupMemberLeft:
        case NotificationType.groupRoleChanged:
          final groupId = data['groupId'] as String?;
          prefs.setString('pending_navigation', 'groups');
          if (groupId != null) {
            prefs.setString('pending_group_id', groupId);
          }
          break;

        case NotificationType.quizAvailable:
          final quizId = data['quizId'] as String?;
          prefs.setString('pending_navigation', 'quiz');
          if (quizId != null) {
            prefs.setString('pending_quiz_id', quizId);
          }
          break;

        case NotificationType.systemUpdate:
        case NotificationType.maintenanceScheduled:
        case NotificationType.securityAlert:
          prefs.setString('pending_navigation', 'settings');
          prefs.setString('pending_show_system_info', 'true');
          break;

        case NotificationType.aiImageGenerated:
        case NotificationType.aiVideoGenerated:
        case NotificationType.aiGenerationStarted:
        case NotificationType.aiGenerationError:
          final mediaPath = data['imagePath'] ?? data['videoPath'];
          prefs.setString('pending_navigation', 'ai_chat');
          if (mediaPath != null) {
            prefs.setString('pending_media_path', mediaPath);
          }
          break;

        // Marketplace notifications
        case NotificationType.itemPublished:
        case NotificationType.itemPurchased:
        case NotificationType.itemUnlocked:
        case NotificationType.itemComment:
        case NotificationType.itemRating:
        case NotificationType.itemFollowed:
        case NotificationType.itemWishlisted:
        case NotificationType.itemVersionUpdate:
        case NotificationType.itemPriceChanged:
        case NotificationType.creatorNewItem:
        case NotificationType.similarItemsAvailable:
          final itemId = data['itemId'] as String?;
          prefs.setString('pending_navigation', 'marketplace_item');
          if (itemId != null) {
            prefs.setString('pending_item_id', itemId);
          }
          break;

        case NotificationType.revenueMilestone:
          prefs.setString('pending_navigation', 'marketplace_earnings');
          break;

        case NotificationType.qualityScoreUpdated:
        case NotificationType.itemModerated:
          final itemId = data['itemId'] as String?;
          prefs.setString('pending_navigation', 'marketplace_my_items');
          if (itemId != null) {
            prefs.setString('pending_item_id', itemId);
          }
          break;

        case NotificationType.itemTrending:
          final itemId = data['itemId'] as String?;
          prefs.setString('pending_navigation', 'marketplace_trending');
          if (itemId != null) {
            prefs.setString('pending_item_id', itemId);
          }
          break;

        // Battle notifications
        case NotificationType.battleInvite:
        case NotificationType.battleInviteAccepted:
        case NotificationType.battleInviteDeclined:
        case NotificationType.battleStarted:
        case NotificationType.battleEnded:
        case NotificationType.battleWon:
        case NotificationType.battleLost:
        case NotificationType.battleTied:
        case NotificationType.battleRematchRequested:
          final battleId = data['battleId'] as String?;
          prefs.setString('pending_navigation', 'battle');
          if (battleId != null) {
            prefs.setString('pending_battle_id', battleId);
          }
          break;

        // Tournament notifications
        case NotificationType.tournamentCreated:
        case NotificationType.tournamentStarting:
        case NotificationType.tournamentRoundStarted:
        case NotificationType.tournamentEliminated:
        case NotificationType.tournamentWon:
        case NotificationType.tournamentUpdate:
          final tournamentId = data['tournamentId'] as String?;
          prefs.setString('pending_navigation', 'tournament');
          if (tournamentId != null) {
            prefs.setString('pending_tournament_id', tournamentId);
          }
          break;

        // Gamification notifications
        case NotificationType.xpEarned:
        case NotificationType.xpMilestone:
        case NotificationType.rankUp:
        case NotificationType.seasonReward:
          prefs.setString('pending_navigation', 'profile');
          prefs.setString('pending_show_xp', 'true');
          break;

        case NotificationType.streakAchieved:
        case NotificationType.streakAtRisk:
        case NotificationType.streakLost:
          prefs.setString('pending_navigation', 'streak');
          break;

        case NotificationType.dailyRewardAvailable:
        case NotificationType.dailyRewardClaimed:
          prefs.setString('pending_navigation', 'daily_rewards');
          break;

        case NotificationType.weeklyChallenge:
        case NotificationType.weeklyChallengeComplete:
          final challengeId = data['challengeId'] as String?;
          prefs.setString('pending_navigation', 'challenges');
          if (challengeId != null) {
            prefs.setString('pending_challenge_id', challengeId);
          }
          break;

        case NotificationType.questAssigned:
        case NotificationType.questProgress:
        case NotificationType.questCompleted:
          final questId = data['questId'] as String?;
          prefs.setString('pending_navigation', 'quests');
          if (questId != null) {
            prefs.setString('pending_quest_id', questId);
          }
          break;

        case NotificationType.badgeEarned:
          final badgeId = data['badgeId'] as String?;
          prefs.setString('pending_navigation', 'badges');
          if (badgeId != null) {
            prefs.setString('pending_badge_id', badgeId);
          }
          break;

        case NotificationType.general:
          // General notifications don't navigate anywhere specific
          break;
      }
    });
  }

  // Helper to convert DateTime to TZDateTime for scheduling
  static tz.TZDateTime _convertToTZDateTime(DateTime dateTime) {
    // Using local timezone
    final location = tz.local;
    return tz.TZDateTime.from(dateTime, location);
  }

  // Clear badge count (call this when user opens notifications)
  static Future<void> clearBadgeCount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notification_badge_count', 0);

    // Badge clearing would be handled by platform-specific plugin if available
  }

  // Get current badge count
  static Future<int> getBadgeCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('notification_badge_count') ?? 0;
  }

  // Handle pending navigation (call this in main app initialization)
  static Future<Map<String, String>?> getPendingNavigation() async {
    final prefs = await SharedPreferences.getInstance();
    final navigationType = prefs.getString('pending_navigation');

    if (navigationType == null) return null;

    final pendingData = <String, String>{
      'type': navigationType,
    };

    // Get all pending keys
    final keys = prefs.getKeys().where((k) => k.startsWith('pending_'));
    for (var key in keys) {
      final value = prefs.getString(key);
      if (value != null) {
        pendingData[key.replaceFirst('pending_', '')] = value;
      }
    }

    // Clear pending navigation
    for (var key in keys) {
      await prefs.remove(key);
    }

    return pendingData;
  }

  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    // Handle FCM message when app is in foreground
    await sendNotification(
      userId: 'current_user',
      title: message.notification?.title ?? '',
      body: message.notification?.body ?? '',
      type: NotificationType.values.byName(
        message.data['type'] ?? 'systemUpdate',
      ),
      data: message.data,
    );
  }

  static Future<void> _handleBackgroundMessage(RemoteMessage message) async {
    // Handle when user taps notification while app in background
    _onNotificationTap(NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      payload: jsonEncode(message.data),
    ));
  }

  // AI Generation Notifications
  static Future<void> notifyImageGenerated(String imagePath) async {
    await sendNotification(
      userId: 'system',
      title: '🎨 Image Generated!',
      body: 'Your AI-generated image is ready to view',
      type: NotificationType.aiImageGenerated,
      data: {'imagePath': imagePath},
      priority: NotificationPriority.high,
    );
  }

  static Future<void> notifyVideoGenerated(String videoPath) async {
    await sendNotification(
      userId: 'system',
      title: '🎥 Video Generated!',
      body: 'Your AI-generated video is ready to watch',
      type: NotificationType.aiVideoGenerated,
      data: {'videoPath': videoPath},
      priority: NotificationPriority.high,
    );
  }

  static Future<void> notifyGenerationStarted(String type) async {
    await sendNotification(
      userId: 'system',
      title: '⏳ Generating $type...',
      body: 'This may take a few minutes. We\'ll notify you when done.',
      type: NotificationType.aiGenerationStarted,
      priority: NotificationPriority.normal,
    );
  }

  static Future<void> notifyGenerationError(String error) async {
    await sendNotification(
      userId: 'system',
      title: '❌ Generation Failed',
      body: 'Unable to generate content: $error',
      type: NotificationType.aiGenerationError,
      priority: NotificationPriority.high,
    );
  }

  // ============================================================================
  // A+ GRADE: INTELLIGENT FSRS-BASED REVIEW SCHEDULING
  // ============================================================================

  /// Schedule optimal review reminders based on FSRS retrievability
  ///
  /// Notifies users at optimal times when:
  /// - Cards are about to become due
  /// - Retrievability is dropping below target
  /// - It's the best time to study (based on user patterns)
  static Future<void> scheduleOptimalReviewReminders({
    required String userId,
    required List<CardReviewInfo> dueCards,
    Duration? preferredStudyWindow,
  }) async {
    if (dueCards.isEmpty) return;

    // Group cards by urgency
    final criticalCards = <CardReviewInfo>[];
    final urgentCards = <CardReviewInfo>[];
    final normalCards = <CardReviewInfo>[];

    for (final card in dueCards) {
      if (card.retrievability < 0.7) {
        criticalCards.add(card);
      } else if (card.retrievability < 0.85) {
        urgentCards.add(card);
      } else {
        normalCards.add(card);
      }
    }

    // Schedule notifications based on urgency
    if (criticalCards.isNotEmpty) {
      await _scheduleUrgentReviewNotification(
        userId: userId,
        cardCount: criticalCards.length,
        avgRetrievability: _averageRetrievability(criticalCards),
        priority: NotificationPriority.high,
      );
    }

    if (urgentCards.isNotEmpty && criticalCards.isEmpty) {
      await _scheduleUrgentReviewNotification(
        userId: userId,
        cardCount: urgentCards.length,
        avgRetrievability: _averageRetrievability(urgentCards),
        priority: NotificationPriority.normal,
      );
    }

    // Schedule batch notification for optimal study time
    final totalDueCount = dueCards.length;
    if (totalDueCount > 0) {
      await _scheduleOptimalTimeNotification(
        userId: userId,
        cardCount: totalDueCount,
        preferredWindow: preferredStudyWindow,
      );
    }
  }

  /// Schedule a notification for urgent reviews
  static Future<void> _scheduleUrgentReviewNotification({
    required String userId,
    required int cardCount,
    required double avgRetrievability,
    NotificationPriority priority = NotificationPriority.high,
  }) async {
    final retentionPct = (avgRetrievability * 100).toInt();
    final emoji = retentionPct < 70 ? '🚨' : '⚠️';

    await sendNotification(
      userId: userId,
      title: '$emoji $cardCount cards need review!',
      body:
          'Average retention: $retentionPct%. Review now to prevent forgetting.',
      type: NotificationType.flashcardDue,
      priority: priority,
      data: {
        'cardCount': cardCount,
        'avgRetrievability': avgRetrievability,
        'urgency': 'high',
      },
    );
  }

  /// Schedule notification for optimal study time
  static Future<void> _scheduleOptimalTimeNotification({
    required String userId,
    required int cardCount,
    Duration? preferredWindow,
  }) async {
    // Calculate optimal study time (default: 30 minutes from now if no preference)
    final studyTime = preferredWindow != null
        ? DateTime.now().add(preferredWindow)
        : _calculateOptimalStudyTime();

    final scheduledTime = _convertToTZDateTime(studyTime);

    // Only schedule if it's in the future
    if (scheduledTime.isAfter(tz.TZDateTime.now(tz.local))) {
      await _localNotifications.zonedSchedule(
        'study_reminder_${DateTime.now().millisecondsSinceEpoch}'.hashCode,
        '📚 Time to study!',
        '$cardCount cards are ready for review. Just 10 minutes helps!',
        scheduledTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'study',
            'Study Reminders',
            channelDescription: 'Study sessions and flashcard reminders',
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(
              '$cardCount cards are ready for review. Studying for just 10 minutes now will significantly boost your retention!',
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: jsonEncode({
          'type': NotificationType.flashcardDue.name,
          'cardCount': cardCount,
        }),
      );
    }
  }

  /// Calculate optimal study time based on typical patterns
  static DateTime _calculateOptimalStudyTime() {
    final now = DateTime.now();
    final hour = now.hour;

    // Morning study window: 8-10 AM
    if (hour < 8) {
      return DateTime(now.year, now.month, now.day, 8, 30);
    }
    // Evening study window: 7-9 PM
    if (hour < 19) {
      return DateTime(now.year, now.month, now.day, 19, 30);
    }
    // Next morning
    return DateTime(now.year, now.month, now.day + 1, 8, 30);
  }

  /// Schedule streak protection notification
  static Future<void> scheduleStreakProtection({
    required String userId,
    required int currentStreak,
    required DateTime lastStudyTime,
  }) async {
    final hoursSinceStudy = DateTime.now().difference(lastStudyTime).inHours;

    // Warn at 20 hours
    if (hoursSinceStudy >= 20 && hoursSinceStudy < 22) {
      await sendNotification(
        userId: userId,
        title: '⚡ Your $currentStreak-day streak is at risk!',
        body:
            'Study just 5 cards in the next 4 hours to keep your streak alive!',
        type: NotificationType.streakAtRisk,
        priority: NotificationPriority.high,
        data: {
          'currentStreak': currentStreak,
          'hoursRemaining': 24 - hoursSinceStudy,
        },
      );
    }
    // Final warning at 22 hours
    else if (hoursSinceStudy >= 22 && hoursSinceStudy < 24) {
      await sendNotification(
        userId: userId,
        title: '🚨 FINAL WARNING: Streak ending soon!',
        body:
            'Only ${24 - hoursSinceStudy} hours left! Review 1 card to save your $currentStreak-day streak!',
        type: NotificationType.streakAtRisk,
        priority: NotificationPriority.critical,
        data: {
          'currentStreak': currentStreak,
          'hoursRemaining': 24 - hoursSinceStudy,
          'urgent': true,
        },
      );
    }
  }

  /// Schedule batch notification for daily review summary
  static Future<void> scheduleDailyReviewSummary({
    required String userId,
    required int cardsReviewed,
    required int cardsCorrect,
    required double avgRetention,
    required int newCardsLearned,
  }) async {
    final accuracy =
        cardsReviewed > 0 ? ((cardsCorrect / cardsReviewed) * 100).toInt() : 0;

    String message;
    String emoji;

    if (accuracy >= 90) {
      emoji = '🌟';
      message =
          'Outstanding! $accuracy% accuracy with $cardsReviewed cards reviewed.';
    } else if (accuracy >= 75) {
      emoji = '✨';
      message = 'Great work! $accuracy% accuracy. Keep it up!';
    } else if (accuracy >= 60) {
      emoji = '💪';
      message = '$accuracy% accuracy. Consider reviewing difficult cards more.';
    } else {
      emoji = '📖';
      message = 'You\'re learning! Focus on fewer new cards tomorrow.';
    }

    if (newCardsLearned > 0) {
      message += '\n+$newCardsLearned new cards added!';
    }

    await sendNotification(
      userId: userId,
      title: '$emoji Daily Study Summary',
      body: message,
      type: NotificationType.studySessionReminder,
      priority: NotificationPriority.normal,
      data: {
        'cardsReviewed': cardsReviewed,
        'cardsCorrect': cardsCorrect,
        'accuracy': accuracy,
        'avgRetention': avgRetention,
        'newCardsLearned': newCardsLearned,
      },
    );
  }

  /// Schedule workload prediction notification
  static Future<void> scheduleWorkloadPrediction({
    required String userId,
    required Map<DateTime, int> forecastedReviews,
  }) async {
    // Find days with heavy workload (>50 cards)
    final heavyDays =
        forecastedReviews.entries.where((e) => e.value > 50).take(3).toList();

    if (heavyDays.isNotEmpty) {
      final dayNames = heavyDays.map((e) {
        final diff = e.key.difference(DateTime.now()).inDays;
        if (diff == 0) return 'Today';
        if (diff == 1) return 'Tomorrow';
        return _weekdayName(e.key.weekday);
      }).join(', ');

      await sendNotification(
        userId: userId,
        title: '📊 Heavy review days ahead',
        body:
            'Expect 50+ reviews on: $dayNames. Study extra cards today to balance workload.',
        type: NotificationType.studySessionReminder,
        priority: NotificationPriority.normal,
        data: {
          'forecast':
              forecastedReviews.map((k, v) => MapEntry(k.toIso8601String(), v)),
        },
      );
    }
  }

  static String _weekdayName(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[weekday - 1];
  }

  static double _averageRetrievability(List<CardReviewInfo> cards) {
    if (cards.isEmpty) return 1.0;
    return cards.map((c) => c.retrievability).reduce((a, b) => a + b) /
        cards.length;
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Handle FCM message when app is terminated
  // This must be a top-level function
}

class NotificationPreferences {
  final Map<NotificationType, bool> enabledTypes;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool badgeEnabled;
  final TimeOfDay? quietHoursStart;
  final TimeOfDay? quietHoursEnd;
  final bool batchSimilarNotifications;
  final Duration batchWindow;

  NotificationPreferences({
    Map<NotificationType, bool>? enabledTypes,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.badgeEnabled = true,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.batchSimilarNotifications = true,
    this.batchWindow = const Duration(minutes: 5),
  }) : enabledTypes = enabledTypes ??
            {for (var type in NotificationType.values) type: true};

  bool isEnabled(NotificationType type) => enabledTypes[type] ?? true;

  bool isQuietHours() {
    if (quietHoursStart == null || quietHoursEnd == null) return false;

    final now = TimeOfDay.now();
    final start = quietHoursStart!;
    final end = quietHoursEnd!;

    if (start.hour < end.hour) {
      return now.hour >= start.hour && now.hour < end.hour;
    } else {
      return now.hour >= start.hour || now.hour < end.hour;
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notification_prefs', jsonEncode(toJson()));
  }

  static Future<NotificationPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('notification_prefs');
    if (json == null) return NotificationPreferences();
    return NotificationPreferences.fromJson(jsonDecode(json));
  }

  Map<String, dynamic> toJson() {
    return {
      'enabledTypes': enabledTypes.map((k, v) => MapEntry(k.name, v)),
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'badgeEnabled': badgeEnabled,
      'quietHoursStart': quietHoursStart != null
          ? '${quietHoursStart!.hour}:${quietHoursStart!.minute}'
          : null,
      'quietHoursEnd': quietHoursEnd != null
          ? '${quietHoursEnd!.hour}:${quietHoursEnd!.minute}'
          : null,
      'batchSimilarNotifications': batchSimilarNotifications,
      'batchWindowMinutes': batchWindow.inMinutes,
    };
  }

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      enabledTypes: (json['enabledTypes'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(NotificationType.values.byName(k), v as bool),
      ),
      soundEnabled: json['soundEnabled'] as bool,
      vibrationEnabled: json['vibrationEnabled'] as bool,
      badgeEnabled: json['badgeEnabled'] as bool,
      quietHoursStart: json['quietHoursStart'] != null
          ? _parseTimeOfDay(json['quietHoursStart'] as String)
          : null,
      quietHoursEnd: json['quietHoursEnd'] != null
          ? _parseTimeOfDay(json['quietHoursEnd'] as String)
          : null,
      batchSimilarNotifications: json['batchSimilarNotifications'] as bool,
      batchWindow: Duration(minutes: json['batchWindowMinutes'] as int),
    );
  }

  static TimeOfDay _parseTimeOfDay(String time) {
    final parts = time.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}

class PendingNotification {
  final String userId;
  final String title;
  final String body;
  final NotificationType type;
  final Map<String, dynamic>? data;
  final NotificationPriority priority;
  final DateTime timestamp;

  PendingNotification({
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.data,
    this.priority = NotificationPriority.normal,
    required this.timestamp,
  });
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}

/// Information about a card's review status for notification scheduling
class CardReviewInfo {
  final String cardId;
  final String deckId;
  final DateTime dueDate;
  final double retrievability;
  final double stability;
  final int lapses;
  final bool isLeech;

  CardReviewInfo({
    required this.cardId,
    required this.deckId,
    required this.dueDate,
    required this.retrievability,
    this.stability = 0,
    this.lapses = 0,
    this.isLeech = false,
  });

  /// Check if card is overdue
  bool get isOverdue => dueDate.isBefore(DateTime.now());

  /// Get urgency score (lower = more urgent)
  double get urgencyScore => retrievability * (isLeech ? 0.5 : 1.0);

  /// Get priority for sorting
  int get priority {
    if (retrievability < 0.7) return 0; // Critical
    if (retrievability < 0.85) return 1; // Urgent
    if (isOverdue) return 2; // Due
    return 3; // Normal
  }
}

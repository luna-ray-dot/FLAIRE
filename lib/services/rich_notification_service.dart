import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../services/enhanced_analytics_service.dart';
import '../services/error_tracking_service.dart';

/// Rich notification service with images, actions, and advanced features
class RichNotificationService {
  static final RichNotificationService _instance =
      RichNotificationService._internal();
  factory RichNotificationService() => _instance;
  RichNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final EnhancedAnalyticsService _analytics = EnhancedAnalyticsService();
  final ErrorTrackingService _errorTracking = ErrorTrackingService();

  /// Initialize rich notifications with action categories
  Future<void> initialize() async {
    try {
      // Android initialization
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization with categories for actions
      final iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        notificationCategories: [
          // Study session actions
          DarwinNotificationCategory(
            'STUDY_SESSION',
            actions: [
              DarwinNotificationAction.plain('start', 'Start Now'),
              DarwinNotificationAction.plain('snooze_15', 'Snooze 15 min'),
              DarwinNotificationAction.plain('dismiss', 'Dismiss'),
            ],
          ),

          // Achievement actions
          DarwinNotificationCategory(
            'ACHIEVEMENT',
            actions: [
              DarwinNotificationAction.plain('view', 'View Achievement'),
              DarwinNotificationAction.plain('share', 'Share'),
            ],
          ),

          // Flashcard reminder actions
          DarwinNotificationCategory(
            'FLASHCARD_DUE',
            actions: [
              DarwinNotificationAction.plain('study', 'Study Now'),
              DarwinNotificationAction.plain('later', 'Remind Later'),
              DarwinNotificationAction.plain('skip', 'Skip Today'),
            ],
          ),

          // Battle invitation actions
          DarwinNotificationCategory(
            'BATTLE_INVITE',
            actions: [
              DarwinNotificationAction.plain('accept', 'Accept Challenge'),
              DarwinNotificationAction.plain('decline', 'Decline'),
            ],
          ),

          // Friend request actions
          DarwinNotificationCategory(
            'FRIEND_REQUEST',
            actions: [
              DarwinNotificationAction.plain('accept', 'Accept'),
              DarwinNotificationAction.plain('decline', 'Decline'),
            ],
          ),
        ],
      );

      await _notifications.initialize(
        InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );

      // Create Android notification channels with rich features
      await _createAndroidChannels();
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Initializing rich notifications',
        category: 'notifications',
      );
    }
  }

  /// Create Android notification channels
  Future<void> _createAndroidChannels() async {
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin == null) return;

    // Study reminders channel with custom sound
    await androidPlugin.createNotificationChannel(
      AndroidNotificationChannel(
        'study_reminders',
        'Study Reminders',
        description: 'Notifications for study sessions and flashcards',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
        sound: const RawResourceAndroidNotificationSound('study_bell'),
      ),
    );

    // Achievements channel with custom sound
    await androidPlugin.createNotificationChannel(
      AndroidNotificationChannel(
        'achievements',
        'Achievements',
        description: 'Achievement unlock notifications',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 200, 100, 200, 100, 200]),
        sound: RawResourceAndroidNotificationSound('achievement_unlock'),
      ),
    );

    // Battles channel
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'battles',
        'Battles',
        description: 'Battle invitations and results',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound('battle_horn'),
      ),
    );

    // Social channel
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'social',
        'Social',
        description: 'Friend requests and social interactions',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );

    // Streak reminders channel
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'streak_reminders',
        'Streak Reminders',
        description: 'Daily streak maintenance reminders',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('streak_alert'),
      ),
    );
  }

  /// Send rich notification with image
  Future<void> sendNotificationWithImage({
    required int id,
    required String title,
    required String body,
    required String imageUrl,
    String? category,
    Map<String, String>? payload,
    List<AndroidNotificationAction>? actions,
  }) async {
    try {
      // Download image
      final imagePath = await _downloadImage(imageUrl);

      if (imagePath == null) {
        // Fallback to regular notification if image download fails
        await sendRichNotification(
          id: id,
          title: title,
          body: body,
          category: category,
          payload: payload,
          actions: actions,
        );
        return;
      }

      // Android big picture style
      final androidDetails = AndroidNotificationDetails(
        category ?? 'default',
        _getCategoryName(category ?? 'default'),
        channelDescription: _getCategoryDescription(category ?? 'default'),
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigPictureStyleInformation(
          FilePathAndroidBitmap(imagePath),
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          contentTitle: title,
          summaryText: body,
          htmlFormatContentTitle: true,
          htmlFormatSummaryText: true,
        ),
        actions: actions,
      );

      // iOS with attachment
      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        categoryIdentifier: category,
        attachments: [DarwinNotificationAttachment(imagePath)],
      );

      await _notifications.show(
        id,
        title,
        body,
        NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        ),
        payload: payload != null ? _encodePayload(payload) : null,
      );

      // Track notification sent
      await _analytics.trackScreenView(
          'Rich Notification Sent', 'RichNotificationService');
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Sending rich notification with image',
        category: 'notifications',
      );
    }
  }

  /// Send rich notification with actions
  Future<void> sendRichNotification({
    required int id,
    required String title,
    required String body,
    String? category,
    Map<String, String>? payload,
    List<AndroidNotificationAction>? actions,
    Color? color,
    String? sound,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        category ?? 'default',
        _getCategoryName(category ?? 'default'),
        channelDescription: _getCategoryDescription(category ?? 'default'),
        importance: Importance.high,
        priority: Priority.high,
        color: color ?? const Color(0xFF6366F1),
        sound:
            sound != null ? RawResourceAndroidNotificationSound(sound) : null,
        largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        styleInformation: BigTextStyleInformation(
          body,
          htmlFormatBigText: true,
          contentTitle: title,
          htmlFormatContentTitle: true,
        ),
        actions: actions,
      );

      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: sound != null ? '$sound.aiff' : null,
        categoryIdentifier: category,
      );

      await _notifications.show(
        id,
        title,
        body,
        NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        ),
        payload: payload != null ? _encodePayload(payload) : null,
      );
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Sending rich notification',
        category: 'notifications',
      );
    }
  }

  /// Send achievement unlock notification with image and actions
  Future<void> sendAchievementNotification({
    required String achievementId,
    required String achievementName,
    required String description,
    required int pointsEarned,
    required String imageUrl,
  }) async {
    await sendNotificationWithImage(
      id: achievementId.hashCode,
      title: '🏆 Achievement Unlocked!',
      body: '$achievementName (+$pointsEarned pts)\n$description',
      imageUrl: imageUrl,
      category: 'ACHIEVEMENT',
      payload: {
        'type': 'achievement',
        'achievementId': achievementId,
      },
      actions: [
        const AndroidNotificationAction(
          'view',
          'View Achievement',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'share',
          'Share',
          showsUserInterface: true,
        ),
      ],
    );
  }

  /// Send study reminder with actions
  Future<void> sendStudyReminder({
    required String deckId,
    required String deckName,
    required int cardsCount,
  }) async {
    await sendRichNotification(
      id: deckId.hashCode,
      title: '📚 Time to Study!',
      body: '$deckName ($cardsCount cards)',
      category: 'FLASHCARD_DUE',
      payload: {
        'type': 'study_reminder',
        'deckId': deckId,
      },
      actions: [
        const AndroidNotificationAction(
          'study',
          'Study Now',
          showsUserInterface: true,
          icon: DrawableResourceAndroidBitmap('@drawable/ic_study'),
        ),
        const AndroidNotificationAction(
          'later',
          'Remind in 1 hour',
        ),
        const AndroidNotificationAction(
          'skip',
          'Skip Today',
        ),
      ],
      color: const Color(0xFF6366F1),
      sound: 'study_bell',
    );
  }

  /// Send streak reminder
  Future<void> sendStreakReminder({
    required int currentStreak,
    required bool isAboutToBreak,
  }) async {
    final title = isAboutToBreak
        ? '🔥 Don\'t Break Your Streak!'
        : '🌟 Keep Your Streak Going!';

    final body = isAboutToBreak
        ? 'You\'re on a $currentStreak day streak! Study now to keep it alive.'
        : 'Maintain your $currentStreak day streak with just 5 minutes of study.';

    await sendRichNotification(
      id: 'streak_reminder'.hashCode,
      title: title,
      body: body,
      category: 'streak_reminders',
      payload: {
        'type': 'streak_reminder',
        'currentStreak': currentStreak.toString(),
      },
      actions: [
        const AndroidNotificationAction(
          'study',
          'Study Now',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'later',
          'Later',
        ),
      ],
      color: const Color(0xFFFB923C), // Orange for urgency
      sound: 'streak_alert',
    );
  }

  /// Send battle invitation
  Future<void> sendBattleInvitation({
    required String battleId,
    required String opponentName,
    required String subject,
  }) async {
    await sendRichNotification(
      id: battleId.hashCode,
      title: '⚔️ Battle Challenge!',
      body: '$opponentName challenges you to a $subject battle!',
      category: 'BATTLE_INVITE',
      payload: {
        'type': 'battle_invite',
        'battleId': battleId,
      },
      actions: [
        const AndroidNotificationAction(
          'accept',
          'Accept Challenge',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'decline',
          'Decline',
        ),
      ],
      color: const Color(0xFFEF4444), // Red for battle
      sound: 'battle_horn',
    );
  }

  /// Send friend request notification
  Future<void> sendFriendRequest({
    required String userId,
    required String userName,
    required String? userAvatarUrl,
  }) async {
    if (userAvatarUrl != null) {
      await sendNotificationWithImage(
        id: 'friend_request_$userId'.hashCode,
        title: '👋 Friend Request',
        body: '$userName wants to connect with you',
        imageUrl: userAvatarUrl,
        category: 'FRIEND_REQUEST',
        payload: {
          'type': 'friend_request',
          'userId': userId,
        },
        actions: [
          const AndroidNotificationAction(
            'accept',
            'Accept',
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'decline',
            'Decline',
          ),
        ],
      );
    } else {
      await sendRichNotification(
        id: 'friend_request_$userId'.hashCode,
        title: '👋 Friend Request',
        body: '$userName wants to connect with you',
        category: 'FRIEND_REQUEST',
        payload: {
          'type': 'friend_request',
          'userId': userId,
        },
        actions: [
          const AndroidNotificationAction(
            'accept',
            'Accept',
            showsUserInterface: true,
          ),
          const AndroidNotificationAction(
            'decline',
            'Decline',
          ),
        ],
      );
    }
  }

  /// Send level up notification
  Future<void> sendLevelUpNotification({
    required int newLevel,
    required int pointsEarned,
    String? imageUrl,
  }) async {
    if (imageUrl != null) {
      await sendNotificationWithImage(
        id: 'level_up_$newLevel'.hashCode,
        title: '🎉 Level Up!',
        body:
            'Congratulations! You\'re now Level $newLevel (+$pointsEarned pts)',
        imageUrl: imageUrl,
        category: 'achievements',
        payload: {
          'type': 'level_up',
          'newLevel': newLevel.toString(),
        },
      );
    } else {
      await sendRichNotification(
        id: 'level_up_$newLevel'.hashCode,
        title: '🎉 Level Up!',
        body:
            'Congratulations! You\'re now Level $newLevel (+$pointsEarned pts)',
        category: 'achievements',
        payload: {
          'type': 'level_up',
          'newLevel': newLevel.toString(),
        },
        color: const Color(0xFFFBBF24), // Gold
        sound: 'achievement_unlock',
      );
    }
  }

  /// Handle notification response (user tap or action)
  void _onNotificationResponse(NotificationResponse response) async {
    try {
      final payload = response.payload != null
          ? _decodePayload(response.payload!)
          : <String, String>{};

      final type = payload['type'] ?? '';
      final actionId = response.actionId;

      // Track notification interaction
      await _analytics.trackScreenView(
        'Notification Tapped',
        'RichNotificationService',
      );

      // Handle action-specific logic
      if (actionId != null) {
        await _handleNotificationAction(type, actionId, payload);
      } else {
        // Default tap action
        await _handleNotificationTap(type, payload);
      }
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Handling notification response',
        category: 'notifications',
      );
    }
  }

  /// Handle notification action button press
  Future<void> _handleNotificationAction(
    String type,
    String actionId,
    Map<String, String> payload,
  ) async {
    // Store action for app to handle
    // This would integrate with your navigation system

    switch (type) {
      case 'study_reminder':
        if (actionId == 'study') {
          // Navigate to flashcard session
        } else if (actionId == 'later') {
          // Reschedule for 1 hour later
          final deckId = payload['deckId'];
          if (deckId != null) {
            // Reschedule logic here
          }
        }
        break;

      case 'friend_request':
        final userId = payload['userId'];
        if (userId != null) {
          if (actionId == 'accept') {
            // Accept friend request
          } else if (actionId == 'decline') {
            // Decline friend request
          }
        }
        break;

      case 'battle_invite':
        final battleId = payload['battleId'];
        if (battleId != null) {
          if (actionId == 'accept') {
            // Navigate to battle
          } else if (actionId == 'decline') {
            // Decline battle
          }
        }
        break;
    }
  }

  /// Handle notification tap (not an action button)
  Future<void> _handleNotificationTap(
    String type,
    Map<String, String> payload,
  ) async {
    // Navigate based on notification type
    // This would integrate with your navigation system
  }

  /// Download image for notification
  Future<String?> _downloadImage(String url) async {
    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode != 200) return null;

      final directory = await getApplicationDocumentsDirectory();
      final fileName = url.split('/').last;
      final filePath = '${directory.path}/$fileName';

      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      return filePath;
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Downloading notification image',
        category: 'notifications',
      );
      return null;
    }
  }

  /// Helper methods
  String _getCategoryName(String category) {
    switch (category) {
      case 'study_reminders':
        return 'Study Reminders';
      case 'achievements':
        return 'Achievements';
      case 'battles':
        return 'Battles';
      case 'social':
        return 'Social';
      case 'streak_reminders':
        return 'Streak Reminders';
      default:
        return 'FLAIRE';
    }
  }

  String _getCategoryDescription(String category) {
    switch (category) {
      case 'study_reminders':
        return 'Reminders for study sessions and flashcards';
      case 'achievements':
        return 'Achievement unlock notifications';
      case 'battles':
        return 'Battle invitations and results';
      case 'social':
        return 'Social interactions and friend requests';
      case 'streak_reminders':
        return 'Daily streak maintenance reminders';
      default:
        return 'General notifications';
    }
  }

  String _encodePayload(Map<String, String> payload) {
    return payload.entries.map((e) => '${e.key}=${e.value}').join('&');
  }

  Map<String, String> _decodePayload(String payload) {
    final map = <String, String>{};
    for (var pair in payload.split('&')) {
      final parts = pair.split('=');
      if (parts.length == 2) {
        map[parts[0]] = parts[1];
      }
    }
    return map;
  }
}

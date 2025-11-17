import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import '../models/daily_content.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../utils/logger.dart';
import 'sound_service.dart';
import 'deep_link_handler.dart';

/// Comprehensive notification service with Firebase Cloud Messaging
class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _backgroundMessageSubscription;

  // Notification types
  static const String studyReminder = 'study_reminder';
  static const String examNotification = 'exam_notification';
  static const String achievementAlert = 'achievement_alert';
  static const String weeklyReport = 'weekly_report';
  static const String battleInvite = 'battle_invite';
  static const String groupMessage = 'group_message';

  /// Initialize the notification service
  Future<Result<void>> initialize() async {
    try {
      // Request permissions
      final permissionResult = await _requestPermissions();
      if (!permissionResult.isSuccess) {
        return permissionResult;
      }

      // Initialize local notifications
      await _initializeLocalNotifications();

      // Initialize timezone database
      tzdata.initializeTimeZones();
      try {
        final String local = tz.local.name; // access to ensure initialized
        Logger.info('Timezone initialized: $local');
      } catch (_) {
        // Fallback to UTC if local not available
        tz.setLocalLocation(tz.getLocation('UTC'));
      }

      // Configure Firebase messaging
      await _configureFirebaseMessaging();

      // Set up message handlers
      _setupMessageHandlers();

      Logger.info('Notification service initialized successfully');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Initialize notification service');
      return Result.error('Failed to initialize notification service: $e');
    }
  }

  /// Request notification permissions
  Future<Result<void>> _requestPermissions() async {
    try {
      // Request Firebase messaging permissions
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        return Result.error('Notification permissions not granted');
      }

      // Request local notification permissions
      final localPermission = await Permission.notification.request();
      if (!localPermission.isGranted) {
        return Result.error('Local notification permissions not granted');
      }

      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Request notification permissions');
      return Result.error('Failed to request permissions: $e');
    }
  }

  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  /// Configure Firebase messaging
  Future<void> _configureFirebaseMessaging() async {
    // Set up background message handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Get FCM token
    final token = await _firebaseMessaging.getToken();
    if (token != null) {
      Logger.info('FCM Token: $token');
      await _saveTokenToDatabase(token);
    }

    // Listen for token refresh
    _firebaseMessaging.onTokenRefresh.listen(_saveTokenToDatabase);
  }

  /// Set up message handlers
  void _setupMessageHandlers() {
    // Handle foreground messages
    _messageSubscription =
        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification taps when app is in background
    _backgroundMessageSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
  }

  /// Save FCM token to database
  Future<void> _saveTokenToDatabase(String token) async {
    try {
      // This would typically save to user's profile in Firestore
      // For now, we'll log it
      Logger.info('Saving FCM token to database: $token');
    } catch (e) {
      Logger.error('Error saving FCM token: $e');
    }
  }

  /// Handle foreground messages
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    try {
      Logger.info('Received foreground message: ${message.messageId}');

      // Show local notification for foreground messages
      await _showLocalNotification(
        title: message.notification?.title ?? 'New Notification',
        body: message.notification?.body ?? 'You have a new message',
        payload: message.data.toString(),
      );
    } catch (e) {
      Logger.error('Error handling foreground message: $e');
    }
  }

  /// Handle notification taps
  Future<void> _handleNotificationTap(RemoteMessage message) async {
    try {
      Logger.info('Notification tapped: ${message.messageId}');

      // Handle different notification types
      final notificationType = message.data['type'] as String?;
      await _handleNotificationAction(notificationType, message.data);
    } catch (e) {
      Logger.error('Error handling notification tap: $e');
    }
  }

  /// Handle local notification taps
  void _onNotificationTapped(NotificationResponse response) {
    try {
      Logger.info('Local notification tapped: ${response.payload}');

      // Handle local notification tap
      if (response.payload != null) {
        // Parse payload and navigate accordingly
        _handleLocalNotificationTap(response.payload!);
      }
    } catch (e) {
      Logger.error('Error handling local notification tap: $e');
    }
  }

  /// Show local notification
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'flaire_channel',
        'Flaire Notifications',
        channelDescription: 'Notifications for Flaire study platform',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Play notification sound
      await SoundService().playNotificationGeneral();

      await _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
        payload: payload,
      );
    } catch (e) {
      Logger.error('Error showing local notification: $e');
    }
  }

  /// Public method to show local notification (for document generation, etc.)
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _showLocalNotification(
      title: title,
      body: body,
      payload: payload,
    );
  }

  /// Send study reminder notification
  Future<Result<void>> sendStudyReminder({
    required String userId,
    required String message,
    required DateTime scheduledTime,
  }) async {
    try {
      // Schedule local notification
      await _scheduleLocalNotification(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: 'Study Reminder',
        body: message,
        scheduledTime: scheduledTime,
        payload: 'study_reminder',
      );

      Logger.info('Study reminder scheduled for $scheduledTime');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Send study reminder');
      return Result.error('Failed to send study reminder: $e');
    }
  }

  /// Send exam notification
  Future<Result<void>> sendExamNotification({
    required String userId,
    required String examTitle,
    required DateTime examTime,
  }) async {
    try {
      await _scheduleLocalNotification(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: 'Upcoming Exam',
        body: 'Your exam "$examTitle" is starting soon!',
        scheduledTime: examTime.subtract(const Duration(minutes: 15)),
        payload: 'exam_notification',
      );

      Logger.info('Exam notification scheduled for $examTime');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Send exam notification');
      return Result.error('Failed to send exam notification: $e');
    }
  }

  /// Send achievement alert
  Future<Result<void>> sendAchievementAlert({
    required String userId,
    required String achievementTitle,
    required String achievementDescription,
  }) async {
    try {
      await _showLocalNotification(
        title: 'Achievement Unlocked! 🎉',
        body: achievementTitle,
        payload: 'achievement_alert',
      );

      Logger.info('Achievement alert sent: $achievementTitle');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Send achievement alert');
      return Result.error('Failed to send achievement alert: $e');
    }
  }

  /// Schedule notifications for generated daily content
  Future<Result<void>> scheduleDailyContentNotifications({
    required String userId,
    required List<DailyContent> dailyContent,
  }) async {
    try {
      // Schedule a notification for each DailyContent item at its date/time
      for (final content in dailyContent) {
        final scheduledTime = content.date;
        await _scheduleLocalNotification(
          id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
          title: 'Today\'s Study Plan',
          body: '${content.subjectName}: ${content.topicName}',
          scheduledTime: scheduledTime,
          payload: NotificationService.studyReminder,
        );
      }
      Logger.info(
          'Scheduled ${dailyContent.length} daily content notifications for $userId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Schedule daily content notifications');
      return Result.error('Failed to schedule daily content notifications: $e');
    }
  }

  /// Schedule local notification
  Future<void> _scheduleLocalNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'flaire_scheduled',
        'Scheduled Notifications',
        channelDescription: 'Scheduled notifications for Flaire',
        importance: Importance.high,
        priority: Priority.high,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledTime, tz.local),
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (e) {
      Logger.error('Error scheduling local notification: $e');
    }
  }

  // Removed placeholder converter; using tz.TZDateTime.from

  /// Handle notification actions
  Future<void> _handleNotificationAction(
      String? type, Map<String, dynamic> data) async {
    try {
      // Convert FCM data to deep link payload format
      String payload;

      switch (type) {
        case studyReminder:
          // Check if it's a specific session or general study reminder
          if (data.containsKey('sessionId')) {
            payload = DeepLinkHandler.createFlashcardSessionPayload(
              sessionId: data['sessionId'] as String,
              subject: data['subject'] as String? ?? 'Study',
              topic: data['topic'] as String? ?? 'Review',
            );
          } else {
            payload = DeepLinkHandler.createDailyQueuePayload();
          }
          break;

        case examNotification:
          payload = DeepLinkHandler.createExamReminderPayload(
            examId: data['examId'] as String? ?? '',
            examTitle: data['examTitle'] as String?,
          );
          break;

        case achievementAlert:
          payload = DeepLinkHandler.createAchievementPayload(
            achievementId: data['achievementId'] as String? ?? '',
            achievementTitle: data['achievementTitle'] as String?,
          );
          break;

        case battleInvite:
          payload = DeepLinkHandler.createBattleInvitePayload(
            battleId: data['battleId'] as String? ?? '',
            opponentName: data['opponentName'] as String?,
          );
          break;

        case groupMessage:
          // Group messages don't have a specific deep link type yet
          // Fall back to generic payload
          payload = DeepLinkHandler.createDailyQueuePayload();
          break;

        default:
          // Default to dashboard/daily queue
          payload = DeepLinkHandler.createDailyQueuePayload();
          break;
      }

      // Use deep link handler for navigation
      await DeepLinkHandler().handleDeepLink(payload);
    } catch (e) {
      Logger.error('Error handling notification action: $e');
    }
  }

  /// Handle local notification tap
  void _handleLocalNotificationTap(String payload) {
    // Parse payload and handle accordingly
    Logger.info('Handling local notification tap: $payload');

    // Use deep link handler for navigation
    DeepLinkHandler().handleDeepLink(payload);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    try {
      await _localNotifications.cancelAll();
      Logger.info('All notifications cancelled');
    } catch (e) {
      Logger.error('Error cancelling notifications: $e');
    }
  }

  /// Cancel specific notification
  Future<void> cancelNotification(int id) async {
    try {
      await _localNotifications.cancel(id);
      Logger.info('Notification $id cancelled');
    } catch (e) {
      Logger.error('Error cancelling notification $id: $e');
    }
  }

  /// Dispose resources
  void dispose() {
    _messageSubscription?.cancel();
    _backgroundMessageSubscription?.cancel();
  }

  // ============ TIMETABLE NOTIFICATIONS ============

  /// Schedule notification for timetable event
  Future<Result<void>> scheduleTimetableNotification({
    required String eventId,
    required String title,
    required String description,
    required DateTime scheduledTime,
    int minutesBefore = 15,
  }) async {
    try {
      // Calculate notification time (15 mins before event)
      final notificationTime = scheduledTime.subtract(
        Duration(minutes: minutesBefore),
      );

      // Don't schedule if time has passed
      if (notificationTime.isBefore(DateTime.now())) {
        return Result.error('Event time has already passed');
      }

      // Generate unique notification ID from event ID
      final notificationId = eventId.hashCode.abs();

      // Schedule the notification
      await _localNotifications.zonedSchedule(
        notificationId,
        'Study Session Reminder',
        '$title starts in $minutesBefore minutes',
        tz.TZDateTime.from(notificationTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'timetable_reminders',
            'Timetable Reminders',
            channelDescription: 'Reminders for scheduled study sessions',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/launcher_icon',
            sound: RawResourceAndroidNotificationSound('notification'),
            color: Color(0xFF009688), // Teal primary color
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'notification.aiff',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: eventId,
      );

      Logger.info(
          'Scheduled timetable notification for: $title at $notificationTime');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Schedule timetable notification');
      return Result.error('Failed to schedule notification: $e');
    }
  }

  /// Cancel timetable notification
  Future<Result<void>> cancelTimetableNotification(String eventId) async {
    try {
      final notificationId = eventId.hashCode.abs();
      await _localNotifications.cancel(notificationId);

      Logger.info('Cancelled timetable notification for event: $eventId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Cancel timetable notification');
      return Result.error('Failed to cancel notification: $e');
    }
  }

  /// Reschedule timetable notification (cancel old, schedule new)
  Future<Result<void>> rescheduleTimetableNotification({
    required String eventId,
    required String title,
    required String description,
    required DateTime newScheduledTime,
    int minutesBefore = 15,
  }) async {
    // Cancel existing notification
    await cancelTimetableNotification(eventId);

    // Schedule new notification
    return await scheduleTimetableNotification(
      eventId: eventId,
      title: title,
      description: description,
      scheduledTime: newScheduledTime,
      minutesBefore: minutesBefore,
    );
  }

  /// Schedule notifications for multiple timetable events
  Future<Result<List<String>>> scheduleBulkTimetableNotifications(
    List<Map<String, dynamic>> events,
  ) async {
    final successfulEvents = <String>[];
    final errors = <String>[];

    for (final event in events) {
      try {
        final eventId = event['id'] as String;
        final title = event['title'] as String;
        final description = event['description'] as String? ?? '';
        final scheduledTime = DateTime.parse(event['scheduledTime'] as String);

        final result = await scheduleTimetableNotification(
          eventId: eventId,
          title: title,
          description: description,
          scheduledTime: scheduledTime,
        );

        if (result.isSuccess) {
          successfulEvents.add(eventId);
        } else {
          errors.add('${event['title']}: ${result.errorMessage}');
        }
      } catch (e) {
        errors.add('${event['title']}: $e');
      }
    }

    if (errors.isNotEmpty) {
      Logger.warning('Some notifications failed: ${errors.join(', ')}');
    }

    Logger.info('Scheduled ${successfulEvents.length} timetable notifications');
    return Result.success(successfulEvents);
  }

  /// Cancel all timetable notifications
  Future<Result<void>> cancelAllTimetableNotifications() async {
    try {
      // Cancel all scheduled notifications
      await _localNotifications.cancelAll();

      Logger.info('Cancelled all timetable notifications');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Cancel all timetable notifications');
      return Result.error('Failed to cancel all notifications: $e');
    }
  }
}

/// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  Logger.info('Handling background message: ${message.messageId}');
  // Handle background message processing
}

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../utils/logger.dart';

/// Notification service for podcast generation completion
class PodcastNotificationService {
  static final PodcastNotificationService _instance =
      PodcastNotificationService._internal();
  factory PodcastNotificationService() => _instance;
  PodcastNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  bool _isInitialized = false;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Request permission for iOS
      await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      // Initialize local notifications
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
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

      // Create notification channel for Android
      const androidChannel = AndroidNotificationChannel(
        'podcast_generation',
        'Podcast Generation',
        description: 'Notifications for podcast generation completion',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(androidChannel);

      // Get FCM token for cloud messaging
      final fcmToken = await _firebaseMessaging.getToken();
      Logger.info('FCM Token: $fcmToken');

      // Listen to FCM messages (when app is in foreground)
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Listen to FCM messages (when app is in background)
      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      _isInitialized = true;
      Logger.info('Podcast notification service initialized');
    } catch (e) {
      Logger.error('Error initializing notification service', null, e);
    }
  }

  /// Show local notification for podcast completion
  Future<void> showPodcastCompletedNotification({
    required String podcastId,
    required String title,
    String? documentName,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'podcast_generation',
        'Podcast Generation',
        channelDescription: 'Notifications for podcast generation completion',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        podcastId.hashCode,
        '🎙️ Podcast Ready!',
        'Your podcast "$title" is ready to play${documentName != null ? " from $documentName" : ""}',
        notificationDetails,
        payload: podcastId,
      );

      Logger.info('Podcast completion notification shown: $podcastId');
    } catch (e) {
      Logger.error('Error showing podcast notification', null, e);
    }
  }

  /// Show notification for podcast generation progress
  Future<void> showPodcastProgressNotification({
    required String podcastId,
    required String title,
    required int progress,
    required String status,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'podcast_generation',
        'Podcast Generation',
        channelDescription: 'Notifications for podcast generation completion',
        importance: Importance.low,
        priority: Priority.low,
        showProgress: true,
        maxProgress: 100,
        progress: progress,
        ongoing: true,
        autoCancel: false,
        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        podcastId.hashCode,
        '🎙️ Generating Podcast...',
        '$title - $status ($progress%)',
        notificationDetails,
        payload: podcastId,
      );
    } catch (e) {
      Logger.error('Error showing progress notification', null, e);
    }
  }

  /// Cancel notification
  Future<void> cancelNotification(String podcastId) async {
    try {
      await _localNotifications.cancel(podcastId.hashCode);
    } catch (e) {
      Logger.error('Error canceling notification', null, e);
    }
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    try {
      await _localNotifications.cancelAll();
    } catch (e) {
      Logger.error('Error canceling all notifications', null, e);
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) {
      Logger.info('Notification tapped with payload: $payload');
      // Navigate to podcast player
      // This will be handled by the app's navigation system
    }
  }

  /// Handle foreground FCM message
  void _handleForegroundMessage(RemoteMessage message) {
    Logger.info('Foreground FCM message received: ${message.messageId}');

    final data = message.data;
    if (data['type'] == 'podcast_completed') {
      showPodcastCompletedNotification(
        podcastId: data['podcastId'] ?? '',
        title: data['title'] ?? 'Your Podcast',
        documentName: data['documentName'],
      );
    } else if (data['type'] == 'podcast_progress') {
      showPodcastProgressNotification(
        podcastId: data['podcastId'] ?? '',
        title: data['title'] ?? 'Your Podcast',
        progress: int.tryParse(data['progress'] ?? '0') ?? 0,
        status: data['status'] ?? 'Processing',
      );
    }
  }
}

/// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  Logger.info('Background FCM message received: ${message.messageId}');

  final data = message.data;
  if (data['type'] == 'podcast_completed') {
    await PodcastNotificationService().showPodcastCompletedNotification(
      podcastId: data['podcastId'] ?? '',
      title: data['title'] ?? 'Your Podcast',
      documentName: data['documentName'],
    );
  }
}

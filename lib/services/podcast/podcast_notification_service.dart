import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../utils/logger.dart';

/// Notification channel IDs and sound resources
const String _podcastProgressChannelId = 'podcast_progress';
const String _podcastProgressChannelName = 'Podcast Generation Progress';
const String _podcastProgressSound = 'study_reminder'; // Without extension

const String _podcastCompletedChannelId = 'podcast_completed';
const String _podcastCompletedChannelName = 'Podcast Completed';
const String _podcastCompletedSound = 'exam_alert'; // Without extension

const String _podcastFailedChannelId = 'podcast_failed';
const String _podcastFailedChannelName = 'Podcast Generation Failed';
const String _podcastFailedSound = 'oops'; // Without extension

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

      // Create notification channels for Android with custom sounds
      const progressChannel = AndroidNotificationChannel(
        _podcastProgressChannelId,
        _podcastProgressChannelName,
        description: 'Notifications for podcast generation progress',
        importance: Importance.low,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(_podcastProgressSound),
      );

      const completedChannel = AndroidNotificationChannel(
        _podcastCompletedChannelId,
        _podcastCompletedChannelName,
        description: 'Notifications for completed podcasts',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(_podcastCompletedSound),
      );

      const failedChannel = AndroidNotificationChannel(
        _podcastFailedChannelId,
        _podcastFailedChannelName,
        description: 'Notifications for failed podcast generation',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(_podcastFailedSound),
      );

      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await androidPlugin?.createNotificationChannel(progressChannel);
      await androidPlugin?.createNotificationChannel(completedChannel);
      await androidPlugin?.createNotificationChannel(failedChannel);

      // Get FCM token for cloud messaging
      final fcmToken = await _firebaseMessaging.getToken();
      Logger.info('FCM Token obtained (${fcmToken?.length ?? 0} chars)');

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
        _podcastCompletedChannelId,
        _podcastCompletedChannelName,
        channelDescription: 'Notifications for completed podcasts',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(_podcastCompletedSound),
        icon: '@mipmap/ic_launcher',
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: '$_podcastCompletedSound.mp3',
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
        _podcastProgressChannelId,
        _podcastProgressChannelName,
        channelDescription: 'Notifications for podcast generation progress',
        importance: Importance.low,
        priority: Priority.low,
        showProgress: true,
        maxProgress: 100,
        progress: progress,
        ongoing: true,
        autoCancel: false,
        playSound: progress == 0, // Only play sound on initial notification
        sound: RawResourceAndroidNotificationSound(_podcastProgressSound),
        icon: '@mipmap/ic_launcher',
      );

      final iosDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: progress == 0, // Only play sound on initial notification
        sound: '$_podcastProgressSound.mp3',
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

  /// Show notification when podcast generation starts
  Future<void> showPodcastStartedNotification({
    required String podcastId,
    required String title,
    String? documentName,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        _podcastProgressChannelId,
        _podcastProgressChannelName,
        channelDescription: 'Notifications for podcast generation progress',
        importance: Importance.low,
        priority: Priority.low,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(_podcastProgressSound),
        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: '$_podcastProgressSound.mp3',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final body = documentName != null
          ? 'Creating podcast from "$documentName"'
          : 'Your podcast generation has started';

      await _localNotifications.show(
        podcastId.hashCode,
        '🎙️ Podcast Generation Started',
        body,
        notificationDetails,
        payload: podcastId,
      );

      Logger.info('Podcast started notification shown: $podcastId');
    } catch (e) {
      Logger.error('Error showing started notification', null, e);
    }
  }

  /// Show notification when podcast generation fails
  Future<void> showPodcastFailedNotification({
    required String podcastId,
    required String title,
    String? errorMessage,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        _podcastFailedChannelId,
        _podcastFailedChannelName,
        channelDescription: 'Notifications for failed podcast generation',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound(_podcastFailedSound),
        icon: '@mipmap/ic_launcher',
        styleInformation: BigTextStyleInformation(''),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: '$_podcastFailedSound.mp3',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final body =
          errorMessage ?? 'Failed to generate "$title". Please try again.';

      await _localNotifications.show(
        podcastId.hashCode,
        '❌ Podcast Generation Failed',
        body,
        notificationDetails,
        payload: podcastId,
      );

      Logger.info('Podcast failed notification shown: $podcastId');
    } catch (e) {
      Logger.error('Error showing failed notification', null, e);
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
    final type = data['type'];

    switch (type) {
      case 'podcast_started':
        showPodcastStartedNotification(
          podcastId: data['podcastId'] ?? '',
          title: data['title'] ?? 'Your Podcast',
          documentName: data['documentName'],
        );
        break;

      case 'podcast_progress':
        showPodcastProgressNotification(
          podcastId: data['podcastId'] ?? '',
          title: data['title'] ?? 'Your Podcast',
          progress: int.tryParse(data['progress'] ?? '0') ?? 0,
          status: data['status'] ?? 'Processing',
        );
        break;

      case 'podcast_completed':
        showPodcastCompletedNotification(
          podcastId: data['podcastId'] ?? '',
          title: data['title'] ?? 'Your Podcast',
          documentName: data['documentName'],
        );
        break;

      case 'podcast_failed':
        showPodcastFailedNotification(
          podcastId: data['podcastId'] ?? '',
          title: data['title'] ?? 'Your Podcast',
          errorMessage: data['errorMessage'],
        );
        break;
    }
  }
}

/// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  Logger.info('Background FCM message received: ${message.messageId}');

  final data = message.data;
  final service = PodcastNotificationService();

  switch (data['type']) {
    case 'podcast_started':
      await service.showPodcastStartedNotification(
        podcastId: data['podcastId'] ?? '',
        title: data['title'] ?? 'Your Podcast',
        documentName: data['documentName'],
      );
      break;

    case 'podcast_completed':
      await service.showPodcastCompletedNotification(
        podcastId: data['podcastId'] ?? '',
        title: data['title'] ?? 'Your Podcast',
        documentName: data['documentName'],
      );
      break;

    case 'podcast_failed':
      await service.showPodcastFailedNotification(
        podcastId: data['podcastId'] ?? '',
        title: data['title'] ?? 'Your Podcast',
        errorMessage: data['errorMessage'],
      );
      break;
  }
}

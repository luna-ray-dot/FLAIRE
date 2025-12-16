import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

class SmartNotificationService {
  factory SmartNotificationService() => _instance;
  SmartNotificationService._internal();
  static final SmartNotificationService _instance =
      SmartNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isInitialized = false;
  Map<String, dynamic> _userPreferences = {};

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize local notifications
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Request permissions
      await _requestPermissions();

      // Initialize Firebase messaging
      await _initializeFirebaseMessaging();

      // Load user preferences
      await _loadUserPreferences();

      _isInitialized = true;
      Logger.info('Smart notification service initialized');
    } catch (e) {
      Logger.error('Error initializing smart notification service: $e');
    }
  }

  Future<void> _requestPermissions() async {
    try {
      // Request local notification permissions
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      // Request permission for exact alarms on Android 14+
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission();

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );

      // Request Firebase messaging permissions
      await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      Logger.error('Error requesting notification permissions: $e');
    }
  }

  Future<void> _initializeFirebaseMessaging() async {
    try {
      // Get FCM token
      final token = await _firebaseMessaging.getToken();
      Logger.info('FCM Token obtained (${token?.length ?? 0} chars)');

      // Listen to token refresh
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        Logger.info('FCM Token refreshed');
        _updateFCMToken(newToken);
      });

      // Listen to foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle background messages
      FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);
    } catch (e) {
      Logger.error('Error initializing Firebase messaging: $e');
    }
  }

  Future<void> _loadUserPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userPreferences = {
        'studyReminders': prefs.getBool('study_reminders') ?? true,
        'battleInvites': prefs.getBool('battle_invites') ?? true,
        'achievementNotifications':
            prefs.getBool('achievement_notifications') ?? true,
        'dailyGoals': prefs.getBool('daily_goals') ?? true,
        'streakReminders': prefs.getBool('streak_reminders') ?? true,
        'quietHoursStart': prefs.getString('quiet_hours_start') ?? '22:00',
        'quietHoursEnd': prefs.getString('quiet_hours_end') ?? '08:00',
        'notificationFrequency':
            prefs.getString('notification_frequency') ?? 'smart',
      };
    } catch (e) {
      Logger.error('Error loading user preferences: $e');
    }
  }

  Future<void> _updateFCMToken(String token) async {
    try {
      // Update FCM token in Firestore
      final user = await _getCurrentUser();
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).update({
          'fcmToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      Logger.error('Error updating FCM token: $e');
    }
  }

  Future<User?> _getCurrentUser() async {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (e) {
      Logger.error('Error getting current user: $e');
      return null;
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    Logger.info('Notification tapped: ${response.payload}');
    // Handle notification tap based on payload
    if (response.payload != null) {
      _handleNotificationPayload(response.payload!);
    }
  }

  void _handleNotificationPayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      final data = decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
      final type = data['type'];

      switch (type) {
        case 'study_reminder':
          _handleStudyReminderTap(data);
          break;
        case 'battle_invite':
          _handleBattleInviteTap(data);
          break;
        case 'achievement':
          _handleAchievementTap(data);
          break;
        case 'daily_goal':
          _handleDailyGoalTap(data);
          break;
        case 'streak_reminder':
          _handleStreakReminderTap(data);
          break;
        default:
          Logger.warning('Unknown notification type: $type');
      }
    } catch (e) {
      Logger.error('Error handling notification payload: $e');
    }
  }

  void _handleStudyReminderTap(Map<String, dynamic> data) {
    // Navigate to study session
    Logger.info('Study reminder tapped: ${data['subject']}');
  }

  void _handleBattleInviteTap(Map<String, dynamic> data) {
    // Navigate to battle
    Logger.info('Battle invite tapped: ${data['battleId']}');
  }

  void _handleAchievementTap(Map<String, dynamic> data) {
    // Navigate to achievements
    Logger.info('Achievement notification tapped: ${data['achievementId']}');
  }

  void _handleDailyGoalTap(Map<String, dynamic> data) {
    // Navigate to dashboard
    Logger.info('Daily goal notification tapped');
  }

  void _handleStreakReminderTap(Map<String, dynamic> data) {
    // Navigate to dashboard
    Logger.info('Streak reminder tapped');
  }

  // Smart Study Reminders
  Future<void> scheduleSmartStudyReminders(String userId) async {
    try {
      if (!_userPreferences['studyReminders']) return;

      // Cancel existing reminders
      await _cancelStudyReminders();

      // Get user's study patterns
      final studyPatterns = await _getUserStudyPatterns(userId);

      // Get optimal study times
      final optimalTimes = _calculateOptimalStudyTimes(studyPatterns);

      // Schedule reminders
      for (final time in optimalTimes) {
        await _scheduleStudyReminder(time, userId);
      }

      Logger.info('Smart study reminders scheduled for user: $userId');
    } catch (e) {
      Logger.error('Error scheduling smart study reminders: $e');
    }
  }

  Future<Map<String, dynamic>> _getUserStudyPatterns(String userId) async {
    try {
      // Get study sessions from the last 30 days
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      final sessionsSnapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      final sessions = sessionsSnapshot.docs.map((doc) => doc.data()).toList();

      // Analyze patterns
      final hourlyActivity = <int, int>{};
      final dailyActivity = <int, int>{};

      for (final session in sessions) {
        final startTime = (session['startTime'] as Timestamp).toDate();
        final hour = startTime.hour;
        final dayOfWeek = startTime.weekday;

        hourlyActivity[hour] = (hourlyActivity[hour] ?? 0) + 1;
        dailyActivity[dayOfWeek] = (dailyActivity[dayOfWeek] ?? 0) + 1;
      }

      return {
        'hourlyActivity': hourlyActivity,
        'dailyActivity': dailyActivity,
        'totalSessions': sessions.length,
        'averageSessionDuration': _calculateAverageSessionDuration(sessions),
      };
    } catch (e) {
      Logger.error('Error getting user study patterns: $e');
      return {
        'hourlyActivity': {},
        'dailyActivity': {},
        'totalSessions': 0,
        'averageSessionDuration': 0,
      };
    }
  }

  double _calculateAverageSessionDuration(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 0;

    int totalDuration = 0;
    for (final session in sessions) {
      final d = session['duration'];
      if (d is int) {
        totalDuration += d;
      } else if (d is num) {
        totalDuration += d.toInt();
      }
    }

    return totalDuration / sessions.length;
  }

  List<DateTime> _calculateOptimalStudyTimes(Map<String, dynamic> patterns) {
    final optimalTimes = <DateTime>[];
    final hourlyActivity = Map<int, int>.from(patterns['hourlyActivity'] ?? {});
    final dailyActivity = Map<int, int>.from(patterns['dailyActivity'] ?? {});

    // Find peak activity hours
    final sortedHours = hourlyActivity.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Get top 3 most active hours
    final topHours = sortedHours.take(3).map((e) => e.key).toList();

    // Find most active days
    final sortedDays = dailyActivity.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topDays = sortedDays.take(5).map((e) => e.key).toList();

    // Schedule reminders for optimal times
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final date = now.add(Duration(days: i));
      final dayOfWeek = date.weekday;

      if (topDays.contains(dayOfWeek)) {
        for (final hour in topHours) {
          final reminderTime = DateTime(date.year, date.month, date.day, hour);
          if (reminderTime.isAfter(now)) {
            optimalTimes.add(reminderTime);
          }
        }
      }
    }

    return optimalTimes;
  }

  Future<void> _scheduleStudyReminder(DateTime time, String userId) async {
    try {
      final tzTime = tz.TZDateTime.from(time, tz.local);

      await _localNotifications.zonedSchedule(
        time.hashCode,
        'Study Time! 📚',
        'Time for your daily study session. Let\'s keep the streak alive!',
        tzTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'study_reminders',
            'Study Reminders',
            channelDescription: 'Notifications for study reminders',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'study_reminder',
          'userId': userId,
          'scheduledTime': time.toIso8601String(),
        }),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      Logger.error('Error scheduling study reminder: $e');
    }
  }

  Future<void> _cancelStudyReminders() async {
    try {
      await _localNotifications.cancelAll();
    } catch (e) {
      Logger.error('Error canceling study reminders: $e');
    }
  }

  // Battle Invite Notifications
  Future<void> sendBattleInviteNotification(
      String userId, String battleId, String opponentName) async {
    try {
      if (!_userPreferences['battleInvites']) return;

      await _localNotifications.show(
        battleId.hashCode,
        'Battle Invite! ⚔️',
        '$opponentName has challenged you to a battle!',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'battle_invites',
            'Battle Invites',
            channelDescription: 'Notifications for battle invites',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'battle_invite',
          'battleId': battleId,
          'opponentName': opponentName,
        }),
      );
    } catch (e) {
      Logger.error('Error sending battle invite notification: $e');
    }
  }

  // Achievement Notifications
  Future<void> sendAchievementNotification(
      String userId, String achievementId, String achievementName) async {
    try {
      if (!_userPreferences['achievementNotifications']) return;

      await _localNotifications.show(
        achievementId.hashCode,
        'Achievement Unlocked! 🏆',
        'Congratulations! You\'ve earned: $achievementName',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'achievements',
            'Achievements',
            channelDescription: 'Notifications for achievements',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'achievement',
          'achievementId': achievementId,
          'achievementName': achievementName,
        }),
      );
    } catch (e) {
      Logger.error('Error sending achievement notification: $e');
    }
  }

  // Daily Goal Notifications
  Future<void> sendDailyGoalNotification(
      String userId, int progress, int target) async {
    try {
      if (!_userPreferences['dailyGoals']) return;

      final percentage = (progress / target * 100).round();
      String title, body;

      if (percentage >= 100) {
        title = 'Daily Goal Complete! 🎯';
        body = 'Amazing! You\'ve completed your daily study goal!';
      } else if (percentage >= 75) {
        title = 'Almost There! 📈';
        body = 'You\'re ${100 - percentage}% away from your daily goal!';
      } else if (percentage >= 50) {
        title = 'Halfway There! 🚀';
        body = 'Great progress! You\'re halfway to your daily goal.';
      } else {
        title = 'Keep Going! 💪';
        body = 'You\'ve made $percentage% progress on your daily goal.';
      }

      await _localNotifications.show(
        'daily_goal_${DateTime.now().day}'.hashCode,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_goals',
            'Daily Goals',
            channelDescription: 'Notifications for daily goal progress',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'daily_goal',
          'progress': progress,
          'target': target,
          'percentage': percentage,
        }),
      );
    } catch (e) {
      Logger.error('Error sending daily goal notification: $e');
    }
  }

  // Streak Reminders
  Future<void> sendStreakReminder(String userId, int currentStreak) async {
    try {
      if (!_userPreferences['streakReminders']) return;

      String title, body;

      if (currentStreak >= 7) {
        title = 'Streak Master! 🔥';
        body = 'Incredible! You\'ve maintained a $currentStreak-day streak!';
      } else if (currentStreak >= 3) {
        title = 'Streak Building! ⚡';
        body = 'Great job! You\'re on a $currentStreak-day streak. Keep it up!';
      } else {
        title = 'Start Your Streak! 🌟';
        body = 'Time to study and build your streak!';
      }

      await _localNotifications.show(
        'streak_reminder_${DateTime.now().day}'.hashCode,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'streak_reminders',
            'Streak Reminders',
            channelDescription: 'Notifications for study streaks',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'streak_reminder',
          'currentStreak': currentStreak,
        }),
      );
    } catch (e) {
      Logger.error('Error sending streak reminder: $e');
    }
  }

  // Adaptive Notifications
  Future<void> sendAdaptiveNotification(
      String userId, String type, Map<String, dynamic> data) async {
    try {
      // Check if user is in quiet hours
      if (_isInQuietHours()) return;

      // Check notification frequency preference
      if (_userPreferences['notificationFrequency'] == 'minimal') {
        // Only send high-priority notifications
        if (!['battle_invite', 'achievement'].contains(type)) return;
      }

      switch (type) {
        case 'study_reminder':
          await sendStudyReminder(userId, data);
          break;
        case 'battle_invite':
          await sendBattleInviteNotification(
              userId, data['battleId'], data['opponentName']);
          break;
        case 'achievement':
          await sendAchievementNotification(
              userId, data['achievementId'], data['achievementName']);
          break;
        case 'daily_goal':
          await sendDailyGoalNotification(
              userId, data['progress'], data['target']);
          break;
        case 'streak_reminder':
          await sendStreakReminder(userId, data['currentStreak']);
          break;
        default:
          Logger.warning('Unknown adaptive notification type: $type');
      }
    } catch (e) {
      Logger.error('Error sending adaptive notification: $e');
    }
  }

  Future<void> sendStudyReminder(
      String userId, Map<String, dynamic> data) async {
    try {
      final subject = data['subject'] ?? 'your studies';
      final timeLeft = data['timeLeft'] ?? 0;

      String title, body;
      if (timeLeft > 0) {
        title = 'Study Session Ending Soon ⏰';
        body = 'Your $subject session ends in $timeLeft minutes!';
      } else {
        title = 'Time to Study! 📚';
        body = 'Ready for your $subject session?';
      }

      await _localNotifications.show(
        'study_reminder_${DateTime.now().millisecondsSinceEpoch}'.hashCode,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'study_reminders',
            'Study Reminders',
            channelDescription: 'Notifications for study reminders',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'study_reminder',
          'userId': userId,
          'subject': subject,
          'timeLeft': timeLeft,
        }),
      );
    } catch (e) {
      Logger.error('Error sending study reminder: $e');
    }
  }

  bool _isInQuietHours() {
    try {
      final now = DateTime.now();
      final currentTime =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      final quietStart = _userPreferences['quietHoursStart'] ?? '22:00';
      final quietEnd = _userPreferences['quietHoursEnd'] ?? '08:00';

      // Simple time comparison (assumes quiet hours don't cross midnight)
      if (quietStart.compareTo(quietEnd) < 0) {
        return currentTime.compareTo(quietStart) >= 0 &&
            currentTime.compareTo(quietEnd) <= 0;
      } else {
        // Quiet hours cross midnight
        return currentTime.compareTo(quietStart) >= 0 ||
            currentTime.compareTo(quietEnd) <= 0;
      }
    } catch (e) {
      Logger.error('Error checking quiet hours: $e');
      return false;
    }
  }

  // Update user preferences
  Future<void> updateUserPreferences(Map<String, dynamic> preferences) async {
    try {
      _userPreferences = {..._userPreferences, ...preferences};

      final prefs = await SharedPreferences.getInstance();
      for (final entry in preferences.entries) {
        if (entry.value is bool) {
          await prefs.setBool(entry.key, entry.value);
        } else if (entry.value is String) {
          await prefs.setString(entry.key, entry.value);
        }
      }

      Logger.info('User notification preferences updated');
    } catch (e) {
      Logger.error('Error updating user preferences: $e');
    }
  }

  // Get notification statistics
  Future<Map<String, dynamic>> getNotificationStats(String userId) async {
    try {
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));

      // Get notification history from Firestore
      final notificationsSnapshot = await _firestore
          .collection('notification_history')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(weekAgo))
          .get();

      final notifications =
          notificationsSnapshot.docs.map((doc) => doc.data()).toList();

      // Calculate statistics
      final totalSent = notifications.length;
      final totalOpened =
          notifications.where((n) => n['opened'] == true).length;
      final openRate =
          totalSent > 0 ? (totalOpened / totalSent * 100).round() : 0;

      final typeStats = <String, int>{};
      for (final notification in notifications) {
        final type = notification['type'] ?? 'unknown';
        typeStats[type] = (typeStats[type] ?? 0) + 1;
      }

      return {
        'totalSent': totalSent,
        'totalOpened': totalOpened,
        'openRate': openRate,
        'typeStats': typeStats,
        'lastWeek': notifications.length,
      };
    } catch (e) {
      Logger.error('Error getting notification stats: $e');
      return {
        'totalSent': 0,
        'totalOpened': 0,
        'openRate': 0,
        'typeStats': {},
        'lastWeek': 0,
      };
    }
  }

  // Handle foreground messages
  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    Logger.info('Foreground message received: ${message.messageId}');
    // Handle foreground message
  }

  // Handle background messages
  static Future<void> _handleBackgroundMessage(RemoteMessage message) async {
    Logger.info('Background message received: ${message.messageId}');
    // Handle background message
  }
}

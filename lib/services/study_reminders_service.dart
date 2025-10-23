import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart' show TimeOfDay; // For TimeOfDay
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../utils/logger.dart';

class StudyRemindersService {
  factory StudyRemindersService() => _instance;
  StudyRemindersService._internal();
  static final StudyRemindersService _instance =
      StudyRemindersService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  // Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();

      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings initializationSettings =
          InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      await _notifications.initialize(initializationSettings);

      // Request permissions
      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      _isInitialized = true;
      Logger.info('Study reminders service initialized');
    } catch (e) {
      Logger.error('Error initializing study reminders service: $e');
    }
  }

  // Create a new study reminder
  Future<Map<String, dynamic>> createReminder({
    required String userId,
    required String title,
    required TimeOfDay time,
    required List<int> days,
    required ReminderType type,
    bool isEnabled = true,
  }) async {
    try {
      await initialize();

      final reminderId = DateTime.now().millisecondsSinceEpoch.toString();

      final reminder = {
        'id': reminderId,
        'userId': userId,
        'title': title,
        'time': {
          'hour': time.hour,
          'minute': time.minute,
        },
        'days': days,
        'type': type.name,
        'isEnabled': isEnabled,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('study_reminders')
          .doc(reminderId)
          .set(reminder);

      // Schedule notification if enabled
      if (isEnabled) {
        await _scheduleReminder(reminder);
      }

      Logger.info('Study reminder created: $title');
      return {
        'success': true,
        'reminderId': reminderId,
      };
    } catch (e) {
      Logger.error('Error creating study reminder: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Get all reminders for a user
  Future<List<StudyReminder>> getUserReminders(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('study_reminders')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: false)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return StudyReminder.fromMap(data);
      }).toList();
    } catch (e) {
      Logger.error('Error getting user reminders: $e');
      return [];
    }
  }

  // Update a study reminder
  Future<Map<String, dynamic>> updateReminder({
    required String reminderId,
    String? title,
    TimeOfDay? time,
    List<int>? days,
    ReminderType? type,
    bool? isEnabled,
  }) async {
    try {
      await initialize();

      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (title != null) updateData['title'] = title;
      if (time != null) {
        updateData['time'] = {
          'hour': time.hour,
          'minute': time.minute,
        };
      }
      if (days != null) updateData['days'] = days;
      if (type != null) updateData['type'] = type.name;
      if (isEnabled != null) updateData['isEnabled'] = isEnabled;

      await _firestore
          .collection('study_reminders')
          .doc(reminderId)
          .update(updateData);

      // Cancel existing notifications
      await _cancelReminder(reminderId);

      // Schedule new notification if enabled
      if (isEnabled ?? true) {
        final doc = await _firestore
            .collection('study_reminders')
            .doc(reminderId)
            .get();

        if (doc.exists) {
          await _scheduleReminder(doc.data()!);
        }
      }

      Logger.info('Study reminder updated: $reminderId');
      return {'success': true};
    } catch (e) {
      Logger.error('Error updating study reminder: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Delete a study reminder
  Future<Map<String, dynamic>> deleteReminder(String reminderId) async {
    try {
      await initialize();

      // Cancel notifications
      await _cancelReminder(reminderId);

      // Delete from Firestore
      await _firestore.collection('study_reminders').doc(reminderId).delete();

      Logger.info('Study reminder deleted: $reminderId');
      return {'success': true};
    } catch (e) {
      Logger.error('Error deleting study reminder: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Toggle reminder enabled/disabled
  Future<Map<String, dynamic>> toggleReminder(
      String reminderId, bool enabled) async {
    try {
      await initialize();

      await _firestore.collection('study_reminders').doc(reminderId).update({
        'isEnabled': enabled,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (enabled) {
        // Schedule notification
        final doc = await _firestore
            .collection('study_reminders')
            .doc(reminderId)
            .get();

        if (doc.exists) {
          await _scheduleReminder(doc.data()!);
        }
      } else {
        // Cancel notification
        await _cancelReminder(reminderId);
      }

      Logger.info('Study reminder toggled: $reminderId -> $enabled');
      return {'success': true};
    } catch (e) {
      Logger.error('Error toggling study reminder: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Schedule a reminder notification
  Future<void> _scheduleReminder(Map<String, dynamic> reminder) async {
    try {
      final time = reminder['time'] as Map<String, dynamic>;
      final hour = time['hour'] as int;
      final minute = time['minute'] as int;
      final days = List<int>.from(reminder['days'] as List);
      final title = reminder['title'] as String;
      final reminderId = reminder['id'] as String;

      for (final day in days) {
        final scheduledDate =
            _getNextScheduledDate(day, TimeOfDay(hour: hour, minute: minute));

        await _notifications.zonedSchedule(
          int.parse(reminderId) * 10 + day, // Unique ID
          title,
          'Time for your study session!',
          tz.TZDateTime.from(scheduledDate, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'study_reminders',
              'Study Reminders',
              channelDescription: 'Notifications for study reminders',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (e) {
      Logger.error('Error scheduling reminder: $e');
    }
  }

  // Cancel a reminder notification
  Future<void> _cancelReminder(String reminderId) async {
    try {
      final doc =
          await _firestore.collection('study_reminders').doc(reminderId).get();

      if (doc.exists) {
        final data = doc.data()!;
        final days = List<int>.from(data['days'] as List);

        for (final day in days) {
          await _notifications.cancel(int.parse(reminderId) * 10 + day);
        }
      }
    } catch (e) {
      Logger.error('Error canceling reminder: $e');
    }
  }

  // Get next scheduled date for a day and time
  DateTime _getNextScheduledDate(int dayOfWeek, TimeOfDay time) {
    final now = DateTime.now();
    final today = now.weekday;

    int daysUntilTarget = dayOfWeek - today;
    if (daysUntilTarget <= 0) {
      daysUntilTarget += 7;
    }

    final targetDate = now.add(Duration(days: daysUntilTarget));
    return DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      time.hour,
      time.minute,
    );
  }

  // Get reminder statistics
  Future<Map<String, dynamic>> getReminderStats(String userId) async {
    try {
      final reminders = await getUserReminders(userId);

      final totalReminders = reminders.length;
      final enabledReminders = reminders.where((r) => r.isEnabled).length;
      final disabledReminders = totalReminders - enabledReminders;

      final dailyReminders =
          reminders.where((r) => r.type == ReminderType.daily).length;
      final weeklyReminders =
          reminders.where((r) => r.type == ReminderType.weekly).length;
      final customReminders =
          reminders.where((r) => r.type == ReminderType.custom).length;

      return {
        'totalReminders': totalReminders,
        'enabledReminders': enabledReminders,
        'disabledReminders': disabledReminders,
        'dailyReminders': dailyReminders,
        'weeklyReminders': weeklyReminders,
        'customReminders': customReminders,
      };
    } catch (e) {
      Logger.error('Error getting reminder stats: $e');
      return {};
    }
  }

  // Clear all reminders for a user
  Future<Map<String, dynamic>> clearAllReminders(String userId) async {
    try {
      final reminders = await getUserReminders(userId);

      for (final reminder in reminders) {
        await deleteReminder(reminder.id);
      }

      Logger.info('All reminders cleared for user: $userId');
      return {'success': true};
    } catch (e) {
      Logger.error('Error clearing all reminders: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
}

class StudyReminder {
  StudyReminder({
    required this.id,
    required this.userId,
    required this.title,
    required this.time,
    required this.days,
    required this.isEnabled,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StudyReminder.fromMap(Map<String, dynamic> data) {
    final timeData = data['time'] as Map<String, dynamic>;
    return StudyReminder(
      id: data['id'] as String,
      userId: data['userId'] as String,
      title: data['title'] as String,
      time: TimeOfDay(
        hour: timeData['hour'] as int,
        minute: timeData['minute'] as int,
      ),
      days: List<int>.from(data['days'] as List),
      isEnabled: data['isEnabled'] as bool,
      type: ReminderType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => ReminderType.custom,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final String title;
  final TimeOfDay time;
  final List<int> days; // 1 = Monday, 7 = Sunday
  final bool isEnabled;
  final ReminderType type;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'time': {
        'hour': time.hour,
        'minute': time.minute,
      },
      'days': days,
      'isEnabled': isEnabled,
      'type': type.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  StudyReminder copyWith({
    String? id,
    String? userId,
    String? title,
    TimeOfDay? time,
    List<int>? days,
    bool? isEnabled,
    ReminderType? type,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudyReminder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      time: time ?? this.time,
      days: days ?? this.days,
      isEnabled: isEnabled ?? this.isEnabled,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum ReminderType { daily, weekly, custom }

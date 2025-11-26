import 'package:workmanager/workmanager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'email_digest_service.dart';
import '../../utils/logger.dart';

/// Background Worker for Email Digests
/// Runs email digest sending tasks in the background without UI
class EmailDigestWorker {
  static const String dailyDigestTask = 'dailyDigestTask';
  static const String weeklyDigestTask = 'weeklyDigestTask';
  static const String monthlyDigestTask = 'monthlyDigestTask';

  /// Initialize the background worker
  static Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );
    Logger.info('Email Digest Worker initialized');
  }

  /// Register all periodic tasks
  static Future<void> registerTasks() async {
    // Daily digest - runs every day at 8:00 AM
    await Workmanager().registerPeriodicTask(
      dailyDigestTask,
      dailyDigestTask,
      frequency: const Duration(hours: 24),
      initialDelay: _getInitialDelay(hour: 8),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresDeviceIdle: false,
        requiresStorageNotLow: false,
      ),
    );

    // Weekly digest - runs every Monday at 9:00 AM
    await Workmanager().registerPeriodicTask(
      weeklyDigestTask,
      weeklyDigestTask,
      frequency: const Duration(days: 7),
      initialDelay: _getInitialDelay(hour: 9, dayOfWeek: DateTime.monday),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresDeviceIdle: false,
        requiresStorageNotLow: false,
      ),
    );

    // Monthly digest - runs on 1st of each month at 10:00 AM
    await Workmanager().registerPeriodicTask(
      monthlyDigestTask,
      monthlyDigestTask,
      frequency: const Duration(days: 30),
      initialDelay: _getInitialDelay(hour: 10, dayOfMonth: 1),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresDeviceIdle: false,
        requiresStorageNotLow: false,
      ),
    );

    Logger.info('All email digest tasks registered');
  }

  /// Cancel all background tasks
  static Future<void> cancelAllTasks() async {
    await Workmanager().cancelAll();
    Logger.info('All email digest tasks cancelled');
  }

  /// Calculate initial delay to schedule task at specific time
  static Duration _getInitialDelay({
    required int hour,
    int? dayOfWeek,
    int? dayOfMonth,
  }) {
    final now = DateTime.now();
    var scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      0,
      0,
    );

    // Adjust for day of week (for weekly tasks)
    if (dayOfWeek != null) {
      while (scheduledTime.weekday != dayOfWeek) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }
    }

    // Adjust for day of month (for monthly tasks)
    if (dayOfMonth != null && dayOfMonth != now.day) {
      scheduledTime = DateTime(
        scheduledTime.month == 12 ? scheduledTime.year + 1 : scheduledTime.year,
        scheduledTime.month == 12 ? 1 : scheduledTime.month + 1,
        dayOfMonth,
        hour,
        0,
        0,
      );
    }

    // If scheduled time is in the past, add appropriate duration
    if (scheduledTime.isBefore(now)) {
      if (dayOfWeek != null) {
        scheduledTime = scheduledTime.add(const Duration(days: 7));
      } else if (dayOfMonth != null) {
        scheduledTime = DateTime(
          scheduledTime.month == 12
              ? scheduledTime.year + 1
              : scheduledTime.year,
          scheduledTime.month == 12 ? 1 : scheduledTime.month + 1,
          dayOfMonth,
          hour,
          0,
          0,
        );
      } else {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }
    }

    return scheduledTime.difference(now);
  }
}

/// Background task callback dispatcher
/// This runs in a separate isolate
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      Logger.info('Email digest background task started: $task');

      // Initialize Firebase (required in background isolate)
      await Firebase.initializeApp();

      // Get all users who have email digests enabled
      final users = await _getUsersForDigest(task);

      Logger.info('Found ${users.length} users for $task');

      // Send digests to all users
      final service = EmailDigestService();
      int successCount = 0;

      for (final user in users) {
        try {
          switch (task) {
            case EmailDigestWorker.dailyDigestTask:
              await service.sendDailyDigest(
                userId: user['uid'],
                userEmail: user['email'],
                userName: user['name'],
              );
              break;

            case EmailDigestWorker.weeklyDigestTask:
              // Only send to creators
              if (user['isCreator'] == true) {
                await service.sendWeeklyCreatorSummary(
                  creatorId: user['uid'],
                  creatorEmail: user['email'],
                  creatorName: user['name'],
                );
              }
              break;

            case EmailDigestWorker.monthlyDigestTask:
              await service.sendMonthlyTrendingDigest(
                userId: user['uid'],
                userEmail: user['email'],
                userName: user['name'],
              );
              break;
          }
          successCount++;
        } catch (e) {
          Logger.error('Error sending digest to ${user['uid']}: $e');
        }
      }

      Logger.info(
          'Email digest task completed: $successCount/${users.length} successful');
      return Future.value(true);
    } catch (e) {
      Logger.error('Email digest background task failed: $e');
      return Future.value(false);
    }
  });
}

/// Get users who have the specified digest type enabled
Future<List<Map<String, dynamic>>> _getUsersForDigest(String taskType) async {
  try {
    final firestore = FirebaseFirestore.instance;
    final usersSnapshot = await firestore.collection('users').get();

    final List<Map<String, dynamic>> eligibleUsers = [];

    for (final userDoc in usersSnapshot.docs) {
      final userData = userDoc.data();
      final userId = userDoc.id;

      // Get email digest preferences
      final prefsDoc = await firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('email_digest_preferences')
          .get();

      if (!prefsDoc.exists) {
        // Default to enabled if no preferences set
        eligibleUsers.add({
          'uid': userId,
          'email': userData['email'],
          'name': userData['displayName'] ?? 'User',
          'isCreator': userData['isCreator'] ?? false,
        });
        continue;
      }

      final prefs = prefsDoc.data()!;
      bool enabled = false;

      // Check if this digest type is enabled
      switch (taskType) {
        case EmailDigestWorker.dailyDigestTask:
          enabled = prefs['dailyDigest'] ?? true;
          break;
        case EmailDigestWorker.weeklyDigestTask:
          enabled = prefs['weeklyCreatorSummary'] ?? true;
          break;
        case EmailDigestWorker.monthlyDigestTask:
          enabled = prefs['monthlyTrendingDigest'] ?? true;
          break;
      }

      if (enabled && userData['email'] != null) {
        eligibleUsers.add({
          'uid': userId,
          'email': userData['email'],
          'name': userData['displayName'] ?? 'User',
          'isCreator': userData['isCreator'] ?? false,
        });
      }
    }

    return eligibleUsers;
  } catch (e) {
    Logger.error('Error getting users for digest: $e');
    return [];
  }
}

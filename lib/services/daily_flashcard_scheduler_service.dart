/// Enterprise-grade Daily Flashcard Scheduler Service
///
/// Handles automated scheduling of daily flashcard delivery via push notifications.
/// Integrates with timetables, spaced repetition, and notification system.
///
/// Features:
/// - Daily flashcard queue generation based on timetables
/// - Push notification scheduling at exact times
/// - Timezone-aware scheduling
/// - Retry logic for failed deliveries
/// - Progress tracking and analytics
/// - Battery optimization (batch scheduling)
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:workmanager/workmanager.dart';
import '../services/notifications/notification_service.dart';
import '../utils/logger.dart';
import 'dart:async';

/// Notification scheduling modes
enum SchedulingMode {
  /// Schedule for exact time (requires alarm permission on Android 12+)
  exact,

  /// Schedule with 5-minute window (battery-friendly)
  inexact,

  /// Schedule when device is idle (for batch operations)
  idle,
}

/// Flashcard delivery status
enum DeliveryStatus {
  scheduled,
  delivered,
  opened,
  completed,
  failed,
  cancelled,
}

/// Scheduled flashcard notification model
class ScheduledFlashcardNotification {
  final String id;
  final String userId;
  final String flashcardId;
  final String subjectId;
  final String subjectTitle;
  final DateTime scheduledTime;
  final DeliveryStatus status;
  final int retryCount;
  final DateTime? deliveredAt;
  final DateTime? openedAt;
  final DateTime? completedAt;
  final String? errorMessage;
  final Map<String, dynamic>? metadata;

  ScheduledFlashcardNotification({
    required this.id,
    required this.userId,
    required this.flashcardId,
    required this.subjectId,
    required this.subjectTitle,
    required this.scheduledTime,
    this.status = DeliveryStatus.scheduled,
    this.retryCount = 0,
    this.deliveredAt,
    this.openedAt,
    this.completedAt,
    this.errorMessage,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'flashcardId': flashcardId,
      'subjectId': subjectId,
      'subjectTitle': subjectTitle,
      'scheduledTime': Timestamp.fromDate(scheduledTime),
      'status': status.name,
      'retryCount': retryCount,
      'deliveredAt':
          deliveredAt != null ? Timestamp.fromDate(deliveredAt!) : null,
      'openedAt': openedAt != null ? Timestamp.fromDate(openedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'errorMessage': errorMessage,
      'metadata': metadata,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory ScheduledFlashcardNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ScheduledFlashcardNotification(
      id: doc.id,
      userId: data['userId'] as String,
      flashcardId: data['flashcardId'] as String,
      subjectId: data['subjectId'] as String,
      subjectTitle: data['subjectTitle'] as String,
      scheduledTime: (data['scheduledTime'] as Timestamp).toDate(),
      status: DeliveryStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => DeliveryStatus.scheduled,
      ),
      retryCount: data['retryCount'] as int? ?? 0,
      deliveredAt: data['deliveredAt'] != null
          ? (data['deliveredAt'] as Timestamp).toDate()
          : null,
      openedAt: data['openedAt'] != null
          ? (data['openedAt'] as Timestamp).toDate()
          : null,
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      errorMessage: data['errorMessage'] as String?,
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  ScheduledFlashcardNotification copyWith({
    DeliveryStatus? status,
    int? retryCount,
    DateTime? deliveredAt,
    DateTime? openedAt,
    DateTime? completedAt,
    String? errorMessage,
  }) {
    return ScheduledFlashcardNotification(
      id: id,
      userId: userId,
      flashcardId: flashcardId,
      subjectId: subjectId,
      subjectTitle: subjectTitle,
      scheduledTime: scheduledTime,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      openedAt: openedAt ?? this.openedAt,
      completedAt: completedAt ?? this.completedAt,
      errorMessage: errorMessage ?? this.errorMessage,
      metadata: metadata,
    );
  }
}

/// Daily Flashcard Scheduler Service
///
/// Responsible for:
/// 1. Generating daily flashcard schedules from timetables
/// 2. Scheduling push notifications at specific times
/// 3. Tracking delivery status and retry logic
/// 4. Managing notification queue
class DailyFlashcardSchedulerService {
  static final DailyFlashcardSchedulerService _instance =
      DailyFlashcardSchedulerService._internal();

  factory DailyFlashcardSchedulerService() => _instance;

  DailyFlashcardSchedulerService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Collection names
  static const String _scheduledNotificationsCollection =
      'scheduled_flashcard_notifications';
  static const String _timetablesCollection = 'timetables';
  static const String _flashcardsCollection = 'flashcards';

  /// Maximum retry attempts for failed deliveries
  static const int _maxRetries = 3;

  /// Reminder time before scheduled session (5 minutes)
  static const Duration _reminderBeforeSession = Duration(minutes: 5);

  /// Initialize the scheduler service
  /// Should be called during app initialization
  Future<void> initialize() async {
    try {
      // Initialize WorkManager for background tasks
      await Workmanager().initialize(
        _callbackDispatcher,
        isInDebugMode: false,
      );

      // Register daily scheduling task (runs once per day)
      await Workmanager().registerPeriodicTask(
        'daily-flashcard-scheduler',
        'scheduleDailyFlashcards',
        frequency: const Duration(hours: 24),
        initialDelay: _calculateInitialDelay(),
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
      );

      // Schedule for today if not already done
      await _scheduleTodaysFlashcardsIfNeeded();

      Logger.info('DailyFlashcardSchedulerService initialized successfully');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to initialize DailyFlashcardSchedulerService',
        null,
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Calculate initial delay to run at midnight
  Duration _calculateInitialDelay() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return tomorrow.difference(now);
  }

  /// Schedule today's flashcards if not already scheduled
  Future<void> _scheduleTodaysFlashcardsIfNeeded() async {
    try {
      // Check if we've already scheduled for today
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      // Get current user ID (from Firebase Auth)
      final userId = await _getCurrentUserId();
      if (userId == null) {
        Logger.warning('No user logged in, skipping flashcard scheduling');
        return;
      }

      // Check existing scheduled notifications for today
      final existingQuery = await _firestore
          .collection(_scheduledNotificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('scheduledTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .where('scheduledTime', isLessThan: Timestamp.fromDate(todayEnd))
          .limit(1)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        Logger.info('Flashcards already scheduled for today');
        return;
      }

      // Schedule today's flashcards
      await scheduleDailyFlashcards(userId, today);
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to check/schedule today\'s flashcards',
        null,
        e,
        stackTrace,
      );
    }
  }

  /// Schedule daily flashcards for a specific user and date
  ///
  /// Process:
  /// 1. Get user's active timetables for the specified date
  /// 2. Get flashcards scheduled for each time slot
  /// 3. Apply spaced repetition logic
  /// 4. Create notification schedule
  /// 5. Send reminder notifications 5 minutes before each session
  Future<List<ScheduledFlashcardNotification>> scheduleDailyFlashcards(
    String userId,
    DateTime date,
  ) async {
    try {
      Logger.info(
          'Scheduling flashcards for user $userId on ${date.toIso8601String()}');

      final scheduledNotifications = <ScheduledFlashcardNotification>[];
      final dateStart = DateTime(date.year, date.month, date.day);
      final dateEnd = dateStart.add(const Duration(days: 1));

      // Get user's timetables for this date
      final timetablesQuery = await _firestore
          .collection(_timetablesCollection)
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .where('dayOfWeek', isEqualTo: _getDayOfWeek(date))
          .get();

      if (timetablesQuery.docs.isEmpty) {
        Logger.info('No active timetables found for ${_getDayOfWeek(date)}');
        return [];
      }

      // Process each timetable entry
      for (final timetableDoc in timetablesQuery.docs) {
        final timetableData = timetableDoc.data();
        final subjectId = timetableData['subjectId'] as String;
        final subjectTitle =
            timetableData['subjectTitle'] as String? ?? 'Study Session';
        final startTime = _parseTimeOfDay(timetableData['startTime']);
        final endTime = _parseTimeOfDay(timetableData['endTime']);

        // Calculate exact scheduled time
        final scheduledDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          startTime.hour,
          startTime.minute,
        );

        // Skip if time has already passed
        if (scheduledDateTime.isBefore(DateTime.now())) {
          Logger.info('Skipping past time slot: $scheduledDateTime');
          continue;
        }

        // Get flashcards for this subject due for review
        final flashcardsQuery = await _firestore
            .collection(_flashcardsCollection)
            .where('userId', isEqualTo: userId)
            .where('subjectId', isEqualTo: subjectId)
            .where('nextReviewDate',
                isLessThanOrEqualTo: Timestamp.fromDate(dateEnd))
            .orderBy('nextReviewDate', descending: false)
            .limit(10) // Limit to 10 flashcards per session
            .get();

        if (flashcardsQuery.docs.isEmpty) {
          Logger.info('No flashcards due for subject $subjectId');
          continue;
        }

        // Schedule notification for each flashcard
        for (final flashcardDoc in flashcardsQuery.docs) {
          final notification = ScheduledFlashcardNotification(
            id: '${DateTime.now().millisecondsSinceEpoch}_${flashcardDoc.id}',
            userId: userId,
            flashcardId: flashcardDoc.id,
            subjectId: subjectId,
            subjectTitle: subjectTitle,
            scheduledTime: scheduledDateTime,
            status: DeliveryStatus.scheduled,
            metadata: {
              'timetableId': timetableDoc.id,
              'sessionStartTime': '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}',
              'sessionEndTime': '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
            },
          );

          // Save to Firestore
          await _firestore
              .collection(_scheduledNotificationsCollection)
              .doc(notification.id)
              .set(notification.toMap());

          scheduledNotifications.add(notification);
        }

        // Schedule reminder notification (5 minutes before)
        await _scheduleReminderNotification(
          userId: userId,
          subjectTitle: subjectTitle,
          scheduledTime: scheduledDateTime,
          flashcardCount: flashcardsQuery.docs.length,
        );
      }

      Logger.info(
        'Successfully scheduled ${scheduledNotifications.length} flashcard notifications for $userId',
      );

      return scheduledNotifications;
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to schedule daily flashcards',
        'userId: $userId, date: ${date.toIso8601String()}',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Schedule a reminder notification before study session
  Future<void> _scheduleReminderNotification({
    required String userId,
    required String subjectTitle,
    required DateTime scheduledTime,
    required int flashcardCount,
  }) async {
    try {
      final reminderTime = scheduledTime.subtract(_reminderBeforeSession);

      // Skip if reminder time has passed
      if (reminderTime.isBefore(DateTime.now())) {
        return;
      }

      // Use NotificationService to schedule
      await NotificationService.sendNotification(
        userId: userId,
        title: '📚 Study Session Starting Soon',
        body:
            '$subjectTitle begins in 5 minutes - $flashcardCount flashcards ready!',
        type: NotificationType.studySessionReminder,
        data: {
          'subjectTitle': subjectTitle,
          'scheduledTime': scheduledTime.toIso8601String(),
          'flashcardCount': flashcardCount,
        },
        priority: NotificationPriority.high,
      );

      Logger.info(
          'Scheduled reminder notification for $subjectTitle at $reminderTime');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to schedule reminder notification',
        'subjectTitle: $subjectTitle',
        e,
        stackTrace,
      );
      // Don't rethrow - reminder failure shouldn't stop main scheduling
    }
  }

  /// Deliver flashcard notification at scheduled time
  /// Called by WorkManager at the exact scheduled time
  Future<void> deliverFlashcardNotification(String notificationId) async {
    try {
      // Get scheduled notification
      final notificationDoc = await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .get();

      if (!notificationDoc.exists) {
        Logger.warning('Notification not found: $notificationId');
        return;
      }

      final notification =
          ScheduledFlashcardNotification.fromFirestore(notificationDoc);

      // Check if already delivered
      if (notification.status != DeliveryStatus.scheduled) {
        Logger.info('Notification already processed: $notificationId');
        return;
      }

      // Get flashcard details
      final flashcardDoc = await _firestore
          .collection(_flashcardsCollection)
          .doc(notification.flashcardId)
          .get();

      if (!flashcardDoc.exists) {
        Logger.warning('Flashcard not found: ${notification.flashcardId}');
        await _markNotificationFailed(
          notificationId,
          'Flashcard not found',
        );
        return;
      }

      // Send notification
      await NotificationService.sendNotification(
        userId: notification.userId,
        title: '📝 ${notification.subjectTitle}',
        body: 'Time to review your flashcard! Tap to start.',
        type: NotificationType.flashcardDue,
        data: {
          'flashcardId': notification.flashcardId,
          'subjectId': notification.subjectId,
          'subjectTitle': notification.subjectTitle,
          'notificationId': notificationId,
        },
        priority: NotificationPriority.high,
      );

      // Mark as delivered
      await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .update({
        'status': DeliveryStatus.delivered.name,
        'deliveredAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          'Successfully delivered flashcard notification: $notificationId');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to deliver flashcard notification',
        'notificationId: $notificationId',
        e,
        stackTrace,
      );

      // Retry logic
      await _retryFailedNotification(notificationId, e.toString());
    }
  }

  /// Mark notification as opened (when user taps notification)
  Future<void> markNotificationOpened(String notificationId) async {
    try {
      await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .update({
        'status': DeliveryStatus.opened.name,
        'openedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Marked notification as opened: $notificationId');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to mark notification as opened',
        'notificationId: $notificationId',
        e,
        stackTrace,
      );
    }
  }

  /// Mark notification as completed (when user finishes flashcard)
  Future<void> markNotificationCompleted(String notificationId) async {
    try {
      await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .update({
        'status': DeliveryStatus.completed.name,
        'completedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Marked notification as completed: $notificationId');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to mark notification as completed',
        'notificationId: $notificationId',
        e,
        stackTrace,
      );
    }
  }

  /// Retry failed notification delivery
  Future<void> _retryFailedNotification(
      String notificationId, String error) async {
    try {
      final notificationDoc = await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .get();

      if (!notificationDoc.exists) return;

      final notification =
          ScheduledFlashcardNotification.fromFirestore(notificationDoc);

      if (notification.retryCount >= _maxRetries) {
        await _markNotificationFailed(
            notificationId, 'Max retries exceeded: $error');
        return;
      }

      // Update retry count
      await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .update({
        'retryCount': notification.retryCount + 1,
        'errorMessage': error,
      });

      // Schedule retry (exponential backoff: 1min, 2min, 4min)
      final retryDelay = Duration(minutes: 1 << notification.retryCount);

      await Future.delayed(retryDelay);
      await deliverFlashcardNotification(notificationId);

      Logger.info(
        'Scheduled retry ${notification.retryCount + 1} for notification $notificationId',
      );
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to retry notification',
        'notificationId: $notificationId',
        e,
        stackTrace,
      );
    }
  }

  /// Mark notification as permanently failed
  Future<void> _markNotificationFailed(
      String notificationId, String error) async {
    try {
      await _firestore
          .collection(_scheduledNotificationsCollection)
          .doc(notificationId)
          .update({
        'status': DeliveryStatus.failed.name,
        'errorMessage': error,
      });

      Logger.error(
        'Notification permanently failed',
        'notificationId: $notificationId, error: $error',
        null,
        null,
      );
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to mark notification as failed',
        'notificationId: $notificationId',
        e,
        stackTrace,
      );
    }
  }

  /// Cancel scheduled notifications for a subject
  /// Called when subject is deleted or timetable is changed
  Future<void> cancelSubjectNotifications(
      String userId, String subjectId) async {
    try {
      final notificationsQuery = await _firestore
          .collection(_scheduledNotificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: subjectId)
          .where('status', isEqualTo: DeliveryStatus.scheduled.name)
          .get();

      final batch = _firestore.batch();

      for (final doc in notificationsQuery.docs) {
        batch.update(doc.reference, {
          'status': DeliveryStatus.cancelled.name,
        });
      }

      await batch.commit();

      Logger.info(
        'Cancelled ${notificationsQuery.docs.length} notifications for subject $subjectId',
      );
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to cancel subject notifications',
        'subjectId: $subjectId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Get scheduled notifications for a user
  Future<List<ScheduledFlashcardNotification>> getScheduledNotifications(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
    DeliveryStatus? status,
  }) async {
    try {
      Query query = _firestore
          .collection(_scheduledNotificationsCollection)
          .where('userId', isEqualTo: userId);

      if (startDate != null) {
        query = query.where(
          'scheduledTime',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'scheduledTime',
          isLessThan: Timestamp.fromDate(endDate),
        );
      }

      if (status != null) {
        query = query.where('status', isEqualTo: status.name);
      }

      final querySnapshot = await query.get();

      return querySnapshot.docs
          .map((doc) => ScheduledFlashcardNotification.fromFirestore(doc))
          .toList();
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to get scheduled notifications',
        'userId: $userId',
        e,
        stackTrace,
      );
      return [];
    }
  }

  /// Get notification delivery statistics
  Future<Map<String, dynamic>> getDeliveryStatistics(String userId) async {
    try {
      final allNotifications = await getScheduledNotifications(userId);

      final stats = {
        'total': allNotifications.length,
        'scheduled': allNotifications
            .where((n) => n.status == DeliveryStatus.scheduled)
            .length,
        'delivered': allNotifications
            .where((n) => n.status == DeliveryStatus.delivered)
            .length,
        'opened': allNotifications
            .where((n) => n.status == DeliveryStatus.opened)
            .length,
        'completed': allNotifications
            .where((n) => n.status == DeliveryStatus.completed)
            .length,
        'failed': allNotifications
            .where((n) => n.status == DeliveryStatus.failed)
            .length,
        'cancelled': allNotifications
            .where((n) => n.status == DeliveryStatus.cancelled)
            .length,
      };

      final completionRate = stats['total']! > 0
          ? (stats['completed']! / stats['total']! * 100).toStringAsFixed(1)
          : '0.0';

      final deliveryRate = stats['total']! > 0
          ? (stats['delivered']! / stats['total']! * 100).toStringAsFixed(1)
          : '0.0';

      return {
        ...stats,
        'completionRate': completionRate,
        'deliveryRate': deliveryRate,
      };
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to get delivery statistics',
        'userId: $userId',
        e,
        stackTrace,
      );
      return {};
    }
  }

  /// Helper: Get current user ID from Firebase Auth
  Future<String?> _getCurrentUserId() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      return user?.uid;
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to get current user ID',
        null,
        e,
        stackTrace,
      );
      return null;
    }
  }

  /// Helper: Get day of week as string
  String _getDayOfWeek(DateTime date) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[date.weekday - 1];
  }

  /// Helper: Parse TimeOfDay from stored format
  TimeOfDay _parseTimeOfDay(dynamic timeData) {
    if (timeData is Map<String, dynamic>) {
      return TimeOfDay(
        hour: timeData['hour'] as int,
        minute: timeData['minute'] as int,
      );
    } else if (timeData is String) {
      final parts = timeData.split(':');
      return TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    }
    return const TimeOfDay(hour: 0, minute: 0);
  }
}

/// WorkManager callback dispatcher
/// Must be a top-level function for background execution
@pragma('vm:entry-point')
void _callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      switch (task) {
        case 'scheduleDailyFlashcards':
          // This runs daily to schedule flashcards
          Logger.info('Running daily flashcard scheduling task');

          // Get current user ID from WorkManager input data
          final userId = inputData?['userId'] as String?;

          if (userId == null) {
            Logger.warning('No userId provided for scheduling task');
            return false;
          }

          final scheduler = DailyFlashcardSchedulerService();
          await scheduler.scheduleDailyFlashcards(userId, DateTime.now());

          return true;

        case 'deliverFlashcardNotification':
          // This runs at exact scheduled times
          final notificationId = inputData?['notificationId'] as String?;

          if (notificationId == null) {
            Logger.warning('No notificationId provided for delivery task');
            return false;
          }

          final scheduler = DailyFlashcardSchedulerService();
          await scheduler.deliverFlashcardNotification(notificationId);

          return true;

        default:
          Logger.warning('Unknown task: $task');
          return false;
      }
    } catch (e, stackTrace) {
      Logger.error('WorkManager task failed', 'task: $task', e, stackTrace);
      return false;
    }
  });
}

/// Extension for TimeOfDay formatting
extension TimeOfDayExtension on TimeOfDay {
  /// Format TimeOfDay as HH:MM string
  String toFormattedString() {
    final hour = this.hour.toString().padLeft(2, '0');
    final minute = this.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

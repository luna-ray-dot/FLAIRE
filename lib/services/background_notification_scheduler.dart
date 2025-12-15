import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/notification_integration.dart';
import 'weekly_challenge_service.dart';
import 'season_reward_service.dart';
import 'ai_suggestion_service.dart';
import 'background_pipeline_service.dart';

/// Background Notification Scheduler
///
/// Handles scheduling and execution of background tasks for notifications:
/// - Daily flashcard due reminders
/// - Study streak reminders
/// - Streak at risk warnings (6 PM evening check)
/// - Daily reward available notifications
/// - Event reminders (24h and 1h before)
/// - Leaderboard position updates
/// - Spaced repetition review reminders (Phase 3 Enhancement #9)
///
/// Uses Workmanager plugin for reliable background execution
class BackgroundNotificationScheduler {
  static const String _dailyFlashcardCheck = 'dailyFlashcardCheck';
  static const String _studyStreakReminder = 'studyStreakReminder';
  static const String _streakAtRiskCheck = 'streakAtRiskCheck';
  static const String _dailyRewardCheck = 'dailyRewardCheck';
  static const String _weeklyChallengeAssignment = 'weeklyChallengeAssignment';
  static const String _seasonEndCheck = 'seasonEndCheck';
  static const String _aiSuggestions = 'aiSuggestions';
  static const String _eventReminders = 'eventReminders';
  static const String _leaderboardUpdate = 'leaderboardUpdate';
  static const String _spacedRepetitionReview = 'spacedRepetitionReview';

  /// Initialize background tasks
  static Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: kDebugMode,
    );

    debugPrint('BackgroundNotificationScheduler: Initialized');
  }

  /// Register all periodic tasks
  static Future<void> registerPeriodicTasks() async {
    // Daily flashcard check at 9:00 AM
    await Workmanager().registerPeriodicTask(
      _dailyFlashcardCheck,
      _dailyFlashcardCheck,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(9, 0), // 9:00 AM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Study streak reminder at 8:00 PM
    await Workmanager().registerPeriodicTask(
      _studyStreakReminder,
      _studyStreakReminder,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(20, 0), // 8:00 PM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Streak at risk warning at 6:00 PM (earlier than general reminder)
    await Workmanager().registerPeriodicTask(
      _streakAtRiskCheck,
      _streakAtRiskCheck,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(18, 0), // 6:00 PM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Daily reward available check at 7:00 AM
    await Workmanager().registerPeriodicTask(
      _dailyRewardCheck,
      _dailyRewardCheck,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(7, 0), // 7:00 AM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Weekly challenge assignment on Monday at 6:00 AM
    await Workmanager().registerPeriodicTask(
      _weeklyChallengeAssignment,
      _weeklyChallengeAssignment,
      frequency: const Duration(days: 7),
      initialDelay: _calculateDelayToNextMonday(6, 0), // Monday 6:00 AM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Season end check every day at midnight
    await Workmanager().registerPeriodicTask(
      _seasonEndCheck,
      _seasonEndCheck,
      frequency: const Duration(hours: 24),
      initialDelay:
          _calculateInitialDelay(0, 5), // 12:05 AM (just after midnight)
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // AI suggestions at 11:00 AM (optimal engagement time)
    await Workmanager().registerPeriodicTask(
      _aiSuggestions,
      _aiSuggestions,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(11, 0), // 11:00 AM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Event reminders check every hour
    await Workmanager().registerPeriodicTask(
      _eventReminders,
      _eventReminders,
      frequency: const Duration(hours: 1),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Leaderboard update once per day at 10:00 PM
    await Workmanager().registerPeriodicTask(
      _leaderboardUpdate,
      _leaderboardUpdate,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(22, 0), // 10:00 PM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    // Spaced repetition review reminder at 10:00 AM
    await Workmanager().registerPeriodicTask(
      _spacedRepetitionReview,
      _spacedRepetitionReview,
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(10, 0), // 10:00 AM
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    debugPrint(
        'BackgroundNotificationScheduler: All periodic tasks registered');
  }

  /// Cancel all periodic tasks
  static Future<void> cancelAllTasks() async {
    await Workmanager().cancelAll();
    debugPrint('BackgroundNotificationScheduler: All tasks cancelled');
  }

  /// Calculate initial delay to specific time
  static Duration _calculateInitialDelay(int targetHour, int targetMinute) {
    final now = DateTime.now();
    var scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      targetHour,
      targetMinute,
    );

    // If time has passed today, schedule for tomorrow
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    return scheduledTime.difference(now);
  }

  /// Calculate delay to next Monday at specific time
  static Duration _calculateDelayToNextMonday(
      int targetHour, int targetMinute) {
    final now = DateTime.now();
    var daysUntilMonday = (DateTime.monday - now.weekday) % 7;
    if (daysUntilMonday == 0) {
      // If today is Monday, check if time has passed
      final todayTarget =
          DateTime(now.year, now.month, now.day, targetHour, targetMinute);
      if (now.isAfter(todayTarget)) {
        daysUntilMonday = 7; // Next Monday
      }
    }

    final nextMonday = DateTime(now.year, now.month, now.day + daysUntilMonday,
        targetHour, targetMinute);
    return nextMonday.difference(now);
  }
}

/// Background task callback dispatcher
/// This function is called by Workmanager when background tasks execute
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    debugPrint('BackgroundTask: Executing $task');

    try {
      switch (task) {
        case 'dailyFlashcardCheck':
          await _checkDueFlashcards();
          break;
        case 'studyStreakReminder':
          await _sendStudyStreakReminders();
          break;
        case 'streakAtRiskCheck':
          await _sendStreakAtRiskWarnings();
          break;
        case 'dailyRewardCheck':
          await _sendDailyRewardNotifications();
          break;
        case 'weeklyChallengeAssignment':
          await WeeklyChallengeService.assignChallengesForAllUsers();
          break;
        case 'seasonEndCheck':
          await SeasonRewardService.checkAndEndExpiredSeasons();
          break;
        case 'aiSuggestions':
          await AISuggestionService.sendDailyAISuggestions();
          break;
        case 'eventReminders':
          await _sendEventReminders();
          break;
        case 'leaderboardUpdate':
          await _updateLeaderboardNotifications();
          break;
        case 'spacedRepetitionReview':
          await _sendSpacedRepetitionReminders();
          break;
        case 'document_pipeline_task':
        case 'document_pipeline_retry':
          // Handle document pipeline background tasks
          final success = await executePipelineTask(task, inputData);
          return Future.value(success);
        default:
          debugPrint('BackgroundTask: Unknown task $task');
      }

      return Future.value(true);
    } catch (e) {
      debugPrint('BackgroundTask: Error executing $task: $e');
      return Future.value(false);
    }
  });
}

/// Check for due flashcards and notify users
Future<void> _checkDueFlashcards() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final now = Timestamp.fromDate(DateTime.now());

    // Get all users with flashcards due today
    final usersSnapshot = await firestore.collection('users').get();

    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;

      // ✅ FIXED: Query root flashcards collection with userId filter
      // (Flashcards are stored in root collection, not user subcollection)
      final flashcardsSnapshot = await firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate', isLessThanOrEqualTo: now)
          .get();

      if (flashcardsSnapshot.docs.isNotEmpty) {
        final count = flashcardsSnapshot.docs.length;

        // Get first flashcard's subject for context
        final firstCard = flashcardsSnapshot.docs.first.data();
        final subjectId = firstCard['subject'] as String? ?? 'general';

        // Send notification
        await NotificationIntegration.flashcardsDue(
          userId: userId,
          count: count,
          subjectId: subjectId,
        );

        debugPrint(
            'BackgroundTask: Notified user $userId of $count due flashcards');
      }
    }
  } catch (e) {
    debugPrint('BackgroundTask: Error checking flashcards: $e');
  }
}

/// Send study streak reminders to users who haven't studied today
Future<void> _sendStudyStreakReminders() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    // Get all users
    final usersSnapshot = await firestore.collection('users').get();

    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      final userData = userDoc.data();

      // Check if user has a current streak
      final currentStreak = userData['currentStreak'] as int? ?? 0;
      if (currentStreak == 0) continue;

      // Check if user studied today
      final sessionsSnapshot = await firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime', isGreaterThanOrEqualTo: startOfDay)
          .limit(1)
          .get();

      // If no sessions today, send reminder
      if (sessionsSnapshot.docs.isEmpty) {
        await NotificationIntegration.studyStreakReminder(
          userId: userId,
          currentStreak: currentStreak,
        );

        debugPrint(
            'BackgroundTask: Sent streak reminder to user $userId (streak: $currentStreak)');
      }
    }
  } catch (e) {
    debugPrint('BackgroundTask: Error sending streak reminders: $e');
  }
}

/// Send event reminders (24h and 1h before)
Future<void> _sendEventReminders() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();
    final in24Hours = now.add(const Duration(hours: 24));

    // Get events in the next 24 hours
    final eventsSnapshot = await firestore
        .collection('events')
        .where('startTime', isGreaterThan: now)
        .where('startTime', isLessThan: in24Hours)
        .get();

    for (final eventDoc in eventsSnapshot.docs) {
      final eventData = eventDoc.data();
      final eventId = eventDoc.id;
      final eventTitle = eventData['title'] as String;
      final startTime = (eventData['startTime'] as Timestamp).toDate();
      final participants = eventData['participants'] as List<dynamic>? ?? [];

      final timeUntilEvent = startTime.difference(now);

      // Send 24-hour reminder
      if (timeUntilEvent.inHours >= 23 && timeUntilEvent.inHours <= 25) {
        for (final userId in participants) {
          await NotificationIntegration.eventReminder(
            userId: userId,
            eventTitle: eventTitle,
            eventId: eventId,
            eventDate: startTime,
            timeUntil: const Duration(hours: 24),
          );
        }
        debugPrint('BackgroundTask: Sent 24h reminder for event: $eventTitle');
      }

      // Send 1-hour reminder
      if (timeUntilEvent.inMinutes >= 50 && timeUntilEvent.inMinutes <= 70) {
        for (final userId in participants) {
          await NotificationIntegration.eventReminder(
            userId: userId,
            eventTitle: eventTitle,
            eventId: eventId,
            eventDate: startTime,
            timeUntil: const Duration(hours: 1),
          );
        }
        debugPrint('BackgroundTask: Sent 1h reminder for event: $eventTitle');
      }
    }
  } catch (e) {
    debugPrint('BackgroundTask: Error sending event reminders: $e');
  }
}

/// Update leaderboard position notifications
Future<void> _updateLeaderboardNotifications() async {
  try {
    final firestore = FirebaseFirestore.instance;

    // Get yesterday's leaderboard snapshot
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdaySnapshot = await firestore
        .collection('leaderboard_snapshots')
        .where('date', isEqualTo: yesterday.toIso8601String().split('T')[0])
        .limit(1)
        .get();

    if (yesterdaySnapshot.docs.isEmpty) {
      debugPrint('BackgroundTask: No yesterday leaderboard snapshot found');
      return;
    }

    final yesterdayData = yesterdaySnapshot.docs.first.data();
    final yesterdayPositions =
        yesterdayData['positions'] as Map<String, dynamic>;

    // Get today's leaderboard
    final todaySnapshot = await firestore
        .collection('users')
        .orderBy('totalXP', descending: true)
        .limit(100)
        .get();

    // Check for position changes
    for (var i = 0; i < todaySnapshot.docs.length; i++) {
      final userDoc = todaySnapshot.docs[i];
      final userId = userDoc.id;
      final newPosition = i + 1;
      final oldPosition = yesterdayPositions[userId] as int? ?? 999;

      // If moved up significantly (5+ positions), notify
      final positionChange = oldPosition - newPosition;
      if (positionChange >= 5) {
        await NotificationIntegration.leaderboardUpdate(
          userId: userId,
          newPosition: newPosition,
          oldPosition: oldPosition,
        );

        debugPrint(
            'BackgroundTask: Notified user $userId of leaderboard change: $oldPosition → $newPosition');
      }
    }

    // Save today's snapshot for tomorrow's comparison
    await firestore.collection('leaderboard_snapshots').add({
      'date': DateTime.now().toIso8601String().split('T')[0],
      'positions': {
        for (var i = 0; i < todaySnapshot.docs.length; i++)
          todaySnapshot.docs[i].id: i + 1,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (e) {
    debugPrint('BackgroundTask: Error updating leaderboard: $e');
  }
}

/// Send spaced repetition review reminders (Phase 3 Enhancement #9)
Future<void> _sendSpacedRepetitionReminders() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    // Get all users
    final usersSnapshot = await firestore.collection('users').get();

    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;

      // Check user's notification preferences
      final userData = userDoc.data();
      final notificationSettings =
          userData['notificationSettings'] as Map<String, dynamic>? ?? {};
      final reviewRemindersEnabled =
          notificationSettings['reviewReminders'] ?? true;

      if (!reviewRemindersEnabled) {
        continue; // Skip if user disabled review reminders
      }

      // Get lessons due for review today
      final reviewsSnapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('nextReview', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      if (reviewsSnapshot.docs.isEmpty) {
        continue; // No reviews due
      }

      final reviewCount = reviewsSnapshot.docs.length;

      // Get weak spots count
      final weakSpotsSnapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('weakSpot', isEqualTo: true)
          .get();

      final weakSpotsCount = weakSpotsSnapshot.docs.length;

      // Send review reminder notification
      await NotificationIntegration.spacedRepetitionReview(
        userId: userId,
        reviewCount: reviewCount,
        weakSpotsCount: weakSpotsCount,
      );

      debugPrint(
          'BackgroundTask: Sent review reminder to user $userId ($reviewCount reviews, $weakSpotsCount weak spots)');
    }
  } catch (e) {
    debugPrint('BackgroundTask: Error sending review reminders: $e');
  }
}

/// Send streak at risk warnings to users with significant streaks
/// who haven't studied today (sent at 6 PM as urgent warning)
Future<void> _sendStreakAtRiskWarnings() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    // Get users with streaks >= 3 days (significant enough to warn)
    final usersSnapshot = await firestore
        .collection('users')
        .where('currentStreak', isGreaterThanOrEqualTo: 3)
        .get();

    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      final userData = userDoc.data();
      final currentStreak = userData['currentStreak'] as int? ?? 0;

      // Check notification preferences
      final notificationSettings =
          userData['notificationSettings'] as Map<String, dynamic>? ?? {};
      final streakRemindersEnabled =
          notificationSettings['streakReminders'] ?? true;

      if (!streakRemindersEnabled) continue;

      // Check if user studied today
      final sessionsSnapshot = await firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .limit(1)
          .get();

      // If no sessions today and has significant streak, send urgent warning
      if (sessionsSnapshot.docs.isEmpty) {
        await NotificationIntegration.streakAtRisk(
          userId: userId,
          currentStreak: currentStreak,
          hoursRemaining: _calculateHoursUntilMidnight(),
        );

        debugPrint(
            'BackgroundTask: Sent streak at risk warning to user $userId (streak: $currentStreak)');
      }
    }
  } catch (e) {
    debugPrint('BackgroundTask: Error sending streak at risk warnings: $e');
  }
}

/// Calculate hours remaining until midnight
int _calculateHoursUntilMidnight() {
  final now = DateTime.now();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  return midnight.difference(now).inHours;
}

/// Send daily reward available notifications to users who haven't claimed today
Future<void> _sendDailyRewardNotifications() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final today = DateTime.now();
    final todayString =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    // Get all users
    final usersSnapshot = await firestore.collection('users').get();

    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      final userData = userDoc.data();

      // Check notification preferences
      final notificationSettings =
          userData['notificationSettings'] as Map<String, dynamic>? ?? {};
      final dailyRewardRemindersEnabled =
          notificationSettings['dailyRewardReminders'] ?? true;

      if (!dailyRewardRemindersEnabled) continue;

      // Check last daily reward claim
      final lastClaimDate = userData['lastDailyRewardClaim'] as String?;
      final currentLoginStreak = userData['loginStreak'] as int? ?? 1;

      // If hasn't claimed today, send notification
      if (lastClaimDate != todayString) {
        // Calculate day number for reward preview
        final dayNumber = (currentLoginStreak % 7) + 1;
        final rewardPreview = _getDailyRewardPreview(dayNumber);

        await NotificationIntegration.dailyRewardAvailable(
          userId: userId,
          dayNumber: dayNumber,
          rewardPreview: rewardPreview,
        );

        debugPrint(
            'BackgroundTask: Sent daily reward notification to user $userId (day $dayNumber)');
      }
    }
  } catch (e) {
    debugPrint('BackgroundTask: Error sending daily reward notifications: $e');
  }
}

/// Get preview text for daily reward based on day number
String _getDailyRewardPreview(int dayNumber) {
  switch (dayNumber) {
    case 1:
      return '50 LP';
    case 2:
      return '75 LP';
    case 3:
      return '100 LP';
    case 4:
      return '150 LP + Mystery Badge';
    case 5:
      return '200 LP';
    case 6:
      return '250 LP + XP Boost';
    case 7:
      return '🎁 500 LP + Premium Reward!';
    default:
      return 'Daily LP Bonus';
  }
}

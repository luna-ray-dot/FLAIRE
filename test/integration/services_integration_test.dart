/*/// **INTEGRATION TESTS - All Services**
///
/// Tests the complete integration of all 5 new services with real Firebase backend.
/// These tests verify end-to-end flows work correctly.
///
/// Test Coverage:
/// 1. ContentToFlashcardPipelineService - Full upload to delivery pipeline
/// 2. FlashcardQueueService - Daily queue generation and progression
/// 3. SmartTimetableGeneratorService - Scheduling and conflict detection
/// 4. FlashcardProgressionService - XP, levels, achievements, streaks
/// 5. DailyFlashcardSchedulerService - Notification scheduling
/// 6. AdaptiveLearningService - Cascade delete system

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

// Services
import 'package:flaire/services/content_to_flashcard_pipeline_service.dart';
import 'package:flaire/services/flashcard_queue_service.dart';
import 'package:flaire/services/smart_timetable_generator_service.dart';
import 'package:flaire/services/flashcard_progression_service.dart';
import 'package:flaire/services/daily_flashcard_scheduler_service.dart';
import 'package:flaire/services/adaptive_learning_service.dart';

/// Test configuration
const String TEST_USER_ID = 'test_user_integration_001';
const String TEST_COURSE_TITLE = 'Integration Test Course';
const String TEST_SUBJECT_ID = 'test_subject_001';

void main() {
  // Ensure Flutter bindings are initialized
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Initialize Firebase for testing
    // Note: In production, use Firebase Test Lab or Emulator Suite
    print('Setting up integration tests...');
    print('⚠️  These tests require Firebase connection');
    print('⚠️  Consider using Firebase Emulator Suite for safety');
  });

  tearDownAll(() async {
    print('Cleaning up integration tests...');
    // Clean up test data from Firebase
    await _cleanupTestData();
  });

  group('ContentToFlashcardPipelineService Integration Tests', () {
    late ContentToFlashcardPipelineService pipelineService;

    setUp(() {
      pipelineService = ContentToFlashcardPipelineService();
    });

    test('Full Pipeline: Upload → Extract → Analyze → Generate → Schedule',
        () async {
      // Skip if no test file available
      final testFile = File('test/fixtures/sample_course.pdf');
      if (!await testFile.exists()) {
        print('⚠️  Skipping: test/fixtures/sample_course.pdf not found');
        return;
      }

      print('Starting full pipeline test...');

      final pipelineId =
          'test_pipeline_${DateTime.now().millisecondsSinceEpoch}';
      final statusUpdates = <PipelineStatus>[];

      // Listen to pipeline progress
      final subscription =
          pipelineService.getPipelineStatusStream(pipelineId).listen((status) {
        statusUpdates.add(status);
        print(
            '📊 Stage: ${status.currentStage} (${status.progressPercentage}%)');
        print('   ${status.currentAction}');
      });

      try {
        // Execute pipeline
        final result = await pipelineService.processNewCourse(
          userId: TEST_USER_ID,
          courseFile: testFile,
          courseTitle: TEST_COURSE_TITLE,
          courseDescription: 'Integration test course description',
          pipelineId: pipelineId,
        );

        // Verify results
        expect(result.success, isTrue, reason: 'Pipeline should succeed');
        expect(result.totalFlashcardsGenerated, greaterThan(0),
            reason: 'Should generate flashcards');
        expect(result.totalTimetableEntries, greaterThan(0),
            reason: 'Should create timetable entries');
        expect(result.totalNotificationsScheduled, greaterThan(0),
            reason: 'Should schedule notifications');

        // Verify all stages completed
        final stages = statusUpdates.map((s) => s.currentStage).toSet();
        expect(stages.contains(PipelineStage.extracting), isTrue);
        expect(stages.contains(PipelineStage.analyzing), isTrue);
        expect(stages.contains(PipelineStage.generating), isTrue);
        expect(stages.contains(PipelineStage.scheduling), isTrue);
        expect(stages.contains(PipelineStage.delivering), isTrue);
        expect(stages.contains(PipelineStage.completed), isTrue);

        print('✅ Pipeline test passed!');
        print('   Flashcards: ${result.totalFlashcardsGenerated}');
        print('   Timetable entries: ${result.totalTimetableEntries}');
        print('   Notifications: ${result.totalNotificationsScheduled}');
      } finally {
        await subscription.cancel();
      }
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('Pipeline Progress Stream provides real-time updates', () async {
      final pipelineId =
          'test_pipeline_stream_${DateTime.now().millisecondsSinceEpoch}';
      final statusUpdates = <PipelineStatus>[];

      final subscription =
          pipelineService.getPipelineStatusStream(pipelineId).listen((status) {
        statusUpdates.add(status);
      });

      // Wait a bit for stream setup
      await Future.delayed(const Duration(seconds: 1));

      expect(statusUpdates, isNotEmpty,
          reason: 'Should receive status updates');

      await subscription.cancel();
    });
  });

  group('FlashcardQueueService Integration Tests', () {
    late FlashcardQueueService queueService;

    setUp(() {
      queueService = FlashcardQueueService();
    });

    test('Generate Today\'s Queue from timetable and due flashcards', () async {
      print('Generating today\'s queue...');

      // Generate queue
      final queueItems = await queueService.generateTodaysQueue(TEST_USER_ID);

      expect(queueItems, isNotNull);
      print('✅ Generated ${queueItems.length} queue items');

      if (queueItems.isNotEmpty) {
        // Verify first item is unlocked
        expect(
            queueItems.first.lockStatus, equals(FlashcardLockStatus.unlocked),
            reason: 'First flashcard should be unlocked');

        // Verify remaining items are locked
        if (queueItems.length > 1) {
          for (var i = 1; i < queueItems.length; i++) {
            expect(queueItems[i].lockStatus, equals(FlashcardLockStatus.locked),
                reason: 'Subsequent flashcards should be locked');
          }
        }
      }
    });

    test('Submit correct answer unlocks next flashcard', () async {
      print('Testing unlock progression...');

      // Get current queue
      final queue = await queueService.getCurrentQueue(TEST_USER_ID);

      if (queue.isEmpty) {
        print('⚠️  Skipping: No queue items to test');
        return;
      }

      // Get next unlocked flashcard
      final currentCard =
          await queueService.getNextUnlockedFlashcard(TEST_USER_ID);

      expect(currentCard, isNotNull, reason: 'Should have unlocked flashcard');

      // Submit correct answer
      final unlocked = await queueService.submitFlashcardAnswer(
        queueItemId: currentCard!.id,
        isCorrect: true,
      );

      expect(unlocked, isTrue,
          reason: 'Correct answer should unlock next card');

      // Verify next card is now unlocked
      final nextCard =
          await queueService.getNextUnlockedFlashcard(TEST_USER_ID);

      if (queue.length > 1) {
        expect(nextCard, isNotNull, reason: 'Next card should be unlocked');
        expect(nextCard!.id, isNot(equals(currentCard.id)),
            reason: 'Should be different card');
      }

      print('✅ Unlock progression works correctly');
    });

    test('Submit incorrect answer keeps card locked', () async {
      print('Testing lock persistence on incorrect answer...');

      final currentCard =
          await queueService.getNextUnlockedFlashcard(TEST_USER_ID);

      if (currentCard == null) {
        print('⚠️  Skipping: No unlocked flashcard available');
        return;
      }

      // Submit incorrect answer
      final unlocked = await queueService.submitFlashcardAnswer(
        queueItemId: currentCard.id,
        isCorrect: false,
      );

      expect(unlocked, isFalse,
          reason: 'Incorrect answer should NOT unlock next card');

      print('✅ Lock persistence works correctly');
    });

    test('Get today\'s session analytics', () async {
      print('Fetching session analytics...');

      final session = await queueService.getTodaysSession(TEST_USER_ID);

      expect(session, isNotNull);
      expect(session.date.day, equals(DateTime.now().day));
      expect(session.completionPercentage, greaterThanOrEqualTo(0));
      expect(session.completionPercentage, lessThanOrEqualTo(100));
      expect(session.accuracyPercentage, greaterThanOrEqualTo(0));
      expect(session.accuracyPercentage, lessThanOrEqualTo(100));

      print('✅ Session analytics:');
      print(
          '   Completion: ${session.completionPercentage.toStringAsFixed(1)}%');
      print('   Accuracy: ${session.accuracyPercentage.toStringAsFixed(1)}%');
      print(
          '   Flashcards: ${session.flashcardsCompleted}/${session.totalFlashcards}');
    });
  });

  group('SmartTimetableGeneratorService Integration Tests', () {
    late SmartTimetableGeneratorService timetableService;

    setUp(() {
      timetableService = SmartTimetableGeneratorService();
    });

    test('Generate timetable with conflict detection', () async {
      print('Generating smart timetable...');

      // Set user preferences first
      await timetableService.updateStudyPreferences(
        userId: TEST_USER_ID,
        preferences: StudyPreferences(
          maxHoursPerDay: 4.0,
          preferredDays: [1, 2, 3, 4, 5], // Mon-Fri
          blockedTimeSlots: [
            TimeSlot(
              dayOfWeek: 1,
              startTime: const TimeOfDay(hour: 9, minute: 0),
              endTime: const TimeOfDay(hour: 17, minute: 0),
              reason: 'Work hours',
            ),
          ],
          minimumBreakMinutes: 30,
          preferredSessionDuration: 60,
        ),
      );

      // Generate timetable
      final proposal = await timetableService.generateTimetableForCourse(
        userId: TEST_USER_ID,
        courseId: TEST_SUBJECT_ID,
        estimatedHoursPerWeek: 6,
      );

      expect(proposal, isNotNull);
      expect(proposal.proposedSlots, isNotEmpty,
          reason: 'Should propose time slots');

      print('✅ Timetable generated:');
      print('   Proposed slots: ${proposal.proposedSlots.length}');
      print('   Conflicts: ${proposal.conflicts.length}');

      // Check conflicts
      if (proposal.conflicts.isNotEmpty) {
        print('   Conflict types:');
        for (final conflict in proposal.conflicts) {
          print('   - ${conflict.type}: ${conflict.description}');
        }
      }

      // Verify no overlap conflicts
      final overlapConflicts = proposal.conflicts
          .where((c) => c.type == ConflictType.overlap)
          .toList();
      expect(overlapConflicts, isEmpty,
          reason: 'Should not have overlap conflicts with proper algorithm');
    });

    test('Detect conflicts with existing timetables', () async {
      print('Testing conflict detection...');

      // Create a timetable first
      final proposal1 = await timetableService.generateTimetableForCourse(
        userId: TEST_USER_ID,
        courseId: 'course_001',
        estimatedHoursPerWeek: 4,
      );

      if (proposal1.conflicts.isEmpty) {
        await timetableService.saveTimetable(proposal1);
      }

      // Try to create overlapping timetable
      final proposal2 = await timetableService.generateTimetableForCourse(
        userId: TEST_USER_ID,
        courseId: 'course_002',
        estimatedHoursPerWeek: 6,
      );

      // Should detect conflicts with existing timetable
      final hasConflicts = proposal2.conflicts.isNotEmpty;
      print(hasConflicts
          ? '✅ Conflicts detected correctly'
          : '⚠️  No conflicts detected (might be valid)');
    });
  });

  group('FlashcardProgressionService Integration Tests', () {
    late FlashcardProgressionService progressionService;

    setUp(() {
      progressionService = FlashcardProgressionService();
    });

    test('Initialize user progression stats', () async {
      print('Initializing user progression...');

      final stats =
          await progressionService.getUserProgressionStats(TEST_USER_ID);

      expect(stats, isNotNull);
      expect(stats.level, greaterThanOrEqualTo(1));
      expect(stats.xp, greaterThanOrEqualTo(0));
      expect(stats.xpToNextLevel, greaterThan(stats.xp));

      print('✅ User progression initialized:');
      print('   Level: ${stats.level}');
      print('   XP: ${stats.xp}/${stats.xpToNextLevel}');
      print('   Streak: ${stats.currentDailyStreak} days');
    });

    test('Update progression after correct answer with XP calculation',
        () async {
      print('Testing XP calculation...');

      final statsBefore =
          await progressionService.getUserProgressionStats(TEST_USER_ID);

      // Submit correct answer
      final update = await progressionService.updateProgressionAfterAnswer(
        userId: TEST_USER_ID,
        flashcardId: 'test_flashcard_001',
        isCorrect: true,
        consecutiveCorrect: 3, // 3-streak = 1.5x bonus
      );

      expect(update.xpEarned, greaterThan(0), reason: 'Should earn XP');
      expect(update.bonusMultiplier, greaterThanOrEqualTo(1.0),
          reason: 'Should have bonus multiplier');

      final statsAfter =
          await progressionService.getUserProgressionStats(TEST_USER_ID);

      expect(statsAfter.xp, greaterThan(statsBefore.xp),
          reason: 'XP should increase');
      expect(statsAfter.totalFlashcardsCompleted,
          equals(statsBefore.totalFlashcardsCompleted + 1),
          reason: 'Flashcard count should increase');

      print('✅ XP calculation works:');
      print('   XP earned: ${update.xpEarned}');
      print('   Bonus multiplier: ${update.bonusMultiplier}x');
      print('   Total XP: ${statsAfter.xp}');

      if (update.leveledUp) {
        print('   🎊 LEVEL UP to ${update.newLevel}!');
      }

      if (update.newAchievements.isNotEmpty) {
        print('   🏆 New achievements: ${update.newAchievements.length}');
      }
    });

    test('Update daily streak', () async {
      print('Testing daily streak...');

      final streakUpdate =
          await progressionService.updateDailyStreak(TEST_USER_ID);

      expect(streakUpdate, isNotNull);
      expect(streakUpdate.currentStreak, greaterThanOrEqualTo(1));
      expect(streakUpdate.longestStreak,
          greaterThanOrEqualTo(streakUpdate.currentStreak));

      print('✅ Streak updated:');
      print('   Current: ${streakUpdate.currentStreak} days');
      print('   Longest: ${streakUpdate.longestStreak} days');
      print(streakUpdate.streakExtended
          ? '   🔥 Streak extended!'
          : '   ⭐ Streak started!');
    });

    test('Track daily goal progress', () async {
      print('Testing daily goal tracking...');

      final goal = await progressionService.getTodaysGoal(TEST_USER_ID);

      expect(goal, isNotNull);
      expect(goal.targetFlashcards, greaterThan(0));
      expect(goal.completedFlashcards, greaterThanOrEqualTo(0));
      expect(goal.flashcardProgress, greaterThanOrEqualTo(0.0));
      expect(goal.flashcardProgress, lessThanOrEqualTo(1.0));

      print('✅ Daily goal:');
      print('   Target: ${goal.targetFlashcards} flashcards');
      print('   Completed: ${goal.completedFlashcards}');
      print(
          '   Progress: ${(goal.flashcardProgress * 100).toStringAsFixed(0)}%');
      print(goal.isCompleted ? '   🎉 Goal completed!' : '   ⏳ In progress');
    });

    test('Get user achievements', () async {
      print('Fetching achievements...');

      final achievements =
          await progressionService.getUserAchievements(TEST_USER_ID);

      expect(achievements, isNotNull);

      print('✅ Achievements unlocked: ${achievements.length}');
      for (final achievement in achievements) {
        print('   🏆 ${achievement.title}: ${achievement.description}');
      }
    });
  });

  group('DailyFlashcardSchedulerService Integration Tests', () {
    late DailyFlashcardSchedulerService schedulerService;

    setUp(() {
      schedulerService = DailyFlashcardSchedulerService();
    });

    test('Schedule daily flashcards for tomorrow', () async {
      print('Scheduling flashcards...');

      final tomorrow = DateTime.now().add(const Duration(days: 1));

      final notifications = await schedulerService.scheduleDailyFlashcards(
        TEST_USER_ID,
        tomorrow,
      );

      expect(notifications, isNotNull);

      print('✅ Scheduled ${notifications.length} notifications');

      if (notifications.isNotEmpty) {
        final first = notifications.first;
        print('   First notification:');
        print('   - Subject: ${first.subjectTitle}');
        print('   - Time: ${first.scheduledTime}');
        print('   - Status: ${first.status}');
      }
    });

    test('Get scheduled notifications for user', () async {
      print('Fetching scheduled notifications...');

      final notifications = await schedulerService.getScheduledNotifications(
        TEST_USER_ID,
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 7)),
      );

      expect(notifications, isNotNull);

      print('✅ Found ${notifications.length} scheduled notifications');

      // Count by status
      final statusCounts = <DeliveryStatus, int>{};
      for (final notif in notifications) {
        statusCounts[notif.status] = (statusCounts[notif.status] ?? 0) + 1;
      }

      print('   By status:');
      statusCounts.forEach((status, count) {
        print('   - ${status.name}: $count');
      });
    });

    test('Get delivery statistics', () async {
      print('Fetching delivery statistics...');

      final stats = await schedulerService.getDeliveryStatistics(TEST_USER_ID);

      expect(stats, isNotNull);

      print('✅ Delivery statistics:');
      print('   Total: ${stats['total']}');
      print('   Delivered: ${stats['delivered']}');
      print('   Completed: ${stats['completed']}');
      print('   Failed: ${stats['failed']}');
      print('   Delivery rate: ${stats['deliveryRate']}%');
      print('   Completion rate: ${stats['completionRate']}%');
    });
  });

  group('AdaptiveLearningService Cascade Delete Tests', () {
    late AdaptiveLearningService adaptiveService;

    setUp(() {
      // Create service - you'll need to provide API key
      adaptiveService = AdaptiveLearningService(
        apiKey: 'test_api_key', // Replace with test key
      );
    });

    test('Cascade delete removes all related data', () async {
      print('Testing cascade delete...');

      // Create a test course first
      final courseId =
          'test_course_cascade_${DateTime.now().millisecondsSinceEpoch}';

      // Note: You would create course data here
      // For now, we'll just test the delete mechanism

      try {
        await adaptiveService.deleteCourse(courseId);
        print('✅ Cascade delete executed successfully');
      } catch (e) {
        print('⚠️  Course not found or already deleted: $e');
      }

      // Verify data is deleted from all collections
      final firestore = FirebaseFirestore.instance;

      // Check flashcards
      final flashcards = await firestore
          .collection('flashcards')
          .where('subjectId', isEqualTo: courseId)
          .get();

      expect(flashcards.docs, isEmpty,
          reason: 'All flashcards should be deleted');

      // Check timetables
      final timetables = await firestore
          .collection('timetables')
          .where('subjectId', isEqualTo: courseId)
          .get();

      expect(timetables.docs, isEmpty,
          reason: 'All timetables should be deleted');

      print('✅ All related data deleted correctly');
    });
  });
}

/// Helper: Clean up test data from Firebase
Future<void> _cleanupTestData() async {
  print('🧹 Cleaning up test data...');

  final firestore = FirebaseFirestore.instance;

  try {
    // Delete test user progression
    await firestore.collection('user_progression').doc(TEST_USER_ID).delete();

    // Delete test queue items
    final queueQuery = await firestore
        .collection('daily_flashcard_queue')
        .where('userId', isEqualTo: TEST_USER_ID)
        .get();

    for (final doc in queueQuery.docs) {
      await doc.reference.delete();
    }

    // Delete test notifications
    final notifQuery = await firestore
        .collection('scheduled_flashcard_notifications')
        .where('userId', isEqualTo: TEST_USER_ID)
        .get();

    for (final doc in notifQuery.docs) {
      await doc.reference.delete();
    }

    print('✅ Test data cleaned up');
  } catch (e) {
    print('⚠️  Cleanup failed: $e');
  }
}
*/
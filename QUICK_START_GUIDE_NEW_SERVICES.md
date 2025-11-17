# 🚀 QUICK START GUIDE - New Services Integration

## Overview

This guide shows how to use the 5 new enterprise-grade services implemented in Phases 1-6.

---

## 1. Content Pipeline - Upload to Delivery

### Use Case: User uploads a PDF course document

```dart
import 'package:flaire/services/content_to_flashcard_pipeline_service.dart';

final pipelineService = ContentToFlashcardPipelineService();

// Start the pipeline
final pipelineId = 'pipeline_${DateTime.now().millisecondsSinceEpoch}';

// Listen to real-time progress
pipelineService.getPipelineStatusStream(pipelineId).listen((status) {
  print('Stage: ${status.currentStage}');
  print('Progress: ${status.progressPercentage}%');
  print('Current Action: ${status.currentAction}');
  
  if (status.currentStage == PipelineStage.completed) {
    print('✅ Pipeline complete!');
    print('Total flashcards: ${status.totalFlashcardsGenerated}');
    print('Total time: ${status.estimatedTimeRemaining}');
  }
});

// Execute pipeline
try {
  final result = await pipelineService.processNewCourse(
    userId: currentUserId,
    courseFile: selectedFile,
    courseTitle: 'Introduction to Quantum Physics',
    courseDescription: 'MIT Course 8.04',
    pipelineId: pipelineId,
  );
  
  print('🎉 Success!');
  print('Flashcards generated: ${result.totalFlashcardsGenerated}');
  print('Notifications scheduled: ${result.totalNotificationsScheduled}');
  print('Timetable entries: ${result.totalTimetableEntries}');
} catch (e) {
  print('❌ Pipeline failed: $e');
}
```

### UI Widget Example:

```dart
class PipelineProgressWidget extends StatelessWidget {
  final String pipelineId;
  
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PipelineStatus>(
      stream: pipelineService.getPipelineStatusStream(pipelineId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return CircularProgressIndicator();
        
        final status = snapshot.data!;
        
        return Column(
          children: [
            // Progress bar
            LinearProgressIndicator(
              value: status.progressPercentage / 100,
            ),
            
            // Stage indicator
            Text('Stage: ${_getStageText(status.currentStage)}'),
            
            // Current action
            Text(status.currentAction),
            
            // Stage breakdown
            _buildStageList(status),
          ],
        );
      },
    );
  }
  
  String _getStageText(PipelineStage stage) {
    switch (stage) {
      case PipelineStage.extracting:
        return '📄 Extracting document...';
      case PipelineStage.analyzing:
        return '🔍 Analyzing content...';
      case PipelineStage.generating:
        return '🎴 Generating flashcards...';
      case PipelineStage.scheduling:
        return '📅 Creating timetable...';
      case PipelineStage.delivering:
        return '🔔 Scheduling notifications...';
      case PipelineStage.completed:
        return '✅ Complete!';
    }
  }
}
```

---

## 2. Daily Queue System - Unlock Progression

### Use Case: Display today's flashcards with lock/unlock mechanics

```dart
import 'package:flaire/services/flashcard_queue_service.dart';

final queueService = FlashcardQueueService();

// Generate today's queue (call once per day, typically on app launch)
await queueService.generateTodaysQueue(currentUserId);

// Get current queue
final queueItems = await queueService.getCurrentQueue(currentUserId);

// Get next unlocked flashcard
final nextCard = await queueService.getNextUnlockedFlashcard(currentUserId);

if (nextCard != null) {
  // Show flashcard to user
  showFlashcard(nextCard);
}

// After user answers
final isCorrect = userAnswer == correctAnswer;

final unlocked = await queueService.submitFlashcardAnswer(
  queueItemId: nextCard.id,
  isCorrect: isCorrect,
);

if (unlocked) {
  // Show success animation
  showSuccessAnimation();
  
  // Get next card
  final nextCard = await queueService.getNextUnlockedFlashcard(currentUserId);
  if (nextCard != null) {
    showFlashcard(nextCard);
  }
} else {
  // Show "try again" message
  showRetryMessage();
}

// Get session stats
final session = await queueService.getTodaysSession(currentUserId);
print('Completion: ${session.completionPercentage}%');
print('Accuracy: ${session.accuracyPercentage}%');
```

### UI Widget Example:

```dart
class FlashcardQueueWidget extends StatefulWidget {
  @override
  _FlashcardQueueWidgetState createState() => _FlashcardQueueWidgetState();
}

class _FlashcardQueueWidgetState extends State<FlashcardQueueWidget> {
  FlashcardQueueItem? currentCard;
  DailyQueueSession? session;
  
  @override
  void initState() {
    super.initState();
    _loadQueue();
  }
  
  Future<void> _loadQueue() async {
    final next = await queueService.getNextUnlockedFlashcard(userId);
    final stats = await queueService.getTodaysSession(userId);
    
    setState(() {
      currentCard = next;
      session = stats;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    if (currentCard == null) {
      return Center(
        child: Text('🎉 Queue complete! Great work!'),
      );
    }
    
    return Column(
      children: [
        // Session stats
        LinearProgressIndicator(
          value: session?.completionPercentage ?? 0.0 / 100,
        ),
        Text('${session?.flashcardsCompleted ?? 0} / ${session?.totalFlashcards ?? 0}'),
        
        // Flashcard
        FlashcardWidget(
          flashcard: currentCard!.flashcard,
          onAnswer: _handleAnswer,
        ),
        
        // Lock indicator for next cards
        Text('🔒 ${_getRemainingLocked()} cards locked'),
      ],
    );
  }
  
  Future<void> _handleAnswer(bool isCorrect) async {
    final unlocked = await queueService.submitFlashcardAnswer(
      queueItemId: currentCard!.id,
      isCorrect: isCorrect,
    );
    
    if (unlocked) {
      // Play unlock sound/animation
      await _playUnlockAnimation();
    }
    
    // Load next card
    await _loadQueue();
  }
}
```

---

## 3. Smart Timetable Generator - Auto-Scheduling

### Use Case: Generate optimal study schedule for a new course

```dart
import 'package:flaire/services/smart_timetable_generator_service.dart';

final timetableService = SmartTimetableGeneratorService();

// Set user preferences
await timetableService.updateStudyPreferences(
  userId: currentUserId,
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

// Generate timetable for new course
final proposal = await timetableService.generateTimetableForCourse(
  userId: currentUserId,
  courseId: newCourseId,
  estimatedHoursPerWeek: 6,
);

// Check for conflicts
if (proposal.conflicts.isNotEmpty) {
  print('⚠️ Conflicts detected:');
  for (final conflict in proposal.conflicts) {
    print('- ${conflict.type}: ${conflict.description}');
  }
  
  // Show user conflicts and ask for resolution
  showConflictDialog(proposal.conflicts);
} else {
  print('✅ No conflicts!');
}

// Preview proposed schedule
print('Proposed schedule:');
for (final slot in proposal.proposedSlots) {
  print('${_getDayName(slot.dayOfWeek)}: ${slot.startTime} - ${slot.endTime}');
}

// Save timetable
await timetableService.saveTimetable(proposal);
```

### UI Widget Example:

```dart
class TimetableGeneratorWidget extends StatefulWidget {
  final String courseId;
  
  @override
  _TimetableGeneratorWidgetState createState() => _TimetableGeneratorWidgetState();
}

class _TimetableGeneratorWidgetState extends State<TimetableGeneratorWidget> {
  TimetableProposal? proposal;
  bool isLoading = false;
  
  Future<void> _generateTimetable() async {
    setState(() => isLoading = true);
    
    try {
      final result = await timetableService.generateTimetableForCourse(
        userId: currentUserId,
        courseId: widget.courseId,
        estimatedHoursPerWeek: 6,
      );
      
      setState(() {
        proposal = result;
        isLoading = false;
      });
      
      // Check conflicts
      if (result.conflicts.isNotEmpty) {
        _showConflictDialog();
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate timetable: $e')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator());
    }
    
    if (proposal == null) {
      return ElevatedButton(
        onPressed: _generateTimetable,
        child: Text('Generate Smart Schedule'),
      );
    }
    
    return Column(
      children: [
        // Conflict warnings
        if (proposal!.conflicts.isNotEmpty)
          ConflictWarningWidget(conflicts: proposal!.conflicts),
        
        // Proposed schedule
        ...proposal!.proposedSlots.map((slot) => TimeSlotCard(slot: slot)),
        
        // Actions
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton(
              onPressed: () => setState(() => proposal = null),
              child: Text('Regenerate'),
            ),
            ElevatedButton(
              onPressed: _saveTimetable,
              child: Text('Accept Schedule'),
            ),
          ],
        ),
      ],
    );
  }
  
  Future<void> _saveTimetable() async {
    await timetableService.saveTimetable(proposal!);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ Timetable saved!')),
    );
  }
}
```

---

## 4. Gamification System - XP, Levels, Achievements

### Use Case: Update progression after flashcard answer

```dart
import 'package:flaire/services/flashcard_progression_service.dart';

final progressionService = FlashcardProgressionService();

// Get user stats
final stats = await progressionService.getUserProgressionStats(currentUserId);

print('Level: ${stats.level}');
print('XP: ${stats.xp} / ${stats.xpToNextLevel}');
print('Streak: ${stats.currentDailyStreak} days');
print('Accuracy: ${(stats.accuracy * 100).toStringAsFixed(1)}%');

// After flashcard answer
final update = await progressionService.updateProgressionAfterAnswer(
  userId: currentUserId,
  flashcardId: flashcardId,
  isCorrect: true,
  consecutiveCorrect: 5, // From queue service
);

print('🎉 +${update.xpEarned} XP (${update.bonusMultiplier}x bonus)');

if (update.leveledUp) {
  print('🎊 LEVEL UP! Now level ${update.newLevel}!');
  showLevelUpAnimation();
}

if (update.newAchievements.isNotEmpty) {
  for (final achievement in update.newAchievements) {
    print('🏆 Achievement unlocked: ${achievement.title}');
    showAchievementNotification(achievement);
  }
}

// Get today's goal
final goal = await progressionService.getTodaysGoal(currentUserId);
print('Daily goal: ${goal.completedFlashcards} / ${goal.targetFlashcards}');
print('Progress: ${(goal.flashcardProgress * 100).toStringAsFixed(0)}%');

// Update daily streak
final streakUpdate = await progressionService.updateDailyStreak(currentUserId);
if (streakUpdate.streakExtended) {
  print('🔥 Streak extended to ${streakUpdate.currentStreak} days!');
}
```

### UI Widget Example:

```dart
class GamificationDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProgressionStats>(
      future: progressionService.getUserProgressionStats(currentUserId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return CircularProgressIndicator();
        
        final stats = snapshot.data!;
        
        return Column(
          children: [
            // Level badge
            LevelBadge(level: stats.level),
            
            // XP progress bar
            Column(
              children: [
                LinearProgressIndicator(
                  value: stats.levelProgress,
                ),
                Text('${stats.xp} / ${stats.xpToNextLevel} XP'),
              ],
            ),
            
            // Streak counter
            Row(
              children: [
                Icon(Icons.local_fire_department, color: Colors.orange),
                Text('${stats.currentDailyStreak} day streak'),
              ],
            ),
            
            // Stats grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              children: [
                StatCard(
                  title: 'Flashcards',
                  value: '${stats.totalFlashcardsCompleted}',
                  icon: Icons.layers,
                ),
                StatCard(
                  title: 'Accuracy',
                  value: '${(stats.accuracy * 100).toStringAsFixed(0)}%',
                  icon: Icons.check_circle,
                ),
                StatCard(
                  title: 'Longest Streak',
                  value: '${stats.longestDailyStreak} days',
                  icon: Icons.trending_up,
                ),
                StatCard(
                  title: 'Achievements',
                  value: '${stats.achievementsUnlocked.length}',
                  icon: Icons.emoji_events,
                ),
              ],
            ),
            
            // Daily goal
            FutureBuilder<DailyGoal>(
              future: progressionService.getTodaysGoal(currentUserId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return SizedBox();
                
                final goal = snapshot.data!;
                
                return DailyGoalCard(
                  completedFlashcards: goal.completedFlashcards,
                  targetFlashcards: goal.targetFlashcards,
                  progress: goal.flashcardProgress,
                );
              },
            ),
          ],
        );
      },
    );
  }
}
```

---

## 5. Push Notifications - Automatic Scheduling

### Use Case: Schedule daily flashcard notifications

```dart
import 'package:flaire/services/daily_flashcard_scheduler_service.dart';

final schedulerService = DailyFlashcardSchedulerService();

// Initialize WorkManager (call once on app startup)
await schedulerService.initialize();

// Schedule notifications for today
final tomorrow = DateTime.now().add(Duration(days: 1));
final notifications = await schedulerService.scheduleDailyFlashcards(
  currentUserId,
  tomorrow,
);

print('📅 Scheduled ${notifications.length} notifications for tomorrow');

// Get delivery statistics
final stats = await schedulerService.getDeliveryStatistics(
  currentUserId,
  DateTime.now().subtract(Duration(days: 7)),
  DateTime.now(),
);

print('Delivery rate: ${(stats.deliveryRate * 100).toStringAsFixed(1)}%');
print('Completion rate: ${(stats.completionRate * 100).toStringAsFixed(1)}%');

// Mark notification as opened (call when user opens app from notification)
await schedulerService.markNotificationOpened(notificationId);

// Mark notification as completed (call when user completes the flashcard)
await schedulerService.markNotificationCompleted(notificationId);

// Cancel subject notifications (call when user deletes a course)
await schedulerService.cancelSubjectNotifications(courseId);
```

---

## 6. Cascade Delete - Clean Data Removal

### Use Case: Delete course with all related data

```dart
import 'package:flaire/services/adaptive_learning_service.dart';

final adaptiveService = AdaptiveLearningService();

// Delete course with full cascade
try {
  await adaptiveService.deleteCourse(courseId);
  
  print('✅ Course and all related data deleted');
  // Deleted:
  // - Course document
  // - All flashcards
  // - All progress records
  // - All timetable entries
  // - All scheduled notifications
  // - All queue items
  // - All session data
  
} catch (e) {
  print('❌ Failed to delete course: $e');
}
```

---

## Common Workflows

### Workflow 1: New User Onboarding

```dart
// 1. Initialize progression
final stats = await progressionService.getUserProgressionStats(userId);
// Auto-creates level 1, 0 XP, 0 streak

// 2. Set default daily goal
await progressionService.setDailyGoal(
  userId,
  targetFlashcards: 20,
  targetXP: 200,
);

// 3. Initialize notification scheduler
await schedulerService.initialize();
```

### Workflow 2: Upload New Course

```dart
// 1. Start pipeline
final pipelineId = 'pipeline_${DateTime.now().millisecondsSinceEpoch}';

// 2. Listen to progress
pipelineService.getPipelineStatusStream(pipelineId).listen((status) {
  updateUI(status);
});

// 3. Execute
final result = await pipelineService.processNewCourse(
  userId: userId,
  courseFile: file,
  courseTitle: title,
  pipelineId: pipelineId,
);

// 4. Show success
showSuccess(result);
```

### Workflow 3: Daily Study Session

```dart
// 1. Generate today's queue (if not exists)
await queueService.generateTodaysQueue(userId);

// 2. Get next card
final card = await queueService.getNextUnlockedFlashcard(userId);

// 3. Show flashcard to user
showFlashcard(card);

// 4. Process answer
final unlocked = await queueService.submitFlashcardAnswer(
  queueItemId: card.id,
  isCorrect: userAnswer,
);

// 5. Update progression
final update = await progressionService.updateProgressionAfterAnswer(
  userId: userId,
  flashcardId: card.flashcard.id,
  isCorrect: userAnswer,
  consecutiveCorrect: card.consecutiveCorrect,
);

// 6. Update streak
final streakUpdate = await progressionService.updateDailyStreak(userId);

// 7. Show animations
if (unlocked) showUnlockAnimation();
if (update.leveledUp) showLevelUpAnimation();
if (update.newAchievements.isNotEmpty) showAchievements(update.newAchievements);
```

---

## Error Handling

All services use comprehensive try-catch blocks and return meaningful errors:

```dart
try {
  final result = await service.method();
} catch (e, stackTrace) {
  if (e is FirebaseException) {
    // Handle Firebase errors
    switch (e.code) {
      case 'permission-denied':
        showError('You don\'t have permission to perform this action');
        break;
      case 'not-found':
        showError('Resource not found');
        break;
      default:
        showError('Firebase error: ${e.message}');
    }
  } else {
    // Handle other errors
    showError('An unexpected error occurred: $e');
    Logger.error('Operation failed', e.toString(), e, stackTrace);
  }
}
```

---

## Performance Tips

1. **Pipeline Progress**: Always use streams for real-time updates instead of polling
2. **Queue Generation**: Call once per day, cache results
3. **Timetable Generation**: Cache proposals, only regenerate when preferences change
4. **Progression Stats**: Cache UserProgressionStats, update only after answers
5. **Notifications**: Let WorkManager handle background scheduling

---

## Testing

### Unit Test Example:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

void main() {
  group('FlashcardQueueService', () {
    test('generateTodaysQueue creates queue', () async {
      final service = FlashcardQueueService();
      
      await service.generateTodaysQueue('user123');
      
      final queue = await service.getCurrentQueue('user123');
      expect(queue, isNotEmpty);
    });
    
    test('submitFlashcardAnswer unlocks next card on correct', () async {
      final service = FlashcardQueueService();
      
      final unlocked = await service.submitFlashcardAnswer(
        queueItemId: 'item123',
        isCorrect: true,
      );
      
      expect(unlocked, isTrue);
    });
  });
}
```

---

## Debugging

Enable verbose logging in each service:

```dart
// In service constructor
Logger.info('Service initialized: ${runtimeType}');

// In methods
Logger.debug('Method called: methodName', 'params: $params');

// For errors
Logger.error('Operation failed', 'context info', error, stackTrace);
```

---

**For more details, see**: `PHASE_1_6_IMPLEMENTATION_COMPLETE.md`

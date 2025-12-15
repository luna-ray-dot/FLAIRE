# ✅ Additional Data Flow Fixes Complete

## Issue #5: Background Notification Scheduler - Wrong Collection Query

### Problem
`BackgroundNotificationScheduler._scheduleDueReviewNotifications()` was querying a non-existent subcollection:
```dart
// ❌ WRONG - This subcollection doesn't exist!
.collection('users')
.doc(userId)
.collection('flashcards')  // Flashcards are NOT stored under users!
```

### Fix Applied
Changed to query the ROOT `flashcards` collection with proper user filtering:
```dart
// ✅ CORRECT - Query root flashcards with userId filter
.collection('flashcards')
.where('userId', isEqualTo: userId)
.where('nextReviewDate', isLessThanOrEqualTo: now)
.limit(50)
```

### File Modified
- `/lib/services/background_notification_scheduler.dart` (lines 265-280)

---

## Issue #6: Missing Firestore Indexes

### Problem
The new subcollection queries (`spaced_repetition` and `lesson_completions`) had NO Firestore indexes defined. Without indexes, these queries would either:
1. Fail with "requires an index" error
2. Perform expensive full collection scans

### Indexes Added to `firestore.indexes.json`

#### For `spaced_repetition` subcollection:
1. **courseId + weakSpot** - For `ExamGenerationService._getWeakSpotsForCourse()`
2. **nextReview** - For `SpacedRepetitionService.getLessonsDueToday()`
3. **weakSpot + lastReview** - For `SpacedRepetitionService.getWeakSpots()`

#### For `lesson_completions` subcollection:
4. **courseId + completedAt** - For `ExamGenerationService._getCompletedTimetableLessons()`
5. **subject + completedAt** - For `SaturdayExamSchedulerService._calculateWeeklyCoverage()`

#### For `flashcards` root collection:
6. **userId + lessonId** - For notification scheduler queries

#### For `study_sessions` subcollection:
7. **subject + completedAt** - For weekly coverage calculations

---

## Complete Data Flow Now Working

### Study → Exam → Review Pipeline:

```
User Studies Lesson
        │
        ▼
┌───────────────────────────────────────┐
│ TimetableStudyService.markLessonCompleted() │
│                                        │
│ WRITES TO:                             │
│ ✅ lesson_completions (for exam gen)   │
│ ✅ spaced_repetition (for review)      │
│ ✅ timetable progress                  │
└───────────────────────────────────────┘
        │
        ▼
┌───────────────────────────────────────┐
│ FlashcardQueueService._updateLessonSpacedRepetition() │
│                                        │
│ On flashcard answer, updates:          │
│ ✅ Lesson-level spaced_repetition      │
│ ✅ weakSpot flag (avgQuality < 3)      │
└───────────────────────────────────────┘
        │
        ▼
┌───────────────────────────────────────┐
│ ExamGenerationService (Saturday/Sunday)│
│                                        │
│ READS FROM:                            │
│ ✅ lesson_completions → Get topics     │
│ ✅ spaced_repetition → Get weak spots  │
│                                        │
│ GENERATES:                             │
│ ✅ Weekly exam from studied material   │
└───────────────────────────────────────┘
        │
        ▼
┌───────────────────────────────────────┐
│ BackgroundNotificationScheduler        │
│                                        │
│ READS FROM:                            │
│ ✅ flashcards (root) → Due reviews     │
│ ✅ spaced_repetition → Weak spots      │
│                                        │
│ SCHEDULES:                             │
│ ✅ Due card notifications              │
│ ✅ Weak spot alerts                    │
└───────────────────────────────────────┘
```

---

## Deployment Required

After these changes, you MUST deploy Firestore indexes:

```bash
firebase deploy --only firestore:indexes
```

This will create all the new composite indexes needed for the queries to work efficiently.

---

## Summary of All Data Flow Fixes

| # | Issue | Service | Fix |
|---|-------|---------|-----|
| 1 | lesson_completions never written | TimetableStudyService | Added write in markLessonCompleted() |
| 2 | spaced_repetition not initialized | DocumentToStudyPipelineService | Added FSRS initialization |
| 3 | Flashcard answers not updating lessons | FlashcardQueueService | Added _updateLessonSpacedRepetition() |
| 4 | Wrong flashcard collection query | BackgroundNotificationScheduler | Changed to root flashcards |
| 5 | Missing Firestore indexes | firestore.indexes.json | Added 7 new composite indexes |

---

## Files Modified

1. `/lib/services/timetable_study_service.dart` - lesson_completions write
2. `/lib/services/document_to_study_pipeline_service.dart` - spaced_repetition init
3. `/lib/services/flashcard_queue_service.dart` - _updateLessonSpacedRepetition()
4. `/lib/services/background_notification_scheduler.dart` - Fixed flashcard query
5. `/firestore.indexes.json` - Added 7 new indexes

All files compile with **ZERO ERRORS** ✅

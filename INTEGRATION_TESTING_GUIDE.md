# 🧪 Integration Testing Guide - Phase 7

## Overview

This guide covers how to run integration tests for all 5 new services with real Firebase backend.

---

## Prerequisites

### 1. Firebase Configuration

**Required**:
- Firebase project set up
- Firebase Auth enabled
- Firestore database created
- User authentication working

**Recommended**:
- Use Firebase Emulator Suite for safety
- Create separate test Firebase project
- Use test user accounts only

### 2. Test Fixtures

Place test files in `test/fixtures/`:
```
test/fixtures/
├── README.md
└── sample_course.pdf  (You need to add this)
```

See `test/fixtures/README.md` for details.

### 3. Environment Setup

```bash
# Install dependencies
flutter pub get

# Optional: Set up Firebase Emulator
firebase init emulators
firebase emulators:start
```

---

## Running Tests

### Run All Integration Tests

```bash
flutter test test/integration/services_integration_test.dart
```

### Run Specific Test Group

```bash
# Pipeline tests only
flutter test test/integration/services_integration_test.dart --name="ContentToFlashcardPipeline"

# Queue tests only
flutter test test/integration/services_integration_test.dart --name="FlashcardQueue"

# Timetable tests only
flutter test test/integration/services_integration_test.dart --name="SmartTimetable"

# Progression tests only
flutter test test/integration/services_integration_test.dart --name="FlashcardProgression"

# Scheduler tests only
flutter test test/integration/services_integration_test.dart --name="DailyFlashcardScheduler"

# Cascade delete tests only
flutter test test/integration/services_integration_test.dart --name="Cascade Delete"
```

### Run with Verbose Output

```bash
flutter test test/integration/services_integration_test.dart --verbose
```

---

## Test Coverage

### 1. ContentToFlashcardPipelineService ✅

**Tests**:
- ✅ Full pipeline: Upload → Extract → Analyze → Generate → Schedule
- ✅ Real-time progress stream updates
- ✅ Error handling and rollback

**What it validates**:
- Document extraction works
- AI analysis completes
- Flashcards generated
- Timetable created
- Notifications scheduled
- Progress tracking accurate

**Expected Duration**: 1-3 minutes

---

### 2. FlashcardQueueService ✅

**Tests**:
- ✅ Generate today's queue from timetable
- ✅ Unlock progression on correct answer
- ✅ Lock persistence on incorrect answer
- ✅ Session analytics tracking

**What it validates**:
- Queue generation algorithm
- Lock/unlock mechanics
- Spaced repetition integration
- Analytics calculation

**Expected Duration**: 30 seconds

---

### 3. SmartTimetableGeneratorService ✅

**Tests**:
- ✅ Generate timetable with conflict detection
- ✅ Detect conflicts with existing timetables
- ✅ Respect user preferences

**What it validates**:
- Time slot allocation
- Conflict detection (overlap, overload, breaks)
- Load balancing
- Preference handling

**Expected Duration**: 20 seconds

---

### 4. FlashcardProgressionService ✅

**Tests**:
- ✅ Initialize user progression stats
- ✅ XP calculation with bonus multipliers
- ✅ Daily streak tracking
- ✅ Daily goal progress
- ✅ Achievement unlocking

**What it validates**:
- XP formula correct
- Level-up mechanism
- Streak continuation/reset logic
- Goal completion detection
- Achievement trigger conditions

**Expected Duration**: 30 seconds

---

### 5. DailyFlashcardSchedulerService ✅

**Tests**:
- ✅ Schedule daily flashcards for future date
- ✅ Get scheduled notifications
- ✅ Delivery statistics

**What it validates**:
- Notification scheduling
- WorkManager integration
- Status tracking
- Analytics calculation

**Expected Duration**: 15 seconds

---

### 6. AdaptiveLearningService (Cascade Delete) ✅

**Tests**:
- ✅ Cascade delete removes all related data
- ✅ Verify cleanup across 12+ collections

**What it validates**:
- Atomic batch operations
- Complete data removal
- No orphaned records

**Expected Duration**: 10 seconds

---

## Expected Test Results

### Success Output Example

```
✓ Full Pipeline: Upload → Extract → Analyze → Generate → Schedule (150s)
  📊 Stage: extracting (10%)
     Extracting text from document...
  📊 Stage: analyzing (30%)
     AI is analyzing your content...
  📊 Stage: generating (50%)
     Generating flashcards...
  📊 Stage: scheduling (70%)
     Creating smart timetable...
  📊 Stage: delivering (90%)
     Scheduling notifications...
  📊 Stage: completed (100%)
     Pipeline complete!
  ✅ Pipeline test passed!
     Flashcards: 42
     Timetable entries: 6
     Notifications: 42

✓ Generate Today's Queue from timetable and due flashcards (5s)
  ✅ Generated 20 queue items

✓ Submit correct answer unlocks next flashcard (3s)
  ✅ Unlock progression works correctly

✓ Generate timetable with conflict detection (8s)
  ✅ Timetable generated:
     Proposed slots: 6
     Conflicts: 0

✓ Update progression after correct answer with XP calculation (4s)
  ✅ XP calculation works:
     XP earned: 20
     Bonus multiplier: 1.5x
     Total XP: 245

✓ Schedule daily flashcards for tomorrow (6s)
  ✅ Scheduled 35 notifications

✓ Cascade delete removes all related data (5s)
  ✅ All related data deleted correctly

All tests passed! (181 seconds)
```

---

## Troubleshooting

### Common Issues

#### 1. Firebase Connection Error

**Error**:
```
[firebase_auth/unavailable] The service is currently unavailable
```

**Solution**:
- Check internet connection
- Verify Firebase project configured
- Check `google-services.json` (Android) or `GoogleService-Info.plist` (iOS)

#### 2. Test File Not Found

**Error**:
```
⚠️  Skipping: test/fixtures/sample_course.pdf not found
```

**Solution**:
- Add sample PDF to `test/fixtures/` directory
- See `test/fixtures/README.md` for instructions

#### 3. Permission Denied

**Error**:
```
[cloud_firestore/permission-denied] The caller does not have permission
```

**Solution**:
- Update Firestore security rules
- Use test user with proper permissions
- Or set rules to allow test access

**Test Rules** (⚠️ NOT for production):
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

#### 4. Timeout Errors

**Error**:
```
Test timed out after 30 seconds
```

**Solution**:
- Pipeline tests may take longer
- Tests have 5-minute timeout configured
- Check Firebase performance
- Consider using Firebase Emulator (faster)

#### 5. API Key Required

**Error**:
```
The named parameter 'apiKey' is required
```

**Solution**:
- Update test to provide Claude API key
- Or mock the AdaptiveLearningService
- Or skip cascade delete tests

---

## Using Firebase Emulator Suite (Recommended)

### Setup

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Initialize emulators
firebase init emulators
```

Select:
- ✅ Authentication Emulator
- ✅ Firestore Emulator
- ✅ Functions Emulator (optional)

### Start Emulators

```bash
firebase emulators:start
```

### Run Tests with Emulator

```bash
# Terminal 1: Start emulators
firebase emulators:start

# Terminal 2: Run tests
flutter test test/integration/services_integration_test.dart
```

**Benefits**:
- ✅ No real Firebase quota used
- ✅ Faster execution
- ✅ Safe for development
- ✅ Easy cleanup
- ✅ Offline testing

---

## Test Data Cleanup

Tests automatically clean up after themselves, but you can manually verify:

```bash
# Check Firebase Console
# Navigate to Firestore
# Look for test documents (userId: test_user_integration_001)
```

If cleanup failed, manually delete:
- `user_progression/test_user_integration_001`
- `daily_flashcard_queue` where `userId == test_user_integration_001`
- `scheduled_flashcard_notifications` where `userId == test_user_integration_001`

---

## Continuous Integration (CI/CD)

### GitHub Actions Example

```yaml
name: Integration Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    
    steps:
      - uses: actions/checkout@v2
      
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.x'
      
      - name: Install dependencies
        run: flutter pub get
      
      - name: Setup Firebase Emulator
        run: |
          npm install -g firebase-tools
          firebase emulators:start --only auth,firestore &
      
      - name: Run integration tests
        run: flutter test test/integration/services_integration_test.dart
        env:
          FIREBASE_AUTH_EMULATOR_HOST: localhost:9099
          FIRESTORE_EMULATOR_HOST: localhost:8080
```

---

## Next Steps

After integration tests pass:

1. **Phase 8: UI Integration**
   - Update screens to use new services
   - Add progress widgets
   - Test user flows

2. **Phase 9: Routing & Navigation**
   - Fix navigation routes
   - Add deep links
   - Test back button behavior

3. **Phase 10: Final Polish**
   - Fix remaining warnings
   - Performance profiling
   - Final QA

---

## Test Metrics

### Target Coverage

- **Service Integration**: 100%
- **End-to-End Flows**: All critical paths
- **Error Scenarios**: Major error cases
- **Edge Cases**: Boundary conditions

### Performance Benchmarks

- Pipeline (full): < 3 minutes
- Queue generation: < 10 seconds
- Timetable generation: < 15 seconds
- Progression update: < 5 seconds
- Notification scheduling: < 10 seconds

---

## Support

If tests fail consistently:

1. Check Firebase quota limits
2. Verify test user permissions
3. Review Firestore security rules
4. Check network connectivity
5. Consider using Firebase Emulator
6. Review service logs for errors

---

**Last Updated**: November 17, 2025  
**Test Suite**: Phase 7 Integration Tests  
**Status**: Ready for Execution

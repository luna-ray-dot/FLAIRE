# Study Feature Fixes - Testing Guide

## Overview
This guide provides step-by-step instructions for testing the 5 critical fixes implemented for the Study feature.

## Prerequisites
1. Flutter development environment set up
2. Firebase project configured
3. Test user account with authentication

## Pre-Deployment Steps

### 1. Deploy Firebase Indices
Before testing, deploy the new Firestore indices:

```bash
cd /home/runner/work/FLAIRE/FLAIRE
firebase deploy --only firestore:indexes
```

**Expected Output:**
```
✔ Deploy complete!
Indexes deployed successfully
```

**Note:** Index creation may take several minutes for large collections.

## Test Cases

### Test 1: Firebase Security Rules (Already Configured)
**Objective:** Verify that security rules allow proper read/write access

**Steps:**
1. Log in to the app
2. Navigate to Study screen
3. Try to load flashcards for a course
4. Verify no "permission denied" errors appear

**Expected Result:**
- ✅ Flashcards load successfully
- ✅ No permission denied errors in console
- ✅ Study sessions can be created and updated

---

### Test 2: Firestore Composite Indices
**Objective:** Verify that complex queries work with new indices

**Steps:**
1. Log in to the app
2. Navigate to Study screen
3. Select a course with multiple topics
4. Filter flashcards by topic
5. Start a study session
6. Complete the study session

**Expected Result:**
- ✅ Query executes without "index required" error
- ✅ Flashcards are properly filtered by topic
- ✅ Study session data is saved correctly

**Debug Console Output:**
```
StudyProvider: Loading flashcards for session - userId: xxx, subjectId: xxx, topic: xxx
StudyProvider: Flashcards query completed - docsFound: 25, isEmpty: false
StudyProvider: Loaded flashcards successfully - count: 25
```

---

### Test 3: Document Upload Flow with Success Dialog
**Objective:** Test the improved UX after document upload

**Steps:**
1. Log in to the app
2. Navigate to Study screen
3. Click "Upload Document" or "Upload More" button
4. Select a PDF file and upload it
5. Wait for processing to complete

**Expected Result:**
- ✅ Success dialog appears with course details:
  ```
  Study Materials Ready!
  
  Your document has been processed:
  📚 Course: [Course Name]
  📖 Chapters: [Number]
  🎴 Flashcards: Generated and ready
  ⏱️ Study time: [X] hours
  
  What would you like to do?
  [Start Studying] [View Timetable] [Close]
  ```

**User Actions:**
- Click "Start Studying" → Should navigate to study session
- Click "View Timetable" → Should navigate to timetable screen
- Click "Close" → Should stay on study screen

---

### Test 4: Data Flow Synchronization
**Objective:** Verify that study session completion syncs data across all collections

**Steps:**
1. Log in to the app
2. Start a study session with flashcards
3. Review 10 flashcards (answer 7 correctly, 3 incorrectly)
4. Complete the study session
5. Check the following in Firestore console:

**Expected Firestore Updates:**

**a) study_sessions collection:**
```json
{
  "sessionId": "session_xxx",
  "completedAt": "[timestamp]",
  "status": "completed",
  "cardsReviewed": 10,
  "correctAnswers": 7,
  "accuracy": 70
}
```

**b) user_progress collection:**
```json
{
  "userId": "user_xxx",
  "lastStudySession": "[timestamp]",
  "totalSessions": "[incremented by 1]",
  "totalCardsReviewed": "[incremented by 10]",
  "totalCorrectAnswers": "[incremented by 7]",
  "updatedAt": "[timestamp]"
}
```

**c) courses collection:**
```json
{
  "courseId": "course_xxx",
  "lastStudiedAt": "[timestamp]",
  "studySessions": "[incremented by 1]",
  "totalCardsReviewed": "[incremented by 10]"
}
```

**d) timetable_completions collection:**
```json
{
  "path": "timetable_completions/[userId]/completions/[completionId]",
  "data": {
    "sessionId": "session_xxx",
    "courseId": "course_xxx",
    "completedAt": "[timestamp]",
    "cardsReviewed": 10,
    "accuracy": 70,
    "wasOnTime": true
  }
}
```

**e) analytics_events collection:**
```json
{
  "userId": "user_xxx",
  "eventType": "study_session_completed",
  "sessionId": "session_xxx",
  "courseId": "course_xxx",
  "cardsReviewed": 10,
  "correctAnswers": 7,
  "timestamp": "[timestamp]"
}
```

**Debug Console Output:**
```
StudyService: Session session_xxx completed successfully with full sync
```

---

### Test 5: Automatic Duplicate Course Cleanup
**Objective:** Verify that duplicate "My Documents" courses are cleaned up on app start

**Setup:**
1. Manually create 3 "My Documents" courses in Firestore for a test user:
   ```json
   {
     "title": "My Documents",
     "userId": "test_user_123",
     "createdAt": "[timestamp1]"
   }
   {
     "title": "My Documents",
     "userId": "test_user_123",
     "createdAt": "[timestamp2]"
   }
   {
     "title": "My Documents",
     "userId": "test_user_123",
     "createdAt": "[timestamp3]"
   }
   ```

**Steps:**
1. Log in with the test user account
2. Wait for app initialization to complete
3. Navigate to Study screen
4. Check Firestore console

**Expected Result:**
- ✅ Only 1 "My Documents" course remains (the oldest one)
- ✅ Duplicate courses are deleted

**Debug Console Output:**
```
🚨 Found 3 duplicate courses - cleaning up...
🧹 Starting cleanup of duplicate "My Documents" courses...
📊 Found 3 "My Documents" courses
📌 Keeping course: [oldestCourseId] (oldest)
🗑️ Deleting 2 duplicate courses
✅ Duplicate course cleanup complete
```

---

### Test 6: Enhanced Debug Logging
**Objective:** Verify that comprehensive logging captures useful information

**Steps:**
1. Enable debug logging in the app
2. Log in to the app
3. Navigate to Study screen
4. Start a study session
5. Load flashcards
6. Review the console output

**Expected Console Output:**
```
StudyProvider: Loading flashcards for session - userId: xxx, subjectId: xxx, topic: null, sessionId: null, limit: 50
StudyProvider: Filtering by topic: Mathematics
StudyProvider: Flashcards query completed - docsFound: 25, isEmpty: false
StudyProvider: Loaded flashcards successfully - count: 25
```

---

## Troubleshooting

### Issue: "Index required" error
**Solution:** Deploy Firestore indices:
```bash
firebase deploy --only firestore:indexes
```

### Issue: "Permission denied" error
**Solution:** Verify Firebase security rules are deployed:
```bash
firebase deploy --only firestore:rules
```

### Issue: Success dialog not appearing after upload
**Solution:** 
1. Check that document upload returns `true` on success
2. Verify `_handleDocumentUploadComplete` is called
3. Check console for errors

### Issue: Duplicate courses not being cleaned up
**Solution:**
1. Verify user is authenticated before cleanup runs
2. Check console for cleanup logs
3. Ensure DuplicateCourseCleanup utility is imported

---

## Post-Testing Verification

### 1. Check Firestore Console
- Verify all collections have proper data
- Check for any orphaned documents
- Verify indices are active

### 2. Check Analytics
- Verify study_session_completed events are logged
- Check user engagement metrics

### 3. Performance Testing
- Measure query execution time
- Verify no performance degradation
- Check memory usage during study sessions

---

## Rollback Plan

If issues are discovered:

1. **Revert code changes:**
   ```bash
   git revert [commit-hash]
   ```

2. **Remove new indices (if needed):**
   - Go to Firebase Console > Firestore > Indexes
   - Manually delete the new indices

3. **Monitor error logs:**
   - Check Firebase Crashlytics
   - Review application logs

---

## Success Criteria

All tests should pass with:
- ✅ No permission denied errors
- ✅ Complex queries execute successfully
- ✅ Success dialog appears after upload
- ✅ Data syncs across all collections
- ✅ Duplicate courses are cleaned up automatically
- ✅ Comprehensive logging captures all events

---

## Next Steps

After successful testing:
1. Merge PR to main branch
2. Deploy to production
3. Monitor for 24 hours
4. Gather user feedback
5. Document any edge cases discovered

---

## Support

For issues or questions, please refer to:
- Firebase Console: https://console.firebase.google.com
- Firestore Documentation: https://firebase.google.com/docs/firestore
- Project Documentation: /FLAIRE/README.md

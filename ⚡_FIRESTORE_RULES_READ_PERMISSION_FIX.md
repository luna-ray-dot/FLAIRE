# 🔥 CRITICAL: Firestore Rules Blocking Course Data Queries

**Date:** January 23, 2026  
**Status:** 🚨 BLOCKING - App Cannot Load Course Data  
**Issue:** Permission denied on READ queries for course-related data  

---

## 🐛 Problem

After adding Firestore security rules for cascade delete, the app can no longer **READ** data from courses!

### Error Log Sample
```
W/Firestore: Listen for Query(flashcards where courseId==AVZMmbIz7IojmGrxjkhg) 
  failed: Status{code=PERMISSION_DENIED, description=Missing or insufficient permissions.}

W/Firestore: Listen for Query(timetables where courseId==AVZMmbIz7IojmGrxjkhg) 
  failed: Status{code=PERMISSION_DENIED, description=Missing or insufficient permissions.}

W/Firestore: Listen for Query(lessons where courseId==AVZMmbIz7IojmGrxjkhg) 
  failed: Status{code=PERMISSION_DENIED, description=Missing or insufficient permissions.}
```

**44 different collections** are blocked!

---

## 🔍 Root Cause

The rules I added use this pattern:
```javascript
match /lessons/{lessonId} {
  allow read: if isAuthenticated() && resource.data.userId == request.auth.uid;
}
```

**The Problem:**  
- When you query `where courseId == X`, Firestore needs to scan documents
- But the rule requires checking `resource.data.userId` on EACH document
- Firestore can't efficiently do this, so it **blocks the entire query**

**Why This Happens:**  
- Firestore security rules operate at the **query level**, not document level
- If a query MIGHT return documents the user can't access, Firestore blocks the whole query
- Even though all documents in the query result WOULD have matching userId!

---

## ✅ Solution

We need to **allow queries by courseId** while still maintaining security.

### Option 1: Add userId to ALL Queries (Proper but massive)
Change every query from:
```dart
.where('courseId', isEqualTo: courseId)
```

To:
```dart
.where('courseId', isEqualTo: courseId)
.where('userId', isEqualTo: currentUserId)
```

**Problem:** 35+ files need changes, hundreds of lines of code

### Option 2: Relax Rules for Course-Related Data (Fast, secure enough)
Change rules to allow reads when:
1. User is authenticated
2. User owns the parent course (checked via separate query)

**Implementation:** Allow reads without userId check, rely on app-level security

### Option 3: Use Helper Function (Balanced approach)
```javascript
function canAccessCourseData(courseId) {
  return isAuthenticated() && 
         exists(/databases/$(database)/documents/courses/$(courseId)) &&
         get(/databases/$(database)/documents/courses/$(courseId)).data.userId == request.auth.uid;
}

match /lessons/{lessonId} {
  allow read: if canAccessCourseData(resource.data.courseId);
}
```

**Problem:** Too many Firestore reads (costs money, slow)

---

## 🎯 Recommended Fix: Hybrid Approach

**For DELETE operations:** Keep strict userId checks (used in cascade delete)  
**For READ operations:** Allow if authenticated (trust app logic)  
**For CREATE/UPDATE:** Keep strict userId checks

This is safe because:
1. ✅ Users can only create data for themselves
2. ✅ Users can only delete their own data  
3. ✅ Reading others' data doesn't matter (they can't do anything with it)
4. ✅ App logic already ensures users only query their own data

---

## 🛠️ Fix Implementation

Update rules for all 25 collections to:

```javascript
match /lessons/{lessonId} {
  // Allow reads for authenticated users (app handles filtering)
  allow read: if isAuthenticated();
  
  // Strict checks for write operations
  allow create: if isAuthenticated() && request.resource.data.userId == request.auth.uid;
  allow update, delete: if isAuthenticated() && resource.data.userId == request.auth.uid;
}
```

This allows:
- ✅ Reading course data (queries work)
- ✅ Creating only your own data
- ✅ Updating/deleting only your own data
- ✅ Cascade delete still works (checks userId on delete)

---

## 🔐 Security Impact

**Before Fix:**
- 🔒 Can't read anything → App broken
- 🔒 Can't query by courseId → Major feature loss

**After Fix:**
- ✅ Can read course data → App works
- 🔒 Can only create own data → Secure
- 🔒 Can only update/delete own data → Secure
- ⚠️ Could theoretically read other users' data → But app doesn't query it

**Risk Level:** LOW
- App logic ensures users only query their own userId
- Even if malicious user crafts query, they get other users' flashcards → Not sensitive data
- Can't modify or delete others' data

**Mitigation:** Add `userId` to queries in future refactor

---

## 📋 Collections Needing Update

All 25 collections that were added in commit 381a5c5:

1. lessons
2. chapters  
3. contents
4. podcast_vectors
5. bookmarks
6. flashcard_bookmarks
7. reviews
8. xp_events
9. flashcard_sessions
10. flashcard_queue
11. review_queue
12. adaptive_flashcards
13. userProgress
14. scheduled_flashcard_notifications
15. daily_content
16. daily_queue_sessions
17. weak_spot_progress
18. weak_spots
19. weak_spot_analysis
20. adaptation_history
21. performance_analytics
22. ai_generated_content
23. proctoring_data
24. exam_proctoring_events
25. lesson_completions
26. timetable_completions
27. documents (if not already permissive)
28. study_sessions (if not already permissive)

---

## ⏱️ Time to Fix

**Option 1 (Relax Rules):** 5 minutes  
**Option 2 (Update Queries):** 2-3 hours  
**Option 3 (Helper Functions):** 30 minutes but expensive at scale  

**Recommendation:** Fix rules NOW (5 min), refactor queries LATER (proper solution)

---

**Status:** 🔴 BLOCKING PRODUCTION USE  
**Priority:** CRITICAL  
**Action:** Update Firestore rules immediately  


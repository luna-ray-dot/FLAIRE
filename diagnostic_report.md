# 🔍 FLASHCARD VISIBILITY DIAGNOSTIC REPORT

## Issue Summary
Generated flashcards are not visible in the study screen despite successful pipeline completion.

## Investigation Findings

### 1. ✅ FLASHCARD GENERATION (WORKING)
**Location**: `lib/services/document_to_study_pipeline_service.dart:1564`
```dart
final cardRef = _firestore.collection('flashcards').doc();
await cardRef.set({
  'userId': userId,
  'courseId': courseId,
  'lessonId': lessonId,
  // ... other fields
});
```
**Status**: ✅ Flashcards are saved to `/flashcards` collection with `userId` and `courseId` fields

### 2. ✅ FLASHCARD QUERY (WORKING)
**Location**: `lib/screens/study/study_screen.dart:1007`
```dart
final flashcardsSnapshot = await FirebaseFirestore.instance
  .collection('flashcards')
  .where('userId', isEqualTo: userId)
  .where('courseId', isEqualTo: courseId)
  .limit(1)
  .get();
```
**Status**: ✅ Query structure matches storage structure

### 3. ⚠️ MISSING COMPOSITE INDEX (CRITICAL)
**Current indexes**: `firestore.indexes.json`
- ✅ `flashcards` + `userId` + `nextReviewDate` + `isSuspended`
- ✅ `flashcards` + `userId` + `lastReviewedAt`
- ❌ **MISSING**: `flashcards` + `userId` + `courseId`

**Impact**: Firestore composite queries REQUIRE an index when using multiple `where` clauses.
Without the index, the query silently returns 0 results!

### 4. ✅ FIRESTORE RULES (WORKING)
**Location**: `firestore.rules:228`
```
match /flashcards/{flashcardId} {
  allow read: if isOwner(resource.data.userId);
  allow create: if isCreatingOwnResource() && hasValidUserData();
}
```
**Status**: ✅ Rules allow read/write for own flashcards

### 5. ✅ COURSES QUERY (WORKING)
**Location**: `lib/services/integration_service.dart:1561`
```dart
final snapshot = await _firestore
  .collection('courses')
  .where('userId', isEqualTo: uid)
  .orderBy('createdAt', descending: true)
  .get();
```
**Status**: ✅ Has index for `courses` + `userId` + `createdAt`

## 🎯 ROOT CAUSE
**The composite index for `flashcards.where(userId).where(courseId)` is MISSING!**

Firestore requires explicit composite indexes for queries with multiple equality filters.
The query is valid but returns empty results without the index.

## 🔧 SOLUTION
Add the missing composite index to `firestore.indexes.json`:

```json
{
  "collectionGroup": "flashcards",
  "queryScope": "COLLECTION",
  "fields": [
    {
      "fieldPath": "userId",
      "order": "ASCENDING"
    },
    {
      "fieldPath": "courseId",
      "order": "ASCENDING"
    }
  ]
}
```

Then deploy: `firebase deploy --only firestore:indexes`

## 📊 Verification Steps
1. Deploy the index
2. Wait 1-2 minutes for index to build
3. Hot restart the app
4. Upload a new document
5. Navigate to study screen
6. Confirm course appears and "Start Study" works


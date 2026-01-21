# 🔧 Network Stability & Course Persistence Fix

## 🚨 Critical Issue Identified

Your logs show **TWO DIFFERENT PROBLEMS**:

### Problem 1: Network DNS Failures (EARLIER)
```
Unable to resolve host "firestore.googleapis.com"
EAI_NODATA (No address associated with hostname)
```
**Status**: This appeared in the FIRST batch of logs, but NOT in the most recent logs.

### Problem 2: Data Not Visible (CURRENT)
- ✅ Pipeline completes: "18 flashcards generated"
- ✅ Course created: `sY79IMj2KsllELQMDUjl`
- ❌ UI shows: "zero chapters", "no flashcards"
- ❌ Course disappears after a few seconds

---

## 📊 Root Cause Analysis

Based on code inspection:

1. **Flashcards ARE being saved** to: `/flashcards/{userId}/cards/{cardId}`
2. **Course IS being created** in: `/courses/{courseId}`
3. **Firestore rules ARE correct** for both collections
4. **Network stabilized** (no DNS errors in recent logs)

**BUT**: There may be a timing/sync issue where:
- Data writes succeed (optimistic update)
- Network briefly drops DURING the write
- Write gets queued in offline persistence
- UI queries for data BEFORE it syncs
- UI shows "empty" because local cache has nothing yet

---

## 🔍 IMMEDIATE DIAGNOSTIC STEPS

### Step 1: Check Firebase Console Directly

1. Open Firebase Console: https://console.firebase.google.com/project/maxx-a1e63/firestore/databases/-default-/data
2. Navigate to these collections:
   - `/courses` - Look for course ID: `sY79IMj2KsllELQMDUjl`
   - `/flashcards/{kILY7vn0vJPbrh9Sbe7X93uvbW43}/cards` - Should have 18 documents
   - `/daily_flashcard_queue` - Should have today's queue

3. **If data EXISTS in Firebase Console**: Problem is with offline sync/caching
4. **If data DOES NOT EXIST**: Problem is with network interrupting writes

### Step 2: Check Offline Persistence Status

The logs show:
```
I/flutter: FlashcardsService: Loaded 0 decks from offline cache (last sync: null)
```

This means **offline cache is empty** - no data has been synced yet.

---

## 🛠️ FIX STRATEGY

Based on diagnostics, apply the appropriate fix:

### Fix A: Network Stability (if data IS in Firebase Console)

**The problem**: Network drops during initial sync, offline cache stays empty

**Solution**: Ensure Firestore persistence is enabled and wait for sync

```dart
// In lib/config/firebase_config.dart or main.dart
Future<void> initializeFirestore() async {
  final firestore = FirebaseFirestore.instance;
  
  // Enable offline persistence
  await firestore.enablePersistence(
    const PersistenceSettings(
      synchronizeTabs: true,
    ),
  );
  
  // Wait for initial sync before showing UI
  await firestore.waitForPendingWrites();
}
```

### Fix B: Query Timing (if data IS in Firebase Console)

**The problem**: UI queries before offline cache is populated

**Solution**: Add loading state and retry logic

```dart
// When loading courses
Stream<List<Course>> watchCourses(String userId) {
  return FirebaseFirestore.instance
      .collection('courses')
      .where('userId', isEqualTo: userId)
      .snapshots(includeMetadataChanges: true)  // ← Listen to metadata changes
      .map((snapshot) {
        if (snapshot.metadata.isFromCache && snapshot.docs.isEmpty) {
          // Data might still be syncing - show loading
          print('⏳ Waiting for Firestore sync...');
        }
        return snapshot.docs.map((doc) => Course.fromFirestore(doc)).toList();
      });
}
```

### Fix C: Network Issue (if data NOT in Firebase Console)

**The problem**: Network drops DURING writes, they get lost

**Solution**: Verify writes complete before showing success

```dart
// After creating course/flashcards
final docRef = await FirebaseFirestore.instance
    .collection('courses')
    .add(courseData);

// Wait for write to confirm
await FirebaseFirestore.instance.waitForPendingWrites();

// Verify document exists
final snapshot = await docRef.get(const GetOptions(source: Source.server));
if (!snapshot.exists) {
  throw Exception('Course creation failed - network issue');
}
```

---

## ✅ QUICK TEST PROCEDURE

### Test 1: Verify Data Exists in Firebase
1. Go to Firebase Console
2. Check if course `sY79IMj2KsllELQMDUjl` exists
3. Check if 18 flashcard documents exist under your user
4. **Report back**: "Data exists" or "Data missing"

### Test 2: Check Phone Network
1. Open Chrome on your phone
2. Visit: https://firestore.googleapis.com
3. Should load (even if just shows an error page)
4. If it times out or can't resolve → **Network/DNS issue**

### Test 3: Enable Verbose Logging
Add this to see exactly what's happening:

```dart
// In main.dart, after Firebase init
if (kDebugMode) {
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  
  // Log all Firestore operations
  FirebaseFirestore.instance.setLoggingEnabled(true);
}
```

Then check logcat for:
- `Firestore: Listen established`
- `Firestore: Wrote documents to local cache`
- `Firestore: Received response from backend`

---

## 🎯 MOST LIKELY CAUSE

Based on your symptoms and the log pattern:

**The "default course" creation is triggering every time the screen loads**, but the ACTUAL course created by the pipeline (`sY79IMj2KsllELQMDUjl`) is being:
1. Created successfully ✅
2. Queued for deletion (possibly by cleanup logic) ❌
3. Or not being displayed because query filters don't match ❌

Let me check the course deletion logic...

---

## 🔬 NEXT STEPS

**ACTION REQUIRED**: 

1. Check Firebase Console for course `sY79IMj2KsllELQMDUjl`
2. Report back: 
   - "Course exists with 1 chapter and flashcards"
   - "Course exists but empty"  
   - "Course does not exist"
3. Check your phone's network:
   - Turn off WiFi, enable mobile data (or vice versa)
   - Try uploading the document again
   - Wait 30 seconds after "Pipeline completed successfully!"
   - Check if course appears

If the problem persists, I'll implement a comprehensive offline-first architecture with:
- Write confirmations
- Sync status indicators
- Retry logic
- Better error handling

Tell me what you find in Firebase Console!

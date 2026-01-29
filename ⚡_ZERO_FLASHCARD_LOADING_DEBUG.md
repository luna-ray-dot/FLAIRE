# 🐛 Zero Flashcard Loading Issue - Debug Investigation

## **Status**: 🔍 DEBUGGING IN PROGRESS

**Date**: January 28, 2026  
**Issue**: Flashcards are generated successfully (6/6) but not loading in study session (0 loaded)

---

## 🔍 **Investigation Summary**

### **What We Know:**

1. **✅ Flashcard Generation**: WORKING PERFECTLY
   ```
   ✅ AI generated 6 high-quality flashcards
   📊 Content Coverage: 6/6 cards saved (100%)
   ✅ Total flashcards generated: 6
   ```

2. **❌ Flashcard Loading**: FAILING SILENTLY
   ```
   🔍 Loading flashcards for course: ZEAM8vM1dwrvWZgeCTwD
   ✅ Loaded 0 flashcards  ← PROBLEM HERE
   ```

3. **🤔 Missing Logs**: The `study_provider.dart` logs are NOT appearing
   - Expected: `Logger.info` statements about query execution
   - Actual: **NO LOGS** between "Loading flashcards" and "Loaded 0 flashcards"
   - Suggests: Method might be failing silently OR logs are being suppressed

---

## 🎯 **Root Cause Hypothesis**

### **Potential Issue #1: Field Name Mismatch**

**Flashcards being SAVED** (`document_to_study_pipeline_service.dart` line 1866):
```dart
await cardRef.set({
  'userId': userId,
  'courseId': courseId,           // ✅ Has courseId
  'subject': lesson['subject'],    // ✅ Has subject (string name)
  // ❌ NO 'subjectId' field!
  ...
});
```

**Flashcards being QUERIED** (`study_provider.dart` line 73):
```dart
if (courseId != null && courseId.isNotEmpty) {
  query = query.where('courseId', isEqualTo: courseId);  // ✅ Should work
} else {
  query = query.where('subjectId', isEqualTo: subjectId); // ❌ Field doesn't exist!
}
```

**Expected Behavior:**
- Since `courseId` is being passed, it should use the first branch
- Query: `where('courseId', isEqualTo: 'ZEAM8vM1dwrvWZgeCTwD')`
- This SHOULD match the saved flashcards

**Why It Might Fail:**
- If `courseId` parameter is `null` or empty → falls back to `subjectId` query
- `subjectId` field doesn't exist in Firestore → returns 0 results

---

## 🔬 **Debug Changes Applied**

### **Added Extensive Logging to `study_provider.dart`:**

```dart
try {
  print('🔍 DEBUG loadFlashcardsForSession called:');
  print('   - userId: $userId');
  print('   - subjectId: $subjectId');
  print('   - topic: $topic');
  print('   - sessionId: $sessionId');
  print('   - courseId: $courseId');  // ← KEY: Is this null?
  print('   - limit: $limit');

  Query query = FirebaseFirestore.instance
      .collection('flashcards')
      .where('userId', isEqualTo: userId);

  print('🔍 DEBUG: Base query created with userId filter');

  if (courseId != null && courseId.isNotEmpty) {
    query = query.where('courseId', isEqualTo: courseId);
    print('✅ DEBUG: Filtering by courseId: $courseId');
  } else {
    query = query.where('subjectId', isEqualTo: subjectId);
    print('⚠️ DEBUG: Filtering by subjectId: $subjectId (FALLBACK)');
  }

  print('🔍 DEBUG: Executing Firestore query...');
  final snapshot = await query.get();

  print('📊 DEBUG: Query completed!');
  print('   - Documents found: ${snapshot.docs.length}');
  
  if (snapshot.docs.isNotEmpty) {
    final data = snapshot.docs.first.data();
    print('   - First doc courseId: ${data['courseId']}');
    print('   - First doc subjectId: ${data['subjectId']}');
    print('   - First doc subject: ${data['subject']}');
  }
}
```

---

## 📋 **Next Steps for User**

### **1. Hot Restart the App**

Press `R` (capital R) in the Flutter terminal to perform a **full restart** (not just hot reload).

```bash
# In the terminal where flutter run is active:
# Press: R
```

### **2. Upload a New Document**

1. Navigate to the upload screen
2. Upload the same PDF (or any PDF)
3. Wait for flashcard generation to complete

### **3. Try to Study**

1. Go to the Study screen
2. Click on the course
3. Try to start a flashcard session

### **4. Check the Logs**

Look for these new debug messages in the Flutter logs:

**✅ EXPECTED TO SEE:**
```
🔍 DEBUG loadFlashcardsForSession called:
   - userId: kILY7vn0vJPbrh9Sbe7X93uvbW43
   - subjectId: ZEAM8vM1dwrvWZgeCTwD
   - courseId: ZEAM8vM1dwrvWZgeCTwD  ← Should have a value!
   - limit: 50
🔍 DEBUG: Base query created with userId filter
✅ DEBUG: Filtering by courseId: ZEAM8vM1dwrvWZgeCTwD  ← Should see this!
🔍 DEBUG: Executing Firestore query...
📊 DEBUG: Query completed!
   - Documents found: 6  ← Should find flashcards!
```

**⚠️ IF YOU SEE THIS (BAD):**
```
🔍 DEBUG loadFlashcardsForSession called:
   - courseId: null  ← PROBLEM!
⚠️ DEBUG: Filtering by subjectId: ZEAM8vM1dwrvWZgeCTwD (FALLBACK)  ← Using wrong field!
📊 DEBUG: Query completed!
   - Documents found: 0  ← No results because subjectId doesn't exist!
```

---

## 🔧 **Potential Fixes**

### **Fix #1: If courseId is null** (not being passed correctly)

Update `flashcard_session_screen.dart` line 207:

```dart
// BEFORE:
await studyProvider.loadFlashcardsForSession(
  userId: userId,
  subjectId: widget.subjectId,
  courseId: widget.subjectId,  // Make sure this is set!
  topic: widget.topic,
);

// AFTER (if needed):
await studyProvider.loadFlashcardsForSession(
  userId: userId,
  subjectId: widget.subjectId,
  courseId: widget.subjectId,  // Explicitly pass courseId
  topic: widget.topic,
);
```

### **Fix #2: If field mismatch is the issue**

Add `subjectId` field when saving flashcards in `document_to_study_pipeline_service.dart` line 1866:

```dart
await cardRef.set({
  'userId': userId,
  'courseId': courseId,
  'subjectId': courseId,  // ← ADD THIS LINE for fallback compatibility
  'lessonId': lessonId,
  'subject': lesson['subject'],
  'topic': lesson['topic'],
  // ... rest of fields
});
```

---

## 📊 **Expected Outcomes**

### **Scenario A: courseId is being passed** ✅
- Logs will show: `✅ DEBUG: Filtering by courseId`
- Query should find flashcards (since courseId field exists in Firestore)
- **If still 0 results**: Firestore query might have other issues (check userId match)

### **Scenario B: courseId is null** ❌
- Logs will show: `⚠️ DEBUG: Filtering by subjectId (FALLBACK)`
- Query will fail (subjectId field doesn't exist in Firestore)
- **Solution**: Fix the calling code to pass courseId correctly

---

## 🚀 **Testing Instructions**

1. **Hot restart**: `R` in Flutter terminal
2. **Upload document**: Generate flashcards
3. **Try to study**: Attempt to load flashcards
4. **Copy ALL logs** and send them back

We'll see exactly what's happening with the query and can fix it immediately!

---

**Commit**: `81f8a4f` - "debug: Add extensive logging to loadFlashcardsForSession"

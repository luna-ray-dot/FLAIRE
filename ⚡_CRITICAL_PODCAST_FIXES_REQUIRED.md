# 🚨 CRITICAL PODCAST GENERATION FIXES REQUIRED

## Error Summary from Logs (Dec 31, 2025)

### ❌ **ISSUE #1: Firestore Permission Denied** (BLOCKS ALL PODCAST OPERATIONS)
```
Status{code=PERMISSION_DENIED, description=Missing or insufficient permissions., cause=null}
Write failed at podcasts/4dd358d6-8bb4-4a6d-8c24-70491832c75a
```

**Root Cause:** 
- Firestore rules at line 1809 require `resource.data.userId` but document doesn't exist yet on first write
- Initial document creation in `enhanced_podcast_generator_screen.dart` line 362-385 **FAILS** because rules check non-existent resource

**Current Rule (BROKEN):**
```javascript
match /podcasts/{podcastId} {
  allow read: if isAuthenticated() && resource.data.userId == request.auth.uid;  // ❌ resource.data doesn't exist on creation!
}
```

**Fix Required:**
```javascript
match /podcasts/{podcastId} {
  // Allow read if authenticated AND (document exists with matching userId OR document doesn't exist yet)
  allow read: if isAuthenticated() && 
    (!exists(/databases/$(database)/documents/podcasts/$(podcastId)) || 
     resource.data.userId == request.auth.uid);
  
  // Allow create if authenticated and creating own document
  allow create: if isAuthenticated() && 
    request.resource.data.userId == request.auth.uid &&
    request.resource.data.keys().hasAll(['userId', 'podcastId', 'status']);
  
  // Allow update if authenticated and own document
  allow update: if isAuthenticated() && resource.data.userId == request.auth.uid;
  
  // Allow delete if authenticated and own document
  allow delete: if isAuthenticated() && resource.data.userId == request.auth.uid;
}
```

---

### ❌ **ISSUE #2: Audio File Deleted Before Upload**
```
Error uploading audio to storage: Exception: Audio file not found at path: 
/data/user/0/com.example.axiora/cache/24f97afb-f798-4fc9-af63-40875f140d96_combined.mp3
```

**Root Cause:** 
- `_cleanupTempFiles()` called at line 855 AFTER upload completes
- But audio file doesn't exist when upload starts
- Likely Android cache cleaning or file handle not released

**Current Code (BROKEN):**
```dart
// Line 684
var finalAudioPath = await _combineAudioSegments(audioSegments);

// Line 808 - Upload happens here
final audioUrl = await _uploadAudioToStorage(podcastId, finalAudioPath);

// Line 855 - Cleanup SHOULD happen after upload
await _cleanupTempFiles([finalAudioPath, ...audioSegments]);
```

**Fix Required:**
1. Add explicit file existence check before upload
2. Add debug logging to track file lifecycle
3. Ensure file handle is flushed after `_combineAudioSegments`
4. Consider copying file to permanent location before upload

**Implementation:**
```dart
// After line 684 in generateEnhancedPodcast():
var finalAudioPath = await _combineAudioSegments(audioSegments);

// ADD THIS: Verify file exists and get absolute path
final audioFile = File(finalAudioPath);
if (!await audioFile.exists()) {
  throw Exception('❌ Combined audio file missing after creation: $finalAudioPath');
}

// Ensure file is fully written to disk
await audioFile.create(recursive: true, exclusive: false);
final absolutePath = audioFile.absolute.path;
debugPrint('✅ Audio file verified at: $absolutePath (${await audioFile.length()} bytes)');

// Update finalAudioPath to use absolute path
finalAudioPath = absolutePath;
```

---

### ❌ **ISSUE #3: File Type Detection Bug**
```
I/flutter ( 6729): 📄 Extracting text from PDF: NANNANANANANNANAN.docx...
E/document( 6729): Parse Document failed (err=3).
I/flutter ( 6729): Error extracting text from NANNANANANANNANAN.docx (pdf)
```

**Root Cause:**
- `_detectInputType()` at line 2506 defaults to `'pdf'` for unknown extensions
- `.docx` files are not recognized, so they're treated as PDFs
- PDF extractor fails on DOCX files

**Current Code (BROKEN):**
```dart
String _detectInputType(String url) {
  final lowerUrl = url.toLowerCase();
  // ... checks for youtube, audio, subtitle, image, web ...
  else if (lowerUrl.endsWith('.pdf')) {
    return 'pdf';
  } else {
    return 'pdf'; // ❌ Default to PDF for unknown types - WRONG!
  }
}
```

**Fix Required:**
```dart
String _detectInputType(String url) {
  final lowerUrl = url.toLowerCase();

  if (lowerUrl.contains('youtube.com') || lowerUrl.contains('youtu.be')) {
    return 'youtube';
  } else if (lowerUrl.endsWith('.mp3') || lowerUrl.endsWith('.wav') ||
      lowerUrl.endsWith('.m4a') || lowerUrl.endsWith('.flac')) {
    return 'audio';
  } else if (lowerUrl.endsWith('.srt') || lowerUrl.endsWith('.vtt')) {
    return 'subtitle';
  } else if (lowerUrl.endsWith('.jpg') || lowerUrl.endsWith('.jpeg') ||
      lowerUrl.endsWith('.png') || lowerUrl.endsWith('.gif') ||
      lowerUrl.endsWith('.bmp') || lowerUrl.endsWith('.webp')) {
    return 'image';
  } else if (lowerUrl.endsWith('.docx') || lowerUrl.endsWith('.doc')) {
    return 'docx';  // ✅ ADD THIS
  } else if (lowerUrl.endsWith('.txt') || lowerUrl.endsWith('.md')) {
    return 'text';  // ✅ ADD THIS
  } else if (lowerUrl.startsWith('http://') || lowerUrl.startsWith('https://')) {
    if (!lowerUrl.endsWith('.pdf') && !lowerUrl.endsWith('.docx')) {
      return 'web';
    }
    return lowerUrl.endsWith('.docx') ? 'docx' : 'pdf';
  } else if (lowerUrl.endsWith('.pdf')) {
    return 'pdf';
  } else {
    return 'docx'; // ✅ Default to DOCX (most common document type)
  }
}
```

**Update `_extractAllDocuments()` to handle DOCX:**
```dart
case 'docx':
  await _updatePodcastStatus(podcastId, 'processing', 8 + (i * 2),
      stageDescription: '📄 Extracting text from Word document: $name...');
  
  final docxFile = File(url);
  final bytes = await docxFile.readAsBytes();
  extractedText = await _extractDocxText(bytes);
  break;

case 'text':
  await _updatePodcastStatus(podcastId, 'processing', 8 + (i * 2),
      stageDescription: '📄 Reading text file: $name...');
  
  final textFile = File(url);
  extractedText = await textFile.readAsString();
  break;
```

---

### ❌ **ISSUE #4: Gemini Model Not Found**
```
models/gemini-2.0-flash-exp is not found for API version v1, or is not supported for generateContent
```

**Root Cause:**
- Multiple services using experimental model `gemini-2.0-flash-exp` which doesn't exist
- Should use stable model like `gemini-1.5-flash` or `gemini-2.0-flash-thinking-exp-1219`

**Files to Fix:**
1. `lib/services/podcast/knowledge_extraction_service.dart:40`
2. `lib/services/podcast/enhanced_tts_service.dart:33`
3. `lib/services/podcast/rag_script_generation_service.dart:48`
4. `lib/services/podcast/transcription_service.dart:40`
5. `lib/services/podcast/rag_service.dart:340`
6. `lib/services/podcast/web_scraping_service.dart:44`
7. `lib/services/podcast/reranking_service.dart:38`

**Fix Required:**
```dart
// OLD (BROKEN):
model: 'gemini-2.0-flash-exp',

// NEW (WORKING):
model: 'gemini-1.5-flash',  // Stable, fast, reliable
// OR
model: 'gemini-2.0-flash-thinking-exp-1219',  // Latest stable experimental
```

---

### ❌ **ISSUE #5: Pinecone Index Creation Failure**
```
HTTP 422: Failed to deserialize the JSON body into the target type: missing field `spec` at line 1 column 95
⚠️  Error checking index existence: type '_Map<String, dynamic>' is not a subtype of type 'List<dynamic>'
```

**Root Cause:**
- Pinecone API expecting `spec` field in index creation request
- Response parsing expecting List but getting Map

**Fix Required:** (Check `vector_store_service.dart`)
```dart
// Pinecone index creation request needs proper spec:
{
  "name": "flaire-podcast-vectors",
  "dimension": 768,
  "metric": "cosine",
  "spec": {  // ✅ ADD THIS
    "serverless": {
      "cloud": "gcp",
      "region": "us-central1"
    }
  }
}
```

---

### ⚠️ **ISSUE #6: Firebase App Check Failures** (Non-blocking but needs attention)
```
Error getting App Check token. Error: com.google.firebase.FirebaseException: Too many attempts.
```

**Fix:** User needs to disable App Check enforcement OR register debug token as discussed earlier

---

### ⚠️ **ISSUE #7: Show Notes JSON Parse Error** (Non-critical)
```
Error generating show notes with chapters: FormatException: Unexpected end of input (at line 56, character 23)
```

**Fix:** Add JSON repair logic in `show_notes_service.dart` or retry with explicit JSON format instructions

---

## Priority Fix Order:

1. **🔥 CRITICAL:** Fix Firestore rules for `podcasts` collection (BLOCKS EVERYTHING)
2. **🔥 CRITICAL:** Fix audio file deletion before upload (BLOCKS COMPLETION)
3. **🔴 HIGH:** Fix file type detection for DOCX files
4. **🔴 HIGH:** Fix Gemini model name in all services
5. **🟡 MEDIUM:** Fix Pinecone index creation
6. **🟢 LOW:** Add JSON repair for show notes
7. **🟢 LOW:** Handle App Check errors gracefully

---

## Quick Test After Fixes:

1. Deploy new Firestore rules: `firebase deploy --only firestore`
2. Hot restart app
3. Try podcast generation with a DOCX file
4. Monitor logs for "Audio file verified" message
5. Check if upload succeeds

---

## Commands to Run:

```bash
# 1. Fix Firestore rules (CRITICAL)
firebase deploy --only firestore

# 2. Hot restart app
# Press 'r' in terminal or restart from IDE

# 3. Monitor logs
adb logcat -s flutter:I

# 4. Test podcast generation
# Use a DOCX file to verify all fixes
```

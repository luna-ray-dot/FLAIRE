# 🎬 YouTube Feature Migration Plan

## 📋 Overview
**Goal:** Move YouTube video → Study materials feature from AI Chat to Study section (Document Upload screen), following the exact same procedure as uploaded documents.

**Current Location:** `lib/screens/ai_tutor/unified_ai_chat_screen.dart`  
**Target Location:** `lib/screens/documents/document_upload_screen.dart`

---

## 🔍 Current State Analysis

### YouTube Feature in AI Chat (TO BE REMOVED)
**File:** `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

**Lines to Remove:**
- Line 29: Import statement
  ```dart
  import '../../services/youtube_to_study_pipeline_service.dart';
  ```
- Lines 104-105: Service instance
  ```dart
  late final YouTubeToStudyPipelineService _youtubePipeline;
  _youtubePipeline = YouTubeToStudyPipelineService();
  ```
- Lines 1266-1321: Detection in `_handleSpecialFeatures()`
  ```dart
  if (youtubeMatch != null) {
    final wantsStudyMaterials = lowerText.contains('lesson') || ...
    if (wantsStudyMaterials) {
      await _generateYouTubeStudyMaterials(videoUrl);
    }
  }
  ```
- Lines 2483-2669: Method `_generateYouTubeStudyMaterials(String url)`
  - Network connectivity check
  - Progress tracking (0-100%)
  - Pipeline execution with callbacks
  - Success message display
  - Error handling

**Total Removal:** ~240 lines of code

### Target: Document Upload Screen
**File:** `lib/screens/documents/document_upload_screen.dart`

**Current Architecture:**
```dart
enum ImportSource {
  file('📄', 'File Upload', 'PDF, DOCX, TXT, MD'),
  camera('📷', 'Camera', 'Scan documents'),
  quizlet('🎴', 'Quizlet', 'Import from Quizlet'),
  csv('📊', 'CSV/Anki', 'Import spreadsheet'),
  url('🔗', 'URL', 'Import from web'),
  paste('📝', 'Paste Text', 'Paste content directly');
}
```

**Processing Flow:**
```
User selects source → Input content → Select subject (optional) → 
Configure study plan → Press "Create Study Plan" → 
Process content → Show success dialog
```

---

## 🎯 Implementation Strategy

### PHASE 1: Add YouTube to Document Upload ✅

#### Step 1.1: Update ImportSource Enum
**Location:** Line 44 in `document_upload_screen.dart`

**Add:**
```dart
enum ImportSource {
  file('📄', 'File Upload', 'PDF, DOCX, TXT, MD'),
  camera('📷', 'Camera', 'Scan documents'),
  youtube('🎬', 'YouTube Video', 'Learn from video content'),  // ← NEW
  quizlet('🎴', 'Quizlet', 'Import from Quizlet'),
  csv('📊', 'CSV/Anki', 'Import spreadsheet'),
  url('🔗', 'URL', 'Import from web'),
  paste('📝', 'Paste Text', 'Paste content directly');
}
```

**Rationale:** Place YouTube between camera and quizlet for logical grouping (media sources)

---

#### Step 1.2: Add Service Import & Instance
**Location:** Top of file (imports section) and state class

**Add Import:**
```dart
import '../../services/youtube_to_study_pipeline_service.dart';
```

**Add Instance:** (In `_DocumentUploadScreenState` class)
```dart
// YouTube service
late final YouTubeToStudyPipelineService _youtubeService;
```

**Initialize in initState():**
```dart
@override
void initState() {
  super.initState();
  _youtubeService = YouTubeToStudyPipelineService();
  // ... existing code
}
```

---

#### Step 1.3: Add YouTube Text Controller
**Location:** In state variables section (~line 75)

**Add:**
```dart
final TextEditingController _youtubeUrlController = TextEditingController();
```

**Dispose in dispose():**
```dart
@override
void dispose() {
  _cleanupTempFile();
  _fadeController.dispose();
  _textController.dispose();
  _urlController.dispose();
  _youtubeUrlController.dispose();  // ← NEW
  super.dispose();
}
```

---

#### Step 1.4: Update `_buildImportContent()` Switch
**Location:** Line ~460

**Add Case:**
```dart
Widget _buildImportContent() {
  switch (_selectedSource) {
    case ImportSource.file:
      return _buildFileUploadSection();
    case ImportSource.camera:
      return _buildCameraSection();
    case ImportSource.youtube:           // ← NEW
      return _buildYouTubeSection();     // ← NEW
    case ImportSource.quizlet:
      return _buildQuizletSection();
    case ImportSource.csv:
      return _buildCSVAnkiSection();
    case ImportSource.url:
      return _buildURLSection();
    case ImportSource.paste:
      return _buildPasteSection();
  }
}
```

---

#### Step 1.5: Create YouTube Input Section UI
**Location:** Add new method after `_buildURLSection()`

**Method:**
```dart
/// YouTube video import section
Widget _buildYouTubeSection() {
  return _buildGlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.smart_display, color: Colors.red, size: 24),
            ),
            const SizedBox(width: 12),
            const Text(
              'YouTube Video URL',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Info text
        Text(
          'Generate comprehensive study materials from any YouTube educational video. '
          'Our AI will extract the content and create detailed lessons, flashcards, and study plans.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 20),

        // URL input field
        TextField(
          controller: _youtubeUrlController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'https://www.youtube.com/watch?v=...',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
            prefixIcon: Icon(Icons.link, color: AppTheme.primaryColor),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.primaryColor, width: 2),
            ),
          ),
          maxLines: 2,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 16),

        // Supported formats
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue[300], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Supports: Educational videos, lectures, tutorials, documentaries',
                  style: TextStyle(
                    color: Colors.blue[100],
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Preview section (if URL is valid)
        if (_youtubeUrlController.text.trim().isNotEmpty &&
            _isValidYouTubeUrl(_youtubeUrlController.text.trim()))
          ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green[300], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Valid YouTube URL detected',
                      style: TextStyle(
                        color: Colors.green[100],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
      ],
    ),
  ).animate().fadeIn(duration: 400.ms, delay: 100.ms);
}

/// Validate YouTube URL format
bool _isValidYouTubeUrl(String url) {
  final youtubeRegex = RegExp(
    r'^(https?://)?(www\.)?(youtube\.com/watch\?v=|youtu\.be/|youtube\.com/embed/|youtube\.com/v/)([a-zA-Z0-9_-]{11})',
    caseSensitive: false,
  );
  return youtubeRegex.hasMatch(url);
}
```

---

#### Step 1.6: Update `_canProcess()` Method
**Location:** Line ~1400

**Add YouTube Case:**
```dart
bool _canProcess() {
  switch (_selectedSource) {
    case ImportSource.file:
    case ImportSource.camera:
    case ImportSource.csv:
      return _selectedFile != null &&
          (_useUnifiedPipeline || _selectedSubjectId != null);
    
    case ImportSource.youtube:  // ← NEW
      return _youtubeUrlController.text.trim().isNotEmpty &&
          _isValidYouTubeUrl(_youtubeUrlController.text.trim()) &&
          (_useUnifiedPipeline || _selectedSubjectId != null);
    
    case ImportSource.quizlet:
    case ImportSource.paste:
      return _textController.text.trim().isNotEmpty &&
          (_useUnifiedPipeline || _selectedSubjectId != null);
    
    case ImportSource.url:
      return _urlController.text.trim().isNotEmpty &&
          (_useUnifiedPipeline || _selectedSubjectId != null);
  }
}
```

---

#### Step 1.7: Update `_startProcessing()` Switch
**Location:** Line ~1650

**Add YouTube Case:**
```dart
// Process based on import source
switch (_selectedSource) {
  case ImportSource.file:
  case ImportSource.camera:
    await _processFileImport(userId, subjectName);
    break;
  case ImportSource.youtube:           // ← NEW
    await _processYouTubeImport(userId, subjectName);  // ← NEW
    break;
  case ImportSource.quizlet:
    await _processQuizletImport(userId, subjectName);
    break;
  case ImportSource.csv:
    await _processCSVImport(userId, subjectName);
    break;
  case ImportSource.url:
    await _processURLImport(userId, subjectName);
    break;
  case ImportSource.paste:
    await _processTextImport(userId, subjectName);
    break;
}
```

---

#### Step 1.8: Create YouTube Processing Method
**Location:** Add after `_processTextImport()` (around line 2100)

**Method:**
```dart
/// Process YouTube video import
Future<void> _processYouTubeImport(String userId, String subjectName) async {
  final videoUrl = _youtubeUrlController.text.trim();
  
  if (!_isValidYouTubeUrl(videoUrl)) {
    _showError('Invalid YouTube URL');
    setState(() => _isProcessing = false);
    return;
  }

  try {
    // Start the detailed progress tracking
    _courseProgress.start();
    _updateProgress(0.05, '🎬 Initializing YouTube import...', 'Validating video URL');

    // Check network connectivity
    _updateProgress(0.08, '📡 Checking connectivity...', 'Verifying internet connection');
    
    // Process using YouTube pipeline
    _updateProgress(0.12, '🎥 Processing YouTube video...', 'Starting analysis');

    final result = await _youtubeService.processYouTubeVideoToStudyMaterials(
      userId: userId,
      videoUrl: videoUrl,
      examDate: _examDate,
      examSubject: subjectName,
      studyHoursPerDay: _studyHoursPerDay,
      onProgress: (progress, stage) {
        if (mounted) {
          setState(() {
            _progress = progress;
            _progressStage = stage;
            _progressDetail = _getYouTubeProgressDetail(progress);
          });
        }
      },
      // Detailed progress callback
      onDetailedProgress: (progress, stageId, subStage, detail, stats) {
        if (mounted) {
          _courseProgress.updateProgress(
            progress: progress,
            stageId: stageId,
            subStage: subStage,
            detail: detail,
          );
          if (stats != null) {
            _courseProgress.updateFlashcardProgress(
              totalLessons: stats['totalLessons'],
              completedLessons: stats['completedLessons'],
              totalFlashcards: stats['totalFlashcards'],
              generatedFlashcards: stats['generatedFlashcards'],
              totalDiagrams: stats['totalDiagrams'],
              generatedDiagrams: stats['generatedDiagrams'],
            );
          }
        }
      },
    );

    if (!mounted) return;

    if (result.success) {
      _courseProgress.complete();
      HapticFeedbackService().success();

      // Small delay to show completion animation
      await Future.delayed(const Duration(milliseconds: 800));

      await _showSuccessDialog(
        'YouTube Study Plan Created! 🎬',
        'Video: ${result.videoTitle ?? "Unknown"}\n'
        'Lessons: ${result.lessonsCreated}\n'
        'Flashcards: ${result.flashcardsGenerated}\n'
        'Duration: ${_formatDuration(result.videoDuration)}',
      );

      // Clear input
      _youtubeUrlController.clear();
    } else {
      _courseProgress.setError(result.error ?? 'YouTube import failed');
      throw Exception(result.error ?? 'YouTube import failed');
    }
  } catch (e) {
    Logger.error('YouTube import error: $e');
    _courseProgress.setError(e.toString());
    if (mounted) {
      _showError('YouTube import failed: ${e.toString()}');
    }
    rethrow;
  } finally {
    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }
}

/// Get progress detail text for YouTube processing
String _getYouTubeProgressDetail(double progress) {
  if (progress < 0.15) return 'Extracting video transcript...';
  if (progress < 0.3) return 'Analyzing video content and structure...';
  if (progress < 0.45) return 'Building knowledge graph...';
  if (progress < 0.6) return 'Generating detailed lessons...';
  if (progress < 0.75) return 'Creating flashcards...';
  if (progress < 0.9) return 'Generating study timetable...';
  return 'Finalizing study materials...';
}

/// Format video duration
String _formatDuration(int? seconds) {
  if (seconds == null || seconds == 0) return 'Unknown';
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final secs = seconds % 60;
  
  if (hours > 0) {
    return '${hours}h ${minutes}m ${secs}s';
  } else if (minutes > 0) {
    return '${minutes}m ${secs}s';
  } else {
    return '${secs}s';
  }
}
```

---

#### Step 1.9: Clear YouTube Input on Source Change
**Location:** In `_buildImportSourceSelector()`, update `onTap` handler

**Update:**
```dart
onTap: () {
  HapticFeedback.lightImpact();
  setState(() {
    _selectedSource = source;
    // Clear previous selections
    _selectedFile = null;
    _selectedFileName = '';
    _textController.clear();
    _urlController.clear();
    _youtubeUrlController.clear();  // ← ADD THIS
  });
},
```

---

### PHASE 2: Remove YouTube from AI Chat ❌

#### Step 2.1: Remove Import Statement
**File:** `lib/screens/ai_tutor/unified_ai_chat_screen.dart`  
**Line:** 29

**Remove:**
```dart
import '../../services/youtube_to_study_pipeline_service.dart';
```

---

#### Step 2.2: Remove Service Instance
**Lines:** 104-105

**Remove:**
```dart
late final YouTubeToStudyPipelineService _youtubePipeline;
_youtubePipeline = YouTubeToStudyPipelineService();
```

---

#### Step 2.3: Remove YouTube Detection Logic
**Lines:** 1266-1321 (in `_handleSpecialFeatures()` method)

**Remove Entire Block:**
```dart
// YouTube URL detection for study materials
final youtubeRegex = RegExp(
  r'(https?://)?(www\.)?(youtube\.com/watch\?v=|youtu\.be/|youtube\.com/embed/|youtube\.com/v/)([a-zA-Z0-9_-]{11})',
  caseSensitive: false,
);
final youtubeMatch = youtubeRegex.firstMatch(lowerText);

if (youtubeMatch != null) {
  final videoUrl = lowerText.contains('youtube.com')
      ? youtubeMatch.group(0)!
      : 'https://www.youtube.com/watch?v=${youtubeMatch.group(4)}';

  // Check if user wants study materials
  final wantsStudyMaterials = lowerText.contains('lesson') ||
      lowerText.contains('study') ||
      lowerText.contains('material') ||
      lowerText.contains('flashcard') ||
      lowerText.contains('learn') ||
      lowerText.contains('teach') ||
      lowerText.contains('explain') ||
      lowerText.contains('understand') ||
      lowerText.contains('course') ||
      lowerText.contains('notes') ||
      lowerText.contains('summary') ||
      lowerText.contains('timetable') ||
      lowerText.contains('schedule') ||
      lowerText.contains('plan') ||
      lowerText.contains('guide');

  if (wantsStudyMaterials) {
    Logger.info('📹 Detected YouTube URL with study intent: $videoUrl');

    await _generateYouTubeStudyMaterials(videoUrl);
    return true; // Handled
  }
}
```

---

#### Step 2.4: Remove YouTube Generation Method
**Lines:** 2483-2669

**Remove Entire Method:**
```dart
Future<void> _generateYouTubeStudyMaterials(String url) async {
  // ... entire method body (~186 lines)
}
```

---

### PHASE 3: Testing & Verification ✅

#### Test Checklist:

**Document Upload Tests:**
- [ ] YouTube option appears in import sources
- [ ] YouTube icon and label display correctly
- [ ] YouTube URL input field works
- [ ] URL validation works (valid/invalid URLs)
- [ ] Subject selection works (optional with unified pipeline)
- [ ] Study plan options work (exam date, hours per day)
- [ ] "Create Study Plan" button enables when URL is valid
- [ ] Progress tracking displays correctly
- [ ] Success dialog shows video details
- [ ] Materials saved to Firestore correctly

**YouTube Processing Tests:**
- [ ] Valid YouTube URL processes successfully
- [ ] Invalid URL shows error message
- [ ] Network error handling works
- [ ] Progress stages display correctly (5 stages)
- [ ] Lessons generated correctly (5-7 lessons)
- [ ] Flashcards generated correctly (30-50 cards)
- [ ] Timetable generated correctly
- [ ] All data saved to `youtube_study_materials` collection

**AI Chat Tests:**
- [ ] No YouTube detection in chat anymore
- [ ] Chat still works for other features
- [ ] No compilation errors
- [ ] No runtime errors

**Integration Tests:**
- [ ] YouTube materials appear in Study section
- [ ] Materials integrate with existing study flow
- [ ] Flashcards appear in flashcard player
- [ ] Timetables appear in schedule
- [ ] No breaking changes to document upload flow

---

## 📊 Success Metrics

**Before Migration:**
- YouTube feature only accessible via AI Chat
- Required specific keywords in chat message
- 15+ detection patterns
- Hidden from Study section users

**After Migration:**
- YouTube feature in proper Study section
- Clear, dedicated UI element
- Easy discovery (import source chip)
- Follows exact document upload pattern
- Consistent with all other study material sources

---

## 🎯 Expected Outcomes

1. **Better User Experience:**
   - YouTube feature in logical location (Study section)
   - Clear, intuitive UI (matches document upload)
   - No hidden keyword requirements
   - Consistent with other import sources

2. **Cleaner Architecture:**
   - AI Chat focused on chat functionality
   - Study materials consolidated in one place
   - Single source of truth for study imports
   - No duplicate functionality

3. **Maintainability:**
   - All import logic in one file
   - Easier to add new sources
   - Consistent error handling
   - Unified progress tracking

---

## 📝 Files Modified

### Modified Files:
1. **`lib/screens/documents/document_upload_screen.dart`**
   - Added: ImportSource.youtube enum value
   - Added: `_youtubeUrlController`
   - Added: `_youtubeService` instance
   - Added: `_buildYouTubeSection()` method
   - Added: `_processYouTubeImport()` method
   - Added: `_isValidYouTubeUrl()` helper
   - Added: `_getYouTubeProgressDetail()` helper
   - Added: `_formatDuration()` helper
   - Modified: `_buildImportContent()` switch
   - Modified: `_canProcess()` conditions
   - Modified: `_startProcessing()` switch
   - Modified: `dispose()` cleanup
   - Total additions: ~200 lines

2. **`lib/screens/ai_tutor/unified_ai_chat_screen.dart`**
   - Removed: Import statement (line 29)
   - Removed: Service instance (lines 104-105)
   - Removed: YouTube detection (lines 1266-1321)
   - Removed: Generation method (lines 2483-2669)
   - Total removals: ~240 lines

### Net Change: -40 lines (code reduction!)

---

## 🚀 Implementation Timeline

**Total Estimated Time:** 2-3 hours

- **Phase 1 (Add YouTube):** 1.5 hours
  - Enum update: 5 min
  - Service setup: 10 min
  - UI method: 30 min
  - Processing method: 30 min
  - Integration: 15 min

- **Phase 2 (Remove from Chat):** 30 minutes
  - Code removal: 15 min
  - Verification: 15 min

- **Phase 3 (Testing):** 1 hour
  - Unit tests: 20 min
  - Integration tests: 20 min
  - Manual testing: 20 min

---

## ⚠️ Risk Mitigation

**Potential Issues:**
1. **YouTube service API compatibility:** Verify service interface matches
2. **Progress callback differences:** Ensure callbacks work with document upload UI
3. **Firestore data structure:** Verify YouTube data integrates with existing structure
4. **Error handling:** Test all error cases (network, invalid URL, processing failure)

**Rollback Plan:**
- Git commit before starting
- Keep AI Chat code commented out initially
- Test document upload extensively before removing chat code
- Can revert to previous commit if issues arise

---

## ✅ Definition of Done

- [ ] YouTube appears as import source in Document Upload screen
- [ ] YouTube URL input UI matches design of other sources
- [ ] YouTube processing uses exact same flow as documents
- [ ] Progress tracking works identically to document upload
- [ ] Success dialog shows video-specific details
- [ ] All YouTube code removed from AI Chat screen
- [ ] No compilation errors
- [ ] No runtime errors
- [ ] All tests pass
- [ ] End-to-end YouTube → Study materials flow works
- [ ] Documentation updated
- [ ] User can import YouTube videos from Study section
- [ ] Feature follows EXACT same procedure as document upload ✅

---

## 📚 Related Services

**Services Used:**
- `YouTubeToStudyPipelineService` - Main YouTube processing
- `PremiumAIService` - Transcript extraction
- `GeminiService` - AI generation
- `FirebaseFirestore` - Data persistence
- `CourseCreationProgress` - Progress tracking UI
- `HapticFeedbackService` - User feedback

**No Changes Needed:**
- `youtube_to_study_pipeline_service.dart` - Works as-is
- Firestore structure - Already compatible
- All AI services - Already integrated

---

## 🎓 Learning Points

**Key Architectural Patterns Used:**
1. **Enum-based source selection** - Clean, extensible design
2. **Strategy pattern** - Different processors for different sources
3. **Observer pattern** - Progress callbacks for UI updates
4. **Template method** - Consistent processing flow
5. **Dependency injection** - Services passed via constructors

**Best Practices Applied:**
1. Single Responsibility - Each method does one thing
2. DRY - Reuse existing progress tracking
3. Consistent naming - Follow existing conventions
4. Error handling - Comprehensive try-catch
5. User feedback - Progress, success, errors

---

**Status:** Ready for Implementation 🚀
**Priority:** HIGH - User requested with emphasis "DETAILLY IMPLEMENT THIS WITH CAUTION"
**Estimated Completion:** Today

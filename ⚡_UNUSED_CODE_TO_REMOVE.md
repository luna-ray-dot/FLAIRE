# 🧹 Unused Code Cleanup Required

## File: `lib/screens/study/flashcard_session_screen.dart`

**Status**: 8 lint warnings remaining (unused fields and methods)

### ⚠️ Unused Fields (3)

1. **Line 105**: `int _answeredCount = 0;`
2. **Line 106**: `int _totalQueueCards = 0;`  
3. **Line 107**: `bool _loadingQueue = false;`

These were used by `_loadQueueProgress()` method which should also be removed.

### ⚠️ Unused Methods (5)

4. **Line 498**: `Widget _buildSmartToolbar()` (~28 lines)
   - Builds a toolbar with hint and AI explain buttons
   - Already have these features in Study Tools drawer

5. **Line 738**: `Widget _buildRevolutionaryLearningControls()` (~150 lines)
   - Contains `_buildDifficultyIndicator()` and `_buildInterleavedPracticeToggle()`
   - Features available elsewhere in UI

6. **Line 1075**: `Future<void> _showAIMnemonic()` (~39 lines)
   - AI-powered mnemonic generation
   - Not currently wired up to UI

7. **Line 1116**: `Future<void> _showVisualAid()` (~288 lines)
   - Includes helper method `_getVisualAidIcon()` (line 1303)
   - Multi-modal visual aid generation
   - Not currently wired up to UI

8. **Line 1404**: `Future<void> _showKnowledgeGraph()` (~570 lines)
   - Massive feature with 6 helper methods:
     - `_addSampleConcepts()` (line ~1493)
     - `_buildKnowledgeGraphDialog()` (line ~1552) 
     - `_buildConceptNode()` (line ~1739)
     - `_showConceptDetails()` (line ~1869)
     - `_buildDetailRow()` (line ~1935)
     - `_buildLegendItem()` (line ~1958)
   - Interactive concept mapping feature
   - Not currently wired up to UI

## 📊 Impact

- **Total lines to remove**: ~1,075 lines
- **File reduction**: 3,320 → ~2,245 lines (32% reduction)
- **Current file size**: 3,320 lines
- **All warnings are non-blocking** (code compiles fine)

## ✅ Already Fixed

- ✅ Deprecated `activeColor` → `activeThumbColor` (commit 3d41ec5)

## 🛠️ How to Fix

### Option 1: Manual Deletion (Recommended for large methods)
Delete each method and field manually in your editor

### Option 2: Command Line (Fast but risky)
```bash
# Remove specific line ranges using sed (be careful!)
sed -i '105,107d' flashcard_session_screen.dart  # Remove fields
sed -i '498,527d' flashcard_session_screen.dart  # Remove _buildSmartToolbar
# ... etc for each method
```

### Option 3: Let Dart Analyzer Guide
The Dart analyzer will show you exactly where each unused element is. Use your IDE's "Remove unused declaration" quick fix if available.

## 📝 Notes

- These are **quality warnings**, not errors
- The app functions perfectly with these warnings
- Removing them will:
  - ✅ Clean up lint output
  - ✅ Reduce file size significantly  
  - ✅ Improve code maintainability
  - ✅ Remove dead code clutter

## 🎯 Priority

**Low Priority** - These don't affect functionality, only code quality metrics.

Consider removing them during a dedicated cleanup session rather than holding up other work.

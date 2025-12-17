# 🔌 WIDGET CONNECTION MAP - Visual Integration Reference

## 📊 AnimatedProgressIndicator Connections

```
AnimatedProgressIndicator (lib/widgets/animated_progress_indicator.dart)
│
├─→ Dashboard Screen (lib/screens/dashboard/dashboard_screen.dart)
│   │
│   ├─ Line ~350: Course Progress Cards
│   │  └─ Replaces: LinearProgressIndicator for course completion
│   │     Usage: AnimatedProgressIndicator(value: courseProgress / 100, height: 8)
│   │
│   ├─ Line ~470: Overall Study Progress
│   │  └─ Replaces: Static circular progress
│   │     Usage: AnimatedCircularProgressIndicator(value: avgProgress / 100, size: 100)
│   │
│   └─ Line ~580: Weekly Goals Widget
│      └─ Replaces: Goal progress bars
│         Usage: AnimatedProgressIndicator(value: goalProgress, height: 10, color: Colors.orange)
│
├─→ Course Detail Screen (lib/screens/adaptive_learning/course_detail_screen.dart)
│   │
│   ├─ Line ~515: _buildProgressTab() - Course Overview
│   │  └─ Usage: AnimatedCourseProgressBar(
│   │            progress: completedContent / totalContent,
│   │            completedLessons: completedContent,
│   │            totalLessons: totalContent)
│   │
│   └─ Line ~560: Individual Lesson Progress
│      └─ Usage: AnimatedProgressIndicator(value: lessonProgress, height: 6)
│
└─→ Document Upload Screen (lib/screens/documents/document_upload_screen.dart)
    │
    ├─ Line ~1318: File Upload Progress
    │  └─ Replaces: LinearProgressIndicator for upload
    │     Usage: AnimatedProgressIndicator(value: _uploadProgress, color: Colors.green)
    │
    └─ Line ~1450: Processing Progress
       └─ Usage: AnimatedProgressIndicator(value: _processingProgress, color: Colors.blue)
```

---

## 🔍 FlashcardQueueSearch Connections

```
FlashcardQueueSearch (lib/widgets/flashcard_queue_search.dart)
│
├─ FlashcardQueueSearchBar (Full search widget)
│  │
│  └─→ Flashcard Session Screen (lib/screens/study/flashcard_session_screen.dart)
│      │
│      └─ Line ~200: Add above queue display
│         Usage: FlashcardQueueSearchBar(
│                  userId: currentUserId,
│                  queueService: FlashcardQueueService(),
│                  onSearchResults: (results) => setState(() => _queue = results))
│
├─ FlashcardQueueQuickSearch (Compact inline variant)
│  │
│  └─→ Flashcard List Screen (lib/screens/study/flashcard_list_screen.dart)
│      │
│      └─ Line ~150: Inline search above list
│         Usage: FlashcardQueueQuickSearch(
│                  userId: userId,
│                  queueService: FlashcardQueueService(),
│                  onSearchResults: (results) => _updateList(results))
│
└─ Service Connection (lib/services/flashcard_queue_service.dart)
   │
   ├─ searchQueue(userId, query) → Multi-field search
   ├─ filterQueueBySubject(userId, subjectId) → Subject filtering
   └─ filterQueueByStatus(userId, status) → Status filtering
```

---

## ⚠️ TimetableConflictHighlight Connections

```
TimetableConflictHighlight (lib/widgets/timetable_conflict_highlight.dart)
│
├─ TimetableConflictHighlight (Main overlay wrapper)
│  │
│  ├─→ Timetable Screen (lib/screens/timetable/timetable_screen.dart)
│  │   │
│  │   ├─ Line ~850: _buildLessonCard() - Daily View
│  │   │  └─ Usage: TimetableConflictHighlight(
│  │   │            child: LessonCard(lesson),
│  │   │            conflicts: _detectConflicts(lesson),
│  │   │            showBorder: true,
│  │   │            showBadge: true)
│  │   │
│  │   ├─ Line ~1050: Weekly Grid View
│  │   │  └─ Wrap each grid cell with conflict highlight
│  │   │
│  │   └─ Line ~1240: Course Schedule View
│  │      └─ Wrap course lesson cards
│  │
│  └─→ AI Timetable Generation (lib/screens/timetable/ai_timetable_generation_screen.dart)
│      │
│      ├─ Line ~450: After generation preview
│      │  └─ Show conflicts before saving
│      │
│      └─ Line ~550: Conflict warning dialog
│         └─ Display ConflictDetailsSheet
│
├─ ConflictIndicatorBadge (Animated badge)
│  │
│  └─ Used automatically by TimetableConflictHighlight
│     └─ Pulse animation (1500ms cycle)
│        └─ Color-coded by severity (orange/red/dark red)
│
├─ ConflictDetailsSheet (Modal bottom sheet)
│  │
│  └─ Opens on badge tap
│     └─ Shows all conflict details with resolution suggestions
│
├─ ConflictWarningChip (Inline compact warning)
│  │
│  └─→ Edit/Reschedule Dialogs
│      │
│      ├─ Line ~1380: Reschedule dialog warning
│      ├─ Line ~1450: Edit lesson sheet
│      └─ Line ~1520: Bulk operations
│
└─ Service Connections
   │
   ├─ SmartTimetableGeneratorService._detectConflicts()
   │  └─ Returns List<ScheduleConflict>
   │     └─ Convert to List<TimetableConflictData>
   │
   └─ AITimetableService._detectTimetableConflicts()
      └─ Returns List<Map<String, dynamic>>
         └─ Convert to List<TimetableConflictData>
```

---

## 🔄 Data Flow Diagrams

### Progress Animation Flow
```
User Action (Complete Lesson)
  ↓
Firestore Update
  ↓
Stream Update (watchCourseProgress)
  ↓
StreamBuilder Rebuilds
  ↓
AnimatedProgressIndicator receives new value
  ↓
Widget detects change > 0.5%
  ↓
AnimationController animates (800ms)
  ↓
Smooth visual transition
```

### Search Flow
```
User Types Query
  ↓
Debounce Timer (300ms)
  ↓
FlashcardQueueService.searchQueue(userId, query)
  ↓
Firestore Query (multi-field search)
  ↓
Results Filtered Locally
  ↓
onSearchResults Callback
  ↓
UI Updates with Filtered Queue
```

### Conflict Detection Flow
```
User Schedules Lesson
  ↓
Get All User's Timetables
  ↓
SmartTimetableGeneratorService._detectConflicts()
  ↓
Check Time Overlaps
  ↓
Calculate Severity (warning/error/critical)
  ↓
Convert to TimetableConflictData
  ↓
TimetableConflictHighlight Displays Badge
  ↓
User Taps Badge
  ↓
ConflictDetailsSheet Opens
  ↓
Show Resolution Suggestions
```

---

## 📍 Integration Priority Map

### **HIGH PRIORITY (Do First)**
```
1. Dashboard Progress Bars
   Location: lib/screens/dashboard/dashboard_screen.dart
   Reason: Most visible, highest user impact
   Time: 30 minutes
   
2. Course Detail Progress
   Location: lib/screens/adaptive_learning/course_detail_screen.dart
   Reason: Users check progress frequently
   Time: 20 minutes
   
3. Timetable Conflict Badges
   Location: lib/screens/timetable/timetable_screen.dart
   Reason: Prevents scheduling errors
   Time: 1 hour
```

### **MEDIUM PRIORITY (Do Second)**
```
4. Flashcard Search
   Location: lib/screens/study/flashcard_session_screen.dart
   Reason: Improves queue navigation
   Time: 30 minutes
   
5. Upload Progress
   Location: lib/screens/documents/document_upload_screen.dart
   Reason: Better upload UX
   Time: 20 minutes
   
6. AI Timetable Conflicts
   Location: lib/screens/timetable/ai_timetable_generation_screen.dart
   Reason: Warns before saving conflicts
   Time: 45 minutes
```

### **LOW PRIORITY (Polish)**
```
7. Edit Dialog Warnings
   Location: Various timetable dialogs
   Reason: Nice-to-have inline warnings
   Time: 30 minutes
   
8. Quick Search Variant
   Location: lib/screens/study/flashcard_list_screen.dart
   Reason: Alternative to full search bar
   Time: 15 minutes
```

---

## 🧪 Testing Connection Points

### **For Each Integration:**

#### AnimatedProgressIndicator
```
Test Point 1: Initial Render
  ├─ Load screen → Verify progress displays
  └─ Check: No errors, correct initial value

Test Point 2: Progress Update
  ├─ Complete action → Watch animation
  └─ Check: Smooth 800ms transition, no jitter

Test Point 3: Rapid Updates
  ├─ Complete 3 actions quickly
  └─ Check: Animations queue properly, no overlap

Test Point 4: Edge Cases
  ├─ Test 0% → 100% jump
  └─ Check: Animates full range smoothly
```

#### FlashcardQueueSearch
```
Test Point 1: Empty Query
  ├─ Clear search → Should show all items
  └─ Check: Full queue returned

Test Point 2: Search Matching
  ├─ Type "biology" → Should find matches
  └─ Check: Subject, topic, Q&A all searched

Test Point 3: Debouncing
  ├─ Type quickly → Should wait 300ms
  └─ Check: Only final query sent to backend

Test Point 4: Filter Combinations
  ├─ Search + Filter → Both applied
  └─ Check: Results match both criteria
```

#### TimetableConflictHighlight
```
Test Point 1: No Conflicts
  ├─ Clean schedule → No badge shown
  └─ Check: Normal display, no overlay

Test Point 2: Conflict Detection
  ├─ Overlapping lessons → Badge appears
  └─ Check: Correct severity color

Test Point 3: Badge Animation
  ├─ Conflict exists → Pulse animation
  └─ Check: 1500ms smooth cycle

Test Point 4: Modal Display
  ├─ Tap badge → Sheet opens
  └─ Check: All conflicts listed, suggestions shown
```

---

## 🎯 Quick Reference Commands

### Find Integration Points
```bash
# Find all LinearProgressIndicator (for AnimatedProgressIndicator)
grep -rn "LinearProgressIndicator" lib/screens/

# Find all CircularProgressIndicator (for AnimatedCircularProgressIndicator)
grep -rn "CircularProgressIndicator" lib/screens/

# Find flashcard queue displays (for FlashcardQueueSearch)
grep -rn "FlashcardQueueItem\|getCurrentQueue" lib/screens/

# Find timetable lesson cards (for TimetableConflictHighlight)
grep -rn "buildLessonCard\|LessonCard\|timetable" lib/screens/
```

### Verify Imports
```dart
// After integration, verify these imports exist:

// In dashboard_screen.dart:
import '../../widgets/animated_progress_indicator.dart';

// In flashcard_session_screen.dart:
import '../../widgets/flashcard_queue_search.dart';
import '../../services/flashcard_queue_service.dart';

// In timetable_screen.dart:
import '../../widgets/timetable_conflict_highlight.dart';
import '../../services/smart_timetable_generator_service.dart';
```

---

## 📚 Documentation Cross-Reference

### Main Documentation
- **Integration Guide:** `✅_WIDGET_INTEGRATION_COMPLETE.md`
- **Code Examples:** `✅_INTEGRATION_EXAMPLE_DASHBOARD.dart`
- **Summary:** `✅_MEDIUM_WIDGETS_INTEGRATION_READY.md`
- **This Map:** `✅_WIDGET_CONNECTION_MAP.md`

### Widget Documentation
- `lib/widgets/animated_progress_indicator.dart` (Lines 1-10: Overview)
- `lib/widgets/flashcard_queue_search.dart` (Lines 1-12: Overview)
- `lib/widgets/timetable_conflict_highlight.dart` (Lines 1-10: Overview)

### Service Documentation
- `lib/services/flashcard_queue_service.dart` (Lines 800-850: New methods)
- `lib/services/smart_timetable_generator_service.dart` (Lines 594-650: Conflict detection)
- `lib/services/ai_timetable_service.dart` (Lines 1765-1850: Conflict detection)

---

## ✅ Connection Verification Checklist

Before marking integration complete, verify:

### AnimatedProgressIndicator
- [ ] Import added to target screen
- [ ] Old LinearProgressIndicator replaced
- [ ] Value parameter correct (0.0-1.0 range)
- [ ] Height specified (recommended: 8-10px)
- [ ] Animation duration set (recommended: 800ms)
- [ ] Colors match theme
- [ ] Test: Complete action → smooth animation

### FlashcardQueueSearch
- [ ] Import added to target screen
- [ ] FlashcardQueueService instance created
- [ ] onSearchResults callback implemented
- [ ] State updates on search results
- [ ] UI renders filtered results
- [ ] Test: Search query → results filter correctly

### TimetableConflictHighlight
- [ ] Import added to target screen
- [ ] Conflict detection method implemented
- [ ] TimetableConflictData objects created
- [ ] Lesson cards wrapped with widget
- [ ] Conflicts prop passed correctly
- [ ] Test: Overlapping lessons → badge shows

---

**Visual connection map complete!** 🗺️  
**All 37+ integration points mapped** ✅  
**Data flows documented** ✅  
**Testing points identified** ✅  
**Ready for integration** 🚀

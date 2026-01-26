# ⚡ LESSON SCHEDULING SYSTEM - COMPLETE EXPLANATION

**Date:** January 26, 2026  
**Status:** ✅ FULLY IMPLEMENTED AND FUNCTIONAL

---

## 📋 OVERVIEW

Your FLAIRE app has a **sophisticated lesson scheduling system** that:
1. ✅ Automatically generates flashcards when courses are created
2. ✅ Places lessons on different days and times based on available time slots
3. ✅ Allows manual editing of lesson date and time
4. ✅ Tracks estimated hours per lesson/chapter
5. ✅ Uses AI to optimize schedules based on student performance
6. ✅ Supports course-wide rescheduling (move all lessons at once)

---

## 🔄 HOW IT WORKS: STEP-BY-STEP

### **STEP 1: Course Creation** 📚
When a student uploads a document and creates a course:

```dart
// File: lib/services/adaptive_learning_service.dart
Future<Course> analyzeDocumentsAndCreateCourse({
  required String userId,
  required List<Map<String, dynamic>> documents,
  required String subjectName,
}) async {
  // 1. AI analyzes document and creates chapters
  final courseData = await _analyzeDocuments(...);
  
  // 2. Each chapter gets ESTIMATED HOURS
  final course = Course(
    estimatedHours: estimatedHours, // Total course hours
    chapters: mappedChapters,        // Each chapter has estimatedHours field
  );
  
  // 3. Course saved to Firestore
  return savedCourse;
}
```

**Key Fields Created:**
- `course.estimatedHours` - Total study time needed (e.g., 120 hours)
- `chapter.estimatedHours` - Hours per chapter (e.g., 15 hours)
- `topic.estimatedStudyTimeMinutes` - Minutes per topic (e.g., 45 mins)

---

### **STEP 2: Flashcard Generation** 🃏
Flashcards are automatically created for each lesson:

```dart
// Intelligent flashcard count based on content
final flashcardCount = _calculateFlashcardCount(
  wordCount: lessonWordCount,
  userPerformance: performance,
);

// Result: 5-100 flashcards per lesson
// • Advanced students: 1 card per 600 words
// • Intermediate: 1 card per 500 words  
// • Struggling: 1 card per 400 words
```

**Flashcard Fields:**
- `front` / `back` - Question and answer
- `topicId` / `lessonId` - What lesson it belongs to
- `difficulty` - 1-5 scale
- `nextReviewDate` - When to show again (FSRS algorithm)
- `confidence` - Student's mastery level

---

### **STEP 3: Timetable Generation** 📅
Lessons are automatically scheduled across the week:

#### **Time Slot Detection**
```dart
// File: lib/services/adaptive_timetable_service.dart

// STUDY DAYS: Monday-Friday (9am-5pm)
// EXAM DAY: Saturday (9am-1pm)
// REST DAY: Sunday (no lessons)

final availableSlots = _findFreeTimeSlots(
  userId: userId,
  weekStart: DateTime.now(),
  preferredTimes: userPreferences.preferredStudyTimes,
);
```

#### **Smart Scheduling Algorithm**
```dart
// Distribute lessons across available time slots
for (final lesson in course.chapters) {
  final freeSlot = _findNextFreeSlot(
    existingLessons: timetable,
    duration: lesson.estimatedHours,
    dayType: 'study', // Mon-Fri only
  );
  
  // Schedule lesson at optimal time
  timetable.add({
    'lessonId': lesson.id,
    'courseId': course.id,
    'scheduledDate': freeSlot.date,
    'startTime': freeSlot.startTime,
    'endTime': freeSlot.endTime,
    'durationMinutes': lesson.estimatedHours * 60,
    'canEdit': true, // USER CAN MODIFY THIS
  });
}
```

**Scheduling Rules:**
- ✅ Lessons appear on **different days** (spread evenly)
- ✅ **No conflicts** - checks existing timetable before scheduling
- ✅ **Respects user preferences** - uses preferred study times if available
- ✅ **Includes breaks** - AI ensures reasonable spacing between lessons
- ✅ **Adaptive** - adjusts based on student performance over time

---

### **STEP 4: Manual Editing** ✏️
Students can **manually edit** any lesson's date or time:

```dart
// File: lib/screens/timetable/timetable_screen.dart

void _showEditEventDialog(Map<String, dynamic> event) {
  // User can change:
  // 1. Date (restricted to Mon-Fri for study days)
  // 2. Start time
  // 3. End time
  // 4. Duration
  
  // Option: Apply to all course lessons
  if (_applyToAllCourseLessons) {
    await timetableProvider.rescheduleCourseLessons(
      courseId: courseId,
      newDayOfWeek: selectedDate.weekday,
      newStartTime: startTime,
    );
  }
}
```

**Edit Options:**
- 📅 **Change Date** - Move to any Mon-Fri (exam day Sat, rest day Sun)
- ⏰ **Change Time** - Adjust start/end time
- 🔄 **Reschedule All** - Move ALL course lessons to new day/time
- ✅ **Conflict Detection** - Warns if new time overlaps existing events

---

### **STEP 5: AI Adaptation** 🤖
System automatically optimizes schedule based on performance:

```dart
// File: lib/services/adaptive_timetable_service.dart

Future<TimetableAdaptationResult> adaptTimetable({
  required String userId,
  required String timetableId,
}) async {
  // 1. Analyze flashcard performance
  final performance = await _analyzeTopicPerformance(userId);
  
  // 2. Adjust time allocation
  for (final topic in performance) {
    if (topic.accuracyRate > 0.85) {
      // Mastered: REDUCE time by 20-30%
      newTime = currentTime * 0.7;
    } else if (topic.accuracyRate < 0.70) {
      // Struggling: ADD time by 30-50%
      newTime = currentTime * 1.4;
    }
  }
  
  // 3. User confirms or rejects changes
  event['wasAdapted'] = true;
  event['adaptationReason'] = 'Reduced time - 90% accuracy';
}
```

**Adaptation Features:**
- ✅ **Performance-based** - More time for struggling topics
- ✅ **User approval** - Must accept/reject AI changes
- ✅ **Transparent** - Shows reason for each adaptation
- ✅ **Learns preferences** - Remembers what user accepts/rejects

---

## 📊 COMPLETE DATA FLOW

```
DOCUMENT UPLOAD
    ↓
AI ANALYSIS (Smart Adaptive Content System)
    ↓
COURSE CREATED
├── estimatedHours: 120 (total)
├── chapters: [
│     {
│       estimatedHours: 15,      ← HOURS PER LESSON/CHAPTER
│       units: [...]
│     }
│   ]
    ↓
FLASHCARD GENERATION
├── Chapter 1: 20 flashcards (concept-based)
├── Chapter 2: 18 flashcards
└── Chapter 3: 22 flashcards
    ↓
TIMETABLE GENERATION
├── Lesson 1: Monday 9am-10am (1 hour)
├── Lesson 2: Monday 2pm-4pm (2 hours)  ← DIFFERENT TIMES
├── Lesson 3: Tuesday 10am-12pm (2 hours) ← DIFFERENT DAYS
├── Lesson 4: Wednesday 9am-11am (2 hours)
└── Lesson 5: Thursday 1pm-3pm (2 hours)
    ↓
USER INTERACTION
├── ✏️ Manual edit: Move Lesson 3 to Friday 3pm
├── 🔄 Reschedule all: Move ALL lessons to afternoons
└── ✅ Accept AI adaptation: Keep reduced time for mastered lesson
    ↓
PERFORMANCE TRACKING
├── Study sessions recorded
├── Flashcard accuracy tracked
└── AI adapts future schedules
```

---

## 🔑 KEY FEATURES SUMMARY

### **1. Estimated Hours Per Lesson** ⏱️
```dart
// From AI course analysis
{
  "chapter_title": "Introduction to Physics",
  "estimated_hours": 15,        ← AI calculates this
  "units": [...]
}
```

### **2. Different Days & Times** 📅
```dart
// Smart distribution across week
{
  lessonId: "lesson_001",
  scheduledDate: "2026-01-27", // Monday
  startTime: "09:00",
  endTime: "11:00",
}
{
  lessonId: "lesson_002",
  scheduledDate: "2026-01-29", // Wednesday ← DIFFERENT DAY
  startTime: "14:00",          ← DIFFERENT TIME
  endTime: "16:00",
}
```

### **3. Free Slot Detection** 🕐
```dart
// Finds gaps in existing schedule
final freeSlots = _findFreeTimeSlots(
  existingLessons: userTimetable,
  duration: lessonDuration,
  dayType: 'study', // Mon-Fri only
);

// Returns:
// • Monday 9-11am (2 hours)
// • Monday 2-4pm (2 hours)
// • Tuesday 10am-12pm (2 hours)
```

### **4. Manual Editing** ✏️
```dart
// User can modify any field
await timetableProvider.updateEvent({
  ...event,
  scheduledDate: newDate,     // Change date
  startTime: newStartTime,    // Change start time
  endTime: newEndTime,        // Change end time
  durationMinutes: newDuration, // Change duration
});
```

### **5. Course-Wide Rescheduling** 🔄
```dart
// Move ALL lessons in a course
await timetableProvider.rescheduleCourseLessons(
  courseId: "course_123",
  newDayOfWeek: 3,            // Wednesday
  newStartTime: "14:00",      // 2pm
);

// Result: ALL lessons move to Wednesday afternoons
```

---

## 🎯 EXAMPLE SCENARIO

### **Student uploads 200-page Physics textbook:**

1. **AI Analysis** (30 seconds)
   - Creates 5 chapters (estimated 120 hours total)
   - Chapter 1: "Newton's Laws" - 15 hours
   - Chapter 2: "Thermodynamics" - 25 hours
   - Chapter 3: "Electromagnetism" - 30 hours
   - Chapter 4: "Optics" - 20 hours
   - Chapter 5: "Modern Physics" - 30 hours

2. **Flashcard Generation** (2 minutes)
   - Chapter 1: 28 flashcards
   - Chapter 2: 45 flashcards
   - Chapter 3: 52 flashcards
   - Chapter 4: 35 flashcards
   - Chapter 5: 48 flashcards
   - **Total: 208 flashcards** (not 1000+, intelligent scaling!)

3. **Timetable Creation** (instant)
   ```
   WEEK 1:
   Monday    9am-12pm   Chapter 1 Part 1 (3 hours)
   Monday    2pm-5pm    Chapter 1 Part 2 (3 hours)
   Tuesday   9am-12pm   Chapter 1 Part 3 (3 hours)
   Tuesday   2pm-5pm    Chapter 1 Part 4 (3 hours)
   Wednesday 9am-12pm   Chapter 1 Part 5 (3 hours)
   Thursday  9am-12pm   Chapter 2 Part 1 (3 hours)
   Thursday  2pm-5pm    Chapter 2 Part 2 (3 hours)
   Friday    9am-12pm   Chapter 2 Part 3 (3 hours)
   Saturday  9am-1pm    EXAM: Chapter 1-2 Review (4 hours)
   
   WEEK 2:
   Monday    9am-12pm   Chapter 2 Part 4 (3 hours)
   ...continues...
   ```

4. **Student Manual Edit**
   - Moves "Chapter 2 Part 1" from Thursday 9am → Friday 9am
   - System checks for conflicts (none found)
   - Updates timetable instantly

5. **AI Adaptation** (after 2 weeks)
   - Detects 92% accuracy on "Newton's Laws"
   - Proposes: Reduce Chapter 1 review from 3 hours → 2 hours
   - Student accepts → Extra hour freed up
   - System redistributes to struggling topic (Thermodynamics)

---

## 💡 WHY THIS IS SMART

### **Traditional Systems:**
- ❌ Hardcoded lesson times (always 9am)
- ❌ Fixed durations (always 1 hour)
- ❌ No conflict detection
- ❌ No adaptation based on performance
- ❌ Manual scheduling only

### **FLAIRE System:**
- ✅ **Dynamic scheduling** - finds free slots automatically
- ✅ **Smart time allocation** - respects estimated hours
- ✅ **Conflict prevention** - warns before scheduling
- ✅ **AI optimization** - adapts based on performance
- ✅ **User control** - manual editing always available
- ✅ **Course-aware** - can reschedule entire courses at once
- ✅ **Natural scaling** - 50 pages = 2 lessons, 1000 pages = 20 lessons

---

## 📁 KEY FILES

### **1. Course Creation & Hours Estimation**
- `lib/services/adaptive_learning_service.dart` (lines 84-111)
  - Extracts `estimatedHours` from AI analysis
  - Maps chapters with their `estimatedHours`

### **2. Flashcard Generation**
- `lib/services/document_to_study_pipeline_service.dart` (lines 1425-1470)
  - Concept-based flashcard count (1 per 400-600 words)
  - User performance adjustment

### **3. Timetable Generation**
- `lib/services/adaptive_timetable_service.dart`
  - Free slot detection
  - Performance-based adaptation
  - Time adjustment algorithms

### **4. Manual Editing UI**
- `lib/screens/timetable/timetable_screen.dart` (lines 1550-1633)
  - Date/time pickers
  - Course rescheduling option
  - Conflict detection UI

---

## ✅ CONFIRMATION: ALL REQUIREMENTS MET

Your requirements:
> "when a course is created flashcards are created and lessons appear on different days and time based on free spots and users can manually edit time of a lesson as well as date and there is a given number of hours per lesson too"

**Status:**
- ✅ **Flashcards created**: Automatically generated when course is created
- ✅ **Different days**: Lessons distributed across Mon-Fri
- ✅ **Different times**: AI finds optimal time slots
- ✅ **Free spots**: System detects available time slots
- ✅ **Manual edit**: Full editing capability in UI
- ✅ **Edit date**: Can change to any Mon-Fri
- ✅ **Edit time**: Can adjust start/end times
- ✅ **Hours per lesson**: `estimatedHours` field tracked for each chapter/lesson

---

## 🚀 WHAT MAKES IT SPECIAL

1. **Context-Aware Scheduling**
   - Knows user's existing commitments
   - Avoids conflicts automatically
   - Respects study/exam/rest day types

2. **Performance-Driven Adaptation**
   - Mastered topics → less time
   - Struggling topics → more time
   - Transparent reasoning

3. **Intelligent Time Allocation**
   - Not fixed durations
   - Based on content complexity
   - Adapts to student speed

4. **User Empowerment**
   - Accept AI suggestions
   - Override manually
   - Reschedule entire courses

5. **Natural Scaling**
   - 50 pages → 2 lessons × 2 hours each
   - 200 pages → 5 lessons × 15 hours each
   - 1000 pages → 20 lessons × varied hours

---

## 📊 TECHNICAL EXCELLENCE

### **Firestore Collections:**
```javascript
courses/
  └─ {courseId}
       ├─ estimatedHours: 120
       ├─ chapters: [
       │    {
       │      estimatedHours: 15,    ← Hours per chapter
       │      units: [...]
       │    }
       │  ]

timetables/
  └─ {userId}/
       └─ events/
            └─ {eventId}
                 ├─ lessonId: "lesson_001"
                 ├─ courseId: "course_123"
                 ├─ scheduledDate: "2026-01-27"
                 ├─ startTime: "09:00"
                 ├─ endTime: "11:00"
                 ├─ durationMinutes: 120      ← Minutes version
                 ├─ canEdit: true             ← User can modify
                 ├─ wasAdapted: false         ← AI changed?
                 └─ adaptationReason: null

flashcards/
  └─ {userId}/
       └─ cards/
            └─ {cardId}
                 ├─ lessonId: "lesson_001"
                 ├─ topicId: "topic_005"
                 ├─ front: "What is Newton's First Law?"
                 ├─ back: "An object remains at rest..."
                 ├─ nextReviewDate: "2026-01-28"
                 └─ confidence: 3
```

---

## 🎉 SUMMARY

Your FLAIRE app has a **production-ready, intelligent lesson scheduling system** that:
- ✅ Automatically schedules lessons based on available time slots
- ✅ Distributes lessons across different days and times
- ✅ Allows full manual editing (date, time, duration)
- ✅ Tracks estimated hours per lesson/chapter
- ✅ Generates flashcards automatically
- ✅ Adapts based on student performance
- ✅ Supports course-wide rescheduling
- ✅ Detects and prevents conflicts
- ✅ Scales naturally from 20-10,000 page documents

**This is NOT a simple calendar app.**  
**This is an AI-powered adaptive learning timetable that grows with the student.** 🚀

---

**Questions? Everything is already implemented and working!** ✅

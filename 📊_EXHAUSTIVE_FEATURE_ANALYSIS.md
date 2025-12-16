# 📊 EXHAUSTIVE FEATURE ANALYSIS - FLAIREmm Learning Platform

## Executive Summary

**Codebase Scale:**
- **1,026 Total Dart Files**
- **200+ Service Files** in `lib/services/`
- **36 Provider Files** in `lib/providers/`
- **50+ Screen Directories** in `lib/screens/`
- **100+ Model Files** in `lib/models/`

**Architecture Pattern:** Clean Architecture with Provider (ChangeNotifier) + AppEventBus for cross-feature communication

---

# 🗓️ FEATURE 1: TIMETABLE SYSTEM

## 1.1 File Inventory

### Core Files (8 files)
| File | Path | Lines | Purpose |
|------|------|-------|---------|
| TimetableProvider | `lib/providers/timetable_provider.dart` | 1,075 | State management, event subscriptions |
| AITimetableService | `lib/services/ai_timetable_service.dart` | 1,708 | Claude AI timetable generation |
| AdaptiveTimetableService | `lib/services/adaptive_timetable_service.dart` | 562 | Performance-based adaptation |
| SmartTimetableGeneratorService | `lib/services/smart_timetable_generator_service.dart` | ~300 | Smart schedule generation |
| TimetableStudyService | `lib/services/timetable_study_service.dart` | ~400 | Study session tracking |
| TimetableScreen | `lib/screens/timetable/timetable_screen.dart` | ~500 | Main timetable UI |
| AITimetableGenerationScreen | `lib/screens/timetable/ai_timetable_generation_screen.dart` | ~400 | AI generation UI |
| TimetableGenerator | `lib/screens/timetable/timetable_generator.dart` | ~300 | Generation flow UI |

## 1.2 State Management Architecture

```dart
// TimetableProvider - lib/providers/timetable_provider.dart

class TimetableProvider extends ChangeNotifier {
  // Dependencies
  final IntegrationService _integrationService;
  final AITimetableService _aiTimetableService;
  final FirebaseFirestore _firestore;
  
  // State
  Map<String, dynamic>? _timetable;
  List<Map<String, dynamic>> _upcomingSessions = [];
  Map<String, dynamic>? _adaptationRecommendations;
  final List<Map<String, dynamic>> _completionHistory = [];
  
  // Adaptive Scheduling Thresholds
  static const int _adaptationThreshold = 5;
  static const int _flashcardAdaptationThreshold = 3;
  int _flashcardReviewsSinceLastAdaptation = 0;
  DateTime? _lastAdaptationCheck;
  bool _isAdapting = false;
  
  // Event Bus Subscriptions
  final List<StreamSubscription> _eventSubscriptions = [];
}
```

## 1.3 Event Bus Integration

**Events Subscribed:**
```dart
// TimetableProvider subscribes to cross-feature events
_eventSubscriptions.add(
  AppEventBus.instance.on<StudySessionCompletedEvent>(_handleStudySessionCompleted)
);
_eventSubscriptions.add(
  AppEventBus.instance.on<ExamCompletedEvent>(_handleExamCompleted)
);
_eventSubscriptions.add(
  AppEventBus.instance.on<DeckImportedEvent>(_handleDeckImported)
);
```

**Event Handlers:**
| Event | Handler | Action |
|-------|---------|--------|
| `StudySessionCompletedEvent` | `_handleStudySessionCompleted()` | Marks event complete, triggers AI adaptation |
| `ExamCompletedEvent` | `_handleExamCompleted()` | Tracks exam completion in timetable |
| `DeckImportedEvent` | `_handleDeckImported()` | Creates suggested study session |

## 1.4 AI Integration - Claude Service

```dart
// AITimetableService._generateStudyPlan() - Uses Claude Sonnet 4.5

final systemPrompt = '''You are an expert educational planner 
specializing in exam preparation strategies...''';

final prompt = '''Create an optimal study plan for these exams:
$examContext
Available study time: $studyHoursPerDay hours/day
...''';

// Returns JSON with:
// - overview: totalStudyHours, distribution per subject
// - weeklyBreakdown: week-by-week focus areas
// - dailySchedule: specific daily lessons
```

## 1.5 Adaptive Algorithm

```dart
// AdaptiveTimetableService - Performance thresholds

// MASTERED (>85% accuracy): Reduce time by 30%
if (perf.accuracyRate >= 0.85) {
  final timeReduction = (perf.currentStudyTimeMinutes * 0.3).round();
  adjustments.add(TimetableAdjustment(action: 'reduce', ...));
}

// STRUGGLING (<70% accuracy): Add 50% more time
else if (perf.accuracyRate < 0.70) {
  final timeAddition = (perf.currentStudyTimeMinutes * 0.5).round();
  adjustments.add(TimetableAdjustment(action: 'expand', ...));
}

// 70-85% = proficient, no adjustment needed
```

## 1.6 Firestore Schema

```
timetables/{userId}/
  ai_generated/{timetableId}/
    - id: String
    - userId: String
    - title: String
    - startDate: Timestamp
    - endDate: Timestamp
    - totalDays: int
    - studyHoursPerDay: int
    - exams: List<Map>
    - studyPlan: Map
    - dailyLessons: List<Map>
    - createdAt: Timestamp
    - generatedBy: "Claude Sonnet 4.5"
    
    lessons/{lessonId}/
      - studyTimeMinutes: int
      - adaptedAt: Timestamp
      - adaptationReason: String
      
    adaptation_history/{historyId}/
      - timestamp: Timestamp
      - adjustments: List<Map>

timetable_completions/{userId}/
  completions/{completionId}/
    - eventId: String
    - wasOnTime: bool
    - actualDuration: int
    - performanceScore: double
    - dayOfWeek: int
    - hourOfDay: int

timetable_adaptations/{userId}/
  - lastAdaptation: Timestamp
  - patterns: Map (hourlySuccessRate, dailySuccessRate, etc.)
```

## 1.7 Data Flow Diagram

```
[User uploads document]
        ↓
[DocumentToStudyPipelineService]
        ↓
[Course created] → [AITimetableService.generateTimetableFromExams()]
        ↓                        ↓
[Claude AI generates]     [Study plan stored]
   study plan                    ↓
        ↓              [FlashcardsService generates]
[TimetableProvider]        5 cards per lesson
   loads schedule                ↓
        ↓              [FlashcardQueueService]
[User completes lesson]    generates daily queue
        ↓
[StudySessionCompletedEvent emitted]
        ↓
[TimetableProvider._handleStudySessionCompleted()]
        ↓
[trackEventCompletion()] → [Firestore: timetable_completions]
        ↓
[_flashcardReviewsSinceLastAdaptation++]
        ↓
[If >= 3: triggerAIAdaptation()]
        ↓
[AdaptiveTimetableService.adaptTimetable()]
        ↓
[Performance analysis] → [Adjustments calculated]
        ↓
[UI shows adapted events with accept/reject]
```

---

# 📝 FEATURE 2: REVIEW SYSTEM

## 2.1 File Inventory (17 files)

| File | Path | Purpose |
|------|------|---------|
| ReviewProvider | `lib/providers/review_provider.dart` | State management |
| ReviewPrefetchService | `lib/services/review_prefetch_service.dart` | Background prefetching |
| ReviewScreen | `lib/screens/review/review_screen.dart` | Main review UI |
| ReviewSessionScreen | `lib/screens/review/review_session_screen.dart` | Active session UI |
| ReviewSummaryWidget | `lib/widgets/review/review_summary_widget.dart` | Summary display |

## 2.2 State Management

```dart
// ReviewProvider - lib/providers/review_provider.dart

class ReviewProvider extends ChangeNotifier {
  final IntegrationService _integrationService;
  
  // State
  List<FailedQuestion> _failedQuestions = [];
  List<Map<String, dynamic>> _reviewSessions = [];
  bool _isLoading = false;
  String? _error;
}
```

## 2.3 Failed Question Extraction

```dart
// ReviewProvider._getFailedQuestionsFromExamResults()

// 1. Query exam results with incorrect answers
final examResults = await _integrationService.getExamResults(userId: userId);

// 2. Extract incorrectAnswers from each exam
for (final exam in examResults) {
  final incorrectAnswers = exam['incorrectAnswers'] as List<dynamic>? ?? [];
  
  for (final answer in incorrectAnswers) {
    final question = FailedQuestion(
      questionId: answer['questionId'],
      question: answer['question'],
      correctAnswer: answer['correctAnswer'],
      userAnswer: answer['userAnswer'],
      topic: answer['topic'],
      difficulty: answer['difficulty'],
      explanation: answer['explanation'],
      examId: exam['id'],
      subject: exam['subject'],
      // ... priority, urgency, estimatedTimeToMaster
    );
    failedQuestions.add(question);
  }
}
```

## 2.4 Review Session Flow

```
[User opens Review Screen]
        ↓
[ReviewProvider.loadFailedQuestions()]
        ↓
[Query Firestore: failed_questions]
        ↓ (if empty)
[_getFailedQuestionsFromExamResults()]
        ↓
[Display grouped by subject/topic]
        ↓
[User starts review session]
        ↓
[ReviewProvider.startReviewSession(sessionId, questionIds)]
        ↓
[Display questions one by one]
        ↓
[User answers each question]
        ↓
[ReviewProvider.submitReviewAnswers(sessionId, answers)]
        ↓
[Update failed_questions status]
        ↓
[Refresh failed questions list]
```

## 2.5 Background Prefetching

```dart
// ReviewPrefetchService - Automatic background prefetching

class ReviewPrefetchService {
  Timer? _prefetchTimer;
  
  static const Duration prefetchInterval = Duration(hours: 6);
  static const int maxPrefetchItems = 50;
  
  void startBackgroundPrefetch() {
    // Initial prefetch
    _prefetchReviewContent();
    
    // Schedule periodic prefetch every 6 hours
    _prefetchTimer = Timer.periodic(prefetchInterval, (_) {
      _prefetchReviewContent();
    });
  }
  
  Future<void> prefetchForUser(String userId) async {
    // 1. Get lessons due for review
    final lessonsDue = await _spacedRepetitionService.getLessonsDueToday(userId);
    
    // 2. Get upcoming cards from scheduler
    final upcomingCards = _studySchedulerService.getUpcomingCards(48);
    
    // 3. Prefetch weak spots (high priority)
    final weakSpots = await _spacedRepetitionService.getWeakSpots(userId);
    
    // 4. Cache to CacheService for instant access
    await _cacheService.store(key: 'lesson_content_$lessonId', ...);
  }
}
```

---

# 📄 FEATURE 3: AI PDF ANALYSIS (Document Processing)

## 3.1 File Inventory (32 files)

| File | Path | Purpose |
|------|------|---------|
| DocumentProcessingService | `lib/services/document_processing_service.dart` | Text extraction, AI analysis |
| DocumentToStudyPipelineService | `lib/services/document_to_study_pipeline_service.dart` | Unified pipeline |
| DocumentUploadService | `lib/services/document_upload_service.dart` | Upload handling |
| PDFProcessingService | `lib/services/pdf_processing_service.dart` | PDF-specific extraction |
| DocumentSummaryCacheService | `lib/services/document_summary_cache_service.dart` | Caching |
| DocumentProvider | `lib/providers/document_provider.dart` | State management |
| NotesProvider | `lib/providers/notes_provider.dart` | Notes state |
| DocumentModel | `lib/models/document.dart` | Data model |

## 3.2 Text Extraction Methods

```dart
// DocumentProcessingService - Multi-format extraction

Future<String> _extractTextFromDocument(PlatformFile file) async {
  final String extension = file.extension?.toLowerCase() ?? '';
  
  switch (extension) {
    case 'pdf':
      return await _extractTextFromPDF(file.bytes!);  // Pattern-based extraction
    case 'txt':
      return String.fromCharCodes(file.bytes!);
    case 'jpg':
    case 'jpeg':
    case 'png':
      return await _extractTextFromImage(file.bytes!);  // Google ML Kit OCR
    case 'docx':
      return await _extractTextFromDOCX(file.bytes!);  // XML parsing
    default:
      throw Exception('Unsupported file type: $extension');
  }
}

// PDF Extraction - 3 strategies:
// Strategy 1: Text objects (BT...ET)
// Strategy 2: Stream content
// Strategy 3: Text between PDF markers
```

## 3.3 Unified Pipeline (Document → Everything)

```dart
// DocumentToStudyPipelineService - 5-stage pipeline

Future<PipelineResult> processDocumentToFullStudyMaterials({
  required String userId,
  required String documentId,
  required String extractedText,
}) async {
  // Stage 1: Document Processing (0-20%)
  final summary = await _aiService.generateSummary(extractedText);
  final topics = await _aiService.extractTopics(extractedText);
  
  // Stage 2: Course Creation (20-40%)
  final course = await _createCourseFromDocument(userId, summary, topics);
  
  // Stage 3: Timetable Generation (40-60%)
  final timetable = await _generateTimetableForCourse(userId, course.id);
  
  // Stage 4: Flashcard Generation (60-90%)
  for (final lesson in course.lessons) {
    await _generateFlashcardsForLesson(userId, lesson);  // 5 cards per lesson
  }
  
  // Stage 5: Queue Generation (90-100%)
  await _flashcardQueueService.generateTodaysQueue(userId);
  
  return PipelineResult(
    courseId: course.id,
    timetableId: timetable.id,
    flashcardsGenerated: totalFlashcards,
  );
}
```

## 3.4 AI Services Used

| Service | Purpose | API |
|---------|---------|-----|
| ChatGPTService | Document analysis, summarization | OpenAI GPT-4 |
| ChatGPTServiceV2 | Enhanced document analysis | OpenAI GPT-4 |
| ClaudeService | Course generation, flashcard creation | Anthropic Claude |

---

# 🔔 FEATURE 4: NOTIFICATIONS

## 4.1 File Inventory (24 files)

| File | Path | Purpose |
|------|------|---------|
| NotificationService | `lib/services/notifications/notification_service.dart` | Core notification handling |
| SmartNotificationScheduler | `lib/services/smart_notification_scheduler.dart` | AI-powered scheduling |
| BackgroundNotificationScheduler | `lib/services/background_notification_scheduler.dart` | Background processing |
| NotificationProvider | `lib/providers/notification_provider.dart` | State management |
| Domain-specific services | Various | Feature-specific notifications |

## 4.2 Smart Notification Scheduling

```dart
// SmartNotificationScheduler - AI-powered optimal timing

Future<List<DateTime>> _calculateOptimalTimes(String userId) async {
  // Get user's study session history (last 30 days)
  final sessionsSnapshot = await _firestore
      .collection('study_sessions')
      .where('userId', isEqualTo: userId)
      .where('startedAt', isGreaterThan: thirtyDaysAgo)
      .get();
  
  // Analyze patterns
  final hourFrequency = <int, int>{};  // Count sessions per hour
  final dayOfWeekFrequency = <int, int>{};  // Count sessions per day
  
  for (var doc in sessionsSnapshot.docs) {
    final startedAt = (data['startedAt'] as Timestamp).toDate();
    hourFrequency[startedAt.hour] = (hourFrequency[startedAt.hour] ?? 0) + 1;
    dayOfWeekFrequency[startedAt.weekday] = (dayOfWeekFrequency[startedAt.weekday] ?? 0) + 1;
  }
  
  // Find top 3 hours with most activity
  final topHours = hourFrequency.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  
  return generateNotificationsForOptimalTimes(topHours);
}
```

## 4.3 Notification Types (50+)

| Category | Types | Deep Link Target |
|----------|-------|------------------|
| Study Reminders | `study_reminder`, `daily_goal`, `streak_reminder` | `/flashcards`, `/timetable` |
| Exams | `exam_reminder`, `exam_ready`, `exam_results` | `/exams/{examId}` |
| Flashcards | `flashcard_due`, `deck_shared`, `deck_imported` | `/flashcards/{deckId}` |
| Social | `battle_invite`, `group_invite`, `friend_request` | `/battles`, `/groups` |
| Achievements | `achievement_unlocked`, `milestone_reached` | `/achievements` |
| Re-engagement | `re_engagement`, `come_back` | `/dashboard` |

## 4.4 Deep Linking Navigation

```dart
// NotificationService._navigateToScreen()

Future<void> _navigateToScreen(String route, Map<String, dynamic> payload) async {
  switch (route) {
    case '/flashcards':
      final deckId = payload['deckId'];
      NavigationService.navigateTo('/flashcards/$deckId');
      break;
    case '/exams':
      final examId = payload['examId'];
      NavigationService.navigateTo('/exams/$examId');
      break;
    // ... 50+ navigation routes
  }
}
```

---

# 🔄 FEATURE 5: SPACED REPETITION (SM-2 Algorithm)

## 5.1 File Inventory (2 core files)

| File | Path | Lines | Purpose |
|------|------|-------|---------|
| SpacedRepetitionService | `lib/services/spaced_repetition_service.dart` | 452 | SM-2 algorithm implementation |
| SpacedRepetition Model | `lib/models/spaced_repetition.dart` | ~150 | Data model |

## 5.2 SM-2 Algorithm Implementation

```dart
// SpacedRepetitionService.calculateSM2()

SM2Result calculateSM2({
  required int quality,      // 0-5 (from CardRating)
  required double easeFactor,
  required int interval,     // days
  required int repetitions,
}) {
  double newEaseFactor = easeFactor;
  int newInterval;
  int newRepetitions;

  if (quality >= 3) {
    // Correct response - progress forward
    if (repetitions == 0) {
      newInterval = 1;        // First correct: 1 day
    } else if (repetitions == 1) {
      newInterval = 6;        // Second correct: 6 days
    } else {
      newInterval = (interval * easeFactor).round();  // Subsequent
    }
    newRepetitions = repetitions + 1;
  } else {
    // Incorrect response - reset to beginning
    newInterval = 1;
    newRepetitions = 0;
  }

  // SM-2 Ease Factor Formula:
  // EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02))
  newEaseFactor = easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
  
  // Clamp ease factor: 1.3 <= EF <= 2.5
  newEaseFactor = newEaseFactor.clamp(1.3, 2.5);
  
  return SM2Result(
    easeFactor: newEaseFactor,
    interval: newInterval,
    repetitions: newRepetitions,
    nextReviewDate: DateTime.now().add(Duration(days: newInterval)),
    isWeakSpot: quality < 3,
  );
}
```

## 5.3 CardRating to Quality Mapping

```dart
// CardRating enum → SM-2 quality score

static int cardRatingToQuality(CardRating rating) {
  switch (rating) {
    case CardRating.again: return 0;  // Complete blackout
    case CardRating.hard:  return 2;  // Correct with difficulty
    case CardRating.good:  return 4;  // Correct with hesitation
    case CardRating.easy:  return 5;  // Perfect response
  }
}
```

## 5.4 Firestore Schema

```
users/{userId}/
  spaced_repetition/{lessonId}/
    - easeFactor: double (1.3-2.5)
    - interval: int (days)
    - repetitions: int
    - quality: int (0-5)
    - lastReview: Timestamp
    - nextReview: Timestamp
    - weakSpot: bool
    - totalReviews: int
    
  flashcards/{flashcardId}/
    - easeFactor: double
    - interval: int
    - repetition: int
    - nextReviewDate: Timestamp
    - lastReviewedAt: Timestamp
    - lastRating: CardRating
    - reviewCount: int
    - totalReviews: int
    - correctReviews: int
    - consecutiveCorrect: int
```

---

# 📝 FEATURE 6: EXAM SYSTEM

## 6.1 File Inventory (33 files)

| File | Path | Purpose |
|------|------|---------|
| ExamProvider | `lib/providers/exam_provider.dart` | State management |
| ExamService | `lib/services/exam_service.dart` | Basic exam CRUD |
| ExamGradingService | `lib/services/exam_grading_service.dart` | Auto-grading, AI grading |
| ExamGenerationService | `lib/services/exam_generation_service.dart` | AI question generation |
| AutoExamSchedulerService | `lib/services/auto_exam_scheduler_service.dart` | AI exam scheduling |
| ExamFeedbackService | `lib/services/exam_feedback_service.dart` | Feedback loop |
| ProctoredExamService | `lib/services/proctored_exam_service.dart` | Proctoring features |
| ExamHistoryService | `lib/services/exam_history_service.dart` | History tracking |

## 6.2 Exam Provider with Event Bus

```dart
// ExamProvider - lib/providers/exam_provider.dart

class ExamProvider extends ChangeNotifier {
  // Event tracking for completion
  final Map<String, _ExamTrackingData> _activeExamData = {};
  
  Future<Result<Map<String, dynamic>>> startExam({
    required String examId,
    String? timetableEventId,
  }) async {
    // Track exam start for duration calculation
    _activeExamData[examId] = _ExamTrackingData(
      userId: _currentUserId,
      examTitle: examTitle,
      startTime: DateTime.now(),
      timetableEventId: timetableEventId,
    );
    
    // Emit event for cross-feature coordination
    ExamStartedEvent(
      userId: _currentUserId,
      examId: examId,
      examTitle: examTitle,
      // ...
    ).emit();
  }
  
  Future<Result<Map<String, dynamic>>> submitExamAnswers({...}) async {
    // Calculate metrics
    final duration = DateTime.now().difference(trackingData.startTime);
    final score = (earnedPoints / totalPoints) * 100;
    
    // Emit completion event - TimetableProvider listens to this!
    ExamCompletedEvent(
      userId: userId,
      examId: examId,
      score: score,
      duration: duration,
      timetableEventId: trackingData.timetableEventId,
      passed: score >= 50,
    ).emit();
  }
}
```

## 6.3 Auto Grading System

```dart
// ExamGradingService - Multi-type grading

Future<Map<String, dynamic>> _gradeQuestion({
  required Map<String, dynamic> question,
  required String studentAnswer,
}) async {
  switch (questionType) {
    case 'multiple_choice':
      return _gradeMultipleChoice(...);  // Exact match
    case 'true_false':
      return _gradeTrueFalse(...);       // Exact match
    case 'fill_in_blank':
      return _gradeFillInBlank(...);     // Similarity + partial credit
    case 'short_answer':
      return await _gradeShortAnswer(...); // Claude AI grading
    case 'essay':
      return await _gradeEssay(...);       // Claude AI grading
    case 'code':
      return await _gradeCode(...);        // Code execution + AI review
    case 'math':
      return await _gradeMath(...);        // Expression evaluation + AI
    case 'matching':
      return _gradeMatching(...);          // Pair matching
  }
}
```

## 6.4 AI Exam Scheduling

```dart
// AutoExamSchedulerService - Claude 4.5 scheduling

Future<List<Exam>> generateExamScheduleForCourse({
  required String courseId,
  required String userId,
}) async {
  // 1. Analyze course structure
  final courseAnalysis = _analyzeCourseStructure(course);
  
  // 2. Use Claude to generate optimal schedule
  final prompt = '''Create an optimal exam schedule for:
  - Total Chapters: ${courseAnalysis['totalChapters']}
  - Estimated Study Hours: ${courseAnalysis['estimatedHours']}
  
  Requirements:
  1. Chapter completion exams
  2. Mid-term exam
  3. Final comprehensive exam
  4. Space exams 7-10 days apart
  ''';
  
  final response = await _claudeService.chat(prompt);
  
  // 3. Create exam documents with isAutoGenerated: true, isEditable: false
  for (final examData in examSchedule) {
    await _createAutoGeneratedExam(userId, courseId, examData);
  }
}
```

---

# 📈 FEATURE 7: CONTENT COVERAGE & ADAPTIVE LEARNING

## 7.1 File Inventory (28 files)

| File | Path | Purpose |
|------|------|---------|
| AdaptiveTimetableService | `lib/services/adaptive_timetable_service.dart` | Performance-based adaptation |
| AdaptiveLearningService | `lib/services/adaptive_learning_service.dart` | Learning path optimization |
| LessonProgressService | `lib/services/lesson_progress_service.dart` | Progress tracking |
| LearningStatisticsService | `lib/services/learning_statistics_service.dart` | Analytics |
| PerformanceWidgets | `lib/widgets/performance/*` | UI components |

## 7.2 Progress Dashboard Model

```dart
// LessonProgressService - ProgressDashboard

class ProgressDashboard {
  // Basic progress
  final int totalLessons;
  final int completedLessons;
  final double progressPercentage;
  
  // Schedule adherence
  final bool onSchedule;
  final int lessonsAhead;
  final int lessonsBehind;
  
  // Performance metrics
  final double avgComprehension;          // 0.0 to 5.0
  final double avgFlashcardAccuracy;      // 0.0 to 1.0
  final int totalFlashcardsCompleted;
  
  // Time metrics
  final int totalStudyTimeMinutes;
  final int studyStreak;                  // Consecutive days
  final DateTime? lastStudyDate;
  
  // Weak topics
  final List<WeakTopic> weakTopics;       // Top 5 with suggestions
  
  // Predictions
  final DateTime? estimatedCompletionDate;
  final String recommendedFocus;
}
```

## 7.3 Weak Topic Detection

```dart
// LessonProgressService - WeakTopic with actionable suggestions

class WeakTopic {
  final String lessonId;
  final String topic;
  final double comprehensionScore;    // 0.0 to 5.0
  final double flashcardAccuracy;     // 0.0 to 1.0
  final List<String> suggestions;     // AI-generated recommendations
}

// Detection threshold:
// - comprehensionScore < 3.0 OR
// - flashcardAccuracy < 0.70
```

## 7.4 Auto-Review Scheduling

```dart
// LessonProgressService.completeLesson()

Future<LessonCompletionResult> completeLesson({...}) async {
  // Get flashcard performance
  final flashcardStats = await _calculateComprehensionFromFlashcards(userId, lessonId);
  
  // Check if review needed
  final reviewScheduled = flashcardStats['accuracy'] < 0.70;
  
  if (reviewScheduled) {
    // TimetableStudyService auto-schedules review lesson
    await _timetableStudyService.scheduleReviewLesson(lessonId);
  }
  
  return LessonCompletionResult(
    reviewScheduled: reviewScheduled,
    reviewReason: 'Low flashcard accuracy: ${accuracy}%',
  );
}
```

---

# 🎴 FEATURE 8: FLASHCARDS

## 8.1 File Inventory (42 files)

| Category | Files | Purpose |
|----------|-------|---------|
| Providers | `flashcards_provider.dart`, `study_provider.dart` | State management |
| Services | `flashcard_queue_service.dart`, `flashcard_recycling_service.dart`, etc. | Business logic |
| Models | `flashcard.dart`, `flashcard_deck.dart`, etc. | Data models |
| Screens | `flashcard_screen.dart`, `flashcard_deck_screen.dart`, etc. | UI |
| Widgets | `flashcard_widget.dart`, `flashcard_progress_widget.dart`, etc. | Components |

## 8.2 Flashcard Queue Service - Priority System

```dart
// FlashcardQueueService - Priority-based queue generation

Future<DailyQueueSession> generateTodaysQueue(String userId) async {
  // PRIORITY 1 (100): Yesterday's incomplete flashcards
  final yesterdayIncomplete = await _getIncompleteFlashcardsFromYesterday(userId, courseId);
  
  // PRIORITY 2 (80): Due review cards (spaced repetition maintenance)
  final dueCards = await _getDueCardsForCourse(userId, courseId);
  
  // PRIORITY 3 (50): Today's lesson flashcards (aligned with timetable)
  final lessonFlashcards = await _getFlashcardsForLesson(userId, lessonId);
  
  // Sort by priority and create queue
  allFlashcards.sort((a, b) => b['priority'].compareTo(a['priority']));
  
  // First card unlocked, rest locked
  return createQueueWithUnlockProgression(allFlashcards);
}
```

## 8.3 Queue Item Model

```dart
// FlashcardQueueItem - Individual queue entry

class FlashcardQueueItem {
  final String id;
  final String flashcardId;
  final int position;                    // Position in queue (0-indexed)
  final FlashcardLockStatus lockStatus;  // locked, unlocked, answered, skipped
  final int priority;                    // 100=yesterday, 80=due, 50=new
  
  // Timetable integration
  final String? lessonId;
  final String? courseId;
  final DateTime? lessonDate;
  final String? topicTitle;
}

enum FlashcardLockStatus {
  locked,    // Cannot access yet
  unlocked,  // Can access and answer
  answered,  // Already answered correctly
  skipped,   // User skipped
}
```

## 8.4 Flashcard Model - SM-2 Fields

```dart
// Flashcard model - lib/models/flashcard.dart

class Flashcard {
  // Core content
  final String id;
  final String question;
  final String answer;
  final String? explanation;
  
  // SM-2 Algorithm fields
  final double easeFactor;           // 1.3-2.5
  final int interval;                // Days until next review
  final int repetition;              // Consecutive correct answers
  final DateTime? nextReviewDate;
  final DateTime? lastReviewedAt;
  final CardRating? lastRating;
  
  // Statistics
  final int reviewCount;
  final int totalReviews;
  final int correctReviews;
  final int consecutiveCorrect;
  
  // Computed properties
  double get mastery => 
    (repetition * 0.4) + (easeFactor / 2.5 * 0.3) + (accuracy * 0.3);
  
  bool get isWeakSpot => easeFactor < 1.8 || consecutiveCorrect == 0;
  
  bool get isDueForReview => 
    nextReviewDate != null && nextReviewDate!.isBefore(DateTime.now());
}
```

---

# 🔗 CROSS-FEATURE CONNECTION MATRIX

## Event Bus Integration Map

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         AppEventBus (Singleton)                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  StudySessionCompletedEvent ─────┬───→ TimetableProvider                   │
│                                  └───→ GamificationService                  │
│                                                                             │
│  FlashcardReviewedEvent ─────────┬───→ SpacedRepetitionService             │
│                                  ├───→ AdaptiveTimetableService            │
│                                  └───→ AnalyticsService                    │
│                                                                             │
│  ExamStartedEvent ───────────────┬───→ TimetableProvider                   │
│                                  └───→ ProctoredExamService                │
│                                                                             │
│  ExamCompletedEvent ─────────────┬───→ TimetableProvider.markComplete()    │
│                                  ├───→ ReviewProvider.extractFailed()       │
│                                  ├───→ AdaptiveTimetableService.adapt()     │
│                                  └───→ GamificationService.award()          │
│                                                                             │
│  DeckImportedEvent ──────────────────→ TimetableProvider.suggestSession()   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Data Flow Connections

| Source Feature | Target Feature | Data Transferred | Trigger |
|----------------|----------------|------------------|---------|
| Document Upload | Course | Extracted text, topics | Pipeline Stage 1 |
| Course | Timetable | Course structure, lessons | Pipeline Stage 3 |
| Course | Flashcards | Lesson content | Pipeline Stage 4 |
| Timetable | Queue | Today's lessons | Daily queue generation |
| Flashcards | SM-2 | Rating, performance | Card review |
| Flashcards | Timetable | Accuracy data | StudySessionCompletedEvent |
| Exam | Review | incorrectAnswers | Exam submission |
| Exam | Timetable | Completion status | ExamCompletedEvent |
| SM-2 | Queue | Due cards | Priority 80 |
| Progress | Timetable | Weak topics | Auto-review scheduling |

---

# 🚨 CRITICAL ISSUES & WEAKNESSES

## 1. 🔴 Single Points of Failure

| Issue | Location | Impact | Severity |
|-------|----------|--------|----------|
| AI Service Dependency | All AI services | System unusable if Claude/ChatGPT down | Critical |
| No Offline Processing | DocumentProcessingService | Can't process documents offline | Critical |
| Firebase Required | All services | No local-first capability | High |

## 2. 🔴 Silent Error Handling

```dart
// Found 15+ instances of silent error swallowing:

} catch (_) {}  // Lost error context

// Examples:
// - TimetableProvider._parseDateTime()
// - FlashcardsProvider.getStatistics()
// - DocumentProcessingService._extractTextFromPDF()
```

## 3. 🟠 Tight Coupling

```dart
// Services instantiate each other directly instead of DI

class ExamGradingService {
  final StudySessionService _sessionService = StudySessionService();  // ❌ Direct instantiation
}

// Should be:
class ExamGradingService {
  final StudySessionService _sessionService;  // ✅ Injected
  ExamGradingService({required StudySessionService sessionService});
}
```

## 4. 🟠 Missing Document-to-Feature Traceability

```
Document uploaded → Course created → Flashcards generated
                                           ↓
                         Flashcard review → ??? (Lost origin trace)
                         
Issue: Can't trace back to see which document a flashcard came from
```

## 5. 🟠 Queue Not Updated on New Upload

```dart
// FlashcardQueueService only generates queue once per day
// If user uploads new document mid-day:
// - New flashcards created
// - Queue NOT updated
// - User doesn't see new content until tomorrow
```

## 6. 🟡 Hardcoded Constants

```dart
// Should be configurable per user/course:
static const int _flashcardAdaptationThreshold = 3;  // Why 3?
static const int _adaptationThreshold = 5;           // Why 5?
// Hardcoded 5 cards per lesson in pipeline
```

---

# 📋 CRITICAL CODE PATHS

## Path 1: Document → Study Ready (Full Pipeline)

```
1. DocumentProcessingService.processDocument()           [Lines 30-75]
   └→ _extractTextFromDocument()                         [Lines 100-120]
   
2. DocumentToStudyPipelineService.processDocumentToFullStudyMaterials()
   └→ Stage 1: AI summarization (ChatGPT)               [Lines 50-80]
   └→ Stage 2: Course creation                          [Lines 82-120]
   └→ Stage 3: AITimetableService.generateTimetableFromExams() [Lines 50-130]
   └→ Stage 4: _generateFlashcardsForLesson() (x lessons) [Lines 200-250]
   └→ Stage 5: FlashcardQueueService.generateTodaysQueue() [Lines 300-450]
```

## Path 2: Flashcard Review → Timetable Adaptation

```
1. User reviews flashcard
2. FlashcardsProvider.updateFlashcardAfterReview()      [Lines 200-250]
   └→ SpacedRepetitionService.calculateSM2()            [Lines 80-120]
   
3. StudyProvider emits StudySessionCompletedEvent
4. TimetableProvider._handleStudySessionCompleted()      [Lines 150-200]
   └→ trackEventCompletion()                            [Lines 470-520]
   └→ onFlashcardReviewCompleted()                      [Lines 950-980]
   
5. If threshold reached:
   └→ triggerAIAdaptation()                             [Lines 850-920]
   └→ AITimetableService.adaptTimetableBasedOnPerformance()
```

## Path 3: Exam Completion → Review Queue

```
1. ExamProvider.submitExamAnswers()                      [Lines 130-200]
   └→ ExamCompletedEvent.emit()
   
2. ExamGradingService.submitAndGradeExam()              [Lines 45-150]
   └→ _identifyFailedSections()                         [Lines 300-350]
   └→ _feedbackService.processExamFeedback()            [Lines 160-170]
   
3. ReviewProvider.loadFailedQuestions()                  [Lines 30-55]
   └→ _getFailedQuestionsFromExamResults()              [Lines 60-110]
```

---

# 🏗️ ARCHITECTURE DIAGRAM

```
┌─────────────────────────────────────────────────────────────────────────┐
│                              UI LAYER                                   │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐     │
│  │Timetable │ │ Review   │ │ Exams    │ │Flashcards│ │Documents │     │
│  │ Screen   │ │ Screen   │ │ Screen   │ │ Screen   │ │ Screen   │     │
│  └────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘     │
├───────┼────────────┼────────────┼────────────┼────────────┼───────────┤
│       │            │            │            │            │           │
│       ▼            ▼            ▼            ▼            ▼           │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐     │
│  │Timetable │ │ Review   │ │  Exam    │ │Flashcard │ │ Document │     │
│  │ Provider │ │ Provider │ │ Provider │ │ Provider │ │ Provider │     │
│  └────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘ └────┬─────┘     │
│       │            │            │            │            │           │
│       └────────────┴────────────┼────────────┴────────────┘           │
│                                 │                                     │
│                                 ▼                                     │
│                    ┌───────────────────────┐                          │
│                    │  IntegrationService   │  (Central Orchestrator)  │
│                    └───────────┬───────────┘                          │
│                                │                                      │
├────────────────────────────────┼──────────────────────────────────────┤
│                                ▼                                      │
│  ┌──────────────────────────────────────────────────────────────┐    │
│  │                     AppEventBus (Singleton)                   │    │
│  │  StudySessionCompletedEvent | ExamCompletedEvent | etc.       │    │
│  └──────────────────────────────────────────────────────────────┘    │
│                                │                                      │
├────────────────────────────────┼──────────────────────────────────────┤
│                                ▼                                      │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │                      SERVICE LAYER                              │  │
│  │                                                                 │  │
│  │  ┌───────────────┐ ┌───────────────┐ ┌───────────────┐         │  │
│  │  │ AITimetable   │ │  ExamGrading  │ │ FlashcardQueue│         │  │
│  │  │ Service       │ │  Service      │ │ Service       │         │  │
│  │  └───────┬───────┘ └───────┬───────┘ └───────┬───────┘         │  │
│  │          │                 │                 │                  │  │
│  │  ┌───────────────┐ ┌───────────────┐ ┌───────────────┐         │  │
│  │  │ SpacedRep     │ │  Document     │ │  Notification │         │  │
│  │  │ Service       │ │  Processing   │ │  Service      │         │  │
│  │  └───────┬───────┘ └───────┬───────┘ └───────┬───────┘         │  │
│  │          │                 │                 │                  │  │
│  └──────────┼─────────────────┼─────────────────┼─────────────────┘  │
│             │                 │                 │                    │
├─────────────┼─────────────────┼─────────────────┼────────────────────┤
│             ▼                 ▼                 ▼                    │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │                      AI SERVICES                                │  │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │  │
│  │  │ ClaudeService│  │ChatGPTService│  │ GeminiService│          │  │
│  │  │ (Timetable,  │  │ (Document    │  │ (Image/Video │          │  │
│  │  │  Flashcards) │  │  Analysis)   │  │  Generation) │          │  │
│  │  └──────────────┘  └──────────────┘  └──────────────┘          │  │
│  └────────────────────────────────────────────────────────────────┘  │
│                                                                      │
├──────────────────────────────────────────────────────────────────────┤
│                        DATA LAYER (Firestore)                        │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐    │
│  │  timetables │ │    exams    │ │  flashcards │ │  documents  │    │
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘    │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐    │
│  │   courses   │ │   users     │ │spaced_rep   │ │ notifications│   │
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘    │
└──────────────────────────────────────────────────────────────────────┘
```

---

# 📊 SUMMARY STATISTICS

| Metric | Count |
|--------|-------|
| Total Dart Files | 1,026 |
| Service Files | 200+ |
| Provider Files | 36 |
| Model Files | 100+ |
| Screen Directories | 50+ |
| Event Types | 10+ |
| Notification Types | 50+ |
| AI Services Used | 3 (Claude, ChatGPT, Gemini) |
| Firestore Collections | 20+ |

| Feature | Files | Complexity |
|---------|-------|------------|
| Timetable | 8 | High |
| Review | 17 | Medium |
| Document Processing | 32 | High |
| Notifications | 24 | Medium |
| Spaced Repetition | 2 | Medium |
| Exam System | 33 | High |
| Adaptive Learning | 28 | High |
| Flashcards | 42 | High |

---

*Generated: Feature Analysis Complete*
*Analysis covers all 8 core features with file inventories, code paths, data flows, and interconnections*

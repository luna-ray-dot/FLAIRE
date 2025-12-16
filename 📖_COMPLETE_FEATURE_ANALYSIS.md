# 🎓 FLAIRE: Complete Feature Analysis & Architecture Guide

> **Document Version:** 1.0  
> **Generated:** December 11, 2025  
> **Codebase Size:** 200+ services, 100+ models, 36 providers  
> **Lines of Code:** 54,801+ (models alone)

---

## 📑 Table of Contents

1. [System Overview](#1-system-overview)
2. [Timetable System](#2-timetable-system)
3. [Review System](#3-review-system)
4. [AI PDF Analysis & Notes Creation](#4-ai-pdf-analysis--notes-creation)
5. [Notification System](#5-notification-system)
6. [Spaced Repetition Algorithm](#6-spaced-repetition-algorithm)
7. [Exam System with Proctoring](#7-exam-system-with-proctoring)
8. [Content Coverage & Auto Timetable Adjustment](#8-content-coverage--auto-timetable-adjustment)
9. [Flashcards System](#9-flashcards-system)
10. [Feature Interconnections](#10-feature-interconnections)
11. [Firebase Schema](#11-firebase-schema)
12. [User Journeys](#12-user-journeys)

---

## 1. System Overview

### 1.1 Architecture Pattern

```
┌─────────────────────────────────────────────────────────────────────┐
│                           UI LAYER                                   │
│  lib/screens/  →  Flutter Widgets (Material Design 3)               │
└────────────────────────────┬────────────────────────────────────────┘
                             │
┌────────────────────────────▼────────────────────────────────────────┐
│                        STATE LAYER                                   │
│  lib/providers/  →  ChangeNotifier + Provider Pattern               │
│  lib/core/events/  →  AppEventBus (Cross-Feature Communication)     │
└────────────────────────────┬────────────────────────────────────────┘
                             │
┌────────────────────────────▼────────────────────────────────────────┐
│                       SERVICE LAYER                                  │
│  lib/services/  →  200+ Business Logic Services                     │
│  IntegrationService  →  Central Orchestration                       │
└────────────────────────────┬────────────────────────────────────────┘
                             │
┌────────────────────────────▼────────────────────────────────────────┐
│                        DATA LAYER                                    │
│  Firebase Firestore  →  Primary Database                            │
│  Firebase Storage  →  File Storage (PDFs, Images)                   │
│  SharedPreferences  →  Offline Caching                              │
└─────────────────────────────────────────────────────────────────────┘
```

### 1.2 Event-Driven Architecture

The app uses `AppEventBus` for cross-feature communication:

```dart
// lib/core/events/app_event_bus.dart
class AppEventBus {
  static final AppEventBus _instance = AppEventBus._internal();
  final StreamController<AppEvent> _controller = StreamController<AppEvent>.broadcast();
  
  void emit(AppEvent event) {
    _controller.add(event);
  }
  
  Stream<T> on<T extends AppEvent>() {
    return _controller.stream.where((event) => event is T).cast<T>();
  }
}
```

**Key Events:**
- `StudySessionCompletedEvent` - Triggers timetable adaptation, XP awards
- `ExamCompletedEvent` - Triggers review generation, adaptive scheduling
- `FlashcardReviewedEvent` - Updates spaced repetition data
- `DeckImportedEvent` - Adds new content to timetable

---

## 2. Timetable System

### 2.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Provider | `lib/providers/timetable_provider.dart` | 1,075 | Central state management |
| Service | `lib/services/adaptive_timetable_service.dart` | 562 | Performance-based adaptation |
| Service | `lib/services/ai_timetable_service.dart` | ~400 | AI-powered schedule generation |
| Service | `lib/services/smart_timetable_generator_service.dart` | ~500 | Smart scheduling algorithms |
| Service | `lib/services/timetable_study_service.dart` | ~300 | Study session integration |
| Screen | `lib/screens/timetable/timetable_screen.dart` | ~400 | Main timetable UI |
| Screen | `lib/screens/timetable/timetable_detail_screen.dart` | ~300 | Event details |
| Screen | `lib/screens/timetable/timetable_settings_screen.dart` | ~200 | Preferences |
| Model | `lib/models/timetable_event.dart` | ~150 | Event data model |

### 2.2 How It Works

**Generation Flow:**
```
User Preferences → ClaudeService.generateTimetable() → AI Analysis → TimetableEvents
                                                                          ↓
                                          Firestore: timetables/{userId}/ai_generated/{id}
```

**TimetableProvider Key Methods:**

```dart
// lib/providers/timetable_provider.dart

class TimetableProvider extends ChangeNotifier {
  // Initialize with event bus subscriptions
  void _initEventBusSubscriptions() {
    AppEventBus.instance.on<StudySessionCompletedEvent>().listen(_onStudySessionCompleted);
    AppEventBus.instance.on<ExamCompletedEvent>().listen(_onExamCompleted);
    AppEventBus.instance.on<DeckImportedEvent>().listen(_onDeckImported);
  }
  
  // Load timetable from Firestore
  Future<void> loadTimetable() async {
    final timetable = await _integrationService.getTimetable(_userId);
    _events = timetable.events;
    notifyListeners();
  }
  
  // Generate AI-powered timetable
  Future<void> generateTimetable(TimetablePreferences preferences) async {
    final result = await _claudeService.generateTimetable(
      preferences: preferences,
      existingContent: _existingCourses,
    );
    // Parse and save to Firestore
  }
  
  // Track event completion for adaptive scheduling
  Future<void> trackEventCompletion(String eventId, bool completed, double? performance) async {
    await _firestore.collection('timetable_completions').add({
      'eventId': eventId,
      'completed': completed,
      'performance': performance,
      'completedAt': FieldValue.serverTimestamp(),
    });
    
    // Trigger adaptation if performance is low
    if (performance != null && performance < 0.7) {
      await _adaptSchedule();
    }
  }
  
  // Analyze completion patterns for optimization
  Map<String, double> _analyzeCompletionPatterns() {
    // Calculate hourly success rates
    // Calculate daily success rates
    // Calculate subject performance
  }
}
```

### 2.3 Firebase Schema

```
timetables/
├── {userId}/
│   ├── ai_generated/
│   │   └── {timetableId}/
│   │       ├── title: string
│   │       ├── description: string
│   │       ├── createdAt: timestamp
│   │       ├── lessons/
│   │       │   └── {lessonId}/
│   │       │       ├── title: string
│   │       │       ├── topic: string
│   │       │       ├── subject: string
│   │       │       ├── startTime: timestamp
│   │       │       ├── endTime: timestamp
│   │       │       ├── duration: number (minutes)
│   │       │       └── status: string
│   │       └── flashcards/
│   │           └── {flashcardId}/ (linked cards)
│   └── custom/
│       └── {eventId}/
│           ├── title: string
│           ├── isRecurring: boolean
│           └── recurrenceRule: string

timetable_completions/
└── {userId}/
    └── completions/
        └── {completionId}/
            ├── eventId: string
            ├── completed: boolean
            ├── performance: number
            ├── completedAt: timestamp
            └── duration: number

timetable_adaptations/
└── {userId}/
    └── {adaptationId}/
        ├── originalSchedule: map
        ├── adaptedSchedule: map
        ├── reason: string
        └── appliedAt: timestamp
```

---

## 3. Review System

### 3.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Provider | `lib/providers/review_provider.dart` | 230 | Review state management |
| Service | `lib/services/integration_service.dart` | 2,763 | Review session orchestration |
| Model | `lib/models/failed_question.dart` | ~200 | Failed question data |
| Screen | `lib/screens/review/review_screen.dart` | ~300 | Review dashboard |
| Screen | `lib/screens/review/review_session_screen.dart` | ~400 | Active review session |
| Screen | `lib/screens/review/review_results_screen.dart` | ~200 | Session results |

### 3.2 How It Works

**Failed Question Extraction:**
```dart
// lib/providers/review_provider.dart

Future<List<FailedQuestion>> _getFailedQuestionsFromExamResults() async {
  final examResults = await _integrationService.getExamResults(userId: userId);
  
  for (final exam in examResults) {
    final incorrectAnswers = exam['incorrectAnswers'] as List<dynamic>;
    for (final answer in incorrectAnswers) {
      failedQuestions.add(FailedQuestion(
        questionId: answer['questionId'],
        question: answer['question'],
        correctAnswer: answer['correctAnswer'],
        userAnswer: answer['userAnswer'],
        topic: answer['topic'],
        difficulty: answer['difficulty'],
        explanation: answer['explanation'],
        status: 'pending',
        priority: calculatePriority(answer), // Higher for repeatedly failed
      ));
    }
  }
  return failedQuestions;
}
```

**Review Session Flow:**
```
Failed Questions → Priority Sorting → Review Queue → User Answers → AI Analysis
                                                                        ↓
                                            Update Status: pending → mastered/retry
```

### 3.3 Firebase Schema

```
failed_questions/
└── {userId}/
    └── {questionId}/
        ├── questionId: string
        ├── question: string
        ├── correctAnswer: string
        ├── userAnswer: string
        ├── topic: string
        ├── difficulty: string (easy/medium/hard)
        ├── explanation: string
        ├── examId: string
        ├── subject: string
        ├── attemptCount: number
        ├── firstFailedAt: timestamp
        ├── lastAttemptedAt: timestamp
        ├── status: string (pending/mastered/retry)
        ├── priority: number (1-10)
        ├── urgency: string
        ├── importance: string
        ├── estimatedTimeToMaster: number (minutes)
        └── relatedConcepts: array<string>

review_sessions/
└── {sessionId}/
    ├── userId: string
    ├── questionIds: array<string>
    ├── startedAt: timestamp
    ├── completedAt: timestamp
    ├── answers: array<map>
    └── performance: map
```

---

## 4. AI PDF Analysis & Notes Creation

### 4.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Service | `lib/services/document_processing_service.dart` | 1,139 | Document extraction & AI analysis |
| Service | `lib/services/pdf_processing_service.dart` | ~400 | PDF text extraction |
| Service | `lib/services/chatgpt_service_v2.dart` | ~600 | AI analysis with GPT-4 |
| Service | `lib/services/document_summary_cache_service.dart` | ~200 | Cost optimization caching |
| Provider | `lib/providers/documents_provider.dart` | ~400 | Document state management |
| Screen | `lib/screens/documents/documents_screen.dart` | ~300 | Document library |
| Screen | `lib/screens/documents/document_detail_screen.dart` | ~400 | Document viewer |

### 4.2 How It Works

**Document Processing Pipeline:**
```
Upload → Storage → Text Extraction → AI Analysis → Flashcard Generation → Notes
                        ↓
              PDF: Multi-strategy pattern matching
              DOCX: XML parsing from ZIP structure
              Image: Google ML Kit TextRecognizer (OCR)
```

**Text Extraction Methods:**

```dart
// lib/services/document_processing_service.dart

Future<String> _extractTextFromPDF(File file) async {
  // Strategy 1: Native PDF text extraction
  // Strategy 2: OCR fallback for scanned documents
  // Strategy 3: Page-by-page extraction for large files
}

Future<String> _extractTextFromDOCX(File file) async {
  // DOCX is a ZIP containing XML
  // Extract document.xml
  // Parse XML to get text content
}

Future<String> _extractTextFromImage(File file) async {
  final inputImage = InputImage.fromFile(file);
  final textRecognizer = TextRecognizer();
  final recognizedText = await textRecognizer.processImage(inputImage);
  return recognizedText.text;
}
```

**AI Analysis with Cost Optimization:**

```dart
Future<Map<String, dynamic>> _processDocumentContentOptimized(String text) async {
  // Check cache first (70-80% cost reduction)
  final cacheKey = _generateCacheKey(text);
  final cached = await _cacheService.get(cacheKey);
  if (cached != null) return cached;
  
  // Use GPT-4o-mini for cost efficiency
  final analysis = await _chatGPTServiceV2.analyzeDocumentOptimized(
    extractedText: text,
    includeFlashcards: true,
    includeNotes: true,
    includeSummary: true,
  );
  
  // Cache result
  await _cacheService.set(cacheKey, analysis);
  return analysis;
}
```

### 4.3 Firebase Schema

```
documents/
└── {documentId}/
    ├── userId: string
    ├── fileName: string
    ├── fileType: string (pdf/docx/txt/image)
    ├── fileSize: number
    ├── storageUrl: string
    ├── processingStatus: string (pending/processing/completed/failed)
    ├── extractedText: string (truncated preview)
    ├── fullTextRef: string (Storage reference for large texts)
    ├── aiAnalysis/
    │   ├── summary: string
    │   ├── keyTopics: array<string>
    │   ├── difficulty: string
    │   ├── estimatedStudyTime: number
    │   └── generatedFlashcards: array<map>
    ├── extractedTopics: array<string>
    ├── createdAt: timestamp
    └── updatedAt: timestamp

document_summary_cache/
└── {cacheKey}/
    ├── summary: string
    ├── analysis: map
    ├── createdAt: timestamp
    └── expiresAt: timestamp
```

---

## 5. Notification System

### 5.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Service | `lib/services/notifications/notification_service.dart` | 1,335 | Core notification management |
| Service | `lib/services/notifications/fcm_service.dart` | ~300 | Firebase Cloud Messaging |
| Provider | `lib/providers/notification_provider.dart` | ~200 | Notification state |
| Screen | `lib/screens/notifications/notifications_screen.dart` | ~300 | Notification center |
| Model | `lib/models/notification_preferences.dart` | ~150 | User preferences |

### 5.2 How It Works

**Notification Types (50+):**
```dart
enum NotificationType {
  // Messaging
  groupMessage, directMessage, groupMention, directMention,
  
  // Study
  studySessionReminder, studySessionStarting, flashcardDue, examReminder, quizAvailable,
  
  // Social
  friendRequest, friendRequestAccepted, achievementUnlocked, badgeEarned, levelUp,
  
  // Marketplace
  itemPublished, itemPurchased, itemUnlocked, itemComment, itemRating,
  
  // Battles & Tournaments
  battleInvite, battleStarted, battleEnded, battleWon, tournamentWon,
  
  // Gamification
  xpEarned, xpMilestone, streakAchieved, streakAtRisk, dailyRewardAvailable,
  
  // System
  systemUpdate, maintenanceScheduled, securityAlert,
  // ... 50+ total types
}
```

**Notification Channels:**
```dart
static const Map<String, String> _channels = {
  'messages': 'Messages',
  'study': 'Study Reminders',
  'social': 'Social',
  'battles': 'Battles & Tournaments',
  'gamification': 'Achievements & XP',
  'marketplace': 'Marketplace',
  'system': 'System',
};
```

**Smart Notification Delivery:**

```dart
// lib/services/notifications/notification_service.dart

static Future<void> sendNotification({
  required String title,
  required String body,
  required NotificationType type,
  Map<String, dynamic>? data,
  NotificationPriority priority = NotificationPriority.normal,
}) async {
  // 1. Check if user is in related screen (suppress if so)
  if (await _isUserInRelatedScreen(type, data)) {
    return; // Don't notify - user already sees the content
  }
  
  // 2. Check quiet hours
  if (_preferences?.quietHoursEnabled == true) {
    if (_isInQuietHours()) {
      await _scheduleForLater(title, body, type, data, priority);
      return;
    }
  }
  
  // 3. Apply batching for similar notifications
  if (_shouldBatch(type)) {
    _pendingNotifications.add(PendingNotification(...));
    return;
  }
  
  // 4. Show notification with proper channel
  await _showLocalNotification(title, body, type, data, priority);
  
  // 5. Update badge count
  await _updateBadgeCount();
}
```

**Deep Linking on Tap:**
```dart
void _navigateToScreen(NotificationType type, Map<String, dynamic> data) {
  switch (type) {
    case NotificationType.groupMessage:
      prefs.setString('pending_navigation', 'group_chat');
      prefs.setString('pending_group_id', data['groupId']);
      break;
    case NotificationType.flashcardDue:
      prefs.setString('pending_navigation', 'flashcard_session');
      prefs.setString('pending_subject_id', data['subjectId']);
      break;
    case NotificationType.battleInvite:
      prefs.setString('pending_navigation', 'battle');
      prefs.setString('pending_battle_id', data['battleId']);
      break;
    // ... 50+ navigation cases
  }
}
```

### 5.3 Firebase Schema

```
notifications/
└── {userId}/
    └── {notificationId}/
        ├── type: string (NotificationType)
        ├── title: string
        ├── body: string
        ├── data: map
        ├── priority: string (critical/high/normal/low/silent)
        ├── read: boolean
        ├── dismissed: boolean
        ├── createdAt: timestamp
        └── expiresAt: timestamp

notification_preferences/
└── {userId}/
    ├── enabled: boolean
    ├── quietHoursEnabled: boolean
    ├── quietHoursStart: timestamp
    ├── quietHoursEnd: timestamp
    ├── channels: map<string, boolean>
    ├── soundEnabled: boolean
    ├── vibrationEnabled: boolean
    └── badgeEnabled: boolean
```

---

## 6. Spaced Repetition Algorithm

### 6.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Service | `lib/services/spaced_repetition_service.dart` | 452 | SM-2 algorithm implementation |
| Model | `lib/models/flashcard.dart` | 517 | Flashcard with SRS fields |
| Model | `lib/models/flashcards/spaced_repetition.dart` | ~150 | SRS data model |
| Provider | `lib/providers/flashcards_provider.dart` | 297 | Flashcard state with SRS |

### 6.2 How It Works

**SM-2 Algorithm Implementation:**

```dart
// lib/services/spaced_repetition_service.dart

/// SuperMemo SM-2 Algorithm
/// 
/// Quality ratings:
/// - 0 (again): Complete failure, reset interval
/// - 2 (hard): Correct with significant difficulty  
/// - 4 (good): Correct with some hesitation
/// - 5 (easy): Perfect response
///
/// Ease Factor Formula:
/// EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02))
///
/// Interval Progression:
/// - First correct: 1 day
/// - Second correct: 6 days
/// - Subsequent: interval × easeFactor

static int cardRatingToQuality(CardRating rating) {
  switch (rating) {
    case CardRating.again: return 0;  // Complete failure
    case CardRating.hard: return 2;   // Correct with difficulty
    case CardRating.good: return 4;   // Correct with hesitation
    case CardRating.easy: return 5;   // Perfect response
  }
}

SM2Result calculateSM2({
  required int quality,
  required double easeFactor,
  required int interval,
  required int repetitions,
}) {
  double newEaseFactor = easeFactor;
  int newInterval;
  int newRepetitions;
  
  if (quality >= 3) {
    // Correct response - progress forward
    if (repetitions == 0) {
      newInterval = 1; // First correct: 1 day
    } else if (repetitions == 1) {
      newInterval = 6; // Second correct: 6 days
    } else {
      newInterval = (interval * easeFactor).round();
    }
    newRepetitions = repetitions + 1;
  } else {
    // Incorrect response - reset
    newInterval = 1;
    newRepetitions = 0;
  }
  
  // Update ease factor using SM-2 formula
  newEaseFactor = easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
  
  // Clamp ease factor between 1.3 and 2.5
  newEaseFactor = newEaseFactor.clamp(1.3, 2.5);
  
  return SM2Result(
    easeFactor: newEaseFactor,
    interval: newInterval,
    repetitions: newRepetitions,
    nextReviewDate: DateTime.now().add(Duration(days: newInterval)),
  );
}
```

**Card Due Date Calculation:**
```dart
// lib/models/flashcard.dart

Flashcard updateWithRating(CardRating rating) {
  final int quality = cardRatingToQuality(rating);
  
  // Calculate new SM-2 parameters
  double newEaseFactor = easeFactor;
  int newInterval;
  int newRepetition;
  
  if (quality >= 3) {
    // Correct response
    if (repetition == 0) {
      newInterval = 1;
    } else if (repetition == 1) {
      newInterval = 6;
    } else {
      newInterval = (interval * easeFactor).round();
    }
    newRepetition = repetition + 1;
  } else {
    // Incorrect - reset
    newInterval = 1;
    newRepetition = 0;
  }
  
  // Update ease factor
  newEaseFactor = easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
  newEaseFactor = newEaseFactor.clamp(1.3, 2.5);
  
  return copyWith(
    nextReviewDate: DateTime.now().add(Duration(days: newInterval)),
    easeFactor: newEaseFactor,
    interval: newInterval,
    repetition: newRepetition,
    reviewCount: reviewCount + 1,
    lastRating: rating,
    lastReviewedAt: DateTime.now(),
  );
}
```

**Weak Spot Detection:**
```dart
Future<List<Map<String, dynamic>>> getFlashcardWeakSpots(String userId) async {
  // Cards with easeFactor < 1.8 are struggling
  final query = await _firestore
      .collection('flashcards')
      .where('userId', isEqualTo: userId)
      .where('easeFactor', isLessThan: 1.8)
      .orderBy('easeFactor')
      .limit(50)
      .get();
  
  return query.docs.map((doc) => doc.data()).toList();
}
```

### 6.3 Firebase Schema

```
flashcards/
└── {flashcardId}/
    ├── userId: string
    ├── subjectId: string
    ├── documentId: string
    ├── deckId: string
    ├── front: string
    ├── back: string
    ├── hint: string
    ├── topic: string
    ├── tags: array<string>
    ├── difficulty: number (1-5)
    ├── type: string (basic/concept/mcq/diagram)
    │
    │ # Spaced Repetition Fields
    ├── nextReviewDate: timestamp
    ├── reviewCount: number
    ├── easeFactor: number (1.3-2.5)
    ├── interval: number (days)
    ├── repetition: number
    ├── lastRating: string (again/hard/good/easy)
    ├── lastReviewedAt: timestamp
    │
    │ # Statistics
    ├── totalReviews: number
    ├── correctReviews: number
    ├── consecutiveCorrect: number
    │
    ├── createdAt: timestamp
    └── updatedAt: timestamp

users/{userId}/spaced_repetition/
└── {subjectId}/
    ├── totalCards: number
    ├── masteredCards: number
    ├── learningCards: number
    ├── dueCards: number
    └── averageEaseFactor: number
```

---

## 7. Exam System with Proctoring

### 7.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Service | `lib/services/proctored_exam_service.dart` | 673 | AI proctoring with face detection |
| Service | `lib/services/exam_service.dart` | 190 | Exam CRUD operations |
| Service | `lib/services/auto_exam_scheduler_service.dart` | ~400 | Automatic exam scheduling |
| Provider | `lib/providers/exam_provider.dart` | ~500 | Exam state management |
| Model | `lib/models/exam.dart` | ~400 | Exam data model |
| Screen | `lib/screens/exams/exam_screen.dart` | ~300 | Exam list |
| Screen | `lib/screens/exams/exam_detail_screen.dart` | ~400 | Exam taking interface |
| Screen | `lib/screens/exams/proctored_exam_screen.dart` | ~500 | Proctored exam with camera |

### 7.2 How It Works

**Proctoring with Google ML Kit Face Detection:**

```dart
// lib/services/proctored_exam_service.dart

class ProctoredExamService {
  late FaceDetector _faceDetector;
  Timer? _proctoringTimer;
  
  Future<void> _initializeFaceDetector() async {
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,  // Detect eyes open/closed
        enableTracking: true,        // Track face movement
        enableLandmarks: true,       // Detect facial landmarks
        performanceMode: FaceDetectorMode.fast,
      ),
    );
  }
  
  Future<void> startExam(String examId) async {
    await _initializeFaceDetector();
    
    // Start 1-second polling for face analysis
    _proctoringTimer = Timer.periodic(Duration(seconds: 1), (timer) async {
      await _analyzeProctoringData();
    });
  }
  
  Future<ProctoringStatus> _analyzeProctoringData() async {
    final faces = await _detectFaces();
    
    if (faces.isEmpty) {
      await _recordSuspiciousActivity('noFaceDetected');
      return ProctoringStatus.noFaceDetected;
    }
    
    if (faces.length > 1) {
      await _recordSuspiciousActivity('multipleFaces');
      return ProctoringStatus.multipleFaces;
    }
    
    final face = faces.first;
    
    // Check head position (looking away detection)
    if (face.headEulerAngleY != null && face.headEulerAngleY!.abs() > 30) {
      await _recordSuspiciousActivity('lookingAway');
      return ProctoringStatus.lookingAway;
    }
    
    // Check for unusual vertical movement
    if (face.headEulerAngleX != null && face.headEulerAngleX!.abs() > 20) {
      await _recordSuspiciousActivity('unusualMovement');
      return ProctoringStatus.unusualMovement;
    }
    
    // Check if eyes are closed (possible cheating/phone use)
    if (face.leftEyeOpenProbability != null && 
        face.leftEyeOpenProbability! < 0.3) {
      await _recordSuspiciousActivity('eyesClosed');
      return ProctoringStatus.eyesClosed;
    }
    
    return ProctoringStatus.normal;
  }
  
  Future<Map<String, dynamic>> getProctoringReport(String examId) async {
    final exam = await _getExam(examId);
    final activities = exam.proctoringData['suspiciousActivities'] as List;
    
    // Calculate risk score
    int riskScore = 0;
    
    final multipleFaces = activities.where((a) => a['type'] == 'multipleFaces').length;
    final noFace = activities.where((a) => a['type'] == 'noFaceDetected').length;
    final lookingAway = activities.where((a) => a['type'] == 'lookingAway').length;
    
    riskScore += multipleFaces * 50;  // Highest risk
    riskScore += noFace * 20;
    riskScore += lookingAway * 15;
    
    if (activities.length > 10) riskScore += 30;
    
    return {
      'riskScore': riskScore,
      'riskLevel': riskScore > 100 ? 'high' : riskScore > 50 ? 'medium' : 'low',
      'totalActivities': activities.length,
      'multipleFacesCount': multipleFaces,
      'noFaceCount': noFace,
      'lookingAwayCount': lookingAway,
    };
  }
}
```

**Proctoring Status Types:**
```dart
enum ProctoringStatus {
  normal,           // Everything OK
  noFaceDetected,   // No face in frame
  multipleFaces,    // More than one person
  lookingAway,      // Head turned > 30°
  eyesClosed,       // Eyes closed probability < 0.3
  facePosition,     // Face not centered
  unusualMovement,  // Excessive head movement
  faceOccluded,     // Face partially blocked
  suspiciousPosition, // Device moved unexpectedly
}
```

### 7.3 Firebase Schema

```
exams/
└── {examId}/
    ├── userId: string
    ├── title: string
    ├── subject: string
    ├── topics: array<string>
    ├── totalPoints: number
    ├── timeLimit: number (minutes)
    ├── passingScore: number
    ├── status: string (active/completed/graded)
    │
    │ # Questions
    ├── questions/
    │   └── {questionId}/
    │       ├── type: string (multiple_choice/true_false/short_answer)
    │       ├── question: string
    │       ├── options: array<string>
    │       ├── correctAnswer: string
    │       ├── points: number
    │       ├── difficulty: string
    │       ├── topic: string
    │       └── explanation: string
    │
    │ # Proctoring Data
    ├── proctoringData/
    │   ├── enabled: boolean
    │   ├── startedAt: timestamp
    │   ├── faceDetections: array<map>
    │   ├── suspiciousActivities: array<map>
    │   │   └── {activity}/
    │   │       ├── type: string
    │   │       ├── timestamp: timestamp
    │   │       ├── details: map
    │   │       └── severity: string
    │   └── riskScore: number
    │
    │ # Results
    ├── score: number
    ├── percentage: number
    ├── passed: boolean
    ├── analysis: map
    │
    ├── startTime: timestamp
    ├── endTime: timestamp
    ├── createdAt: timestamp
    └── updatedAt: timestamp
```

---

## 8. Content Coverage & Auto Timetable Adjustment

### 8.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Service | `lib/services/adaptive_timetable_service.dart` | 562 | Performance-based adaptation |
| Service | `lib/services/lesson_progress_service.dart` | ~400 | Lesson completion tracking |
| Service | `lib/services/flashcard_recycling_service.dart` | ~300 | Failed card re-integration |
| Provider | `lib/providers/timetable_provider.dart` | 1,075 | Adaptive scheduling |

### 8.2 How It Works

**Adaptive Timetable Algorithm:**

```dart
// lib/services/adaptive_timetable_service.dart

class AdaptiveTimetableService {
  /// Performance thresholds
  static const double MASTERED_THRESHOLD = 0.85;   // >85% = mastered
  static const double STRUGGLING_THRESHOLD = 0.70; // <70% = struggling
  
  /// Adjustment factors
  static const double MASTERED_REDUCTION = 0.30;   // Reduce time by 30%
  static const double STRUGGLING_ADDITION = 0.50;  // Add 50% more time
  
  Future<TimetableAdaptationResult> adaptTimetable({
    required String userId,
    required String timetableId,
    bool applyChanges = false,
  }) async {
    // 1. Analyze topic performance from flashcard accuracy
    final topicPerformance = await _analyzeTopicPerformance(userId, timetableId);
    
    // 2. Calculate adjustments
    final adjustments = <TimetableAdjustment>[];
    
    for (final topic in topicPerformance) {
      if (topic.accuracy > MASTERED_THRESHOLD) {
        // Mastered - reduce study time
        adjustments.add(TimetableAdjustment(
          topicId: topic.topicId,
          topicName: topic.topicName,
          currentDuration: topic.allocatedMinutes,
          adjustedDuration: (topic.allocatedMinutes * (1 - MASTERED_REDUCTION)).round(),
          reason: 'Mastered (${(topic.accuracy * 100).toStringAsFixed(0)}% accuracy)',
          adjustmentType: AdjustmentType.decrease,
        ));
      } else if (topic.accuracy < STRUGGLING_THRESHOLD) {
        // Struggling - add more time
        adjustments.add(TimetableAdjustment(
          topicId: topic.topicId,
          topicName: topic.topicName,
          currentDuration: topic.allocatedMinutes,
          adjustedDuration: (topic.allocatedMinutes * (1 + STRUGGLING_ADDITION)).round(),
          reason: 'Needs review (${(topic.accuracy * 100).toStringAsFixed(0)}% accuracy)',
          adjustmentType: AdjustmentType.increase,
        ));
      }
    }
    
    // 3. Apply changes if requested
    if (applyChanges && adjustments.isNotEmpty) {
      await _applyAdjustments(userId, timetableId, adjustments);
      await _recordAdaptationHistory(userId, timetableId, adjustments);
    }
    
    return TimetableAdaptationResult(
      totalTopicsAnalyzed: topicPerformance.length,
      adjustmentsMade: adjustments,
      totalTimeReduced: _calculateTimeReduced(adjustments),
      totalTimeAdded: _calculateTimeAdded(adjustments),
      strugglingTopics: adjustments
          .where((a) => a.adjustmentType == AdjustmentType.increase)
          .map((a) => a.topicName)
          .toList(),
    );
  }
  
  Future<List<TopicPerformance>> _analyzeTopicPerformance(
    String userId, 
    String timetableId,
  ) async {
    // Query flashcard accuracy per topic
    final flashcards = await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: userId)
        .get();
    
    final performanceByTopic = <String, TopicPerformance>{};
    
    for (final doc in flashcards.docs) {
      final topic = doc['topic'] as String;
      final totalReviews = doc['totalReviews'] as int;
      final correctReviews = doc['correctReviews'] as int;
      
      if (!performanceByTopic.containsKey(topic)) {
        performanceByTopic[topic] = TopicPerformance(
          topicId: topic,
          topicName: topic,
          totalCards: 0,
          totalReviews: 0,
          correctReviews: 0,
        );
      }
      
      performanceByTopic[topic] = performanceByTopic[topic]!.copyWith(
        totalCards: performanceByTopic[topic]!.totalCards + 1,
        totalReviews: performanceByTopic[topic]!.totalReviews + totalReviews,
        correctReviews: performanceByTopic[topic]!.correctReviews + correctReviews,
      );
    }
    
    return performanceByTopic.values.toList();
  }
}
```

**Integration with Exam Results:**

```dart
// lib/services/integration_service.dart

Future<Result<Map<String, dynamic>>> completeExam({
  required String examId,
  required List<Map<String, dynamic>> studentAnswers,
  String? timetableId,
}) async {
  // ... grade exam ...
  
  // ADAPTIVE LEARNING: Adjust schedule if poor performance
  if (percentage < 70.0 && timetableId != null) {
    Logger.info('📉 Low score detected ($percentage%), adapting timetable...');
    
    final adaptationResult = await adaptiveService.adaptTimetable(
      userId: exam.userId,
      timetableId: timetableId,
      applyChanges: true,
    );
    
    analysis['timetableAdapted'] = true;
    analysis['adaptationDetails'] = {
      'totalTopicsAnalyzed': adaptationResult.totalTopicsAnalyzed,
      'adjustmentsMade': adaptationResult.adjustmentsMade.length,
      'timeReduced': adaptationResult.totalTimeReduced.inMinutes,
      'timeAdded': adaptationResult.totalTimeAdded.inMinutes,
      'strugglingTopics': adaptationResult.strugglingTopics,
    };
  }
  
  return Result.success({'exam': updated, 'analysis': analysis});
}
```

### 8.3 Firebase Schema

```
adaptation_history/
└── {userId}/
    └── {adaptationId}/
        ├── timetableId: string
        ├── adjustments: array<map>
        │   └── {adjustment}/
        │       ├── topicId: string
        │       ├── topicName: string
        │       ├── currentDuration: number
        │       ├── adjustedDuration: number
        │       ├── reason: string
        │       └── adjustmentType: string (increase/decrease)
        ├── totalTimeReduced: number
        ├── totalTimeAdded: number
        ├── strugglingTopics: array<string>
        ├── appliedAt: timestamp
        └── createdAt: timestamp

lesson_progress/
└── {userId}/
    └── {lessonId}/
        ├── timetableId: string
        ├── lessonId: string
        ├── completed: boolean
        ├── completedAt: timestamp
        ├── studyTimeMinutes: number
        ├── comprehensionScore: number (0-5)
        ├── flashcardAccuracy: number (0-1)
        └── notes: string
```

---

## 9. Flashcards System

### 9.1 File Inventory

| Type | File Path | Lines | Purpose |
|------|-----------|-------|---------|
| Service | `lib/services/flashcard_queue_service.dart` | 1,148 | Daily queue management |
| Service | `lib/services/spaced_repetition_service.dart` | 452 | SM-2 algorithm |
| Provider | `lib/providers/flashcards_provider.dart` | 297 | Paginated flashcard state |
| Model | `lib/models/flashcard.dart` | 517 | Flashcard data model |
| Screen | `lib/screens/flashcards/flashcards_screen.dart` | ~300 | Flashcard deck browser |
| Screen | `lib/screens/flashcards/flashcard_session_screen.dart` | ~500 | Study session UI |
| Screen | `lib/screens/flashcards/flashcard_creation_screen.dart` | ~300 | Manual card creation |

### 9.2 How It Works

**Flashcard Queue Generation (Timetable-Aware):**

```dart
// lib/services/flashcard_queue_service.dart

/// Priority ordering:
/// 1. Yesterday's incomplete flashcards (PRIORITY 100) - MUST complete
/// 2. Due review cards (PRIORITY 80) - Spaced repetition maintenance
/// 3. Today's lesson flashcards (PRIORITY 50) - New content

Future<DailyQueueSession> generateTodaysQueue(String userId) async {
  // Get today's lessons from timetable
  final todaysLessons = await _getTodaysLessonsFromFirestore(userId);
  
  final allFlashcards = <Map<String, dynamic>>[];
  
  for (final lesson in todaysLessons) {
    // PRIORITY 1: Yesterday's incomplete (100)
    final yesterdayIncomplete = await _getIncompleteFlashcardsFromYesterday(userId, courseId);
    allFlashcards.addAll(yesterdayIncomplete.map((f) => {...f, 'priority': 100}));
    
    // PRIORITY 2: Due review cards (80)
    final dueCards = await _getDueCardsForCourse(userId, courseId);
    allFlashcards.addAll(dueCards.map((f) => {...f, 'priority': 80}));
    
    // PRIORITY 3: Today's lesson flashcards (50)
    final lessonFlashcards = await _getFlashcardsForLesson(userId, lessonId);
    allFlashcards.addAll(lessonFlashcards.map((f) => {...f, 'priority': 50}));
  }
  
  // Sort by priority (highest first), then difficulty (easier first)
  allFlashcards.sort((a, b) {
    final priorityCompare = (b['priority'] as int).compareTo(a['priority'] as int);
    if (priorityCompare != 0) return priorityCompare;
    return _compareDifficulty(a['difficulty'], b['difficulty']);
  });
  
  // Create queue with unlock progression (first unlocked, rest locked)
  // ...
}
```

**Sequential Unlock Mechanism:**
```dart
/// Submit answer and unlock next card if correct
Future<bool> submitFlashcardAnswer({
  required String queueItemId,
  required String userId,
  required bool isCorrect,
  required Duration timeSpent,
}) async {
  // Update current card status
  await _firestore.collection(_queueCollection).doc(queueItemId).update({
    'lockStatus': FlashcardLockStatus.answered.name,
    'wasCorrect': isCorrect,
    'answeredAt': Timestamp.now(),
  });
  
  // If correct, unlock next card
  if (isCorrect) {
    final queue = await getCurrentQueue(userId);
    final currentIndex = queue.indexWhere((q) => q.id == queueItemId);
    
    if (currentIndex >= 0 && currentIndex < queue.length - 1) {
      final nextItem = queue[currentIndex + 1];
      await _firestore.collection(_queueCollection).doc(nextItem.id).update({
        'lockStatus': FlashcardLockStatus.unlocked.name,
        'unlockedAt': Timestamp.now(),
      });
    }
  }
  
  // Update spaced repetition data
  await _spacedRepetition.updateFlashcardWithRating(
    flashcardId: queueItem.flashcardId,
    rating: isCorrect ? CardRating.good : CardRating.again,
  );
  
  return isCorrect;
}
```

### 9.3 Firebase Schema

```
daily_flashcard_queue/
└── {queueItemId}/
    ├── flashcardId: string
    ├── userId: string
    ├── subjectId: string
    ├── subjectTitle: string
    ├── position: number
    ├── lockStatus: string (locked/unlocked/answered/skipped)
    ├── unlockedAt: timestamp
    ├── answeredAt: timestamp
    ├── wasCorrect: boolean
    ├── attemptCount: number
    ├── flashcardData: map
    ├── queuedAt: timestamp
    ├── lessonId: string
    ├── courseId: string
    ├── topicTitle: string
    └── priority: number (50/80/100)

daily_queue_sessions/
└── {sessionId}/
    ├── userId: string
    ├── date: timestamp
    ├── flashcardIds: array<string>
    ├── totalFlashcards: number
    ├── completedFlashcards: number
    ├── correctAnswers: number
    ├── incorrectAnswers: number
    ├── totalTimeSpentSeconds: number
    ├── isCompleted: boolean
    ├── startedAt: timestamp
    ├── completedAt: timestamp
    ├── courseId: string
    ├── courseName: string
    ├── lessonId: string
    └── performanceByTopic: map<string, number>
```

---

## 10. Feature Interconnections

### 10.1 Event Flow Diagram

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                            AppEventBus                                        │
│                     (Cross-Feature Communication)                             │
└─────────────────────────────────┬────────────────────────────────────────────┘
                                  │
     ┌────────────────────────────┼────────────────────────────┐
     │                            │                            │
     ▼                            ▼                            ▼
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│ FlashcardReviewed│    │ StudySession    │    │  ExamCompleted  │
│     Event       │    │ CompletedEvent  │    │     Event       │
└────────┬────────┘    └────────┬────────┘    └────────┬────────┘
         │                      │                      │
         │                      │                      │
         ▼                      ▼                      ▼
┌─────────────────────────────────────────────────────────────────┐
│                     LISTENING PROVIDERS                          │
│                                                                  │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │ Gamification    │  │   Timetable     │  │    Review       │  │
│  │   Provider      │  │    Provider     │  │   Provider      │  │
│  │                 │  │                 │  │                 │  │
│  │ • Award XP      │  │ • Track         │  │ • Extract       │  │
│  │ • Check badges  │  │   completion    │  │   failed Qs     │  │
│  │ • Update streak │  │ • Adapt         │  │ • Generate      │  │
│  │                 │  │   schedule      │  │   review queue  │  │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘  │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 10.2 Data Flow Between Features

```
DOCUMENT UPLOAD
      │
      ▼
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│ Document        │────▶│   AI Analysis   │────▶│   Flashcard     │
│ Processing      │     │   (ChatGPT)     │     │   Generation    │
└─────────────────┘     └─────────────────┘     └────────┬────────┘
                                                         │
      ┌──────────────────────────────────────────────────┘
      │
      ▼
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   Timetable     │────▶│  Daily Queue    │────▶│  Study Session  │
│   Integration   │     │   Generation    │     │                 │
└─────────────────┘     └─────────────────┘     └────────┬────────┘
                                                         │
      ┌──────────────────────────────────────────────────┘
      │
      ▼
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│ Spaced Rep.     │────▶│ Adaptive        │────▶│  Notification   │
│ Update (SM-2)   │     │ Timetable       │     │  (Reminders)    │
└─────────────────┘     └─────────────────┘     └─────────────────┘
      │
      ▼
┌─────────────────┐     ┌─────────────────┐
│ Weak Spots      │────▶│ Review Queue    │
│ Detection       │     │ Priority        │
└─────────────────┘     └─────────────────┘
```

### 10.3 Integration Points

| Source | Trigger | Target | Action |
|--------|---------|--------|--------|
| Flashcard Session | Answer submitted | SpacedRepetitionService | Update SM-2 parameters |
| Flashcard Session | Session completed | TimetableProvider | Track completion, adapt schedule |
| Flashcard Session | Session completed | GamificationProvider | Award XP, check achievements |
| Exam | Completed | ReviewProvider | Extract failed questions |
| Exam | Low score (<70%) | AdaptiveTimetableService | Add study time for weak topics |
| Exam | Completed | GamificationProvider | Award XP based on score |
| Document | Uploaded | DocumentProcessingService | Extract text, generate flashcards |
| Document | Processed | AITimetableService | Add to study schedule |
| Timetable | Day starts | FlashcardQueueService | Generate today's queue |
| Notification | Time reached | User | Study reminder, due cards alert |

---

## 11. Firebase Schema (Complete)

### 11.1 Collections Overview

```
Firebase Firestore
├── users/
│   └── {userId}/
│       ├── profile data
│       ├── ai_insights/
│       ├── spaced_repetition/
│       └── settings/
│
├── student_profiles/
│   └── {profileId}/
│
├── courses/
│   └── {courseId}/
│
├── documents/
│   └── {documentId}/
│
├── flashcards/
│   └── {flashcardId}/
│
├── flashcard_sessions/
│   └── {sessionId}/
│
├── flashcard_bookmarks/
│   └── {bookmarkId}/
│
├── daily_flashcard_queue/
│   └── {queueItemId}/
│
├── daily_queue_sessions/
│   └── {sessionId}/
│
├── exams/
│   └── {examId}/
│
├── failed_questions/
│   └── {userId}/
│       └── {questionId}/
│
├── review_sessions/
│   └── {sessionId}/
│
├── timetables/
│   └── {userId}/
│       ├── ai_generated/
│       │   └── {timetableId}/
│       │       ├── lessons/
│       │       └── flashcards/
│       └── custom/
│
├── timetable_completions/
│   └── {userId}/
│       └── completions/
│
├── timetable_adaptations/
│   └── {userId}/
│
├── adaptation_history/
│   └── {userId}/
│
├── lesson_progress/
│   └── {userId}/
│
├── notifications/
│   └── {userId}/
│
├── notification_preferences/
│   └── {userId}/
│
└── document_summary_cache/
    └── {cacheKey}/
```

---

## 12. User Journeys

### 12.1 New User Onboarding → First Study Session

```
1. User signs up
      │
      ▼
2. Onboarding quiz (7 questions)
   • Learning style (visual/auditory/reading/kinesthetic)
   • Primary subject
   • Study goal
   • Available time
   • Focus duration
   • Motivation type
   • Study method preference
      │
      ▼
3. AI analyzes answers → Creates StudentProfile
      │
      ▼
4. User uploads first document (PDF/DOCX/Image)
      │
      ▼
5. DocumentProcessingService extracts text
      │
      ▼
6. ChatGPTServiceV2 analyzes content
   • Generates summary
   • Extracts key topics
   • Creates 10-20 flashcards
      │
      ▼
7. AITimetableService adds to schedule
      │
      ▼
8. FlashcardQueueService generates first queue
      │
      ▼
9. User starts study session
   • First card unlocked
   • Answer to unlock next
   • SM-2 tracks progress
      │
      ▼
10. Session complete → Events emitted
    • GamificationProvider: Award XP
    • TimetableProvider: Track completion
    • NotificationService: Schedule next reminder
```

### 12.2 Daily Study Flow

```
1. Morning notification: "15 flashcards due today"
      │
      ▼
2. User opens app → FlashcardQueueService.generateTodaysQueue()
   Priority ordering:
   • Yesterday's incomplete (100)
   • Due reviews (80)
   • Today's lesson cards (50)
      │
      ▼
3. User studies queue
   • Sequential unlock mechanism
   • SM-2 updates after each answer
   • Weak spots flagged (easeFactor < 1.8)
      │
      ▼
4. Session complete
   • XP awarded
   • Streak updated
   • Progress tracked
      │
      ▼
5. If accuracy < 70%:
   AdaptiveTimetableService adjusts schedule
   • Struggling topics: +50% time
   • Mastered topics: -30% time
```

### 12.3 Exam Taking with Proctoring

```
1. Scheduled exam notification
      │
      ▼
2. User starts proctored exam
   • Camera initializes
   • Face detection begins
      │
      ▼
3. During exam (every 1 second):
   ProctoredExamService._analyzeProctoringData()
   • Check face count
   • Check head angle
   • Check eye state
   • Record suspicious activity
      │
      ▼
4. User submits exam
      │
      ▼
5. ChatGPTServiceV2.analyzeExamResults()
   • Grade answers
   • Identify weak areas
   • Generate feedback
      │
      ▼
6. ExamCompletedEvent emitted
      │
      ▼
7. ReviewProvider extracts failed questions
      │
      ▼
8. If score < 70%:
   AdaptiveTimetableService adds study time
      │
      ▼
9. GamificationProvider awards XP
   • Base XP for completion
   • Bonus for high score
   • Achievement checks
      │
      ▼
10. Proctoring report generated
    • Risk score calculated
    • Suspicious activities logged
```

---

## Summary

FLAIRE is a comprehensive learning platform with deeply interconnected features:

- **200+ services** handling business logic
- **36 providers** managing state with ChangeNotifier
- **100+ models** representing data structures
- **AppEventBus** enabling cross-feature communication
- **SM-2 algorithm** powering spaced repetition
- **Google ML Kit** enabling AI proctoring
- **ChatGPT/Claude** providing AI analysis
- **Firebase Firestore** storing all data
- **Adaptive scheduling** optimizing study time

The system creates a feedback loop where:
1. User studies flashcards
2. Performance is tracked (SM-2)
3. Weak areas identified
4. Timetable adapts automatically
5. Review queue prioritizes struggles
6. Learning efficiency improves

This architecture enables intelligent, personalized learning that adapts to each student's unique needs.

---

## 13. Document Upload → All Features Flow

### 13.1 The Unified Pipeline

When a user uploads a document, it triggers a cascade through ALL features:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    📄 DOCUMENT UPLOAD (Entry Point)                          │
│                    DocumentToStudyPipelineService                            │
└─────────────────────────────────────────┬───────────────────────────────────┘
                                          │
                    ┌─────────────────────┼─────────────────────┐
                    │                     │                     │
                    ▼                     ▼                     ▼
┌─────────────────────────┐ ┌─────────────────────────┐ ┌─────────────────────────┐
│ STAGE 1: EXTRACTION     │ │ STAGE 2: AI ANALYSIS    │ │ STAGE 3: COURSE         │
│ (0-20%)                 │ │ (20-40%)                │ │ CREATION (40-60%)       │
│                         │ │                         │ │                         │
│ DocumentUploadService   │ │ ClaudeService /         │ │ AdaptiveLearningService │
│ • PDF extraction        │ │ ChatGPTServiceV2        │ │ • Course structure      │
│ • DOCX parsing          │ │ • Content summarization │ │ • Chapters & units      │
│ • Image OCR (ML Kit)    │ │ • Topic extraction      │ │ • Learning objectives   │
│ • Text cleaning         │ │ • Difficulty assessment │ │ • Prerequisites         │
└───────────┬─────────────┘ └───────────┬─────────────┘ └───────────┬─────────────┘
            │                           │                           │
            └───────────────────────────┴───────────────────────────┘
                                        │
                    ┌───────────────────┼───────────────────┐
                    │                   │                   │
                    ▼                   ▼                   ▼
┌─────────────────────────┐ ┌─────────────────────────┐ ┌─────────────────────────┐
│ STAGE 4: TIMETABLE      │ │ STAGE 5: FLASHCARDS     │ │ STAGE 6: EXAM           │
│ GENERATION              │ │ GENERATION (60-90%)     │ │ CREATION                │
│                         │ │                         │ │                         │
│ AITimetableService      │ │ ClaudeService           │ │ Auto-generated exam     │
│ • Daily lessons         │ │ • 5 cards per lesson    │ │ • From course topics    │
│ • Study schedule        │ │ • Concept-test format   │ │ • Scheduled for exam    │
│ • Time allocation       │ │ • SM-2 initialization   │ │   date                  │
└───────────┬─────────────┘ └───────────┬─────────────┘ └───────────┬─────────────┘
            │                           │                           │
            └───────────────────────────┴───────────────────────────┘
                                        │
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ STAGE 7: QUEUE & NOTIFICATIONS (90-100%)                                     │
│                                                                              │
│ FlashcardQueueService       NotificationService                             │
│ • Generate today's queue    • "Study Plan Ready" notification               │
│ • First card unlocked       • Schedule reminders                            │
│ • Priority ordering         • Badge count update                            │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 13.2 Code Implementation

```dart
// lib/services/document_to_study_pipeline_service.dart

Future<PipelineResult> processDocumentToStudy({
  required String userId,
  required File documentFile,
  required DateTime examDate,
  required String examSubject,
  int studyHoursPerDay = 2,
}) async {
  // STAGE 1: Document Processing (0-20%)
  final processedDoc = await _docUpload.processDocument(documentFile);
  
  // STAGE 2-3: Course Creation (20-40%)
  final course = await _adaptive.analyzeDocumentsAndCreateCourse(
    userId: userId,
    documents: [{ 'content': processedDoc.extractedText }],
    subjectName: examSubject,
  );
  
  // STAGE 4: Exam & Timetable Generation (40-60%)
  final exam = Exam(...); // Auto-generated from course
  await _firestore.collection('exams').doc(exam.id).set(exam.toMap());
  
  final timetable = await _timetable.generateTimetableFromExams(
    userId: userId,
    exams: [exam],
    studyHoursPerDay: studyHoursPerDay,
  );
  
  // STAGE 5: Flashcard Generation (60-90%)
  for (final lesson in timetable['dailyLessons']) {
    await _generateFlashcardsForLesson(userId, lesson, course.id);
  }
  
  // STAGE 6: Queue Generation (90-100%)
  await _queueService.generateTodaysQueue(userId);
  
  // Notify user
  await NotificationService().showLocalNotification(
    title: '📚 Study Plan Ready',
    body: 'Course with ${lessonsCreated} lessons ready.',
  );
  
  return PipelineResult(...);
}
```

### 13.3 Where Document Data Flows

| Destination | What's Used | Purpose |
|-------------|-------------|---------|
| **Course** | Extracted text, topics, structure | Course chapters and units |
| **Timetable** | Course topics, estimated hours | Daily lesson scheduling |
| **Flashcards** | Lesson content | 5 concept-test cards per lesson |
| **Exam** | Course topics | Auto-generated practice exam |
| **Queue** | Flashcard IDs, lesson dates | Daily study queue |
| **Notifications** | Course name, lesson count | Progress updates |
| **Spaced Repetition** | Each flashcard | Initial ease factor (2.5) |
| **Review System** | Failed exam questions | Post-exam review queue |
| **Adaptive Timetable** | Performance data | Schedule adjustments |

---

## 14. System Weaknesses & Gaps

### 14.1 🔴 CRITICAL WEAKNESSES

#### 1. **Single Point of Failure: AI Services**
```
PROBLEM: If Claude/ChatGPT API fails, the entire pipeline stops.

AFFECTED:
- Document analysis
- Flashcard generation
- Timetable generation
- Exam question generation
- Review recommendations

EVIDENCE:
// lib/services/document_to_study_pipeline_service.dart
final course = await _adaptive.analyzeDocumentsAndCreateCourse(...);
// No fallback if AI fails!

SOLUTION NEEDED:
- Implement fallback to rule-based extraction
- Cache previous AI responses
- Queue failed requests for retry
```

#### 2. **No Offline Document Processing**
```
PROBLEM: Documents cannot be processed without internet connection.

AFFECTED:
- Users in low-connectivity areas
- Users with limited data

EVIDENCE:
// Text extraction works offline, but...
final analysis = await _chatGPTService.analyzeDocument(...);
// AI analysis requires internet!

SOLUTION NEEDED:
- Local NLP for basic extraction
- Queue documents for later AI processing
- Sync when connection restored
```

#### 3. **Silent Error Swallowing**
```dart
// Found 15+ instances of:
} catch (_) {}  // Error completely ignored!

// Example from auth_service.dart line 152:
} catch (_) {}

// This means errors are silently lost, making debugging impossible
```

#### 4. **No Transaction Guarantees in Pipeline**
```
PROBLEM: If pipeline fails mid-way, partial data remains orphaned.

EXAMPLE:
Step 1: Course created ✅
Step 2: Timetable created ✅
Step 3: Flashcards fail ❌  → Course & Timetable orphaned!

SOLUTION NEEDED:
- Firestore transactions
- Rollback mechanism
- Cleanup of partial data
```

### 14.2 🟠 MAJOR WEAKNESSES

#### 5. **Tightly Coupled Services**
```
PROBLEM: Services directly instantiate each other instead of dependency injection.

EVIDENCE:
// lib/services/flashcard_queue_service.dart
final SpacedRepetitionService _spacedRepetition = SpacedRepetitionService();

// This makes testing and mocking difficult
```

#### 6. **Inconsistent Error Handling**
```
PROBLEM: Different services handle errors differently.

IntegrationService: Returns Result<T> with error message
FlashcardQueueService: Throws exceptions
DocumentProcessingService: Returns null on failure
NotificationService: Silently fails
```

#### 7. **Missing Document-to-Review Link**
```
PROBLEM: When user fails questions from document-generated flashcards,
there's no direct link back to the original document for context.

FLOW GAP:
Document → Flashcards → Exam → Failed Questions → Review
                                        ↓
                            No link to original document section!

SOLUTION NEEDED:
- Store document reference in flashcard
- Store page number / section reference
- Show original context in review
```

#### 8. **Queue Generation Not Triggered by Document Upload**
```
PROBLEM: After document upload, queue isn't regenerated if user
already has today's queue.

EVIDENCE:
// lib/services/flashcard_queue_service.dart
if (existingSessionQuery.docs.isNotEmpty) {
  return DailyQueueSession.fromFirestore(existingSessionQuery.docs.first);
  // Returns existing queue, ignoring new document!
}

SOLUTION NEEDED:
- Option to merge new flashcards into existing queue
- Or regenerate queue with new content
```

### 14.3 🟡 MINOR WEAKNESSES

#### 9. **No Progress Persistence for Pipeline**
```
PROBLEM: If app crashes during pipeline, user must restart from beginning.

SOLUTION: Store progress checkpoints in Firestore.
```

#### 10. **Flashcard Count Hardcoded**
```dart
// lib/services/document_to_study_pipeline_service.dart line 280
count: 5, // 5 flashcards per lesson - HARDCODED!

// Should be configurable based on:
// - Document complexity
// - User preferences
// - Time until exam
```

#### 11. **No Document Type Optimization**
```
PROBLEM: Same processing for all document types, but:
- Academic papers need citation extraction
- Textbooks need chapter-aware processing
- Slides need visual content handling
```

#### 12. **Missing Cross-Document Topic Linking**
```
PROBLEM: Related topics across documents aren't linked.

User uploads:
- Physics101.pdf → "Newton's Laws" flashcards
- Physics201.pdf → "Advanced Mechanics" flashcards

No link created between related topics!
```

### 14.4 Weakness Summary Table

| # | Severity | Weakness | Impact | Fix Effort |
|---|----------|----------|--------|------------|
| 1 | 🔴 CRITICAL | AI single point of failure | Pipeline unusable offline | High |
| 2 | 🔴 CRITICAL | No offline processing | Users can't work offline | High |
| 3 | 🔴 CRITICAL | Silent error swallowing | Impossible to debug | Medium |
| 4 | 🔴 CRITICAL | No transaction guarantees | Orphaned data | High |
| 5 | 🟠 MAJOR | Tight coupling | Hard to test | Medium |
| 6 | 🟠 MAJOR | Inconsistent error handling | Confusing behavior | Medium |
| 7 | 🟠 MAJOR | Missing doc-to-review link | Lost context in review | Medium |
| 8 | 🟠 MAJOR | Queue not updated on upload | New content ignored | Low |
| 9 | 🟡 MINOR | No progress persistence | Lost work on crash | Medium |
| 10 | 🟡 MINOR | Hardcoded flashcard count | Not adaptive | Low |
| 11 | 🟡 MINOR | No doc type optimization | Suboptimal extraction | High |
| 12 | 🟡 MINOR | No cross-doc topic linking | Missed connections | Medium |

---

## 15. Recommendations

### 15.1 High Priority Fixes

1. **Add Offline Queue for AI Operations**
```dart
class OfflineAIQueue {
  Future<void> queueForProcessing(DocumentTask task) async {
    await _firestore.collection('ai_queue').add(task.toMap());
  }
  
  Future<void> processQueueWhenOnline() async {
    // Process queued items when connection restored
  }
}
```

2. **Add Transaction Wrapper for Pipeline**
```dart
Future<PipelineResult> processWithTransaction({...}) async {
  final batch = _firestore.batch();
  try {
    // All operations in batch
    await batch.commit();
  } catch (e) {
    // Rollback: delete any created documents
    await _cleanupPartialPipeline(createdIds);
    rethrow;
  }
}
```

3. **Replace Silent Catches with Logging**
```dart
// BEFORE:
} catch (_) {}

// AFTER:
} catch (e, stack) {
  Logger.warning('Operation failed', error: e, stackTrace: stack);
}
```

### 15.2 Document Flow Enhancement

```
CURRENT:
Document → Course → Timetable → Flashcards → Queue

RECOMMENDED:
Document → Course → Timetable → Flashcards → Queue
    │                              │            │
    ├──────────────────────────────┼────────────┘
    │                              │
    ▼                              ▼
Document Reference           Spaced Repetition
in Flashcard                 with Doc Context
    │
    ▼
Review System with
Original Document Section
```

This creates a complete feedback loop where users can always trace back to the original source material.

# ⚡ Developer Quick Reference - Intelligent Study System

## 🔍 Quick Find - What's Where

### **Flashcard Intelligence**
📁 **File**: `lib/services/document_to_study_pipeline_service.dart`

```dart
// Performance-adapted flashcard count (lines ~1434-1467)
final userPerformance = await _getUserAveragePerformance(userId, courseId);
// Returns 0.0-1.0 based on recent flashcard success

// Calculate dynamic flashcard count
final flashcardCount = (wordCount / wordsPerCard).round().clamp(minCards, maxCards);

// Subject-specific difficulty distribution (lines ~2115-2168)
final difficultyDistribution = await _calculateDifficultyDistribution(
  userId: userId,
  courseId: courseId,
  lessonSubject: lesson['subject'] ?? '',
);
// Returns {'easy': 0.25, 'medium': 0.50, 'hard': 0.25}

// Apply difficulty to generated cards (lines ~2173-2264)
flashcardsData = _applyDifficultyDistribution(flashcardsData, difficultyDistribution);
```

**Key Methods:**
- `_getUserAveragePerformance(userId, courseId)` → double (0.0-1.0)
- `_calculateDifficultyDistribution(userId, courseId, lessonSubject)` → Map<String, double>
- `_applyDifficultyDistribution(flashcards, distribution)` → List<Map<String, dynamic>>

---

### **Predictive Review Scheduling**
📁 **File**: `lib/services/spaced_repetition_service.dart`

```dart
// Schedule preventive reviews (lines ~1287-1380)
final result = await SpacedRepetitionService().schedulePredictiveReviews(
  userId,
  lookaheadDays: 7,
  retrievabilityWarningThreshold: 0.85,
);

print('🔮 Rescheduled ${result.earlyReviewsScheduled} cards early');
print('At-risk cards: ${result.atRiskCards}');
```

**Key Methods:**
- `schedulePredictiveReviews(userId)` → PredictiveReviewResult
- `analyzeLearningTrajectory(userId)` → LearningTrajectoryResult
- `_findOptimalReviewDay(stability, targetR)` → double

**Result Classes:**
```dart
class PredictiveReviewResult {
  final int cardsAnalyzed;
  final int atRiskCards;
  final int earlyReviewsScheduled;
  final List<Map<String, dynamic>> cardDetails;
}

class LearningTrajectoryResult {
  final String trend; // 'improving', 'stable', 'declining'
  final double averageRetrievability;
  final double averageDifficulty;
  final double projectedPerformance;
  final String recommendation;
}
```

---

### **Proactive Timetable Adaptation**
📁 **File**: `lib/services/adaptive_timetable_service.dart`

```dart
// Trajectory-based adaptation (extension, lines ~920+)
final result = await AdaptiveTimetableService().adaptTimetableProactively(
  userId: userId,
  timetableId: timetableId,
  applyChanges: true,
);

print('🔮 Applied ${result.adaptationsApplied} adaptations');
print('Trajectory: ${result.trajectory}');
print('Load balanced: ${result.loadBalanced}');
print('Consolidated: ${result.consolidationsPerformed} lessons');
```

**Key Methods:**
- `adaptTimetableProactively(userId, timetableId)` → ProactiveTimetableResult
- `_implementLoadBalancing(userId, timetableId, lessons)` → bool
- `_consolidateLessons(userId, timetableId, lessons)` → int

**Result Class:**
```dart
class ProactiveTimetableResult {
  final int adaptationsApplied;
  final bool loadBalanced;
  final int consolidationsPerformed;
  final String trajectory;
  final String recommendation;
}
```

---

### **Automatic Adaptation Trigger**
📁 **File**: `lib/services/timetable_study_service.dart`

```dart
// Fires after lesson completion (lines ~850-870)
AdaptiveTimetableService().adaptTimetable(
  userId: userId,
  timetableId: timetableId,
  applyChanges: true,
).catchError((e) {
  Logger.error('Background adaptation failed: $e');
});
```

---

## 🎯 Common Use Cases

### **Generate Flashcards with Adaptive Difficulty**
```dart
// This happens automatically in document_to_study_pipeline_service.dart

// Step 1: Calculate user performance
final userPerformance = await _getUserAveragePerformance(userId, courseId);

// Step 2: Calculate adaptive count
final wordsPerCard = userPerformance >= 0.80 ? 25.0 : 
                     (userPerformance >= 0.70 ? 20.0 : 15.0);
final flashcardCount = (wordCount / wordsPerCard).round().clamp(minCards, maxCards);

// Step 3: Calculate difficulty distribution
final distribution = await _calculateDifficultyDistribution(userId, courseId, subject);

// Step 4: Generate flashcards (AI or algorithmic)
flashcardsData = await claudeService.generateFlashcardsFromContent(...);

// Step 5: Apply difficulty distribution
flashcardsData = _applyDifficultyDistribution(flashcardsData, distribution);
```

### **Run Daily Predictive Review Job**
```dart
// Add to background job scheduler (e.g., Cloud Functions)
Future<void> dailyPredictiveReviews() async {
  final usersSnapshot = await FirebaseFirestore.instance
      .collection('users')
      .where('hasActiveStudyPlan', isEqualTo: true)
      .get();

  for (final userDoc in usersSnapshot.docs) {
    try {
      final result = await SpacedRepetitionService().schedulePredictiveReviews(
        userDoc.id,
        lookaheadDays: 7,
        retrievabilityWarningThreshold: 0.85,
      );
      
      Logger.info('User ${userDoc.id}: ${result.earlyReviewsScheduled} cards rescheduled');
    } catch (e) {
      Logger.error('Failed predictive review for ${userDoc.id}: $e');
    }
  }
}
```

### **Run Weekly Timetable Optimization**
```dart
// Add to background job scheduler
Future<void> weeklyTimetableOptimization() async {
  final timetablesSnapshot = await FirebaseFirestore.instance
      .collection('timetables')
      .where('isActive', isEqualTo: true)
      .get();

  for (final timetableDoc in timetablesSnapshot.docs) {
    final data = timetableDoc.data();
    final userId = data['userId'] as String;
    
    try {
      // Get learning trajectory
      final trajectory = await SpacedRepetitionService().analyzeLearningTrajectory(userId);
      
      // Apply proactive adaptation
      final result = await AdaptiveTimetableService().adaptTimetableProactively(
        userId: userId,
        timetableId: timetableDoc.id,
        applyChanges: true,
      );
      
      Logger.info('User $userId: ${result.trajectory} - ${result.adaptationsApplied} adaptations');
    } catch (e) {
      Logger.error('Failed timetable optimization for $userId: $e');
    }
  }
}
```

### **Check User's Learning Status**
```dart
// Get comprehensive learning analysis
Future<Map<String, dynamic>> getUserLearningStatus(String userId) async {
  final spacedRep = SpacedRepetitionService();
  
  // Get trajectory
  final trajectory = await spacedRep.analyzeLearningTrajectory(userId);
  
  // Get today's stats
  final todayStats = await spacedRep.getTodayStats(userId);
  
  // Get forecast
  final forecast = await spacedRep.getReviewForecast(userId, days: 7);
  
  // Get predictive review analysis
  final predictive = await spacedRep.schedulePredictiveReviews(
    userId,
    lookaheadDays: 7,
  );
  
  return {
    'trajectory': trajectory.toJson(),
    'todayStats': todayStats,
    'weekForecast': forecast.map((f) => f.toJson()).toList(),
    'predictiveReview': predictive.toJson(),
  };
}
```

---

## 🔧 Configuration & Tuning

### **Performance Thresholds**
```dart
// In document_to_study_pipeline_service.dart

// Flashcard count adaptation
const double HIGH_PERFORMER_THRESHOLD = 0.80;  // 80%+
const double MEDIUM_PERFORMER_THRESHOLD = 0.70; // 70-80%
// Below 70% = struggling

// Words per card
const double WORDS_PER_CARD_HIGH = 25.0;
const double WORDS_PER_CARD_MEDIUM = 20.0;
const double WORDS_PER_CARD_STRUGGLING = 15.0;

// Card count bounds
const int MIN_CARDS_HIGH = 8;
const int MAX_CARDS_HIGH = 40;
const int MIN_CARDS_MEDIUM = 10;
const int MAX_CARDS_MEDIUM = 50;
const int MIN_CARDS_STRUGGLING = 12;
const int MAX_CARDS_STRUGGLING = 60;

// Difficulty distribution
// High (≥85%): 15% easy, 45% medium, 40% hard
// Medium (70-85%): 25% easy, 50% medium, 25% hard
// Struggling (<70%): 40% easy, 45% medium, 15% hard
```

### **Predictive Review Settings**
```dart
// In spaced_repetition_service.dart

// Lookahead window
const int PREDICTIVE_LOOKAHEAD_DAYS = 7;

// Retrievability thresholds
const double WARNING_THRESHOLD = 0.85;  // Warn when R < 85%
const double TARGET_THRESHOLD = 0.90;   // Reschedule to 90%

// Trajectory analysis
const int TRAJECTORY_ANALYSIS_DAYS = 30;
const double IMPROVING_SLOPE_THRESHOLD = 0.02;
const double DECLINING_SLOPE_THRESHOLD = -0.02;
```

### **Timetable Adaptation Settings**
```dart
// In adaptive_timetable_service.dart

// Load balancing
const int OVERLOAD_THRESHOLD_MINUTES = 180;  // 3 hours
const int TARGET_MAX_LOAD_MINUTES = 120;     // 2 hours

// Consolidation
const int CONSOLIDATION_DAY_WINDOW = 3;      // Within 3 days
const double CONSOLIDATION_TIME_SAVINGS = 0.30; // 30% savings

// Trajectory-based triggers
const double DECLINING_RETRIEVABILITY = 0.75;  // <75% = load balance
const double IMPROVING_RETRIEVABILITY = 0.85;  // >85% = consolidate
```

---

## 📊 Monitoring & Debugging

### **Check Flashcard Generation**
```dart
// Enable debug logging in document_to_study_pipeline_service.dart
// Look for these log messages:

print('📊 Performance-adapted count: $flashcardCount cards for user at ${(userPerformance * 100)}% mastery');
print('📊 Difficulty distribution: ${easy}% easy, ${medium}% medium, ${hard}% hard');
print('✅ AI generated ${flashcardsData.length} high-quality flashcards with adaptive difficulty');
```

### **Check Predictive Review**
```dart
// Check logs in spaced_repetition_service.dart
Logger.info('🔮 Starting predictive review analysis for user $userId (${lookaheadDays}d lookahead)...');
Logger.info('🔮 Predictive review complete: ${cardsAnalyzed} analyzed, ${atRiskCards} at risk, ${earlyReviewsScheduled} rescheduled early');
```

### **Check Timetable Adaptation**
```dart
// Check logs in adaptive_timetable_service.dart
Logger.info('🔮 Starting proactive timetable adaptation for user: $userId');
Logger.info('📈 Learning trajectory: ${trend} (avg R: ${retrievability}%)');
Logger.info('⚠️ Performance declining - implementing load balancing');
Logger.info('🚀 Performance improving - consolidating lessons');
```

### **Firebase Queries for Debugging**
```dart
// Check user's recent flashcard performance
final flashcards = await FirebaseFirestore.instance
    .collection('flashcards')
    .where('userId', isEqualTo: userId)
    .where('timesReviewed', isGreaterThan: 0)
    .orderBy('lastReviewedAt', descending: true)
    .limit(100)
    .get();

// Check predictively rescheduled cards
final rescheduled = await FirebaseFirestore.instance
    .collection('flashcards')
    .where('userId', isEqualTo: userId)
    .where('predictivelyRescheduled', isEqualTo: true)
    .get();

// Check timetable load balancing
final timetables = await FirebaseFirestore.instance
    .collection('timetables')
    .where('userId', isEqualTo: userId)
    .where('lastLoadBalanced', isNotEqualTo: null)
    .get();
```

---

## 🐛 Common Issues & Solutions

### **Issue: Flashcard count not adapting**
**Cause**: User has no review history  
**Solution**: Default to 70% performance until 10+ reviews completed

```dart
// Check in _getUserAveragePerformance()
if (flashcardsSnapshot.docs.isEmpty) {
  Logger.info('No flashcard history - using default 70%');
  return 0.70;
}
```

### **Issue: Predictive reviews not triggering**
**Cause**: Cards not in review state or insufficient FSRS data  
**Solution**: Ensure cards have `state: FSRSState.review.index` and `stability` field

```dart
// Check card state
final snapshot = await firestore
    .collection('flashcards')
    .where('userId', isEqualTo: userId)
    .where('state', isEqualTo: FSRSState.review.index) // Must be review state
    .get();
```

### **Issue: Timetable not load balancing**
**Cause**: No days exceed 180 minutes  
**Solution**: Lower `OVERLOAD_THRESHOLD_MINUTES` or check lesson durations

```dart
// Debug daily loads
final dailyLoads = <DateTime, int>{};
for (final lesson in lessons) {
  final date = (lesson['scheduledDate'] as Timestamp?)?.toDate();
  final duration = lesson['estimatedDuration'] as int? ?? 45;
  dailyLoads[date] = (dailyLoads[date] ?? 0) + duration;
}
print('Daily loads: $dailyLoads');
```

---

## 🧪 Testing Checklist

### **Unit Tests**
```dart
// Test flashcard count adaptation
test('High performer gets fewer cards', () async {
  final count = await calculateFlashcardCount(
    wordCount: 500,
    userPerformance: 0.90, // 90%
  );
  expect(count, lessThanOrEqualTo(40)); // Max for high performers
});

// Test difficulty distribution
test('Struggling user gets more easy cards', () async {
  final distribution = await calculateDifficultyDistribution(
    userId: 'test',
    courseId: 'course1',
    lessonSubject: 'Math',
    recentPerformance: 0.60, // 60%
  );
  expect(distribution['easy'], greaterThanOrEqualTo(0.40)); // 40%+
});

// Test predictive rescheduling
test('Cards at risk are rescheduled early', () async {
  final result = await schedulePredictiveReviews('test');
  expect(result.earlyReviewsScheduled, greaterThan(0));
});
```

### **Integration Tests**
```dart
// Test full pipeline
test('Full adaptive pipeline works', () async {
  // 1. Create user with low performance
  await createTestUser(userId: 'test', performance: 0.60);
  
  // 2. Generate flashcards
  final cards = await generateFlashcardsFromLesson('test', 'lesson1');
  
  // 3. Verify adaptive count
  expect(cards.length, greaterThanOrEqualTo(12)); // Min for struggling
  
  // 4. Verify difficulty distribution
  final easyCards = cards.where((c) => c['difficulty'] == 'easy').length;
  expect(easyCards / cards.length, greaterThanOrEqualTo(0.35)); // ~40%
});
```

---

## 📚 Further Reading

- **FSRS 5.0 Algorithm**: [Original Paper](https://github.com/open-spaced-repetition/fsrs4anki)
- **Forgetting Curve**: [Ebbinghaus Research](https://en.wikipedia.org/wiki/Forgetting_curve)
- **Spaced Repetition**: [SuperMemo Wiki](https://supermemo.guru/wiki/Spaced_repetition)
- **Cognitive Load Theory**: [CLT Overview](https://en.wikipedia.org/wiki/Cognitive_load)

---

## 🎓 API Reference

### **SpacedRepetitionService**
```dart
class SpacedRepetitionService {
  // Predictive scheduling
  Future<PredictiveReviewResult> schedulePredictiveReviews(
    String userId, {
    int lookaheadDays = 7,
    double retrievabilityWarningThreshold = 0.85,
  });
  
  // Trajectory analysis
  Future<LearningTrajectoryResult> analyzeLearningTrajectory(
    String userId, {
    int analysisWindowDays = 30,
  });
  
  // Review forecasting
  Future<List<ReviewForecast>> getReviewForecast(
    String userId, {
    int days = 14,
  });
  
  // Today's stats
  Future<Map<String, dynamic>> getTodayStats(String userId);
}
```

### **AdaptiveTimetableService**
```dart
class AdaptiveTimetableService {
  // Reactive adaptation
  Future<TimetableAdaptationResult> adaptTimetable({
    required String userId,
    required String timetableId,
    bool applyChanges = true,
  });
  
  // Proactive adaptation (via extension)
  Future<ProactiveTimetableResult> adaptTimetableProactively({
    required String userId,
    required String timetableId,
    bool applyChanges = true,
  });
}
```

---

**Last Updated**: January 2026  
**Maintained By**: AI Study System Team  
**Status**: Production-Ready ✅

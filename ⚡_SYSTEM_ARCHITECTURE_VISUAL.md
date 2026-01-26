# 🎯 Intelligent Study System - Visual Architecture

## 🔄 Complete System Flow

```
┌─────────────────────────────────────────────────────────────────────┐
│                     USER STUDIES FLASHCARDS                          │
│                  (Reviews cards, answers questions)                  │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                   FIREBASE: flashcards collection                    │
│  Updates: timesReviewed++, timesCorrect/Incorrect, lastReviewedAt  │
│           stability, difficulty, retrievability (FSRS 5.0)          │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
          ┌──────────────────┴──────────────────┐
          │                                     │
          ▼                                     ▼
┌─────────────────────────┐       ┌─────────────────────────┐
│  NEXT FLASHCARD GEN     │       │   PREDICTIVE REVIEW     │
│  (When creating new     │       │   (Daily background)    │
│   lesson flashcards)    │       │                         │
└───────────┬─────────────┘       └───────────┬─────────────┘
            │                                  │
            ▼                                  ▼
┌─────────────────────────────────┐  ┌────────────────────────────┐
│ _getUserAveragePerformance()    │  │ schedulePredictiveReviews()│
│ - Queries recent 100 cards      │  │ - Analyzes 7-day lookahead │
│ - Calculates success rate       │  │ - Finds cards dropping <85%│
│ - Returns 0.0-1.0                │  │ - Reschedules to 90% R     │
│                                  │  │ - Updates nextReviewDate   │
│ Result: userPerformance = 0.72   │  │                            │
└──────────────┬──────────────────┘  └────────────┬───────────────┘
               │                                   │
               ▼                                   │
┌──────────────────────────────────┐              │
│ Calculate Dynamic Flashcard Count│              │
│ - High (≥80%): 25 words/card     │              │
│ - Medium (70-80%): 20 words/card │              │
│ - Low (<70%): 15 words/card      │              │
│                                  │              │
│ Result: flashcardCount = 35      │              │
└──────────────┬───────────────────┘              │
               │                                   │
               ▼                                   │
┌──────────────────────────────────────┐          │
│ _calculateDifficultyDistribution()   │          │
│ - Queries recent 50 cards in subject│          │
│ - Calculates subject accuracy        │          │
│ - High (≥85%): 15%/45%/40% (E/M/H)  │          │
│ - Medium (70-85%): 25%/50%/25%      │          │
│ - Low (<70%): 40%/45%/15%           │          │
│                                      │          │
│ Result: {easy: 0.25, medium: 0.50,  │          │
│          hard: 0.25}                 │          │
└──────────────┬───────────────────────┘          │
               │                                   │
               ▼                                   │
┌───────────────────────────────┐                 │
│ Generate Flashcards           │                 │
│ - AI (OpenAI GPT-4o) OR       │                 │
│ - Algorithmic (fallback)      │                 │
│                               │                 │
│ Result: 35 flashcards         │                 │
└──────────────┬────────────────┘                 │
               │                                   │
               ▼                                   │
┌───────────────────────────────────┐             │
│ _applyDifficultyDistribution()    │             │
│ - Assigns difficulty to each card │             │
│ - Rebalances to match target %    │             │
│ - 9 easy, 17 medium, 9 hard       │             │
└──────────────┬────────────────────┘             │
               │                                   │
               ▼                                   │
┌─────────────────────────────────────────────────┼──┐
│         USER GETS ADAPTIVE FLASHCARDS           │  │
│    (Count + difficulty matched to performance)  │  │
└─────────────────────────────────────────────────┼──┘
                                                   │
                                                   │
┌──────────────────────────────────────────────────┼──┐
│         USER GETS EARLY REVIEW REMINDERS         │  │
│      (Before forgetting, at 90% retention)       │  │
└──────────────────────────────────────────────────┼──┘
                                                   │
                                                   ▼
                             ┌─────────────────────────────┐
                             │   USER COMPLETES LESSON     │
                             └──────────────┬──────────────┘
                                            │
                                            ▼
                    ┌──────────────────────────────────────┐
                    │ TimetableStudyService.completeLesson()│
                    │ - Updates course progress             │
                    │ - Schedules reviews                   │
                    └──────────────┬───────────────────────┘
                                   │
                                   ▼
                    ┌────────────────────────────────────────┐
                    │ AdaptiveTimetableService.adaptTimetable()│
                    │ (Fire-and-forget background task)       │
                    └──────────────┬─────────────────────────┘
                                   │
                                   ▼
          ┌────────────────────────┴────────────────────────┐
          │                                                  │
          ▼                                                  ▼
┌─────────────────────────┐                  ┌──────────────────────────┐
│   REACTIVE ADAPTATION   │                  │   WEEKLY: PROACTIVE      │
│   (After each lesson)   │                  │   (Background job)       │
└───────────┬─────────────┘                  └───────────┬──────────────┘
            │                                             │
            ▼                                             ▼
┌──────────────────────────┐               ┌─────────────────────────────┐
│ _analyzeTopicPerformance()│              │ analyzeLearningTrajectory()  │
│ - Groups cards by topic   │              │ - Gets last 30 days reviews  │
│ - Calculates accuracy     │              │ - Calculates weekly averages │
│ - Determines mastery      │              │ - Linear regression (slope)  │
│                           │              │ - Trend: improving/declining │
│ Result: Topic accuracies  │              │                              │
└──────────┬────────────────┘              │ Result: trend = 'declining'  │
           │                                │         avgR = 0.68          │
           ▼                                └──────────────┬──────────────┘
┌────────────────────────────┐                            │
│ _calculateAdjustments()    │                            │
│ - Mastered (>85%): -15min  │                            │
│ - Proficient (70-85%): 0   │                            │
│ - Struggling (<70%): +20min│                            │
│                            │                            │
│ Result: Adjustment list    │                            │
└──────────┬─────────────────┘                            │
           │                                               │
           ▼                                               ▼
┌────────────────────────────┐            ┌────────────────────────────────┐
│ _applyAdjustments()        │            │ adaptTimetableProactively()    │
│ - Updates timetable docs   │            │                                │
│ - Adjusts lesson durations │            │ IF declining (R < 0.75):       │
│ - Records history          │            │   → _implementLoadBalancing()  │
└────────────────────────────┘            │   - Find overloaded days       │
                                          │   - Spread to lighter days     │
                                          │                                │
                                          │ IF improving (R > 0.85):       │
                                          │   → _consolidateLessons()      │
                                          │   - Group by subject           │
                                          │   - Combine within 3 days      │
                                          │   - Save 30% time              │
                                          │                                │
                                          │ ELSE:                          │
                                          │   → adaptTimetable() (reactive)│
                                          └──────────────┬─────────────────┘
                                                         │
                                                         ▼
                                          ┌──────────────────────────────┐
                                          │ _implementLoadBalancing()    │
                                          │ - Detect days with >3h load  │
                                          │ - Move lessons to <2h days   │
                                          │ - Update scheduledDate       │
                                          │ - Mark lastLoadBalanced      │
                                          └──────────────┬───────────────┘
                                                         │
                                                         ▼
                                          ┌──────────────────────────────┐
                                          │ _consolidateLessons()        │
                                          │ - Group by subject           │
                                          │ - Find adjacent (≤3d apart)  │
                                          │ - Combine topics             │
                                          │ - Reduce time 30%            │
                                          │ - Mark lastConsolidated      │
                                          └──────────────┬───────────────┘
                                                         │
                                                         ▼
                                          ┌──────────────────────────────┐
                                          │ Update Firebase timetables   │
                                          │ - Modified lessons array     │
                                          │ - Timestamp metadata         │
                                          └──────────────┬───────────────┘
                                                         │
                                                         ▼
                                          ┌──────────────────────────────┐
                                          │ USER SEES OPTIMIZED SCHEDULE │
                                          │ - Lighter load if struggling │
                                          │ - Faster pace if excelling   │
                                          └──────────────────────────────┘
```

---

## 🎯 Data Flow: Flashcard Generation

```
Lesson Content (2000 words)
        │
        ▼
┌───────────────────┐
│ User Performance  │
│ Analysis          │
└────────┬──────────┘
         │
         ├─ Query recent 100 cards
         ├─ Calculate: timesCorrect / timesReviewed
         ├─ Result: 72% success rate
         │
         ▼
┌────────────────────┐
│ Adaptive Count     │
│ Calculation        │
└────────┬───────────┘
         │
         ├─ 72% = Medium performer
         ├─ Words per card: 20
         ├─ 2000 / 20 = 100 cards
         ├─ Clamp to range: 10-50
         ├─ Result: 50 cards
         │
         ▼
┌────────────────────┐
│ Subject Difficulty │
│ Distribution       │
└────────┬───────────┘
         │
         ├─ Query recent 50 Math cards
         ├─ Math accuracy: 68%
         ├─ Low performer in Math
         ├─ Result: 40% easy, 45% medium, 15% hard
         │
         ▼
┌────────────────────┐
│ AI/Algorithmic     │
│ Generation         │
└────────┬───────────┘
         │
         ├─ Generate 50 cards from content
         ├─ AI assigns initial difficulty
         │
         ▼
┌────────────────────┐
│ Difficulty         │
│ Rebalancing        │
└────────┬───────────┘
         │
         ├─ Target: 20 easy, 22 medium, 8 hard
         ├─ Current: 15 easy, 25 medium, 10 hard
         ├─ Reassign 5 medium → easy
         ├─ Reassign 2 hard → medium
         │
         ▼
┌────────────────────┐
│ Final Result       │
└────────────────────┘
         │
         └─ 50 flashcards with:
            - 20 easy (40%)
            - 22 medium (44%)
            - 8 hard (16%)
            - Matched to user's Math struggles
```

---

## 🔮 Data Flow: Predictive Review

```
Daily Background Job (3 AM)
        │
        ▼
┌──────────────────────┐
│ Get Active Cards     │
│ (Review state only)  │
└────────┬─────────────┘
         │
         ├─ Query: state = FSRSState.review
         ├─ Filter: nextReview within 7 days
         ├─ Found: 127 cards
         │
         ▼
┌──────────────────────┐
│ Analyze Each Card    │
└────────┬─────────────┘
         │
         ├─ For card #42:
         ├─   stability = 5.2 days
         ├─   lastReview = 2 days ago
         ├─   nextReview = 5 days from now
         │
         ▼
┌──────────────────────┐
│ Calculate            │
│ Retrievability       │
└────────┬─────────────┘
         │
         ├─ Current: R = calculateRetrievability(5.2, 2) = 91%
         ├─ Scheduled: R = calculateRetrievability(5.2, 7) = 72%
         │
         ▼
┌──────────────────────┐
│ Decision             │
└────────┬─────────────┘
         │
         ├─ Scheduled R (72%) < Warning Threshold (85%)
         ├─ → RESCHEDULE NEEDED
         │
         ▼
┌──────────────────────┐
│ Find Optimal Day     │
│ (Binary Search)      │
└────────┬─────────────┘
         │
         ├─ Target R: 90%
         ├─ Low = 0, High = 10
         ├─ Mid = 5: R = 78% (too low)
         ├─ Mid = 3: R = 92% (good!)
         ├─ Optimal: Day 3 from last review
         │
         ▼
┌──────────────────────┐
│ Update Card          │
└────────┬─────────────┘
         │
         ├─ New nextReview: Today + 3 days
         ├─ Old nextReview: Today + 5 days
         ├─ Days saved: 2
         ├─ Mark: predictivelyRescheduled = true
         │
         ▼
┌──────────────────────┐
│ Result               │
└──────────────────────┘
         │
         └─ 127 cards analyzed
            15 at risk
            8 rescheduled early
            Average: 2.3 days sooner
```

---

## 📈 Data Flow: Trajectory Analysis

```
Weekly Background Job (Sunday)
        │
        ▼
┌──────────────────────┐
│ Get User's Cards     │
│ (Last 30 days)       │
└────────┬─────────────┘
         │
         ├─ Query: lastReview >= 30 days ago
         ├─ Found: 245 cards
         │
         ▼
┌──────────────────────┐
│ Group by Week        │
└────────┬─────────────┘
         │
         ├─ Week 1 (21 days ago): 58 cards
         ├─ Week 2 (14 days ago): 62 cards
         ├─ Week 3 (7 days ago): 71 cards
         ├─ Week 4 (today): 54 cards
         │
         ▼
┌──────────────────────┐
│ Calculate Weekly     │
│ Average R            │
└────────┬─────────────┘
         │
         ├─ Week 1: 85% avg retrievability
         ├─ Week 2: 78% avg retrievability
         ├─ Week 3: 72% avg retrievability
         ├─ Week 4: 65% avg retrievability
         │
         ▼
┌──────────────────────┐
│ Linear Regression    │
└────────┬─────────────┘
         │
         ├─ X = week number (1,2,3,4)
         ├─ Y = avg R (0.85, 0.78, 0.72, 0.65)
         ├─ Slope = (n*ΣXY - ΣX*ΣY) / (n*ΣX² - (ΣX)²)
         ├─ Slope = -0.067 (negative = declining)
         │
         ▼
┌──────────────────────┐
│ Classify Trend       │
└────────┬─────────────┘
         │
         ├─ Slope -0.067 < -0.02
         ├─ → DECLINING
         │
         ▼
┌──────────────────────┐
│ Project Future       │
└────────┬─────────────┘
         │
         ├─ Current: Week 4 = 65%
         ├─ Project: Week 6 = 0.65 + (2 * -0.067) = 52%
         │
         ▼
┌──────────────────────┐
│ Generate             │
│ Recommendation       │
└────────┬─────────────┘
         │
         ├─ Trend: declining
         ├─ Current R: 65% (below threshold)
         ├─ → IMPLEMENT LOAD BALANCING
         │
         ▼
┌──────────────────────┐
│ Trigger Proactive    │
│ Adaptation           │
└──────────────────────┘
```

---

## 🎓 Integration Points

### **Point 1: Lesson Completion → Timetable Adaptation**
```
User completes lesson
    ↓
TimetableStudyService.completeLesson()
    ↓
Update course progress in Firebase
    ↓
Fire-and-forget: AdaptiveTimetableService.adaptTimetable()
    ↓
(Background) Analyze flashcard performance
    ↓
(Background) Calculate and apply adjustments
    ↓
User sees updated schedule next time
```

### **Point 2: Flashcard Performance → Next Generation**
```
User reviews flashcards
    ↓
Update timesCorrect / timesReviewed in Firebase
    ↓
(Later) User generates new lesson
    ↓
_getUserAveragePerformance() queries recent cards
    ↓
Dynamic flashcard count calculation
    ↓
User gets adapted flashcards
```

### **Point 3: Trajectory → Timetable Strategy**
```
Weekly job analyzes performance
    ↓
SpacedRepetitionService.analyzeLearningTrajectory()
    ↓
Detects: declining trend
    ↓
adaptTimetableProactively() called
    ↓
IF declining → _implementLoadBalancing()
    ↓
Spread lessons over more days
    ↓
User experiences lighter daily load
```

---

## 🔄 Complete Feedback Loop

```
                    ┌─────────────────────┐
                    │  USER STUDIES       │
                    └──────────┬──────────┘
                               │
                               ▼
                    ┌─────────────────────┐
                    │ PERFORMANCE LOGGED  │
                    │ (Firebase)          │
                    └──────────┬──────────┘
                               │
              ┌────────────────┴────────────────┐
              │                                  │
              ▼                                  ▼
   ┌──────────────────┐              ┌──────────────────┐
   │ PREDICTIVE       │              │ TRAJECTORY       │
   │ REVIEW           │              │ ANALYSIS         │
   └────────┬─────────┘              └────────┬─────────┘
            │                                  │
            ▼                                  ▼
   ┌──────────────────┐              ┌──────────────────┐
   │ EARLY            │              │ LOAD BALANCE     │
   │ RESCHEDULING     │              │ OR CONSOLIDATE   │
   └────────┬─────────┘              └────────┬─────────┘
            │                                  │
            └────────────────┬─────────────────┘
                             │
                             ▼
                  ┌──────────────────────┐
                  │ OPTIMIZED SCHEDULE   │
                  └──────────┬───────────┘
                             │
                             ▼
                  ┌──────────────────────┐
                  │ NEXT LESSON          │
                  │ GENERATION           │
                  └──────────┬───────────┘
                             │
              ┌──────────────┴──────────────┐
              │                             │
              ▼                             ▼
   ┌──────────────────┐         ┌──────────────────┐
   │ ADAPTIVE         │         │ DIFFICULTY       │
   │ COUNT            │         │ DISTRIBUTION     │
   └────────┬─────────┘         └────────┬─────────┘
            │                             │
            └──────────────┬──────────────┘
                           │
                           ▼
                ┌──────────────────────┐
                │ PERSONALIZED         │
                │ FLASHCARDS           │
                └──────────┬───────────┘
                           │
                           ▼
                ┌──────────────────────┐
                │ USER STUDIES         │
                │ (Better Experience)  │
                └──────────────────────┘
                           │
                           └─→ LOOP CONTINUES
```

---

## 🎯 Key Metrics Tracked

```
┌─────────────────────────────────────────────┐
│           FIREBASE COLLECTIONS               │
├─────────────────────────────────────────────┤
│                                             │
│  flashcards/                                │
│  ├─ userId                                  │
│  ├─ timesReviewed          ← TRACKS USAGE  │
│  ├─ timesCorrect           ← SUCCESS RATE  │
│  ├─ timesIncorrect         ← FAILURE RATE  │
│  ├─ stability              ← FSRS MEMORY   │
│  ├─ fsrsDifficulty         ← FSRS LEVEL    │
│  ├─ retrievability         ← CURRENT R     │
│  ├─ nextReviewDate         ← SCHEDULE      │
│  ├─ lastReviewedAt         ← TIMING        │
│  └─ predictivelyRescheduled ← AI FLAG      │
│                                             │
│  timetables/                                │
│  ├─ userId                                  │
│  ├─ lessons[]                               │
│  │   ├─ scheduledDate      ← WHEN          │
│  │   ├─ estimatedDuration  ← HOW LONG      │
│  │   ├─ subject            ← WHAT          │
│  │   └─ consolidated       ← OPTIMIZED     │
│  ├─ lastLoadBalanced       ← LAST SPREAD   │
│  └─ lastConsolidated       ← LAST MERGE    │
│                                             │
│  lesson_completions/                        │
│  ├─ userId                                  │
│  ├─ lessonId                                │
│  ├─ completedAt            ← WHEN DONE     │
│  └─ courseProgress         ← % COMPLETE    │
│                                             │
└─────────────────────────────────────────────┘
```

---

**This architecture ensures that every user interaction feeds back into the system, making it smarter with every study session.** 🧠✨

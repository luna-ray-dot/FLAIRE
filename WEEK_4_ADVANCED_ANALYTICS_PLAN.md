# 📊 Week 4: Advanced Analytics & Insights - Implementation Plan

**Start Date:** November 12, 2025  
**Duration:** 5 Days  
**Estimated Lines:** ~1,500 lines  
**Status:** 🚀 Ready to Begin

---

## 🎯 Week 4 Overview

Building on Week 2's analytics foundation, Week 4 transforms raw data into **actionable intelligence**. We'll implement advanced analytics that help students understand their learning patterns, predict performance, compare with peers, and receive AI-powered study recommendations.

### Why Week 4 Now?
- ✅ Builds naturally on Week 2 Day 5 (Analytics Dashboard)
- ✅ Uses existing token tracking and model usage data
- ✅ Provides immediate value to users
- ✅ Sets foundation for future personalization features
- ✅ Manageable 5-day scope

---

## 📋 Week 4 Structure

### Day 1: Learning Pattern Analytics
**Goal:** Understand HOW students learn best

**Features:**
- Study time pattern analysis (peak hours, session duration)
- Subject difficulty profiling
- Learning velocity tracking (topics mastered over time)
- Cognitive load indicators
- Optimal study time recommendations

**Deliverables:**
- `learning_patterns.dart` model (~150 lines)
- `learning_pattern_analytics_service.dart` (~300 lines)
- Pattern visualization widgets
- Integration with analytics dashboard

---

### Day 2: Predictive Analytics
**Goal:** Forecast future performance and identify risks

**Features:**
- Performance forecasting per subject/topic
- Exam readiness scoring
- Risk detection (struggling topics early warning)
- Success probability calculations
- Intervention recommendations (when to review)

**Deliverables:**
- `performance_forecast.dart` model (~120 lines)
- `predictive_analytics_service.dart` (~250 lines)
- Forecast visualization charts
- Risk alert widgets

---

### Day 3: Comparative Analytics
**Goal:** Anonymous peer benchmarking for motivation

**Features:**
- Anonymous peer comparison (privacy-preserving)
- Percentile rankings (global, by subject, by grade level)
- Study time benchmarks vs. peers
- Performance gap analysis
- Growth rate comparison (improvement over time)

**Deliverables:**
- `peer_comparison.dart` model (~100 lines)
- `comparative_analytics_service.dart` (~280 lines)
- Comparison charts and tables
- Benchmark widgets

---

### Day 4: AI Study Recommendations
**Goal:** Personalized, actionable study advice

**Features:**
- AI-generated personalized study plans
- Topic prioritization (what to study next)
- Break time suggestions (prevent burnout)
- Review scheduling optimization
- Resource recommendations (which AI model to use, etc.)

**Deliverables:**
- `study_recommendations.dart` model (~100 lines)
- `ai_recommendation_service.dart` (~320 lines)
- Recommendations screen
- Smart notification triggers

---

### Day 5: Analytics API & Integration
**Goal:** Polish, integrate, and expose analytics capabilities

**Features:**
- Analytics API service (unified access layer)
- Enhanced analytics dashboard (new tabs)
- PDF report generation enhancements
- Mobile-optimized visualizations
- Comprehensive testing

**Deliverables:**
- `analytics_api_service.dart` (~200 lines)
- Enhanced dashboard screens
- New chart widgets
- Documentation & testing

---

## 🏗️ Technical Architecture

### New Directory Structure

```
lib/
├── models/
│   ├── analytics/
│   │   ├── learning_patterns.dart          # NEW - Day 1
│   │   ├── performance_forecast.dart       # NEW - Day 2
│   │   ├── peer_comparison.dart            # NEW - Day 3
│   │   └── study_recommendations.dart      # NEW - Day 4
│
├── services/
│   ├── analytics/
│   │   ├── learning_pattern_analytics_service.dart  # NEW - Day 1
│   │   ├── predictive_analytics_service.dart        # NEW - Day 2
│   │   ├── comparative_analytics_service.dart       # NEW - Day 3
│   │   ├── ai_recommendation_service.dart           # NEW - Day 4
│   │   └── analytics_api_service.dart               # NEW - Day 5
│
├── screens/
│   ├── analytics/
│   │   ├── learning_insights_screen.dart            # NEW - Day 1
│   │   ├── performance_forecast_screen.dart         # NEW - Day 2
│   │   ├── peer_comparison_screen.dart              # NEW - Day 3
│   │   └── recommendations_screen.dart              # NEW - Day 4
│
└── widgets/
    └── analytics/
        ├── learning_pattern_chart.dart              # NEW - Day 1
        ├── forecast_chart.dart                      # NEW - Day 2
        ├── comparison_table.dart                    # NEW - Day 3
        ├── recommendation_card.dart                 # NEW - Day 4
        └── analytics_summary_widget.dart            # NEW - Day 5
```

---

## 📊 Day 1: Learning Pattern Analytics

### 🎯 Objectives
1. Analyze when students study most effectively
2. Identify optimal study patterns
3. Track learning velocity
4. Measure cognitive load
5. Provide personalized timing recommendations

### 📝 Implementation Details

#### 1. Learning Patterns Model

**File:** `lib/models/analytics/learning_patterns.dart`

```dart
class LearningPatterns {
  // Study Time Analysis
  final Map<int, double> hourlyStudyDistribution;  // Hour -> % of study time
  final Map<String, int> dayOfWeekDistribution;    // Day -> minutes
  final double averageSessionDuration;             // minutes
  final int totalSessions;
  
  // Performance by Time
  final Map<int, double> performanceByHour;        // Hour -> success rate
  final int optimalStudyStartHour;                 // Best time to start
  final int optimalStudyEndHour;                   // Best time to stop
  
  // Learning Velocity
  final Map<String, double> topicMasteryRate;      // Topic -> rate (topics/day)
  final double overallLearningVelocity;            // topics mastered per week
  final List<VelocityDataPoint> velocityTrend;     // Historical trend
  
  // Cognitive Load Indicators
  final double averageTokensPerSession;
  final double averageMessagesPerSession;
  final double cognitiveLoadScore;                 // 0-100 (higher = more load)
  final List<String> overloadRiskPeriods;          // Timestamps of high load
  
  // Subject Difficulty Profile
  final Map<String, SubjectDifficulty> subjectProfiles;
  
  // Recommendations
  final List<String> timingRecommendations;
  final List<String> paceRecommendations;
  
  // Metadata
  final DateTime analyzedAt;
  final int dataPointsAnalyzed;
}

class VelocityDataPoint {
  final DateTime date;
  final double topicsMastered;
  final int studyMinutes;
  final double velocity;  // topics per hour
}

class SubjectDifficulty {
  final String subject;
  final double difficultyScore;          // 0-100
  final double averageTimePerTopic;      // minutes
  final double successRate;              // 0-1
  final int attemptsBeforeMastery;
  final String difficultyLevel;          // "Easy", "Medium", "Hard"
}
```

#### 2. Learning Pattern Analytics Service

**File:** `lib/services/analytics/learning_pattern_analytics_service.dart`

**Key Methods:**
```dart
class LearningPatternAnalyticsService {
  // Main Analysis
  Future<LearningPatterns> analyzeLearningPatterns(
    String userId,
    AnalyticsPeriod period,
  );
  
  // Time Analysis
  Future<Map<int, double>> _analyzeHourlyDistribution(String userId);
  Future<Map<int, double>> _analyzePerformanceByHour(String userId);
  int _findOptimalStudyHour(Map<int, double> performanceByHour);
  
  // Velocity Tracking
  Future<double> _calculateLearningVelocity(String userId);
  Future<List<VelocityDataPoint>> _buildVelocityTrend(String userId);
  
  // Cognitive Load
  Future<double> _calculateCognitiveLoad(String userId);
  List<String> _identifyOverloadPeriods(List<StudySession> sessions);
  
  // Subject Analysis
  Future<Map<String, SubjectDifficulty>> _analyzeSubjectDifficulty(String userId);
  
  // Recommendations
  List<String> _generateTimingRecommendations(LearningPatterns patterns);
  List<String> _generatePaceRecommendations(LearningPatterns patterns);
}
```

**Algorithms:**

1. **Optimal Study Time Detection**
```dart
int _findOptimalStudyHour(Map<int, double> performanceByHour) {
  // Find hour with highest performance and sufficient data
  double maxPerformance = 0;
  int optimalHour = 9; // Default
  
  performanceByHour.forEach((hour, performance) {
    if (performance > maxPerformance && performance > 0.7) {
      maxPerformance = performance;
      optimalHour = hour;
    }
  });
  
  return optimalHour;
}
```

2. **Cognitive Load Calculation**
```dart
double _calculateCognitiveLoad(StudySession session) {
  // Multi-factor cognitive load score
  double loadScore = 0;
  
  // Factor 1: Session duration (longer = higher load)
  double durationFactor = (session.durationMinutes / 60) * 20;
  
  // Factor 2: Message density (messages per minute)
  double densityFactor = (session.messageCount / session.durationMinutes) * 15;
  
  // Factor 3: Token usage (complex questions = higher load)
  double tokenFactor = (session.totalTokens / 1000) * 10;
  
  // Factor 4: Topic switches (more switches = higher load)
  double switchFactor = session.topicSwitches * 5;
  
  loadScore = durationFactor + densityFactor + tokenFactor + switchFactor;
  
  return loadScore.clamp(0, 100);
}
```

3. **Learning Velocity Calculation**
```dart
double _calculateLearningVelocity(List<TopicMastery> masteries) {
  // Topics mastered per week
  if (masteries.isEmpty) return 0;
  
  final now = DateTime.now();
  final oneWeekAgo = now.subtract(Duration(days: 7));
  
  final recentMasteries = masteries.where(
    (m) => m.masteredAt.isAfter(oneWeekAgo)
  ).length;
  
  return recentMasteries.toDouble();
}
```

#### 3. Learning Pattern Widgets

**File:** `lib/widgets/analytics/learning_pattern_chart.dart`

**Widgets:**
- `HourlyPerformanceChart` - Heatmap of performance by hour
- `StudySessionTimeline` - Visual timeline of study sessions
- `VelocityTrendChart` - Line chart showing learning velocity over time
- `CognitiveLoadGauge` - Circular gauge showing current load
- `SubjectDifficultyBars` - Horizontal bar chart of subject difficulty

#### 4. Learning Insights Screen

**File:** `lib/screens/analytics/learning_insights_screen.dart`

**Sections:**
1. **Optimal Study Times** - When you perform best
2. **Learning Velocity** - How fast you're mastering topics
3. **Cognitive Load** - Are you overwhelming yourself?
4. **Subject Difficulty** - Which subjects need more time?
5. **Personalized Tips** - Actionable recommendations

---

## 📊 Day 2: Predictive Analytics

### 🎯 Objectives
1. Forecast future performance based on current trajectory
2. Calculate exam readiness scores
3. Detect struggling topics early
4. Recommend intervention timing
5. Predict success probability

### 📝 Implementation Details

#### 1. Performance Forecast Model

**File:** `lib/models/analytics/performance_forecast.dart`

```dart
class PerformanceForecast {
  // Overall Forecast
  final double currentPerformance;       // 0-100
  final double predicted30DayPerformance;
  final double predicted90DayPerformance;
  final String trend;                     // "Improving", "Stable", "Declining"
  
  // Subject-Specific Forecasts
  final Map<String, SubjectForecast> subjectForecasts;
  
  // Exam Readiness
  final Map<String, ExamReadiness> examReadiness;
  
  // Risk Analysis
  final List<RiskAlert> risks;
  final int criticalRisks;
  final int moderateRisks;
  
  // Success Probability
  final Map<String, double> topicSuccessProbability;  // Topic -> probability
  
  // Recommendations
  final List<InterventionRecommendation> interventions;
  
  // Metadata
  final DateTime forecastedAt;
  final double confidenceScore;          // 0-1 (forecast accuracy)
}

class SubjectForecast {
  final String subject;
  final double currentScore;
  final double predicted30DayScore;
  final double predicted90DayScore;
  final String trend;
  final List<ForecastDataPoint> trendline;
}

class ForecastDataPoint {
  final DateTime date;
  final double predictedScore;
  final double confidenceBand;           // +/- range
}

class ExamReadiness {
  final String subject;
  final String examDate;
  final double readinessScore;           // 0-100
  final String readinessLevel;           // "Not Ready", "Preparing", "Ready"
  final int daysUntilExam;
  final int recommendedStudyHours;
  final List<String> weakTopics;
}

class RiskAlert {
  final String type;                     // "Performance", "Engagement", "Mastery"
  final String severity;                 // "Critical", "Moderate", "Low"
  final String subject;
  final String description;
  final List<String> recommendations;
  final DateTime detectedAt;
}

class InterventionRecommendation {
  final String topic;
  final String reason;
  final String action;                   // What to do
  final DateTime recommendedTime;        // When to do it
  final int estimatedMinutes;
  final String priority;                 // "High", "Medium", "Low"
}
```

#### 2. Predictive Analytics Service

**File:** `lib/services/analytics/predictive_analytics_service.dart`

**Key Methods:**
```dart
class PredictiveAnalyticsService {
  // Main Forecasting
  Future<PerformanceForecast> generateForecast(
    String userId,
    {DateTime? targetDate}
  );
  
  // Performance Prediction
  Future<double> predictPerformance(String userId, int daysAhead);
  Future<Map<String, SubjectForecast>> forecastSubjects(String userId);
  
  // Exam Readiness
  Future<Map<String, ExamReadiness>> calculateExamReadiness(String userId);
  int _calculateRequiredStudyHours(ExamReadiness readiness);
  
  // Risk Detection
  Future<List<RiskAlert>> detectRisks(String userId);
  RiskAlert _analyzePerformanceRisk(String subject, List<Score> recentScores);
  RiskAlert _analyzeEngagementRisk(String userId, List<StudySession> sessions);
  
  // Success Probability
  Future<Map<String, double>> calculateSuccessProbability(String userId);
  
  // Intervention Planning
  List<InterventionRecommendation> generateInterventions(
    List<RiskAlert> risks,
    LearningPatterns patterns,
  );
}
```

**Algorithms:**

1. **Performance Prediction (Linear Regression)**
```dart
double predictPerformance(List<PerformancePoint> history, int daysAhead) {
  if (history.length < 3) return history.last.score;
  
  // Simple linear regression
  double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
  int n = history.length;
  
  for (int i = 0; i < n; i++) {
    double x = i.toDouble();
    double y = history[i].score;
    sumX += x;
    sumY += y;
    sumXY += x * y;
    sumX2 += x * x;
  }
  
  double slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
  double intercept = (sumY - slope * sumX) / n;
  
  // Predict future value
  double futureX = n + daysAhead / 7; // Convert to weeks
  double prediction = slope * futureX + intercept;
  
  return prediction.clamp(0, 100);
}
```

2. **Risk Detection Algorithm**
```dart
RiskAlert _analyzePerformanceRisk(String subject, List<Score> scores) {
  // Detect declining performance
  if (scores.length < 3) return null;
  
  final recent3 = scores.take(3).toList();
  final older3 = scores.skip(3).take(3).toList();
  
  double recentAvg = recent3.map((s) => s.value).reduce((a, b) => a + b) / 3;
  double olderAvg = older3.map((s) => s.value).reduce((a, b) => a + b) / 3;
  
  double decline = olderAvg - recentAvg;
  
  if (decline > 20) {
    return RiskAlert(
      type: 'Performance',
      severity: 'Critical',
      subject: subject,
      description: 'Performance dropped ${decline.toStringAsFixed(1)}% in $subject',
      recommendations: [
        'Schedule review session today',
        'Focus on weak topics identified below',
        'Consider using a different study approach',
      ],
    );
  }
  
  return null;
}
```

3. **Exam Readiness Calculation**
```dart
double calculateReadinessScore(ExamData exam, UserProgress progress) {
  double topicCoverage = progress.completedTopics / exam.totalTopics;
  double practiceScore = progress.averagePracticeScore / 100;
  double timeRemaining = exam.daysUntil / exam.recommendedPrepDays;
  
  // Weighted formula
  double readiness = (topicCoverage * 0.4) + 
                     (practiceScore * 0.4) + 
                     (timeRemaining.clamp(0, 1) * 0.2);
  
  return (readiness * 100).clamp(0, 100);
}
```

#### 3. Forecast Visualization Widgets

**File:** `lib/widgets/analytics/forecast_chart.dart`

**Widgets:**
- `PerformanceTrendlineChart` - Line chart with prediction
- `ExamReadinessCard` - Card showing readiness per exam
- `RiskAlertList` - Priority-sorted risk alerts
- `SuccessProbabilityGauge` - Probability visualization

---

## 📊 Day 3: Comparative Analytics

### 🎯 Objectives
1. Enable privacy-preserving peer comparison
2. Show percentile rankings
3. Compare study time with peers
4. Identify performance gaps
5. Track relative growth

### 📝 Implementation Details

#### 1. Peer Comparison Model

**File:** `lib/models/analytics/peer_comparison.dart`

```dart
class PeerComparison {
  // User Stats
  final UserStats userStats;
  
  // Peer Benchmarks (Anonymized)
  final PeerBenchmarks globalBenchmarks;
  final PeerBenchmarks gradeLevelBenchmarks;
  final Map<String, PeerBenchmarks> subjectBenchmarks;
  
  // Rankings
  final PercentileRanking overallRanking;
  final Map<String, PercentileRanking> subjectRankings;
  
  // Gaps Analysis
  final List<PerformanceGap> gaps;
  
  // Growth Comparison
  final GrowthComparison growthRate;
  
  // Metadata
  final DateTime comparedAt;
  final int totalPeersCompared;
  final bool privacyPreserved;
}

class UserStats {
  final double averageScore;
  final int totalStudyMinutes;
  final int conversationsCount;
  final double averageSessionDuration;
  final Map<String, double> subjectScores;
}

class PeerBenchmarks {
  final double p25;    // 25th percentile
  final double p50;    // Median
  final double p75;    // 75th percentile
  final double p90;    // 90th percentile
  final double average;
  final int sampleSize;
}

class PercentileRanking {
  final double userValue;
  final double percentile;             // 0-100
  final String ranking;                // "Top 10%", "Above Average", etc.
  final String comparisonGroup;        // "Global", "Grade 10", "Math Students"
  final int usersAbove;
  final int usersBelow;
}

class PerformanceGap {
  final String subject;
  final double userScore;
  final double peerMedian;
  final double gap;                    // Difference
  final String gapType;                // "Ahead", "Behind"
  final List<String> recommendations;
}

class GrowthComparison {
  final double userGrowthRate;         // % improvement
  final double peerMedianGrowthRate;
  final String relativeGrowth;         // "Faster", "Similar", "Slower"
  final String growthLevel;            // "Excellent", "Good", "Needs Improvement"
}
```

#### 2. Comparative Analytics Service

**File:** `lib/services/analytics/comparative_analytics_service.dart`

**Key Methods:**
```dart
class ComparativeAnalyticsService {
  // Main Comparison
  Future<PeerComparison> generatePeerComparison(
    String userId,
    {String? gradeLevel, String? subject}
  );
  
  // Benchmarks (Privacy-Preserving)
  Future<PeerBenchmarks> _fetchGlobalBenchmarks(String metric);
  Future<PeerBenchmarks> _fetchGradeLevelBenchmarks(String gradeLevel);
  
  // Rankings
  Future<PercentileRanking> _calculatePercentile(
    double userValue,
    String metric,
    String comparisonGroup,
  );
  
  // Gap Analysis
  List<PerformanceGap> _identifyGaps(
    UserStats userStats,
    Map<String, PeerBenchmarks> benchmarks,
  );
  
  // Growth Analysis
  Future<GrowthComparison> _compareGrowthRates(String userId);
  
  // Privacy-Preserving Aggregation
  Future<Map<String, double>> _aggregateAnonymousStats(
    List<String> userIds,
    String metric,
  );
}
```

**Algorithms:**

1. **Percentile Calculation**
```dart
double calculatePercentile(double userValue, List<double> allValues) {
  allValues.sort();
  
  int countBelow = allValues.where((v) => v < userValue).length;
  int totalCount = allValues.length;
  
  double percentile = (countBelow / totalCount) * 100;
  
  return percentile;
}
```

2. **Privacy-Preserving Aggregation**
```dart
Future<PeerBenchmarks> _aggregateWithPrivacy(List<UserStats> stats) {
  // Require minimum sample size for privacy
  if (stats.length < 10) {
    throw Exception('Insufficient data for anonymous comparison');
  }
  
  // Add noise to protect individual privacy (differential privacy)
  List<double> scores = stats.map((s) => s.averageScore).toList();
  scores.sort();
  
  return PeerBenchmarks(
    p25: _percentile(scores, 0.25),
    p50: _percentile(scores, 0.50),
    p75: _percentile(scores, 0.75),
    p90: _percentile(scores, 0.90),
    average: scores.reduce((a, b) => a + b) / scores.length,
    sampleSize: stats.length,
  );
}
```

---

## 📊 Day 4: AI Study Recommendations

### 🎯 Objectives
1. Generate personalized study plans
2. Prioritize topics intelligently
3. Suggest optimal break times
4. Optimize review scheduling
5. Recommend resources (AI models, study materials)

### 📝 Implementation Details

#### 1. Study Recommendations Model

**File:** `lib/models/analytics/study_recommendations.dart`

```dart
class StudyRecommendations {
  // Study Plan
  final StudyPlan recommendedPlan;
  
  // Topic Prioritization
  final List<TopicPriority> topicPriorities;
  
  // Schedule Optimization
  final List<ScheduledStudySession> optimizedSchedule;
  
  // Break Recommendations
  final BreakSchedule breakSchedule;
  
  // Review Plan
  final ReviewPlan reviewPlan;
  
  // Resource Recommendations
  final List<ResourceRecommendation> resources;
  
  // Metadata
  final DateTime generatedAt;
  final String aiModel;                  // Which AI generated these
  final double confidenceScore;
}

class StudyPlan {
  final String planName;
  final int durationDays;
  final int dailyStudyMinutes;
  final List<DailyGoal> dailyGoals;
  final String planRationale;            // Why this plan?
}

class TopicPriority {
  final String topic;
  final int priority;                    // 1 = highest
  final String reason;                   // Why prioritize this?
  final int estimatedMinutes;
  final DateTime suggestedStartTime;
  final List<String> prerequisites;      // Study these first
}

class ScheduledStudySession {
  final DateTime startTime;
  final DateTime endTime;
  final String topic;
  final String activity;                 // "Study", "Practice", "Review"
  final String reasoning;
}

class BreakSchedule {
  final int studyBlockMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int blocksBeforeLongBreak;
  final List<String> breakActivities;    // Suggested activities
}

class ReviewPlan {
  final List<ReviewSession> upcomingReviews;
  final String reviewStrategy;           // "Spaced", "Massed", "Mixed"
  final Map<String, DateTime> nextReviewDates;
}

class ResourceRecommendation {
  final String resourceType;             // "AI Model", "Video", "Article", etc.
  final String resourceName;
  final String reason;                   // Why recommend this?
  final String url;                      // Optional link
  final double relevanceScore;
}
```

#### 2. AI Recommendation Service

**File:** `lib/services/analytics/ai_recommendation_service.dart`

**Key Methods:**
```dart
class AIRecommendationService {
  // Main Recommendation Engine
  Future<StudyRecommendations> generateRecommendations(
    String userId,
    {DateTime? targetDate}
  );
  
  // Study Plan Generation
  Future<StudyPlan> _createPersonalizedPlan(
    UserProfile profile,
    LearningPatterns patterns,
    List<Goal> goals,
  );
  
  // Topic Prioritization
  List<TopicPriority> _prioritizeTopics(
    List<Topic> topics,
    PerformanceForecast forecast,
    Map<String, ExamReadiness> exams,
  );
  
  // Schedule Optimization
  List<ScheduledStudySession> _optimizeSchedule(
    List<TopicPriority> priorities,
    LearningPatterns patterns,
  );
  
  // Break Schedule Calculation
  BreakSchedule _calculateOptimalBreaks(
    LearningPatterns patterns,
    double cognitiveLoad,
  );
  
  // Review Planning
  ReviewPlan _planReviews(
    List<Topic> masteredTopics,
    SpacedRepetitionData srData,
  );
  
  // Resource Matching
  List<ResourceRecommendation> _recommendResources(
    List<TopicPriority> priorities,
    UserPreferences preferences,
  );
  
  // AI-Powered Insights (using OpenAI/Claude)
  Future<String> _generateAIInsights(
    UserProfile profile,
    AnalyticsSummary analytics,
  );
}
```

**Algorithms:**

1. **Topic Prioritization Algorithm**
```dart
List<TopicPriority> _prioritizeTopics(
  List<Topic> topics,
  PerformanceForecast forecast,
  Map<String, ExamReadiness> exams,
) {
  List<TopicPriority> priorities = [];
  
  for (var topic in topics) {
    double priorityScore = 0;
    
    // Factor 1: Exam proximity (higher = more urgent)
    if (exams.containsKey(topic.subject)) {
      double urgency = 100 / (exams[topic.subject]!.daysUntilExam + 1);
      priorityScore += urgency * 0.4;
    }
    
    // Factor 2: Current performance (lower = needs work)
    double performanceGap = 100 - topic.currentScore;
    priorityScore += performanceGap * 0.3;
    
    // Factor 3: Difficulty (harder topics need more time)
    priorityScore += topic.difficulty * 0.2;
    
    // Factor 4: Prerequisites (dependencies)
    bool hasUnmetPrereqs = topic.prerequisites.any((p) => !p.completed);
    priorityScore += hasUnmetPrereqs ? 50 : 0;
    
    priorities.add(TopicPriority(
      topic: topic.name,
      priority: priorityScore.toInt(),
      reason: _generatePriorityReason(topic, priorityScore),
      estimatedMinutes: _estimateStudyTime(topic),
    ));
  }
  
  priorities.sort((a, b) => b.priority.compareTo(a.priority));
  
  return priorities;
}
```

2. **Optimal Break Calculation (Pomodoro-style)**
```dart
BreakSchedule _calculateOptimalBreaks(
  double averageSessionMinutes,
  double cognitiveLoad,
) {
  // Adjust break frequency based on cognitive load
  int studyBlock = 25; // Default Pomodoro
  
  if (cognitiveLoad > 70) {
    studyBlock = 20; // Shorter blocks for high load
  } else if (cognitiveLoad < 40) {
    studyBlock = 35; // Longer blocks for low load
  }
  
  return BreakSchedule(
    studyBlockMinutes: studyBlock,
    shortBreakMinutes: 5,
    longBreakMinutes: 15,
    blocksBeforeLongBreak: 4,
    breakActivities: [
      'Stretch',
      'Drink water',
      'Walk around',
      'Close eyes and rest',
    ],
  );
}
```

3. **AI-Powered Insight Generation**
```dart
Future<String> _generateAIInsights(UserAnalytics analytics) async {
  final prompt = '''
  Analyze this student's learning data and provide 3 actionable insights:
  
  Performance: ${analytics.averageScore}%
  Study time: ${analytics.totalMinutes} minutes/week
  Struggling subjects: ${analytics.weakSubjects.join(', ')}
  Strengths: ${analytics.strongSubjects.join(', ')}
  Learning velocity: ${analytics.topicsPerWeek} topics/week
  
  Provide specific, personalized recommendations.
  ''';
  
  // Use OpenAI API
  final response = await _openAIService.generateCompletion(prompt);
  
  return response;
}
```

---

## 📊 Day 5: Analytics API & Integration

### 🎯 Objectives
1. Create unified analytics API layer
2. Enhance analytics dashboard with new features
3. Add PDF report generation
4. Optimize mobile visualizations
5. Comprehensive testing and documentation

### 📝 Implementation Details

#### 1. Analytics API Service

**File:** `lib/services/analytics/analytics_api_service.dart`

**Purpose:** Unified access layer for all analytics

```dart
class AnalyticsAPIService {
  // Dependencies
  final AnalyticsService _baseAnalytics;
  final LearningPatternAnalyticsService _patternAnalytics;
  final PredictiveAnalyticsService _predictiveAnalytics;
  final ComparativeAnalyticsService _comparativeAnalytics;
  final AIRecommendationService _recommendationService;
  
  // Comprehensive Analytics Report
  Future<ComprehensiveAnalytics> getComprehensiveAnalytics(
    String userId,
    AnalyticsPeriod period,
  );
  
  // Specific Analytics
  Future<LearningPatterns> getLearningPatterns(String userId);
  Future<PerformanceForecast> getPerformanceForecast(String userId);
  Future<PeerComparison> getPeerComparison(String userId);
  Future<StudyRecommendations> getStudyRecommendations(String userId);
  
  // Export Functions
  Future<String> exportToPDF(ComprehensiveAnalytics analytics);
  Future<String> exportToCSV(ComprehensiveAnalytics analytics);
  Future<String> exportToJSON(ComprehensiveAnalytics analytics);
  
  // Caching
  Future<void> cacheAnalytics(String userId, ComprehensiveAnalytics data);
  Future<ComprehensiveAnalytics?> getCachedAnalytics(String userId);
  
  // Real-time Updates
  Stream<ComprehensiveAnalytics> watchAnalytics(String userId);
}

class ComprehensiveAnalytics {
  final UsageAnalytics usage;
  final LearningPatterns patterns;
  final PerformanceForecast forecast;
  final PeerComparison comparison;
  final StudyRecommendations recommendations;
  
  final DateTime generatedAt;
  final AnalyticsPeriod period;
}
```

#### 2. Enhanced Analytics Dashboard

**File:** `lib/screens/analytics/analytics_dashboard_screen.dart` (Enhanced)

**New Tabs:**
1. **Overview** (existing - enhanced)
2. **Learning Patterns** (NEW)
3. **Performance Forecast** (NEW)
4. **Peer Comparison** (NEW)
5. **Recommendations** (NEW)
6. **Trends** (existing)
7. **Conversations** (existing)

**New Features:**
- Multi-tab navigation
- Quick filters (period, subject)
- Export menu (PDF, CSV, JSON)
- Share analytics
- Print preview

#### 3. PDF Report Generation

**Enhanced:** `lib/services/message_export_service.dart`

**New Method:**
```dart
Future<String> generateAnalyticsPDFReport(
  ComprehensiveAnalytics analytics,
) async {
  final pdf = pw.Document();
  
  // Cover Page
  pdf.addPage(_buildCoverPage(analytics));
  
  // Executive Summary
  pdf.addPage(_buildExecutiveSummary(analytics));
  
  // Learning Patterns Section
  pdf.addPage(_buildPatternsSection(analytics.patterns));
  
  // Performance Forecast Section
  pdf.addPage(_buildForecastSection(analytics.forecast));
  
  // Peer Comparison Section
  pdf.addPage(_buildComparisonSection(analytics.comparison));
  
  // Recommendations Section
  pdf.addPage(_buildRecommendationsSection(analytics.recommendations));
  
  // Charts and Visualizations
  pdf.addPage(_buildChartsSection(analytics));
  
  return await _savePDF(pdf, 'Analytics_Report');
}
```

#### 4. Mobile-Optimized Widgets

**File:** `lib/widgets/analytics/analytics_summary_widget.dart`

**Responsive Widgets:**
- Collapsible sections
- Horizontal scrollable charts
- Card-based layouts
- Bottom sheet details
- Swipeable tabs

---

## 📦 Dependencies

### New Packages Needed

```yaml
dependencies:
  # Existing
  firebase_core: ^latest
  cloud_firestore: ^latest
  provider: ^6.1.0
  fl_chart: ^1.1.1
  
  # Potentially New (check if already added)
  intl: ^latest           # Date formatting
  collection: ^latest     # List utilities
```

### Services Used
- Firebase Firestore (existing)
- Firebase Cloud Functions (optional - for privacy-preserving aggregation)
- OpenAI API (existing - for AI insights)

---

## 🧪 Testing Strategy

### Unit Tests
```dart
// Pattern Analysis Tests
test('Should identify optimal study hour', () async {
  final service = LearningPatternAnalyticsService();
  final patterns = await service.analyzeLearningPatterns(testUserId, AnalyticsPeriod.month);
  expect(patterns.optimalStudyStartHour, inRange(6, 23));
});

// Prediction Tests
test('Should predict performance accurately', () async {
  final service = PredictiveAnalyticsService();
  final forecast = await service.predictPerformance(testUserId, 30);
  expect(forecast, inRange(0, 100));
});

// Privacy Tests
test('Should preserve privacy in peer comparison', () async {
  final service = ComparativeAnalyticsService();
  final comparison = await service.generatePeerComparison(testUserId);
  expect(comparison.privacyPreserved, isTrue);
  expect(comparison.totalPeersCompared, greaterThan(10));
});
```

### Integration Tests
- End-to-end analytics flow
- Dashboard rendering
- PDF export
- Real-time updates

---

## 📊 Success Metrics

### Week 4 Complete When:
- [ ] All 4 services implemented and tested
- [ ] All 4 models created with serialization
- [ ] Enhanced dashboard with 5 new tabs
- [ ] PDF export working
- [ ] 0 compilation errors
- [ ] Documentation complete

### Quality Checks:
- [ ] Services use proper error handling
- [ ] Privacy-preserving aggregation works
- [ ] AI recommendations are sensible
- [ ] Charts render correctly on mobile
- [ ] Export files are well-formatted

---

## 🎯 Getting Started

### Day 1 Begins With:
1. Create `lib/models/analytics/` directory
2. Create `lib/services/analytics/` directory
3. Implement `learning_patterns.dart` model
4. Build `learning_pattern_analytics_service.dart`
5. Test with existing conversation data

**Ready to start Day 1?** Just say "proceed with day 1"! 🚀

---

**Next:** [WEEK_4_DAY_1_LEARNING_PATTERNS_PLAN.md](will be created)

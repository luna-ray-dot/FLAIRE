# 📊 Week 4 Day 1: Learning Pattern Analytics - Implementation Guide

**Date:** November 12, 2025  
**Goal:** Understand HOW students learn best  
**Estimated Time:** 6-8 hours  
**Estimated Lines:** ~600 lines

---

## 🎯 Day 1 Objectives

By end of day, students will be able to:
1. ✅ See their optimal study times (when they perform best)
2. ✅ Track their learning velocity (topics mastered per week)
3. ✅ Monitor cognitive load (are they overwhelming themselves?)
4. ✅ View subject difficulty profiles
5. ✅ Receive personalized timing recommendations

---

## 📋 Implementation Checklist

### Phase 1: Data Models (90 minutes)
- [ ] Create `lib/models/analytics/` directory
- [ ] Implement `learning_patterns.dart` model
- [ ] Add JSON serialization (toMap/fromMap)
- [ ] Create supporting models (VelocityDataPoint, SubjectDifficulty)

### Phase 2: Analytics Service (180 minutes)
- [ ] Create `lib/services/analytics/` directory
- [ ] Implement `learning_pattern_analytics_service.dart`
- [ ] Write time analysis methods
- [ ] Write velocity tracking methods
- [ ] Write cognitive load calculation
- [ ] Write subject difficulty analysis
- [ ] Add recommendation generation

### Phase 3: Visualization Widgets (120 minutes)
- [ ] Create `lib/widgets/analytics/` directory
- [ ] Build hourly performance heatmap
- [ ] Build velocity trend chart
- [ ] Build cognitive load gauge
- [ ] Build subject difficulty bars

### Phase 4: Screen Integration (90 minutes)
- [ ] Create `lib/screens/analytics/learning_insights_screen.dart`
- [ ] Design layout with sections
- [ ] Integrate widgets
- [ ] Add loading states
- [ ] Add error handling

### Phase 5: Testing & Polish (60 minutes)
- [ ] Test with sample data
- [ ] Verify calculations
- [ ] Check UI responsiveness
- [ ] Fix any compilation errors
- [ ] Create documentation

---

## 📝 Implementation Details

### Phase 1: Create Learning Patterns Model

**File:** `lib/models/analytics/learning_patterns.dart`

```dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents learning pattern analysis data
class LearningPatterns {
  // Study Time Analysis
  final Map<int, double> hourlyStudyDistribution;  // Hour (0-23) -> % of study time
  final Map<String, int> dayOfWeekDistribution;    // Day name -> minutes
  final double averageSessionDuration;             // minutes
  final int totalSessions;
  
  // Performance by Time
  final Map<int, double> performanceByHour;        // Hour -> success rate (0-1)
  final int optimalStudyStartHour;                 // Best hour to start studying
  final int optimalStudyEndHour;                   // When performance drops
  
  // Learning Velocity
  final Map<String, double> topicMasteryRate;      // Subject -> topics/week
  final double overallLearningVelocity;            // topics mastered per week
  final List<VelocityDataPoint> velocityTrend;     // Historical trend data
  
  // Cognitive Load Indicators
  final double averageTokensPerSession;
  final double averageMessagesPerSession;
  final double cognitiveLoadScore;                 // 0-100 (higher = more cognitive load)
  final List<String> overloadRiskPeriods;          // ISO timestamps of high load sessions
  
  // Subject Difficulty Profile
  final Map<String, SubjectDifficulty> subjectProfiles;
  
  // Recommendations
  final List<String> timingRecommendations;
  final List<String> paceRecommendations;
  
  // Metadata
  final DateTime analyzedAt;
  final int dataPointsAnalyzed;
  final String userId;

  LearningPatterns({
    required this.hourlyStudyDistribution,
    required this.dayOfWeekDistribution,
    required this.averageSessionDuration,
    required this.totalSessions,
    required this.performanceByHour,
    required this.optimalStudyStartHour,
    required this.optimalStudyEndHour,
    required this.topicMasteryRate,
    required this.overallLearningVelocity,
    required this.velocityTrend,
    required this.averageTokensPerSession,
    required this.averageMessagesPerSession,
    required this.cognitiveLoadScore,
    required this.overloadRiskPeriods,
    required this.subjectProfiles,
    required this.timingRecommendations,
    required this.paceRecommendations,
    required this.analyzedAt,
    required this.dataPointsAnalyzed,
    required this.userId,
  });

  // JSON Serialization
  Map<String, dynamic> toMap() {
    return {
      'hourlyStudyDistribution': hourlyStudyDistribution,
      'dayOfWeekDistribution': dayOfWeekDistribution,
      'averageSessionDuration': averageSessionDuration,
      'totalSessions': totalSessions,
      'performanceByHour': performanceByHour,
      'optimalStudyStartHour': optimalStudyStartHour,
      'optimalStudyEndHour': optimalStudyEndHour,
      'topicMasteryRate': topicMasteryRate,
      'overallLearningVelocity': overallLearningVelocity,
      'velocityTrend': velocityTrend.map((v) => v.toMap()).toList(),
      'averageTokensPerSession': averageTokensPerSession,
      'averageMessagesPerSession': averageMessagesPerSession,
      'cognitiveLoadScore': cognitiveLoadScore,
      'overloadRiskPeriods': overloadRiskPeriods,
      'subjectProfiles': subjectProfiles.map((k, v) => MapEntry(k, v.toMap())),
      'timingRecommendations': timingRecommendations,
      'paceRecommendations': paceRecommendations,
      'analyzedAt': Timestamp.fromDate(analyzedAt),
      'dataPointsAnalyzed': dataPointsAnalyzed,
      'userId': userId,
    };
  }

  factory LearningPatterns.fromMap(Map<String, dynamic> map) {
    return LearningPatterns(
      hourlyStudyDistribution: Map<int, double>.from(
        map['hourlyStudyDistribution']?.map((k, v) => MapEntry(int.parse(k.toString()), v.toDouble())) ?? {},
      ),
      dayOfWeekDistribution: Map<String, int>.from(map['dayOfWeekDistribution'] ?? {}),
      averageSessionDuration: map['averageSessionDuration']?.toDouble() ?? 0.0,
      totalSessions: map['totalSessions'] ?? 0,
      performanceByHour: Map<int, double>.from(
        map['performanceByHour']?.map((k, v) => MapEntry(int.parse(k.toString()), v.toDouble())) ?? {},
      ),
      optimalStudyStartHour: map['optimalStudyStartHour'] ?? 9,
      optimalStudyEndHour: map['optimalStudyEndHour'] ?? 17,
      topicMasteryRate: Map<String, double>.from(
        map['topicMasteryRate']?.map((k, v) => MapEntry(k, v.toDouble())) ?? {},
      ),
      overallLearningVelocity: map['overallLearningVelocity']?.toDouble() ?? 0.0,
      velocityTrend: (map['velocityTrend'] as List<dynamic>?)
          ?.map((v) => VelocityDataPoint.fromMap(v))
          .toList() ?? [],
      averageTokensPerSession: map['averageTokensPerSession']?.toDouble() ?? 0.0,
      averageMessagesPerSession: map['averageMessagesPerSession']?.toDouble() ?? 0.0,
      cognitiveLoadScore: map['cognitiveLoadScore']?.toDouble() ?? 0.0,
      overloadRiskPeriods: List<String>.from(map['overloadRiskPeriods'] ?? []),
      subjectProfiles: (map['subjectProfiles'] as Map<String, dynamic>?)
          ?.map((k, v) => MapEntry(k, SubjectDifficulty.fromMap(v))) ?? {},
      timingRecommendations: List<String>.from(map['timingRecommendations'] ?? []),
      paceRecommendations: List<String>.from(map['paceRecommendations'] ?? []),
      analyzedAt: (map['analyzedAt'] as Timestamp).toDate(),
      dataPointsAnalyzed: map['dataPointsAnalyzed'] ?? 0,
      userId: map['userId'] ?? '',
    );
  }

  // Computed Properties
  String get cognitiveLoadLevel {
    if (cognitiveLoadScore >= 80) return 'Very High';
    if (cognitiveLoadScore >= 60) return 'High';
    if (cognitiveLoadScore >= 40) return 'Moderate';
    if (cognitiveLoadScore >= 20) return 'Low';
    return 'Very Low';
  }

  String get velocityLevel {
    if (overallLearningVelocity >= 10) return 'Excellent';
    if (overallLearningVelocity >= 7) return 'Good';
    if (overallLearningVelocity >= 4) return 'Average';
    if (overallLearningVelocity >= 2) return 'Below Average';
    return 'Needs Improvement';
  }

  bool get hasOptimalTimeData => performanceByHour.isNotEmpty;
  bool get hasVelocityData => velocityTrend.isNotEmpty;
  bool get hasSubjectData => subjectProfiles.isNotEmpty;
}

/// Represents a single data point in the learning velocity trend
class VelocityDataPoint {
  final DateTime date;
  final double topicsMastered;
  final int studyMinutes;
  final double velocity;  // topics per hour

  VelocityDataPoint({
    required this.date,
    required this.topicsMastered,
    required this.studyMinutes,
    required this.velocity,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'topicsMastered': topicsMastered,
      'studyMinutes': studyMinutes,
      'velocity': velocity,
    };
  }

  factory VelocityDataPoint.fromMap(Map<String, dynamic> map) {
    return VelocityDataPoint(
      date: (map['date'] as Timestamp).toDate(),
      topicsMastered: map['topicsMastered']?.toDouble() ?? 0.0,
      studyMinutes: map['studyMinutes'] ?? 0,
      velocity: map['velocity']?.toDouble() ?? 0.0,
    );
  }
}

/// Represents difficulty profile for a subject
class SubjectDifficulty {
  final String subject;
  final double difficultyScore;          // 0-100 (higher = more difficult)
  final double averageTimePerTopic;      // minutes
  final double successRate;              // 0-1
  final int attemptsBeforeMastery;
  final String difficultyLevel;          // "Easy", "Medium", "Hard", "Very Hard"

  SubjectDifficulty({
    required this.subject,
    required this.difficultyScore,
    required this.averageTimePerTopic,
    required this.successRate,
    required this.attemptsBeforeMastery,
    required this.difficultyLevel,
  });

  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'difficultyScore': difficultyScore,
      'averageTimePerTopic': averageTimePerTopic,
      'successRate': successRate,
      'attemptsBeforeMastery': attemptsBeforeMastery,
      'difficultyLevel': difficultyLevel,
    };
  }

  factory SubjectDifficulty.fromMap(Map<String, dynamic> map) {
    return SubjectDifficulty(
      subject: map['subject'] ?? '',
      difficultyScore: map['difficultyScore']?.toDouble() ?? 0.0,
      averageTimePerTopic: map['averageTimePerTopic']?.toDouble() ?? 0.0,
      successRate: map['successRate']?.toDouble() ?? 0.0,
      attemptsBeforeMastery: map['attemptsBeforeMastery'] ?? 0,
      difficultyLevel: map['difficultyLevel'] ?? 'Unknown',
    );
  }

  // Helper method to determine difficulty level from score
  static String getDifficultyLevel(double score) {
    if (score >= 75) return 'Very Hard';
    if (score >= 50) return 'Hard';
    if (score >= 25) return 'Medium';
    return 'Easy';
  }
}
```

---

### Phase 2: Create Learning Pattern Analytics Service

**File:** `lib/services/analytics/learning_pattern_analytics_service.dart`

This is a large file (~300 lines), so I'll provide the structure and key methods:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logger/logger.dart';
import '../../models/analytics/learning_patterns.dart';
import '../../models/conversation.dart';
import '../../models/chat_message.dart';

class LearningPatternAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Logger _logger = Logger();

  /// Main method: Analyze learning patterns for a user
  Future<LearningPatterns> analyzeLearningPatterns(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      _logger.i('Analyzing learning patterns for user: $userId');

      // Set default date range if not provided
      endDate ??= DateTime.now();
      startDate ??= endDate.subtract(const Duration(days: 30));

      // Fetch conversations in date range
      final conversations = await _fetchConversations(userId, startDate, endDate);
      
      if (conversations.isEmpty) {
        return _createEmptyPatterns(userId);
      }

      // Fetch all messages for these conversations
      final allMessages = await _fetchAllMessages(conversations);

      // Perform various analyses
      final hourlyDistribution = _analyzeHourlyDistribution(conversations);
      final dayDistribution = _analyzeDayOfWeekDistribution(conversations);
      final performanceByHour = _analyzePerformanceByHour(conversations, allMessages);
      final optimalHours = _findOptimalStudyHours(performanceByHour);
      final velocity = await _calculateLearningVelocity(userId, conversations);
      final velocityTrend = await _buildVelocityTrend(userId, startDate, endDate);
      final cognitiveLoad = _calculateCognitiveLoad(conversations, allMessages);
      final overloadPeriods = _identifyOverloadPeriods(conversations, allMessages);
      final subjectProfiles = _analyzeSubjectDifficulty(conversations);
      
      // Generate recommendations
      final timingRecs = _generateTimingRecommendations(performanceByHour, optimalHours);
      final paceRecs = _generatePaceRecommendations(velocity, cognitiveLoad);

      // Build final model
      return LearningPatterns(
        hourlyStudyDistribution: hourlyDistribution,
        dayOfWeekDistribution: dayDistribution,
        averageSessionDuration: _calculateAverageSessionDuration(conversations),
        totalSessions: conversations.length,
        performanceByHour: performanceByHour,
        optimalStudyStartHour: optimalHours['start']!,
        optimalStudyEndHour: optimalHours['end']!,
        topicMasteryRate: {},  // TODO: Implement if topic tracking exists
        overallLearningVelocity: velocity,
        velocityTrend: velocityTrend,
        averageTokensPerSession: _calculateAverageTokens(conversations),
        averageMessagesPerSession: _calculateAverageMessages(allMessages, conversations.length),
        cognitiveLoadScore: cognitiveLoad,
        overloadRiskPeriods: overloadPeriods,
        subjectProfiles: subjectProfiles,
        timingRecommendations: timingRecs,
        paceRecommendations: paceRecs,
        analyzedAt: DateTime.now(),
        dataPointsAnalyzed: conversations.length,
        userId: userId,
      );
    } catch (e, stackTrace) {
      _logger.e('Error analyzing learning patterns', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Helper methods below...
  
  Future<List<Conversation>> _fetchConversations(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    // Implementation
  }
  
  Map<int, double> _analyzeHourlyDistribution(List<Conversation> conversations) {
    // Implementation
  }
  
  // ... more methods
}
```

Would you like me to:
1. **Continue with the complete service implementation** (all ~300 lines)
2. **Move to Phase 3 (widgets)** and come back to service details
3. **Start implementing Phase 1 files right now**

Just say which option you prefer, or say **"continue day 1"** and I'll implement everything step by step! 🚀


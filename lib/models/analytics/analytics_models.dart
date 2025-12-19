/// Analytics models for comprehensive learning tracking
library;

/// Study metrics tracking study time, streaks, and focus
class StudyMetrics {
  final String userId;
  final int totalMinutesStudied;
  final int currentStreak; // days
  final int longestStreak; // days
  final double averageFocusScore; // 0.0 - 1.0
  final Map<String, int> timeBySubject; // subject ID -> minutes
  final Map<String, int> timeByCategory; // category -> minutes
  final DateTime lastStudySession;
  final List<StudySession> recentSessions;
  final int totalSessions;
  final double averageSessionDuration; // minutes

  StudyMetrics({
    required this.userId,
    this.totalMinutesStudied = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.averageFocusScore = 0.0,
    this.timeBySubject = const {},
    this.timeByCategory = const {},
    DateTime? lastStudySession,
    this.recentSessions = const [],
    this.totalSessions = 0,
    this.averageSessionDuration = 0.0,
  }) : lastStudySession = lastStudySession ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'totalMinutesStudied': totalMinutesStudied,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'averageFocusScore': averageFocusScore,
      'timeBySubject': timeBySubject,
      'timeByCategory': timeByCategory,
      'lastStudySession': lastStudySession.toIso8601String(),
      'recentSessions': recentSessions.map((s) => s.toMap()).toList(),
      'totalSessions': totalSessions,
      'averageSessionDuration': averageSessionDuration,
    };
  }

  factory StudyMetrics.fromMap(Map<String, dynamic> map) {
    return StudyMetrics(
      userId: map['userId'] ?? '',
      totalMinutesStudied: map['totalMinutesStudied'] ?? 0,
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      averageFocusScore: (map['averageFocusScore'] ?? 0.0).toDouble(),
      timeBySubject: Map<String, int>.from(map['timeBySubject'] ?? {}),
      timeByCategory: Map<String, int>.from(map['timeByCategory'] ?? {}),
      lastStudySession: DateTime.parse(map['lastStudySession']),
      recentSessions: (map['recentSessions'] as List<dynamic>?)
              ?.map((s) => StudySession.fromMap(s))
              .toList() ??
          [],
      totalSessions: map['totalSessions'] ?? 0,
      averageSessionDuration: (map['averageSessionDuration'] ?? 0.0).toDouble(),
    );
  }
}

class StudySession {
  final String id;
  final String userId;
  final String subjectId;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;
  final double focusScore;
  final List<String> topicsStudied;
  final int cardsReviewed;
  final int questionsAnswered;

  StudySession({
    required this.id,
    required this.userId,
    required this.subjectId,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.focusScore = 1.0,
    this.topicsStudied = const [],
    this.cardsReviewed = 0,
    this.questionsAnswered = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'subjectId': subjectId,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'durationMinutes': durationMinutes,
      'focusScore': focusScore,
      'topicsStudied': topicsStudied,
      'cardsReviewed': cardsReviewed,
      'questionsAnswered': questionsAnswered,
    };
  }

  factory StudySession.fromMap(Map<String, dynamic> map) {
    return StudySession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      subjectId: map['subjectId'] ?? '',
      startTime: DateTime.parse(map['startTime']),
      endTime: DateTime.parse(map['endTime']),
      durationMinutes: map['durationMinutes'] ?? 0,
      focusScore: (map['focusScore'] ?? 1.0).toDouble(),
      topicsStudied: List<String>.from(map['topicsStudied'] ?? []),
      cardsReviewed: map['cardsReviewed'] ?? 0,
      questionsAnswered: map['questionsAnswered'] ?? 0,
    );
  }
}

/// Performance metrics tracking mastery and scores
class PerformanceMetrics {
  final String userId;
  final Map<String, double> subjectMastery; // subject ID -> 0.0-1.0
  final Map<String, double> topicMastery; // topic -> 0.0-1.0
  final double overallMastery;
  final int totalFlashcardsReviewed;
  final double flashcardAccuracy;
  final int totalQuizzesCompleted;
  final double averageQuizScore;
  final List<int> weeklyScores; // last 12 weeks
  final Map<String, int> weakAreas; // topic -> error count
  final Map<String, int> strongAreas; // topic -> success count
  final double improvementRate; // % improvement over time

  PerformanceMetrics({
    required this.userId,
    this.subjectMastery = const {},
    this.topicMastery = const {},
    this.overallMastery = 0.0,
    this.totalFlashcardsReviewed = 0,
    this.flashcardAccuracy = 0.0,
    this.totalQuizzesCompleted = 0,
    this.averageQuizScore = 0.0,
    this.weeklyScores = const [],
    this.weakAreas = const {},
    this.strongAreas = const {},
    this.improvementRate = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subjectMastery': subjectMastery,
      'topicMastery': topicMastery,
      'overallMastery': overallMastery,
      'totalFlashcardsReviewed': totalFlashcardsReviewed,
      'flashcardAccuracy': flashcardAccuracy,
      'totalQuizzesCompleted': totalQuizzesCompleted,
      'averageQuizScore': averageQuizScore,
      'weeklyScores': weeklyScores,
      'weakAreas': weakAreas,
      'strongAreas': strongAreas,
      'improvementRate': improvementRate,
    };
  }

  factory PerformanceMetrics.fromMap(Map<String, dynamic> map) {
    return PerformanceMetrics(
      userId: map['userId'] ?? '',
      subjectMastery: Map<String, double>.from(map['subjectMastery'] ?? {}),
      topicMastery: Map<String, double>.from(map['topicMastery'] ?? {}),
      overallMastery: (map['overallMastery'] ?? 0.0).toDouble(),
      totalFlashcardsReviewed: map['totalFlashcardsReviewed'] ?? 0,
      flashcardAccuracy: (map['flashcardAccuracy'] ?? 0.0).toDouble(),
      totalQuizzesCompleted: map['totalQuizzesCompleted'] ?? 0,
      averageQuizScore: (map['averageQuizScore'] ?? 0.0).toDouble(),
      weeklyScores: List<int>.from(map['weeklyScores'] ?? []),
      weakAreas: Map<String, int>.from(map['weakAreas'] ?? {}),
      strongAreas: Map<String, int>.from(map['strongAreas'] ?? {}),
      improvementRate: (map['improvementRate'] ?? 0.0).toDouble(),
    );
  }
}

/// Engagement metrics tracking social and collaborative learning
class EngagementMetrics {
  final String userId;
  final int messagesSent;
  final int groupsJoined;
  final int helpfulVotesReceived;
  final int questionsAsked;
  final int answersProvided;
  final int flashcardsCreated;
  final int flashcardsShared;
  final int studyGroupsCreated;
  final double collaborationScore; // 0.0-1.0
  final int friendsCount;
  final List<String> activeDays; // ISO date strings of active days
  final double socialLearningIndex; // 0.0-1.0

  EngagementMetrics({
    required this.userId,
    this.messagesSent = 0,
    this.groupsJoined = 0,
    this.helpfulVotesReceived = 0,
    this.questionsAsked = 0,
    this.answersProvided = 0,
    this.flashcardsCreated = 0,
    this.flashcardsShared = 0,
    this.studyGroupsCreated = 0,
    this.collaborationScore = 0.0,
    this.friendsCount = 0,
    this.activeDays = const [],
    this.socialLearningIndex = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'messagesSent': messagesSent,
      'groupsJoined': groupsJoined,
      'helpfulVotesReceived': helpfulVotesReceived,
      'questionsAsked': questionsAsked,
      'answersProvided': answersProvided,
      'flashcardsCreated': flashcardsCreated,
      'flashcardsShared': flashcardsShared,
      'studyGroupsCreated': studyGroupsCreated,
      'collaborationScore': collaborationScore,
      'friendsCount': friendsCount,
      'activeDays': activeDays,
      'socialLearningIndex': socialLearningIndex,
    };
  }

  factory EngagementMetrics.fromMap(Map<String, dynamic> map) {
    return EngagementMetrics(
      userId: map['userId'] ?? '',
      messagesSent: map['messagesSent'] ?? 0,
      groupsJoined: map['groupsJoined'] ?? 0,
      helpfulVotesReceived: map['helpfulVotesReceived'] ?? 0,
      questionsAsked: map['questionsAsked'] ?? 0,
      answersProvided: map['answersProvided'] ?? 0,
      flashcardsCreated: map['flashcardsCreated'] ?? 0,
      flashcardsShared: map['flashcardsShared'] ?? 0,
      studyGroupsCreated: map['studyGroupsCreated'] ?? 0,
      collaborationScore: (map['collaborationScore'] ?? 0.0).toDouble(),
      friendsCount: map['friendsCount'] ?? 0,
      activeDays: List<String>.from(map['activeDays'] ?? []),
      socialLearningIndex: (map['socialLearningIndex'] ?? 0.0).toDouble(),
    );
  }
}

/// Predictive analytics and AI insights
class PredictiveMetrics {
  final String userId;
  final Map<String, double>
      examPredictions; // exam/subject -> predicted score 0.0-1.0
  final double burnoutRisk; // 0.0-1.0
  final List<String> recommendedSubjects; // subject IDs
  final String optimalStudyTime; // e.g., "morning", "afternoon", "evening"
  final int recommendedDailyMinutes;
  final Map<String, double>
      retentionPredictions; // topic -> predicted retention 0.0-1.0
  final List<String> suggestedBreaks; // time strings
  final double motivationIndex; // 0.0-1.0
  final Map<String, String> learningStyleRecommendations; // subject -> style

  PredictiveMetrics({
    required this.userId,
    this.examPredictions = const {},
    this.burnoutRisk = 0.0,
    this.recommendedSubjects = const [],
    this.optimalStudyTime = 'morning',
    this.recommendedDailyMinutes = 60,
    this.retentionPredictions = const {},
    this.suggestedBreaks = const [],
    this.motivationIndex = 0.5,
    this.learningStyleRecommendations = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'examPredictions': examPredictions,
      'burnoutRisk': burnoutRisk,
      'recommendedSubjects': recommendedSubjects,
      'optimalStudyTime': optimalStudyTime,
      'recommendedDailyMinutes': recommendedDailyMinutes,
      'retentionPredictions': retentionPredictions,
      'suggestedBreaks': suggestedBreaks,
      'motivationIndex': motivationIndex,
      'learningStyleRecommendations': learningStyleRecommendations,
    };
  }

  factory PredictiveMetrics.fromMap(Map<String, dynamic> map) {
    return PredictiveMetrics(
      userId: map['userId'] ?? '',
      examPredictions: Map<String, double>.from(map['examPredictions'] ?? {}),
      burnoutRisk: (map['burnoutRisk'] ?? 0.0).toDouble(),
      recommendedSubjects: List<String>.from(map['recommendedSubjects'] ?? []),
      optimalStudyTime: map['optimalStudyTime'] ?? 'morning',
      recommendedDailyMinutes: map['recommendedDailyMinutes'] ?? 60,
      retentionPredictions:
          Map<String, double>.from(map['retentionPredictions'] ?? {}),
      suggestedBreaks: List<String>.from(map['suggestedBreaks'] ?? []),
      motivationIndex: (map['motivationIndex'] ?? 0.5).toDouble(),
      learningStyleRecommendations:
          Map<String, String>.from(map['learningStyleRecommendations'] ?? {}),
    );
  }
}

/// AI-generated insights
class AIInsight {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String
      category; // 'study_pattern', 'performance', 'health', 'prediction', 'recommendation'
  final int priority; // 1-5 (5 = critical)
  final DateTime createdAt;
  final bool isRead;
  final String? actionable; // Suggested action
  final Map<String, dynamic> data; // Supporting data

  AIInsight({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    this.priority = 3,
    DateTime? createdAt,
    this.isRead = false,
    this.actionable,
    this.data = const {},
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'category': category,
      'priority': priority,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'actionable': actionable,
      'data': data,
    };
  }

  factory AIInsight.fromMap(Map<String, dynamic> map) {
    return AIInsight(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? 'study_pattern',
      priority: map['priority'] ?? 3,
      createdAt: DateTime.parse(map['createdAt']),
      isRead: map['isRead'] ?? false,
      actionable: map['actionable'],
      data: Map<String, dynamic>.from(map['data'] ?? {}),
    );
  }
}

// ============================================================================
// MARKETPLACE ANALYTICS BASE MODELS
// ============================================================================

/// Time range for analytics queries
class AnalyticsDateRange {
  final DateTime start;
  final DateTime end;

  const AnalyticsDateRange({
    required this.start,
    required this.end,
  });

  /// Get duration in days
  int get durationInDays => end.difference(start).inDays;

  /// Check if date is in range
  bool contains(DateTime date) {
    return date.isAfter(start) && date.isBefore(end);
  }

  /// Predefined date ranges
  static AnalyticsDateRange today() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return AnalyticsDateRange(start: startOfDay, end: now);
  }

  static AnalyticsDateRange yesterday() {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final startOfDay = DateTime(yesterday.year, yesterday.month, yesterday.day);
    final endOfDay =
        DateTime(yesterday.year, yesterday.month, yesterday.day, 23, 59, 59);
    return AnalyticsDateRange(start: startOfDay, end: endOfDay);
  }

  static AnalyticsDateRange last7Days() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final sevenDaysAgo = startOfDay.subtract(const Duration(days: 7));
    return AnalyticsDateRange(start: sevenDaysAgo, end: now);
  }

  static AnalyticsDateRange last30Days() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final thirtyDaysAgo = startOfDay.subtract(const Duration(days: 30));
    return AnalyticsDateRange(start: thirtyDaysAgo, end: now);
  }

  static AnalyticsDateRange thisMonth() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    return AnalyticsDateRange(start: startOfMonth, end: now);
  }

  static AnalyticsDateRange lastMonth() {
    final now = DateTime.now();
    final firstDayOfLastMonth = DateTime(now.year, now.month - 1, 1);
    final lastDayOfLastMonth = DateTime(now.year, now.month, 0, 23, 59, 59);
    return AnalyticsDateRange(
        start: firstDayOfLastMonth, end: lastDayOfLastMonth);
  }

  static AnalyticsDateRange last90Days() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final ninetyDaysAgo = startOfDay.subtract(const Duration(days: 90));
    return AnalyticsDateRange(start: ninetyDaysAgo, end: now);
  }

  static AnalyticsDateRange thisYear() {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    return AnalyticsDateRange(start: startOfYear, end: now);
  }

  static AnalyticsDateRange custom(DateTime start, DateTime end) {
    return AnalyticsDateRange(start: start, end: end);
  }

  Map<String, dynamic> toMap() {
    return {
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
    };
  }

  factory AnalyticsDateRange.fromMap(Map<String, dynamic> map) {
    return AnalyticsDateRange(
      start: DateTime.parse(map['start']),
      end: DateTime.parse(map['end']),
    );
  }
}

/// Time series data point
class TimeSeriesDataPoint {
  final DateTime timestamp;
  final double value;
  final Map<String, dynamic>? metadata;

  const TimeSeriesDataPoint({
    required this.timestamp,
    required this.value,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'value': value,
      if (metadata != null) 'metadata': metadata,
    };
  }

  factory TimeSeriesDataPoint.fromMap(Map<String, dynamic> map) {
    return TimeSeriesDataPoint(
      timestamp: DateTime.parse(map['timestamp']),
      value: (map['value'] as num).toDouble(),
      metadata: map['metadata'],
    );
  }
}

/// Chart data for visualizations
class ChartData {
  final String label;
  final double value;
  final String? color;
  final Map<String, dynamic>? metadata;

  const ChartData({
    required this.label,
    required this.value,
    this.color,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'value': value,
      if (color != null) 'color': color,
      if (metadata != null) 'metadata': metadata,
    };
  }

  factory ChartData.fromMap(Map<String, dynamic> map) {
    return ChartData(
      label: map['label'],
      value: (map['value'] as num).toDouble(),
      color: map['color'],
      metadata: map['metadata'],
    );
  }
}

/// Metric with trend comparison
class MetricWithTrend {
  final String name;
  final double currentValue;
  final double previousValue;
  final String unit;
  final bool isPercentage;

  const MetricWithTrend({
    required this.name,
    required this.currentValue,
    required this.previousValue,
    required this.unit,
    this.isPercentage = false,
  });

  /// Calculate percentage change
  double get percentageChange {
    if (previousValue == 0) return currentValue > 0 ? 100.0 : 0.0;
    return ((currentValue - previousValue) / previousValue) * 100;
  }

  /// Check if trending up
  bool get isTrendingUp => currentValue > previousValue;

  /// Check if trending down
  bool get isTrendingDown => currentValue < previousValue;

  /// Check if no change
  bool get isFlat => currentValue == previousValue;

  /// Get trend icon
  String get trendIcon {
    if (isTrendingUp) return '↑';
    if (isTrendingDown) return '↓';
    return '→';
  }

  /// Get formatted value
  String get formattedCurrent {
    if (isPercentage) return '${currentValue.toStringAsFixed(1)}%';
    return '${currentValue.toStringAsFixed(0)} $unit';
  }

  /// Get formatted change
  String get formattedChange {
    final change = percentageChange.abs();
    final sign = percentageChange >= 0 ? '+' : '-';
    return '$sign${change.toStringAsFixed(1)}%';
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'currentValue': currentValue,
      'previousValue': previousValue,
      'unit': unit,
      'isPercentage': isPercentage,
    };
  }

  factory MetricWithTrend.fromMap(Map<String, dynamic> map) {
    return MetricWithTrend(
      name: map['name'],
      currentValue: (map['currentValue'] as num).toDouble(),
      previousValue: (map['previousValue'] as num).toDouble(),
      unit: map['unit'],
      isPercentage: map['isPercentage'] ?? false,
    );
  }
}

/// Top performer item
class TopPerformer {
  final String id;
  final String title;
  final String? imageUrl;
  final double value;
  final String metric; // e.g., 'revenue', 'sales', 'views'
  final int rank;
  final Map<String, dynamic>? details;

  const TopPerformer({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.value,
    required this.metric,
    required this.rank,
    this.details,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'value': value,
      'metric': metric,
      'rank': rank,
      if (details != null) 'details': details,
    };
  }

  factory TopPerformer.fromMap(Map<String, dynamic> map) {
    return TopPerformer(
      id: map['id'],
      title: map['title'],
      imageUrl: map['imageUrl'],
      value: (map['value'] as num).toDouble(),
      metric: map['metric'],
      rank: map['rank'],
      details: map['details'],
    );
  }
}

/// Percentage distribution
class PercentageDistribution {
  final String category;
  final double percentage;
  final double value;
  final int count;

  const PercentageDistribution({
    required this.category,
    required this.percentage,
    required this.value,
    required this.count,
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'percentage': percentage,
      'value': value,
      'count': count,
    };
  }

  factory PercentageDistribution.fromMap(Map<String, dynamic> map) {
    return PercentageDistribution(
      category: map['category'],
      percentage: (map['percentage'] as num).toDouble(),
      value: (map['value'] as num).toDouble(),
      count: map['count'],
    );
  }
}

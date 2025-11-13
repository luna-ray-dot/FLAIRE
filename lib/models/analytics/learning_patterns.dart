import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents learning pattern analysis data
class LearningPatterns {
  // Study Time Analysis
  final Map<int, double>
      hourlyStudyDistribution; // Hour (0-23) -> % of study time
  final Map<String, int> dayOfWeekDistribution; // Day name -> minutes
  final double averageSessionDuration; // minutes
  final int totalSessions;

  // Performance by Time
  final Map<int, double> performanceByHour; // Hour -> success rate (0-1)
  final int optimalStudyStartHour; // Best hour to start studying
  final int optimalStudyEndHour; // When performance drops

  // Learning Velocity
  final Map<String, double> topicMasteryRate; // Subject -> topics/week
  final double overallLearningVelocity; // topics mastered per week
  final List<VelocityDataPoint> velocityTrend; // Historical trend data

  // Cognitive Load Indicators
  final double averageTokensPerSession;
  final double averageMessagesPerSession;
  final double cognitiveLoadScore; // 0-100 (higher = more cognitive load)
  final List<String>
      overloadRiskPeriods; // ISO timestamps of high load sessions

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
      'hourlyStudyDistribution': hourlyStudyDistribution.map(
        (k, v) => MapEntry(k.toString(), v),
      ),
      'dayOfWeekDistribution': dayOfWeekDistribution,
      'averageSessionDuration': averageSessionDuration,
      'totalSessions': totalSessions,
      'performanceByHour': performanceByHour.map(
        (k, v) => MapEntry(k.toString(), v),
      ),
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
      hourlyStudyDistribution: (map['hourlyStudyDistribution']
                  as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(int.parse(k), (v as num).toDouble())) ??
          {},
      dayOfWeekDistribution:
          (map['dayOfWeekDistribution'] as Map<String, dynamic>?)
                  ?.map((k, v) => MapEntry(k, v as int)) ??
              {},
      averageSessionDuration:
          (map['averageSessionDuration'] as num?)?.toDouble() ?? 0.0,
      totalSessions: map['totalSessions'] as int? ?? 0,
      performanceByHour: (map['performanceByHour'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(int.parse(k), (v as num).toDouble())) ??
          {},
      optimalStudyStartHour: map['optimalStudyStartHour'] as int? ?? 9,
      optimalStudyEndHour: map['optimalStudyEndHour'] as int? ?? 17,
      topicMasteryRate: (map['topicMasteryRate'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, (v as num).toDouble())) ??
          {},
      overallLearningVelocity:
          (map['overallLearningVelocity'] as num?)?.toDouble() ?? 0.0,
      velocityTrend: (map['velocityTrend'] as List<dynamic>?)
              ?.map((v) => VelocityDataPoint.fromMap(v as Map<String, dynamic>))
              .toList() ??
          [],
      averageTokensPerSession:
          (map['averageTokensPerSession'] as num?)?.toDouble() ?? 0.0,
      averageMessagesPerSession:
          (map['averageMessagesPerSession'] as num?)?.toDouble() ?? 0.0,
      cognitiveLoadScore:
          (map['cognitiveLoadScore'] as num?)?.toDouble() ?? 0.0,
      overloadRiskPeriods: (map['overloadRiskPeriods'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      subjectProfiles: (map['subjectProfiles'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(
                  k, SubjectDifficulty.fromMap(v as Map<String, dynamic>))) ??
          {},
      timingRecommendations: (map['timingRecommendations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      paceRecommendations: (map['paceRecommendations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      analyzedAt: (map['analyzedAt'] as Timestamp).toDate(),
      dataPointsAnalyzed: map['dataPointsAnalyzed'] as int? ?? 0,
      userId: map['userId'] as String? ?? '',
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

  /// Creates a copy with modified fields
  LearningPatterns copyWith({
    Map<int, double>? hourlyStudyDistribution,
    Map<String, int>? dayOfWeekDistribution,
    double? averageSessionDuration,
    int? totalSessions,
    Map<int, double>? performanceByHour,
    int? optimalStudyStartHour,
    int? optimalStudyEndHour,
    Map<String, double>? topicMasteryRate,
    double? overallLearningVelocity,
    List<VelocityDataPoint>? velocityTrend,
    double? averageTokensPerSession,
    double? averageMessagesPerSession,
    double? cognitiveLoadScore,
    List<String>? overloadRiskPeriods,
    Map<String, SubjectDifficulty>? subjectProfiles,
    List<String>? timingRecommendations,
    List<String>? paceRecommendations,
    DateTime? analyzedAt,
    int? dataPointsAnalyzed,
    String? userId,
  }) {
    return LearningPatterns(
      hourlyStudyDistribution:
          hourlyStudyDistribution ?? this.hourlyStudyDistribution,
      dayOfWeekDistribution:
          dayOfWeekDistribution ?? this.dayOfWeekDistribution,
      averageSessionDuration:
          averageSessionDuration ?? this.averageSessionDuration,
      totalSessions: totalSessions ?? this.totalSessions,
      performanceByHour: performanceByHour ?? this.performanceByHour,
      optimalStudyStartHour:
          optimalStudyStartHour ?? this.optimalStudyStartHour,
      optimalStudyEndHour: optimalStudyEndHour ?? this.optimalStudyEndHour,
      topicMasteryRate: topicMasteryRate ?? this.topicMasteryRate,
      overallLearningVelocity:
          overallLearningVelocity ?? this.overallLearningVelocity,
      velocityTrend: velocityTrend ?? this.velocityTrend,
      averageTokensPerSession:
          averageTokensPerSession ?? this.averageTokensPerSession,
      averageMessagesPerSession:
          averageMessagesPerSession ?? this.averageMessagesPerSession,
      cognitiveLoadScore: cognitiveLoadScore ?? this.cognitiveLoadScore,
      overloadRiskPeriods: overloadRiskPeriods ?? this.overloadRiskPeriods,
      subjectProfiles: subjectProfiles ?? this.subjectProfiles,
      timingRecommendations:
          timingRecommendations ?? this.timingRecommendations,
      paceRecommendations: paceRecommendations ?? this.paceRecommendations,
      analyzedAt: analyzedAt ?? this.analyzedAt,
      dataPointsAnalyzed: dataPointsAnalyzed ?? this.dataPointsAnalyzed,
      userId: userId ?? this.userId,
    );
  }
}

/// Represents a single data point in the learning velocity trend
class VelocityDataPoint {
  final DateTime date;
  final double topicsMastered;
  final int studyMinutes;
  final double velocity; // topics per hour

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
      topicsMastered: (map['topicsMastered'] as num?)?.toDouble() ?? 0.0,
      studyMinutes: map['studyMinutes'] as int? ?? 0,
      velocity: (map['velocity'] as num?)?.toDouble() ?? 0.0,
    );
  }

  VelocityDataPoint copyWith({
    DateTime? date,
    double? topicsMastered,
    int? studyMinutes,
    double? velocity,
  }) {
    return VelocityDataPoint(
      date: date ?? this.date,
      topicsMastered: topicsMastered ?? this.topicsMastered,
      studyMinutes: studyMinutes ?? this.studyMinutes,
      velocity: velocity ?? this.velocity,
    );
  }
}

/// Represents difficulty profile for a subject
class SubjectDifficulty {
  final String subject;
  final double difficultyScore; // 0-100 (higher = more difficult)
  final double averageTimePerTopic; // minutes
  final double successRate; // 0-1
  final int attemptsBeforeMastery;
  final String difficultyLevel; // "Easy", "Medium", "Hard", "Very Hard"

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
      subject: map['subject'] as String? ?? '',
      difficultyScore: (map['difficultyScore'] as num?)?.toDouble() ?? 0.0,
      averageTimePerTopic:
          (map['averageTimePerTopic'] as num?)?.toDouble() ?? 0.0,
      successRate: (map['successRate'] as num?)?.toDouble() ?? 0.0,
      attemptsBeforeMastery: map['attemptsBeforeMastery'] as int? ?? 0,
      difficultyLevel: map['difficultyLevel'] as String? ?? 'Unknown',
    );
  }

  // Helper method to determine difficulty level from score
  static String getDifficultyLevel(double score) {
    if (score >= 75) return 'Very Hard';
    if (score >= 50) return 'Hard';
    if (score >= 25) return 'Medium';
    return 'Easy';
  }

  SubjectDifficulty copyWith({
    String? subject,
    double? difficultyScore,
    double? averageTimePerTopic,
    double? successRate,
    int? attemptsBeforeMastery,
    String? difficultyLevel,
  }) {
    return SubjectDifficulty(
      subject: subject ?? this.subject,
      difficultyScore: difficultyScore ?? this.difficultyScore,
      averageTimePerTopic: averageTimePerTopic ?? this.averageTimePerTopic,
      successRate: successRate ?? this.successRate,
      attemptsBeforeMastery:
          attemptsBeforeMastery ?? this.attemptsBeforeMastery,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
    );
  }
}

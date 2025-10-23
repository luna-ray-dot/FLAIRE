import 'package:cloud_firestore/cloud_firestore.dart';

/// Learning analytics model
class LearningAnalytics {

  LearningAnalytics({
    required this.userId,
    required this.subject,
    required this.period,
    required this.studyTime,
    required this.totalSessions,
    required this.averageSessionDuration,
    required this.flashcardsReviewed,
    required this.flashcardAccuracy,
    required this.battlesParticipated,
    required this.battleWinRate,
    required this.examsTaken,
    required this.averageExamScore,
    required this.learningStreak,
    required this.weakAreas,
    required this.strongAreas,
    required this.learningVelocity,
    required this.retentionRate,
    required this.efficiencyScore,
    required this.recommendations,
    required this.performancePrediction,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LearningAnalytics.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LearningAnalytics(
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      period: AnalyticsPeriod.fromMap(data['period'] ?? {}),
      studyTime: data['studyTime'] ?? 0,
      totalSessions: data['totalSessions'] ?? 0,
      averageSessionDuration: (data['averageSessionDuration'] ?? 0.0).toDouble(),
      flashcardsReviewed: data['flashcardsReviewed'] ?? 0,
      flashcardAccuracy: (data['flashcardAccuracy'] ?? 0.0).toDouble(),
      battlesParticipated: data['battlesParticipated'] ?? 0,
      battleWinRate: (data['battleWinRate'] ?? 0.0).toDouble(),
      examsTaken: data['examsTaken'] ?? 0,
      averageExamScore: (data['averageExamScore'] ?? 0.0).toDouble(),
      learningStreak: data['learningStreak'] ?? 0,
      weakAreas: List<String>.from(data['weakAreas'] ?? []),
      strongAreas: List<String>.from(data['strongAreas'] ?? []),
      learningVelocity: (data['learningVelocity'] ?? 0.0).toDouble(),
      retentionRate: (data['retentionRate'] ?? 0.0).toDouble(),
      efficiencyScore: (data['efficiencyScore'] ?? 0.0).toDouble(),
      recommendations: (data['recommendations'] as List<dynamic>)
          .map((r) => StudyRecommendation.fromMap(r))
          .toList(),
      performancePrediction: PerformancePrediction.fromMap(data['performancePrediction'] ?? {}),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String userId;
  final String subject;
  final AnalyticsPeriod period;
  final int studyTime; // in minutes
  final int totalSessions;
  final double averageSessionDuration;
  final int flashcardsReviewed;
  final double flashcardAccuracy;
  final int battlesParticipated;
  final double battleWinRate;
  final int examsTaken;
  final double averageExamScore;
  final int learningStreak;
  final List<String> weakAreas;
  final List<String> strongAreas;
  final double learningVelocity;
  final double retentionRate;
  final double efficiencyScore;
  final List<StudyRecommendation> recommendations;
  final PerformancePrediction performancePrediction;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'period': period.toMap(),
      'studyTime': studyTime,
      'totalSessions': totalSessions,
      'averageSessionDuration': averageSessionDuration,
      'flashcardsReviewed': flashcardsReviewed,
      'flashcardAccuracy': flashcardAccuracy,
      'battlesParticipated': battlesParticipated,
      'battleWinRate': battleWinRate,
      'examsTaken': examsTaken,
      'averageExamScore': averageExamScore,
      'learningStreak': learningStreak,
      'weakAreas': weakAreas,
      'strongAreas': strongAreas,
      'learningVelocity': learningVelocity,
      'retentionRate': retentionRate,
      'efficiencyScore': efficiencyScore,
      'recommendations': recommendations.map((r) => r.toMap()).toList(),
      'performancePrediction': performancePrediction.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Analytics period model
class AnalyticsPeriod { // in days

  AnalyticsPeriod({
    required this.startDate,
    required this.endDate,
    required this.duration,
  });

  factory AnalyticsPeriod.fromMap(Map<String, dynamic> map) {
    return AnalyticsPeriod(
      startDate: map['startDate'] != null 
          ? (map['startDate'] as Timestamp).toDate() 
          : DateTime.now(),
      endDate: map['endDate'] != null 
          ? (map['endDate'] as Timestamp).toDate() 
          : DateTime.now(),
      duration: map['duration'] ?? 0,
    );
  }
  final DateTime startDate;
  final DateTime endDate;
  final int duration;

  Map<String, dynamic> toMap() {
    return {
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'duration': duration,
    };
  }
}

/// Performance prediction model
class PerformancePrediction {

  PerformancePrediction({
    required this.userId,
    required this.subject,
    required this.predictedScore,
    required this.confidenceLevel,
    required this.timeToTarget,
    required this.recommendedStudyTime,
    required this.riskFactors,
    required this.improvementAreas,
    required this.successProbability,
    required this.generatedAt,
  });

  factory PerformancePrediction.fromMap(Map<String, dynamic> map) {
    return PerformancePrediction(
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? '',
      predictedScore: (map['predictedScore'] ?? 0.0).toDouble(),
      confidenceLevel: (map['confidenceLevel'] ?? 0.0).toDouble(),
      timeToTarget: map['timeToTarget'] ?? 0,
      recommendedStudyTime: map['recommendedStudyTime'] ?? 0,
      riskFactors: List<String>.from(map['riskFactors'] ?? []),
      improvementAreas: List<String>.from(map['improvementAreas'] ?? []),
      successProbability: (map['successProbability'] ?? 0.0).toDouble(),
      generatedAt: map['generatedAt'] != null 
          ? (map['generatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String userId;
  final String subject;
  final double predictedScore;
  final double confidenceLevel;
  final int timeToTarget; // in days
  final int recommendedStudyTime; // in minutes per day
  final List<String> riskFactors;
  final List<String> improvementAreas;
  final double successProbability;
  final DateTime generatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'predictedScore': predictedScore,
      'confidenceLevel': confidenceLevel,
      'timeToTarget': timeToTarget,
      'recommendedStudyTime': recommendedStudyTime,
      'riskFactors': riskFactors,
      'improvementAreas': improvementAreas,
      'successProbability': successProbability,
      'generatedAt': Timestamp.fromDate(generatedAt),
    };
  }
}

/// Learning efficiency metrics model
class LearningEfficiencyMetrics {

  LearningEfficiencyMetrics({
    required this.userId,
    required this.subject,
    required this.studyTimeEfficiency,
    required this.retentionEfficiency,
    required this.battleEfficiency,
    required this.overallEfficiency,
    required this.timeWasted,
    required this.optimalStudyTime,
    required this.focusScore,
    required this.distractionFactors,
    required this.improvementSuggestions,
    required this.calculatedAt,
  });

  factory LearningEfficiencyMetrics.fromMap(Map<String, dynamic> map) {
    return LearningEfficiencyMetrics(
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? '',
      studyTimeEfficiency: (map['studyTimeEfficiency'] ?? 0.0).toDouble(),
      retentionEfficiency: (map['retentionEfficiency'] ?? 0.0).toDouble(),
      battleEfficiency: (map['battleEfficiency'] ?? 0.0).toDouble(),
      overallEfficiency: (map['overallEfficiency'] ?? 0.0).toDouble(),
      timeWasted: map['timeWasted'] ?? 0,
      optimalStudyTime: map['optimalStudyTime'] ?? 45,
      focusScore: (map['focusScore'] ?? 0.0).toDouble(),
      distractionFactors: List<String>.from(map['distractionFactors'] ?? []),
      improvementSuggestions: List<String>.from(map['improvementSuggestions'] ?? []),
      calculatedAt: map['calculatedAt'] != null 
          ? (map['calculatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String userId;
  final String subject;
  final double studyTimeEfficiency;
  final double retentionEfficiency;
  final double battleEfficiency;
  final double overallEfficiency;
  final int timeWasted; // in minutes
  final int optimalStudyTime; // in minutes
  final double focusScore;
  final List<String> distractionFactors;
  final List<String> improvementSuggestions;
  final DateTime calculatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'studyTimeEfficiency': studyTimeEfficiency,
      'retentionEfficiency': retentionEfficiency,
      'battleEfficiency': battleEfficiency,
      'overallEfficiency': overallEfficiency,
      'timeWasted': timeWasted,
      'optimalStudyTime': optimalStudyTime,
      'focusScore': focusScore,
      'distractionFactors': distractionFactors,
      'improvementSuggestions': improvementSuggestions,
      'calculatedAt': Timestamp.fromDate(calculatedAt),
    };
  }
}

/// Learning weakness model
class LearningWeakness {

  LearningWeakness({
    required this.id,
    required this.area,
    required this.type,
    required this.severity,
    required this.description,
    required this.recommendations,
    required this.lastOccurrence,
  });

  factory LearningWeakness.fromMap(Map<String, dynamic> map) {
    return LearningWeakness(
      id: map['id'] ?? '',
      area: map['area'] ?? '',
      type: map['type'] ?? '',
      severity: (map['severity'] ?? 0.0).toDouble(),
      description: map['description'] ?? '',
      recommendations: List<String>.from(map['recommendations'] ?? []),
      lastOccurrence: map['lastOccurrence'] != null 
          ? (map['lastOccurrence'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String area;
  final String type; // 'flashcard_accuracy', 'battle_performance', 'exam_performance'
  final double severity; // 0.0 to 1.0
  final String description;
  final List<String> recommendations;
  final DateTime lastOccurrence;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'area': area,
      'type': type,
      'severity': severity,
      'description': description,
      'recommendations': recommendations,
      'lastOccurrence': Timestamp.fromDate(lastOccurrence),
    };
  }
}

/// Study recommendation model
class StudyRecommendation { // 0.0 to 1.0

  StudyRecommendation({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.priority,
    required this.estimatedTime,
    required this.resources,
    required this.reasoning,
    required this.expectedImprovement,
  });

  factory StudyRecommendation.fromMap(Map<String, dynamic> map) {
    return StudyRecommendation(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 'medium',
      estimatedTime: map['estimatedTime'] ?? 30,
      resources: List<String>.from(map['resources'] ?? []),
      reasoning: map['reasoning'] ?? '',
      expectedImprovement: (map['expectedImprovement'] ?? 0.0).toDouble(),
    );
  }
  final String id;
  final String type; // 'weak_area_focus', 'learning_style', 'study_pattern', 'goal_focused'
  final String title;
  final String description;
  final String priority; // 'high', 'medium', 'low'
  final int estimatedTime; // in minutes
  final List<String> resources;
  final String reasoning;
  final double expectedImprovement;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'description': description,
      'priority': priority,
      'estimatedTime': estimatedTime,
      'resources': resources,
      'reasoning': reasoning,
      'expectedImprovement': expectedImprovement,
    };
  }
}

/// Learning progress entry model
class LearningProgressEntry {

  LearningProgressEntry({
    required this.id,
    required this.userId,
    required this.activityType,
    required this.subject,
    required this.data,
    required this.timestamp,
  });

  factory LearningProgressEntry.fromMap(Map<String, dynamic> map) {
    return LearningProgressEntry(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      activityType: map['activityType'] ?? '',
      subject: map['subject'] ?? '',
      data: map['data'] ?? {},
      timestamp: map['timestamp'] != null 
          ? (map['timestamp'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String activityType;
  final String subject;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'activityType': activityType,
      'subject': subject,
      'data': data,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

/// Learning insights model
class LearningInsights {

  LearningInsights({
    required this.userId,
    required this.subject,
    required this.keyInsights,
    required this.trends,
    required this.patterns,
    required this.achievements,
    required this.challenges,
    required this.opportunities,
    required this.generatedAt,
  });

  factory LearningInsights.fromMap(Map<String, dynamic> map) {
    return LearningInsights(
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? '',
      keyInsights: List<String>.from(map['keyInsights'] ?? []),
      trends: List<String>.from(map['trends'] ?? []),
      patterns: List<String>.from(map['patterns'] ?? []),
      achievements: List<String>.from(map['achievements'] ?? []),
      challenges: List<String>.from(map['challenges'] ?? []),
      opportunities: List<String>.from(map['opportunities'] ?? []),
      generatedAt: map['generatedAt'] != null 
          ? (map['generatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String userId;
  final String subject;
  final List<String> keyInsights;
  final List<String> trends;
  final List<String> patterns;
  final List<String> achievements;
  final List<String> challenges;
  final List<String> opportunities;
  final DateTime generatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'keyInsights': keyInsights,
      'trends': trends,
      'patterns': patterns,
      'achievements': achievements,
      'challenges': challenges,
      'opportunities': opportunities,
      'generatedAt': Timestamp.fromDate(generatedAt),
    };
  }
}

/// Learning trend model
class LearningTrend {

  LearningTrend({
    required this.id,
    required this.userId,
    required this.subject,
    required this.metric,
    required this.values,
    required this.timestamps,
    required this.trendDirection,
    required this.confidence,
    required this.calculatedAt,
  });

  factory LearningTrend.fromMap(Map<String, dynamic> map) {
    return LearningTrend(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? '',
      metric: map['metric'] ?? '',
      values: List<double>.from(map['values'] ?? []),
      timestamps: (map['timestamps'] as List<dynamic>)
          .map((t) => (t as Timestamp).toDate())
          .toList(),
      trendDirection: (map['trendDirection'] ?? 0.0).toDouble(),
      confidence: (map['confidence'] ?? 0.0).toDouble(),
      calculatedAt: map['calculatedAt'] != null 
          ? (map['calculatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String subject;
  final String metric; // 'study_time', 'accuracy', 'retention', 'efficiency'
  final List<double> values;
  final List<DateTime> timestamps;
  final double trendDirection; // -1.0 to 1.0 (negative = declining, positive = improving)
  final double confidence;
  final DateTime calculatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'metric': metric,
      'values': values,
      'timestamps': timestamps.map((t) => Timestamp.fromDate(t)).toList(),
      'trendDirection': trendDirection,
      'confidence': confidence,
      'calculatedAt': Timestamp.fromDate(calculatedAt),
    };
  }
}

/// Learning goal model
class LearningGoal {

  LearningGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.subject,
    required this.type,
    required this.targetValue,
    required this.currentValue,
    required this.targetDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LearningGoal.fromMap(Map<String, dynamic> map) {
    return LearningGoal(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      subject: map['subject'] ?? '',
      type: map['type'] ?? '',
      targetValue: (map['targetValue'] ?? 0.0).toDouble(),
      currentValue: (map['currentValue'] ?? 0.0).toDouble(),
      targetDate: map['targetDate'] != null 
          ? (map['targetDate'] as Timestamp).toDate() 
          : DateTime.now(),
      status: map['status'] ?? 'active',
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null 
          ? (map['updatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String title;
  final String description;
  final String subject;
  final String type; // 'study_time', 'accuracy', 'retention', 'efficiency'
  final double targetValue;
  final double currentValue;
  final DateTime targetDate;
  final String status; // 'active', 'completed', 'paused', 'cancelled'
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'subject': subject,
      'type': type,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'targetDate': Timestamp.fromDate(targetDate),
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';

/// Weekly learning report model
class WeeklyLearningReport {

  WeeklyLearningReport({
    required this.id,
    required this.userId,
    required this.weekStart,
    required this.weekEnd,
    required this.totalStudyTime,
    required this.totalSessions,
    required this.averageSessionDuration,
    required this.flashcardsReviewed,
    required this.flashcardAccuracy,
    required this.battlesParticipated,
    required this.battleWinRate,
    required this.examsTaken,
    required this.averageExamScore,
    required this.studyHabits,
    required this.learningPatterns,
    required this.insights,
    required this.recommendations,
    required this.comparison,
    required this.achievements,
    required this.challenges,
    required this.goalsProgress,
    required this.generatedAt,
  });

  factory WeeklyLearningReport.fromMap(Map<String, dynamic> map) {
    return WeeklyLearningReport(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      weekStart: (map['weekStart'] as Timestamp).toDate(),
      weekEnd: (map['weekEnd'] as Timestamp).toDate(),
      totalStudyTime: map['totalStudyTime'] ?? 0,
      totalSessions: map['totalSessions'] ?? 0,
      averageSessionDuration: (map['averageSessionDuration'] ?? 0.0).toDouble(),
      flashcardsReviewed: map['flashcardsReviewed'] ?? 0,
      flashcardAccuracy: (map['flashcardAccuracy'] ?? 0.0).toDouble(),
      battlesParticipated: map['battlesParticipated'] ?? 0,
      battleWinRate: (map['battleWinRate'] ?? 0.0).toDouble(),
      examsTaken: map['examsTaken'] ?? 0,
      averageExamScore: (map['averageExamScore'] ?? 0.0).toDouble(),
      studyHabits: StudyHabits.fromMap(map['studyHabits'] ?? {}),
      learningPatterns: LearningPatterns.fromMap(map['learningPatterns'] ?? {}),
      insights: List<String>.from(map['insights'] ?? []),
      recommendations: List<String>.from(map['recommendations'] ?? []),
      comparison: WeekComparison.fromMap(map['comparison'] ?? {}),
      achievements: List<String>.from(map['achievements'] ?? []),
      challenges: List<String>.from(map['challenges'] ?? []),
      goalsProgress: (map['goalsProgress'] as List<dynamic>)
          .map((g) => GoalProgress.fromMap(g))
          .toList(),
      generatedAt: (map['generatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final DateTime weekStart;
  final DateTime weekEnd;
  final int totalStudyTime; // in minutes
  final int totalSessions;
  final double averageSessionDuration;
  final int flashcardsReviewed;
  final double flashcardAccuracy;
  final int battlesParticipated;
  final double battleWinRate;
  final int examsTaken;
  final double averageExamScore;
  final StudyHabits studyHabits;
  final LearningPatterns learningPatterns;
  final List<String> insights;
  final List<String> recommendations;
  final WeekComparison comparison;
  final List<String> achievements;
  final List<String> challenges;
  final List<GoalProgress> goalsProgress;
  final DateTime generatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'weekStart': Timestamp.fromDate(weekStart),
      'weekEnd': Timestamp.fromDate(weekEnd),
      'totalStudyTime': totalStudyTime,
      'totalSessions': totalSessions,
      'averageSessionDuration': averageSessionDuration,
      'flashcardsReviewed': flashcardsReviewed,
      'flashcardAccuracy': flashcardAccuracy,
      'battlesParticipated': battlesParticipated,
      'battleWinRate': battleWinRate,
      'examsTaken': examsTaken,
      'averageExamScore': averageExamScore,
      'studyHabits': studyHabits.toMap(),
      'learningPatterns': learningPatterns.toMap(),
      'insights': insights,
      'recommendations': recommendations,
      'comparison': comparison.toMap(),
      'achievements': achievements,
      'challenges': challenges,
      'goalsProgress': goalsProgress.map((g) => g.toMap()).toList(),
      'generatedAt': Timestamp.fromDate(generatedAt),
    };
  }
}

/// Study habits model
class StudyHabits { // 0.0 to 1.0

  StudyHabits({
    required this.consistency,
    required this.preferredTimes,
    required this.averageDuration,
    required this.frequency,
    required this.productivity,
  });

  factory StudyHabits.fromMap(Map<String, dynamic> map) {
    return StudyHabits(
      consistency: (map['consistency'] ?? 0.0).toDouble(),
      preferredTimes: List<int>.from(map['preferredTimes'] ?? []),
      averageDuration: (map['averageDuration'] ?? 0.0).toDouble(),
      frequency: (map['frequency'] ?? 0.0).toDouble(),
      productivity: (map['productivity'] ?? 0.0).toDouble(),
    );
  }
  final double consistency; // 0.0 to 1.0
  final List<int> preferredTimes; // Hour of day (0-23)
  final double averageDuration; // in minutes
  final double frequency; // sessions per day
  final double productivity;

  Map<String, dynamic> toMap() {
    return {
      'consistency': consistency,
      'preferredTimes': preferredTimes,
      'averageDuration': averageDuration,
      'frequency': frequency,
      'productivity': productivity,
    };
  }
}

/// Learning patterns model
class LearningPatterns {

  LearningPatterns({
    required this.studyTimeDistribution,
    required this.accuracyTrends,
    required this.retentionPatterns,
    required this.learningVelocity,
    required this.focusPatterns,
  });

  factory LearningPatterns.fromMap(Map<String, dynamic> map) {
    return LearningPatterns(
      studyTimeDistribution: Map<String, double>.from(map['studyTimeDistribution'] ?? {}),
      accuracyTrends: List<double>.from(map['accuracyTrends'] ?? []),
      retentionPatterns: List<double>.from(map['retentionPatterns'] ?? []),
      learningVelocity: (map['learningVelocity'] ?? 0.0).toDouble(),
      focusPatterns: List<double>.from(map['focusPatterns'] ?? []),
    );
  }
  final Map<String, double> studyTimeDistribution; // morning, afternoon, evening, night
  final List<double> accuracyTrends;
  final List<double> retentionPatterns;
  final double learningVelocity; // reviews per hour
  final List<double> focusPatterns;

  Map<String, dynamic> toMap() {
    return {
      'studyTimeDistribution': studyTimeDistribution,
      'accuracyTrends': accuracyTrends,
      'retentionPatterns': retentionPatterns,
      'learningVelocity': learningVelocity,
      'focusPatterns': focusPatterns,
    };
  }
}

/// Week comparison model
class WeekComparison { // 'improving', 'declining', 'stable'

  WeekComparison({
    required this.studyTimeChange,
    required this.accuracyChange,
    required this.winRateChange,
    required this.overallTrend,
  });

  factory WeekComparison.fromMap(Map<String, dynamic> map) {
    return WeekComparison(
      studyTimeChange: (map['studyTimeChange'] ?? 0.0).toDouble(),
      accuracyChange: (map['accuracyChange'] ?? 0.0).toDouble(),
      winRateChange: (map['winRateChange'] ?? 0.0).toDouble(),
      overallTrend: map['overallTrend'] ?? 'stable',
    );
  }
  final double studyTimeChange; // percentage change
  final double accuracyChange; // percentage change
  final double winRateChange; // percentage change
  final String overallTrend;

  Map<String, dynamic> toMap() {
    return {
      'studyTimeChange': studyTimeChange,
      'accuracyChange': accuracyChange,
      'winRateChange': winRateChange,
      'overallTrend': overallTrend,
    };
  }
}

/// Goal progress model
class GoalProgress {

  GoalProgress({
    required this.goalId,
    required this.title,
    required this.targetValue,
    required this.currentValue,
    required this.progressPercentage,
    required this.status,
  });

  factory GoalProgress.fromMap(Map<String, dynamic> map) {
    return GoalProgress(
      goalId: map['goalId'] ?? '',
      title: map['title'] ?? '',
      targetValue: (map['targetValue'] ?? 0.0).toDouble(),
      currentValue: (map['currentValue'] ?? 0.0).toDouble(),
      progressPercentage: (map['progressPercentage'] ?? 0.0).toDouble(),
      status: map['status'] ?? 'active',
    );
  }
  final String goalId;
  final String title;
  final double targetValue;
  final double currentValue;
  final double progressPercentage;
  final String status;

  Map<String, dynamic> toMap() {
    return {
      'goalId': goalId,
      'title': title,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'progressPercentage': progressPercentage,
      'status': status,
    };
  }
}

/// Study habits analysis model
class StudyHabitsAnalysis {

  StudyHabitsAnalysis({
    required this.userId,
    required this.period,
    required this.consistency,
    required this.timingPatterns,
    required this.durationPatterns,
    required this.subjectPreferences,
    required this.productivityPatterns,
    required this.habitStrengths,
    required this.habitWeaknesses,
    required this.improvementSuggestions,
    required this.analyzedAt,
  });

  factory StudyHabitsAnalysis.fromMap(Map<String, dynamic> map) {
    return StudyHabitsAnalysis(
      userId: map['userId'] ?? '',
      period: AnalysisPeriod.fromMap(map['period'] ?? {}),
      consistency: (map['consistency'] ?? 0.0).toDouble(),
      timingPatterns: List<int>.from(map['timingPatterns'] ?? []),
      durationPatterns: Map<String, int>.from(map['durationPatterns'] ?? {}),
      subjectPreferences: Map<String, int>.from(map['subjectPreferences'] ?? {}),
      productivityPatterns: (map['productivityPatterns'] ?? 0.0).toDouble(),
      habitStrengths: List<String>.from(map['habitStrengths'] ?? []),
      habitWeaknesses: List<String>.from(map['habitWeaknesses'] ?? []),
      improvementSuggestions: List<String>.from(map['improvementSuggestions'] ?? []),
      analyzedAt: (map['analyzedAt'] as Timestamp).toDate(),
    );
  }
  final String userId;
  final AnalysisPeriod period;
  final double consistency;
  final List<int> timingPatterns;
  final Map<String, int> durationPatterns;
  final Map<String, int> subjectPreferences;
  final double productivityPatterns;
  final List<String> habitStrengths;
  final List<String> habitWeaknesses;
  final List<String> improvementSuggestions;
  final DateTime analyzedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'period': period.toMap(),
      'consistency': consistency,
      'timingPatterns': timingPatterns,
      'durationPatterns': durationPatterns,
      'subjectPreferences': subjectPreferences,
      'productivityPatterns': productivityPatterns,
      'habitStrengths': habitStrengths,
      'habitWeaknesses': habitWeaknesses,
      'improvementSuggestions': improvementSuggestions,
      'analyzedAt': Timestamp.fromDate(analyzedAt),
    };
  }
}

/// Analysis period model
class AnalysisPeriod { // in days

  AnalysisPeriod({
    required this.start,
    required this.end,
    required this.duration,
  });

  factory AnalysisPeriod.fromMap(Map<String, dynamic> map) {
    return AnalysisPeriod(
      start: (map['start'] as Timestamp).toDate(),
      end: (map['end'] as Timestamp).toDate(),
      duration: map['duration'] ?? 0,
    );
  }
  final DateTime start;
  final DateTime end;
  final int duration;

  Map<String, dynamic> toMap() {
    return {
      'start': Timestamp.fromDate(start),
      'end': Timestamp.fromDate(end),
      'duration': duration,
    };
  }
}

/// Personalized recommendation model
class PersonalizedRecommendation { // 0.0 to 1.0

  PersonalizedRecommendation({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.priority,
    required this.relevanceScore,
    required this.estimatedTime,
    required this.resources,
    required this.reasoning,
    required this.expectedImpact,
  });

  factory PersonalizedRecommendation.fromMap(Map<String, dynamic> map) {
    return PersonalizedRecommendation(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 'medium',
      relevanceScore: (map['relevanceScore'] ?? 0.0).toDouble(),
      estimatedTime: map['estimatedTime'] ?? 30,
      resources: List<String>.from(map['resources'] ?? []),
      reasoning: map['reasoning'] ?? '',
      expectedImpact: (map['expectedImpact'] ?? 0.0).toDouble(),
    );
  }
  final String id;
  final String type; // 'performance', 'goal', 'learning_style', 'habit'
  final String title;
  final String description;
  final String priority; // 'high', 'medium', 'low'
  final double relevanceScore; // 0.0 to 1.0
  final int estimatedTime; // in minutes
  final List<String> resources;
  final String reasoning;
  final double expectedImpact;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'description': description,
      'priority': priority,
      'relevanceScore': relevanceScore,
      'estimatedTime': estimatedTime,
      'resources': resources,
      'reasoning': reasoning,
      'expectedImpact': expectedImpact,
    };
  }
}

/// Habit tracking report model
class HabitTrackingReport {

  HabitTrackingReport({
    required this.userId,
    required this.period,
    required this.dailyHabits,
    required this.habitStreaks,
    required this.habitTrends,
    required this.habitInsights,
    required this.overallHabitScore,
    required this.mostConsistentHabit,
    required this.mostImprovedHabit,
    required this.habitRecommendations,
    required this.generatedAt,
  });

  factory HabitTrackingReport.fromMap(Map<String, dynamic> map) {
    return HabitTrackingReport(
      userId: map['userId'] ?? '',
      period: AnalysisPeriod.fromMap(map['period'] ?? {}),
      dailyHabits: (map['dailyHabits'] as List<dynamic>)
          .map((h) => DailyHabit.fromMap(h))
          .toList(),
      habitStreaks: Map<String, int>.from(map['habitStreaks'] ?? {}),
      habitTrends: List<String>.from(map['habitTrends'] ?? []),
      habitInsights: List<String>.from(map['habitInsights'] ?? []),
      overallHabitScore: (map['overallHabitScore'] ?? 0.0).toDouble(),
      mostConsistentHabit: map['mostConsistentHabit'] ?? '',
      mostImprovedHabit: map['mostImprovedHabit'] ?? '',
      habitRecommendations: List<String>.from(map['habitRecommendations'] ?? []),
      generatedAt: (map['generatedAt'] as Timestamp).toDate(),
    );
  }
  final String userId;
  final AnalysisPeriod period;
  final List<DailyHabit> dailyHabits;
  final Map<String, int> habitStreaks;
  final List<String> habitTrends;
  final List<String> habitInsights;
  final double overallHabitScore;
  final String mostConsistentHabit;
  final String mostImprovedHabit;
  final List<String> habitRecommendations;
  final DateTime generatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'period': period.toMap(),
      'dailyHabits': dailyHabits.map((h) => h.toMap()).toList(),
      'habitStreaks': habitStreaks,
      'habitTrends': habitTrends,
      'habitInsights': habitInsights,
      'overallHabitScore': overallHabitScore,
      'mostConsistentHabit': mostConsistentHabit,
      'mostImprovedHabit': mostImprovedHabit,
      'habitRecommendations': habitRecommendations,
      'generatedAt': Timestamp.fromDate(generatedAt),
    };
  }
}

/// Daily habit model
class DailyHabit {

  DailyHabit({
    required this.date,
    required this.studySessions,
    required this.flashcardReviews,
    required this.studyTime,
    required this.accuracy,
    required this.completed,
  });

  factory DailyHabit.fromMap(Map<String, dynamic> map) {
    return DailyHabit(
      date: (map['date'] as Timestamp).toDate(),
      studySessions: map['studySessions'] ?? 0,
      flashcardReviews: map['flashcardReviews'] ?? 0,
      studyTime: map['studyTime'] ?? 0,
      accuracy: (map['accuracy'] ?? 0.0).toDouble(),
      completed: map['completed'] ?? false,
    );
  }
  final DateTime date;
  final int studySessions;
  final int flashcardReviews;
  final int studyTime; // in minutes
  final double accuracy;
  final bool completed;

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'studySessions': studySessions,
      'flashcardReviews': flashcardReviews,
      'studyTime': studyTime,
      'accuracy': accuracy,
      'completed': completed,
    };
  }
}

/// Progress summary model
class ProgressSummary {

  ProgressSummary({
    required this.userId,
    required this.subject,
    required this.period,
    required this.totalStudyTime,
    required this.averageAccuracy,
    required this.battleWinRate,
    required this.averageExamScore,
    required this.studyTimeTrend,
    required this.accuracyTrend,
    required this.winRateTrend,
    required this.goalsProgress,
    required this.insights,
    required this.achievements,
    required this.areasForImprovement,
    required this.nextSteps,
    required this.generatedAt,
  });

  factory ProgressSummary.fromMap(Map<String, dynamic> map) {
    return ProgressSummary(
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? '',
      period: AnalysisPeriod.fromMap(map['period'] ?? {}),
      totalStudyTime: map['totalStudyTime'] ?? 0,
      averageAccuracy: (map['averageAccuracy'] ?? 0.0).toDouble(),
      battleWinRate: (map['battleWinRate'] ?? 0.0).toDouble(),
      averageExamScore: (map['averageExamScore'] ?? 0.0).toDouble(),
      studyTimeTrend: (map['studyTimeTrend'] ?? 0.0).toDouble(),
      accuracyTrend: (map['accuracyTrend'] ?? 0.0).toDouble(),
      winRateTrend: (map['winRateTrend'] ?? 0.0).toDouble(),
      goalsProgress: (map['goalsProgress'] as List<dynamic>)
          .map((g) => GoalProgress.fromMap(g))
          .toList(),
      insights: List<String>.from(map['insights'] ?? []),
      achievements: List<String>.from(map['achievements'] ?? []),
      areasForImprovement: List<String>.from(map['areasForImprovement'] ?? []),
      nextSteps: List<String>.from(map['nextSteps'] ?? []),
      generatedAt: (map['generatedAt'] as Timestamp).toDate(),
    );
  }
  final String userId;
  final String subject;
  final AnalysisPeriod period;
  final int totalStudyTime; // in minutes
  final double averageAccuracy;
  final double battleWinRate;
  final double averageExamScore;
  final double studyTimeTrend;
  final double accuracyTrend;
  final double winRateTrend;
  final List<GoalProgress> goalsProgress;
  final List<String> insights;
  final List<String> achievements;
  final List<String> areasForImprovement;
  final List<String> nextSteps;
  final DateTime generatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'period': period.toMap(),
      'totalStudyTime': totalStudyTime,
      'averageAccuracy': averageAccuracy,
      'battleWinRate': battleWinRate,
      'averageExamScore': averageExamScore,
      'studyTimeTrend': studyTimeTrend,
      'accuracyTrend': accuracyTrend,
      'winRateTrend': winRateTrend,
      'goalsProgress': goalsProgress.map((g) => g.toMap()).toList(),
      'insights': insights,
      'achievements': achievements,
      'areasForImprovement': areasForImprovement,
      'nextSteps': nextSteps,
      'generatedAt': Timestamp.fromDate(generatedAt),
    };
  }
}

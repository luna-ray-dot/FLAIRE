import 'package:cloud_firestore/cloud_firestore.dart';

/// Comprehensive learning analytics model
///
/// Tracks student performance across all learning activities:
/// - Exam scores and trends
/// - Study session metrics
/// - Topic mastery levels
/// - Time investment
/// - AI-detected patterns
class LearningAnalytics {
  LearningAnalytics({
    required this.id,
    required this.userId,
    required this.periodStart,
    required this.periodEnd,
    required this.averageScore,
    required this.examScores,
    required this.studyHours,
    required this.sessionCount,
    required this.topicMastery,
    required this.weakSpots,
    required this.strongTopics,
    required this.performanceTrend,
    required this.consistency,
    required this.engagementLevel,
    required this.lastUpdated,
    this.aiInsights,
    this.predictions,
  });

  final String id;
  final String userId;
  final DateTime periodStart;
  final DateTime periodEnd;

  // Performance Metrics
  final double averageScore; // Average across all exams (0-100)
  final List<ExamScore> examScores; // Individual exam results
  final double studyHours; // Total study time in hours
  final int sessionCount; // Number of study sessions

  // Topic Analysis
  final Map<String, double> topicMastery; // Topic -> Mastery % (0-100)
  final List<String> weakSpots; // Topics needing improvement
  final List<String> strongTopics; // Topics mastered

  // Trends
  final String performanceTrend; // 'improving', 'stable', 'declining'
  final double consistency; // Study consistency score (0-100)
  final String engagementLevel; // 'high', 'medium', 'low'

  // AI-Generated Content
  final String? aiInsights; // Claude AI analysis
  final Map<String, dynamic>? predictions; // Performance predictions

  final DateTime lastUpdated;

  /// Create from Firestore document
  factory LearningAnalytics.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LearningAnalytics(
      id: doc.id,
      userId: data['userId'] ?? '',
      periodStart: (data['periodStart'] as Timestamp).toDate(),
      periodEnd: (data['periodEnd'] as Timestamp).toDate(),
      averageScore: (data['averageScore'] ?? 0).toDouble(),
      examScores: (data['examScores'] as List<dynamic>?)
              ?.map((e) => ExamScore.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      studyHours: (data['studyHours'] ?? 0).toDouble(),
      sessionCount: data['sessionCount'] ?? 0,
      topicMastery: Map<String, double>.from(
        (data['topicMastery'] ?? {}).map(
          (key, value) => MapEntry(key as String, (value as num).toDouble()),
        ),
      ),
      weakSpots: List<String>.from(data['weakSpots'] ?? []),
      strongTopics: List<String>.from(data['strongTopics'] ?? []),
      performanceTrend: data['performanceTrend'] ?? 'stable',
      consistency: (data['consistency'] ?? 0).toDouble(),
      engagementLevel: data['engagementLevel'] ?? 'medium',
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
      aiInsights: data['aiInsights'],
      predictions: data['predictions'] != null
          ? Map<String, dynamic>.from(data['predictions'])
          : null,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'averageScore': averageScore,
      'examScores': examScores.map((e) => e.toMap()).toList(),
      'studyHours': studyHours,
      'sessionCount': sessionCount,
      'topicMastery': topicMastery,
      'weakSpots': weakSpots,
      'strongTopics': strongTopics,
      'performanceTrend': performanceTrend,
      'consistency': consistency,
      'engagementLevel': engagementLevel,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'aiInsights': aiInsights,
      'predictions': predictions,
    };
  }

  /// Get performance grade
  String get performanceGrade {
    if (averageScore >= 90) return 'A';
    if (averageScore >= 80) return 'B';
    if (averageScore >= 70) return 'C';
    if (averageScore >= 60) return 'D';
    return 'F';
  }

  /// Get engagement status icon
  String get engagementIcon {
    switch (engagementLevel) {
      case 'high':
        return '🔥';
      case 'medium':
        return '👍';
      case 'low':
        return '⚠️';
      default:
        return '📊';
    }
  }

  /// Get trend icon
  String get trendIcon {
    switch (performanceTrend) {
      case 'improving':
        return '📈';
      case 'declining':
        return '📉';
      default:
        return '➡️';
    }
  }

  /// Check if student is at risk
  bool get isAtRisk {
    return averageScore < 60 ||
        performanceTrend == 'declining' ||
        engagementLevel == 'low';
  }

  /// Get study recommendation priority
  String get studyPriority {
    if (isAtRisk) return 'urgent';
    if (weakSpots.length > 5) return 'high';
    if (consistency < 50) return 'medium';
    return 'low';
  }
}

/// Individual exam score entry
class ExamScore {
  ExamScore({
    required this.examId,
    required this.examTitle,
    required this.subject,
    required this.score,
    required this.maxScore,
    required this.date,
    required this.duration,
    this.topics,
  });

  final String examId;
  final String examTitle;
  final String subject;
  final double score;
  final double maxScore;
  final DateTime date;
  final int duration; // in seconds
  final List<String>? topics;

  double get percentage => (score / maxScore) * 100;

  factory ExamScore.fromMap(Map<String, dynamic> map) {
    return ExamScore(
      examId: map['examId'] ?? '',
      examTitle: map['examTitle'] ?? '',
      subject: map['subject'] ?? '',
      score: (map['score'] ?? 0).toDouble(),
      maxScore: (map['maxScore'] ?? 100).toDouble(),
      date: map['date'] is Timestamp
          ? (map['date'] as Timestamp).toDate()
          : DateTime.parse(map['date'] as String),
      duration: map['duration'] ?? 0,
      topics: map['topics'] != null ? List<String>.from(map['topics']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'examId': examId,
      'examTitle': examTitle,
      'subject': subject,
      'score': score,
      'maxScore': maxScore,
      'date': Timestamp.fromDate(date),
      'duration': duration,
      'topics': topics,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// AI-analyzed study behavior pattern
///
/// Identifies patterns in student's study habits:
/// - Study time preferences (morning, afternoon, evening)
/// - Session duration patterns
/// - Break frequency
/// - Subject rotation
/// - Productivity trends
class StudyPattern {
  StudyPattern({
    required this.id,
    required this.userId,
    required this.patternType,
    required this.description,
    required this.frequency,
    required this.strength,
    required this.detectedAt,
    required this.sampleSize,
    this.impact,
    this.recommendation,
    this.timeOfDay,
    this.avgSessionDuration,
    this.preferredSubjects,
  });

  final String id;
  final String userId;

  // Pattern Identification
  final String
      patternType; // 'time_preference', 'session_length', 'break_pattern', 'subject_rotation'
  final String description; // Human-readable pattern description
  final String frequency; // 'daily', 'weekly', 'occasional', 'rare'
  final double strength; // Pattern strength (0-100)

  // Detection Info
  final DateTime detectedAt;
  final int sampleSize; // Number of sessions analyzed

  // Pattern Details
  final String? impact; // 'positive', 'neutral', 'negative'
  final String? recommendation; // AI-generated recommendation
  final String? timeOfDay; // 'morning', 'afternoon', 'evening', 'night'
  final double? avgSessionDuration; // Average in minutes
  final List<String>? preferredSubjects;

  /// Create from Firestore
  factory StudyPattern.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudyPattern(
      id: doc.id,
      userId: data['userId'] ?? '',
      patternType: data['patternType'] ?? '',
      description: data['description'] ?? '',
      frequency: data['frequency'] ?? 'occasional',
      strength: (data['strength'] ?? 0).toDouble(),
      detectedAt: (data['detectedAt'] as Timestamp).toDate(),
      sampleSize: data['sampleSize'] ?? 0,
      impact: data['impact'],
      recommendation: data['recommendation'],
      timeOfDay: data['timeOfDay'],
      avgSessionDuration: data['avgSessionDuration']?.toDouble(),
      preferredSubjects: data['preferredSubjects'] != null
          ? List<String>.from(data['preferredSubjects'])
          : null,
    );
  }

  /// Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'patternType': patternType,
      'description': description,
      'frequency': frequency,
      'strength': strength,
      'detectedAt': Timestamp.fromDate(detectedAt),
      'sampleSize': sampleSize,
      'impact': impact,
      'recommendation': recommendation,
      'timeOfDay': timeOfDay,
      'avgSessionDuration': avgSessionDuration,
      'preferredSubjects': preferredSubjects,
    };
  }

  /// Get pattern icon
  String get icon {
    switch (patternType) {
      case 'time_preference':
        return '⏰';
      case 'session_length':
        return '⏱️';
      case 'break_pattern':
        return '☕';
      case 'subject_rotation':
        return '🔄';
      default:
        return '📊';
    }
  }

  /// Get impact icon
  String get impactIcon {
    switch (impact) {
      case 'positive':
        return '✅';
      case 'negative':
        return '⚠️';
      default:
        return 'ℹ️';
    }
  }

  /// Check if pattern is strong
  bool get isStrong => strength >= 70;

  /// Check if pattern needs attention
  bool get needsAttention => impact == 'negative' && strength >= 50;

  /// Get confidence level
  String get confidenceLevel {
    if (strength >= 80) return 'Very High';
    if (strength >= 60) return 'High';
    if (strength >= 40) return 'Medium';
    return 'Low';
  }
}

/// Study session summary
class StudySessionSummary {
  StudySessionSummary({
    required this.sessionId,
    required this.userId,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.subject,
    required this.topic,
    required this.qualityScore,
    this.completedCards,
    this.correctAnswers,
    this.totalQuestions,
  });

  final String sessionId;
  final String userId;
  final DateTime startTime;
  final DateTime endTime;
  final double durationMinutes;
  final String subject;
  final String topic;
  final double qualityScore; // 0-5 rating

  final int? completedCards;
  final int? correctAnswers;
  final int? totalQuestions;

  /// Get time of day
  String get timeOfDay {
    final hour = startTime.hour;
    if (hour >= 5 && hour < 12) return 'morning';
    if (hour >= 12 && hour < 17) return 'afternoon';
    if (hour >= 17 && hour < 21) return 'evening';
    return 'night';
  }

  /// Get accuracy percentage
  double? get accuracy {
    if (correctAnswers == null ||
        totalQuestions == null ||
        totalQuestions == 0) {
      return null;
    }
    return (correctAnswers! / totalQuestions!) * 100;
  }

  /// Create from map
  factory StudySessionSummary.fromMap(Map<String, dynamic> data) {
    return StudySessionSummary(
      sessionId: data['sessionId'] ?? '',
      userId: data['userId'] ?? '',
      startTime: data['startTime'] is Timestamp
          ? (data['startTime'] as Timestamp).toDate()
          : DateTime.parse(data['startTime'] as String),
      endTime: data['endTime'] is Timestamp
          ? (data['endTime'] as Timestamp).toDate()
          : DateTime.parse(data['endTime'] as String),
      durationMinutes: (data['durationMinutes'] ?? 0).toDouble(),
      subject: data['subject'] ?? '',
      topic: data['topic'] ?? '',
      qualityScore: (data['qualityScore'] ?? 0).toDouble(),
      completedCards: data['completedCards'],
      correctAnswers: data['correctAnswers'],
      totalQuestions: data['totalQuestions'],
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'userId': userId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'durationMinutes': durationMinutes,
      'subject': subject,
      'topic': topic,
      'qualityScore': qualityScore,
      'completedCards': completedCards,
      'correctAnswers': correctAnswers,
      'totalQuestions': totalQuestions,
    };
  }
}

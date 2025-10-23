import 'package:cloud_firestore/cloud_firestore.dart';

enum StudySessionType {
  flashcards,
  quiz,
  reading,
  practice,
  review,
}

enum StudySessionStatus {
  active,
  paused,
  completed,
  abandoned,
}

enum StudyDifficulty {
  easy,
  medium,
  hard,
  expert,
}

class StudySession {

  StudySession({
    required this.id,
    required this.userId,
    required this.subjectId,
    required this.type,
    required this.topicIds,
    required this.startTime,
    this.endTime,
    required this.duration,
    required this.targetDuration,
    this.customGoal,
    required this.status,
    required this.cardsStudied,
    required this.cardsCorrect,
    required this.cardsIncorrect,
    required this.xpEarned,
    required this.streakBonus,
    required this.focusScore,
    required this.difficulty,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StudySession.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return StudySession(
      id: doc.id,
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      type: StudySessionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => StudySessionType.flashcards,
      ),
      topicIds: List<String>.from(data['topicIds'] ?? []),
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null ? (data['endTime'] as Timestamp).toDate() : null,
      duration: data['duration'] ?? 0,
      targetDuration: data['targetDuration'] ?? 20,
      customGoal: data['customGoal'],
      status: StudySessionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => StudySessionStatus.active,
      ),
      cardsStudied: data['cardsStudied'] ?? 0,
      cardsCorrect: data['cardsCorrect'] ?? 0,
      cardsIncorrect: data['cardsIncorrect'] ?? 0,
      xpEarned: data['xpEarned'] ?? 0,
      streakBonus: data['streakBonus'] ?? 0,
      focusScore: (data['focusScore'] ?? 0.0).toDouble(),
      difficulty: StudyDifficulty.values.firstWhere(
        (e) => e.toString().split('.').last == data['difficulty'],
        orElse: () => StudyDifficulty.medium,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  /// Create from Map
  factory StudySession.fromMap(Map<String, dynamic> data) {
    return StudySession(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      type: StudySessionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => StudySessionType.flashcards,
      ),
      topicIds: List<String>.from(data['topicIds'] ?? []),
      startTime: data['startTime'] is Timestamp 
          ? (data['startTime'] as Timestamp).toDate()
          : data['startTime'] is String
              ? DateTime.parse(data['startTime'])
              : DateTime.now(),
      endTime: data['endTime'] is Timestamp
          ? (data['endTime'] as Timestamp).toDate()
          : data['endTime'] is String
              ? DateTime.parse(data['endTime'])
              : null,
      duration: data['duration'] ?? 0,
      targetDuration: data['targetDuration'] ?? 20,
      customGoal: data['customGoal'],
      status: StudySessionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => StudySessionStatus.active,
      ),
      cardsStudied: data['cardsStudied'] ?? 0,
      cardsCorrect: data['cardsCorrect'] ?? 0,
      cardsIncorrect: data['cardsIncorrect'] ?? 0,
      xpEarned: data['xpEarned'] ?? 0,
      streakBonus: data['streakBonus'] ?? 0,
      focusScore: (data['focusScore'] ?? 0.0).toDouble(),
      difficulty: StudyDifficulty.values.firstWhere(
        (e) => e.toString().split('.').last == data['difficulty'],
        orElse: () => StudyDifficulty.medium,
      ),
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String subjectId;
  final StudySessionType type;
  final List<String> topicIds;
  final DateTime startTime;
  final DateTime? endTime;
  final int duration; // in minutes
  final int targetDuration; // in minutes
  final String? customGoal;
  final StudySessionStatus status;
  final int cardsStudied;
  final int cardsCorrect;
  final int cardsIncorrect;
  final int xpEarned;
  final int streakBonus;
  final double focusScore; // 0.0 to 1.0
  final StudyDifficulty difficulty;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subjectId': subjectId,
      'type': type.toString().split('.').last,
      'topicIds': topicIds,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'duration': duration,
      'targetDuration': targetDuration,
      'customGoal': customGoal,
      'status': status.toString().split('.').last,
      'cardsStudied': cardsStudied,
      'cardsCorrect': cardsCorrect,
      'cardsIncorrect': cardsIncorrect,
      'xpEarned': xpEarned,
      'streakBonus': streakBonus,
      'focusScore': focusScore,
      'difficulty': difficulty.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  StudySession copyWith({
    String? id,
    String? userId,
    String? subjectId,
    StudySessionType? type,
    List<String>? topicIds,
    DateTime? startTime,
    DateTime? endTime,
    int? duration,
    int? targetDuration,
    String? customGoal,
    StudySessionStatus? status,
    int? cardsStudied,
    int? cardsCorrect,
    int? cardsIncorrect,
    int? xpEarned,
    int? streakBonus,
    double? focusScore,
    StudyDifficulty? difficulty,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudySession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      type: type ?? this.type,
      topicIds: topicIds ?? this.topicIds,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      duration: duration ?? this.duration,
      targetDuration: targetDuration ?? this.targetDuration,
      customGoal: customGoal ?? this.customGoal,
      status: status ?? this.status,
      cardsStudied: cardsStudied ?? this.cardsStudied,
      cardsCorrect: cardsCorrect ?? this.cardsCorrect,
      cardsIncorrect: cardsIncorrect ?? this.cardsIncorrect,
      xpEarned: xpEarned ?? this.xpEarned,
      streakBonus: streakBonus ?? this.streakBonus,
      focusScore: focusScore ?? this.focusScore,
      difficulty: difficulty ?? this.difficulty,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper methods
  double get accuracy => cardsStudied > 0 ? cardsCorrect / cardsStudied : 0.0;
  
  int get totalXP => xpEarned + streakBonus;
  
  bool get isActive => status == StudySessionStatus.active;
  
  bool get isCompleted => status == StudySessionStatus.completed;
  
  Duration get actualDuration => endTime != null 
      ? endTime!.difference(startTime)
      : DateTime.now().difference(startTime);
  
  bool get isOverTarget => duration > targetDuration;
  
  double get progressPercentage => targetDuration > 0 
      ? (duration / targetDuration).clamp(0.0, 1.0) 
      : 0.0;
  
  String get statusDisplayName {
    switch (status) {
      case StudySessionStatus.active:
        return 'Active';
      case StudySessionStatus.paused:
        return 'Paused';
      case StudySessionStatus.completed:
        return 'Completed';
      case StudySessionStatus.abandoned:
        return 'Abandoned';
    }
  }
  
  String get typeDisplayName {
    switch (type) {
      case StudySessionType.flashcards:
        return 'Flashcards';
      case StudySessionType.quiz:
        return 'Quiz';
      case StudySessionType.reading:
        return 'Reading';
      case StudySessionType.practice:
        return 'Practice';
      case StudySessionType.review:
        return 'Review';
    }
  }
  
  String get difficultyDisplayName {
    switch (difficulty) {
      case StudyDifficulty.easy:
        return 'Easy';
      case StudyDifficulty.medium:
        return 'Medium';
      case StudyDifficulty.hard:
        return 'Hard';
      case StudyDifficulty.expert:
        return 'Expert';
    }
  }
  
  // Calculate session quality score (0-100)
  int get qualityScore {
    double score = 0.0;
    
    // Accuracy component (40%)
    score += accuracy * 40;
    
    // Focus score component (30%)
    score += focusScore * 30;
    
    // Duration component (20%)
    if (duration >= targetDuration * 0.8) {
      score += 20;
    } else {
      score += (duration / (targetDuration * 0.8)) * 20;
    }
    
    // Consistency component (10%)
    if (cardsStudied >= 5) {
      score += 10;
    } else {
      score += (cardsStudied / 5) * 10;
    }
    
    return score.round().clamp(0, 100);
  }
  
  // Get performance rating
  String get performanceRating {
    final score = qualityScore;
    if (score >= 90) return 'Excellent';
    if (score >= 80) return 'Good';
    if (score >= 70) return 'Fair';
    if (score >= 60) return 'Poor';
    return 'Needs Improvement';
  }
}


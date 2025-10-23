import 'package:cloud_firestore/cloud_firestore.dart';

class DailyContent {

  DailyContent({
    required this.id,
    required this.userId,
    required this.date,
    required this.subjectId,
    required this.subjectName,
    required this.topicId,
    required this.topicName,
    required this.cards,
    required this.estimatedTimeMinutes,
    required this.difficulty,
    this.completed = false,
    this.completedAt,
    required this.type,
    this.metadata = const {},
  });

  factory DailyContent.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return DailyContent(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      subjectId: data['subjectId'] ?? '',
      subjectName: data['subjectName'] ?? '',
      topicId: data['topicId'] ?? '',
      topicName: data['topicName'] ?? '',
      cards: (data['cards'] as List<dynamic>?)
          ?.map((card) => DailyCard.fromMap(card))
          .toList() ?? [],
      estimatedTimeMinutes: data['estimatedTimeMinutes'] ?? 0,
      difficulty: data['difficulty'] ?? 1,
      completed: data['completed'] ?? false,
      completedAt: data['completedAt'] != null 
          ? (data['completedAt'] as Timestamp).toDate() 
          : null,
      type: DailyContentType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => DailyContentType.newContent,
      ),
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
    );
  }
  final String id;
  final String userId;
  final DateTime date;
  final String subjectId;
  final String subjectName;
  final String topicId;
  final String topicName;
  final List<DailyCard> cards;
  final int estimatedTimeMinutes;
  final int difficulty;
  final bool completed;
  final DateTime? completedAt;
  final DailyContentType type;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'date': Timestamp.fromDate(date),
      'subjectId': subjectId,
      'subjectName': subjectName,
      'topicId': topicId,
      'topicName': topicName,
      'cards': cards.map((card) => card.toMap()).toList(),
      'estimatedTimeMinutes': estimatedTimeMinutes,
      'difficulty': difficulty,
      'completed': completed,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'type': type.name,
      'metadata': metadata,
    };
  }
}

class DailyCard {

  DailyCard({
    required this.cardId,
    required this.type,
    required this.difficulty,
    required this.front,
    required this.back,
    required this.sourcePage,
    required this.buildsOn,
    this.isReview = false,
    this.originalCardId,
    this.metadata = const {},
  });

  factory DailyCard.fromMap(Map<String, dynamic> data) {
    return DailyCard(
      cardId: data['cardId'] ?? '',
      type: data['type'] ?? 'concept',
      difficulty: data['difficulty'] ?? 1,
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      sourcePage: data['sourcePage'] ?? '',
      buildsOn: List<String>.from(data['buildsOn'] ?? []),
      isReview: data['isReview'] ?? false,
      originalCardId: data['originalCardId'],
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
    );
  }
  final String cardId;
  final String type;
  final int difficulty;
  final String front;
  final String back;
  final String sourcePage;
  final List<String> buildsOn;
  final bool isReview;
  final String? originalCardId;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toMap() {
    return {
      'cardId': cardId,
      'type': type,
      'difficulty': difficulty,
      'front': front,
      'back': back,
      'sourcePage': sourcePage,
      'buildsOn': buildsOn,
      'isReview': isReview,
      'originalCardId': originalCardId,
      'metadata': metadata,
    };
  }
}

enum DailyContentType {
  newContent,
  review,
  mixedReviewAndNew,
  exam,
  reinforcement,
}

class StudySession {

  StudySession({
    required this.id,
    required this.userId,
    required this.dailyContentId,
    required this.startTime,
    this.endTime,
    required this.cardsReviewed,
    required this.performance,
    this.metadata = const {},
  });

  factory StudySession.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return StudySession(
      id: doc.id,
      userId: data['userId'] ?? '',
      dailyContentId: data['dailyContentId'] ?? '',
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null 
          ? (data['endTime'] as Timestamp).toDate() 
          : null,
      cardsReviewed: (data['cardsReviewed'] as List<dynamic>?)
          ?.map((card) => SessionCard.fromMap(card))
          .toList() ?? [],
      performance: SessionPerformance.fromMap(data['performance'] ?? {}),
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
    );
  }
  final String id;
  final String userId;
  final String dailyContentId;
  final DateTime startTime;
  final DateTime? endTime;
  final List<SessionCard> cardsReviewed;
  final SessionPerformance performance;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'dailyContentId': dailyContentId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'cardsReviewed': cardsReviewed.map((card) => card.toMap()).toList(),
      'performance': performance.toMap(),
      'metadata': metadata,
    };
  }
}

class SessionCard {

  SessionCard({
    required this.cardId,
    required this.rating,
    required this.timeSpentSeconds,
    required this.reviewedAt,
    required this.wasCorrect,
    this.strugglePoint,
  });

  factory SessionCard.fromMap(Map<String, dynamic> data) {
    return SessionCard(
      cardId: data['cardId'] ?? '',
      rating: CardRating.values.firstWhere(
        (e) => e.name == data['rating'],
        orElse: () => CardRating.good,
      ),
      timeSpentSeconds: data['timeSpentSeconds'] ?? 0,
      reviewedAt: (data['reviewedAt'] as Timestamp).toDate(),
      wasCorrect: data['wasCorrect'] ?? false,
      strugglePoint: data['strugglePoint'],
    );
  }
  final String cardId;
  final CardRating rating;
  final int timeSpentSeconds;
  final DateTime reviewedAt;
  final bool wasCorrect;
  final String? strugglePoint;

  Map<String, dynamic> toMap() {
    return {
      'cardId': cardId,
      'rating': rating.name,
      'timeSpentSeconds': timeSpentSeconds,
      'reviewedAt': Timestamp.fromDate(reviewedAt),
      'wasCorrect': wasCorrect,
      'strugglePoint': strugglePoint,
    };
  }
}

class SessionPerformance {

  SessionPerformance({
    required this.totalCards,
    required this.againCount,
    required this.hardCount,
    required this.goodCount,
    required this.easyCount,
    required this.accuracy,
    required this.totalTimeMinutes,
    required this.cardsPerMinute,
    required this.strugglePoints,
    required this.masteryLevel,
  });

  factory SessionPerformance.fromMap(Map<String, dynamic> data) {
    return SessionPerformance(
      totalCards: data['totalCards'] ?? 0,
      againCount: data['againCount'] ?? 0,
      hardCount: data['hardCount'] ?? 0,
      goodCount: data['goodCount'] ?? 0,
      easyCount: data['easyCount'] ?? 0,
      accuracy: (data['accuracy'] ?? 0.0).toDouble(),
      totalTimeMinutes: data['totalTimeMinutes'] ?? 0,
      cardsPerMinute: (data['cardsPerMinute'] ?? 0.0).toDouble(),
      strugglePoints: List<String>.from(data['strugglePoints'] ?? []),
      masteryLevel: (data['masteryLevel'] ?? 0.0).toDouble(),
    );
  }
  final int totalCards;
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final double accuracy;
  final int totalTimeMinutes;
  final double cardsPerMinute;
  final List<String> strugglePoints;
  final double masteryLevel;

  Map<String, dynamic> toMap() {
    return {
      'totalCards': totalCards,
      'againCount': againCount,
      'hardCount': hardCount,
      'goodCount': goodCount,
      'easyCount': easyCount,
      'accuracy': accuracy,
      'totalTimeMinutes': totalTimeMinutes,
      'cardsPerMinute': cardsPerMinute,
      'strugglePoints': strugglePoints,
      'masteryLevel': masteryLevel,
    };
  }
}

enum CardRating {
  again,
  hard,
  good,
  easy,
}


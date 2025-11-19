import 'package:cloud_firestore/cloud_firestore.dart';

enum CardRating { again, hard, good, easy }

class Flashcard {
  Flashcard({
    required this.id,
    required this.userId,
    required this.subjectId,
    required this.documentId,
    required this.deckId,
    required this.front,
    required this.back,
    this.hint,
    required this.topic,
    required this.tags,
    required this.difficulty,
    required this.createdAt,
    required this.nextReviewDate,
    required this.reviewCount,
    required this.easeFactor,
    this.lastRating,
    required this.interval,
    required this.repetition,
    required this.totalReviews,
    required this.correctReviews,
    required this.consecutiveCorrect,
    this.lastReviewedAt,
    // NEW FIELDS for concept-test flashcards
    this.type = 'basic',
    this.concept,
    this.conceptNotes,
    this.example,
    this.question,
    this.options,
    this.correctAnswer,
    this.explanation,
    this.attempts = 0,
    this.correctAttempts = 0,
    this.lastResult,
  });

  factory Flashcard.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return Flashcard(
      id: doc.id,
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      documentId: data['documentId'] ?? '',
      deckId: data['deckId'] ?? '',
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      hint: data['hint'],
      topic: data['topic'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      difficulty: data['difficulty'] ?? 1,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      nextReviewDate: data['nextReviewDate'] != null
          ? (data['nextReviewDate'] as Timestamp).toDate()
          : DateTime.now(),
      reviewCount: data['reviewCount'] ?? 0,
      easeFactor: (data['easeFactor'] ?? 2.5).toDouble(),
      lastRating: data['lastRating'] != null
          ? CardRating.values.firstWhere(
              (e) => e.toString().split('.').last == data['lastRating'],
              orElse: () => CardRating.good,
            )
          : null,
      interval: data['interval'] ?? 1,
      repetition: data['repetition'] ?? 0,
      totalReviews: data['totalReviews'] ?? 0,
      correctReviews: data['correctReviews'] ?? 0,
      consecutiveCorrect: data['consecutiveCorrect'] ?? 0,
      lastReviewedAt: data['lastReviewedAt'] != null
          ? (data['lastReviewedAt'] as Timestamp).toDate()
          : null,
      // NEW FIELDS
      type: data['type'] ?? 'basic',
      concept: data['concept'],
      conceptNotes: data['conceptNotes'],
      example: data['example'],
      question: data['question'],
      options:
          data['options'] != null ? List<String>.from(data['options']) : null,
      correctAnswer: data['correctAnswer'],
      explanation: data['explanation'],
      attempts: data['attempts'] ?? 0,
      correctAttempts: data['correctAttempts'] ?? 0,
      lastResult: data['lastResult'],
    );
  }

  /// Create from Map
  factory Flashcard.fromMap(Map<String, dynamic> data) {
    return Flashcard(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      documentId: data['documentId'] ?? '',
      deckId: data['deckId'] ?? '',
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      hint: data['hint'],
      topic: data['topic'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      difficulty: data['difficulty'] ?? 1,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      nextReviewDate: data['nextReviewDate'] is Timestamp
          ? (data['nextReviewDate'] as Timestamp).toDate()
          : data['nextReviewDate'] is String
              ? DateTime.parse(data['nextReviewDate'])
              : DateTime.now(),
      reviewCount: data['reviewCount'] ?? 0,
      easeFactor: (data['easeFactor'] ?? 2.5).toDouble(),
      lastRating: data['lastRating'] != null
          ? CardRating.values.firstWhere(
              (e) => e.toString().split('.').last == data['lastRating'],
              orElse: () => CardRating.good,
            )
          : null,
      interval: data['interval'] ?? 1,
      repetition: data['repetition'] ?? 0,
      totalReviews: data['totalReviews'] ?? 0,
      correctReviews: data['correctReviews'] ?? 0,
      consecutiveCorrect: data['consecutiveCorrect'] ?? 0,
      lastReviewedAt: data['lastReviewedAt'] is Timestamp
          ? (data['lastReviewedAt'] as Timestamp).toDate()
          : data['lastReviewedAt'] is String
              ? DateTime.parse(data['lastReviewedAt'])
              : null,
      // NEW FIELDS
      type: data['type'] ?? 'basic',
      concept: data['concept'],
      conceptNotes: data['conceptNotes'],
      example: data['example'],
      question: data['question'],
      options:
          data['options'] != null ? List<String>.from(data['options']) : null,
      correctAnswer: data['correctAnswer'],
      explanation: data['explanation'],
      attempts: data['attempts'] ?? 0,
      correctAttempts: data['correctAttempts'] ?? 0,
      lastResult: data['lastResult'],
    );
  }
  final String id;
  final String userId;
  final String subjectId;
  final String documentId;
  final String deckId;
  final String front;
  final String back;
  final String? hint;
  final String topic;
  final List<String> tags;
  final int difficulty; // 1-5
  final DateTime createdAt;
  final DateTime nextReviewDate;
  final int reviewCount;
  final double easeFactor; // SRS algorithm
  final CardRating? lastRating;

  // SM-2 Algorithm fields
  final int interval;
  final int repetition;
  final int totalReviews;
  final int correctReviews;
  final int consecutiveCorrect;
  final DateTime? lastReviewedAt;

  // NEW FIELDS for concept-test flashcards (LEARN-THEN-TEST model)
  final String type; // 'basic' or 'concept_test'
  final String? concept; // Concept name/title
  final String? conceptNotes; // Detailed explanation for learning
  final String? example; // Practical example
  final String? question; // Test question
  final List<String>? options; // Multiple choice options
  final int? correctAnswer; // Index of correct option (0-3)
  final String? explanation; // Explanation of why the answer is correct
  final int attempts; // Total answer attempts
  final int correctAttempts; // Number of correct attempts
  final bool? lastResult; // Last answer result (true=correct, false=incorrect)

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subjectId': subjectId,
      'documentId': documentId,
      'deckId': deckId,
      'front': front,
      'back': back,
      'hint': hint,
      'topic': topic,
      'tags': tags,
      'difficulty': difficulty,
      'createdAt': Timestamp.fromDate(createdAt),
      'nextReviewDate': Timestamp.fromDate(nextReviewDate),
      'reviewCount': reviewCount,
      'easeFactor': easeFactor,
      'lastRating': lastRating?.toString().split('.').last,
      'interval': interval,
      'repetition': repetition,
      'totalReviews': totalReviews,
      'correctReviews': correctReviews,
      'consecutiveCorrect': consecutiveCorrect,
      'lastReviewedAt':
          lastReviewedAt != null ? Timestamp.fromDate(lastReviewedAt!) : null,
      // NEW FIELDS
      'type': type,
      'concept': concept,
      'conceptNotes': conceptNotes,
      'example': example,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'attempts': attempts,
      'correctAttempts': correctAttempts,
      'lastResult': lastResult,
    };
  }

  Flashcard copyWith({
    String? id,
    String? userId,
    String? subjectId,
    String? documentId,
    String? deckId,
    String? front,
    String? back,
    String? hint,
    String? topic,
    List<String>? tags,
    int? difficulty,
    DateTime? createdAt,
    DateTime? nextReviewDate,
    int? reviewCount,
    double? easeFactor,
    CardRating? lastRating,
    int? interval,
    int? repetition,
    int? totalReviews,
    int? correctReviews,
    int? consecutiveCorrect,
    DateTime? lastReviewedAt,
    // NEW FIELDS
    String? type,
    String? concept,
    String? conceptNotes,
    String? example,
    String? question,
    List<String>? options,
    int? correctAnswer,
    String? explanation,
    int? attempts,
    int? correctAttempts,
    bool? lastResult,
  }) {
    return Flashcard(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      documentId: documentId ?? this.documentId,
      deckId: deckId ?? this.deckId,
      front: front ?? this.front,
      back: back ?? this.back,
      hint: hint ?? this.hint,
      topic: topic ?? this.topic,
      tags: tags ?? this.tags,
      difficulty: difficulty ?? this.difficulty,
      createdAt: createdAt ?? this.createdAt,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      reviewCount: reviewCount ?? this.reviewCount,
      easeFactor: easeFactor ?? this.easeFactor,
      lastRating: lastRating ?? this.lastRating,
      interval: interval ?? this.interval,
      repetition: repetition ?? this.repetition,
      totalReviews: totalReviews ?? this.totalReviews,
      correctReviews: correctReviews ?? this.correctReviews,
      consecutiveCorrect: consecutiveCorrect ?? this.consecutiveCorrect,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      // NEW FIELDS
      type: type ?? this.type,
      concept: concept ?? this.concept,
      conceptNotes: conceptNotes ?? this.conceptNotes,
      example: example ?? this.example,
      question: question ?? this.question,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation: explanation ?? this.explanation,
      attempts: attempts ?? this.attempts,
      correctAttempts: correctAttempts ?? this.correctAttempts,
      lastResult: lastResult ?? this.lastResult,
    );
  }

  // Calculate next review date based on rating using SM-2 algorithm
  Flashcard updateWithRating(CardRating rating) {
    DateTime newNextReviewDate;
    double newEaseFactor = easeFactor;
    final int newReviewCount = reviewCount + 1;

    switch (rating) {
      case CardRating.again:
        newNextReviewDate = DateTime.now().add(const Duration(minutes: 1));
        newEaseFactor = (easeFactor - 0.2).clamp(1.3, 2.5);
        break;
      case CardRating.hard:
        newNextReviewDate = DateTime.now().add(const Duration(minutes: 10));
        newEaseFactor = (easeFactor - 0.15).clamp(1.3, 2.5);
        break;
      case CardRating.good:
        if (reviewCount == 0) {
          newNextReviewDate = DateTime.now().add(const Duration(days: 1));
        } else if (reviewCount == 1) {
          newNextReviewDate = DateTime.now().add(const Duration(days: 6));
        } else {
          final int days = (easeFactor * (reviewCount - 1)).round();
          newNextReviewDate = DateTime.now().add(Duration(days: days));
        }
        break;
      case CardRating.easy:
        if (reviewCount == 0) {
          newNextReviewDate = DateTime.now().add(const Duration(days: 4));
        } else if (reviewCount == 1) {
          newNextReviewDate = DateTime.now().add(const Duration(days: 6));
        } else {
          final int days = (easeFactor * (reviewCount - 1) * 1.3).round();
          newNextReviewDate = DateTime.now().add(Duration(days: days));
        }
        newEaseFactor = (easeFactor + 0.15).clamp(1.3, 2.5);
        break;
    }

    return copyWith(
      nextReviewDate: newNextReviewDate,
      easeFactor: newEaseFactor,
      reviewCount: newReviewCount,
      lastRating: rating,
    );
  }
}

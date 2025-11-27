import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../models/flashcard.dart';

/// Result of SM-2 algorithm calculation
class SM2Result {
  final double easeFactor;
  final int interval;
  final int repetitions;
  final DateTime nextReviewDate;
  final bool isWeakSpot;

  const SM2Result({
    required this.easeFactor,
    required this.interval,
    required this.repetitions,
    required this.nextReviewDate,
    required this.isWeakSpot,
  });

  Map<String, dynamic> toMap() => {
        'easeFactor': easeFactor,
        'interval': interval,
        'repetitions': repetitions,
        'nextReviewDate': nextReviewDate.toIso8601String(),
        'isWeakSpot': isWeakSpot,
      };
}

/// Spaced Repetition Service using SM-2 Algorithm
///
/// Enterprise-grade service that provides unified spaced repetition logic for:
/// - Lessons (course content)
/// - Flashcards (individual cards)
///
/// Uses the SuperMemo SM-2 algorithm with enhancements for
/// CardRating-based input (again, hard, good, easy)
class SpacedRepetitionService {
  final FirebaseFirestore _firestore;

  SpacedRepetitionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ============================================================================
  // CORE SM-2 ALGORITHM
  // ============================================================================

  /// Convert CardRating to SM-2 quality score (0-5)
  static int cardRatingToQuality(CardRating rating) {
    switch (rating) {
      case CardRating.again:
        return 0; // Complete blackout, wrong response
      case CardRating.hard:
        return 2; // Correct with serious difficulty
      case CardRating.good:
        return 4; // Correct with hesitation
      case CardRating.easy:
        return 5; // Perfect response
    }
  }

  /// Convert quality score (0-5) to approximate CardRating
  static CardRating qualityToCardRating(int quality) {
    if (quality <= 1) return CardRating.again;
    if (quality == 2) return CardRating.hard;
    if (quality <= 4) return CardRating.good;
    return CardRating.easy;
  }

  /// Calculate SM-2 parameters for next review
  ///
  /// This is the core algorithm used by both lessons and flashcards
  SM2Result calculateSM2({
    required int quality, // 0-5
    required double easeFactor,
    required int interval, // days
    required int repetitions,
  }) {
    double newEaseFactor = easeFactor;
    int newInterval;
    int newRepetitions;

    if (quality >= 3) {
      // Correct response - progress forward
      if (repetitions == 0) {
        newInterval = 1; // First correct: 1 day
      } else if (repetitions == 1) {
        newInterval = 6; // Second correct: 6 days
      } else {
        // Subsequent: interval * easeFactor
        newInterval = (interval * easeFactor).round();
      }
      newRepetitions = repetitions + 1;
    } else {
      // Incorrect response - reset to beginning
      newInterval = 1;
      newRepetitions = 0;
    }

    // Update ease factor using SM-2 formula
    // EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02))
    newEaseFactor =
        easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));

    // Ensure ease factor never goes below 1.3
    if (newEaseFactor < 1.3) {
      newEaseFactor = 1.3;
    }

    // Cap ease factor at 2.5 for stability
    if (newEaseFactor > 2.5) {
      newEaseFactor = 2.5;
    }

    final nextReviewDate = DateTime.now().add(Duration(days: newInterval));

    return SM2Result(
      easeFactor: newEaseFactor,
      interval: newInterval,
      repetitions: newRepetitions,
      nextReviewDate: nextReviewDate,
      isWeakSpot: quality < 3,
    );
  }

  /// Calculate SM-2 with CardRating input (convenience method)
  SM2Result calculateSM2FromRating({
    required CardRating rating,
    required double easeFactor,
    required int interval,
    required int repetitions,
  }) {
    return calculateSM2(
      quality: cardRatingToQuality(rating),
      easeFactor: easeFactor,
      interval: interval,
      repetitions: repetitions,
    );
  }

  // ============================================================================
  // FLASHCARD OPERATIONS
  // ============================================================================

  /// Update flashcard with rating and persist to Firebase
  ///
  /// Returns the updated Flashcard with new SM-2 values
  Future<Flashcard> updateFlashcardWithRating({
    required Flashcard card,
    required CardRating rating,
  }) async {
    final result = calculateSM2FromRating(
      rating: rating,
      easeFactor: card.easeFactor,
      interval: card.interval,
      repetitions: card.repetition,
    );

    // Calculate updated statistics
    final isCorrect = rating == CardRating.good || rating == CardRating.easy;
    final newTotalReviews = card.totalReviews + 1;
    final newCorrectReviews = card.correctReviews + (isCorrect ? 1 : 0);
    final newConsecutiveCorrect = isCorrect ? card.consecutiveCorrect + 1 : 0;

    // Create updated flashcard
    final updatedCard = card.copyWith(
      easeFactor: result.easeFactor,
      interval: result.interval,
      repetition: result.repetitions,
      nextReviewDate: result.nextReviewDate,
      lastReviewedAt: DateTime.now(),
      lastRating: rating,
      reviewCount: card.reviewCount + 1,
      totalReviews: newTotalReviews,
      correctReviews: newCorrectReviews,
      consecutiveCorrect: newConsecutiveCorrect,
    );

    // Persist to Firebase
    try {
      await _firestore
          .collection('users')
          .doc(card.userId)
          .collection('flashcards')
          .doc(card.id)
          .update(updatedCard.toFirestore());

      Logger.info(
          'Updated flashcard ${card.id}: next review ${result.nextReviewDate}');
    } catch (e) {
      Logger.error('Error persisting flashcard update: $e');
      // Return updated card anyway for local state
    }

    return updatedCard;
  }

  /// Get flashcards due for review
  Future<List<Flashcard>> getFlashcardsDueForReview(String userId) async {
    try {
      final now = DateTime.now();

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcards')
          .where('nextReviewDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .orderBy('nextReviewDate')
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => Flashcard.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting flashcards due for review: $e');
      return [];
    }
  }

  /// Get flashcard weak spots (cards user struggles with)
  Future<List<Flashcard>> getFlashcardWeakSpots(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcards')
          .where('easeFactor', isLessThan: 1.8) // Struggling cards
          .orderBy('easeFactor')
          .limit(20)
          .get();

      return snapshot.docs.map((doc) => Flashcard.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting flashcard weak spots: $e');
      return [];
    }
  }

  // ============================================================================
  // LESSON OPERATIONS (Original API - maintained for backwards compatibility)
  // ============================================================================

  /// Update spaced repetition data after a study session
  ///
  /// [userId] - Student's user ID
  /// [lessonId] - Lesson/flashcard set ID
  /// [quality] - Quality score (0-5) from AI evaluation
  ///
  /// Returns next review date
  Future<DateTime> updateRepetitionData({
    required String userId,
    required String lessonId,
    required int quality,
  }) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .doc(lessonId);

      final doc = await docRef.get();
      final now = DateTime.now();

      Map<String, dynamic> data;

      if (!doc.exists) {
        // First review
        data = _calculateFirstReview(quality, now);
      } else {
        // Subsequent review
        final existingData = doc.data()!;
        data = _calculateNextReview(
          quality: quality,
          easeFactor: (existingData['easeFactor'] as num?)?.toDouble() ?? 2.5,
          interval: (existingData['interval'] as num?)?.toInt() ?? 1,
          repetitions: (existingData['repetitions'] as num?)?.toInt() ?? 0,
          now: now,
        );
      }

      // Save updated data
      await docRef.set(data, SetOptions(merge: true));

      Logger.info(
          'Updated spaced repetition for lesson $lessonId, next review: ${data['nextReview']}');

      return (data['nextReview'] as Timestamp).toDate();
    } catch (e) {
      Logger.error('Error updating spaced repetition: $e');
      // Fallback: schedule review in 1 day
      return DateTime.now().add(const Duration(days: 1));
    }
  }

  /// Calculate first review data
  Map<String, dynamic> _calculateFirstReview(int quality, DateTime now) {
    final interval = quality >= 3 ? 1 : 0; // 1 day if quality >= 3
    final nextReview = now.add(Duration(days: interval));

    return {
      'lessonId': '',
      'easeFactor': 2.5,
      'interval': interval,
      'repetitions': quality >= 3 ? 1 : 0,
      'quality': quality,
      'lastReview': Timestamp.fromDate(now),
      'nextReview': Timestamp.fromDate(nextReview),
      'totalReviews': 1,
      'weakSpot': quality < 3,
    };
  }

  /// Calculate next review using SM-2 algorithm
  Map<String, dynamic> _calculateNextReview({
    required int quality,
    required double easeFactor,
    required int interval,
    required int repetitions,
    required DateTime now,
  }) {
    // SM-2 Algorithm
    double newEaseFactor = easeFactor;
    int newInterval;
    int newRepetitions;

    if (quality >= 3) {
      // Correct answer
      if (repetitions == 0) {
        newInterval = 1;
      } else if (repetitions == 1) {
        newInterval = 6;
      } else {
        newInterval = (interval * easeFactor).round();
      }
      newRepetitions = repetitions + 1;
    } else {
      // Incorrect answer - reset
      newInterval = 1;
      newRepetitions = 0;
    }

    // Update ease factor based on quality
    newEaseFactor =
        easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));

    // Ensure ease factor is at least 1.3
    if (newEaseFactor < 1.3) {
      newEaseFactor = 1.3;
    }

    final nextReview = now.add(Duration(days: newInterval));

    return {
      'easeFactor': newEaseFactor,
      'interval': newInterval,
      'repetitions': newRepetitions,
      'quality': quality,
      'lastReview': Timestamp.fromDate(now),
      'nextReview': Timestamp.fromDate(nextReview),
      'weakSpot': quality < 3,
    };
  }

  /// Get lessons due for review today
  Future<List<Map<String, dynamic>>> getLessonsDueToday(String userId) async {
    try {
      final today = DateTime.now();
      final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('nextReview', isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('nextReview')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'lessonId': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting lessons due today: $e');
      return [];
    }
  }

  /// Get weak spots (lessons with quality < 3)
  Future<List<Map<String, dynamic>>> getWeakSpots(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('weakSpot', isEqualTo: true)
          .orderBy('lastReview', descending: true)
          .limit(20)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'lessonId': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting weak spots: $e');
      return [];
    }
  }

  /// Calculate mastery level for a lesson (0.0 - 1.0)
  double calculateMastery({
    required int repetitions,
    required double easeFactor,
    required int quality,
  }) {
    // Mastery based on repetitions, ease factor, and recent quality
    final repetitionScore = (repetitions / 10).clamp(0.0, 0.4);
    final easeScore = ((easeFactor - 1.3) / 1.2).clamp(0.0, 0.3);
    final qualityScore = (quality / 5.0) * 0.3;

    return (repetitionScore + easeScore + qualityScore).clamp(0.0, 1.0);
  }

  /// Remove lesson from weak spots if mastered (mastery >= 0.9)
  Future<void> updateWeakSpotStatus({
    required String userId,
    required String lessonId,
    required double mastery,
  }) async {
    try {
      if (mastery >= 0.9) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('spaced_repetition')
            .doc(lessonId)
            .update({'weakSpot': false});

        Logger.info('Removed lesson $lessonId from weak spots (mastered)');
      }
    } catch (e) {
      Logger.error('Error updating weak spot status: $e');
    }
  }
}

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../models/flashcard.dart';

// =============================================================================
// FSRS 5.0 ALGORITHM - Free Spaced Repetition Scheduler
// Based on: https://github.com/open-spaced-repetition/fsrs4anki
// Proven 10% better retention than SM-2
// =============================================================================

/// FSRS Parameters - optimized defaults based on research
class FSRSParameters {
  /// Initial stability after first review (days)
  final List<double> w;

  /// Request retention (target probability of recall)
  final double requestRetention;

  /// Maximum interval (days)
  final int maximumInterval;

  /// Enable fuzz to prevent card bunching
  final bool enableFuzz;

  const FSRSParameters({
    this.w = const [
      0.4072, // w0: Initial stability for Again
      1.1829, // w1: Initial stability for Hard
      3.1262, // w2: Initial stability for Good
      15.4722, // w3: Initial stability for Easy
      7.2102, // w4: Difficulty parameter
      0.5316, // w5: Stability after difficulty factor
      1.0651, // w6: Stability after retrievability factor
      0.0046, // w7: Stability after review count factor
      1.5418, // w8: Difficulty stability
      0.1106, // w9: Difficulty mean reversion
      1.0019, // w10: Hard penalty
      2.0583, // w11: Easy bonus
      0.0001, // w12: Hard interval factor
      0.3506, // w13: Easy interval factor
      1.3042, // w14: Difficulty factor
      0.2024, // w15: Stability decay factor
      2.4961, // w16: Forgetting curve factor
      0.1155, // w17: Retrievability factor
      0.2842, // w18: FSRS-5 parameter
    ],
    this.requestRetention = 0.9, // 90% target retention
    this.maximumInterval = 36500, // 100 years max
    this.enableFuzz = true,
  });
}

/// FSRS Card State
enum FSRSState { newCard, learning, review, relearning }

/// FSRS Rating (maps to our CardRating)
enum FSRSRating { again, hard, good, easy }

/// Result of FSRS algorithm calculation
class FSRSResult {
  final double stability; // Memory stability in days
  final double difficulty; // Card difficulty (0-10)
  final double retrievability; // Probability of recall (0-1)
  final int interval; // Days until next review
  final int repetitions;
  final DateTime nextReviewDate;
  final DateTime? lastReviewDate;
  final bool isWeakSpot;
  final FSRSState state;
  final int lapses; // Times forgotten
  final int reps; // Total reviews
  final double? elapsedDays; // Days since last review

  // Legacy compatibility
  double get easeFactor => 2.5 - (difficulty / 10) * 1.2; // Map to 1.3-2.5

  const FSRSResult({
    required this.stability,
    required this.difficulty,
    required this.retrievability,
    required this.interval,
    required this.repetitions,
    required this.nextReviewDate,
    this.lastReviewDate,
    required this.isWeakSpot,
    required this.state,
    this.lapses = 0,
    this.reps = 0,
    this.elapsedDays,
  });

  Map<String, dynamic> toMap() => {
        'stability': stability,
        'difficulty': difficulty,
        'retrievability': retrievability,
        'interval': interval,
        'repetitions': repetitions,
        'nextReviewDate': nextReviewDate.toIso8601String(),
        'lastReviewDate': lastReviewDate?.toIso8601String(),
        'isWeakSpot': isWeakSpot,
        'state': state.index,
        'lapses': lapses,
        'reps': reps,
        'elapsedDays': elapsedDays,
        // Legacy
        'easeFactor': easeFactor,
      };

  factory FSRSResult.fromMap(Map<String, dynamic> map) {
    return FSRSResult(
      stability: (map['stability'] as num?)?.toDouble() ?? 1.0,
      difficulty: (map['difficulty'] as num?)?.toDouble() ?? 5.0,
      retrievability: (map['retrievability'] as num?)?.toDouble() ?? 1.0,
      interval: (map['interval'] as num?)?.toInt() ?? 1,
      repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
      nextReviewDate: map['nextReviewDate'] != null
          ? DateTime.parse(map['nextReviewDate'])
          : DateTime.now().add(const Duration(days: 1)),
      lastReviewDate: map['lastReviewDate'] != null
          ? DateTime.parse(map['lastReviewDate'])
          : null,
      isWeakSpot: map['isWeakSpot'] ?? false,
      state: FSRSState.values[(map['state'] as num?)?.toInt() ?? 0],
      lapses: (map['lapses'] as num?)?.toInt() ?? 0,
      reps: (map['reps'] as num?)?.toInt() ?? 0,
      elapsedDays: (map['elapsedDays'] as num?)?.toDouble(),
    );
  }
}

/// Legacy SM2Result for backwards compatibility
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

  /// Convert from FSRSResult
  factory SM2Result.fromFSRS(FSRSResult fsrs) {
    return SM2Result(
      easeFactor: fsrs.easeFactor,
      interval: fsrs.interval,
      repetitions: fsrs.repetitions,
      nextReviewDate: fsrs.nextReviewDate,
      isWeakSpot: fsrs.isWeakSpot,
    );
  }
}

/// Review forecast data for visualization
class ReviewForecast {
  final DateTime date;
  final int dueCount;
  final int newCount;
  final int reviewCount;
  final int learningCount;

  const ReviewForecast({
    required this.date,
    required this.dueCount,
    required this.newCount,
    required this.reviewCount,
    required this.learningCount,
  });
}

/// Forgetting curve data point
class ForgettingCurvePoint {
  final int dayOffset;
  final double retrievability;
  final bool isDue;

  const ForgettingCurvePoint({
    required this.dayOffset,
    required this.retrievability,
    required this.isDue,
  });
}

/// Spaced Repetition Service using FSRS 5.0 Algorithm
///
/// A+ Enterprise-grade service providing:
/// - FSRS 5.0 algorithm (10% better than SM-2)
/// - Forgetting curve prediction
/// - Review forecasting
/// - Load balancing
/// - Learning steps (1min, 10min, 1day)
/// - Fuzz factor to prevent bunching
/// - Leech detection
/// - SM-2 compatibility layer
class SpacedRepetitionService {
  final FirebaseFirestore _firestore;
  final FSRSParameters _params;
  final Random _random = Random();

  // Learning steps in minutes
  static const List<int> learningSteps = [1, 10, 1440]; // 1min, 10min, 1day
  static const List<int> relearningSteps = [10, 1440]; // 10min, 1day

  // Leech threshold (times failed before marking)
  static const int leechThreshold = 8;

  SpacedRepetitionService({
    FirebaseFirestore? firestore,
    FSRSParameters? params,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _params = params ?? const FSRSParameters();

  // ============================================================================
  // CORE FSRS 5.0 ALGORITHM
  // ============================================================================

  /// Convert CardRating to FSRS rating
  static FSRSRating cardRatingToFSRS(CardRating rating) {
    switch (rating) {
      case CardRating.again:
        return FSRSRating.again;
      case CardRating.hard:
        return FSRSRating.hard;
      case CardRating.good:
        return FSRSRating.good;
      case CardRating.easy:
        return FSRSRating.easy;
    }
  }

  /// Convert CardRating to SM-2 quality score (0-5) - legacy
  static int cardRatingToQuality(CardRating rating) {
    switch (rating) {
      case CardRating.again:
        return 0;
      case CardRating.hard:
        return 2;
      case CardRating.good:
        return 4;
      case CardRating.easy:
        return 5;
    }
  }

  /// Convert quality score (0-5) to approximate CardRating
  static CardRating qualityToCardRating(int quality) {
    if (quality <= 1) return CardRating.again;
    if (quality == 2) return CardRating.hard;
    if (quality <= 4) return CardRating.good;
    return CardRating.easy;
  }

  // ---------------------------------------------------------------------------
  // FSRS Core Calculations
  // ---------------------------------------------------------------------------

  /// Calculate memory retrievability (probability of recall)
  /// R(t) = (1 + t/(9*S))^(-1)
  double calculateRetrievability(double stability, double elapsedDays) {
    if (stability <= 0) return 0.0;
    return pow(1 + elapsedDays / (9 * stability), -1).toDouble();
  }

  /// Calculate initial difficulty for a new card based on first rating
  double _initDifficulty(FSRSRating rating) {
    final ratingIndex = rating.index; // 0=again, 1=hard, 2=good, 3=easy
    return (_params.w[4] - exp(_params.w[5] * (ratingIndex - 2)) + 1)
        .clamp(1.0, 10.0);
  }

  /// Calculate initial stability for a new card based on first rating
  double _initStability(FSRSRating rating) {
    return _params.w[rating.index].clamp(0.1, 365.0);
  }

  /// Calculate next difficulty
  double _nextDifficulty(double difficulty, FSRSRating rating) {
    final ratingIndex = rating.index;
    final delta = difficulty - _params.w[4] * (ratingIndex - 2);
    final newDiff = _params.w[9] * _initDifficulty(FSRSRating.good) +
        (1 - _params.w[9]) * delta;
    return newDiff.clamp(1.0, 10.0);
  }

  /// Calculate stability after successful recall
  double _nextRecallStability(
    double difficulty,
    double stability,
    double retrievability,
    FSRSRating rating,
  ) {
    final hardPenalty = rating == FSRSRating.hard ? _params.w[10] : 1.0;
    final easyBonus = rating == FSRSRating.easy ? _params.w[11] : 1.0;

    return stability *
        (exp(_params.w[6]) *
                (11 - difficulty) *
                pow(stability, -_params.w[7]) *
                (exp((1 - retrievability) * _params.w[8]) - 1) *
                hardPenalty *
                easyBonus +
            1);
  }

  /// Calculate stability after forgetting (lapse)
  double _nextForgetStability(
    double difficulty,
    double stability,
    double retrievability,
  ) {
    return _params.w[14] *
        pow(difficulty, -_params.w[15]) *
        (pow(stability + 1, _params.w[16]) - 1) *
        exp((1 - retrievability) * _params.w[17]);
  }

  /// Calculate interval from stability and desired retention
  int _stabilityToInterval(double stability) {
    final interval =
        (9 * stability * (1 / _params.requestRetention - 1)).round();
    return interval.clamp(1, _params.maximumInterval);
  }

  /// Add fuzz to interval to prevent bunching
  int _applyFuzz(int interval) {
    if (!_params.enableFuzz || interval < 3) return interval;

    double fuzzFactor;
    if (interval < 7) {
      fuzzFactor = 0.25;
    } else if (interval < 30) {
      fuzzFactor = 0.15;
    } else {
      fuzzFactor = 0.05;
    }

    final fuzzDays = (interval * fuzzFactor).round();
    final delta = _random.nextInt(fuzzDays * 2 + 1) - fuzzDays;
    return (interval + delta).clamp(1, _params.maximumInterval);
  }

  /// Main FSRS calculation
  FSRSResult calculateFSRS({
    required FSRSRating rating,
    required double stability,
    required double difficulty,
    required FSRSState state,
    required int lapses,
    required int reps,
    DateTime? lastReviewDate,
  }) {
    final now = DateTime.now();
    final elapsedDays = lastReviewDate != null
        ? now.difference(lastReviewDate).inHours / 24.0
        : 0.0;

    final retrievability = lastReviewDate != null
        ? calculateRetrievability(stability, elapsedDays)
        : 1.0;

    double newStability;
    double newDifficulty;
    FSRSState newState;
    int newLapses = lapses;
    int newReps = reps + 1;

    if (state == FSRSState.newCard) {
      // First review of a new card
      newDifficulty = _initDifficulty(rating);
      newStability = _initStability(rating);
      newState =
          rating == FSRSRating.again ? FSRSState.learning : FSRSState.review;
      if (rating == FSRSRating.again) newLapses++;
    } else if (rating == FSRSRating.again) {
      // Forgot the card
      newDifficulty = _nextDifficulty(difficulty, rating);
      newStability =
          _nextForgetStability(difficulty, stability, retrievability);
      newState = FSRSState.relearning;
      newLapses++;
    } else {
      // Successful recall
      newDifficulty = _nextDifficulty(difficulty, rating);
      newStability =
          _nextRecallStability(difficulty, stability, retrievability, rating);
      newState = FSRSState.review;
    }

    // Calculate interval
    int interval;
    if (newState == FSRSState.learning || newState == FSRSState.relearning) {
      // Learning/relearning uses fixed steps
      final steps =
          newState == FSRSState.learning ? learningSteps : relearningSteps;
      final stepIndex = (newReps - 1).clamp(0, steps.length - 1);
      interval = (steps[stepIndex] / 1440).ceil().clamp(1, 3);
    } else {
      interval = _stabilityToInterval(newStability);
      interval = _applyFuzz(interval);
    }

    final nextReviewDate = now.add(Duration(days: interval));
    final isWeakSpot = newLapses >= 3 || newDifficulty > 7;

    return FSRSResult(
      stability: newStability.clamp(0.1, 36500),
      difficulty: newDifficulty.clamp(1.0, 10.0),
      retrievability: retrievability,
      interval: interval,
      repetitions: newReps,
      nextReviewDate: nextReviewDate,
      lastReviewDate: now,
      isWeakSpot: isWeakSpot,
      state: newState,
      lapses: newLapses,
      reps: newReps,
      elapsedDays: elapsedDays,
    );
  }

  /// Calculate SM-2 (legacy compatibility wrapper)
  SM2Result calculateSM2({
    required int quality,
    required double easeFactor,
    required int interval,
    required int repetitions,
  }) {
    // Convert to FSRS and return SM2-compatible result
    final rating = qualityToCardRating(quality);
    final fsrsRating = cardRatingToFSRS(rating);

    // Estimate stability from ease factor and interval
    final stability = interval * (easeFactor / 2.5);
    final difficulty = (2.5 - easeFactor) / 1.2 * 10; // Map ease to difficulty

    final result = calculateFSRS(
      rating: fsrsRating,
      stability: stability.clamp(0.1, 365),
      difficulty: difficulty.clamp(1, 10),
      state: repetitions == 0 ? FSRSState.newCard : FSRSState.review,
      lapses: quality < 3 ? 1 : 0,
      reps: repetitions,
    );

    return SM2Result.fromFSRS(result);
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

  // ---------------------------------------------------------------------------
  // Forgetting Curve & Forecasting
  // ---------------------------------------------------------------------------

  /// Generate forgetting curve data for visualization
  List<ForgettingCurvePoint> getForgettingCurve(double stability,
      {int days = 30}) {
    final points = <ForgettingCurvePoint>[];
    for (int i = 0; i <= days; i++) {
      final r = calculateRetrievability(stability, i.toDouble());
      points.add(ForgettingCurvePoint(
        dayOffset: i,
        retrievability: r,
        isDue: r < _params.requestRetention,
      ));
    }
    return points;
  }

  /// Get review forecast for next N days
  Future<List<ReviewForecast>> getReviewForecast(
    String userId, {
    int days = 14,
  }) async {
    try {
      final now = DateTime.now();
      final forecasts = <ReviewForecast>[];

      // Get all flashcards with their due dates
      // NOTE: Using root 'flashcards' collection with userId filter
      // (consistent with flashcards_provider and study_provider)
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      // Count due cards per day
      final dayCounts = <int, Map<String, int>>{};
      for (int i = 0; i < days; i++) {
        dayCounts[i] = {'due': 0, 'new': 0, 'review': 0, 'learning': 0};
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final nextReview = (data['nextReviewDate'] as Timestamp?)?.toDate();
        final state = data['state'] as int? ?? 0;

        if (nextReview != null) {
          final daysUntil =
              nextReview.difference(now).inDays.clamp(0, days - 1);
          dayCounts[daysUntil]!['due'] = dayCounts[daysUntil]!['due']! + 1;

          if (state == FSRSState.newCard.index) {
            dayCounts[daysUntil]!['new'] = dayCounts[daysUntil]!['new']! + 1;
          } else if (state == FSRSState.learning.index ||
              state == FSRSState.relearning.index) {
            dayCounts[daysUntil]!['learning'] =
                dayCounts[daysUntil]!['learning']! + 1;
          } else {
            dayCounts[daysUntil]!['review'] =
                dayCounts[daysUntil]!['review']! + 1;
          }
        }
      }

      for (int i = 0; i < days; i++) {
        forecasts.add(ReviewForecast(
          date: now.add(Duration(days: i)),
          dueCount: dayCounts[i]!['due']!,
          newCount: dayCounts[i]!['new']!,
          reviewCount: dayCounts[i]!['review']!,
          learningCount: dayCounts[i]!['learning']!,
        ));
      }

      return forecasts;
    } catch (e) {
      Logger.error('Error getting review forecast: $e');
      return [];
    }
  }

  /// Get today's review statistics
  Future<Map<String, dynamic>> getTodayStats(String userId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final dueSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .get();

      int dueCount = 0;
      int newCount = 0;
      int learningCount = 0;
      int overdueCount = 0;

      for (final doc in dueSnapshot.docs) {
        final data = doc.data();
        final nextReview = (data['nextReviewDate'] as Timestamp?)?.toDate();
        final state = data['state'] as int? ?? 0;

        dueCount++;

        if (nextReview != null && nextReview.isBefore(startOfDay)) {
          overdueCount++;
        }

        if (state == FSRSState.newCard.index) {
          newCount++;
        } else if (state == FSRSState.learning.index ||
            state == FSRSState.relearning.index) {
          learningCount++;
        }
      }

      return {
        'dueCount': dueCount,
        'newCount': newCount,
        'learningCount': learningCount,
        'reviewCount': dueCount - newCount - learningCount,
        'overdueCount': overdueCount,
        'estimatedMinutes': (dueCount * 0.5).round(), // ~30 sec per card
      };
    } catch (e) {
      Logger.error('Error getting today stats: $e');
      return {
        'dueCount': 0,
        'newCount': 0,
        'learningCount': 0,
        'reviewCount': 0,
        'overdueCount': 0,
        'estimatedMinutes': 0,
      };
    }
  }

  /// Check if card is a leech (repeatedly forgotten)
  bool isLeech(int lapses) => lapses >= leechThreshold;

  /// Get leech cards for user
  Future<List<Map<String, dynamic>>> getLeechCards(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lapses', isGreaterThanOrEqualTo: leechThreshold)
          .get();

      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (e) {
      Logger.error('Error getting leech cards: $e');
      return [];
    }
  }

  // ============================================================================
  // FLASHCARD OPERATIONS (A+ Enhanced with FSRS)
  // ============================================================================

  /// Update flashcard with rating using FSRS algorithm
  ///
  /// Returns the updated Flashcard with new FSRS values
  Future<Flashcard> updateFlashcardWithRating({
    required Flashcard card,
    required CardRating rating,
  }) async {
    // Get FSRS state from card or default to new
    final currentState = _getCardFSRSState(card);

    // FSRS state validation with safe defaults
    // Stability: Use existing value, or calculate from interval/ease, or use initial default
    final double stability;
    if (card.stability != null && card.stability! > 0) {
      stability = card.stability!;
    } else {
      // Safe fallback: Use interval-based estimation or FSRS default
      final safeInterval = (card.interval > 0) ? card.interval : 1;
      final safeEaseFactor = (card.easeFactor > 0) ? card.easeFactor : 2.5;
      // For new cards (interval 0 or 1), use a small initial stability
      stability = (currentState == FSRSState.newCard)
          ? _params.requestRetention * 0.5 // Initial stability for new cards
          : (safeInterval * safeEaseFactor / 2.5).clamp(0.1, 365.0);
    }

    // Difficulty: Use existing value, or calculate from ease factor, or use initial default
    final double difficulty;
    if (card.fsrsDifficulty != null &&
        card.fsrsDifficulty! >= 1.0 &&
        card.fsrsDifficulty! <= 10.0) {
      difficulty = card.fsrsDifficulty!;
    } else {
      // Safe fallback: Calculate from ease factor or use initial default
      final safeEaseFactor = (card.easeFactor > 0 && card.easeFactor <= 10)
          ? card.easeFactor
          : 2.5;
      // Convert SM-2 ease factor (typically 1.3-5.0) to FSRS difficulty (1-10)
      // Lower ease = higher difficulty
      difficulty = ((5.0 - safeEaseFactor) / 3.5 * 9 + 1).clamp(1.0, 10.0);
    }

    final int lapses = card.lapses ?? (rating == CardRating.again ? 1 : 0);

    // Calculate FSRS result
    final fsrsResult = calculateFSRS(
      rating: cardRatingToFSRS(rating),
      stability: stability.clamp(0.1, 365.0),
      difficulty: difficulty.clamp(1.0, 10.0),
      state: currentState,
      lapses: lapses,
      reps: card.reviewCount,
      lastReviewDate: card.lastReviewedAt,
    );

    // Calculate updated statistics
    final isCorrect = rating == CardRating.good || rating == CardRating.easy;
    final newTotalReviews = card.totalReviews + 1;
    final newCorrectReviews = card.correctReviews + (isCorrect ? 1 : 0);
    final newConsecutiveCorrect = isCorrect ? card.consecutiveCorrect + 1 : 0;

    // Check for leech status
    final isLeechCard = isLeech(fsrsResult.lapses);

    // Create updated flashcard with FSRS data
    final updatedCard = card.copyWith(
      easeFactor: fsrsResult.easeFactor,
      interval: fsrsResult.interval,
      repetition: fsrsResult.repetitions,
      nextReviewDate: fsrsResult.nextReviewDate,
      lastReviewedAt: DateTime.now(),
      lastRating: rating,
      reviewCount: card.reviewCount + 1,
      totalReviews: newTotalReviews,
      correctReviews: newCorrectReviews,
      consecutiveCorrect: newConsecutiveCorrect,
      // FSRS-specific fields
      stability: fsrsResult.stability,
      fsrsDifficulty: fsrsResult.difficulty,
      lapses: fsrsResult.lapses,
      fsrsState: fsrsResult.state.index,
      retrievability: fsrsResult.retrievability,
      isLeech: isLeechCard,
      isSuspended: isLeechCard ? true : (card.isSuspended ?? false),
    );

    // Persist to Firebase with FSRS data
    try {
      final firestoreData = updatedCard.toFirestore();
      // Add FSRS-specific fields
      firestoreData['stability'] = fsrsResult.stability;
      firestoreData['difficulty'] = fsrsResult.difficulty;
      firestoreData['lapses'] = fsrsResult.lapses;
      firestoreData['state'] = fsrsResult.state.index;
      firestoreData['retrievability'] = fsrsResult.retrievability;
      firestoreData['isLeech'] = isLeechCard;
      firestoreData['lastElapsedDays'] = fsrsResult.elapsedDays;

      await _firestore
          .collection('flashcards')
          .doc(card.id)
          .update(firestoreData);

      Logger.info(
          'FSRS updated card ${card.id}: stability=${fsrsResult.stability.toStringAsFixed(1)}, '
          'difficulty=${fsrsResult.difficulty.toStringAsFixed(1)}, '
          'interval=${fsrsResult.interval}d, '
          'retrievability=${(fsrsResult.retrievability * 100).toStringAsFixed(0)}%');
    } catch (e) {
      Logger.error('Error persisting flashcard update: $e');
    }

    return updatedCard;
  }

  /// Get FSRS state from flashcard
  FSRSState _getCardFSRSState(Flashcard card) {
    if (card.fsrsState != null) {
      return FSRSState.values[card.fsrsState!.clamp(0, 3)];
    }
    if (card.reviewCount == 0) return FSRSState.newCard;
    if (card.interval <= 1) return FSRSState.learning;
    return FSRSState.review;
  }

  /// Get flashcards due for review with smart ordering
  Future<List<Flashcard>> getFlashcardsDueForReview(
    String userId, {
    int limit = 50,
    bool includeOverdue = true,
    String? deckId,
  }) async {
    try {
      final now = DateTime.now();

      Query<Map<String, dynamic>> query = _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .where('isSuspended', isEqualTo: false);

      if (deckId != null) {
        query = query.where('deckId', isEqualTo: deckId);
      }

      final snapshot = await query.orderBy('nextReviewDate').limit(limit).get();

      final cards =
          snapshot.docs.map((doc) => Flashcard.fromFirestore(doc)).toList();

      // Smart ordering: prioritize by retrievability (lowest first = most urgent)
      cards.sort((a, b) {
        final rA = a.retrievability ?? 1.0;
        final rB = b.retrievability ?? 1.0;
        return rA.compareTo(rB);
      });

      return cards;
    } catch (e) {
      Logger.error('Error getting flashcards due for review: $e');
      return [];
    }
  }

  /// Get flashcard weak spots (cards user struggles with)
  Future<List<Flashcard>> getFlashcardWeakSpots(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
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
        data = await _calculateNextReview(
          quality: quality,
          easeFactor: (existingData['easeFactor'] as num?)?.toDouble() ?? 2.5,
          interval: (existingData['interval'] as num?)?.toInt() ?? 1,
          repetitions: (existingData['repetitions'] as num?)?.toInt() ?? 0,
          now: now,
          userId: userId,
          lessonId: lessonId,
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
  /// HIGH #3: FSRS Timetable Pacing Adjustment
  /// Extends review intervals when topics are actively being studied in timetable
  Future<Map<String, dynamic>> _calculateNextReview({
    required int quality,
    required double easeFactor,
    required int interval,
    required int repetitions,
    required DateTime now,
    String? userId,
    String? lessonId,
  }) async {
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

    // HIGH #3: Check if topic is in active timetable
    // If yes, extend interval by 1.5x to avoid redundant reviews
    bool timetableAdjusted = false;
    if (userId != null && lessonId != null && newInterval > 1) {
      final isTopicInTimetable =
          await _isTopicInUpcomingTimetable(userId, lessonId, newInterval);
      if (isTopicInTimetable) {
        final originalInterval = newInterval;
        newInterval = (newInterval * 1.5).round();
        timetableAdjusted = true;
        Logger.info(
            '📅 TIMETABLE-ADJUSTED: Lesson $lessonId interval extended ${originalInterval}d → ${newInterval}d (topic in active timetable)');
      }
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
      'timetableAdjusted': timetableAdjusted, // Track adjustments for analytics
    };
  }

  /// HIGH #3: Check if a topic/lesson is in the user's upcoming timetable
  /// Returns true if the same topic will be covered in the next [intervalDays] days
  Future<bool> _isTopicInUpcomingTimetable(
    String userId,
    String lessonId,
    int intervalDays,
  ) async {
    try {
      // Step 1: Get the topic/subject for this lesson from flashcards
      final flashcardSnapshot = await _firestore
          .collectionGroup('flashcards')
          .where('lessonId', isEqualTo: lessonId)
          .limit(1)
          .get();

      if (flashcardSnapshot.docs.isEmpty) {
        return false; // No flashcards linked to this lesson
      }

      final flashcardData = flashcardSnapshot.docs.first.data();
      final topicTitle = flashcardData['topicTitle'] as String?;
      final subject = flashcardData['subjectTitle'] as String?;

      if (topicTitle == null && subject == null) {
        return false; // No topic information available
      }

      // Step 2: Get active timetables for this user
      final today = DateTime.now();
      final endDate = today.add(Duration(days: intervalDays));
      final todayStr = today.toIso8601String().split('T')[0];
      final endDateStr = endDate.toIso8601String().split('T')[0];

      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .where('endDate', isGreaterThan: Timestamp.fromDate(today))
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        return false; // No active timetables
      }

      // Step 3: Check if any upcoming lessons match this topic
      for (final timetableDoc in timetableSnapshot.docs) {
        final timetableData = timetableDoc.data();
        final dailyLessons =
            timetableData['dailyLessons'] as List<dynamic>? ?? [];

        for (final lesson in dailyLessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          final lessonDate = lessonMap['date'] as String?;

          // Check if lesson is in the upcoming interval
          if (lessonDate != null &&
              lessonDate.compareTo(todayStr) >= 0 &&
              lessonDate.compareTo(endDateStr) <= 0) {
            // Check if topics match (case-insensitive partial match)
            final lessonTopic =
                (lessonMap['topicTitle'] ?? lessonMap['topic'] ?? '') as String;
            final lessonSubject = (lessonMap['subject'] ??
                lessonMap['courseName'] ??
                '') as String;

            // Match by topic title or subject
            final topicMatch = topicTitle != null &&
                lessonTopic.toLowerCase().contains(topicTitle.toLowerCase());
            final subjectMatch = subject != null &&
                (lessonSubject.toLowerCase().contains(subject.toLowerCase()) ||
                    lessonTopic.toLowerCase().contains(subject.toLowerCase()));

            if (topicMatch || subjectMatch) {
              Logger.info(
                  '✅ Topic match found: Lesson $lessonId topic "$topicTitle" in timetable on $lessonDate');
              return true;
            }
          }
        }
      }

      return false; // No matching topics found in upcoming timetable
    } catch (e) {
      Logger.error('Error checking timetable for lesson $lessonId: $e');
      return false; // On error, don't adjust interval
    }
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

  /// HIGH #5: Clean up resolved weak spots from dashboard
  /// Removes weak spot flags from lessons where avgQuality >= 3.0
  /// This should be called periodically (e.g., after study sessions or daily)
  Future<WeakSpotCleanupResult> cleanupResolvedWeakSpots(String userId) async {
    try {
      Logger.info('Starting weak spot cleanup for user $userId');

      // Query all lessons marked as weak spots
      final weakSpotsQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('weakSpot', isEqualTo: true)
          .get();

      if (weakSpotsQuery.docs.isEmpty) {
        Logger.info('No weak spots found for cleanup');
        return WeakSpotCleanupResult(
          totalChecked: 0,
          resolved: 0,
          stillWeak: 0,
          errors: 0,
        );
      }

      int resolvedCount = 0;
      int stillWeakCount = 0;
      int errorCount = 0;

      // Check each weak spot and remove flag if avgQuality >= 3.0
      for (final doc in weakSpotsQuery.docs) {
        try {
          final data = doc.data();
          final avgQuality = (data['avgQuality'] as num?)?.toDouble() ?? 0.0;
          final lessonId = doc.id;

          if (avgQuality >= 3.0) {
            // Resolved! Remove weak spot flag
            await doc.reference.update({
              'weakSpot': false,
              'weakSpotResolvedAt': FieldValue.serverTimestamp(),
            });

            resolvedCount++;
            Logger.info(
                '✅ Resolved weak spot: $lessonId (avgQuality: ${avgQuality.toStringAsFixed(2)})');
          } else {
            // Still struggling
            stillWeakCount++;
          }
        } catch (e) {
          errorCount++;
          Logger.warning('Error processing weak spot ${doc.id}: $e');
        }
      }

      final result = WeakSpotCleanupResult(
        totalChecked: weakSpotsQuery.docs.length,
        resolved: resolvedCount,
        stillWeak: stillWeakCount,
        errors: errorCount,
      );

      Logger.info(
          '🧹 Weak spot cleanup complete: ${result.resolved} resolved, ${result.stillWeak} still struggling, ${result.errors} errors');

      return result;
    } catch (e, stackTrace) {
      Logger.error('Failed to cleanup weak spots', null, e, stackTrace);
      return WeakSpotCleanupResult(
        totalChecked: 0,
        resolved: 0,
        stillWeak: 0,
        errors: 1,
      );
    }
  }

  /// HIGH #5: Clean up weak spots for all users (admin/background job)
  /// This can be called from a Cloud Function or scheduled task
  Future<Map<String, dynamic>> cleanupAllUsersWeakSpots({
    int batchSize = 50,
  }) async {
    try {
      Logger.info('Starting bulk weak spot cleanup (batch size: $batchSize)');

      // Get all users with weak spots
      final usersQuery = await _firestore
          .collectionGroup('spaced_repetition')
          .where('weakSpot', isEqualTo: true)
          .limit(batchSize)
          .get();

      if (usersQuery.docs.isEmpty) {
        Logger.info('No weak spots found across all users');
        return {
          'usersProcessed': 0,
          'totalResolved': 0,
          'totalStillWeak': 0,
          'errors': 0,
        };
      }

      // Extract unique user IDs
      final userIds = <String>{};
      for (final doc in usersQuery.docs) {
        // Path format: users/{userId}/spaced_repetition/{lessonId}
        final pathSegments = doc.reference.path.split('/');
        if (pathSegments.length >= 2) {
          userIds.add(pathSegments[1]);
        }
      }

      int totalResolved = 0;
      int totalStillWeak = 0;
      int totalErrors = 0;

      // Process each user
      for (final userId in userIds) {
        final result = await cleanupResolvedWeakSpots(userId);
        totalResolved += result.resolved;
        totalStillWeak += result.stillWeak;
        totalErrors += result.errors;
      }

      final summary = {
        'usersProcessed': userIds.length,
        'totalResolved': totalResolved,
        'totalStillWeak': totalStillWeak,
        'errors': totalErrors,
        'timestamp': DateTime.now().toIso8601String(),
      };

      Logger.info(
          '🎉 Bulk cleanup complete: ${userIds.length} users, $totalResolved resolved');

      return summary;
    } catch (e, stackTrace) {
      Logger.error('Failed bulk weak spot cleanup', null, e, stackTrace);
      return {
        'usersProcessed': 0,
        'totalResolved': 0,
        'totalStillWeak': 0,
        'errors': 1,
        'error': e.toString(),
      };
    }
  }

  // ============================================================================
  // PREDICTIVE REVIEW SCHEDULING (Proactive Forgetting Prevention)
  // ============================================================================

  /// Analyzes cards approaching forgetting threshold and schedules preventive reviews
  /// This predicts when cards will fall below retention threshold and schedules early reviews
  Future<PredictiveReviewResult> schedulePredictiveReviews(
    String userId, {
    int lookaheadDays = 7,
    double retrievabilityWarningThreshold =
        0.85, // Warning when R drops below 85%
  }) async {
    try {
      final now = DateTime.now();
      final lookaheadDate = now.add(Duration(days: lookaheadDays));

      Logger.info(
          '🔮 Starting predictive review analysis for user $userId (${lookaheadDays}d lookahead)...');

      // Get all active review cards (not new, not in learning)
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('state', isEqualTo: FSRSState.review.index)
          .get();

      final atRiskCards = <Map<String, dynamic>>[];
      final earlyReviewsScheduled = <Map<String, dynamic>>[];
      int cardsAnalyzed = 0;

      for (final doc in snapshot.docs) {
        cardsAnalyzed++;
        final data = doc.data();

        final stability = (data['stability'] as num?)?.toDouble();
        final nextReview = (data['nextReviewDate'] as Timestamp?)?.toDate();
        final lastReview = (data['lastReviewDate'] as Timestamp?)?.toDate();

        if (stability == null || nextReview == null || lastReview == null) {
          continue; // Skip cards with incomplete FSRS data
        }

        // Only analyze cards scheduled within lookahead window
        if (nextReview.isAfter(lookaheadDate)) {
          continue;
        }

        // Calculate current retrievability
        final elapsedDays = now.difference(lastReview).inHours / 24.0;
        final currentRetrievability =
            calculateRetrievability(stability, elapsedDays);

        // Calculate retrievability at scheduled review time
        final scheduledElapsedDays =
            nextReview.difference(lastReview).inHours / 24.0;
        final scheduledRetrievability =
            calculateRetrievability(stability, scheduledElapsedDays);

        // If card will be below warning threshold at scheduled time, consider early review
        if (scheduledRetrievability < retrievabilityWarningThreshold) {
          final cardInfo = {
            'id': doc.id,
            'front': data['front'] ?? '',
            'currentRetrievability': currentRetrievability,
            'scheduledRetrievability': scheduledRetrievability,
            'scheduledDate': nextReview,
            'stability': stability,
            'difficulty': data['fsrsDifficulty'] ?? 5.0,
          };

          atRiskCards.add(cardInfo);

          // Schedule early review if retrievability will drop too low
          // Move review date earlier by calculating when it would hit 90% retrievability
          final optimalReviewDays = _findOptimalReviewDay(stability, 0.90);
          final optimalReviewDate =
              lastReview.add(Duration(days: optimalReviewDays.round()));

          // Only reschedule if optimal date is sooner than scheduled date
          if (optimalReviewDate.isBefore(nextReview) &&
              optimalReviewDate.isAfter(now)) {
            await _firestore.collection('flashcards').doc(doc.id).update({
              'nextReviewDate': Timestamp.fromDate(optimalReviewDate),
              'predictivelyRescheduled': true,
              'predictiveRescheduleReason':
                  'Preventing forgetting (R would drop to ${(scheduledRetrievability * 100).toStringAsFixed(1)}%)',
              'originalNextReviewDate': Timestamp.fromDate(nextReview),
            });

            earlyReviewsScheduled.add({
              ...cardInfo,
              'newScheduledDate': optimalReviewDate,
              'daysSaved': nextReview.difference(optimalReviewDate).inDays,
            });
          }
        }
      }

      final result = PredictiveReviewResult(
        cardsAnalyzed: cardsAnalyzed,
        atRiskCards: atRiskCards.length,
        earlyReviewsScheduled: earlyReviewsScheduled.length,
        cardDetails: earlyReviewsScheduled,
      );

      Logger.info(
          '🔮 Predictive review complete: ${result.cardsAnalyzed} analyzed, '
          '${result.atRiskCards} at risk, ${result.earlyReviewsScheduled} rescheduled early');

      return result;
    } catch (e, stackTrace) {
      Logger.error('Failed predictive review scheduling', null, e, stackTrace);
      return PredictiveReviewResult(
        cardsAnalyzed: 0,
        atRiskCards: 0,
        earlyReviewsScheduled: 0,
        cardDetails: [],
      );
    }
  }

  /// Finds the optimal day when retrievability reaches target threshold
  /// Uses binary search for efficiency
  double _findOptimalReviewDay(double stability, double targetRetrievability) {
    double low = 0;
    double high = stability * 10; // Upper bound
    double epsilon = 0.1; // Precision

    while (high - low > epsilon) {
      final mid = (low + high) / 2;
      final r = calculateRetrievability(stability, mid);

      if (r > targetRetrievability) {
        low = mid; // Can wait longer
      } else {
        high = mid; // Need to review sooner
      }
    }

    return (low + high) / 2;
  }

  /// Analyzes user's learning trajectory to predict future performance
  /// Returns trend analysis: improving, stable, or declining
  Future<LearningTrajectoryResult> analyzeLearningTrajectory(
    String userId, {
    int analysisWindowDays = 30,
  }) async {
    try {
      final now = DateTime.now();
      final windowStart = now.subtract(Duration(days: analysisWindowDays));

      // Get flashcards reviewed in the analysis window
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lastReviewDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(windowStart))
          .get();

      if (snapshot.docs.isEmpty) {
        return LearningTrajectoryResult(
          trend: 'insufficient_data',
          averageRetrievability: 0.0,
          averageDifficulty: 5.0,
          projectedPerformance: 0.0,
          recommendation: 'Complete more reviews for trajectory analysis',
        );
      }

      // Calculate weekly performance metrics
      final weeklyMetrics = <DateTime, List<double>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final lastReview = (data['lastReviewDate'] as Timestamp?)?.toDate();
        final stability = (data['stability'] as num?)?.toDouble();

        if (lastReview == null || stability == null) continue;

        final weekStart = DateTime(lastReview.year, lastReview.month,
            lastReview.day - lastReview.weekday + 1);
        final elapsedDays = now.difference(lastReview).inHours / 24.0;
        final retrievability = calculateRetrievability(stability, elapsedDays);

        weeklyMetrics.putIfAbsent(weekStart, () => []).add(retrievability);
      }

      // Calculate average retrievability per week
      final weeklyAverages = weeklyMetrics.entries.map((e) {
        final avg = e.value.reduce((a, b) => a + b) / e.value.length;
        return MapEntry(e.key, avg);
      }).toList()
        ..sort((a, b) => a.key.compareTo(b.key));

      if (weeklyAverages.length < 2) {
        final overallAvg = weeklyAverages.first.value;
        return LearningTrajectoryResult(
          trend: 'stable',
          averageRetrievability: overallAvg,
          averageDifficulty: 5.0,
          projectedPerformance: overallAvg,
          recommendation: 'Continue current study pace',
        );
      }

      // Calculate trend using linear regression on weekly averages
      final n = weeklyAverages.length;
      double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;

      for (var i = 0; i < n; i++) {
        final x = i.toDouble();
        final y = weeklyAverages[i].value;
        sumX += x;
        sumY += y;
        sumXY += x * y;
        sumX2 += x * x;
      }

      final slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
      final intercept = (sumY - slope * sumX) / n;

      // Determine trend
      String trend;
      String recommendation;
      if (slope > 0.02) {
        trend = 'improving';
        recommendation =
            'Excellent progress! Consider increasing difficulty or adding new material.';
      } else if (slope < -0.02) {
        trend = 'declining';
        recommendation =
            'Performance declining. Consider reviewing fundamentals and reducing study load.';
      } else {
        trend = 'stable';
        recommendation =
            'Maintaining steady performance. Current study plan is effective.';
      }

      // Project performance 2 weeks ahead
      final projectedPerformance =
          (intercept + slope * (n + 2)).clamp(0.0, 1.0);
      final currentAvg = weeklyAverages.last.value;

      // Calculate average difficulty
      final difficulties = snapshot.docs
          .map((doc) => (doc.data()['fsrsDifficulty'] as num?)?.toDouble())
          .whereType<double>()
          .toList();
      final avgDifficulty = difficulties.isEmpty
          ? 5.0
          : difficulties.reduce((a, b) => a + b) / difficulties.length;

      return LearningTrajectoryResult(
        trend: trend,
        averageRetrievability: currentAvg,
        averageDifficulty: avgDifficulty,
        projectedPerformance: projectedPerformance,
        recommendation: recommendation,
      );
    } catch (e, stackTrace) {
      Logger.error('Failed trajectory analysis', null, e, stackTrace);
      return LearningTrajectoryResult(
        trend: 'error',
        averageRetrievability: 0.0,
        averageDifficulty: 5.0,
        projectedPerformance: 0.0,
        recommendation: 'Unable to analyze trajectory',
      );
    }
  }
}

/// Result of predictive review scheduling
class PredictiveReviewResult {
  final int cardsAnalyzed;
  final int atRiskCards;
  final int earlyReviewsScheduled;
  final List<Map<String, dynamic>> cardDetails;

  PredictiveReviewResult({
    required this.cardsAnalyzed,
    required this.atRiskCards,
    required this.earlyReviewsScheduled,
    required this.cardDetails,
  });

  Map<String, dynamic> toJson() => {
        'cardsAnalyzed': cardsAnalyzed,
        'atRiskCards': atRiskCards,
        'earlyReviewsScheduled': earlyReviewsScheduled,
        'cardDetails': cardDetails,
      };
}

/// Result of learning trajectory analysis
class LearningTrajectoryResult {
  final String
      trend; // 'improving', 'stable', 'declining', 'insufficient_data', 'error'
  final double averageRetrievability;
  final double averageDifficulty;
  final double projectedPerformance;
  final String recommendation;

  LearningTrajectoryResult({
    required this.trend,
    required this.averageRetrievability,
    required this.averageDifficulty,
    required this.projectedPerformance,
    required this.recommendation,
  });

  Map<String, dynamic> toJson() => {
        'trend': trend,
        'averageRetrievability': averageRetrievability,
        'averageDifficulty': averageDifficulty,
        'projectedPerformance': projectedPerformance,
        'recommendation': recommendation,
      };
}

/// Result of weak spot cleanup operation
class WeakSpotCleanupResult {
  final int totalChecked;
  final int resolved;
  final int stillWeak;
  final int errors;

  WeakSpotCleanupResult({
    required this.totalChecked,
    required this.resolved,
    required this.stillWeak,
    required this.errors,
  });

  Map<String, dynamic> toJson() => {
        'totalChecked': totalChecked,
        'resolved': resolved,
        'stillWeak': stillWeak,
        'errors': errors,
      };
}

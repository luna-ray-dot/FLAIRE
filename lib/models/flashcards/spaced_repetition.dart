/// Spaced Repetition Data Model using SuperMemo SM-2+ Algorithm
///
/// This implements an enhanced version of the SM-2 algorithm for optimal
/// flashcard review scheduling based on user performance.
library;

class SpacedRepetitionData {
  /// Ease factor (1.3 - 2.5) - determines interval growth rate
  double easeFactor;

  /// Number of consecutive correct reviews
  int repetitions;

  /// Current interval in days until next review
  int intervalDays;

  /// Next scheduled review date
  DateTime nextReview;

  /// Last review date
  DateTime lastReview;

  /// Total number of reviews (including incorrect)
  int totalReviews;

  /// Current streak of correct answers
  int correctStreak;

  /// Longest streak of correct answers ever achieved
  int longestStreak;

  /// Average quality score across all reviews
  double averageQuality;

  SpacedRepetitionData({
    this.easeFactor = 2.5,
    this.repetitions = 0,
    this.intervalDays = 0,
    DateTime? nextReview,
    DateTime? lastReview,
    this.totalReviews = 0,
    this.correctStreak = 0,
    this.longestStreak = 0,
    this.averageQuality = 0.0,
  })  : nextReview = nextReview ?? DateTime.now(),
        lastReview = lastReview ?? DateTime.now();

  /// Update spaced repetition data based on review quality
  ///
  /// Quality scale (0-5):
  /// - 0: Complete blackout (no recall)
  /// - 1: Incorrect, but recognized upon seeing answer
  /// - 2: Incorrect, but felt familiar
  /// - 3: Correct with significant hesitation
  /// - 4: Correct with slight hesitation
  /// - 5: Perfect recall, no hesitation
  void updateOnReview(int quality) {
    if (quality < 0 || quality > 5) {
      throw ArgumentError('Quality must be between 0 and 5');
    }

    // Update average quality (weighted)
    averageQuality =
        (averageQuality * totalReviews + quality) / (totalReviews + 1);

    // SM-2+ interval calculation
    if (quality >= 3) {
      // Correct answer - increase interval
      if (repetitions == 0) {
        intervalDays = 1;
      } else if (repetitions == 1) {
        intervalDays = 6;
      } else {
        intervalDays = (intervalDays * easeFactor).round();
      }
      repetitions++;
      correctStreak++;

      // Update longest streak
      if (correctStreak > longestStreak) {
        longestStreak = correctStreak;
      }
    } else {
      // Incorrect answer - reset interval
      repetitions = 0;
      intervalDays = 1;
      correctStreak = 0;
    }

    // Update ease factor based on quality
    // Formula: EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))
    easeFactor =
        easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));

    // Clamp ease factor between 1.3 and 2.5
    if (easeFactor < 1.3) easeFactor = 1.3;
    if (easeFactor > 2.5) easeFactor = 2.5;

    // Update timestamps
    lastReview = DateTime.now();
    nextReview = lastReview.add(Duration(days: intervalDays));
    totalReviews++;
  }

  /// Check if this card is due for review
  bool isDue() {
    return DateTime.now().isAfter(nextReview) ||
        DateTime.now().isAtSameMomentAs(nextReview);
  }

  /// Get difficulty level based on ease factor
  String getDifficultyLevel() {
    if (easeFactor >= 2.3) return 'Easy';
    if (easeFactor >= 1.9) return 'Medium';
    if (easeFactor >= 1.5) return 'Hard';
    return 'Very Hard';
  }

  /// Calculate retention probability
  double getRetentionProbability() {
    if (totalReviews == 0) return 0.5;

    final daysSinceReview = DateTime.now().difference(lastReview).inDays;
    final retentionDecay = 1 - (daysSinceReview / (intervalDays + 1));

    return (averageQuality / 5.0) * retentionDecay.clamp(0.0, 1.0);
  }

  /// Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'easeFactor': easeFactor,
      'repetitions': repetitions,
      'intervalDays': intervalDays,
      'nextReview': nextReview.toIso8601String(),
      'lastReview': lastReview.toIso8601String(),
      'totalReviews': totalReviews,
      'correctStreak': correctStreak,
      'longestStreak': longestStreak,
      'averageQuality': averageQuality,
    };
  }

  /// Create from Firestore map
  factory SpacedRepetitionData.fromMap(Map<String, dynamic> map) {
    return SpacedRepetitionData(
      easeFactor: (map['easeFactor'] ?? 2.5).toDouble(),
      repetitions: map['repetitions'] ?? 0,
      intervalDays: map['intervalDays'] ?? 0,
      nextReview: map['nextReview'] != null
          ? DateTime.parse(map['nextReview'])
          : DateTime.now(),
      lastReview: map['lastReview'] != null
          ? DateTime.parse(map['lastReview'])
          : DateTime.now(),
      totalReviews: map['totalReviews'] ?? 0,
      correctStreak: map['correctStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      averageQuality: (map['averageQuality'] ?? 0.0).toDouble(),
    );
  }

  /// Create a copy with optional modifications
  SpacedRepetitionData copyWith({
    double? easeFactor,
    int? repetitions,
    int? intervalDays,
    DateTime? nextReview,
    DateTime? lastReview,
    int? totalReviews,
    int? correctStreak,
    int? longestStreak,
    double? averageQuality,
  }) {
    return SpacedRepetitionData(
      easeFactor: easeFactor ?? this.easeFactor,
      repetitions: repetitions ?? this.repetitions,
      intervalDays: intervalDays ?? this.intervalDays,
      nextReview: nextReview ?? this.nextReview,
      lastReview: lastReview ?? this.lastReview,
      totalReviews: totalReviews ?? this.totalReviews,
      correctStreak: correctStreak ?? this.correctStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      averageQuality: averageQuality ?? this.averageQuality,
    );
  }

  @override
  String toString() {
    return 'SpacedRepetitionData(easeFactor: $easeFactor, repetitions: $repetitions, '
        'intervalDays: $intervalDays, nextReview: $nextReview, correctStreak: $correctStreak)';
  }
}

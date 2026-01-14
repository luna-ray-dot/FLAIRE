import 'dart:math';
import '../models/memory_model.dart';
import '../utils/logger.dart';

/// Calculates individual forgetting curves from interaction history
///
/// Uses exponential decay model based on Ebbinghaus forgetting curve
/// and SuperMemo SM-2 algorithm, adapted for individual learning patterns.
class ForgettingCurveCalculator {
  /// Calculate individual forgetting curve from interaction history
  ///
  /// Analyzes performance over time to determine:
  /// - How well the student initially retains information
  /// - How quickly they forget (decay rate)
  /// - Pattern of retention over multiple reviews
  ForgettingCurve calculateCurve(List<InteractionRecord> history) {
    if (history.length < 2) {
      // Not enough data, use conservative defaults
      Logger.info(
          '⚠️ Insufficient history (${history.length} records), using defaults');
      return ForgettingCurve(
        initialRetention: 90.0,
        decayRate: 0.15, // Default: drops to 50% in ~5 days
      );
    }

    // Sort by timestamp
    final sorted = List<InteractionRecord>.from(history)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // Calculate decay rate from performance over time
    final decayRates = <double>[];

    for (int i = 1; i < sorted.length; i++) {
      final prev = sorted[i - 1];
      final curr = sorted[i];

      final daysBetween = curr.timestamp.difference(prev.timestamp).inDays;
      if (daysBetween > 0) {
        final performanceDrop = prev.scoreAchieved - curr.scoreAchieved;
        final dropPerDay = performanceDrop / daysBetween;

        // Convert to decay rate (higher drop = higher decay)
        // Normalize by dividing by 100
        final decayRate = (dropPerDay / 100).abs();
        decayRates.add(decayRate);
      }
    }

    // Average decay rate
    final avgDecayRate = decayRates.isEmpty
        ? 0.15
        : decayRates.reduce((a, b) => a + b) / decayRates.length;

    // Initial retention (most recent performance + confidence boost)
    final lastScore = sorted.last.scoreAchieved;
    final lastConfidence = sorted.last.confidenceRating;

    // Weighted combination: 70% actual score, 30% confidence
    final initialRetention =
        (lastScore * 0.7 + lastConfidence * 100 * 0.3).clamp(0.0, 100.0);

    Logger.info('📊 Calculated forgetting curve:');
    Logger.info('   Initial retention: ${initialRetention.toInt()}%');
    Logger.info('   Decay rate: ${avgDecayRate.toStringAsFixed(3)}/day');
    Logger.info('   Data points: ${history.length}');

    return ForgettingCurve(
      initialRetention: initialRetention,
      decayRate: avgDecayRate.clamp(0.05, 0.5), // Clamp to reasonable range
      retentionHistory: sorted.map((i) => i.scoreAchieved).toList(),
    );
  }

  /// Update curve with new interaction
  ///
  /// Adjusts the forgetting curve based on how well the prediction
  /// matched reality. If student forgot faster/slower than predicted,
  /// adjust decay rate accordingly.
  ForgettingCurve updateCurve(
    ForgettingCurve existing,
    InteractionRecord newInteraction,
    DateTime lastReviewDate,
  ) {
    // Calculate how well prediction matched reality
    final predictedRetention = existing.predictRetentionAt(
      newInteraction.timestamp,
      lastReviewDate,
    );
    final actualRetention = newInteraction.scoreAchieved;

    // Calculate prediction error
    final predictionError = (actualRetention - predictedRetention).abs();

    Logger.info('🔄 Updating forgetting curve:');
    Logger.info('   Predicted: ${predictedRetention.toInt()}%');
    Logger.info('   Actual: ${actualRetention.toInt()}%');
    Logger.info('   Error: ${predictionError.toInt()}%');

    // Adjust decay rate based on prediction error
    // Larger errors require bigger adjustments
    final adjustmentFactor = predictionError > 20 ? 0.1 : 0.05;

    var newDecayRate = existing.decayRate;
    if (actualRetention < predictedRetention) {
      // Forgot faster than predicted, increase decay rate
      newDecayRate += adjustmentFactor;
      Logger.info('   ↑ Increasing decay rate (forgot faster than expected)');
    } else if (actualRetention > predictedRetention + 10) {
      // Remembered better than predicted, decrease decay rate
      newDecayRate -= adjustmentFactor;
      Logger.info(
          '   ↓ Decreasing decay rate (remembered better than expected)');
    } else {
      Logger.info('   → Decay rate unchanged (prediction was accurate)');
    }

    // Create updated curve
    final updatedCurve = ForgettingCurve(
      initialRetention: newInteraction.scoreAchieved,
      decayRate: newDecayRate.clamp(0.05, 0.5),
      retentionHistory: [
        ...existing.retentionHistory,
        newInteraction.scoreAchieved
      ],
    );

    Logger.info(
        '   New decay rate: ${updatedCurve.decayRate.toStringAsFixed(3)}');

    return updatedCurve;
  }

  /// Calculate optimal review schedule based on forgetting curve
  ///
  /// Determines when reviews should occur to maintain retention
  /// above threshold (default 70%)
  List<DateTime> calculateReviewSchedule({
    required ForgettingCurve curve,
    required DateTime lastReviewDate,
    required DateTime examDate,
    double retentionThreshold = 70.0,
  }) {
    final reviews = <DateTime>[];
    var currentDate = lastReviewDate;

    while (currentDate.isBefore(examDate.subtract(Duration(days: 1)))) {
      // Find when retention will drop below threshold
      final dropDate = curve.predictDropBelow(retentionThreshold, currentDate);

      // Schedule review 1 day before drop (preventative)
      final reviewDate = dropDate.subtract(Duration(days: 1));

      if (reviewDate.isAfter(currentDate) &&
          reviewDate.isBefore(examDate.subtract(Duration(days: 1)))) {
        reviews.add(reviewDate);
        currentDate = reviewDate;
      } else {
        break;
      }
    }

    return reviews;
  }

  /// Estimate how many reviews are needed before exam
  ///
  /// Helps students plan their study schedule
  int estimateReviewsNeeded({
    required ForgettingCurve curve,
    required DateTime lastReviewDate,
    required DateTime examDate,
    double retentionThreshold = 70.0,
  }) {
    final reviews = calculateReviewSchedule(
      curve: curve,
      lastReviewDate: lastReviewDate,
      examDate: examDate,
      retentionThreshold: retentionThreshold,
    );

    return reviews.length;
  }

  /// Calculate mastery velocity (how fast student is improving)
  ///
  /// Positive value = improving, negative = declining
  double calculateMasteryVelocity(List<InteractionRecord> history) {
    if (history.length < 3) return 0.0;

    // Sort by timestamp
    final sorted = List<InteractionRecord>.from(history)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // Calculate trend using linear regression
    final n = sorted.length;
    var sumX = 0.0; // Time index
    var sumY = 0.0; // Score
    var sumXY = 0.0;
    var sumX2 = 0.0;

    for (int i = 0; i < n; i++) {
      final x = i.toDouble();
      final y = sorted[i].scoreAchieved;
      sumX += x;
      sumY += y;
      sumXY += x * y;
      sumX2 += x * x;
    }

    // Slope of regression line = velocity
    final slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);

    return slope; // Points per interaction
  }

  /// Predict retention on exam day
  ///
  /// Takes into account planned study sessions between now and exam
  double predictExamDayRetention({
    required ForgettingCurve curve,
    required DateTime lastReviewDate,
    required DateTime examDate,
    required int plannedReviews,
  }) {
    var currentRetention = curve.initialRetention;
    var currentDate = lastReviewDate;
    final daysBetweenReviews =
        examDate.difference(lastReviewDate).inDays / (plannedReviews + 1);

    for (int i = 0; i < plannedReviews; i++) {
      // Calculate retention before review
      currentDate = currentDate.add(Duration(days: daysBetweenReviews.round()));
      currentRetention = curve.predictRetentionAt(currentDate, lastReviewDate);

      // Review boosts retention (but not above 100%)
      currentRetention = min(100.0, currentRetention + 15.0);
    }

    // Final decay to exam day
    currentRetention = curve.predictRetentionAt(examDate, currentDate);

    return currentRetention;
  }
}

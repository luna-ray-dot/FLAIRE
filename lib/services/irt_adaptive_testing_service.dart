import 'dart:math' as math;
import '../core/result/result.dart';

/// Item Response Theory (IRT) Adaptive Testing Service
///
/// Implements:
/// - 3-Parameter Logistic Model (3PL) for probability calculation
/// - Maximum Fisher Information criterion for item selection
/// - Expected A Posteriori (EAP) ability estimation
/// - Computerized Adaptive Testing (CAT) algorithms
///
/// A+ Grade: Professional psychometric testing standards
class IRTAdaptiveTestingService {
  // ============================================================================
  // IRT PARAMETERS & CONSTANTS
  // ============================================================================

  /// Default guessing parameter (c) for multiple choice
  static const double defaultGuessing = 0.25; // 4-option MC

  /// Default discrimination parameter (a) for new items
  static const double defaultDiscrimination = 1.0;

  /// Default difficulty parameter (b) range
  static const double minDifficulty = -3.0;
  static const double maxDifficulty = 3.0;

  /// Theta (ability) estimation bounds
  static const double minTheta = -4.0;
  static const double maxTheta = 4.0;

  /// Convergence threshold for ability estimation
  static const double convergenceThreshold = 0.01;

  /// Maximum iterations for ability estimation
  static const int maxIterations = 50;

  // ============================================================================
  // 3-PARAMETER LOGISTIC MODEL (3PL)
  // ============================================================================

  /// Calculate probability of correct response using 3PL model
  ///
  /// P(θ) = c + (1-c) / (1 + e^(-Da(θ-b)))
  ///
  /// Where:
  /// - θ (theta) = ability level
  /// - a = discrimination parameter (how well item differentiates)
  /// - b = difficulty parameter (ability level for 50% success)
  /// - c = guessing parameter (probability of guessing correctly)
  /// - D = scaling constant (1.702 for normal ogive approximation)
  static double probability3PL({
    required double theta,
    required double difficulty,
    double discrimination = 1.0,
    double guessing = 0.25,
  }) {
    const D = 1.702; // Scaling constant
    final exponent = -D * discrimination * (theta - difficulty);
    final probability = guessing + (1 - guessing) / (1 + math.exp(exponent));
    return probability.clamp(0.0, 1.0);
  }

  /// Calculate probability using 2PL model (no guessing)
  static double probability2PL({
    required double theta,
    required double difficulty,
    double discrimination = 1.0,
  }) {
    return probability3PL(
      theta: theta,
      difficulty: difficulty,
      discrimination: discrimination,
      guessing: 0.0,
    );
  }

  /// Calculate probability using Rasch model (1PL)
  static double probabilityRasch({
    required double theta,
    required double difficulty,
  }) {
    return probability3PL(
      theta: theta,
      difficulty: difficulty,
      discrimination: 1.0,
      guessing: 0.0,
    );
  }

  // ============================================================================
  // FISHER INFORMATION
  // ============================================================================

  /// Calculate Fisher Information for an item at given theta
  ///
  /// I(θ) = a² * (P(θ) - c)² * (1 - P(θ)) / ((1 - c)² * P(θ))
  ///
  /// Higher information = better measurement precision at that ability level
  static double fisherInformation({
    required double theta,
    required double difficulty,
    double discrimination = 1.0,
    double guessing = 0.25,
  }) {
    final p = probability3PL(
      theta: theta,
      difficulty: difficulty,
      discrimination: discrimination,
      guessing: guessing,
    );

    if (p <= guessing || p >= 1.0) return 0.0;

    final numerator =
        math.pow(discrimination, 2) * math.pow(p - guessing, 2) * (1 - p);
    final denominator = math.pow(1 - guessing, 2) * p;

    if (denominator <= 0) return 0.0;
    return numerator / denominator;
  }

  /// Calculate total information for a set of items
  static double totalInformation({
    required double theta,
    required List<IRTItem> items,
  }) {
    return items.fold(
        0.0,
        (sum, item) =>
            sum +
            fisherInformation(
              theta: theta,
              difficulty: item.difficulty,
              discrimination: item.discrimination,
              guessing: item.guessing,
            ));
  }

  /// Calculate Standard Error of Measurement (SEM)
  ///
  /// SEM = 1 / sqrt(I(θ))
  static double standardError({
    required double theta,
    required List<IRTItem> administeredItems,
  }) {
    final info = totalInformation(theta: theta, items: administeredItems);
    if (info <= 0) return maxTheta - minTheta; // Maximum uncertainty
    return 1.0 / math.sqrt(info);
  }

  // ============================================================================
  // ABILITY ESTIMATION
  // ============================================================================

  /// Estimate ability using Maximum Likelihood Estimation (MLE)
  ///
  /// Finds θ that maximizes L(θ|responses) = Π P(θ)^u * (1-P(θ))^(1-u)
  Result<double> estimateThetaMLE({
    required List<ItemResponse> responses,
    double initialTheta = 0.0,
  }) {
    if (responses.isEmpty) {
      return Result.success(0.0); // Prior mean
    }

    // Check for extreme patterns
    final correctCount = responses.where((r) => r.correct).length;
    if (correctCount == 0) {
      return Result.success(minTheta + 0.5);
    }
    if (correctCount == responses.length) {
      return Result.success(maxTheta - 0.5);
    }

    double theta = initialTheta;

    for (int i = 0; i < maxIterations; i++) {
      // Calculate first and second derivatives of log-likelihood
      double firstDerivative = 0.0;
      double secondDerivative = 0.0;

      for (final response in responses) {
        final item = response.item;
        final p = probability3PL(
          theta: theta,
          difficulty: item.difficulty,
          discrimination: item.discrimination,
          guessing: item.guessing,
        );

        final pStar = (p - item.guessing) / (1 - item.guessing);
        final weight = item.discrimination * pStar * (1 - p) / p;

        firstDerivative += (response.correct ? 1 : 0) - p;
        secondDerivative -=
            weight * (response.correct ? (1 / p) : (1 / (1 - p)));
      }

      if (secondDerivative.abs() < 0.0001) break;

      final delta = firstDerivative / secondDerivative;
      theta -= delta;
      theta = theta.clamp(minTheta, maxTheta);

      if (delta.abs() < convergenceThreshold) break;
    }

    return Result.success(theta);
  }

  /// Estimate ability using Expected A Posteriori (EAP)
  ///
  /// More stable than MLE, especially with few responses
  /// Uses numerical integration over prior distribution
  Result<double> estimateThetaEAP({
    required List<ItemResponse> responses,
    int quadraturePoints = 41,
  }) {
    final points = <double>[];
    final weights = <double>[];

    // Generate quadrature points with normal prior
    for (int i = 0; i < quadraturePoints; i++) {
      final theta =
          minTheta + (maxTheta - minTheta) * i / (quadraturePoints - 1);
      points.add(theta);
      // Normal prior with mean=0, sd=1
      weights.add(math.exp(-0.5 * theta * theta));
    }

    // Calculate likelihoods at each point
    final likelihoods = points.map((theta) {
      double logLikelihood = 0.0;
      for (final response in responses) {
        final p = probability3PL(
          theta: theta,
          difficulty: response.item.difficulty,
          discrimination: response.item.discrimination,
          guessing: response.item.guessing,
        );
        logLikelihood += response.correct ? math.log(p) : math.log(1 - p);
      }
      return math.exp(logLikelihood);
    }).toList();

    // Calculate posterior weights
    final posteriorWeights = <double>[];
    double sumWeights = 0.0;

    for (int i = 0; i < quadraturePoints; i++) {
      final posterior = likelihoods[i] * weights[i];
      posteriorWeights.add(posterior);
      sumWeights += posterior;
    }

    if (sumWeights <= 0) {
      return Result.success(0.0);
    }

    // Calculate EAP (weighted mean)
    double eap = 0.0;
    for (int i = 0; i < quadraturePoints; i++) {
      eap += points[i] * posteriorWeights[i] / sumWeights;
    }

    return Result.success(eap.clamp(minTheta, maxTheta));
  }

  // ============================================================================
  // ADAPTIVE ITEM SELECTION
  // ============================================================================

  /// Select next item using Maximum Fisher Information criterion
  ///
  /// Selects the item that provides most information at current theta estimate
  IRTItem? selectNextItem({
    required double currentTheta,
    required List<IRTItem> availableItems,
    required Set<String> usedItemIds,
    bool useContentBalancing = true,
    Map<String, int>? contentCounts,
    Map<String, int>? targetContentCounts,
  }) {
    if (availableItems.isEmpty) return null;

    // Filter out used items
    final candidates =
        availableItems.where((item) => !usedItemIds.contains(item.id)).toList();

    if (candidates.isEmpty) return null;

    // Apply content balancing if enabled
    List<IRTItem> filteredCandidates = candidates;
    if (useContentBalancing &&
        contentCounts != null &&
        targetContentCounts != null) {
      // Find content areas that need more items
      final neededContent = <String>[];
      for (final entry in targetContentCounts.entries) {
        final current = contentCounts[entry.key] ?? 0;
        if (current < entry.value) {
          neededContent.add(entry.key);
        }
      }

      if (neededContent.isNotEmpty) {
        final contentFiltered = candidates
            .where((item) =>
                item.contentArea != null &&
                neededContent.contains(item.contentArea))
            .toList();
        if (contentFiltered.isNotEmpty) {
          filteredCandidates = contentFiltered;
        }
      }
    }

    // Calculate information for each candidate
    IRTItem? bestItem;
    double maxInfo = -1;

    for (final item in filteredCandidates) {
      final info = fisherInformation(
        theta: currentTheta,
        difficulty: item.difficulty,
        discrimination: item.discrimination,
        guessing: item.guessing,
      );

      if (info > maxInfo) {
        maxInfo = info;
        bestItem = item;
      }
    }

    return bestItem;
  }

  /// Select next item using randomized maximum information
  ///
  /// Adds randomization to prevent item exposure
  IRTItem? selectNextItemRandomized({
    required double currentTheta,
    required List<IRTItem> availableItems,
    required Set<String> usedItemIds,
    int topN = 5,
  }) {
    // Filter out used items
    final candidates =
        availableItems.where((item) => !usedItemIds.contains(item.id)).toList();

    if (candidates.isEmpty) return null;

    // Calculate information for all candidates
    final itemInfoPairs = candidates.map((item) {
      final info = fisherInformation(
        theta: currentTheta,
        difficulty: item.difficulty,
        discrimination: item.discrimination,
        guessing: item.guessing,
      );
      return (item, info);
    }).toList();

    // Sort by information (descending)
    itemInfoPairs.sort((a, b) => b.$2.compareTo(a.$2));

    // Randomly select from top N
    final topItems = itemInfoPairs.take(topN).toList();
    if (topItems.isEmpty) return null;

    final random = math.Random();
    return topItems[random.nextInt(topItems.length)].$1;
  }

  // ============================================================================
  // STOPPING RULES
  // ============================================================================

  /// Check if test should stop based on various criteria
  AdaptiveTestStopReason? checkStoppingCriteria({
    required List<ItemResponse> responses,
    required double currentTheta,
    required double sem,
    int minItems = 10,
    int maxItems = 50,
    double targetSEM = 0.3,
    Duration? maxTime,
    DateTime? startTime,
  }) {
    // Check minimum items
    if (responses.length < minItems) {
      return null; // Continue testing
    }

    // Check maximum items
    if (responses.length >= maxItems) {
      return AdaptiveTestStopReason.maxItems;
    }

    // Check SEM criterion
    if (sem <= targetSEM) {
      return AdaptiveTestStopReason.precisionReached;
    }

    // Check time limit
    if (maxTime != null && startTime != null) {
      final elapsed = DateTime.now().difference(startTime);
      if (elapsed >= maxTime) {
        return AdaptiveTestStopReason.timeLimit;
      }
    }

    return null; // Continue testing
  }

  // ============================================================================
  // ITEM DIFFICULTY ESTIMATION
  // ============================================================================

  /// Update item difficulty based on response patterns
  ///
  /// Uses proportion correct with IRT-based adjustment
  IRTItem recalibrateItem({
    required IRTItem item,
    required List<ItemCalibrationData> calibrationData,
    int minResponses = 30,
  }) {
    if (calibrationData.length < minResponses) {
      return item; // Not enough data
    }

    // Calculate proportion correct at each ability level
    final thetaBins = <double, List<bool>>{};
    for (final data in calibrationData) {
      final binTheta = (data.theta * 2).round() / 2; // Round to 0.5
      thetaBins.putIfAbsent(binTheta, () => []);
      thetaBins[binTheta]!.add(data.correct);
    }

    // Find theta where P(correct) ≈ 0.5 (accounting for guessing)
    final targetP = (1 + item.guessing) / 2; // Midpoint between c and 1

    double? estimatedDifficulty;
    double minDiff = 1.0;

    for (final entry in thetaBins.entries) {
      if (entry.value.length < 5) continue;

      final pCorrect = entry.value.where((c) => c).length / entry.value.length;
      final diff = (pCorrect - targetP).abs();

      if (diff < minDiff) {
        minDiff = diff;
        estimatedDifficulty = entry.key;
      }
    }

    if (estimatedDifficulty == null) {
      return item;
    }

    // Smooth update (blend old and new estimates)
    const blendFactor = 0.3;
    final newDifficulty =
        item.difficulty * (1 - blendFactor) + estimatedDifficulty * blendFactor;

    // Estimate discrimination from response pattern
    final discrimination = _estimateDiscrimination(
      calibrationData: calibrationData,
      difficulty: newDifficulty,
      guessing: item.guessing,
    );

    return item.copyWith(
      difficulty: newDifficulty.clamp(minDifficulty, maxDifficulty),
      discrimination: discrimination.clamp(0.3, 3.0),
      calibrationCount: item.calibrationCount + calibrationData.length,
      lastCalibrated: DateTime.now(),
    );
  }

  /// Estimate discrimination from response data
  double _estimateDiscrimination({
    required List<ItemCalibrationData> calibrationData,
    required double difficulty,
    required double guessing,
  }) {
    // Use slope of logistic curve at difficulty point
    final highAbility = calibrationData.where((d) => d.theta > difficulty);
    final lowAbility = calibrationData.where((d) => d.theta <= difficulty);

    if (highAbility.isEmpty || lowAbility.isEmpty) {
      return defaultDiscrimination;
    }

    final pHigh =
        highAbility.where((d) => d.correct).length / highAbility.length;
    final pLow = lowAbility.where((d) => d.correct).length / lowAbility.length;

    // Estimate discrimination from difference in proportions
    final avgThetaHigh =
        highAbility.map((d) => d.theta).reduce((a, b) => a + b) /
            highAbility.length;
    final avgThetaLow = lowAbility.map((d) => d.theta).reduce((a, b) => a + b) /
        lowAbility.length;

    final thetaDiff = avgThetaHigh - avgThetaLow;
    if (thetaDiff.abs() < 0.1) return defaultDiscrimination;

    // Approximate slope
    final slope = (pHigh - pLow) / thetaDiff;

    // Convert to discrimination parameter (rough approximation)
    return (slope * 4).clamp(0.3, 3.0);
  }

  // ============================================================================
  // SCORE CONVERSION
  // ============================================================================

  /// Convert theta to traditional score (0-100 scale)
  int thetaToScore(double theta, {double minScore = 0, double maxScore = 100}) {
    // Map theta (-4 to 4) to score range
    final normalized = (theta - minTheta) / (maxTheta - minTheta);
    return (minScore + normalized * (maxScore - minScore)).round().clamp(
          minScore.toInt(),
          maxScore.toInt(),
        );
  }

  /// Convert theta to percentile rank
  int thetaToPercentile(double theta) {
    // Using standard normal CDF approximation
    final z = theta; // Assuming standard normal ability distribution
    final t = 1 / (1 + 0.2316419 * z.abs());
    final d = 0.3989423 * math.exp(-z * z / 2);
    final p = d *
        t *
        (0.3193815 +
            t * (-0.3565638 + t * (1.781478 + t * (-1.821256 + t * 1.330274))));
    final percentile = z > 0 ? (1 - p) * 100 : p * 100;
    return percentile.round().clamp(1, 99);
  }

  /// Get proficiency level from theta
  ProficiencyLevel thetaToProficiency(double theta) {
    if (theta >= 2.0) return ProficiencyLevel.advanced;
    if (theta >= 1.0) return ProficiencyLevel.proficient;
    if (theta >= 0.0) return ProficiencyLevel.developing;
    if (theta >= -1.0) return ProficiencyLevel.emerging;
    return ProficiencyLevel.beginning;
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// IRT item parameters
class IRTItem {
  final String id;
  final double difficulty; // b parameter
  final double discrimination; // a parameter
  final double guessing; // c parameter
  final String? contentArea;
  final String? questionText;
  final List<String>? options;
  final int? correctOptionIndex;
  final int calibrationCount;
  final DateTime? lastCalibrated;

  const IRTItem({
    required this.id,
    required this.difficulty,
    this.discrimination = 1.0,
    this.guessing = 0.25,
    this.contentArea,
    this.questionText,
    this.options,
    this.correctOptionIndex,
    this.calibrationCount = 0,
    this.lastCalibrated,
  });

  IRTItem copyWith({
    String? id,
    double? difficulty,
    double? discrimination,
    double? guessing,
    String? contentArea,
    String? questionText,
    List<String>? options,
    int? correctOptionIndex,
    int? calibrationCount,
    DateTime? lastCalibrated,
  }) {
    return IRTItem(
      id: id ?? this.id,
      difficulty: difficulty ?? this.difficulty,
      discrimination: discrimination ?? this.discrimination,
      guessing: guessing ?? this.guessing,
      contentArea: contentArea ?? this.contentArea,
      questionText: questionText ?? this.questionText,
      options: options ?? this.options,
      correctOptionIndex: correctOptionIndex ?? this.correctOptionIndex,
      calibrationCount: calibrationCount ?? this.calibrationCount,
      lastCalibrated: lastCalibrated ?? this.lastCalibrated,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'difficulty': difficulty,
        'discrimination': discrimination,
        'guessing': guessing,
        'contentArea': contentArea,
        'questionText': questionText,
        'options': options,
        'correctOptionIndex': correctOptionIndex,
        'calibrationCount': calibrationCount,
        'lastCalibrated': lastCalibrated?.toIso8601String(),
      };

  factory IRTItem.fromMap(Map<String, dynamic> map) => IRTItem(
        id: map['id'],
        difficulty: (map['difficulty'] ?? 0).toDouble(),
        discrimination: (map['discrimination'] ?? 1.0).toDouble(),
        guessing: (map['guessing'] ?? 0.25).toDouble(),
        contentArea: map['contentArea'],
        questionText: map['questionText'],
        options:
            map['options'] != null ? List<String>.from(map['options']) : null,
        correctOptionIndex: map['correctOptionIndex'],
        calibrationCount: map['calibrationCount'] ?? 0,
        lastCalibrated: map['lastCalibrated'] != null
            ? DateTime.parse(map['lastCalibrated'])
            : null,
      );
}

/// Response to an IRT item
class ItemResponse {
  final IRTItem item;
  final bool correct;
  final Duration responseTime;
  final DateTime timestamp;

  const ItemResponse({
    required this.item,
    required this.correct,
    required this.responseTime,
    required this.timestamp,
  });
}

/// Data for item calibration
class ItemCalibrationData {
  final double theta;
  final bool correct;

  const ItemCalibrationData({
    required this.theta,
    required this.correct,
  });
}

/// Reasons for stopping adaptive test
enum AdaptiveTestStopReason {
  precisionReached,
  maxItems,
  timeLimit,
  userRequest,
  itemPoolExhausted,
}

/// Proficiency levels
enum ProficiencyLevel {
  beginning('Beginning', 'Minimal understanding'),
  emerging('Emerging', 'Basic understanding'),
  developing('Developing', 'Partial understanding'),
  proficient('Proficient', 'Solid understanding'),
  advanced('Advanced', 'Expert understanding');

  final String label;
  final String description;

  const ProficiencyLevel(this.label, this.description);
}

/// Result of an adaptive test session
class AdaptiveTestResult {
  final double theta;
  final double standardError;
  final int score;
  final int percentile;
  final ProficiencyLevel proficiency;
  final List<ItemResponse> responses;
  final AdaptiveTestStopReason stopReason;
  final Duration totalTime;
  final Map<String, double>? contentScores;

  AdaptiveTestResult({
    required this.theta,
    required this.standardError,
    required this.score,
    required this.percentile,
    required this.proficiency,
    required this.responses,
    required this.stopReason,
    required this.totalTime,
    this.contentScores,
  });

  int get correctCount => responses.where((r) => r.correct).length;
  int get totalItems => responses.length;
  double get accuracy => totalItems > 0 ? correctCount / totalItems : 0;
}

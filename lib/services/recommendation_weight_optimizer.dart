import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// ML Weight Optimizer for Recommendation Systems
///
/// Analyzes user interactions to learn optimal recommendation weights.
/// Uses Multi-Armed Bandit (Thompson Sampling) to balance exploration/exploitation.
///
/// **Self-Improvement Mechanism**:
/// - Tracks click-through rates per recommendation strategy
/// - Updates weights based on user engagement (clicks, saves, dismissals)
/// - Uses Bayesian optimization to find best factor combinations
/// - Personalizes weights per user segment
///
/// **Algorithm**: Thompson Sampling (Bayesian Multi-Armed Bandit)
/// - Each weight configuration = "arm" of bandit
/// - Success = user clicked/saved recommendation
/// - Failure = user dismissed recommendation
/// - Updates Beta distribution after each interaction
/// - Samples from distribution to pick next weight config
class RecommendationWeightOptimizer {
  final FirebaseFirestore _firestore;
  final Random _random = Random();

  // Weight strategies to test
  static const List<Map<String, double>> weightStrategies = [
    // Balanced (current default)
    {
      'subject': 0.30,
      'performance': 0.25,
      'difficulty': 0.15,
      'engagement': 0.20,
      'recency': 0.10,
    },
    // Subject-focused (good for specialized learners)
    {
      'subject': 0.50,
      'performance': 0.20,
      'difficulty': 0.10,
      'engagement': 0.10,
      'recency': 0.10,
    },
    // Performance-focused (for high achievers)
    {
      'subject': 0.20,
      'performance': 0.40,
      'difficulty': 0.20,
      'engagement': 0.10,
      'recency': 0.10,
    },
    // Engagement-focused (for struggling students)
    {
      'subject': 0.20,
      'performance': 0.15,
      'difficulty': 0.10,
      'engagement': 0.45,
      'recency': 0.10,
    },
    // Recency-focused (for catching up students)
    {
      'subject': 0.25,
      'performance': 0.20,
      'difficulty': 0.15,
      'engagement': 0.15,
      'recency': 0.25,
    },
  ];

  RecommendationWeightOptimizer({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ============================================================================
  // THOMPSON SAMPLING - MULTI-ARMED BANDIT
  // ============================================================================

  /// Select best weight strategy using Thompson Sampling
  ///
  /// Returns index of weight strategy and the weights themselves.
  /// Uses Bayesian approach to balance exploration vs exploitation.
  Future<({int strategyIndex, Map<String, double> weights})>
      selectOptimalWeights(String userId) async {
    try {
      // Get performance data for each strategy
      final performances = await _getStrategyPerformances(userId);

      if (performances.isEmpty) {
        // No data yet - return default (balanced)
        Logger.adaptive(
            'No weight optimization data for user $userId, using default');
        return (strategyIndex: 0, weights: weightStrategies[0]);
      }

      // Thompson Sampling: Sample from Beta distribution for each strategy
      final samples = <double>[];
      for (int i = 0; i < weightStrategies.length; i++) {
        final perf = performances[i] ?? {'alpha': 1.0, 'beta': 1.0};
        final alpha = perf['alpha']!;
        final beta = perf['beta']!;

        // Sample from Beta(alpha, beta) distribution
        final sample = _betaSample(alpha, beta);
        samples.add(sample);
      }

      // Pick strategy with highest sample (Thompson Sampling)
      var bestIndex = 0;
      var bestSample = samples[0];
      for (int i = 1; i < samples.length; i++) {
        if (samples[i] > bestSample) {
          bestSample = samples[i];
          bestIndex = i;
        }
      }

      Logger.adaptive(
          'Selected weight strategy $bestIndex for user $userId (sample: ${bestSample.toStringAsFixed(3)})');

      return (strategyIndex: bestIndex, weights: weightStrategies[bestIndex]);
    } catch (e) {
      Logger.error('Error selecting optimal weights: $e');
      // Fallback to default
      return (strategyIndex: 0, weights: weightStrategies[0]);
    }
  }

  /// Update strategy performance based on user interaction
  ///
  /// Call this after user clicks, saves, or dismisses a recommendation.
  Future<void> updateStrategyPerformance({
    required String userId,
    required int strategyIndex,
    required bool wasSuccessful,
  }) async {
    try {
      final docRef = _firestore
          .collection('recommendation_weight_optimization')
          .doc(userId);

      final doc = await docRef.get();
      final data = doc.exists ? doc.data()! : <String, dynamic>{};

      // Get current Beta distribution parameters
      final strategyKey = 'strategy_$strategyIndex';
      final currentAlpha =
          (data[strategyKey]?['alpha'] as num?)?.toDouble() ?? 1.0;
      final currentBeta =
          (data[strategyKey]?['beta'] as num?)?.toDouble() ?? 1.0;

      // Update Beta distribution
      final newAlpha = wasSuccessful ? currentAlpha + 1 : currentAlpha;
      final newBeta = wasSuccessful ? currentBeta : currentBeta + 1;

      // Calculate success rate for logging
      final successRate = newAlpha / (newAlpha + newBeta);

      await docRef.set(
        {
          strategyKey: {
            'alpha': newAlpha,
            'beta': newBeta,
            'successRate': successRate,
            'totalTrials': newAlpha + newBeta - 2,
            'lastUpdated': FieldValue.serverTimestamp(),
          },
        },
        SetOptions(merge: true),
      );

      Logger.adaptive(
          'Updated strategy $strategyIndex for user $userId: success=$wasSuccessful, successRate=${(successRate * 100).toStringAsFixed(1)}%');
    } catch (e) {
      Logger.error('Error updating strategy performance: $e');
    }
  }

  // ============================================================================
  // USER SEGMENT OPTIMIZATION
  // ============================================================================

  /// Get optimal weights for a user segment
  ///
  /// Segments: 'beginner', 'intermediate', 'advanced', 'struggling'
  Future<Map<String, double>> getSegmentOptimalWeights(String segment) async {
    try {
      final doc = await _firestore
          .collection('recommendation_weight_optimization')
          .doc('segments')
          .get();

      if (!doc.exists) {
        return weightStrategies[0]; // Default
      }

      final data = doc.data()!;
      final segmentData = data[segment] as Map<String, dynamic>?;

      if (segmentData == null) {
        return weightStrategies[0]; // Default
      }

      return Map<String, double>.from(segmentData);
    } catch (e) {
      Logger.error('Error getting segment optimal weights: $e');
      return weightStrategies[0]; // Default
    }
  }

  /// Analyze all users and update optimal weights per segment
  ///
  /// Call this from a Cloud Function nightly or weekly.
  Future<void> optimizeSegmentWeights() async {
    try {
      Logger.adaptive('Starting segment weight optimization...');

      final segments = ['beginner', 'intermediate', 'advanced', 'struggling'];

      for (final segment in segments) {
        // Get all users in this segment
        final users = await _getUsersInSegment(segment);

        if (users.isEmpty) continue;

        // Aggregate performance data across all users in segment
        final aggregated = <int, Map<String, double>>{};

        for (final userId in users) {
          final perfs = await _getStrategyPerformances(userId);

          for (final entry in perfs.entries) {
            final strategyIndex = entry.key;
            final perf = entry.value;

            if (!aggregated.containsKey(strategyIndex)) {
              aggregated[strategyIndex] = {'alpha': 0, 'beta': 0};
            }

            aggregated[strategyIndex]!['alpha'] =
                aggregated[strategyIndex]!['alpha']! + perf['alpha']!;
            aggregated[strategyIndex]!['beta'] =
                aggregated[strategyIndex]!['beta']! + perf['beta']!;
          }
        }

        // Find best performing strategy for this segment
        var bestStrategyIndex = 0;
        var bestSuccessRate = 0.0;

        for (final entry in aggregated.entries) {
          final alpha = entry.value['alpha']!;
          final beta = entry.value['beta']!;
          final successRate = alpha / (alpha + beta);

          if (successRate > bestSuccessRate) {
            bestSuccessRate = successRate;
            bestStrategyIndex = entry.key;
          }
        }

        // Save optimal weights for segment
        await _firestore
            .collection('recommendation_weight_optimization')
            .doc('segments')
            .set(
          {
            segment: weightStrategies[bestStrategyIndex],
            '${segment}_successRate': bestSuccessRate,
            '${segment}_strategyIndex': bestStrategyIndex,
            '${segment}_lastOptimized': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        Logger.adaptive(
            'Optimized segment "$segment": strategy=$bestStrategyIndex, successRate=${(bestSuccessRate * 100).toStringAsFixed(1)}%');
      }

      Logger.adaptive('✅ Segment weight optimization complete');
    } catch (e) {
      Logger.error('Error optimizing segment weights: $e');
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Get Beta distribution parameters for each strategy
  Future<Map<int, Map<String, double>>> _getStrategyPerformances(
      String userId) async {
    try {
      final doc = await _firestore
          .collection('recommendation_weight_optimization')
          .doc(userId)
          .get();

      if (!doc.exists) return {};

      final data = doc.data()!;
      final performances = <int, Map<String, double>>{};

      for (int i = 0; i < weightStrategies.length; i++) {
        final strategyKey = 'strategy_$i';
        if (data.containsKey(strategyKey)) {
          final strategyData = data[strategyKey] as Map<String, dynamic>;
          performances[i] = {
            'alpha': (strategyData['alpha'] as num?)?.toDouble() ?? 1.0,
            'beta': (strategyData['beta'] as num?)?.toDouble() ?? 1.0,
          };
        }
      }

      return performances;
    } catch (e) {
      Logger.error('Error getting strategy performances: $e');
      return {};
    }
  }

  /// Sample from Beta distribution using Gamma distributions
  double _betaSample(double alpha, double beta) {
    final x = _gammaSample(alpha);
    final y = _gammaSample(beta);
    return x / (x + y);
  }

  /// Sample from Gamma distribution using Marsaglia-Tsang method
  double _gammaSample(double alpha) {
    if (alpha < 1) {
      // Use Ahrens-Dieter acceptance-rejection method
      return _gammaSample(alpha + 1) * pow(_random.nextDouble(), 1 / alpha);
    }

    final d = alpha - 1.0 / 3.0;
    final c = 1.0 / sqrt(9.0 * d);

    while (true) {
      double x, v;

      do {
        x = _normalSample();
        v = 1.0 + c * x;
      } while (v <= 0.0);

      v = v * v * v;
      final u = _random.nextDouble();

      if (u < 1.0 - 0.0331 * x * x * x * x) {
        return d * v;
      }

      if (log(u) < 0.5 * x * x + d * (1.0 - v + log(v))) {
        return d * v;
      }
    }
  }

  /// Sample from standard normal distribution using Box-Muller transform
  double _normalSample() {
    final u1 = _random.nextDouble();
    final u2 = _random.nextDouble();
    return sqrt(-2.0 * log(u1)) * cos(2.0 * pi * u2);
  }

  /// Get users in a specific segment
  Future<List<String>> _getUsersInSegment(String segment) async {
    try {
      // Query users collection for segment
      final snapshot = await _firestore
          .collection('users')
          .where('segment', isEqualTo: segment)
          .limit(1000)
          .get();

      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      Logger.error('Error getting users in segment: $e');
      return [];
    }
  }

  // ============================================================================
  // ANALYTICS & REPORTING
  // ============================================================================

  /// Get optimization statistics for a user
  Future<Map<String, dynamic>> getUserOptimizationStats(String userId) async {
    try {
      final doc = await _firestore
          .collection('recommendation_weight_optimization')
          .doc(userId)
          .get();

      if (!doc.exists) {
        return {
          'hasData': false,
          'message': 'No optimization data yet',
        };
      }

      final data = doc.data()!;
      final stats = <String, dynamic>{
        'hasData': true,
        'strategies': <Map<String, dynamic>>[],
      };

      for (int i = 0; i < weightStrategies.length; i++) {
        final strategyKey = 'strategy_$i';
        if (data.containsKey(strategyKey)) {
          final strategyData = data[strategyKey] as Map<String, dynamic>;
          final alpha = (strategyData['alpha'] as num?)?.toDouble() ?? 1.0;
          final beta = (strategyData['beta'] as num?)?.toDouble() ?? 1.0;
          final successRate = alpha / (alpha + beta);

          stats['strategies'].add({
            'index': i,
            'name': _getStrategyName(i),
            'successRate': successRate,
            'trials': alpha + beta - 2,
            'weights': weightStrategies[i],
          });
        }
      }

      // Sort by success rate
      (stats['strategies'] as List).sort(
          (a, b) => (b['successRate'] as double).compareTo(a['successRate']));

      return stats;
    } catch (e) {
      Logger.error('Error getting user optimization stats: $e');
      return {'hasData': false, 'error': e.toString()};
    }
  }

  String _getStrategyName(int index) {
    switch (index) {
      case 0:
        return 'Balanced';
      case 1:
        return 'Subject-Focused';
      case 2:
        return 'Performance-Focused';
      case 3:
        return 'Engagement-Focused';
      case 4:
        return 'Recency-Focused';
      default:
        return 'Strategy $index';
    }
  }

  // ============================================================================
  // ENTERPRISE FEATURES - AUTO-TUNING & MONITORING
  // ============================================================================

  /// Check if user's optimization has converged (found best strategy)
  /// Convergence = one strategy significantly outperforms others
  Future<bool> hasConverged(String userId, {double threshold = 0.15}) async {
    try {
      final stats = await getUserOptimizationStats(userId);
      if (!stats['hasData']) return false;

      final strategies = stats['strategies'] as List<dynamic>;
      if (strategies.length < 2) return false;

      // Check if best strategy has >15% better success rate than second-best
      final bestRate = strategies[0]['successRate'] as double;
      final secondRate = strategies[1]['successRate'] as double;
      final trials = strategies[0]['trials'] as int;

      // Need at least 20 trials and 15% difference
      return trials >= 20 && (bestRate - secondRate) >= threshold;
    } catch (e) {
      return false;
    }
  }

  /// Get convergence status and recommendation quality score
  Future<Map<String, dynamic>> getOptimizationHealth(String userId) async {
    try {
      final stats = await getUserOptimizationStats(userId);
      if (!stats['hasData']) {
        return {
          'status': 'cold_start',
          'quality': 0.0,
          'message': 'Learning in progress - need more interactions',
          'trialsNeeded': 20,
        };
      }

      final strategies = stats['strategies'] as List<dynamic>;
      if (strategies.isEmpty) {
        return {
          'status': 'cold_start',
          'quality': 0.0,
          'message': 'No data yet',
          'trialsNeeded': 20,
        };
      }

      final bestStrategy = strategies[0];
      final successRate = bestStrategy['successRate'] as double;
      final trials = bestStrategy['trials'] as int;
      final hasConverged = await this.hasConverged(userId);

      String status;
      String message;
      if (hasConverged) {
        status = 'converged';
        message =
            'Optimal strategy found: ${bestStrategy['name']} (${(successRate * 100).toStringAsFixed(1)}% success)';
      } else if (trials >= 10) {
        status = 'learning';
        message =
            'Actively learning - ${20 - trials} more trials to convergence';
      } else {
        status = 'cold_start';
        message = 'Initial exploration - ${20 - trials} trials needed';
      }

      return {
        'status': status,
        'quality': successRate,
        'bestStrategy': bestStrategy['name'],
        'trials': trials,
        'message': message,
        'converged': hasConverged,
      };
    } catch (e) {
      return {
        'status': 'error',
        'quality': 0.0,
        'message': e.toString(),
      };
    }
  }

  /// Auto-detect user segment based on behavior for cold-start
  Future<String> detectUserSegment(String userId) async {
    try {
      // Get user performance data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return 'intermediate';

      final userData = userDoc.data()!;
      final xp = (userData['xp'] as num?)?.toInt() ?? 0;
      final accuracy = (userData['overallAccuracy'] as num?)?.toDouble() ?? 0.0;
      final studyStreak = (userData['studyStreak'] as num?)?.toInt() ?? 0;

      // Classification logic
      if (xp < 1000 || studyStreak < 7) {
        return 'beginner';
      } else if (xp < 5000 || accuracy < 0.7) {
        return accuracy < 0.6 ? 'struggling' : 'intermediate';
      } else {
        return 'advanced';
      }
    } catch (e) {
      return 'intermediate'; // Safe default
    }
  }

  /// Initialize new user with segment-based priors (faster cold-start)
  Future<void> initializeWithSegmentPriors(String userId) async {
    try {
      // Detect user segment
      final segment = await detectUserSegment(userId);

      Logger.adaptive('Initializing user $userId with segment: $segment');

      // Get segment-optimal weights
      final segmentWeights = await getSegmentOptimalWeights(segment);

      // Find which strategy matches best with segment weights
      int bestStrategyIndex = 0;
      double bestMatch = 0.0;

      for (int i = 0; i < weightStrategies.length; i++) {
        final strategy = weightStrategies[i];
        double match = 0.0;

        // Calculate similarity between segment weights and strategy
        for (final key in segmentWeights.keys) {
          final diff = (segmentWeights[key]! - (strategy[key] ?? 0.0)).abs();
          match += 1.0 - diff; // Higher score for closer match
        }

        if (match > bestMatch) {
          bestMatch = match;
          bestStrategyIndex = i;
        }
      }

      // Initialize with higher prior for best-matching strategy
      final docRef = _firestore
          .collection('recommendation_weight_optimization')
          .doc(userId);

      await docRef.set({
        'segment': segment,
        'initializedAt': FieldValue.serverTimestamp(),
        'strategy_$bestStrategyIndex': {
          'alpha': 3.0, // Higher prior = more confidence
          'beta': 1.0,
          'successRate': 0.75,
          'totalTrials': 2,
          'lastUpdated': FieldValue.serverTimestamp(),
        },
      });

      Logger.adaptive(
          'Initialized user $userId with strategy $bestStrategyIndex based on segment $segment');
    } catch (e) {
      Logger.error('Error initializing segment priors: $e');
    }
  }

  /// Get system-wide optimization metrics (for monitoring dashboard)
  Future<Map<String, dynamic>> getSystemMetrics() async {
    try {
      // Count users by optimization status
      final allUsers = await _firestore
          .collection('recommendation_weight_optimization')
          .get();

      int coldStart = 0;
      int learning = 0;
      int converged = 0;
      final strategyWins = <int, int>{};

      for (final doc in allUsers.docs) {
        final data = doc.data();
        int maxTrials = 0;
        int bestStrategy = 0;
        double bestRate = 0.0;

        for (int i = 0; i < weightStrategies.length; i++) {
          final strategyKey = 'strategy_$i';
          if (data.containsKey(strategyKey)) {
            final strategyData = data[strategyKey] as Map<String, dynamic>;
            final alpha = (strategyData['alpha'] as num?)?.toDouble() ?? 1.0;
            final beta = (strategyData['beta'] as num?)?.toDouble() ?? 1.0;
            final trials = (alpha + beta - 2).toInt();
            final rate = alpha / (alpha + beta);

            if (trials > maxTrials) maxTrials = trials;
            if (rate > bestRate) {
              bestRate = rate;
              bestStrategy = i;
            }
          }
        }

        // Classify user
        if (maxTrials < 10) {
          coldStart++;
        } else if (maxTrials < 20) {
          learning++;
        } else {
          converged++;
          strategyWins[bestStrategy] = (strategyWins[bestStrategy] ?? 0) + 1;
        }
      }

      return {
        'totalUsers': allUsers.docs.length,
        'coldStart': coldStart,
        'learning': learning,
        'converged': converged,
        'strategyWins': strategyWins,
        'avgConvergenceRate':
            converged / (allUsers.docs.isNotEmpty ? allUsers.docs.length : 1),
      };
    } catch (e) {
      Logger.error('Error getting system metrics: $e');
      return {
        'error': e.toString(),
        'totalUsers': 0,
      };
    }
  }
}

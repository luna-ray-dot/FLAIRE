import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';

/// Service for ensuring fair play in battles by compensating for connection issues
/// Adjusts timing, scoring, and provides handicaps based on connection quality
class BattleFairnessService {
  factory BattleFairnessService() => _instance;
  BattleFairnessService._internal();
  static final BattleFairnessService _instance =
      BattleFairnessService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Connection quality tracking per player
  final Map<String, List<ConnectionQualitySnapshot>> _connectionHistory = {};

  // Latency compensation tracking
  final Map<String, LatencyCompensation> _latencyCompensation = {};

  // Fairness adjustments tracking
  final Map<String, FairnessAdjustment> _fairnessAdjustments = {};

  // Constants
  static const Duration goodConnectionThreshold = Duration(milliseconds: 100);
  static const Duration fairConnectionThreshold = Duration(milliseconds: 300);
  static const Duration poorConnectionThreshold = Duration(milliseconds: 600);

  static const double maxTimeHandicapMultiplier = 1.5; // 50% extra time max
  static const double minConnectionQualityForHandicap =
      0.3; // Below 30% quality
  static const int minSamplesForCompensation = 3; // Need 3 samples minimum

  static const Duration slowConnectionGracePeriod = Duration(seconds: 10);
  static const Duration reconnectionTimePenaltyWaiver =
      Duration(seconds: 15); // No penalty for first 15s of reconnection

  /// Initialize fairness tracking for a battle
  Future<void> initializeBattle(String battleId, List<String> playerIds) async {
    try {
      Logger.info('Initializing fairness tracking for battle: $battleId');

      for (final playerId in playerIds) {
        _connectionHistory[playerId] = [];
        _latencyCompensation[playerId] = LatencyCompensation(
          userId: playerId,
          averageLatency: Duration.zero,
          samples: 0,
          lastUpdated: DateTime.now(),
        );
        _fairnessAdjustments[playerId] = FairnessAdjustment(
          userId: playerId,
          timeHandicapMultiplier: 1.0,
          latencyCompensation: Duration.zero,
          connectionQualityScore: 1.0,
          adjustmentsApplied: [],
        );
      }

      // Store initial fairness state in Firestore
      await _firestore.collection('battles').doc(battleId).update({
        'fairnessTracking': {
          'initialized': true,
          'initializedAt': FieldValue.serverTimestamp(),
          'playerCompensations': playerIds
              .map((id) => {
                    'userId': id,
                    'timeHandicap': 1.0,
                    'latencyCompensation': 0,
                    'connectionQuality': 1.0,
                  })
              .toList(),
        },
      });

      Logger.info(
          'Fairness tracking initialized for ${playerIds.length} players');
    } catch (e) {
      Logger.error('Failed to initialize fairness tracking: $e');
    }
  }

  /// Record connection quality snapshot
  Future<void> recordConnectionQuality({
    required String battleId,
    required String userId,
    required ConnectionStatus status,
    required Duration? latency,
  }) async {
    try {
      final snapshot = ConnectionQualitySnapshot(
        timestamp: DateTime.now(),
        status: status,
        latency: latency ?? Duration.zero,
      );

      _connectionHistory[userId] ??= [];
      _connectionHistory[userId]!.add(snapshot);

      // Keep only last 10 samples to avoid memory bloat
      if (_connectionHistory[userId]!.length > 10) {
        _connectionHistory[userId]!.removeAt(0);
      }

      // Update latency compensation if we have enough samples
      if (_connectionHistory[userId]!.length >= minSamplesForCompensation) {
        await _updateLatencyCompensation(battleId, userId);
      }

      // Check if fairness adjustments are needed
      await _evaluateFairnessAdjustments(battleId, userId);
    } catch (e) {
      Logger.error('Failed to record connection quality: $e');
    }
  }

  /// Get compensated answer time for a player
  /// This adjusts the time based on their connection quality
  Duration getCompensatedAnswerTime({
    required String userId,
    required Duration actualTime,
  }) {
    final adjustment = _fairnessAdjustments[userId];
    if (adjustment == null) return actualTime;

    // Apply latency compensation (subtract estimated latency)
    final compensated = actualTime - adjustment.latencyCompensation;

    // Apply time handicap multiplier for poor connections
    final withHandicap = compensated * adjustment.timeHandicapMultiplier;

    Logger.debug(
        'Answer time compensation for $userId: $actualTime -> $withHandicap '
        '(latency: ${adjustment.latencyCompensation}, handicap: ${adjustment.timeHandicapMultiplier}x)');

    return withHandicap;
  }

  /// Calculate fairness-adjusted score
  /// Players with poor connections don't get penalized for slower responses
  int calculateFairScore({
    required String userId,
    required int baseScore,
    required Duration responseTime,
    required bool isCorrect,
  }) {
    if (!isCorrect) return 0;

    final adjustment = _fairnessAdjustments[userId];
    if (adjustment == null) return baseScore;

    // Fast response bonus (only if connection is good)
    int fairScore = baseScore;

    if (adjustment.connectionQualityScore >= 0.8) {
      // Good connection: Normal fast bonus
      if (responseTime < const Duration(seconds: 5)) {
        fairScore += 50; // Fast answer bonus
      } else if (responseTime < const Duration(seconds: 10)) {
        fairScore += 25; // Moderate speed bonus
      }
    } else if (adjustment.connectionQualityScore >= 0.5) {
      // Fair connection: Reduced fast bonus
      if (responseTime < const Duration(seconds: 8)) {
        fairScore += 25; // Adjusted fast bonus
      }
    }
    // Poor connection: No time-based bonus (fairness)

    // Apply connection quality penalty only if severe
    if (adjustment.connectionQualityScore < 0.3) {
      // Very poor connection: Small compensation bonus
      fairScore = (fairScore * 1.1)
          .round(); // 10% bonus for dealing with poor connection
      Logger.info(
          'Applied poor connection compensation for $userId: ${fairScore - baseScore} bonus points');
    }

    return fairScore;
  }

  /// Check if player should get grace period for slow connection
  bool shouldApplySlowConnectionGrace({
    required String userId,
    required DateTime questionStartTime,
  }) {
    final adjustment = _fairnessAdjustments[userId];
    if (adjustment == null) return false;

    // If connection quality is poor and it's early in the question
    final timeSinceStart = DateTime.now().difference(questionStartTime);
    final shouldGrant = adjustment.connectionQualityScore < 0.5 &&
        timeSinceStart < slowConnectionGracePeriod;

    if (shouldGrant) {
      Logger.info(
          'Granting slow connection grace period for $userId (quality: ${adjustment.connectionQualityScore})');
    }

    return shouldGrant;
  }

  /// Check if reconnection time penalty should be waived
  bool shouldWaiveReconnectionPenalty({
    required String userId,
    required DateTime disconnectTime,
  }) {
    final reconnectionDuration = DateTime.now().difference(disconnectTime);
    final shouldWaive = reconnectionDuration <= reconnectionTimePenaltyWaiver;

    if (shouldWaive) {
      Logger.info(
          'Waiving reconnection penalty for $userId (reconnected in ${reconnectionDuration.inSeconds}s)');
    }

    return shouldWaive;
  }

  /// Generate fairness report for a battle
  Future<FairnessReport> generateFairnessReport(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final battleData = battleDoc.data() as Map<String, dynamic>;
      final participants =
          (battleData['participants'] as List).cast<Map<String, dynamic>>();

      List<PlayerFairnessReport> playerReports = [];

      for (var participant in participants) {
        final userId = participant['userId'] as String;
        final connectionHistory = _connectionHistory[userId] ?? [];
        final adjustment = _fairnessAdjustments[userId];

        if (adjustment == null) continue;

        playerReports.add(PlayerFairnessReport(
          userId: userId,
          username: participant['username'] ?? 'Unknown',
          averageLatency: _calculateAverageLatency(connectionHistory),
          connectionQualityScore: adjustment.connectionQualityScore,
          timeHandicapApplied: adjustment.timeHandicapMultiplier != 1.0,
          timeHandicapMultiplier: adjustment.timeHandicapMultiplier,
          latencyCompensation: adjustment.latencyCompensation,
          adjustmentsApplied: adjustment.adjustmentsApplied,
          connectionHistory: connectionHistory,
        ));
      }

      final report = FairnessReport(
        playerReports: playerReports,
        totalPlayersWithHandicap:
            playerReports.where((r) => r.timeHandicapApplied).length,
        averageBattleLatency: _calculateOverallAverageLatency(playerReports),
        generatedAt: DateTime.now(),
      );

      // Store report in Firestore
      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('metadata')
          .doc('fairness_report')
          .set({
        'totalPlayersWithHandicap': report.totalPlayersWithHandicap,
        'averageBattleLatency': report.averageBattleLatency.inMilliseconds,
        'generatedAt': report.generatedAt.toIso8601String(),
        'playerReports': report.playerReports
            .map((pr) => {
                  'userId': pr.userId,
                  'username': pr.username,
                  'averageLatency': pr.averageLatency.inMilliseconds,
                  'connectionQualityScore': pr.connectionQualityScore,
                  'timeHandicapApplied': pr.timeHandicapApplied,
                  'timeHandicapMultiplier': pr.timeHandicapMultiplier,
                  'latencyCompensation': pr.latencyCompensation.inMilliseconds,
                  'adjustmentsApplied': pr.adjustmentsApplied,
                })
            .toList(),
      });

      Logger.info(
          'Fairness report generated: ${report.totalPlayersWithHandicap} players with handicap');
      return report;
    } catch (e) {
      Logger.error('Failed to generate fairness report: $e');
      rethrow;
    }
  }

  /// Clean up fairness data after battle
  void clearPlayerData(String userId) {
    _connectionHistory.remove(userId);
    _latencyCompensation.remove(userId);
    _fairnessAdjustments.remove(userId);
    Logger.debug('Cleared fairness data for user: $userId');
  }

  /// Clear all fairness data
  void clearAllData() {
    _connectionHistory.clear();
    _latencyCompensation.clear();
    _fairnessAdjustments.clear();
    Logger.info('Cleared all fairness tracking data');
  }

  // ==================== Private Methods ====================

  /// Update latency compensation based on connection history
  Future<void> _updateLatencyCompensation(
      String battleId, String userId) async {
    final history = _connectionHistory[userId];
    if (history == null || history.isEmpty) return;

    // Calculate average latency from samples
    final validSamples =
        history.where((s) => s.latency > Duration.zero).toList();
    if (validSamples.isEmpty) return;

    final totalLatency = validSamples.fold<Duration>(
      Duration.zero,
      (accumulator, sample) => accumulator + sample.latency,
    );
    final avgLatency = totalLatency ~/ validSamples.length;

    _latencyCompensation[userId] = LatencyCompensation(
      userId: userId,
      averageLatency: avgLatency,
      samples: validSamples.length,
      lastUpdated: DateTime.now(),
    );

    Logger.debug(
        'Updated latency compensation for $userId: ${avgLatency.inMilliseconds}ms (${validSamples.length} samples)');
  }

  /// Evaluate and apply fairness adjustments
  Future<void> _evaluateFairnessAdjustments(
      String battleId, String userId) async {
    final history = _connectionHistory[userId];
    if (history == null || history.isEmpty) return;

    final latencyComp = _latencyCompensation[userId];
    final currentAdjustment = _fairnessAdjustments[userId];
    if (latencyComp == null || currentAdjustment == null) return;

    // Calculate connection quality score (0.0 - 1.0)
    final qualityScore = _calculateConnectionQualityScore(history);

    // Determine time handicap based on connection quality
    double timeHandicap = 1.0;
    Duration latencyCompensation = Duration.zero;
    List<String> adjustments = [];

    if (qualityScore < minConnectionQualityForHandicap) {
      // Very poor connection: Apply maximum handicap
      timeHandicap = maxTimeHandicapMultiplier;
      adjustments.add('Maximum time handicap (${maxTimeHandicapMultiplier}x)');
    } else if (qualityScore < 0.5) {
      // Poor connection: Apply moderate handicap
      timeHandicap = 1.3;
      adjustments.add('Moderate time handicap (1.3x)');
    } else if (qualityScore < 0.7) {
      // Fair connection: Apply small handicap
      timeHandicap = 1.15;
      adjustments.add('Small time handicap (1.15x)');
    }

    // Apply latency compensation if average latency is significant
    if (latencyComp.averageLatency > goodConnectionThreshold) {
      latencyCompensation = latencyComp.averageLatency;
      adjustments
          .add('Latency compensation: ${latencyCompensation.inMilliseconds}ms');
    }

    // Update fairness adjustment
    _fairnessAdjustments[userId] = FairnessAdjustment(
      userId: userId,
      timeHandicapMultiplier: timeHandicap,
      latencyCompensation: latencyCompensation,
      connectionQualityScore: qualityScore,
      adjustmentsApplied: adjustments,
    );

    // Store in Firestore if adjustments were made
    if (adjustments.isNotEmpty) {
      await _firestore.collection('battles').doc(battleId).update({
        'fairnessTracking.playerCompensations': FieldValue.arrayUnion([
          {
            'userId': userId,
            'timeHandicap': timeHandicap,
            'latencyCompensation': latencyCompensation.inMilliseconds,
            'connectionQuality': qualityScore,
            'adjustments': adjustments,
            'appliedAt': FieldValue.serverTimestamp(),
          }
        ]),
      });

      Logger.warning(
          'Applied fairness adjustments for $userId: ${adjustments.join(", ")}');
    }
  }

  /// Calculate connection quality score (0.0 - 1.0)
  double _calculateConnectionQualityScore(
      List<ConnectionQualitySnapshot> history) {
    if (history.isEmpty) return 1.0;

    double totalScore = 0.0;

    for (final snapshot in history) {
      double sampleScore = 1.0;

      // Status scoring
      switch (snapshot.status) {
        case ConnectionStatus.online:
          sampleScore *= 1.0;
          break;
        case ConnectionStatus.slow:
          sampleScore *= 0.7;
          break;
        case ConnectionStatus.offline:
          sampleScore *= 0.3;
          break;
        case ConnectionStatus.reconnecting:
          sampleScore *= 0.5;
          break;
      }

      // Latency scoring
      if (snapshot.latency <= goodConnectionThreshold) {
        sampleScore *= 1.0;
      } else if (snapshot.latency <= fairConnectionThreshold) {
        sampleScore *= 0.8;
      } else if (snapshot.latency <= poorConnectionThreshold) {
        sampleScore *= 0.5;
      } else {
        sampleScore *= 0.3;
      }

      totalScore += sampleScore;
    }

    return totalScore / history.length;
  }

  /// Calculate average latency from connection history
  Duration _calculateAverageLatency(List<ConnectionQualitySnapshot> history) {
    if (history.isEmpty) return Duration.zero;

    final validSamples =
        history.where((s) => s.latency > Duration.zero).toList();
    if (validSamples.isEmpty) return Duration.zero;

    final totalLatency = validSamples.fold<Duration>(
      Duration.zero,
      (accumulator, sample) => accumulator + sample.latency,
    );

    return totalLatency ~/ validSamples.length;
  }

  /// Calculate overall average latency across all players
  Duration _calculateOverallAverageLatency(List<PlayerFairnessReport> reports) {
    if (reports.isEmpty) return Duration.zero;

    final totalLatency = reports.fold<Duration>(
      Duration.zero,
      (accumulator, report) => accumulator + report.averageLatency,
    );

    return totalLatency ~/ reports.length;
  }
}

// ==================== Data Models ====================

/// Connection quality snapshot at a point in time
class ConnectionQualitySnapshot {
  final DateTime timestamp;
  final ConnectionStatus status;
  final Duration latency;

  ConnectionQualitySnapshot({
    required this.timestamp,
    required this.status,
    required this.latency,
  });
}

/// Latency compensation data
class LatencyCompensation {
  final String userId;
  final Duration averageLatency;
  final int samples;
  final DateTime lastUpdated;

  LatencyCompensation({
    required this.userId,
    required this.averageLatency,
    required this.samples,
    required this.lastUpdated,
  });
}

/// Fairness adjustment applied to a player
class FairnessAdjustment {
  final String userId;
  final double
      timeHandicapMultiplier; // 1.0 = no handicap, 1.5 = 50% extra time
  final Duration latencyCompensation;
  final double connectionQualityScore; // 0.0 - 1.0
  final List<String> adjustmentsApplied;

  FairnessAdjustment({
    required this.userId,
    required this.timeHandicapMultiplier,
    required this.latencyCompensation,
    required this.connectionQualityScore,
    required this.adjustmentsApplied,
  });
}

/// Fairness report for a player
class PlayerFairnessReport {
  final String userId;
  final String username;
  final Duration averageLatency;
  final double connectionQualityScore;
  final bool timeHandicapApplied;
  final double timeHandicapMultiplier;
  final Duration latencyCompensation;
  final List<String> adjustmentsApplied;
  final List<ConnectionQualitySnapshot> connectionHistory;

  PlayerFairnessReport({
    required this.userId,
    required this.username,
    required this.averageLatency,
    required this.connectionQualityScore,
    required this.timeHandicapApplied,
    required this.timeHandicapMultiplier,
    required this.latencyCompensation,
    required this.adjustmentsApplied,
    required this.connectionHistory,
  });
}

/// Overall fairness report for a battle
class FairnessReport {
  final List<PlayerFairnessReport> playerReports;
  final int totalPlayersWithHandicap;
  final Duration averageBattleLatency;
  final DateTime generatedAt;

  FairnessReport({
    required this.playerReports,
    required this.totalPlayersWithHandicap,
    required this.averageBattleLatency,
    required this.generatedAt,
  });
}

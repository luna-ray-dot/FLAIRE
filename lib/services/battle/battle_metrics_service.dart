import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Production-grade battle monitoring and metrics service
///
/// Features:
/// - Failed validation tracking
/// - Dedupe hit counters
/// - Match failure rates
/// - Latency tracking
/// - Health dashboard metrics
///
/// Risk mitigation:
/// - Silent failures → All errors logged with context
/// - Performance degradation → Latency metrics alert early
/// - Exploit patterns → Anomaly detection from metrics
/// - Operational blind spots → Comprehensive dashboard
class BattleMetricsService {
  factory BattleMetricsService() => _instance;
  BattleMetricsService._internal();
  static final BattleMetricsService _instance =
      BattleMetricsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Record validation failure
  Future<void> recordValidationFailure({
    required String battleId,
    required String validationType, // "state", "action", "turn", "reward"
    required String reason,
  }) async {
    try {
      await _firestore.collection('metrics').doc('battle_validations').set({
        'failures': FieldValue.increment(1),
        'lastFailure': {
          'battleId': battleId,
          'type': validationType,
          'reason': reason,
          'timestamp': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      await _firestore
          .collection('metrics')
          .doc('battle_validations')
          .collection('failures')
          .add({
        'battleId': battleId,
        'type': validationType,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.warning('Validation failure recorded: $validationType - $reason');
    } catch (e) {
      Logger.error('Failed to record validation failure: $e');
    }
  }

  /// Record dedupe hit (action was duplicate)
  Future<void> recordDedupeHit({
    required String battleId,
    required String actionId,
  }) async {
    try {
      await _firestore.collection('metrics').doc('action_dedupe').set({
        'hits': FieldValue.increment(1),
        'lastHit': {
          'battleId': battleId,
          'actionId': actionId,
          'timestamp': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      Logger.info('Dedupe hit recorded for action $actionId');
    } catch (e) {
      Logger.error('Failed to record dedupe hit: $e');
    }
  }

  /// Record match failure
  Future<void> recordMatchFailure({
    required String userId,
    required String reason, // "no_opponents", "timeout", "error"
  }) async {
    try {
      await _firestore.collection('metrics').doc('matchmaking').set({
        'failures': FieldValue.increment(1),
        'lastFailure': {
          'userId': userId,
          'reason': reason,
          'timestamp': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      Logger.warning('Match failure recorded: $reason');
    } catch (e) {
      Logger.error('Failed to record match failure: $e');
    }
  }

  /// Record latency measurement
  Future<void> recordLatency({
    required String battleId,
    required String operation, // "submit_answer", "load_battle", "complete"
    required int milliseconds,
  }) async {
    try {
      await _firestore.collection('metrics').doc('latency').set({
        'measurements': FieldValue.increment(1),
        'totalMs': FieldValue.increment(milliseconds),
        'lastMeasurement': {
          'battleId': battleId,
          'operation': operation,
          'ms': milliseconds,
          'timestamp': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      if (milliseconds > 5000) {
        Logger.warning(
            'High latency detected: $operation took ${milliseconds}ms');
      }
    } catch (e) {
      Logger.error('Failed to record latency: $e');
    }
  }

  /// Get health dashboard metrics
  Future<HealthMetrics> getHealthMetrics() async {
    try {
      final validations = await _firestore
          .collection('metrics')
          .doc('battle_validations')
          .get();
      final dedupe =
          await _firestore.collection('metrics').doc('action_dedupe').get();
      final matchmaking =
          await _firestore.collection('metrics').doc('matchmaking').get();
      final latency =
          await _firestore.collection('metrics').doc('latency').get();

      final validationData = validations.data() ?? {};
      final dedupeData = dedupe.data() ?? {};
      final matchmakingData = matchmaking.data() ?? {};
      final latencyData = latency.data() ?? {};

      final totalLatency = (latencyData['totalMs'] as num?)?.toInt() ?? 0;
      final measurements = (latencyData['measurements'] as num?)?.toInt() ?? 1;
      final avgLatency = totalLatency / measurements;

      return HealthMetrics(
        validationFailures: (validationData['failures'] as num?)?.toInt() ?? 0,
        dedupeHits: (dedupeData['hits'] as num?)?.toInt() ?? 0,
        matchFailures: (matchmakingData['failures'] as num?)?.toInt() ?? 0,
        averageLatencyMs: avgLatency.toInt(),
        status: _calculateHealthStatus(
          validationData: validationData,
          dedupeData: dedupeData,
          matchmakingData: matchmakingData,
          avgLatency: avgLatency,
        ),
      );
    } catch (e) {
      Logger.error('Failed to get health metrics: $e');
      return HealthMetrics(
        validationFailures: 0,
        dedupeHits: 0,
        matchFailures: 0,
        averageLatencyMs: 0,
        status: HealthStatus.unknown,
      );
    }
  }

  HealthStatus _calculateHealthStatus({
    required Map<String, dynamic> validationData,
    required Map<String, dynamic> dedupeData,
    required Map<String, dynamic> matchmakingData,
    required double avgLatency,
  }) {
    final validationFailures =
        (validationData['failures'] as num?)?.toInt() ?? 0;
    final matchFailures = (matchmakingData['failures'] as num?)?.toInt() ?? 0;

    // Critical: High validation failures or extreme latency
    if (validationFailures > 100 || avgLatency > 10000) {
      return HealthStatus.critical;
    }

    // Warning: Moderate issues
    if (validationFailures > 50 || matchFailures > 20 || avgLatency > 5000) {
      return HealthStatus.warning;
    }

    // Healthy
    return HealthStatus.healthy;
  }

  /// Reset metrics (admin only)
  Future<bool> resetMetrics() async {
    try {
      final batch = _firestore.batch();

      batch.delete(_firestore.collection('metrics').doc('battle_validations'));
      batch.delete(_firestore.collection('metrics').doc('action_dedupe'));
      batch.delete(_firestore.collection('metrics').doc('matchmaking'));
      batch.delete(_firestore.collection('metrics').doc('latency'));

      await batch.commit();

      Logger.info('Metrics reset successfully');
      return true;
    } catch (e) {
      Logger.error('Failed to reset metrics: $e');
      return false;
    }
  }
}

class HealthMetrics {
  final int validationFailures;
  final int dedupeHits;
  final int matchFailures;
  final int averageLatencyMs;
  final HealthStatus status;

  HealthMetrics({
    required this.validationFailures,
    required this.dedupeHits,
    required this.matchFailures,
    required this.averageLatencyMs,
    required this.status,
  });
}

enum HealthStatus {
  healthy,
  warning,
  critical,
  unknown,
}

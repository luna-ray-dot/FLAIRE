import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Production-grade battle state validator and sanitizer
///
/// Features:
/// - Stat capping prevents overflow exploits
/// - Draw resolution with tiebreaker rules
/// - Abort handling ensures clean exit
/// - Desync recovery mechanisms
///
/// Risk mitigation:
/// - Stat overflow → Clamp all values to safe ranges
/// - Simultaneous KO → Deterministic tiebreaker
/// - Battle stuck states → Auto-resolution after timeout
/// - Invalid state → Sanitize and log errors
class BattleStateValidatorService {
  factory BattleStateValidatorService() => _instance;
  BattleStateValidatorService._internal();
  static final BattleStateValidatorService _instance =
      BattleStateValidatorService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stat limits (prevent overflow)
  static const int maxScore = 1000000;
  static const int maxHP = 9999;
  static const int maxDamage = 9999;
  static const double maxAccuracy = 100.0;
  static const int maxCombo = 999;
  static const int maxLevel = 999;

  /// Validate and sanitize battle state
  Future<StateValidationResult> validateBattleState(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();

      if (!battleDoc.exists) {
        return StateValidationResult(
          isValid: false,
          errors: ['Battle not found'],
          sanitizedData: {},
        );
      }

      final data = Map<String, dynamic>.from(battleDoc.data()!);
      final errors = <String>[];

      // Validate participants
      if (data['participants'] is List) {
        final participants = List.from(data['participants']);

        for (var i = 0; i < participants.length; i++) {
          final participant = Map<String, dynamic>.from(participants[i]);

          // Clamp score
          if (participant['score'] != null) {
            final score = participant['score'] as num;
            if (score > maxScore) {
              errors.add(
                  'Player ${participant['userId']} score capped from $score to $maxScore');
              participant['score'] = maxScore;
            } else if (score < 0) {
              errors.add(
                  'Player ${participant['userId']} score reset from $score to 0');
              participant['score'] = 0;
            }
          }

          // Clamp accuracy
          if (participant['accuracy'] != null) {
            final accuracy = participant['accuracy'] as num;
            if (accuracy > maxAccuracy) {
              errors.add(
                  'Player ${participant['userId']} accuracy capped to $maxAccuracy');
              participant['accuracy'] = maxAccuracy;
            } else if (accuracy < 0) {
              participant['accuracy'] = 0.0;
            }
          }

          // Clamp XP earned
          if (participant['xpEarned'] != null) {
            final xp = participant['xpEarned'] as num;
            if (xp > maxScore) {
              errors.add('Player ${participant['userId']} XP capped');
              participant['xpEarned'] = maxScore;
            } else if (xp < 0) {
              participant['xpEarned'] = 0;
            }
          }

          participants[i] = participant;
        }

        data['participants'] = participants;
      }

      // Validate turn index
      if (data['currentTurnIndex'] != null && data['turnOrder'] is List) {
        final turnIndex = data['currentTurnIndex'] as num;
        final turnOrder = List.from(data['turnOrder']);

        if (turnIndex < 0 || turnIndex >= turnOrder.length) {
          errors.add(
              'Invalid turn index $turnIndex (max ${turnOrder.length - 1}), resetting to 0');
          data['currentTurnIndex'] = 0;
        }
      }

      // Write sanitized data back if errors found
      if (errors.isNotEmpty) {
        await _firestore.collection('battles').doc(battleId).update(data);
        Logger.warning(
            'Sanitized battle $battleId: ${errors.length} issues fixed');
      }

      return StateValidationResult(
        isValid: errors.isEmpty,
        errors: errors,
        sanitizedData: data,
      );
    } catch (e) {
      Logger.error('State validation failed: $e');
      return StateValidationResult(
        isValid: false,
        errors: ['Validation error: $e'],
        sanitizedData: {},
      );
    }
  }

  /// Resolve draw (simultaneous defeat or tie score)
  Future<String> resolveDraw({
    required String battleId,
    required List<String> tiedUserIds,
  }) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      final participants = List.from(battleDoc.data()?['participants'] ?? []);

      // Tiebreaker rules (in order):
      // 1. Highest accuracy
      // 2. Fastest average response time
      // 3. Earlier join time
      // 4. Alphabetical userId (deterministic fallback)

      String winnerId = tiedUserIds.first;
      double bestAccuracy = 0;
      double bestAvgTime = double.infinity;
      DateTime? earliestJoin;

      for (final userId in tiedUserIds) {
        final participant = participants.firstWhere(
          (p) => p['userId'] == userId,
          orElse: () => {},
        );

        final accuracy = (participant['accuracy'] as num?)?.toDouble() ?? 0;
        final avgTime =
            (participant['averageResponseTime'] as num?)?.toDouble() ??
                double.infinity;
        final joinTime = participant['joinedAt'] != null
            ? (participant['joinedAt'] as Timestamp).toDate()
            : DateTime.now();

        // Rule 1: Accuracy
        if (accuracy > bestAccuracy) {
          bestAccuracy = accuracy;
          winnerId = userId;
          bestAvgTime = avgTime;
          earliestJoin = joinTime;
        } else if (accuracy == bestAccuracy) {
          // Rule 2: Response time
          if (avgTime < bestAvgTime) {
            bestAvgTime = avgTime;
            winnerId = userId;
            earliestJoin = joinTime;
          } else if (avgTime == bestAvgTime) {
            // Rule 3: Join time
            if (earliestJoin != null && joinTime.isBefore(earliestJoin)) {
              earliestJoin = joinTime;
              winnerId = userId;
            } else if (joinTime == earliestJoin) {
              // Rule 4: Alphabetical (deterministic)
              if (userId.compareTo(winnerId) < 0) {
                winnerId = userId;
              }
            }
          }
        }
      }

      // Log draw resolution
      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('metadata')
          .doc('draw_resolution')
          .set({
        'resolvedWinner': winnerId,
        'tiedPlayers': tiedUserIds,
        'resolutionReason': 'tiebreaker_rules',
        'resolvedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Draw resolved for battle $battleId: winner $winnerId');
      return winnerId;
    } catch (e) {
      Logger.error('Draw resolution failed: $e');
      return tiedUserIds.first; // Fallback
    }
  }

  /// Handle battle abort (clean exit with no rewards)
  Future<bool> abortBattle({
    required String battleId,
    required String reason,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final battleRef = _firestore.collection('battles').doc(battleId);
        final battleSnap = await transaction.get(battleRef);

        if (!battleSnap.exists) {
          throw Exception('Battle not found');
        }

        transaction.update(battleRef, {
          'status': 'aborted',
          'abortedAt': FieldValue.serverTimestamp(),
          'abortReason': reason,
        });

        // Mark rewards as claimed (prevent exploitation)
        transaction.set(
          battleRef.collection('metadata').doc('rewards_claimed'),
          {
            'claimed': true,
            'claimedAt': FieldValue.serverTimestamp(),
            'claimedBy': 'system_abort',
          },
        );
      });

      Logger.info('Battle $battleId aborted: $reason');
      return true;
    } catch (e) {
      Logger.error('Failed to abort battle: $e');
      return false;
    }
  }

  /// Detect and recover from desync
  Future<bool> recoverFromDesync(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      final data = battleDoc.data();

      if (data == null) return false;

      // Check for common desync indicators
      final status = data['status'] as String?;
      final updatedAt = data['updatedAt'] as Timestamp?;

      // Battle stuck in active state for > 30 minutes
      if (status == 'active' && updatedAt != null) {
        final lastUpdate = updatedAt.toDate();
        final elapsed = DateTime.now().difference(lastUpdate);

        if (elapsed.inMinutes > 30) {
          Logger.warning(
              'Battle $battleId stuck for ${elapsed.inMinutes} minutes, auto-completing');

          // Force complete with current state
          await _firestore.collection('battles').doc(battleId).update({
            'status': 'completed',
            'completedAt': FieldValue.serverTimestamp(),
            'autoCompleted': true,
            'autoCompleteReason': 'desync_timeout',
          });

          return true;
        }
      }

      return false;
    } catch (e) {
      Logger.error('Desync recovery failed: $e');
      return false;
    }
  }
}

class StateValidationResult {
  final bool isValid;
  final List<String> errors;
  final Map<String, dynamic> sanitizedData;

  StateValidationResult({
    required this.isValid,
    required this.errors,
    required this.sanitizedData,
  });
}

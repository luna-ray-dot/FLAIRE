import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Production-grade server-time cooldown validation service
///
/// Features:
/// - Server timestamp authority (no client trust)
/// - nextAvailable calculation on server
/// - Time drift protection via server-side checks
/// - Cooldown types: ability, special, ultimate, item
///
/// Risk mitigation:
/// - Client time manipulation → All checks use server timestamp
/// - Time drift → Server time is source of truth
/// - Early moves → Validated against server-stored nextAvailable
/// - Desync → Client gets estimated cooldown, server enforces
class BattleCooldownService {
  factory BattleCooldownService() => _instance;
  BattleCooldownService._internal();
  static final BattleCooldownService _instance =
      BattleCooldownService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Use ability with server-side cooldown validation
  /// Returns CooldownResult with success/remaining time
  Future<CooldownResult> useAbility({
    required String battleId,
    required String userId,
    required String abilityId,
    required int cooldownSeconds,
  }) async {
    try {
      final result = await _firestore.runTransaction<CooldownResult>(
        (transaction) async {
          // Get server timestamp (source of truth)
          final serverTime = await _getServerTimestamp();

          // Get user's cooldowns in this battle
          final cooldownRef = _firestore
              .collection('battles')
              .doc(battleId)
              .collection('cooldowns')
              .doc(userId);

          final cooldownSnap = await transaction.get(cooldownRef);
          final cooldowns = cooldownSnap.exists
              ? Map<String, dynamic>.from(cooldownSnap.data()!)
              : <String, dynamic>{};

          // Check if ability is on cooldown
          final abilityData = cooldowns[abilityId] as Map<String, dynamic>?;

          if (abilityData != null) {
            final nextAvailable =
                (abilityData['nextAvailable'] as Timestamp).toDate();

            if (serverTime.isBefore(nextAvailable)) {
              // Still on cooldown
              final remainingSeconds =
                  nextAvailable.difference(serverTime).inSeconds;

              Logger.info(
                  'Ability $abilityId still on cooldown: ${remainingSeconds}s remaining');
              return CooldownResult(
                success: false,
                onCooldown: true,
                remainingSeconds: remainingSeconds,
                message: 'Ability on cooldown for ${remainingSeconds}s',
              );
            }
          }

          // Ability available, use it and set cooldown
          final nextAvailable =
              serverTime.add(Duration(seconds: cooldownSeconds));

          cooldowns[abilityId] = {
            'usedAt': Timestamp.fromDate(serverTime),
            'nextAvailable': Timestamp.fromDate(nextAvailable),
            'cooldownSeconds': cooldownSeconds,
          };

          transaction.set(
            cooldownRef,
            cooldowns,
            SetOptions(merge: true),
          );

          Logger.info('Ability $abilityId used, cooldown until $nextAvailable');
          return CooldownResult(
            success: true,
            onCooldown: false,
            remainingSeconds: 0,
            message: 'Ability used successfully',
          );
        },
        timeout: const Duration(seconds: 5),
      );

      return result;
    } catch (e) {
      Logger.error('Failed to use ability: $e');
      return CooldownResult(
        success: false,
        onCooldown: false,
        remainingSeconds: 0,
        message: 'Error: $e',
      );
    }
  }

  /// Get remaining cooldown time (client estimate)
  /// Note: Client-side only for UI display, server enforces actual cooldown
  Future<int> getRemainingCooldown({
    required String battleId,
    required String userId,
    required String abilityId,
  }) async {
    try {
      final cooldownDoc = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('cooldowns')
          .doc(userId)
          .get();

      if (!cooldownDoc.exists) return 0;

      final cooldowns = cooldownDoc.data()!;
      final abilityData = cooldowns[abilityId] as Map<String, dynamic>?;

      if (abilityData == null) return 0;

      final nextAvailable =
          (abilityData['nextAvailable'] as Timestamp).toDate();
      final now = DateTime.now();

      if (now.isAfter(nextAvailable)) {
        return 0; // Cooldown expired
      }

      return nextAvailable.difference(now).inSeconds;
    } catch (e) {
      Logger.error('Failed to get remaining cooldown: $e');
      return 0;
    }
  }

  /// Get all cooldowns for user in battle (for UI display)
  Future<Map<String, int>> getAllCooldowns({
    required String battleId,
    required String userId,
  }) async {
    try {
      final cooldownDoc = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('cooldowns')
          .doc(userId)
          .get();

      if (!cooldownDoc.exists) return {};

      final cooldowns = cooldownDoc.data()!;
      final result = <String, int>{};
      final now = DateTime.now();

      for (final entry in cooldowns.entries) {
        final abilityId = entry.key;
        final abilityData = entry.value as Map<String, dynamic>;
        final nextAvailable =
            (abilityData['nextAvailable'] as Timestamp).toDate();

        if (now.isBefore(nextAvailable)) {
          result[abilityId] = nextAvailable.difference(now).inSeconds;
        }
      }

      return result;
    } catch (e) {
      Logger.error('Failed to get all cooldowns: $e');
      return {};
    }
  }

  /// Reset all cooldowns (admin or battle end)
  Future<bool> resetAllCooldowns({
    required String battleId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('cooldowns')
          .doc(userId)
          .delete();

      Logger.info('Reset all cooldowns for $userId in $battleId');
      return true;
    } catch (e) {
      Logger.error('Failed to reset cooldowns: $e');
      return false;
    }
  }

  /// Reduce cooldown (for abilities/items that reduce cooldowns)
  Future<bool> reduceCooldown({
    required String battleId,
    required String userId,
    required String abilityId,
    required int reductionSeconds,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final cooldownRef = _firestore
            .collection('battles')
            .doc(battleId)
            .collection('cooldowns')
            .doc(userId);

        final cooldownSnap = await transaction.get(cooldownRef);

        if (!cooldownSnap.exists) return;

        final cooldowns = Map<String, dynamic>.from(cooldownSnap.data()!);
        final abilityData = cooldowns[abilityId] as Map<String, dynamic>?;

        if (abilityData == null) return;

        final nextAvailable =
            (abilityData['nextAvailable'] as Timestamp).toDate();
        final reducedTime =
            nextAvailable.subtract(Duration(seconds: reductionSeconds));
        final serverTime = await _getServerTimestamp();

        // Don't reduce below current time
        final finalTime =
            reducedTime.isBefore(serverTime) ? serverTime : reducedTime;

        cooldowns[abilityId] = {
          ...abilityData,
          'nextAvailable': Timestamp.fromDate(finalTime),
        };

        transaction.update(cooldownRef, cooldowns);

        Logger.info('Reduced cooldown for $abilityId by ${reductionSeconds}s');
      });

      return true;
    } catch (e) {
      Logger.error('Failed to reduce cooldown: $e');
      return false;
    }
  }

  // PRIVATE HELPERS

  /// Get server timestamp (source of truth)
  Future<DateTime> _getServerTimestamp() async {
    // Use Firestore server timestamp
    final tempDoc = await _firestore.collection('_temp').add({
      'timestamp': FieldValue.serverTimestamp(),
    });

    final snap = await tempDoc.get();
    await tempDoc.delete();

    return (snap.data()!['timestamp'] as Timestamp).toDate();
  }
}

/// Cooldown operation result
class CooldownResult {
  final bool success;
  final bool onCooldown;
  final int remainingSeconds;
  final String message;

  CooldownResult({
    required this.success,
    required this.onCooldown,
    required this.remainingSeconds,
    required this.message,
  });
}

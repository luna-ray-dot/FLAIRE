import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/enhanced_battle.dart';
import '../../utils/logger.dart';

/// Production-grade atomic battle completion service with idempotency protection
///
/// Features:
/// - Atomic transactions for battle result + rewards + XP + achievements
/// - Idempotency keys per battleId to prevent double rewards
/// - Audit trail in xp_history for all XP grants
/// - Claimed flag verification before rewarding
/// - Rollback on failure with error logging
///
/// Risk mitigation:
/// - Partial writes → Firestore transaction ensures all-or-nothing
/// - Reward duplication → Claimed flag checked in transaction
/// - Race conditions → Transaction retries handle concurrent updates
/// - Audit gaps → Every XP grant logged with timestamp + reason
class BattleTransactionService {
  factory BattleTransactionService() => _instance;
  BattleTransactionService._internal();
  static final BattleTransactionService _instance =
      BattleTransactionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Atomically complete battle with rewards
  /// Returns true on success, false if already completed (idempotent)
  Future<BattleCompletionResult> completeBattleAtomic({
    required String battleId,
    required BattleResult results,
    required Map<String, int> userXP, // userId -> xp amount
    required Map<String, int> userCoins, // userId -> coin amount
    required Map<String, List<String>>
        userAchievements, // userId -> [achievementIds]
  }) async {
    try {
      Logger.info('Starting atomic battle completion: $battleId');

      // Run entire operation in a transaction
      final result = await _firestore.runTransaction<BattleCompletionResult>(
        (transaction) async {
          // 1. Lock battle document
          final battleRef = _firestore.collection('battles').doc(battleId);
          final battleSnap = await transaction.get(battleRef);

          if (!battleSnap.exists) {
            throw Exception('Battle not found: $battleId');
          }

          final battleData = battleSnap.data()!;
          final currentStatus = battleData['status'] as String?;

          // 2. Idempotency check: Already completed?
          if (currentStatus == 'completed') {
            Logger.warning('Battle $battleId already completed (idempotent)');
            return BattleCompletionResult(
              success: true,
              alreadyCompleted: true,
              message: 'Battle already completed',
            );
          }

          // 3. Check claimed flag (idempotency key)
          final rewardsClaimedRef =
              battleRef.collection('metadata').doc('rewards_claimed');
          final claimedSnap = await transaction.get(rewardsClaimedRef);

          if (claimedSnap.exists && claimedSnap.data()?['claimed'] == true) {
            Logger.warning('Rewards already claimed for battle $battleId');
            return BattleCompletionResult(
              success: false,
              alreadyCompleted: true,
              message: 'Rewards already claimed',
            );
          }

          // 4. Update battle status to completed
          transaction.update(battleRef, {
            'status': 'completed',
            'completedAt': FieldValue.serverTimestamp(),
            'results': results.toMap(),
            'version': FieldValue.increment(
                1), // Version for concurrent update detection
          });

          // 5. Mark rewards as claimed (idempotency key)
          transaction.set(rewardsClaimedRef, {
            'claimed': true,
            'claimedAt': FieldValue.serverTimestamp(),
            'claimedBy': 'system',
          });

          // 6. Award XP to all participants atomically
          final now = Timestamp.now();
          for (final entry in userXP.entries) {
            final userId = entry.key;
            final xp = entry.value;

            // Update user totalXP
            final userRef = _firestore.collection('users').doc(userId);
            transaction.update(userRef, {
              'totalXP': FieldValue.increment(xp),
              'battlesCompleted': FieldValue.increment(1),
              'lastBattleAt': FieldValue.serverTimestamp(),
            });

            // Log XP transaction for audit trail
            final xpLogRef = userRef.collection('xp_history').doc();
            transaction.set(xpLogRef, {
              'xp': xp,
              'source': 'battle_completion',
              'battleId': battleId,
              'timestamp': now,
              'reason':
                  'Battle ${results.participants.firstWhere((p) => p.userId == userId).isWinner ? "Victory" : "Participation"}',
            });
          }

          // 7. Award coins to all participants atomically
          for (final entry in userCoins.entries) {
            final userId = entry.key;
            final coins = entry.value;

            final userRef = _firestore.collection('users').doc(userId);
            transaction.update(userRef, {
              'coins': FieldValue.increment(coins),
            });

            // Log coin transaction
            final coinLogRef = userRef.collection('coin_history').doc();
            transaction.set(coinLogRef, {
              'coins': coins,
              'source': 'battle_completion',
              'battleId': battleId,
              'timestamp': now,
            });
          }

          // 8. Award achievements atomically
          for (final entry in userAchievements.entries) {
            final userId = entry.key;
            final achievementIds = entry.value;

            if (achievementIds.isEmpty) continue;

            final userRef = _firestore.collection('users').doc(userId);

            for (final achievementId in achievementIds) {
              // Check if achievement already unlocked (prevent re-unlock)
              final achievementRef =
                  userRef.collection('achievements').doc(achievementId);
              final achievementSnap = await transaction.get(achievementRef);

              if (!achievementSnap.exists) {
                // Unlock achievement
                transaction.set(achievementRef, {
                  'achievementId': achievementId,
                  'unlockedAt': now,
                  'source': 'battle_completion',
                  'battleId': battleId,
                });

                Logger.info('Unlocked achievement $achievementId for $userId');
              } else {
                Logger.info(
                    'Achievement $achievementId already unlocked for $userId');
              }
            }
          }

          Logger.info('✅ Atomic battle completion successful for $battleId');
          return BattleCompletionResult(
            success: true,
            alreadyCompleted: false,
            message: 'Battle completed successfully',
          );
        },
        timeout: const Duration(seconds: 10),
      );

      return result;
    } catch (e, stackTrace) {
      Logger.error('Atomic battle completion failed: $e');
      Logger.error('Stack trace: $stackTrace');

      return BattleCompletionResult(
        success: false,
        alreadyCompleted: false,
        message: 'Failed to complete battle: $e',
      );
    }
  }

  /// Check if battle rewards have already been claimed (idempotency check)
  Future<bool> areBattleRewardsClaimed(String battleId) async {
    try {
      final rewardsClaimedDoc = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('metadata')
          .doc('rewards_claimed')
          .get();

      return rewardsClaimedDoc.exists &&
          rewardsClaimedDoc.data()?['claimed'] == true;
    } catch (e) {
      Logger.error('Failed to check rewards claimed status: $e');
      return false;
    }
  }

  /// Mark battle as abandoned (no rewards, clean exit)
  Future<bool> abandonBattle(String battleId, String reason) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final battleRef = _firestore.collection('battles').doc(battleId);
        final battleSnap = await transaction.get(battleRef);

        if (!battleSnap.exists) {
          throw Exception('Battle not found');
        }

        final currentStatus = battleSnap.data()?['status'] as String?;

        // Only allow abandoning active battles
        if (currentStatus != 'active' && currentStatus != 'waiting') {
          throw Exception('Cannot abandon battle in state: $currentStatus');
        }

        transaction.update(battleRef, {
          'status': 'abandoned',
          'abandonedAt': FieldValue.serverTimestamp(),
          'abandonReason': reason,
        });
      });

      Logger.info('Battle $battleId abandoned: $reason');
      return true;
    } catch (e) {
      Logger.error('Failed to abandon battle: $e');
      return false;
    }
  }

  /// Rollback partial completion (admin only, for error recovery)
  Future<bool> rollbackBattleCompletion(String battleId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      // Admin check
      final userDoc =
          await _firestore.collection('users').doc(currentUser.uid).get();
      final isAdmin = userDoc.data()?['role'] == 'admin';

      if (!isAdmin) {
        Logger.warning('Non-admin attempted rollback: ${currentUser.uid}');
        return false;
      }

      await _firestore.runTransaction((transaction) async {
        final battleRef = _firestore.collection('battles').doc(battleId);
        final battleSnap = await transaction.get(battleRef);

        if (!battleSnap.exists) {
          throw Exception('Battle not found');
        }

        // Reset status and clear claimed flag
        transaction.update(battleRef, {
          'status': 'active',
          'completedAt': FieldValue.delete(),
          'results': FieldValue.delete(),
        });

        final rewardsClaimedRef =
            battleRef.collection('metadata').doc('rewards_claimed');
        transaction.delete(rewardsClaimedRef);
      });

      Logger.warning('ADMIN ROLLBACK: Battle $battleId by ${currentUser.uid}');
      return true;
    } catch (e) {
      Logger.error('Rollback failed: $e');
      return false;
    }
  }
}

/// Result of atomic battle completion
class BattleCompletionResult {
  final bool success;
  final bool alreadyCompleted; // Idempotency: was already completed before
  final String message;

  BattleCompletionResult({
    required this.success,
    required this.alreadyCompleted,
    required this.message,
  });
}

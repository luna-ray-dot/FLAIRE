import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../utils/logger.dart';
import 'lp_economy_service.dart';

/// Referral Service
/// 
/// Manages user referral tracking and rewards for the marketplace.
/// Features:
/// - Generate unique referral codes
/// - Track referral signups
/// - Award LP bonuses for successful referrals
/// - Tier-based referral rewards
/// - Referral leaderboards
class ReferralService {
  factory ReferralService() => _instance;
  ReferralService._internal();
  static final ReferralService _instance = ReferralService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LPEconomyService _lpService = LPEconomyService();

  CollectionReference get _referralsRef => _firestore.collection('referrals');
  CollectionReference get _usersRef => _firestore.collection('users');

  // Reward tiers
  static const int baseReferrerReward = 100; // LP for referrer
  static const int baseRefereeReward = 50; // LP for new user
  static const Map<int, int> tierBonuses = {
    5: 50, // After 5 referrals: +50 LP bonus per new referral
    10: 100, // After 10: +100 LP bonus
    25: 200, // After 25: +200 LP bonus
    50: 500, // After 50: +500 LP bonus
    100: 1000, // After 100: +1000 LP bonus
  };

  // ============================================================================
  // REFERRAL CODE MANAGEMENT
  // ============================================================================

  /// Get or create a referral code for a user
  Future<String> getReferralCode(String userId) async {
    try {
      final userDoc = await _usersRef.doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>?;

      if (userData?['referralCode'] != null) {
        return userData!['referralCode'];
      }

      // Generate new code
      final code = _generateReferralCode(userId);
      await _usersRef.doc(userId).update({'referralCode': code});
      return code;
    } catch (e) {
      Logger.error('Error getting referral code: $e');
      return _generateReferralCode(userId);
    }
  }

  /// Generate a unique referral code
  String _generateReferralCode(String userId) {
    // Use part of userId + random chars
    final prefix = userId.substring(0, min(4, userId.length)).toUpperCase();
    final random = Random.secure();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final suffix = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    return 'REF$prefix$suffix';
  }

  /// Validate a referral code
  Future<ReferralValidationResult> validateReferralCode(
    String code,
    String newUserId,
  ) async {
    try {
      // Find the referrer
      final snapshot = await _usersRef
          .where('referralCode', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return ReferralValidationResult(isValid: false, error: 'Invalid referral code');
      }

      final referrerDoc = snapshot.docs.first;
      final referrerId = referrerDoc.id;

      // Can't refer yourself
      if (referrerId == newUserId) {
        return ReferralValidationResult(isValid: false, error: 'Cannot use your own referral code');
      }

      // Check if new user already has a referrer
      final newUserDoc = await _usersRef.doc(newUserId).get();
      final newUserData = newUserDoc.data() as Map<String, dynamic>?;

      if (newUserData?['referredBy'] != null) {
        return ReferralValidationResult(
          isValid: false,
          error: 'You have already used a referral code',
        );
      }

      final referrerData = referrerDoc.data() as Map<String, dynamic>;

      return ReferralValidationResult(
        isValid: true,
        referrerId: referrerId,
        referrerName: referrerData['displayName'] ?? 'User',
      );
    } catch (e) {
      Logger.error('Error validating referral code: $e');
      return ReferralValidationResult(isValid: false, error: 'Error validating code');
    }
  }

  // ============================================================================
  // REFERRAL TRACKING
  // ============================================================================

  /// Apply a referral (call when new user signs up or makes first purchase)
  Future<ReferralResult> applyReferral({
    required String referralCode,
    required String newUserId,
    ReferralTrigger trigger = ReferralTrigger.signup,
  }) async {
    try {
      final validation = await validateReferralCode(referralCode, newUserId);
      if (!validation.isValid) {
        return ReferralResult(success: false, error: validation.error);
      }

      final referrerId = validation.referrerId!;

      // Get referrer's current referral count for tier calculation
      final referrerStats = await getReferralStats(referrerId);
      final tierBonus = _calculateTierBonus(referrerStats.totalReferrals);

      final referrerReward = baseReferrerReward + tierBonus;
      final refereeReward = baseRefereeReward;

      // Create referral record
      await _referralsRef.add({
        'referrerId': referrerId,
        'refereeId': newUserId,
        'code': referralCode.toUpperCase(),
        'trigger': trigger.name,
        'referrerReward': referrerReward,
        'refereeReward': refereeReward,
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Update new user's referredBy
      await _usersRef.doc(newUserId).update({
        'referredBy': referrerId,
        'referredByCode': referralCode.toUpperCase(),
        'referralAppliedAt': FieldValue.serverTimestamp(),
      });

      // Update referrer's referral count
      await _usersRef.doc(referrerId).update({
        'referralCount': FieldValue.increment(1),
        'lastReferralAt': FieldValue.serverTimestamp(),
      });

      // Award LP to both users
      await _lpService.awardLP(
        userId: referrerId,
        amount: referrerReward,
        type: LPTransactionType.referral,
        source: 'Referral reward: new user signup',
      );

      await _lpService.awardLP(
        userId: newUserId,
        amount: refereeReward,
        type: LPTransactionType.referral,
        source: 'Welcome bonus: referred by a friend',
      );

      Logger.info('Referral applied: $referrerId -> $newUserId');

      return ReferralResult(
        success: true,
        referrerReward: referrerReward,
        refereeReward: refereeReward,
        tierBonus: tierBonus,
      );
    } catch (e) {
      Logger.error('Error applying referral: $e');
      return ReferralResult(success: false, error: 'Error processing referral');
    }
  }

  /// Calculate tier bonus based on total referrals
  int _calculateTierBonus(int totalReferrals) {
    int bonus = 0;
    for (final entry in tierBonuses.entries) {
      if (totalReferrals >= entry.key) {
        bonus = entry.value;
      }
    }
    return bonus;
  }

  // ============================================================================
  // STATISTICS
  // ============================================================================

  /// Get referral statistics for a user
  Future<ReferralStats> getReferralStats(String userId) async {
    try {
      final snapshot = await _referralsRef
          .where('referrerId', isEqualTo: userId)
          .where('status', isEqualTo: 'completed')
          .get();

      int totalEarnings = 0;
      final referees = <ReferredUser>[];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalEarnings += (data['referrerReward'] as int?) ?? 0;

        // Get referee info
        final refereeId = data['refereeId'] as String;
        final refereeDoc = await _usersRef.doc(refereeId).get();
        final refereeData = refereeDoc.data() as Map<String, dynamic>?;

        referees.add(ReferredUser(
          userId: refereeId,
          displayName: refereeData?['displayName'] ?? 'User',
          joinedAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          rewardEarned: (data['referrerReward'] as int?) ?? 0,
        ));
      }

      // Get current tier
      final currentTier = _getCurrentTier(snapshot.docs.length);

      return ReferralStats(
        totalReferrals: snapshot.docs.length,
        totalEarnings: totalEarnings,
        currentTier: currentTier,
        referees: referees,
        nextTierThreshold: _getNextTierThreshold(snapshot.docs.length),
      );
    } catch (e) {
      Logger.error('Error getting referral stats: $e');
      return ReferralStats(
        totalReferrals: 0,
        totalEarnings: 0,
        currentTier: ReferralTier.bronze,
        referees: [],
        nextTierThreshold: 5,
      );
    }
  }

  ReferralTier _getCurrentTier(int referrals) {
    if (referrals >= 100) return ReferralTier.diamond;
    if (referrals >= 50) return ReferralTier.platinum;
    if (referrals >= 25) return ReferralTier.gold;
    if (referrals >= 10) return ReferralTier.silver;
    return ReferralTier.bronze;
  }

  int _getNextTierThreshold(int currentReferrals) {
    for (final threshold in tierBonuses.keys) {
      if (currentReferrals < threshold) return threshold;
    }
    return -1; // Already at max tier
  }

  /// Get referral leaderboard
  Future<List<LeaderboardEntry>> getLeaderboard({int limit = 20}) async {
    try {
      final snapshot = await _usersRef
          .where('referralCount', isGreaterThan: 0)
          .orderBy('referralCount', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.asMap().entries.map((entry) {
        final data = entry.value.data() as Map<String, dynamic>;
        return LeaderboardEntry(
          rank: entry.key + 1,
          userId: entry.value.id,
          displayName: data['displayName'] ?? 'User',
          referralCount: data['referralCount'] ?? 0,
          tier: _getCurrentTier(data['referralCount'] ?? 0),
        );
      }).toList();
    } catch (e) {
      Logger.error('Error getting leaderboard: $e');
      return [];
    }
  }

  /// Get user's rank on leaderboard
  Future<int?> getUserRank(String userId) async {
    try {
      final userDoc = await _usersRef.doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final userReferrals = userData?['referralCount'] ?? 0;

      if (userReferrals == 0) return null;

      final higherCount = await _usersRef
          .where('referralCount', isGreaterThan: userReferrals)
          .count()
          .get();

      return (higherCount.count ?? 0) + 1;
    } catch (e) {
      Logger.error('Error getting user rank: $e');
      return null;
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// When a referral can be triggered
enum ReferralTrigger {
  signup,
  firstPurchase,
  verification,
}

/// Referral tiers
enum ReferralTier {
  bronze,
  silver,
  gold,
  platinum,
  diamond,
}

/// Validation result
class ReferralValidationResult {
  final bool isValid;
  final String? error;
  final String? referrerId;
  final String? referrerName;

  ReferralValidationResult({
    required this.isValid,
    this.error,
    this.referrerId,
    this.referrerName,
  });
}

/// Result of applying a referral
class ReferralResult {
  final bool success;
  final String? error;
  final int referrerReward;
  final int refereeReward;
  final int tierBonus;

  ReferralResult({
    required this.success,
    this.error,
    this.referrerReward = 0,
    this.refereeReward = 0,
    this.tierBonus = 0,
  });
}

/// Referral statistics
class ReferralStats {
  final int totalReferrals;
  final int totalEarnings;
  final ReferralTier currentTier;
  final List<ReferredUser> referees;
  final int nextTierThreshold;

  ReferralStats({
    required this.totalReferrals,
    required this.totalEarnings,
    required this.currentTier,
    required this.referees,
    required this.nextTierThreshold,
  });
}

/// A referred user
class ReferredUser {
  final String userId;
  final String displayName;
  final DateTime joinedAt;
  final int rewardEarned;

  ReferredUser({
    required this.userId,
    required this.displayName,
    required this.joinedAt,
    required this.rewardEarned,
  });
}

/// Leaderboard entry
class LeaderboardEntry {
  final int rank;
  final String userId;
  final String displayName;
  final int referralCount;
  final ReferralTier tier;

  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.referralCount,
    required this.tier,
  });
}


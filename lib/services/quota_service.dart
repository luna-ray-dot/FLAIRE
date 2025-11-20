import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user/user_quota.dart';
import '../utils/logger.dart';

/// Service for managing user quotas and limits
class QuotaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _quotasCollection =>
      _firestore.collection('user_quotas');

  /// Get quota for current user
  Future<UserQuota> getQuota() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final doc = await _quotasCollection.doc(userId).get();

      if (!doc.exists) {
        // Create default free quota
        final quota = UserQuota.defaultFree(userId);
        await _quotasCollection.doc(userId).set(quota.toMap());
        return quota;
      }

      final quota = UserQuota.fromMap(doc.data() as Map<String, dynamic>);

      // Check if quota needs reset
      if (DateTime.now().isAfter(quota.resetDate)) {
        return await _resetMonthlyQuota(quota);
      }

      return quota;
    } catch (e) {
      Logger.error('Error getting quota', null, e);
      rethrow;
    }
  }

  /// Check if user can generate a podcast
  Future<bool> canGeneratePodcast() async {
    try {
      final quota = await getQuota();
      return quota.canGeneratePodcast;
    } catch (e) {
      Logger.error('Error checking podcast generation quota', null, e);
      return false;
    }
  }

  /// Increment podcast usage
  Future<void> incrementPodcastUsage() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _quotasCollection.doc(userId).update({
        'monthlyPodcastsUsed': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Incremented podcast usage for user $userId');
    } catch (e) {
      Logger.error('Error incrementing podcast usage', null, e);
    }
  }

  /// Update storage usage
  Future<void> updateStorageUsage(double sizeInGB) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _quotasCollection.doc(userId).update({
        'storageGBUsed': FieldValue.increment(sizeInGB),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Updated storage usage for user $userId: +${sizeInGB}GB');
    } catch (e) {
      Logger.error('Error updating storage usage', null, e);
    }
  }

  /// Update bandwidth usage
  Future<void> updateBandwidthUsage(double sizeInGB) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _quotasCollection.doc(userId).update({
        'bandwidthGBUsed': FieldValue.increment(sizeInGB),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Updated bandwidth usage for user $userId: +${sizeInGB}GB');
    } catch (e) {
      Logger.error('Error updating bandwidth usage', null, e);
    }
  }

  /// Upgrade user plan
  Future<void> upgradePlan(PlanTier newTier) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final quota = await getQuota();
      final updatedQuota = UserQuota.create(userId, newTier).copyWith(
        monthlyPodcastsUsed: quota.monthlyPodcastsUsed,
        storageGBUsed: quota.storageGBUsed,
        bandwidthGBUsed: quota.bandwidthGBUsed,
        teamMembersCount: quota.teamMembersCount,
      );

      await _quotasCollection.doc(userId).set(updatedQuota.toMap());

      Logger.info('Upgraded user $userId to ${newTier.name}');
    } catch (e) {
      Logger.error('Error upgrading plan', null, e);
      rethrow;
    }
  }

  /// Stream quota updates
  Stream<UserQuota> watchQuota() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.error(Exception('User not authenticated'));
    }

    return _quotasCollection.doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        return UserQuota.defaultFree(userId);
      }
      return UserQuota.fromMap(doc.data() as Map<String, dynamic>);
    });
  }

  /// Get quota warning if nearing limit
  Future<String?> getQuotaWarning() async {
    try {
      final quota = await getQuota();
      return quota.warningMessage;
    } catch (e) {
      Logger.error('Error getting quota warning', null, e);
      return null;
    }
  }

  /// Check if user should see upgrade prompt
  Future<bool> shouldShowUpgradePrompt() async {
    try {
      final quota = await getQuota();
      return quota.isNearingLimit || !quota.canGeneratePodcast;
    } catch (e) {
      Logger.error('Error checking upgrade prompt', null, e);
      return false;
    }
  }

  /// Get all available tiers with features
  List<Map<String, dynamic>> getAvailableTiers() {
    return PlanTier.values.map((tier) {
      return {
        'tier': tier,
        'name': tier.displayName,
        'description': tier.description,
        'price': tier.price,
        'features': {
          'podcasts': tier.monthlyPodcastLimit == -1
              ? 'Unlimited'
              : '${tier.monthlyPodcastLimit}/month',
          'storage': '${tier.storageGBLimit}GB',
          'bandwidth': '${tier.bandwidthGBLimit}GB',
          'team': tier.teamMembersLimit == -1
              ? 'Unlimited'
              : '${tier.teamMembersLimit} member${tier.teamMembersLimit > 1 ? "s" : ""}',
          'analytics': tier.hasAnalytics,
          'api': tier.hasAPI,
          'whiteLabel': tier.hasWhiteLabel,
          'sso': tier.hasSSO,
        },
      };
    }).toList();
  }

  /// Calculate remaining time until reset
  Future<Duration> getTimeUntilReset() async {
    try {
      final quota = await getQuota();
      return quota.resetDate.difference(DateTime.now());
    } catch (e) {
      Logger.error('Error calculating time until reset', null, e);
      return Duration.zero;
    }
  }

  /// Get usage summary
  Future<Map<String, dynamic>> getUsageSummary() async {
    try {
      final quota = await getQuota();

      return {
        'tier': quota.tier.displayName,
        'podcasts': {
          'used': quota.monthlyPodcastsUsed,
          'limit': quota.monthlyPodcastsLimit,
          'remaining': quota.remainingPodcasts,
          'percentage': quota.podcastUsagePercentage,
        },
        'storage': {
          'used': quota.storageGBUsed,
          'limit': quota.storageGBLimit,
          'remaining': quota.remainingStorageGB,
          'percentage': quota.storageUsagePercentage,
        },
        'bandwidth': {
          'used': quota.bandwidthGBUsed,
          'limit': quota.bandwidthGBLimit,
          'remaining': quota.remainingBandwidthGB,
          'percentage': quota.bandwidthUsagePercentage,
        },
        'resetDate': quota.resetDate,
        'isNearingLimit': quota.isNearingLimit,
        'warning': quota.warningMessage,
      };
    } catch (e) {
      Logger.error('Error getting usage summary', null, e);
      return {};
    }
  }

  // Private helper methods

  Future<UserQuota> _resetMonthlyQuota(UserQuota quota) async {
    try {
      final now = DateTime.now();
      final nextMonth = DateTime(now.year, now.month + 1, 1);

      final resetQuota = quota.copyWith(
        monthlyPodcastsUsed: 0,
        bandwidthGBUsed: 0.0, // Reset bandwidth monthly
        resetDate: nextMonth,
        lastUpdated: now,
      );

      await _quotasCollection.doc(quota.userId).set(resetQuota.toMap());

      Logger.info('Reset monthly quota for user ${quota.userId}');
      return resetQuota;
    } catch (e) {
      Logger.error('Error resetting monthly quota', null, e);
      return quota;
    }
  }

  /// Admin: Set custom quota for user (for testing/special cases)
  Future<void> setCustomQuota({
    required String userId,
    int? monthlyPodcastsLimit,
    int? storageGBLimit,
    int? bandwidthGBLimit,
  }) async {
    try {
      final doc = await _quotasCollection.doc(userId).get();
      if (!doc.exists) {
        throw Exception('User quota not found');
      }

      final updates = <String, dynamic>{
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      if (monthlyPodcastsLimit != null) {
        updates['monthlyPodcastsLimit'] = monthlyPodcastsLimit;
      }
      if (storageGBLimit != null) {
        updates['storageGBLimit'] = storageGBLimit;
      }
      if (bandwidthGBLimit != null) {
        updates['bandwidthGBLimit'] = bandwidthGBLimit;
      }

      await _quotasCollection.doc(userId).update(updates);

      Logger.info('Set custom quota for user $userId');
    } catch (e) {
      Logger.error('Error setting custom quota', null, e);
      rethrow;
    }
  }
}

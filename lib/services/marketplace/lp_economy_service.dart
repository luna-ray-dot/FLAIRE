import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../models/marketplace/lp_wallet.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/notification_integration.dart';
import '../notifications/notification_service.dart';
import '../network_service.dart';

/// LP Economy Service
/// Manages all Learning Points (LP) transactions, wallets, and ledger
/// Includes haptic feedback, sound effects, and notifications
class LPEconomyService {
  factory LPEconomyService() => _instance;
  LPEconomyService._internal();
  static final LPEconomyService _instance = LPEconomyService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final HapticsService _haptics = HapticsService();

  // Fail-fast timeout for Firestore reads so UI doesn't spin forever on
  // DNS issues / gRPC reconnection loops.
  static const Duration _walletTimeout = Duration(seconds: 2);

  // Lightweight in-memory cache to render wallet-dependent UI instantly.
  static const Duration _walletCacheDuration = Duration(minutes: 5);
  final Map<String, ({LPWallet wallet, DateTime ts})> _walletCache = {};

  LPWallet? _getCachedWallet(String userId) {
    final entry = _walletCache[userId];
    if (entry == null) return null;
    final age = DateTime.now().difference(entry.ts);
    if (age > _walletCacheDuration) {
      _walletCache.remove(userId);
      return null;
    }
    return entry.wallet;
  }

  void _setCachedWallet(LPWallet wallet) {
    _walletCache[wallet.userId] = (wallet: wallet, ts: DateTime.now());
  }

  // LP Earning Rates (configurable)
  static const Map<String, int> earningRates = {
    'study_session_5min': 10,
    'study_session_15min': 30,
    'study_session_30min': 60,
    'study_session_60min': 150,
    'daily_login': 10,
    'first_daily_login': 50,
    'streak_7days': 100,
    'streak_30days': 500,
    'streak_100days': 2000,
    'achievement_common': 20,
    'achievement_uncommon': 50,
    'achievement_rare': 100,
    'achievement_epic': 250,
    'achievement_legendary': 500,
    'flashcard_reviewed': 2,
    'quiz_completed': 20,
    'exam_completed': 50,
    'battle_won': 30,
    'note_published': 20,
    'referral': 100,
  };

  // Platform fee for marketplace (30%)
  static const double platformFeePercentage = 0.30;
  static const double creatorSharePercentage = 0.70;

  /// Get user's LP wallet
  Future<LPWallet> getWallet(String userId) async {
    final cached = _getCachedWallet(userId);

    // If offline, never hit Firestore: show cached wallet if available, else
    // a local empty wallet (UI can still render).
    if (!NetworkService().isOnline) {
      if (cached != null) return cached;
      return LPWallet.empty(userId);
    }

    try {
      final doc = await _firestore
          .collection('lp_wallets')
          .doc(userId)
          .get()
          .timeout(_walletTimeout);

      if (!doc.exists) {
        // Create new wallet. If creation fails (permissions/network), we still
        // return an empty wallet so callers don't hang.
        final newWallet = LPWallet.empty(userId);
        try {
          await _firestore
              .collection('lp_wallets')
              .doc(userId)
              .set(newWallet.toFirestore())
              .timeout(_walletTimeout);
        } catch (e) {
          Logger.warning('Could not create LP wallet for $userId: $e');
        }
        _setCachedWallet(newWallet);
        return newWallet;
      }

      final wallet = LPWallet.fromFirestore(doc);
      _setCachedWallet(wallet);
      return wallet;
    } catch (e) {
      Logger.error('Error getting LP wallet: $e');
      // Fallback to cached wallet (preferred) or empty wallet.
      return cached ?? LPWallet.empty(userId);
    }
  }

  /// Award LP to user with transaction tracking
  Future<LPTransaction> awardLP({
    required String userId,
    required int amount,
    required LPTransactionType type,
    required String source,
    String? relatedItemId,
    Map<String, dynamic>? metadata,
    bool playSound = true,
    bool showNotification = true,
  }) async {
    try {
      Logger.info('Awarding $amount LP to $userId for $source');

      // Get current wallet
      final wallet = await getWallet(userId);

      // Create transaction
      final transaction = LPTransaction(
        id: '',
        userId: userId,
        amount: amount,
        type: type,
        source: source,
        relatedItemId: relatedItemId,
        timestamp: DateTime.now(),
        metadata: metadata ?? {},
      );

      // Save transaction and update wallet atomically
      await _firestore.runTransaction((txn) async {
        // Add transaction
        final txnRef = _firestore.collection('lp_transactions').doc();
        txn.set(txnRef, transaction.toFirestore());

        // Update wallet
        final walletRef = _firestore.collection('lp_wallets').doc(userId);
        txn.update(walletRef, {
          'balance': FieldValue.increment(amount),
          'totalEarned': FieldValue.increment(amount),
          'lifetimeBalance': FieldValue.increment(amount),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      });

      // Haptic feedback
      _haptics.success();

      // Play success sound
      if (playSound) {
        await _playSound(
            'achievement/xp_gain.mp3'); // Using existing xp_gain sound for LP collect
      }

      // Show notification
      if (showNotification) {
        await _showLPNotification(
          title: 'LP Earned! 💰',
          body: 'You earned $amount LP! Balance: ${wallet.balance + amount} LP',
          amount: amount,
          isEarning: true,
        );
      }

      Logger.info('Awarded $amount LP to $userId successfully');
      return transaction.copyWith(
          id: DateTime.now().millisecondsSinceEpoch.toString());
    } catch (e) {
      Logger.error('Error awarding LP: $e');
      rethrow;
    }
  }

  /// Spend LP (for marketplace purchases)
  Future<LPTransaction> spendLP({
    required String userId,
    required int amount,
    required LPTransactionType type,
    required String source,
    String? relatedItemId,
    String? relatedUserId,
    Map<String, dynamic>? metadata,
    bool playSound = true,
  }) async {
    try {
      Logger.info('User $userId spending $amount LP for $source');

      // Get current wallet
      final wallet = await getWallet(userId);

      // Check sufficient balance
      if (wallet.balance < amount) {
        throw Exception(
            'Insufficient LP balance. Need $amount LP, have ${wallet.balance} LP');
      }

      // Create transaction (negative amount)
      final transaction = LPTransaction(
        id: '',
        userId: userId,
        amount: -amount, // Negative for spending
        type: type,
        source: source,
        relatedItemId: relatedItemId,
        relatedUserId: relatedUserId,
        timestamp: DateTime.now(),
        metadata: metadata ?? {},
      );

      // Save transaction and update wallet atomically
      await _firestore.runTransaction((txn) async {
        // Add transaction
        final txnRef = _firestore.collection('lp_transactions').doc();
        txn.set(txnRef, transaction.toFirestore());

        // Update wallet
        final walletRef = _firestore.collection('lp_wallets').doc(userId);
        txn.update(walletRef, {
          'balance': FieldValue.increment(-amount),
          'totalSpent': FieldValue.increment(amount),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      });

      // Haptic feedback
      _haptics.lightImpact();

      // Play spend sound
      if (playSound) {
        await _playSound(
            'ui/button_confirm.mp3'); // Using existing button_confirm sound for LP spend
      }

      Logger.info('User $userId spent $amount LP successfully');
      return transaction.copyWith(
          id: DateTime.now().millisecondsSinceEpoch.toString());
    } catch (e) {
      Logger.error('Error spending LP: $e');
      rethrow;
    }
  }

  /// Get user's transaction history
  Future<List<LPTransaction>> getTransactionHistory({
    required String userId,
    int limit = 50,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _firestore
          .collection('lp_transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => LPTransaction.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting transaction history: $e');
      return [];
    }
  }

  /// Get earning statistics
  Future<Map<String, dynamic>> getEarningStats(String userId) async {
    try {
      final wallet = await getWallet(userId);
      final transactions =
          await getTransactionHistory(userId: userId, limit: 1000);

      // Calculate earnings by type
      final Map<String, int> earningsByType = {};
      int totalEarningsThisWeek = 0;
      int totalEarningsThisMonth = 0;
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));
      final monthAgo = now.subtract(const Duration(days: 30));

      for (final txn in transactions) {
        if (txn.isEarning) {
          // By type
          final typeKey = txn.type.toString().split('.').last;
          earningsByType[typeKey] = (earningsByType[typeKey] ?? 0) + txn.amount;

          // By time period
          if (txn.timestamp.isAfter(weekAgo)) {
            totalEarningsThisWeek += txn.amount;
          }
          if (txn.timestamp.isAfter(monthAgo)) {
            totalEarningsThisMonth += txn.amount;
          }
        }
      }

      return {
        'currentBalance': wallet.balance,
        'totalEarned': wallet.totalEarned,
        'totalSpent': wallet.totalSpent,
        'lifetimeBalance': wallet.lifetimeBalance,
        'earningsThisWeek': totalEarningsThisWeek,
        'earningsThisMonth': totalEarningsThisMonth,
        'earningsByType': earningsByType,
        'transactionCount': transactions.length,
        'averageEarningPerDay': wallet.totalEarned /
            (transactions.isNotEmpty
                ? now
                    .difference(transactions.last.timestamp)
                    .inDays
                    .clamp(1, 365)
                : 1),
      };
    } catch (e) {
      Logger.error('Error getting earning stats: $e');
      return {};
    }
  }

  /// Award LP for study session (auto-calculated based on duration)
  Future<LPTransaction> awardStudySessionLP({
    required String userId,
    required int durationMinutes,
    required String subject,
  }) async {
    int amount = 0;

    // Calculate LP based on duration
    if (durationMinutes >= 60) {
      amount = earningRates['study_session_60min']!;
    } else if (durationMinutes >= 30) {
      amount = earningRates['study_session_30min']!;
    } else if (durationMinutes >= 15) {
      amount = earningRates['study_session_15min']!;
    } else if (durationMinutes >= 5) {
      amount = earningRates['study_session_5min']!;
    }

    if (amount == 0) return Future.error('Session too short to earn LP');

    return await awardLP(
      userId: userId,
      amount: amount,
      type: LPTransactionType.studySession,
      source: 'Studied $subject for $durationMinutes minutes',
      metadata: {
        'durationMinutes': durationMinutes,
        'subject': subject,
      },
    );
  }

  /// Award LP for achievement
  Future<LPTransaction> awardAchievementLP({
    required String userId,
    required String achievementId,
    required String achievementName,
    required String rarity,
  }) async {
    final rarityKey = 'achievement_${rarity.toLowerCase()}';
    final amount =
        earningRates[rarityKey] ?? earningRates['achievement_common']!;

    return await awardLP(
      userId: userId,
      amount: amount,
      type: LPTransactionType.achievement,
      source: 'Unlocked: $achievementName',
      relatedItemId: achievementId,
      metadata: {
        'achievementName': achievementName,
        'rarity': rarity,
      },
    );
  }

  /// Award daily login bonus
  Future<LPTransaction> awardDailyLoginBonus(String userId,
      {bool isFirstTime = false}) async {
    final amount = isFirstTime
        ? earningRates['first_daily_login']!
        : earningRates['daily_login']!;

    final transaction = await awardLP(
      userId: userId,
      amount: amount,
      type: LPTransactionType.dailyLogin,
      source: isFirstTime ? 'Welcome Bonus! 🎉' : 'Daily Login Bonus',
    );

    // Send notification for daily reward claimed
    await NotificationIntegration.dailyRewardClaimed(
      userId: userId,
      dayNumber: 1, // Could track actual day streak
      rewardDescription: '$amount LP earned!',
    );

    return transaction;
  }

  /// Award streak bonus
  Future<LPTransaction> awardStreakBonus({
    required String userId,
    required int streakDays,
  }) async {
    int amount = 0;

    if (streakDays >= 100) {
      amount = earningRates['streak_100days']!;
    } else if (streakDays >= 30) {
      amount = earningRates['streak_30days']!;
    } else if (streakDays >= 7) {
      amount = earningRates['streak_7days']!;
    }

    if (amount == 0) return Future.error('Streak too short for bonus');

    return await awardLP(
      userId: userId,
      amount: amount,
      type: LPTransactionType.streak,
      source: '$streakDays Day Streak! 🔥',
      metadata: {'streakDays': streakDays},
    );
  }

  /// Get earnings history for creator analytics
  Future<List<LPTransaction>> getEarningsHistory(
    String userId, {
    String period = 'month',
  }) async {
    try {
      DateTime startDate;
      switch (period) {
        case 'week':
          startDate = DateTime.now().subtract(const Duration(days: 7));
          break;
        case 'month':
          startDate = DateTime.now().subtract(const Duration(days: 30));
          break;
        case 'year':
          startDate = DateTime.now().subtract(const Duration(days: 365));
          break;
        default:
          startDate = DateTime.now().subtract(const Duration(days: 30));
      }

      final query = await _firestore
          .collection('lp_transactions')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(startDate))
          .where('amount', isGreaterThan: 0) // Only earnings
          .orderBy('timestamp', descending: true)
          .orderBy('amount')
          .limit(500)
          .get();

      return query.docs.map((doc) => LPTransaction.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting earnings history: $e');
      return [];
    }
  }

  /// Play sound effect
  Future<void> _playSound(String soundFile) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/$soundFile'));
    } catch (e) {
      Logger.error('Error playing sound: $e');
    }
  }

  /// Show LP notification
  Future<void> _showLPNotification({
    required String title,
    required String body,
    required int amount,
    required bool isEarning,
  }) async {
    try {
      final notificationService = NotificationService();
      await notificationService.showLocalNotification(
        title: title,
        body: body,
        payload: 'lp_transaction',
      );
    } catch (e) {
      Logger.error('Error showing LP notification: $e');
    }
  }

  /// Dispose audio player
  void dispose() {
    _audioPlayer.dispose();
  }
}

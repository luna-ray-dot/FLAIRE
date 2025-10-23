import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'social_features_integration_service.dart';

/// Competitive leaderboard service
/// Manages global rankings, achievements, and competitive stats
class CompetitiveLeaderboardService {
  factory CompetitiveLeaderboardService() => _instance;
  CompetitiveLeaderboardService._internal();
  static final CompetitiveLeaderboardService _instance =
      CompetitiveLeaderboardService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SocialFeaturesIntegrationService _socialService =
      SocialFeaturesIntegrationService();

  // Cache for leaderboard data
  final Map<String, List<Map<String, dynamic>>> _leaderboardCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  static const cacheDuration = Duration(minutes: 5);

  /// Get global leaderboard
  Future<List<Map<String, dynamic>>> getGlobalLeaderboard({
    String period = 'all_time',
    int limit = 100,
    bool forceRefresh = false,
  }) async {
    try {
      final cacheKey = 'global_$period';

      // Check cache
      if (!forceRefresh &&
          _leaderboardCache.containsKey(cacheKey) &&
          _cacheTimestamps.containsKey(cacheKey)) {
        final cacheAge = DateTime.now().difference(_cacheTimestamps[cacheKey]!);
        if (cacheAge < cacheDuration) {
          Logger.info('Returning cached global leaderboard');
          return _leaderboardCache[cacheKey]!;
        }
      }

      Logger.info('Fetching global leaderboard for period: $period');

      // Get date range
      final dateRange = _getDateRange(period);

      // Get all users' XP
      final xpQuery = await _firestore
          .collection('xp_transactions')
          .where('timestamp', isGreaterThan: dateRange['start'])
          .where('timestamp', isLessThan: dateRange['end'])
          .get();

      // Aggregate XP by user
      final userXP = <String, int>{};
      for (final doc in xpQuery.docs) {
        final data = doc.data();
        final userId = data['userId'] as String;
        final amount = data['amount'] as int;
        userXP[userId] = (userXP[userId] ?? 0) + amount;
      }

      // Get user details and create leaderboard
      final leaderboard = <Map<String, dynamic>>[];
      for (final entry in userXP.entries) {
        final userDoc =
            await _firestore.collection('users').doc(entry.key).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data() as Map<String, dynamic>;

        // Get battle stats
        final battleStats = await _getBattleStats(entry.key, dateRange);

        leaderboard.add({
          'userId': entry.key,
          'displayName': userData['displayName'] ?? 'Anonymous',
          'photoURL': userData['photoURL'],
          'totalXP': entry.value,
          'wins': battleStats['wins'],
          'totalBattles': battleStats['totalBattles'],
          'winRate': battleStats['winRate'],
          'avgAccuracy': battleStats['avgAccuracy'],
        });
      }

      // Sort by total XP
      leaderboard
          .sort((a, b) => (b['totalXP'] as int).compareTo(a['totalXP'] as int));

      // Add ranks
      for (int i = 0; i < leaderboard.length; i++) {
        leaderboard[i]['rank'] = i + 1;
      }

      // Cache result
      final limitedLeaderboard = leaderboard.take(limit).toList();
      _leaderboardCache[cacheKey] = limitedLeaderboard;
      _cacheTimestamps[cacheKey] = DateTime.now();

      return limitedLeaderboard;
    } catch (e) {
      Logger.error('Error getting global leaderboard: $e');
      return [];
    }
  }

  /// Get friends leaderboard
  Future<List<Map<String, dynamic>>> getFriendsLeaderboard({
    required String userId,
    String period = 'all_time',
    bool forceRefresh = false,
  }) async {
    try {
      // Get friends
      final friends = await _socialService.getFriends(userId);
      final friendIds = friends.map((f) => f['userId'] as String).toList();
      friendIds.add(userId); // Include self

      if (friendIds.isEmpty) return [];

      Logger.info('Fetching friends leaderboard for user: $userId');

      // Get date range
      final dateRange = _getDateRange(period);

      // Get XP for friends
      final leaderboard = <Map<String, dynamic>>[];
      for (final friendId in friendIds) {
        final xp = await _getUserXP(friendId, dateRange);
        final battleStats = await _getBattleStats(friendId, dateRange);

        final userDoc =
            await _firestore.collection('users').doc(friendId).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data() as Map<String, dynamic>;

        leaderboard.add({
          'userId': friendId,
          'displayName': userData['displayName'] ?? 'Anonymous',
          'photoURL': userData['photoURL'],
          'totalXP': xp,
          'wins': battleStats['wins'],
          'totalBattles': battleStats['totalBattles'],
          'winRate': battleStats['winRate'],
          'isCurrentUser': friendId == userId,
        });
      }

      // Sort by XP
      leaderboard
          .sort((a, b) => (b['totalXP'] as int).compareTo(a['totalXP'] as int));

      // Add ranks
      for (int i = 0; i < leaderboard.length; i++) {
        leaderboard[i]['rank'] = i + 1;
      }

      return leaderboard;
    } catch (e) {
      Logger.error('Error getting friends leaderboard: $e');
      return [];
    }
  }

  /// Get subject-specific leaderboard
  Future<List<Map<String, dynamic>>> getSubjectLeaderboard({
    required String subject,
    String period = 'all_time',
    int limit = 50,
  }) async {
    try {
      Logger.info('Fetching subject leaderboard for: $subject');

      final dateRange = _getDateRange(period);

      // Get battles for this subject
      final battles = await _firestore
          .collection('battles')
          .where('subject', isEqualTo: subject)
          .where('status', isEqualTo: 'completed')
          .where('completedAt', isGreaterThan: dateRange['start'])
          .where('completedAt', isLessThan: dateRange['end'])
          .get();

      // Aggregate stats by user
      final userStats = <String, Map<String, dynamic>>{};

      for (final doc in battles.docs) {
        final data = doc.data();
        final results = data['results'] as Map<String, dynamic>?;
        if (results == null) continue;

        for (final entry in results.entries) {
          final userId = entry.key;
          final result = entry.value as Map<String, dynamic>;

          userStats.putIfAbsent(
              userId,
              () => {
                    'userId': userId,
                    'wins': 0,
                    'totalBattles': 0,
                    'totalAccuracy': 0.0,
                    'totalXP': 0,
                  });

          userStats[userId]!['totalBattles'] =
              (userStats[userId]!['totalBattles'] as int) + 1;

          if (result['rank'] == 1) {
            userStats[userId]!['wins'] =
                (userStats[userId]!['wins'] as int) + 1;
          }

          userStats[userId]!['totalAccuracy'] =
              (userStats[userId]!['totalAccuracy'] as double) +
                  (result['accuracy'] ?? 0.0);

          userStats[userId]!['totalXP'] =
              (userStats[userId]!['totalXP'] as int) +
                  (result['xpEarned'] ?? 0);
        }
      }

      // Create leaderboard
      final leaderboard = <Map<String, dynamic>>[];
      for (final stats in userStats.values) {
        final userId = stats['userId'];
        final userDoc = await _firestore.collection('users').doc(userId).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data() as Map<String, dynamic>;
        final totalBattles = stats['totalBattles'] as int;

        leaderboard.add({
          'userId': userId,
          'displayName': userData['displayName'] ?? 'Anonymous',
          'photoURL': userData['photoURL'],
          'subject': subject,
          'wins': stats['wins'],
          'totalBattles': totalBattles,
          'winRate':
              totalBattles > 0 ? (stats['wins'] as int) / totalBattles : 0.0,
          'avgAccuracy': totalBattles > 0
              ? (stats['totalAccuracy'] as double) / totalBattles
              : 0.0,
          'totalXP': stats['totalXP'],
        });
      }

      // Sort by win rate
      leaderboard.sort(
          (a, b) => (b['winRate'] as double).compareTo(a['winRate'] as double));

      // Add ranks
      for (int i = 0; i < leaderboard.length; i++) {
        leaderboard[i]['rank'] = i + 1;
      }

      return leaderboard.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting subject leaderboard: $e');
      return [];
    }
  }

  /// Get user's rank
  Future<Map<String, dynamic>> getUserRank({
    required String userId,
    String period = 'all_time',
  }) async {
    try {
      final leaderboard = await getGlobalLeaderboard(period: period);

      for (final entry in leaderboard) {
        if (entry['userId'] == userId) {
          return {
            'rank': entry['rank'],
            'totalXP': entry['totalXP'],
            'wins': entry['wins'],
            'totalBattles': entry['totalBattles'],
            'winRate': entry['winRate'],
            'percentile':
                _calculatePercentile(entry['rank'] as int, leaderboard.length),
          };
        }
      }

      // User not in top 100
      return {
        'rank': 0,
        'totalXP': 0,
        'wins': 0,
        'totalBattles': 0,
        'winRate': 0.0,
        'percentile': 0.0,
      };
    } catch (e) {
      Logger.error('Error getting user rank: $e');
      return {};
    }
  }

  /// Calculate percentile
  double _calculatePercentile(int rank, int totalUsers) {
    if (totalUsers == 0) return 0.0;
    return ((totalUsers - rank) / totalUsers) * 100;
  }

  /// Get date range for period
  Map<String, Timestamp> _getDateRange(String period) {
    final now = DateTime.now();
    DateTime startDate;

    switch (period) {
      case 'today':
        startDate = DateTime(now.year, now.month, now.day);
        break;
      case 'week':
        startDate = now.subtract(const Duration(days: 7));
        break;
      case 'month':
        startDate = now.subtract(const Duration(days: 30));
        break;
      case 'all_time':
      default:
        startDate = DateTime(2000); // Far past
        break;
    }

    return {
      'start': Timestamp.fromDate(startDate),
      'end': Timestamp.fromDate(now),
    };
  }

  /// Get user XP for date range
  Future<int> _getUserXP(
      String userId, Map<String, Timestamp> dateRange) async {
    try {
      final xpQuery = await _firestore
          .collection('xp_transactions')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThan: dateRange['start'])
          .where('timestamp', isLessThan: dateRange['end'])
          .get();

      int totalXP = 0;
      for (final doc in xpQuery.docs) {
        totalXP += (doc.data()['amount'] as int?) ?? 0;
      }

      return totalXP;
    } catch (e) {
      Logger.error('Error getting user XP: $e');
      return 0;
    }
  }

  /// Get battle stats for user
  Future<Map<String, dynamic>> _getBattleStats(
      String userId, Map<String, Timestamp> dateRange) async {
    try {
      final battles = await _firestore
          .collection('battles')
          .where('participants', arrayContains: userId)
          .where('status', isEqualTo: 'completed')
          .where('completedAt', isGreaterThan: dateRange['start'])
          .where('completedAt', isLessThan: dateRange['end'])
          .get();

      int wins = 0;
      double totalAccuracy = 0.0;

      for (final doc in battles.docs) {
        final data = doc.data();
        final results = data['results'] as Map<String, dynamic>?;
        if (results != null && results[userId] != null) {
          final userResult = results[userId] as Map<String, dynamic>;
          if (userResult['rank'] == 1) wins++;
          totalAccuracy += (userResult['accuracy'] ?? 0.0) as double;
        }
      }

      final totalBattles = battles.docs.length;
      final winRate = totalBattles > 0 ? wins / totalBattles : 0.0;
      final avgAccuracy = totalBattles > 0 ? totalAccuracy / totalBattles : 0.0;

      return {
        'wins': wins,
        'totalBattles': totalBattles,
        'winRate': winRate,
        'avgAccuracy': avgAccuracy,
      };
    } catch (e) {
      Logger.error('Error getting battle stats: $e');
      return {
        'wins': 0,
        'totalBattles': 0,
        'winRate': 0.0,
        'avgAccuracy': 0.0,
      };
    }
  }

  /// Get achievements
  Future<List<Map<String, dynamic>>> getUserAchievements(String userId) async {
    try {
      final achievements = await _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId)
          .orderBy('unlockedAt', descending: true)
          .get();

      return achievements.docs.map((doc) {
        final data = doc.data();
        return {
          'achievementId': doc.id,
          'achievementName': data['achievementName'],
          'description': data['description'],
          'unlockedAt': data['unlockedAt'],
          'rarity': data['rarity'] ?? 'common',
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting user achievements: $e');
      return [];
    }
  }

  /// Check and unlock achievements
  Future<List<Map<String, dynamic>>> checkAchievements(String userId) async {
    try {
      final unlockedAchievements = <Map<String, dynamic>>[];

      // Get user stats
      final dateRange = _getDateRange('all_time');
      final battleStats = await _getBattleStats(userId, dateRange);
      final totalXP = await _getUserXP(userId, dateRange);

      // Define achievements
      final achievementChecks = [
        {
          'id': 'first_win',
          'name': 'First Victory',
          'description': 'Win your first battle',
          'condition': battleStats['wins'] >= 1,
          'rarity': 'common',
        },
        {
          'id': 'ten_wins',
          'name': 'Battle Veteran',
          'description': 'Win 10 battles',
          'condition': battleStats['wins'] >= 10,
          'rarity': 'uncommon',
        },
        {
          'id': 'fifty_wins',
          'name': 'Battle Master',
          'description': 'Win 50 battles',
          'condition': battleStats['wins'] >= 50,
          'rarity': 'rare',
        },
        {
          'id': 'hundred_wins',
          'name': 'Battle Legend',
          'description': 'Win 100 battles',
          'condition': battleStats['wins'] >= 100,
          'rarity': 'epic',
        },
        {
          'id': 'high_win_rate',
          'name': 'Unstoppable',
          'description': 'Maintain 80% win rate over 20+ battles',
          'condition': battleStats['totalBattles'] >= 20 &&
              (battleStats['winRate'] as double) >= 0.8,
          'rarity': 'legendary',
        },
        {
          'id': 'xp_milestone_1000',
          'name': 'Scholar',
          'description': 'Earn 1000 XP',
          'condition': totalXP >= 1000,
          'rarity': 'common',
        },
        {
          'id': 'xp_milestone_5000',
          'name': 'Expert',
          'description': 'Earn 5000 XP',
          'condition': totalXP >= 5000,
          'rarity': 'rare',
        },
        {
          'id': 'xp_milestone_10000',
          'name': 'Master',
          'description': 'Earn 10000 XP',
          'condition': totalXP >= 10000,
          'rarity': 'epic',
        },
      ];

      // Check each achievement
      for (final achievement in achievementChecks) {
        if (achievement['condition'] == true) {
          // Check if already unlocked
          final existing = await _firestore
              .collection('user_achievements')
              .where('userId', isEqualTo: userId)
              .where('achievementId', isEqualTo: achievement['id'])
              .get();

          if (existing.docs.isEmpty) {
            // Unlock achievement
            await _firestore.collection('user_achievements').add({
              'userId': userId,
              'achievementId': achievement['id'],
              'achievementName': achievement['name'],
              'description': achievement['description'],
              'rarity': achievement['rarity'],
              'unlockedAt': FieldValue.serverTimestamp(),
            });

            unlockedAchievements.add({
              'achievementId': achievement['id'],
              'achievementName': achievement['name'],
              'description': achievement['description'],
              'rarity': achievement['rarity'],
            });

            Logger.info(
                'Achievement unlocked: ${achievement['name']} for user: $userId');
          }
        }
      }

      return unlockedAchievements;
    } catch (e) {
      Logger.error('Error checking achievements: $e');
      return [];
    }
  }

  /// Get competitive stats summary
  Future<Map<String, dynamic>> getCompetitiveStats(String userId) async {
    try {
      final dateRange = _getDateRange('all_time');
      final battleStats = await _getBattleStats(userId, dateRange);
      final totalXP = await _getUserXP(userId, dateRange);
      final rank = await getUserRank(userId: userId);
      final achievements = await getUserAchievements(userId);

      return {
        'totalXP': totalXP,
        'globalRank': rank['rank'],
        'percentile': rank['percentile'],
        'wins': battleStats['wins'],
        'totalBattles': battleStats['totalBattles'],
        'winRate': battleStats['winRate'],
        'avgAccuracy': battleStats['avgAccuracy'],
        'achievementCount': achievements.length,
        'rareAchievements': achievements
            .where((a) =>
                a['rarity'] == 'rare' ||
                a['rarity'] == 'epic' ||
                a['rarity'] == 'legendary')
            .length,
      };
    } catch (e) {
      Logger.error('Error getting competitive stats: $e');
      return {};
    }
  }

  /// Clear leaderboard cache
  void clearCache() {
    _leaderboardCache.clear();
    _cacheTimestamps.clear();
    Logger.info('Leaderboard cache cleared');
  }
}

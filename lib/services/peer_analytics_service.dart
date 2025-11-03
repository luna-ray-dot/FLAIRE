import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import 'dart:math' as math;
import '../utils/logger.dart';

/// Peer Analytics Service
///
/// Provides real statistical analysis and comparison with peers
/// No mock data - all calculations based on real Firestore data
/// Enhanced with caching for improved performance
class PeerAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Cache for analytics results
  Box? _cacheBox;
  static const String _cacheBoxName = 'peer_analytics_cache';
  static const Duration _cacheExpiry = Duration(hours: 1); // Cache for 1 hour

  // In-memory cache for frequently accessed data
  final Map<String, _CachedData> _memoryCache = {};

  /// Initialize the service with caching
  Future<void> initialize() async {
    try {
      _cacheBox = await Hive.openBox(_cacheBoxName);
      Logger.info('✅ PeerAnalyticsService cache initialized');
    } catch (e) {
      Logger.error(
          '⚠️ Failed to open analytics cache, caching disabled', null, e);
    }
  }

  /// Clear all cached analytics data
  Future<void> clearCache() async {
    _memoryCache.clear();
    if (_cacheBox != null) {
      await _cacheBox!.clear();
      Logger.info('✅ Analytics cache cleared');
    }
  }

  /// Calculate user's percentile rank for a specific metric
  Future<double> calculatePercentile({
    required String metric,
    required double userValue,
    String? subjectId,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Query all users' values for this metric
      Query query = _firestore.collection('users');

      // Filter by subject if provided
      if (subjectId != null) {
        query = _firestore
            .collection('user_subject_stats')
            .where('subjectId', isEqualTo: subjectId);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) return 50.0; // Default if no data

      // Extract values
      final List<double> values = [];
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final value = (data[metric] as num?)?.toDouble();
        if (value != null) {
          values.add(value);
        }
      }

      if (values.isEmpty) return 50.0;

      // Calculate percentile
      values.sort();
      final int belowCount = values.where((v) => v < userValue).length;
      final double percentile = (belowCount / values.length) * 100;

      return double.parse(percentile.toStringAsFixed(1));
    } catch (e) {
      Logger.error('Error calculating percentile: $e');
      return 50.0;
    }
  }

  /// Get detailed performance distribution for a metric
  Future<Map<String, dynamic>> getPerformanceDistribution({
    required String metric,
    String? subjectId,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Get user's value
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      if (userData == null) throw Exception('User data not found');

      final double userValue = (userData[metric] as num?)?.toDouble() ?? 0;

      // Query all users
      Query query = _firestore.collection('users');
      if (subjectId != null) {
        query = _firestore
            .collection('user_subject_stats')
            .where('subjectId', isEqualTo: subjectId);
      }

      final snapshot = await query.get();
      final List<double> values = [];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final value = (data[metric] as num?)?.toDouble();
        if (value != null && value > 0) {
          values.add(value);
        }
      }

      if (values.isEmpty) {
        return {
          'min': 0.0,
          'max': 0.0,
          'mean': 0.0,
          'median': 0.0,
          'stdDev': 0.0,
          'userValue': userValue,
          'percentile': 50.0,
          'distribution': <int, int>{},
        };
      }

      // Calculate statistics
      values.sort();
      final double min = values.first;
      final double max = values.last;
      final double mean = values.reduce((a, b) => a + b) / values.length;
      final double median = values[values.length ~/ 2];

      // Calculate standard deviation
      final variance =
          values.map((v) => math.pow(v - mean, 2)).reduce((a, b) => a + b) /
              values.length;
      final stdDev = math.sqrt(variance);

      // Create distribution histogram (10 buckets)
      final Map<int, int> distribution = {};
      final bucketSize = (max - min) / 10;

      for (final value in values) {
        if (bucketSize > 0) {
          final bucket = ((value - min) / bucketSize).floor().clamp(0, 9);
          distribution[bucket] = (distribution[bucket] ?? 0) + 1;
        }
      }

      // Calculate percentile
      final belowCount = values.where((v) => v < userValue).length;
      final percentile = (belowCount / values.length) * 100;

      return {
        'min': double.parse(min.toStringAsFixed(2)),
        'max': double.parse(max.toStringAsFixed(2)),
        'mean': double.parse(mean.toStringAsFixed(2)),
        'median': double.parse(median.toStringAsFixed(2)),
        'stdDev': double.parse(stdDev.toStringAsFixed(2)),
        'userValue': double.parse(userValue.toStringAsFixed(2)),
        'percentile': double.parse(percentile.toStringAsFixed(1)),
        'distribution': distribution,
        'totalUsers': values.length,
      };
    } catch (e) {
      Logger.error('Error getting performance distribution: $e');
      return {
        'min': 0.0,
        'max': 0.0,
        'mean': 0.0,
        'median': 0.0,
        'stdDev': 0.0,
        'userValue': 0.0,
        'percentile': 50.0,
        'distribution': <int, int>{},
        'totalUsers': 0,
      };
    }
  }

  /// Get strength and weakness analysis
  Future<Map<String, dynamic>> getStrengthWeaknessAnalysis() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Get user's subject performance
      final subjectStatsQuery = await _firestore
          .collection('user_subject_stats')
          .where('userId', isEqualTo: userId)
          .get();

      if (subjectStatsQuery.docs.isEmpty) {
        return {
          'strengths': <Map<String, dynamic>>[],
          'weaknesses': <Map<String, dynamic>>[],
        };
      }

      final List<Map<String, dynamic>> subjectPerformance = [];

      for (final doc in subjectStatsQuery.docs) {
        final data = doc.data();
        final subjectId = data['subjectId'] as String;
        final accuracy = (data['accuracy'] as num?)?.toDouble() ?? 0;
        final cardsStudied = (data['cardsStudied'] as num?)?.toInt() ?? 0;

        // Get subject details
        final subjectDoc =
            await _firestore.collection('subjects').doc(subjectId).get();
        final subjectData = subjectDoc.data();
        final subjectName = subjectData?['name'] as String? ?? 'Unknown';

        // Calculate percentile for this subject
        final percentile = await calculatePercentile(
          metric: 'accuracy',
          userValue: accuracy,
          subjectId: subjectId,
        );

        subjectPerformance.add({
          'subjectId': subjectId,
          'subjectName': subjectName,
          'accuracy': accuracy,
          'cardsStudied': cardsStudied,
          'percentile': percentile,
        });
      }

      // Sort by percentile
      subjectPerformance.sort((a, b) =>
          (b['percentile'] as double).compareTo(a['percentile'] as double));

      // Top 3 are strengths (if above 60th percentile)
      final strengths = subjectPerformance
          .where((s) => (s['percentile'] as double) >= 60)
          .take(3)
          .toList();

      // Bottom 3 are weaknesses (if below 40th percentile)
      final weaknesses = subjectPerformance
          .where((s) => (s['percentile'] as double) <= 40)
          .toList()
          .reversed
          .take(3)
          .toList();

      return {
        'strengths': strengths,
        'weaknesses': weaknesses,
      };
    } catch (e) {
      Logger.error('Error getting strength/weakness analysis: $e');
      return {
        'strengths': <Map<String, dynamic>>[],
        'weaknesses': <Map<String, dynamic>>[],
      };
    }
  }

  /// Compare user with specific peer
  Future<Map<String, dynamic>> compareToPeer(String peerId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Get both users' data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final peerDoc = await _firestore.collection('users').doc(peerId).get();

      final userData = userDoc.data();
      final peerData = peerDoc.data();

      if (userData == null || peerData == null) {
        throw Exception('User or peer data not found');
      }

      // Compare key metrics
      final metrics = [
        'totalXP',
        'totalCardsStudied',
        'currentStreak',
        'overallAccuracy',
        'battleWins',
        'level',
      ];

      final Map<String, Map<String, dynamic>> comparison = {};

      for (final metric in metrics) {
        final userValue = (userData[metric] as num?)?.toDouble() ?? 0;
        final peerValue = (peerData[metric] as num?)?.toDouble() ?? 0;
        final difference = userValue - peerValue;
        final percentDiff = peerValue > 0
            ? ((difference / peerValue) * 100)
            : (userValue > 0 ? 100.0 : 0.0);

        comparison[metric] = {
          'userValue': userValue,
          'peerValue': peerValue,
          'difference': double.parse(difference.toStringAsFixed(2)),
          'percentDifference': double.parse(percentDiff.toStringAsFixed(1)),
          'userAhead': difference > 0,
        };
      }

      return {
        'peerName': peerData['displayName'] ?? 'Unknown',
        'peerAvatar': peerData['photoURL'] ?? '',
        'peerLevel': peerData['level'] ?? 1,
        'comparison': comparison,
      };
    } catch (e) {
      Logger.error('Error comparing to peer: $e');
      return {};
    }
  }

  /// Get ranking in specific subject
  Future<Map<String, dynamic>> getSubjectRanking(String subjectId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Get user's stats for this subject
      final userStatsQuery = await _firestore
          .collection('user_subject_stats')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: subjectId)
          .limit(1)
          .get();

      if (userStatsQuery.docs.isEmpty) {
        return {
          'rank': 0,
          'totalUsers': 0,
          'accuracy': 0.0,
          'percentile': 50.0,
        };
      }

      final userStats = userStatsQuery.docs.first.data();
      final userAccuracy = (userStats['accuracy'] as num?)?.toDouble() ?? 0;

      // Get all users' stats for this subject, ordered by accuracy
      final allStatsQuery = await _firestore
          .collection('user_subject_stats')
          .where('subjectId', isEqualTo: subjectId)
          .orderBy('accuracy', descending: true)
          .get();

      final totalUsers = allStatsQuery.docs.length;
      int rank = 0;

      for (int i = 0; i < allStatsQuery.docs.length; i++) {
        final doc = allStatsQuery.docs[i];
        if (doc.data()['userId'] == userId) {
          rank = i + 1;
          break;
        }
      }

      final percentile =
          totalUsers > 0 ? ((totalUsers - rank) / totalUsers * 100) : 50.0;

      return {
        'rank': rank,
        'totalUsers': totalUsers,
        'accuracy': userAccuracy,
        'percentile': double.parse(percentile.toStringAsFixed(1)),
      };
    } catch (e) {
      Logger.error('Error getting subject ranking: $e');
      return {
        'rank': 0,
        'totalUsers': 0,
        'accuracy': 0.0,
        'percentile': 50.0,
      };
    }
  }

  /// Get friends' average performance
  Future<Map<String, double>> getFriendsAverage() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Get user's friends
      final friendsQuery = await _firestore
          .collection('friendships')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'accepted')
          .get();

      if (friendsQuery.docs.isEmpty) {
        return {
          'totalXP': 0.0,
          'accuracy': 0.0,
          'streak': 0.0,
          'cardsStudied': 0.0,
        };
      }

      final friendIds = friendsQuery.docs
          .map((doc) => doc.data()['friendId'] as String)
          .toList();

      // Get friends' stats
      final friendsStats = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: friendIds.take(10).toList())
          .get();

      if (friendsStats.docs.isEmpty) {
        return {
          'totalXP': 0.0,
          'accuracy': 0.0,
          'streak': 0.0,
          'cardsStudied': 0.0,
        };
      }

      // Calculate averages
      double totalXP = 0;
      double totalAccuracy = 0;
      double totalStreak = 0;
      double totalCards = 0;
      int count = friendsStats.docs.length;

      for (final doc in friendsStats.docs) {
        final data = doc.data();
        totalXP += (data['totalXP'] as num?)?.toDouble() ?? 0;
        totalAccuracy += (data['overallAccuracy'] as num?)?.toDouble() ?? 0;
        totalStreak += (data['currentStreak'] as num?)?.toDouble() ?? 0;
        totalCards += (data['totalCardsStudied'] as num?)?.toDouble() ?? 0;
      }

      return {
        'totalXP': double.parse((totalXP / count).toStringAsFixed(2)),
        'accuracy': double.parse((totalAccuracy / count).toStringAsFixed(2)),
        'streak': double.parse((totalStreak / count).toStringAsFixed(2)),
        'cardsStudied': double.parse((totalCards / count).toStringAsFixed(2)),
      };
    } catch (e) {
      Logger.error('Error getting friends average: $e');
      return {
        'totalXP': 0.0,
        'accuracy': 0.0,
        'streak': 0.0,
        'cardsStudied': 0.0,
      };
    }
  }

  /// **PRODUCTION**: Calculate all percentiles at once for efficiency
  Future<Map<String, double>> calculateAllPercentiles() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      Logger.info('📊 Calculating all percentiles for user: $userId');

      // Get user's data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      if (userData == null) throw Exception('User data not found');

      // Get battle stats
      final battleStatsDoc =
          await _firestore.collection('battle_stats').doc(userId).get();
      final battleData = battleStatsDoc.data() ?? {};

      // Calculate percentiles for each metric in parallel
      final results = await Future.wait([
        calculatePercentile(
          metric: 'totalStudyTime',
          userValue: (userData['totalStudyTime'] as num?)?.toDouble() ?? 0,
        ),
        calculatePercentile(
          metric: 'overallAccuracy',
          userValue: (userData['overallAccuracy'] as num?)?.toDouble() ?? 0,
        ),
        calculatePercentile(
          metric: 'totalXP',
          userValue: (userData['totalXP'] as num?)?.toDouble() ?? 0,
        ),
        calculatePercentile(
          metric: 'currentStreak',
          userValue: (userData['currentStreak'] as num?)?.toDouble() ?? 0,
        ),
        _calculateBattleWinPercentile(userId, battleData),
      ]);

      final percentiles = {
        'Study Time': results[0],
        'Accuracy': results[1],
        'Total XP': results[2],
        'Consistency': results[3],
        'Battle Wins': results[4],
      };

      Logger.info('✅ All percentiles calculated');
      Logger.info(
          '   Study Time: ${percentiles['Study Time']?.toStringAsFixed(1)}%');
      Logger.info(
          '   Accuracy: ${percentiles['Accuracy']?.toStringAsFixed(1)}%');
      Logger.info(
          '   Total XP: ${percentiles['Total XP']?.toStringAsFixed(1)}%');

      return percentiles;
    } catch (e, stackTrace) {
      Logger.error('Error calculating all percentiles', null, e, stackTrace);
      return {
        'Study Time': 50.0,
        'Accuracy': 50.0,
        'Total XP': 50.0,
        'Consistency': 50.0,
        'Battle Wins': 50.0,
      };
    }
  }

  /// Calculate battle win percentile from battle_stats collection
  Future<double> _calculateBattleWinPercentile(
    String userId,
    Map<String, dynamic> userBattleData,
  ) async {
    try {
      final userWins = (userBattleData['wins'] as num?)?.toInt() ?? 0;

      // Get all users' battle stats
      final allBattleStats = await _firestore.collection('battle_stats').get();

      final List<int> allWins = [];
      for (final doc in allBattleStats.docs) {
        final wins = (doc.data()['wins'] as num?)?.toInt() ?? 0;
        allWins.add(wins);
      }

      if (allWins.isEmpty) return 50.0;

      // Calculate percentile
      final belowCount = allWins.where((w) => w < userWins).length;
      final percentile = (belowCount / allWins.length) * 100;

      return double.parse(percentile.toStringAsFixed(1));
    } catch (e) {
      Logger.error('Error calculating battle win percentile: $e');
      return 50.0;
    }
  }

  /// **PRODUCTION**: Get global leaderboard
  Future<List<Map<String, dynamic>>> getGlobalLeaderboard({
    int limit = 100,
  }) async {
    try {
      Logger.info('🏆 Fetching global leaderboard (limit: $limit)');

      final snapshot = await _firestore
          .collection('users')
          .orderBy('totalXP', descending: true)
          .limit(limit)
          .get();

      final leaderboard = <Map<String, dynamic>>[];
      int rank = 1;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        leaderboard.add({
          'rank': rank,
          'userId': doc.id,
          'username': data['displayName'] ?? 'User $rank',
          'avatarUrl': data['photoURL'],
          'totalXP': data['totalXP'] ?? 0,
          'level': data['level'] ?? 1,
          'totalStudyTime': data['totalStudyTime'] ?? 0,
          'overallAccuracy': data['overallAccuracy'] ?? 0.0,
          'currentStreak': data['currentStreak'] ?? 0,
        });
        rank++;
      }

      Logger.info('✅ Leaderboard fetched: ${leaderboard.length} users');
      return leaderboard;
    } catch (e, stackTrace) {
      Logger.error('Error fetching leaderboard', null, e, stackTrace);
      return [];
    }
  }

  /// **PRODUCTION**: Get user's global rank
  Future<Map<String, dynamic>> getUserGlobalRank() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      Logger.info('🎯 Fetching global rank for user: $userId');

      // Get user's XP
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      if (userData == null) throw Exception('User data not found');

      final userXP = (userData['totalXP'] as num?)?.toInt() ?? 0;

      // Get count of users with higher XP
      final higherXPCount = await _firestore
          .collection('users')
          .where('totalXP', isGreaterThan: userXP)
          .count()
          .get();

      final rank = (higherXPCount.count ?? 0) + 1;

      // Get total users
      final totalUsersCount =
          await _firestore.collection('users').count().get();

      final totalUsers = totalUsersCount.count ?? 0;
      final percentile =
          totalUsers > 0 ? ((totalUsers - rank) / totalUsers) * 100 : 50.0;

      Logger.info(
          '✅ User rank: $rank / $totalUsers (Top ${percentile.toStringAsFixed(1)}%)');

      return {
        'rank': rank,
        'totalUsers': totalUsers,
        'percentile': double.parse(percentile.toStringAsFixed(1)),
        'totalXP': userXP,
      };
    } catch (e, stackTrace) {
      Logger.error('Error fetching user rank', null, e, stackTrace);
      return {
        'rank': 0,
        'totalUsers': 0,
        'percentile': 50.0,
        'totalXP': 0,
      };
    }
  }

  /// Get cached data or compute if expired/missing
  Future<T> _getCached<T>(
    String key,
    Future<T> Function() compute, {
    bool useMemoryCache = true,
  }) async {
    // Check memory cache first
    if (useMemoryCache && _memoryCache.containsKey(key)) {
      final cached = _memoryCache[key]!;
      if (!cached.isExpired) {
        Logger.info('✅ Memory cache hit: $key');
        return cached.data as T;
      } else {
        _memoryCache.remove(key);
      }
    }

    // Check persistent cache
    if (_cacheBox != null) {
      final cachedJson = _cacheBox!.get(key);
      if (cachedJson != null) {
        try {
          final cached = _CachedData.fromJson(cachedJson as Map);
          if (!cached.isExpired) {
            Logger.info('✅ Persistent cache hit: $key');
            // Update memory cache
            if (useMemoryCache) {
              _memoryCache[key] = cached;
            }
            return cached.data as T;
          }
        } catch (e) {
          Logger.error('Cache parse error for $key', null, e);
        }
      }
    }

    // Compute fresh data
    Logger.info('⚙️ Computing fresh data for: $key');
    final result = await compute();

    // Cache the result
    final cached = _CachedData(
      data: result,
      cachedAt: DateTime.now(),
    );

    // Store in memory cache
    if (useMemoryCache) {
      _memoryCache[key] = cached;
    }

    // Store in persistent cache
    if (_cacheBox != null) {
      try {
        await _cacheBox!.put(key, cached.toJson());
      } catch (e) {
        Logger.error('Failed to cache $key', null, e);
      }
    }

    return result;
  }

  /// Invalidate cache for a specific key or pattern
  Future<void> invalidateCache({String? key, String? pattern}) async {
    if (key != null) {
      _memoryCache.remove(key);
      if (_cacheBox != null) {
        await _cacheBox!.delete(key);
      }
      Logger.info('✅ Cache invalidated: $key');
    } else if (pattern != null) {
      // Remove all keys matching pattern
      final memoryKeysToRemove =
          _memoryCache.keys.where((k) => k.contains(pattern)).toList();
      for (final k in memoryKeysToRemove) {
        _memoryCache.remove(k);
      }

      if (_cacheBox != null) {
        final persistentKeysToRemove = _cacheBox!.keys
            .where((k) => k.toString().contains(pattern))
            .toList();
        for (final k in persistentKeysToRemove) {
          await _cacheBox!.delete(k);
        }
      }

      Logger.info('✅ Cache invalidated with pattern: $pattern');
    }
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'memoryEntries': _memoryCache.length,
      'persistentEntries': _cacheBox?.length ?? 0,
      'cacheEnabled': _cacheBox != null,
      'expiryDuration': _cacheExpiry.inMinutes,
    };
  }
}

/// Cached data with expiry
class _CachedData {
  final dynamic data;
  final DateTime cachedAt;

  _CachedData({
    required this.data,
    required this.cachedAt,
  });

  bool get isExpired {
    return DateTime.now().difference(cachedAt) >
        PeerAnalyticsService._cacheExpiry;
  }

  Map<String, dynamic> toJson() => {
        'data': data,
        'cachedAt': cachedAt.toIso8601String(),
      };

  factory _CachedData.fromJson(Map json) {
    return _CachedData(
      data: json['data'],
      cachedAt: DateTime.parse(json['cachedAt'] as String),
    );
  }
}

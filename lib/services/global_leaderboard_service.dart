import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/notification_integration.dart';

/// Global leaderboard system
///
/// Features:
/// - Multiple leaderboard categories
/// - Real-time ranking
/// - Friend leaderboards
/// - Time period filtering (daily, weekly, all-time)
/// - Rank change tracking
/// - Real Firestore integration with aggregation queries

/// Leaderboard category
enum LeaderboardCategory {
  totalXP,
  weeklyXP,
  cardsStudied,
  battleWins,
  streak,
  accuracy,
}

/// Time period
enum TimePeriod {
  daily,
  weekly,
  monthly,
  allTime,
}

/// Leaderboard entry
class LeaderboardEntry {
  final String userId;
  final String username;
  final String? avatarUrl;
  final int rank;
  final int previousRank;
  final int score;
  final Map<String, dynamic> metadata;
  final bool isCurrentUser;
  final bool isFriend;
  final bool isVerifiedCreator;

  LeaderboardEntry({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.rank,
    required this.previousRank,
    required this.score,
    this.metadata = const {},
    this.isCurrentUser = false,
    this.isFriend = false,
    this.isVerifiedCreator = false,
  });

  int get rankChange => previousRank - rank;

  String get rankChangeDisplay {
    final change = rankChange;
    if (change > 0) return '+$change';
    if (change < 0) return '$change';
    return '—';
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'avatarUrl': avatarUrl,
        'rank': rank,
        'previousRank': previousRank,
        'score': score,
        'metadata': metadata,
        'isCurrentUser': isCurrentUser,
        'isFriend': isFriend,
        'isVerifiedCreator': isVerifiedCreator,
      };

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      userId: json['userId'],
      username: json['username'],
      avatarUrl: json['avatarUrl'],
      rank: json['rank'],
      previousRank: json['previousRank'] ?? json['rank'],
      score: json['score'],
      metadata: json['metadata'] ?? {},
      isCurrentUser: json['isCurrentUser'] ?? false,
      isFriend: json['isFriend'] ?? false,
      isVerifiedCreator: json['isVerifiedCreator'] ?? false,
    );
  }
}

/// Leaderboard data
class LeaderboardData {
  final LeaderboardCategory category;
  final TimePeriod period;
  final List<LeaderboardEntry> entries;
  final DateTime lastUpdated;
  final int totalEntries;

  LeaderboardData({
    required this.category,
    required this.period,
    required this.entries,
    required this.lastUpdated,
    required this.totalEntries,
  });

  LeaderboardEntry? getCurrentUserEntry() {
    try {
      return entries.firstWhere((entry) => entry.isCurrentUser);
    } catch (e) {
      return null;
    }
  }

  List<LeaderboardEntry> getTopEntries({int count = 10}) {
    return entries.take(count).toList();
  }

  List<LeaderboardEntry> getFriendEntries() {
    return entries.where((entry) => entry.isFriend).toList();
  }
}

/// Global leaderboard service
class GlobalLeaderboardService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final Map<String, LeaderboardData> _leaderboards = {};
  String? _currentUserId;
  final Set<String> _friendIds = {};

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  GlobalLeaderboardService() {
    _currentUserId = _auth.currentUser?.uid;
    _auth.authStateChanges().listen((user) {
      _currentUserId = user?.uid;
      notifyListeners();
    });
  }

  /// Set current user ID
  void setCurrentUserId(String userId) {
    _currentUserId = userId;
    notifyListeners();
  }

  /// Add friend
  void addFriend(String userId) {
    _friendIds.add(userId);
    notifyListeners();
  }

  /// Remove friend
  void removeFriend(String userId) {
    _friendIds.remove(userId);
    notifyListeners();
  }

  /// Get leaderboard key
  String _getLeaderboardKey(LeaderboardCategory category, TimePeriod period) {
    return '${category.name}_${period.name}';
  }

  /// Fetch leaderboard (REAL FIRESTORE IMPLEMENTATION)
  Future<void> fetchLeaderboard(
    LeaderboardCategory category,
    TimePeriod period, {
    bool friendsOnly = false,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Get the field name for this category
      final String fieldName = _getCategoryFieldName(category);

      // Get time range for period filtering
      final DateTime? startDate = _getStartDateForPeriod(period);

      // Build query
      Query query = _firestore.collection('users');

      // Filter by time period if needed
      if (startDate != null && category != LeaderboardCategory.totalXP) {
        query = query.where('lastActive', isGreaterThanOrEqualTo: startDate);
      }

      // Filter by friends if requested
      if (friendsOnly && _friendIds.isNotEmpty) {
        query = query.where(FieldPath.documentId, whereIn: _friendIds.toList());
      }

      // Order by score descending and limit to top 100
      query = query
          .orderBy(fieldName, descending: true)
          .limit(friendsOnly ? 50 : 100);

      // Execute query
      final QuerySnapshot snapshot = await query.get();

      // Fetch previous rankings for rank change calculation
      final Map<String, int> previousRanks =
          await _fetchPreviousRanks(category, period);

      // Convert to leaderboard entries
      final List<LeaderboardEntry> entries = [];
      int rank = 1;

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final userId = doc.id;

        entries.add(LeaderboardEntry(
          userId: userId,
          username:
              data['displayName'] ?? 'User${rank.toString().padLeft(2, '0')}',
          avatarUrl: data['photoURL'],
          rank: rank,
          previousRank: previousRanks[userId] ?? rank,
          score: (data[fieldName] ?? 0) as int,
          metadata: {
            'level': data['level'] ?? 1,
            'country': data['country'] ?? 'Unknown',
            'totalXP': data['totalXP'] ?? 0,
          },
          isCurrentUser: userId == _currentUserId,
          isFriend: _friendIds.contains(userId),
          isVerifiedCreator: data['isVerifiedCreator'] ?? false,
        ));

        rank++;
      }

      // If current user not in top 100, fetch their rank separately
      if (_currentUserId != null && !entries.any((e) => e.isCurrentUser)) {
        final currentUserEntry =
            await _fetchCurrentUserEntry(category, period, fieldName);
        if (currentUserEntry != null) {
          entries.add(currentUserEntry);
        }
      }

      final key = _getLeaderboardKey(category, period);
      _leaderboards[key] = LeaderboardData(
        category: category,
        period: period,
        entries: entries,
        lastUpdated: DateTime.now(),
        totalEntries: await _getTotalEntriesCount(category, period),
      );

      // Send notification if current user's rank changed significantly
      await _notifyRankChange(category, period, entries, previousRanks);

      // Store current rankings for future comparisons
      await _storeCurrentRanks(category, period, entries);
    } catch (e) {
      debugPrint('Error fetching leaderboard: $e');
      // Fallback to empty data on error
      final key = _getLeaderboardKey(category, period);
      _leaderboards[key] = LeaderboardData(
        category: category,
        period: period,
        entries: [],
        lastUpdated: DateTime.now(),
        totalEntries: 0,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get category field name for Firestore
  String _getCategoryFieldName(LeaderboardCategory category) {
    switch (category) {
      case LeaderboardCategory.totalXP:
        return 'totalXP';
      case LeaderboardCategory.weeklyXP:
        return 'weeklyXP';
      case LeaderboardCategory.cardsStudied:
        return 'totalCardsStudied';
      case LeaderboardCategory.battleWins:
        return 'battleWins';
      case LeaderboardCategory.streak:
        return 'currentStreak';
      case LeaderboardCategory.accuracy:
        return 'overallAccuracy';
    }
  }

  /// Get start date for time period
  DateTime? _getStartDateForPeriod(TimePeriod period) {
    final now = DateTime.now();
    switch (period) {
      case TimePeriod.daily:
        return DateTime(now.year, now.month, now.day);
      case TimePeriod.weekly:
        return now.subtract(Duration(days: now.weekday - 1));
      case TimePeriod.monthly:
        return DateTime(now.year, now.month, 1);
      case TimePeriod.allTime:
        return null;
    }
  }

  /// Fetch previous rankings from cache
  Future<Map<String, int>> _fetchPreviousRanks(
    LeaderboardCategory category,
    TimePeriod period,
  ) async {
    try {
      final doc = await _firestore
          .collection('leaderboard_history')
          .doc('${category.name}_${period.name}')
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return Map<String, int>.from(data['ranks'] ?? {});
      }
    } catch (e) {
      debugPrint('Error fetching previous ranks: $e');
    }
    return {};
  }

  /// Store current rankings for future comparisons
  Future<void> _storeCurrentRanks(
    LeaderboardCategory category,
    TimePeriod period,
    List<LeaderboardEntry> entries,
  ) async {
    try {
      final ranks = <String, int>{};
      for (final entry in entries) {
        ranks[entry.userId] = entry.rank;
      }

      await _firestore
          .collection('leaderboard_history')
          .doc('${category.name}_${period.name}')
          .set({
        'ranks': ranks,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error storing current ranks: $e');
    }
  }

  /// Notify current user of significant rank changes
  Future<void> _notifyRankChange(
    LeaderboardCategory category,
    TimePeriod period,
    List<LeaderboardEntry> entries,
    Map<String, int> previousRanks,
  ) async {
    if (_currentUserId == null) return;

    // Check if user is in the list
    if (!entries.any((e) => e.isCurrentUser)) return;

    final userEntry = entries.firstWhere((e) => e.isCurrentUser);
    final previousRank = previousRanks[_currentUserId];

    if (previousRank == null) return; // First time on leaderboard

    final rankChange = previousRank - userEntry.rank;

    // Only notify for significant changes (3+ positions or entering top 10)
    if (rankChange.abs() >= 3 || (userEntry.rank <= 10 && previousRank > 10)) {
      if (rankChange > 0) {
        // Rank improved (lower number = better)
        await NotificationIntegration.leaderboardUpdate(
          userId: _currentUserId!,
          newPosition: userEntry.rank,
          oldPosition: previousRank,
        );
      } else if (userEntry.rank <= 10) {
        // Entered top 10 even if rank dropped
        await NotificationIntegration.leaderboardUpdate(
          userId: _currentUserId!,
          newPosition: userEntry.rank,
          oldPosition: previousRank,
        );
      }
    }
  }

  /// Fetch current user entry if not in top 100
  Future<LeaderboardEntry?> _fetchCurrentUserEntry(
    LeaderboardCategory category,
    TimePeriod period,
    String fieldName,
  ) async {
    if (_currentUserId == null) return null;

    try {
      final userDoc =
          await _firestore.collection('users').doc(_currentUserId).get();
      if (!userDoc.exists) return null;

      final userData = userDoc.data()!;
      final userScore = (userData[fieldName] ?? 0) as int;

      // Count users with higher scores
      final higherScoreCount = await _firestore
          .collection('users')
          .where(fieldName, isGreaterThan: userScore)
          .count()
          .get();

      final rank = (higherScoreCount.count ?? 0) + 1;

      return LeaderboardEntry(
        userId: _currentUserId!,
        username: userData['displayName'] ?? 'You',
        avatarUrl: userData['photoURL'],
        rank: rank,
        previousRank: rank,
        score: userScore,
        metadata: {
          'level': userData['level'] ?? 1,
          'country': userData['country'] ?? 'Unknown',
        },
        isCurrentUser: true,
        isFriend: false,
        isVerifiedCreator: userData['isVerifiedCreator'] ?? false,
      );
    } catch (e) {
      debugPrint('Error fetching current user entry: $e');
      return null;
    }
  }

  /// Get total entries count
  Future<int> _getTotalEntriesCount(
    LeaderboardCategory category,
    TimePeriod period,
  ) async {
    try {
      final startDate = _getStartDateForPeriod(period);
      Query query = _firestore.collection('users');

      if (startDate != null) {
        query = query.where('lastActive', isGreaterThanOrEqualTo: startDate);
      }

      final countSnapshot = await query.count().get();
      return countSnapshot.count ?? 0;
    } catch (e) {
      debugPrint('Error getting total entries count: $e');
      return 0;
    }
  }

  /// Get leaderboard
  LeaderboardData? getLeaderboard(
    LeaderboardCategory category,
    TimePeriod period,
  ) {
    final key = _getLeaderboardKey(category, period);
    return _leaderboards[key];
  }

  /// Get current user rank
  int? getCurrentUserRank(
    LeaderboardCategory category,
    TimePeriod period,
  ) {
    final leaderboard = getLeaderboard(category, period);
    return leaderboard?.getCurrentUserEntry()?.rank;
  }

  /// Get rank percentile
  double getRankPercentile(int rank, int totalEntries) {
    return ((totalEntries - rank) / totalEntries * 100).clamp(0, 100);
  }

  /// Get category display name
  String getCategoryDisplayName(LeaderboardCategory category) {
    switch (category) {
      case LeaderboardCategory.totalXP:
        return 'Total XP';
      case LeaderboardCategory.weeklyXP:
        return 'Weekly XP';
      case LeaderboardCategory.cardsStudied:
        return 'Cards Studied';
      case LeaderboardCategory.battleWins:
        return 'Battle Wins';
      case LeaderboardCategory.streak:
        return 'Current Streak';
      case LeaderboardCategory.accuracy:
        return 'Accuracy';
    }
  }

  /// Get period display name
  String getPeriodDisplayName(TimePeriod period) {
    switch (period) {
      case TimePeriod.daily:
        return 'Today';
      case TimePeriod.weekly:
        return 'This Week';
      case TimePeriod.monthly:
        return 'This Month';
      case TimePeriod.allTime:
        return 'All Time';
    }
  }

  /// Get category icon
  String getCategoryIcon(LeaderboardCategory category) {
    switch (category) {
      case LeaderboardCategory.totalXP:
        return 'stars';
      case LeaderboardCategory.weeklyXP:
        return 'trending_up';
      case LeaderboardCategory.cardsStudied:
        return 'library_books';
      case LeaderboardCategory.battleWins:
        return 'emoji_events';
      case LeaderboardCategory.streak:
        return 'local_fire_department';
      case LeaderboardCategory.accuracy:
        return 'bar_chart';
    }
  }

  /// Submit score (REAL FIRESTORE IMPLEMENTATION)
  Future<void> submitScore(
    LeaderboardCategory category,
    int score, {
    Map<String, dynamic>? metadata,
  }) async {
    if (_currentUserId == null) return;

    try {
      final fieldName = _getCategoryFieldName(category);

      // Update user's score in Firestore
      await _firestore.collection('users').doc(_currentUserId).update({
        fieldName: score,
        'lastActive': FieldValue.serverTimestamp(),
        if (metadata != null) ...metadata,
      });

      // Refresh leaderboards for this category
      for (final period in TimePeriod.values) {
        await fetchLeaderboard(category, period);
      }
    } catch (e) {
      debugPrint('Error submitting score: $e');
    }
  }

  /// Refresh all leaderboards
  Future<void> refreshAll() async {
    for (final category in LeaderboardCategory.values) {
      for (final period in [TimePeriod.weekly, TimePeriod.allTime]) {
        await fetchLeaderboard(category, period);
      }
    }
  }

  /// Clear cache
  void clearCache() {
    _leaderboards.clear();
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';

/// Global leaderboard system
///
/// Features:
/// - Multiple leaderboard categories
/// - Real-time ranking
/// - Friend leaderboards
/// - Time period filtering (daily, weekly, all-time)
/// - Rank change tracking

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
  final Map<String, LeaderboardData> _leaderboards = {};
  String? _currentUserId;
  final Set<String> _friendIds = {};

  bool _isLoading = false;
  bool get isLoading => _isLoading;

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

  /// Fetch leaderboard (simulated)
  Future<void> fetchLeaderboard(
    LeaderboardCategory category,
    TimePeriod period, {
    bool friendsOnly = false,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 500));

      // Generate mock data
      final entries = _generateMockEntries(
        category,
        period,
        friendsOnly: friendsOnly,
      );

      final key = _getLeaderboardKey(category, period);
      _leaderboards[key] = LeaderboardData(
        category: category,
        period: period,
        entries: entries,
        lastUpdated: DateTime.now(),
        totalEntries: friendsOnly ? _friendIds.length + 1 : 100,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Generate mock leaderboard entries
  List<LeaderboardEntry> _generateMockEntries(
    LeaderboardCategory category,
    TimePeriod period, {
    bool friendsOnly = false,
  }) {
    final entries = <LeaderboardEntry>[];
    final count = friendsOnly ? _friendIds.length + 1 : 20;

    // Score ranges based on category and period
    int maxScore;
    switch (category) {
      case LeaderboardCategory.totalXP:
        maxScore = period == TimePeriod.allTime ? 50000 : 5000;
        break;
      case LeaderboardCategory.weeklyXP:
        maxScore = 3000;
        break;
      case LeaderboardCategory.cardsStudied:
        maxScore = period == TimePeriod.allTime ? 10000 : 500;
        break;
      case LeaderboardCategory.battleWins:
        maxScore = period == TimePeriod.allTime ? 200 : 50;
        break;
      case LeaderboardCategory.streak:
        maxScore = 365;
        break;
      case LeaderboardCategory.accuracy:
        maxScore = 100;
        break;
    }

    for (var i = 0; i < count; i++) {
      final rank = i + 1;
      final isCurrentUser =
          _currentUserId != null && i == 7; // Current user at rank 8
      final userId = isCurrentUser
          ? _currentUserId!
          : 'user_${i}_${DateTime.now().millisecondsSinceEpoch}';
      final isFriend = !isCurrentUser && _friendIds.contains(userId);

      // Score decreases with rank
      final score = (maxScore * (1 - (i / count * 0.8))).round();
      final previousRank = i < 3
          ? rank - 1
          : (i < 10 ? rank + 1 : rank); // Top 3 improving, others varying

      entries.add(LeaderboardEntry(
        userId: userId,
        username:
            isCurrentUser ? 'You' : 'Player${rank.toString().padLeft(2, '0')}',
        avatarUrl: null,
        rank: rank,
        previousRank: previousRank == 0 ? 1 : previousRank,
        score: score,
        metadata: {
          'level': (score / 1000).floor() + 1,
          'country': ['US', 'UK', 'CA', 'AU', 'DE'][i % 5],
        },
        isCurrentUser: isCurrentUser,
        isFriend: isFriend,
      ));
    }

    return entries;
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

  /// Submit score
  Future<void> submitScore(
    LeaderboardCategory category,
    int score, {
    Map<String, dynamic>? metadata,
  }) async {
    // In a real implementation, this would submit to a backend
    await Future.delayed(const Duration(milliseconds: 300));

    // Refresh leaderboards
    for (final period in TimePeriod.values) {
      await fetchLeaderboard(category, period);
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

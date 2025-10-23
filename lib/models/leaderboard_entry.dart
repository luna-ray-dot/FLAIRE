import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardEntry {

  LeaderboardEntry({
    required this.userId,
    required this.displayName,
    this.profileImageUrl,
    required this.rank,
    required this.totalBattles,
    required this.battlesWon,
    required this.battlesLost,
    required this.winRate,
    required this.totalXP,
    required this.currentLevel,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastBattleAt,
    required this.subjectStats,
    required this.achievements,
    required this.updatedAt,
  });

  factory LeaderboardEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return LeaderboardEntry(
      userId: data['userId'] ?? '',
      displayName: data['displayName'] ?? 'Unknown',
      profileImageUrl: data['profileImageUrl'],
      rank: data['rank'] ?? 0,
      totalBattles: data['totalBattles'] ?? 0,
      battlesWon: data['battlesWon'] ?? 0,
      battlesLost: data['battlesLost'] ?? 0,
      winRate: (data['winRate'] ?? 0.0).toDouble(),
      totalXP: data['totalXP'] ?? 0,
      currentLevel: data['currentLevel'] ?? 1,
      currentStreak: data['currentStreak'] ?? 0,
      longestStreak: data['longestStreak'] ?? 0,
      lastBattleAt: (data['lastBattleAt'] as Timestamp).toDate(),
      subjectStats: Map<String, int>.from(data['subjectStats'] ?? {}),
      achievements: Map<String, dynamic>.from(data['achievements'] ?? {}),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String userId;
  final String displayName;
  final String? profileImageUrl;
  final int rank;
  final int totalBattles;
  final int battlesWon;
  final int battlesLost;
  final double winRate;
  final int totalXP;
  final int currentLevel;
  final int currentStreak;
  final int longestStreak;
  final DateTime lastBattleAt;
  final Map<String, int> subjectStats;
  final Map<String, dynamic> achievements;
  final DateTime updatedAt;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'displayName': displayName,
      'profileImageUrl': profileImageUrl,
      'rank': rank,
      'totalBattles': totalBattles,
      'battlesWon': battlesWon,
      'battlesLost': battlesLost,
      'winRate': winRate,
      'totalXP': totalXP,
      'currentLevel': currentLevel,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastBattleAt': Timestamp.fromDate(lastBattleAt),
      'subjectStats': subjectStats,
      'achievements': achievements,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  LeaderboardEntry copyWith({
    String? userId,
    String? displayName,
    String? profileImageUrl,
    int? rank,
    int? totalBattles,
    int? battlesWon,
    int? battlesLost,
    double? winRate,
    int? totalXP,
    int? currentLevel,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastBattleAt,
    Map<String, int>? subjectStats,
    Map<String, dynamic>? achievements,
    DateTime? updatedAt,
  }) {
    return LeaderboardEntry(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      rank: rank ?? this.rank,
      totalBattles: totalBattles ?? this.totalBattles,
      battlesWon: battlesWon ?? this.battlesWon,
      battlesLost: battlesLost ?? this.battlesLost,
      winRate: winRate ?? this.winRate,
      totalXP: totalXP ?? this.totalXP,
      currentLevel: currentLevel ?? this.currentLevel,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastBattleAt: lastBattleAt ?? this.lastBattleAt,
      subjectStats: subjectStats ?? this.subjectStats,
      achievements: achievements ?? this.achievements,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'LeaderboardEntry(userId: $userId, displayName: $displayName, rank: $rank, totalBattles: $totalBattles, winRate: $winRate)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LeaderboardEntry && other.userId == userId;
  }

  @override
  int get hashCode => userId.hashCode;
}

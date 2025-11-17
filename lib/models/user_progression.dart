/// **User Progression Model**
///
/// Represents user's gamification progress including XP, level, streaks,
/// and achievements. Used by FlashcardProgressionService.
library;

import 'package:cloud_firestore/cloud_firestore.dart';

class UserProgression {
  final String userId;
  final int currentLevel;
  final int totalXp;
  final int totalFlashcardsCompleted;
  final int totalCorrectAnswers;
  final int totalIncorrectAnswers;
  final int currentDailyStreak;
  final int longestDailyStreak;
  final int currentWeeklyStreak;
  final int longestWeeklyStreak;
  final List<String> achievementsUnlocked;
  final DateTime lastActivityDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProgression({
    required this.userId,
    required this.currentLevel,
    required this.totalXp,
    required this.totalFlashcardsCompleted,
    required this.totalCorrectAnswers,
    required this.totalIncorrectAnswers,
    required this.currentDailyStreak,
    required this.longestDailyStreak,
    required this.currentWeeklyStreak,
    required this.longestWeeklyStreak,
    required this.achievementsUnlocked,
    required this.lastActivityDate,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from Firestore document
  factory UserProgression.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserProgression(
      userId: doc.id,
      currentLevel: data['level'] ?? 1,
      totalXp: data['xp'] ?? 0,
      totalFlashcardsCompleted: data['totalFlashcardsCompleted'] ?? 0,
      totalCorrectAnswers: data['totalCorrectAnswers'] ?? 0,
      totalIncorrectAnswers: data['totalIncorrectAnswers'] ?? 0,
      currentDailyStreak: data['currentDailyStreak'] ?? 0,
      longestDailyStreak: data['longestDailyStreak'] ?? 0,
      currentWeeklyStreak: data['currentWeeklyStreak'] ?? 0,
      longestWeeklyStreak: data['longestWeeklyStreak'] ?? 0,
      achievementsUnlocked:
          List<String>.from(data['achievementsUnlocked'] ?? []),
      lastActivityDate: data['lastActivityDate'] != null
          ? (data['lastActivityDate'] as Timestamp).toDate()
          : DateTime.now(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'level': currentLevel,
      'xp': totalXp,
      'totalFlashcardsCompleted': totalFlashcardsCompleted,
      'totalCorrectAnswers': totalCorrectAnswers,
      'totalIncorrectAnswers': totalIncorrectAnswers,
      'currentDailyStreak': currentDailyStreak,
      'longestDailyStreak': longestDailyStreak,
      'currentWeeklyStreak': currentWeeklyStreak,
      'longestWeeklyStreak': longestWeeklyStreak,
      'achievementsUnlocked': achievementsUnlocked,
      'lastActivityDate': Timestamp.fromDate(lastActivityDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Copy with new values
  UserProgression copyWith({
    String? userId,
    int? currentLevel,
    int? totalXp,
    int? totalFlashcardsCompleted,
    int? totalCorrectAnswers,
    int? totalIncorrectAnswers,
    int? currentDailyStreak,
    int? longestDailyStreak,
    int? currentWeeklyStreak,
    int? longestWeeklyStreak,
    List<String>? achievementsUnlocked,
    DateTime? lastActivityDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProgression(
      userId: userId ?? this.userId,
      currentLevel: currentLevel ?? this.currentLevel,
      totalXp: totalXp ?? this.totalXp,
      totalFlashcardsCompleted:
          totalFlashcardsCompleted ?? this.totalFlashcardsCompleted,
      totalCorrectAnswers: totalCorrectAnswers ?? this.totalCorrectAnswers,
      totalIncorrectAnswers:
          totalIncorrectAnswers ?? this.totalIncorrectAnswers,
      currentDailyStreak: currentDailyStreak ?? this.currentDailyStreak,
      longestDailyStreak: longestDailyStreak ?? this.longestDailyStreak,
      currentWeeklyStreak: currentWeeklyStreak ?? this.currentWeeklyStreak,
      longestWeeklyStreak: longestWeeklyStreak ?? this.longestWeeklyStreak,
      achievementsUnlocked: achievementsUnlocked ?? this.achievementsUnlocked,
      lastActivityDate: lastActivityDate ?? this.lastActivityDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get accuracy percentage
  double get accuracy {
    final total = totalCorrectAnswers + totalIncorrectAnswers;
    if (total == 0) return 0.0;
    return (totalCorrectAnswers / total * 100);
  }

  /// Convert to string for debugging
  @override
  String toString() {
    return 'UserProgression(userId: $userId, level: $currentLevel, xp: $totalXp, streak: $currentDailyStreak)';
  }
}

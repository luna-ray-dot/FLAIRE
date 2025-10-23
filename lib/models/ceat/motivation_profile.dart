import 'package:cloud_firestore/cloud_firestore.dart';

/// Types of learner motivation
enum MotivationType {
  achiever, // Driven by badges, achievements
  competitor, // Motivated by rankings, comparisons
  mastery, // Focused on deep understanding
  social, // Motivated by peer interaction
  progressDriven, // Motivated by visible progress
  balanced, // Mix of motivations
}

/// Types of rewards learners prefer
enum RewardType {
  badges,
  points,
  leaderboard,
  progressBar,
  certificates,
  unlockableContent,
  socialRecognition,
}

/// Encouragement style based on motivation type
class EncouragementStyle {
  final List<String> phrases;
  final bool rewardMentions;
  final bool comparisons;
  final bool focusOnGrowth;
  final bool socialElements;

  const EncouragementStyle({
    required this.phrases,
    required this.rewardMentions,
    required this.comparisons,
    required this.focusOnGrowth,
    this.socialElements = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'phrases': phrases,
      'rewardMentions': rewardMentions,
      'comparisons': comparisons,
      'focusOnGrowth': focusOnGrowth,
      'socialElements': socialElements,
    };
  }

  factory EncouragementStyle.fromMap(Map<String, dynamic> map) {
    return EncouragementStyle(
      phrases: List<String>.from(map['phrases'] ?? []),
      rewardMentions: map['rewardMentions'] as bool,
      comparisons: map['comparisons'] as bool,
      focusOnGrowth: map['focusOnGrowth'] as bool,
      socialElements: map['socialElements'] as bool? ?? false,
    );
  }
}

/// Complete motivation profile for a learner
class MotivationProfile {
  final String userId;
  final MotivationType primaryMotivation;
  final Map<String, double> preferences; // motivation_type -> score (0-1)
  final EncouragementStyle encouragementStyle;
  final List<RewardType> rewardPreferences;
  final DateTime lastUpdated;

  // Behavioral metrics
  final int totalSessions;
  final int totalAchievements;
  final int totalBattles;
  final double averageSessionDuration; // in minutes

  const MotivationProfile({
    required this.userId,
    required this.primaryMotivation,
    required this.preferences,
    required this.encouragementStyle,
    required this.rewardPreferences,
    required this.lastUpdated,
    this.totalSessions = 0,
    this.totalAchievements = 0,
    this.totalBattles = 0,
    this.averageSessionDuration = 0,
  });

  /// Default profile for new users
  factory MotivationProfile.defaultProfile(String userId) {
    return MotivationProfile(
      userId: userId,
      primaryMotivation: MotivationType.balanced,
      preferences: {
        'achievement': 0.5,
        'competition': 0.5,
        'mastery': 0.5,
        'social': 0.5,
        'progress': 0.5,
      },
      encouragementStyle: const EncouragementStyle(
        phrases: [
          'You\'re doing great! Keep up the excellent work! ⭐',
          'Nice progress! You\'re really getting the hang of this.',
          'Well done! Your effort is paying off.',
        ],
        rewardMentions: true,
        comparisons: false,
        focusOnGrowth: true,
      ),
      rewardPreferences: [
        RewardType.badges,
        RewardType.progressBar,
        RewardType.points,
      ],
      lastUpdated: DateTime.now(),
    );
  }

  /// Get random encouragement phrase
  String getRandomPhrase() {
    final phrases = encouragementStyle.phrases;
    if (phrases.isEmpty) return 'Keep going!';
    return (phrases..shuffle()).first;
  }

  /// Check if profile needs update (weekly)
  bool get needsUpdate {
    final daysSinceUpdate = DateTime.now().difference(lastUpdated).inDays;
    return daysSinceUpdate >= 7;
  }

  /// Firebase serialization
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'primaryMotivation': primaryMotivation.name,
      'preferences': preferences,
      'encouragementStyle': encouragementStyle.toMap(),
      'rewardPreferences': rewardPreferences.map((r) => r.name).toList(),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'totalSessions': totalSessions,
      'totalAchievements': totalAchievements,
      'totalBattles': totalBattles,
      'averageSessionDuration': averageSessionDuration,
    };
  }

  /// Deserialize from Firestore
  factory MotivationProfile.fromMap(Map<String, dynamic> map) {
    return MotivationProfile(
      userId: map['userId'] as String,
      primaryMotivation: MotivationType.values.firstWhere(
        (m) => m.name == map['primaryMotivation'],
        orElse: () => MotivationType.balanced,
      ),
      preferences: Map<String, double>.from(map['preferences'] ?? {}),
      encouragementStyle: EncouragementStyle.fromMap(map['encouragementStyle']),
      rewardPreferences: (map['rewardPreferences'] as List)
          .map((r) => RewardType.values.firstWhere(
                (type) => type.name == r,
                orElse: () => RewardType.badges,
              ))
          .toList(),
      lastUpdated: (map['lastUpdated'] as Timestamp).toDate(),
      totalSessions: map['totalSessions'] as int? ?? 0,
      totalAchievements: map['totalAchievements'] as int? ?? 0,
      totalBattles: map['totalBattles'] as int? ?? 0,
      averageSessionDuration:
          (map['averageSessionDuration'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Copy with changes
  MotivationProfile copyWith({
    String? userId,
    MotivationType? primaryMotivation,
    Map<String, double>? preferences,
    EncouragementStyle? encouragementStyle,
    List<RewardType>? rewardPreferences,
    DateTime? lastUpdated,
    int? totalSessions,
    int? totalAchievements,
    int? totalBattles,
    double? averageSessionDuration,
  }) {
    return MotivationProfile(
      userId: userId ?? this.userId,
      primaryMotivation: primaryMotivation ?? this.primaryMotivation,
      preferences: preferences ?? this.preferences,
      encouragementStyle: encouragementStyle ?? this.encouragementStyle,
      rewardPreferences: rewardPreferences ?? this.rewardPreferences,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      totalSessions: totalSessions ?? this.totalSessions,
      totalAchievements: totalAchievements ?? this.totalAchievements,
      totalBattles: totalBattles ?? this.totalBattles,
      averageSessionDuration:
          averageSessionDuration ?? this.averageSessionDuration,
    );
  }

  @override
  String toString() {
    return 'MotivationProfile(${primaryMotivation.name}, sessions: $totalSessions)';
  }
}

/// Behavioral data for motivation analysis
class BehavioralData {
  final List<Map<String, dynamic>> sessionsData;
  final List<Map<String, dynamic>> achievementsData;
  final List<Map<String, dynamic>> battlesData;
  final int totalSessions;
  final int totalAchievements;
  final int totalBattles;

  const BehavioralData({
    required this.sessionsData,
    required this.achievementsData,
    required this.battlesData,
    required this.totalSessions,
    required this.totalAchievements,
    required this.totalBattles,
  });
}

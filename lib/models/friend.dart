import 'package:cloud_firestore/cloud_firestore.dart';

enum FriendStatus {
  pending,
  accepted,
  blocked,
}

/// 🆕 Friend match reason - why AI suggested this friend
enum MatchReason {
  commonSubjects, // Study same subjects
  similarMastery, // Similar mastery levels
  complementaryWeakSpots, // Can help each other's weak spots
  studyPatterns, // Similar study times/habits
  battleCompatibility, // Good battle partners
}

class Friend {
  Friend({
    required this.id,
    required this.userId,
    required this.friendId,
    required this.friendDisplayName,
    this.friendProfilePhotoUrl,
    required this.status,
    required this.createdAt,
    this.acceptedAt,
    this.lastInteractionAt,
    this.studySessionsTogether = 0,
    this.battlesTogether = 0,
    this.compatibilityScore = 0.0,
    // 🆕 FRIENDS 2.0 FIELDS
    this.sharedSubjects = const [],
    this.weakSpotSharingEnabled = false,
    this.performanceComparisonEnabled = true,
    this.studyBuddyRating = 0.0,
    this.matchReasons = const [],
    this.mutualHelps = 0,
    this.lastStudyTogetherAt,
    this.battleWinsTogether = 0,
    this.battleLossesTogether = 0,
    this.averageBattleScore = 0.0,
  });

  factory Friend.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Friend(
      id: doc.id,
      userId: data['userId'] ?? '',
      friendId: data['friendId'] ?? '',
      friendDisplayName: data['friendDisplayName'] ?? '',
      friendProfilePhotoUrl: data['friendProfilePhotoUrl'],
      status: FriendStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => FriendStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      acceptedAt: data['acceptedAt'] != null
          ? (data['acceptedAt'] as Timestamp).toDate()
          : null,
      lastInteractionAt: data['lastInteractionAt'] != null
          ? (data['lastInteractionAt'] as Timestamp).toDate()
          : null,
      studySessionsTogether: data['studySessionsTogether'] ?? 0,
      battlesTogether: data['battlesTogether'] ?? 0,
      compatibilityScore: (data['compatibilityScore'] ?? 0.0).toDouble(),
      // 🆕 Friends 2.0 fields
      sharedSubjects: List<String>.from(data['sharedSubjects'] ?? []),
      weakSpotSharingEnabled: data['weakSpotSharingEnabled'] ?? false,
      performanceComparisonEnabled:
          data['performanceComparisonEnabled'] ?? true,
      studyBuddyRating: (data['studyBuddyRating'] ?? 0.0).toDouble(),
      matchReasons: (data['matchReasons'] as List<dynamic>?)
              ?.map((r) => MatchReason.values.firstWhere(
                    (e) => e.toString().split('.').last == r,
                    orElse: () => MatchReason.commonSubjects,
                  ))
              .toList() ??
          [],
      mutualHelps: data['mutualHelps'] ?? 0,
      lastStudyTogetherAt: data['lastStudyTogetherAt'] != null
          ? (data['lastStudyTogetherAt'] as Timestamp).toDate()
          : null,
      battleWinsTogether: data['battleWinsTogether'] ?? 0,
      battleLossesTogether: data['battleLossesTogether'] ?? 0,
      averageBattleScore: (data['averageBattleScore'] ?? 0.0).toDouble(),
    );
  }
  final String id;
  final String userId;
  final String friendId;
  final String friendDisplayName;
  final String? friendProfilePhotoUrl;
  final FriendStatus status;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? lastInteractionAt;
  final int studySessionsTogether;
  final int battlesTogether;
  final double compatibilityScore;

  // 🆕 FRIENDS 2.0 FIELDS
  final List<String> sharedSubjects; // Common subjects studied
  final bool weakSpotSharingEnabled; // Can see each other's weak spots
  final bool performanceComparisonEnabled; // Show performance comparison
  final double studyBuddyRating; // 0.0-1.0 study buddy effectiveness
  final List<MatchReason> matchReasons; // Why AI matched them
  final int mutualHelps; // Times they helped each other
  final DateTime? lastStudyTogetherAt; // Last study session together
  final int battleWinsTogether; // Team battle wins
  final int battleLossesTogether; // Team battle losses
  final double averageBattleScore; // Average combined battle score

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'friendId': friendId,
      'friendDisplayName': friendDisplayName,
      'friendProfilePhotoUrl': friendProfilePhotoUrl,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'acceptedAt': acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'lastInteractionAt': lastInteractionAt != null
          ? Timestamp.fromDate(lastInteractionAt!)
          : null,
      'studySessionsTogether': studySessionsTogether,
      'battlesTogether': battlesTogether,
      'compatibilityScore': compatibilityScore,
      // 🆕 Friends 2.0 fields
      'sharedSubjects': sharedSubjects,
      'weakSpotSharingEnabled': weakSpotSharingEnabled,
      'performanceComparisonEnabled': performanceComparisonEnabled,
      'studyBuddyRating': studyBuddyRating,
      'matchReasons':
          matchReasons.map((r) => r.toString().split('.').last).toList(),
      'mutualHelps': mutualHelps,
      'lastStudyTogetherAt': lastStudyTogetherAt != null
          ? Timestamp.fromDate(lastStudyTogetherAt!)
          : null,
      'battleWinsTogether': battleWinsTogether,
      'battleLossesTogether': battleLossesTogether,
      'averageBattleScore': averageBattleScore,
    };
  }

  Friend copyWith({
    String? id,
    String? userId,
    String? friendId,
    String? friendDisplayName,
    String? friendProfilePhotoUrl,
    FriendStatus? status,
    DateTime? createdAt,
    DateTime? acceptedAt,
    DateTime? lastInteractionAt,
    int? studySessionsTogether,
    int? battlesTogether,
    double? compatibilityScore,
    List<String>? sharedSubjects,
    bool? weakSpotSharingEnabled,
    bool? performanceComparisonEnabled,
    double? studyBuddyRating,
    List<MatchReason>? matchReasons,
    int? mutualHelps,
    DateTime? lastStudyTogetherAt,
    int? battleWinsTogether,
    int? battleLossesTogether,
    double? averageBattleScore,
  }) {
    return Friend(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      friendId: friendId ?? this.friendId,
      friendDisplayName: friendDisplayName ?? this.friendDisplayName,
      friendProfilePhotoUrl:
          friendProfilePhotoUrl ?? this.friendProfilePhotoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      lastInteractionAt: lastInteractionAt ?? this.lastInteractionAt,
      studySessionsTogether:
          studySessionsTogether ?? this.studySessionsTogether,
      battlesTogether: battlesTogether ?? this.battlesTogether,
      compatibilityScore: compatibilityScore ?? this.compatibilityScore,
      sharedSubjects: sharedSubjects ?? this.sharedSubjects,
      weakSpotSharingEnabled:
          weakSpotSharingEnabled ?? this.weakSpotSharingEnabled,
      performanceComparisonEnabled:
          performanceComparisonEnabled ?? this.performanceComparisonEnabled,
      studyBuddyRating: studyBuddyRating ?? this.studyBuddyRating,
      matchReasons: matchReasons ?? this.matchReasons,
      mutualHelps: mutualHelps ?? this.mutualHelps,
      lastStudyTogetherAt: lastStudyTogetherAt ?? this.lastStudyTogetherAt,
      battleWinsTogether: battleWinsTogether ?? this.battleWinsTogether,
      battleLossesTogether: battleLossesTogether ?? this.battleLossesTogether,
      averageBattleScore: averageBattleScore ?? this.averageBattleScore,
    );
  }

  /// 🆕 Calculate team battle win rate
  double get teamBattleWinRate {
    final total = battleWinsTogether + battleLossesTogether;
    if (total == 0) return 0.0;
    return battleWinsTogether / total;
  }

  /// 🆕 Check if friends have been active recently
  bool get isActiveRecently {
    if (lastStudyTogetherAt == null) return false;
    final daysSinceStudy =
        DateTime.now().difference(lastStudyTogetherAt!).inDays;
    return daysSinceStudy <= 7; // Active if studied together in last week
  }
}

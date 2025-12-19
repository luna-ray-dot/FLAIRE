import 'package:cloud_firestore/cloud_firestore.dart';

/// Reasons why two users were matched
enum SuggestionReason {
  sharedSubjects,
  mutualFriends,
  sameGroups,
  similarSkillLevel,
  similarSchedule,
  sameLearningStyle,
  similarGoals,
  sameSchool,
  sameLocation,
  highEngagement,
  complementarySkills,
  activeAtSameTime,
}

/// Extension to get display strings for reasons
extension SuggestionReasonExtension on SuggestionReason {
  String get displayName {
    switch (this) {
      case SuggestionReason.sharedSubjects:
        return 'Studying similar subjects';
      case SuggestionReason.mutualFriends:
        return 'Mutual friends';
      case SuggestionReason.sameGroups:
        return 'In the same groups';
      case SuggestionReason.similarSkillLevel:
        return 'Similar skill level';
      case SuggestionReason.similarSchedule:
        return 'Study at similar times';
      case SuggestionReason.sameLearningStyle:
        return 'Same learning style';
      case SuggestionReason.similarGoals:
        return 'Similar study goals';
      case SuggestionReason.sameSchool:
        return 'Same school or institution';
      case SuggestionReason.sameLocation:
        return 'Same location';
      case SuggestionReason.highEngagement:
        return 'Both highly active';
      case SuggestionReason.complementarySkills:
        return 'Complementary skills';
      case SuggestionReason.activeAtSameTime:
        return 'Online at the same time';
    }
  }

  String get icon {
    switch (this) {
      case SuggestionReason.sharedSubjects:
        return '📚';
      case SuggestionReason.mutualFriends:
        return '👥';
      case SuggestionReason.sameGroups:
        return '👫';
      case SuggestionReason.similarSkillLevel:
        return '⚖️';
      case SuggestionReason.similarSchedule:
        return '⏰';
      case SuggestionReason.sameLearningStyle:
        return '🎨';
      case SuggestionReason.similarGoals:
        return '🎯';
      case SuggestionReason.sameSchool:
        return '🏫';
      case SuggestionReason.sameLocation:
        return '📍';
      case SuggestionReason.highEngagement:
        return '🔥';
      case SuggestionReason.complementarySkills:
        return '🤝';
      case SuggestionReason.activeAtSameTime:
        return '🟢';
    }
  }
}

/// Match reason with additional context
class MatchReason {
  final SuggestionReason reason;
  final String? details;
  final double confidence;

  const MatchReason({
    required this.reason,
    this.details,
    required this.confidence,
  });

  Map<String, dynamic> toMap() {
    return {
      'reason': reason.toString().split('.').last,
      'details': details,
      'confidence': confidence,
    };
  }

  factory MatchReason.fromMap(Map<String, dynamic> map) {
    return MatchReason(
      reason: SuggestionReason.values.firstWhere(
        (r) => r.toString().split('.').last == map['reason'],
        orElse: () => SuggestionReason.sharedSubjects,
      ),
      details: map['details'] as String?,
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.5,
    );
  }
}

/// Friend suggestion model
class FriendSuggestion {
  final String userId;
  final String userName;
  final String? displayName;
  final String? photoUrl;
  final String? username;
  final double matchScore;
  final List<MatchReason> reasons;
  final int mutualFriendCount;
  final List<String> mutualFriendIds;
  final List<String> sharedInterests;
  final List<String> commonGroups;
  final Map<String, double> scoreBreakdown;
  final DateTime suggestedAt;
  final bool isDismissed;
  final String? location;
  final String? school;
  final Map<String, int>? subjectLevels;

  const FriendSuggestion({
    required this.userId,
    required this.userName,
    this.displayName,
    this.photoUrl,
    this.username,
    required this.matchScore,
    required this.reasons,
    required this.mutualFriendCount,
    required this.mutualFriendIds,
    required this.sharedInterests,
    required this.commonGroups,
    required this.scoreBreakdown,
    required this.suggestedAt,
    this.isDismissed = false,
    this.location,
    this.school,
    this.subjectLevels,
  });

  /// Get match quality badge
  String get matchBadge {
    if (matchScore >= 0.9) return '⭐⭐⭐';
    if (matchScore >= 0.8) return '⭐⭐';
    if (matchScore >= 0.7) return '⭐';
    return '';
  }

  /// Get match quality text
  String get matchQuality {
    if (matchScore >= 0.9) return 'Perfect Match';
    if (matchScore >= 0.8) return 'Great Match';
    if (matchScore >= 0.7) return 'Good Match';
    return 'Potential Match';
  }

  /// Get top 3 reasons
  List<MatchReason> get topReasons {
    final sorted = List<MatchReason>.from(reasons)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    return sorted.take(3).toList();
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'username': username,
      'matchScore': matchScore,
      'reasons': reasons.map((r) => r.toMap()).toList(),
      'mutualFriendCount': mutualFriendCount,
      'mutualFriendIds': mutualFriendIds,
      'sharedInterests': sharedInterests,
      'commonGroups': commonGroups,
      'scoreBreakdown': scoreBreakdown,
      'suggestedAt': Timestamp.fromDate(suggestedAt),
      'isDismissed': isDismissed,
      'location': location,
      'school': school,
      'subjectLevels': subjectLevels,
    };
  }

  /// Create from Firestore document
  factory FriendSuggestion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FriendSuggestion.fromMap(data);
  }

  /// Create from Map
  factory FriendSuggestion.fromMap(Map<String, dynamic> map) {
    return FriendSuggestion(
      userId: map['userId'] as String,
      userName: map['userName'] as String,
      displayName: map['displayName'] as String?,
      photoUrl: map['photoUrl'] as String?,
      username: map['username'] as String?,
      matchScore: (map['matchScore'] as num?)?.toDouble() ?? 0.0,
      reasons: (map['reasons'] as List?)
              ?.map((r) => MatchReason.fromMap(r as Map<String, dynamic>))
              .toList() ??
          [],
      mutualFriendCount: (map['mutualFriendCount'] as num?)?.toInt() ?? 0,
      mutualFriendIds: List<String>.from(map['mutualFriendIds'] ?? []),
      sharedInterests: List<String>.from(map['sharedInterests'] ?? []),
      commonGroups: List<String>.from(map['commonGroups'] ?? []),
      scoreBreakdown: Map<String, double>.from(map['scoreBreakdown'] ?? {}).map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
      suggestedAt: map['suggestedAt'] is Timestamp
          ? (map['suggestedAt'] as Timestamp).toDate()
          : DateTime.parse(map['suggestedAt'] as String),
      isDismissed: map['isDismissed'] as bool? ?? false,
      location: map['location'] as String?,
      school: map['school'] as String?,
      subjectLevels: map['subjectLevels'] != null
          ? Map<String, int>.from(map['subjectLevels'] as Map)
          : null,
    );
  }

  /// Copy with method
  FriendSuggestion copyWith({
    String? userId,
    String? userName,
    String? displayName,
    String? photoUrl,
    String? username,
    double? matchScore,
    List<MatchReason>? reasons,
    int? mutualFriendCount,
    List<String>? mutualFriendIds,
    List<String>? sharedInterests,
    List<String>? commonGroups,
    Map<String, double>? scoreBreakdown,
    DateTime? suggestedAt,
    bool? isDismissed,
    String? location,
    String? school,
    Map<String, int>? subjectLevels,
  }) {
    return FriendSuggestion(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      username: username ?? this.username,
      matchScore: matchScore ?? this.matchScore,
      reasons: reasons ?? this.reasons,
      mutualFriendCount: mutualFriendCount ?? this.mutualFriendCount,
      mutualFriendIds: mutualFriendIds ?? this.mutualFriendIds,
      sharedInterests: sharedInterests ?? this.sharedInterests,
      commonGroups: commonGroups ?? this.commonGroups,
      scoreBreakdown: scoreBreakdown ?? this.scoreBreakdown,
      suggestedAt: suggestedAt ?? this.suggestedAt,
      isDismissed: isDismissed ?? this.isDismissed,
      location: location ?? this.location,
      school: school ?? this.school,
      subjectLevels: subjectLevels ?? this.subjectLevels,
    );
  }
}

/// Scoring component breakdown for transparency
class ScoringComponents {
  final double contentBased;
  final double collaborative;
  final double graphBased;
  final double temporal;
  final double contextual;

  const ScoringComponents({
    required this.contentBased,
    required this.collaborative,
    required this.graphBased,
    required this.temporal,
    required this.contextual,
  });

  double get total =>
      contentBased + collaborative + graphBased + temporal + contextual;

  Map<String, double> toMap() {
    return {
      'contentBased': contentBased,
      'collaborative': collaborative,
      'graphBased': graphBased,
      'temporal': temporal,
      'contextual': contextual,
      'total': total,
    };
  }
}

/// Suggestion feedback for algorithm improvement
class SuggestionFeedback {
  final String userId;
  final String suggestedUserId;
  final String action; // 'connected', 'dismissed', 'not_interested', 'reported'
  final DateTime timestamp;
  final String? reason;

  const SuggestionFeedback({
    required this.userId,
    required this.suggestedUserId,
    required this.action,
    required this.timestamp,
    this.reason,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'suggestedUserId': suggestedUserId,
      'action': action,
      'timestamp': Timestamp.fromDate(timestamp),
      'reason': reason,
    };
  }

  factory SuggestionFeedback.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SuggestionFeedback(
      userId: data['userId'] as String,
      suggestedUserId: data['suggestedUserId'] as String,
      action: data['action'] as String,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      reason: data['reason'] as String?,
    );
  }
}

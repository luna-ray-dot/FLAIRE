import 'package:cloud_firestore/cloud_firestore.dart';

/// User plan tiers with different limits
enum PlanTier {
  free,
  basic,
  pro,
  enterprise;

  String get displayName {
    switch (this) {
      case PlanTier.free:
        return 'Free';
      case PlanTier.basic:
        return 'Basic';
      case PlanTier.pro:
        return 'Pro';
      case PlanTier.enterprise:
        return 'Enterprise';
    }
  }

  String get description {
    switch (this) {
      case PlanTier.free:
        return 'Perfect for getting started';
      case PlanTier.basic:
        return 'For individual creators';
      case PlanTier.pro:
        return 'For professionals';
      case PlanTier.enterprise:
        return 'For teams and organizations';
    }
  }

  double get price {
    switch (this) {
      case PlanTier.free:
        return 0;
      case PlanTier.basic:
        return 19;
      case PlanTier.pro:
        return 49;
      case PlanTier.enterprise:
        return 299;
    }
  }

  int get monthlyPodcastLimit {
    switch (this) {
      case PlanTier.free:
        return 5;
      case PlanTier.basic:
        return 50;
      case PlanTier.pro:
        return 200;
      case PlanTier.enterprise:
        return -1; // Unlimited
    }
  }

  int get storageGBLimit {
    switch (this) {
      case PlanTier.free:
        return 1;
      case PlanTier.basic:
        return 10;
      case PlanTier.pro:
        return 50;
      case PlanTier.enterprise:
        return 500;
    }
  }

  int get bandwidthGBLimit {
    switch (this) {
      case PlanTier.free:
        return 5;
      case PlanTier.basic:
        return 50;
      case PlanTier.pro:
        return 200;
      case PlanTier.enterprise:
        return 1000;
    }
  }

  int get teamMembersLimit {
    switch (this) {
      case PlanTier.free:
        return 1;
      case PlanTier.basic:
        return 1;
      case PlanTier.pro:
        return 5;
      case PlanTier.enterprise:
        return -1; // Unlimited
    }
  }

  bool get hasAnalytics {
    return this != PlanTier.free;
  }

  bool get hasAPI {
    return this == PlanTier.pro || this == PlanTier.enterprise;
  }

  bool get hasWhiteLabel {
    return this == PlanTier.enterprise;
  }

  bool get hasSSO {
    return this == PlanTier.enterprise;
  }
}

/// User quota tracking
class UserQuota {
  final String userId;
  final PlanTier tier;

  // Generation limits
  final int monthlyPodcastsLimit;
  final int monthlyPodcastsUsed;

  // Storage limits (in GB)
  final int storageGBLimit;
  final double storageGBUsed;

  // Bandwidth limits (in GB)
  final int bandwidthGBLimit;
  final double bandwidthGBUsed;

  // Team limits
  final int teamMembersLimit;
  final int teamMembersCount;

  // Reset date
  final DateTime resetDate;
  final DateTime lastUpdated;

  UserQuota({
    required this.userId,
    required this.tier,
    required this.monthlyPodcastsLimit,
    required this.monthlyPodcastsUsed,
    required this.storageGBLimit,
    required this.storageGBUsed,
    required this.bandwidthGBLimit,
    required this.bandwidthGBUsed,
    required this.teamMembersLimit,
    required this.teamMembersCount,
    required this.resetDate,
    required this.lastUpdated,
  });

  /// Check if user can generate a podcast
  bool get canGeneratePodcast {
    if (tier == PlanTier.enterprise) return true;
    return monthlyPodcastsUsed < monthlyPodcastsLimit;
  }

  /// Check if storage is full
  bool get isStorageFull {
    return storageGBUsed >= storageGBLimit;
  }

  /// Check if bandwidth limit reached
  bool get isBandwidthExceeded {
    return bandwidthGBUsed >= bandwidthGBLimit;
  }

  /// Check if can add team member
  bool get canAddTeamMember {
    if (tier == PlanTier.enterprise) return true;
    return teamMembersCount < teamMembersLimit;
  }

  /// Get remaining podcast count
  int get remainingPodcasts {
    if (tier == PlanTier.enterprise) return -1; // Unlimited
    return monthlyPodcastsLimit - monthlyPodcastsUsed;
  }

  /// Get remaining storage in GB
  double get remainingStorageGB {
    return storageGBLimit - storageGBUsed;
  }

  /// Get remaining bandwidth in GB
  double get remainingBandwidthGB {
    return bandwidthGBLimit - bandwidthGBUsed;
  }

  /// Get storage usage percentage
  double get storageUsagePercentage {
    if (storageGBLimit == 0) return 0;
    return (storageGBUsed / storageGBLimit) * 100;
  }

  /// Get bandwidth usage percentage
  double get bandwidthUsagePercentage {
    if (bandwidthGBLimit == 0) return 0;
    return (bandwidthGBUsed / bandwidthGBLimit) * 100;
  }

  /// Get podcast usage percentage
  double get podcastUsagePercentage {
    if (tier == PlanTier.enterprise) return 0; // Unlimited
    if (monthlyPodcastsLimit == 0) return 0;
    return (monthlyPodcastsUsed / monthlyPodcastsLimit) * 100;
  }

  /// Check if quota is nearly full (>80%)
  bool get isNearingLimit {
    return podcastUsagePercentage > 80 ||
        storageUsagePercentage > 80 ||
        bandwidthUsagePercentage > 80;
  }

  /// Get warning message if nearing limit
  String? get warningMessage {
    if (tier == PlanTier.enterprise) return null;

    if (podcastUsagePercentage > 90) {
      return 'You\'ve used $monthlyPodcastsUsed of $monthlyPodcastsLimit podcasts this month';
    }
    if (storageUsagePercentage > 90) {
      return 'Storage is ${storageUsagePercentage.toStringAsFixed(0)}% full';
    }
    if (bandwidthUsagePercentage > 90) {
      return 'Bandwidth is ${bandwidthUsagePercentage.toStringAsFixed(0)}% used';
    }
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'tier': tier.name,
      'monthlyPodcastsLimit': monthlyPodcastsLimit,
      'monthlyPodcastsUsed': monthlyPodcastsUsed,
      'storageGBLimit': storageGBLimit,
      'storageGBUsed': storageGBUsed,
      'bandwidthGBLimit': bandwidthGBLimit,
      'bandwidthGBUsed': bandwidthGBUsed,
      'teamMembersLimit': teamMembersLimit,
      'teamMembersCount': teamMembersCount,
      'resetDate': Timestamp.fromDate(resetDate),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  factory UserQuota.fromMap(Map<String, dynamic> map) {
    return UserQuota(
      userId: map['userId'] ?? '',
      tier: PlanTier.values.firstWhere(
        (e) => e.name == map['tier'],
        orElse: () => PlanTier.free,
      ),
      monthlyPodcastsLimit: map['monthlyPodcastsLimit'] ?? 5,
      monthlyPodcastsUsed: map['monthlyPodcastsUsed'] ?? 0,
      storageGBLimit: map['storageGBLimit'] ?? 1,
      storageGBUsed: (map['storageGBUsed'] ?? 0.0).toDouble(),
      bandwidthGBLimit: map['bandwidthGBLimit'] ?? 5,
      bandwidthGBUsed: (map['bandwidthGBUsed'] ?? 0.0).toDouble(),
      teamMembersLimit: map['teamMembersLimit'] ?? 1,
      teamMembersCount: map['teamMembersCount'] ?? 1,
      resetDate: (map['resetDate'] as Timestamp).toDate(),
      lastUpdated: (map['lastUpdated'] as Timestamp).toDate(),
    );
  }

  /// Create new quota for a user with a specific tier
  factory UserQuota.create(String userId, PlanTier tier) {
    final now = DateTime.now();
    final nextMonth = DateTime(now.year, now.month + 1, 1);

    return UserQuota(
      userId: userId,
      tier: tier,
      monthlyPodcastsLimit: tier.monthlyPodcastLimit,
      monthlyPodcastsUsed: 0,
      storageGBLimit: tier.storageGBLimit,
      storageGBUsed: 0.0,
      bandwidthGBLimit: tier.bandwidthGBLimit,
      bandwidthGBUsed: 0.0,
      teamMembersLimit: tier.teamMembersLimit,
      teamMembersCount: 1,
      resetDate: nextMonth,
      lastUpdated: now,
    );
  }

  /// Create default free tier quota
  factory UserQuota.defaultFree(String userId) {
    return UserQuota.create(userId, PlanTier.free);
  }

  /// Copy with updated values
  UserQuota copyWith({
    String? userId,
    PlanTier? tier,
    int? monthlyPodcastsLimit,
    int? monthlyPodcastsUsed,
    int? storageGBLimit,
    double? storageGBUsed,
    int? bandwidthGBLimit,
    double? bandwidthGBUsed,
    int? teamMembersLimit,
    int? teamMembersCount,
    DateTime? resetDate,
    DateTime? lastUpdated,
  }) {
    return UserQuota(
      userId: userId ?? this.userId,
      tier: tier ?? this.tier,
      monthlyPodcastsLimit: monthlyPodcastsLimit ?? this.monthlyPodcastsLimit,
      monthlyPodcastsUsed: monthlyPodcastsUsed ?? this.monthlyPodcastsUsed,
      storageGBLimit: storageGBLimit ?? this.storageGBLimit,
      storageGBUsed: storageGBUsed ?? this.storageGBUsed,
      bandwidthGBLimit: bandwidthGBLimit ?? this.bandwidthGBLimit,
      bandwidthGBUsed: bandwidthGBUsed ?? this.bandwidthGBUsed,
      teamMembersLimit: teamMembersLimit ?? this.teamMembersLimit,
      teamMembersCount: teamMembersCount ?? this.teamMembersCount,
      resetDate: resetDate ?? this.resetDate,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

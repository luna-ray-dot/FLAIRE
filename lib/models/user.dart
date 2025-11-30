import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  teacher,
  admin,
  superAdmin, // 🔐 Super Admin role for platform management
}

class User {
  User({
    required this.id,
    required this.email,
    required this.displayName,
    this.profilePhoto,
    this.phoneNumber,
    required this.createdAt,
    this.lastLoginAt,
    this.isEmailVerified = false,
    this.provider = 'email',
    required this.onboardingCompleted,
    required this.onboardingAnswers,
    required this.preferences,
    required this.statistics,
    required this.securitySettings,
    required this.additionalData,
    this.isActive = true,
    this.role = UserRole.student,
    required this.permissions,
    this.updatedAt,
    // 🆕 Account Status for COPPA compliance
    this.accountStatus = 'active',
    this.requiresParentalConsent = false,
    this.parentalConsentGiven = false,
    this.parentEmail,
    this.isChild = false,
    // 🆕 Social/Competitive System Fields
    this.username,
    List<String>? usernameHistory,
    this.usernameChangeCount = 0,
    this.usernameChangedAt,
    Map<String, int>? subjectXP,
    Map<String, int>? subjectLevels,
    this.location,
    Map<String, bool>? friendSettings,
    // 🔐 Super Admin System Fields
    this.isBlocked = false,
    this.blockedAt,
    this.blockedReason,
    this.blockedBy,
    this.isVerifiedCreator = false,
    this.verifiedCreatorAt,
    this.verifiedCreatorBy,
  })  : usernameHistory = usernameHistory ?? [],
        subjectXP = subjectXP ?? {},
        subjectLevels = subjectLevels ?? {},
        friendSettings = friendSettings ?? {'shareWeakSpots': false};

  // Getter for type-safe access to statistics
  UserStats get stats => UserStats(statistics);

  // Factory constructor to create User from Firestore document
  factory User.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      throw Exception('Document data is null');
    }
    // Add the document ID to the data
    final dataWithId = Map<String, dynamic>.from(data);
    dataWithId['id'] = doc.id;
    return User.fromMap(dataWithId);
  }

  /// Create from Map
  factory User.fromMap(Map<String, dynamic> data) {
    return User(
      id: data['id'] ?? '',
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      profilePhoto: data['profilePhoto'],
      phoneNumber: data['phoneNumber'],
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] is Timestamp
              ? (data['lastLoginAt'] as Timestamp).toDate()
              : DateTime.parse(data['lastLoginAt']))
          : null,
      isEmailVerified: data['isEmailVerified'] ?? false,
      provider: data['provider'] ?? 'email',
      onboardingCompleted: data['onboardingCompleted'] ?? false,
      onboardingAnswers:
          Map<String, dynamic>.from(data['onboardingAnswers'] ?? {}),
      preferences: Map<String, dynamic>.from(data['preferences'] ?? {}),
      statistics: Map<String, dynamic>.from(data['statistics'] ?? {}),
      securitySettings:
          Map<String, dynamic>.from(data['securitySettings'] ?? {}),
      additionalData: Map<String, dynamic>.from(data['additionalData'] ?? {}),
      isActive: data['isActive'] ?? true,
      role: UserRole.values.firstWhere(
        (role) => role.toString().split('.').last == data['role'],
        orElse: () => UserRole.student,
      ),
      permissions: List<String>.from(data['permissions'] ?? []),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] is Timestamp
              ? (data['updatedAt'] as Timestamp).toDate()
              : DateTime.parse(data['updatedAt']))
          : null,
      // 🆕 COPPA Compliance Fields
      accountStatus: data['accountStatus'] ?? 'active',
      requiresParentalConsent: data['requiresParentalConsent'] ?? false,
      parentalConsentGiven: data['parentalConsentGiven'] ?? false,
      parentEmail: data['parentEmail'],
      isChild: data['isChild'] ?? false,
      // 🆕 Social/Competitive System Fields
      username: data['username'],
      usernameHistory: List<String>.from(data['usernameHistory'] ?? []),
      usernameChangeCount: data['usernameChangeCount'] ?? 0,
      usernameChangedAt: data['usernameChangedAt'] != null
          ? (data['usernameChangedAt'] is Timestamp
              ? (data['usernameChangedAt'] as Timestamp).toDate()
              : DateTime.parse(data['usernameChangedAt']))
          : null,
      subjectXP: Map<String, int>.from(data['subjectXP'] ?? {}),
      subjectLevels: Map<String, int>.from(data['subjectLevels'] ?? {}),
      location: data['location'] != null
          ? Map<String, String>.from(data['location'])
          : null,
      friendSettings: Map<String, bool>.from(
          data['friendSettings'] ?? {'shareWeakSpots': false}),
      // 🔐 Super Admin System Fields
      isBlocked: data['isBlocked'] ?? false,
      blockedAt: data['blockedAt'] != null
          ? (data['blockedAt'] is Timestamp
              ? (data['blockedAt'] as Timestamp).toDate()
              : DateTime.parse(data['blockedAt']))
          : null,
      blockedReason: data['blockedReason'],
      blockedBy: data['blockedBy'],
      isVerifiedCreator: data['isVerifiedCreator'] ?? false,
      verifiedCreatorAt: data['verifiedCreatorAt'] != null
          ? (data['verifiedCreatorAt'] is Timestamp
              ? (data['verifiedCreatorAt'] as Timestamp).toDate()
              : DateTime.parse(data['verifiedCreatorAt']))
          : null,
      verifiedCreatorBy: data['verifiedCreatorBy'],
    );
  }
  final String id;
  final String email;
  final String displayName;
  final String? profilePhoto;
  final String? phoneNumber;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final bool isEmailVerified;
  final String provider;
  final bool onboardingCompleted;
  final Map<String, dynamic> onboardingAnswers;
  final Map<String, dynamic> preferences;
  final Map<String, dynamic> statistics;
  final Map<String, dynamic> securitySettings;
  final Map<String, dynamic> additionalData;
  final bool isActive;
  final UserRole role;
  final List<String> permissions;
  final DateTime? updatedAt;

  // 🆕 COPPA COMPLIANCE FIELDS
  /// Account status (active, pending_parental_consent, suspended, etc.)
  final String accountStatus;

  /// Whether this account requires parental consent
  final bool requiresParentalConsent;

  /// Whether parental consent has been given
  final bool parentalConsentGiven;

  /// Parent's email address (for child accounts)
  final String? parentEmail;

  /// Whether this is a child account (under 13)
  final bool isChild;

  // 🆕 SOCIAL/COMPETITIVE SYSTEM ADDITIONS
  /// Unique username for social features (3-20 chars)
  final String? username;

  /// History of previous usernames
  final List<String> usernameHistory;

  /// Number of username changes this year
  final int usernameChangeCount;

  /// Last time username was changed
  final DateTime? usernameChangedAt;

  /// Subject-specific XP tracking
  final Map<String, int> subjectXP;

  /// Subject-specific levels
  final Map<String, int> subjectLevels;

  /// User's location for regional rankings
  final Map<String, String>? location; // {country, state, city}
  /// Friend settings (e.g., weak spot sharing)
  final Map<String, bool> friendSettings;

  // 🔐 SUPER ADMIN SYSTEM FIELDS
  /// Whether user is blocked from using the app
  final bool isBlocked;

  /// When the user was blocked
  final DateTime? blockedAt;

  /// Reason for blocking
  final String? blockedReason;

  /// Admin ID who blocked this user
  final String? blockedBy;

  /// Whether user is a verified creator
  final bool isVerifiedCreator;

  /// When the user was verified as creator
  final DateTime? verifiedCreatorAt;

  /// Admin ID who verified this creator
  final String? verifiedCreatorBy;

  /// Convert to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'profilePhoto': profilePhoto,
      'phoneNumber': phoneNumber,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'isEmailVerified': isEmailVerified,
      'provider': provider,
      'onboardingCompleted': onboardingCompleted,
      'onboardingAnswers': onboardingAnswers,
      'preferences': preferences,
      'statistics': statistics,
      'securitySettings': securitySettings,
      'additionalData': additionalData,
      'isActive': isActive,
      'role': role.toString().split('.').last,
      'permissions': permissions,
      'updatedAt': updatedAt?.toIso8601String(),
      // 🆕 COPPA Compliance Fields
      'accountStatus': accountStatus,
      'requiresParentalConsent': requiresParentalConsent,
      'parentalConsentGiven': parentalConsentGiven,
      'parentEmail': parentEmail,
      'isChild': isChild,
      // 🆕 Social/Competitive System Fields
      'username': username,
      'usernameHistory': usernameHistory,
      'usernameChangeCount': usernameChangeCount,
      'usernameChangedAt': usernameChangedAt?.toIso8601String(),
      'subjectXP': subjectXP,
      'subjectLevels': subjectLevels,
      'location': location,
      'friendSettings': friendSettings,
      // 🔐 Super Admin System Fields
      'isBlocked': isBlocked,
      'blockedAt': blockedAt?.toIso8601String(),
      'blockedReason': blockedReason,
      'blockedBy': blockedBy,
      'isVerifiedCreator': isVerifiedCreator,
      'verifiedCreatorAt': verifiedCreatorAt?.toIso8601String(),
      'verifiedCreatorBy': verifiedCreatorBy,
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'profilePhoto': profilePhoto,
      'phoneNumber': phoneNumber,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt':
          lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'isEmailVerified': isEmailVerified,
      'provider': provider,
      'onboardingCompleted': onboardingCompleted,
      'onboardingAnswers': onboardingAnswers,
      'preferences': preferences,
      'statistics': statistics,
      'securitySettings': securitySettings,
      'additionalData': additionalData,
      'isActive': isActive,
      'role': role.toString().split('.').last,
      'permissions': permissions,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      // 🆕 COPPA Compliance Fields
      'accountStatus': accountStatus,
      'requiresParentalConsent': requiresParentalConsent,
      'parentalConsentGiven': parentalConsentGiven,
      'parentEmail': parentEmail,
      'isChild': isChild,
      // 🆕 Social/Competitive System Fields
      'username': username,
      'usernameHistory': usernameHistory,
      'usernameChangeCount': usernameChangeCount,
      'usernameChangedAt': usernameChangedAt != null
          ? Timestamp.fromDate(usernameChangedAt!)
          : null,
      'subjectXP': subjectXP,
      'subjectLevels': subjectLevels,
      'location': location,
      'friendSettings': friendSettings,
      // 🔐 Super Admin System Fields
      'isBlocked': isBlocked,
      'blockedAt': blockedAt != null ? Timestamp.fromDate(blockedAt!) : null,
      'blockedReason': blockedReason,
      'blockedBy': blockedBy,
      'isVerifiedCreator': isVerifiedCreator,
      'verifiedCreatorAt': verifiedCreatorAt != null
          ? Timestamp.fromDate(verifiedCreatorAt!)
          : null,
      'verifiedCreatorBy': verifiedCreatorBy,
    };
  }

  User copyWith({
    String? id,
    String? email,
    String? displayName,
    String? profilePhoto,
    String? phoneNumber,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    bool? isEmailVerified,
    String? provider,
    bool? onboardingCompleted,
    Map<String, dynamic>? onboardingAnswers,
    Map<String, dynamic>? preferences,
    Map<String, dynamic>? statistics,
    Map<String, dynamic>? securitySettings,
    Map<String, dynamic>? additionalData,
    bool? isActive,
    UserRole? role,
    List<String>? permissions,
    DateTime? updatedAt,
    // 🆕 COPPA Compliance Fields
    String? accountStatus,
    bool? requiresParentalConsent,
    bool? parentalConsentGiven,
    String? parentEmail,
    bool? isChild,
    // 🆕 Social/Competitive System Fields
    String? username,
    List<String>? usernameHistory,
    int? usernameChangeCount,
    DateTime? usernameChangedAt,
    Map<String, int>? subjectXP,
    Map<String, int>? subjectLevels,
    Map<String, String>? location,
    Map<String, bool>? friendSettings,
    // 🔐 Super Admin System Fields
    bool? isBlocked,
    DateTime? blockedAt,
    String? blockedReason,
    String? blockedBy,
    bool? isVerifiedCreator,
    DateTime? verifiedCreatorAt,
    String? verifiedCreatorBy,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      provider: provider ?? this.provider,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      onboardingAnswers: onboardingAnswers ?? this.onboardingAnswers,
      preferences: preferences ?? this.preferences,
      statistics: statistics ?? this.statistics,
      securitySettings: securitySettings ?? this.securitySettings,
      additionalData: additionalData ?? this.additionalData,
      isActive: isActive ?? this.isActive,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      updatedAt: updatedAt ?? this.updatedAt,
      // 🆕 COPPA Compliance Fields
      accountStatus: accountStatus ?? this.accountStatus,
      requiresParentalConsent:
          requiresParentalConsent ?? this.requiresParentalConsent,
      parentalConsentGiven: parentalConsentGiven ?? this.parentalConsentGiven,
      parentEmail: parentEmail ?? this.parentEmail,
      isChild: isChild ?? this.isChild,
      // 🆕 Social/Competitive System Fields
      username: username ?? this.username,
      usernameHistory: usernameHistory ?? this.usernameHistory,
      usernameChangeCount: usernameChangeCount ?? this.usernameChangeCount,
      usernameChangedAt: usernameChangedAt ?? this.usernameChangedAt,
      subjectXP: subjectXP ?? this.subjectXP,
      subjectLevels: subjectLevels ?? this.subjectLevels,
      location: location ?? this.location,
      friendSettings: friendSettings ?? this.friendSettings,
      // 🔐 Super Admin System Fields
      isBlocked: isBlocked ?? this.isBlocked,
      blockedAt: blockedAt ?? this.blockedAt,
      blockedReason: blockedReason ?? this.blockedReason,
      blockedBy: blockedBy ?? this.blockedBy,
      isVerifiedCreator: isVerifiedCreator ?? this.isVerifiedCreator,
      verifiedCreatorAt: verifiedCreatorAt ?? this.verifiedCreatorAt,
      verifiedCreatorBy: verifiedCreatorBy ?? this.verifiedCreatorBy,
    );
  }
}

/// Helper class to provide type-safe access to user statistics
class UserStats {
  final Map<String, dynamic> _data;

  UserStats(this._data);

  int get totalSessions => _data['totalSessions'] as int? ?? 0;
  int get totalStudyTime => _data['totalStudyTime'] as int? ?? 0;
  int get totalStudySessions =>
      _data['totalSessions'] as int? ?? 0; // Alias for compatibility
  double get averageAccuracy =>
      (_data['averageAccuracy'] as num?)?.toDouble() ?? 0.0;
  int get totalCards => _data['totalCards'] as int? ?? 0;
  int get totalCorrect => _data['totalCorrect'] as int? ?? 0;
  int get totalFailed => _data['totalFailed'] as int? ?? 0;
  int get uniqueFailedTopics => _data['uniqueFailedTopics'] as int? ?? 0;
  int get currentStreak => _data['studyStreak'] as int? ?? 0;
  int get longestStreak => _data['longestStreak'] as int? ?? 0;
  DateTime? get lastStudyDate {
    final date = _data['lastStudyDate'];
    if (date == null) return null;
    if (date is Timestamp) return date.toDate();
    if (date is DateTime) return date;
    return null;
  }
}

/// Username validation helpers
class UsernameValidator {
  static const int minLength = 3;
  static const int maxLength = 20;
  static const int maxChangesPerYear = 3;

  /// Validate username format
  static String? validateFormat(String? username) {
    if (username == null || username.isEmpty) {
      return 'Username is required';
    }

    if (username.length < minLength) {
      return 'Username must be at least $minLength characters';
    }

    if (username.length > maxLength) {
      return 'Username must be at most $maxLength characters';
    }

    // Only allow alphanumeric and underscores
    final regex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!regex.hasMatch(username)) {
      return 'Username can only contain letters, numbers, and underscores';
    }

    // Can't start with number
    if (RegExp(r'^[0-9]').hasMatch(username)) {
      return 'Username cannot start with a number';
    }

    // Check for profanity (basic list)
    final profanityList = ['fuck', 'shit', 'damn', 'ass', 'bitch'];
    final lowerUsername = username.toLowerCase();
    for (final word in profanityList) {
      if (lowerUsername.contains(word)) {
        return 'Username contains inappropriate language';
      }
    }

    return null; // Valid
  }

  /// Check if user can change username (max 3 times per year)
  static bool canChangeUsername(User user) {
    final now = DateTime.now();
    final oneYearAgo = now.subtract(const Duration(days: 365));

    // If never changed or last change was over a year ago, can change
    if (user.usernameChangedAt == null ||
        user.usernameChangedAt!.isBefore(oneYearAgo)) {
      return true;
    }

    // Check if under limit
    return user.usernameChangeCount < maxChangesPerYear;
  }

  /// Get remaining username changes this year
  static int getRemainingChanges(User user) {
    if (!canChangeUsername(user)) return 0;

    final now = DateTime.now();
    final oneYearAgo = now.subtract(const Duration(days: 365));

    if (user.usernameChangedAt == null ||
        user.usernameChangedAt!.isBefore(oneYearAgo)) {
      return maxChangesPerYear;
    }

    return maxChangesPerYear - user.usernameChangeCount;
  }
}

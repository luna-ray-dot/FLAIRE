import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  teacher,
  admin,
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
  });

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

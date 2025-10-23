import 'package:cloud_firestore/cloud_firestore.dart';

enum StudyBuddyStatus {
  active,
  inactive,
  paused,
}

enum StudySessionType {
  individual,
  collaborative,
  competitive,
}

class StudyBuddy {

  StudyBuddy({
    required this.id,
    required this.userId,
    required this.buddyId,
    required this.buddyDisplayName,
    this.buddyProfilePhotoUrl,
    required this.status,
    required this.createdAt,
    this.lastStudySessionAt,
    this.totalStudySessions = 0,
    this.totalStudyTimeMinutes = 0,
    this.sharedSubjects = const [],
    this.preferredSessionType = StudySessionType.collaborative,
    this.studyGoals,
    this.notes,
    this.compatibilityScore = 0.0,
    this.studyPreferences = const {},
  });

  factory StudyBuddy.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudyBuddy(
      id: doc.id,
      userId: data['userId'] ?? '',
      buddyId: data['buddyId'] ?? '',
      buddyDisplayName: data['buddyDisplayName'] ?? '',
      buddyProfilePhotoUrl: data['buddyProfilePhotoUrl'],
      status: StudyBuddyStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => StudyBuddyStatus.active,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastStudySessionAt: data['lastStudySessionAt'] != null ? (data['lastStudySessionAt'] as Timestamp).toDate() : null,
      totalStudySessions: data['totalStudySessions'] ?? 0,
      totalStudyTimeMinutes: data['totalStudyTimeMinutes'] ?? 0,
      sharedSubjects: List<String>.from(data['sharedSubjects'] ?? []),
      preferredSessionType: StudySessionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['preferredSessionType'],
        orElse: () => StudySessionType.collaborative,
      ),
      studyGoals: data['studyGoals'],
      notes: data['notes'],
      compatibilityScore: (data['compatibilityScore'] ?? 0.0).toDouble(),
      studyPreferences: Map<String, dynamic>.from(data['studyPreferences'] ?? {}),
    );
  }
  final String id;
  final String userId;
  final String buddyId;
  final String buddyDisplayName;
  final String? buddyProfilePhotoUrl;
  final StudyBuddyStatus status;
  final DateTime createdAt;
  final DateTime? lastStudySessionAt;
  final int totalStudySessions;
  final int totalStudyTimeMinutes;
  final List<String> sharedSubjects;
  final StudySessionType preferredSessionType;
  final String? studyGoals;
  final String? notes;
  final double compatibilityScore;
  final Map<String, dynamic> studyPreferences;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'buddyId': buddyId,
      'buddyDisplayName': buddyDisplayName,
      'buddyProfilePhotoUrl': buddyProfilePhotoUrl,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastStudySessionAt': lastStudySessionAt != null ? Timestamp.fromDate(lastStudySessionAt!) : null,
      'totalStudySessions': totalStudySessions,
      'totalStudyTimeMinutes': totalStudyTimeMinutes,
      'sharedSubjects': sharedSubjects,
      'preferredSessionType': preferredSessionType.toString().split('.').last,
      'studyGoals': studyGoals,
      'notes': notes,
      'compatibilityScore': compatibilityScore,
      'studyPreferences': studyPreferences,
    };
  }

  StudyBuddy copyWith({
    String? id,
    String? userId,
    String? buddyId,
    String? buddyDisplayName,
    String? buddyProfilePhotoUrl,
    StudyBuddyStatus? status,
    DateTime? createdAt,
    DateTime? lastStudySessionAt,
    int? totalStudySessions,
    int? totalStudyTimeMinutes,
    List<String>? sharedSubjects,
    StudySessionType? preferredSessionType,
    String? studyGoals,
    String? notes,
    double? compatibilityScore,
    Map<String, dynamic>? studyPreferences,
  }) {
    return StudyBuddy(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      buddyId: buddyId ?? this.buddyId,
      buddyDisplayName: buddyDisplayName ?? this.buddyDisplayName,
      buddyProfilePhotoUrl: buddyProfilePhotoUrl ?? this.buddyProfilePhotoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      lastStudySessionAt: lastStudySessionAt ?? this.lastStudySessionAt,
      totalStudySessions: totalStudySessions ?? this.totalStudySessions,
      totalStudyTimeMinutes: totalStudyTimeMinutes ?? this.totalStudyTimeMinutes,
      sharedSubjects: sharedSubjects ?? this.sharedSubjects,
      preferredSessionType: preferredSessionType ?? this.preferredSessionType,
      studyGoals: studyGoals ?? this.studyGoals,
      notes: notes ?? this.notes,
      compatibilityScore: compatibilityScore ?? this.compatibilityScore,
      studyPreferences: studyPreferences ?? this.studyPreferences,
    );
  }
}

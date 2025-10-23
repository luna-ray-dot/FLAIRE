import 'package:cloud_firestore/cloud_firestore.dart';

/// Student profile model for storing learning preferences and progress
class StudentProfile {

  StudentProfile({
    required this.id,
    required this.userId,
    required this.learningStyle,
    required this.learningSpeed,
    required this.studyGoal,
    required this.availableHours,
    required this.preferredStudyTime,
    required this.sessionDuration,
    required this.breakDuration,
    required this.weakestSubjects,
    required this.strengths,
    required this.motivationType,
    required this.difficultyPreference,
    required this.studyHabits,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from Firestore document
  factory StudentProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudentProfile(
      id: doc.id,
      userId: data['userId'] ?? '',
      learningStyle: data['learningStyle'] ?? 'visual',
      learningSpeed: data['learningSpeed'] ?? 'medium',
      studyGoal: data['studyGoal'] ?? 'improve_grades',
      availableHours: Map<String, int>.from(data['availableHours'] ?? {}),
      preferredStudyTime: data['preferredStudyTime'] ?? 'evening',
      sessionDuration: data['sessionDuration'] ?? 25,
      breakDuration: data['breakDuration'] ?? 5,
      weakestSubjects: List<String>.from(data['weakestSubjects'] ?? []),
      strengths: List<String>.from(data['strengths'] ?? []),
      motivationType: data['motivationType'] ?? 'achievement',
      difficultyPreference: data['difficultyPreference'] ?? 'moderate',
      studyHabits: Map<String, bool>.from(data['studyHabits'] ?? {}),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final String learningStyle;
  final String learningSpeed;
  final String studyGoal;
  final Map<String, int> availableHours;
  final String preferredStudyTime;
  final int sessionDuration;
  final int breakDuration;
  final List<String> weakestSubjects;
  final List<String> strengths;
  final String motivationType;
  final String difficultyPreference;
  final Map<String, bool> studyHabits;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'learningStyle': learningStyle,
      'learningSpeed': learningSpeed,
      'studyGoal': studyGoal,
      'availableHours': availableHours,
      'preferredStudyTime': preferredStudyTime,
      'sessionDuration': sessionDuration,
      'breakDuration': breakDuration,
      'weakestSubjects': weakestSubjects,
      'strengths': strengths,
      'motivationType': motivationType,
      'difficultyPreference': difficultyPreference,
      'studyHabits': studyHabits,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  StudentProfile copyWith({
    String? id,
    String? userId,
    String? learningStyle,
    String? learningSpeed,
    String? studyGoal,
    Map<String, int>? availableHours,
    String? preferredStudyTime,
    int? sessionDuration,
    int? breakDuration,
    List<String>? weakestSubjects,
    List<String>? strengths,
    String? motivationType,
    String? difficultyPreference,
    Map<String, bool>? studyHabits,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudentProfile(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      learningStyle: learningStyle ?? this.learningStyle,
      learningSpeed: learningSpeed ?? this.learningSpeed,
      studyGoal: studyGoal ?? this.studyGoal,
      availableHours: availableHours ?? this.availableHours,
      preferredStudyTime: preferredStudyTime ?? this.preferredStudyTime,
      sessionDuration: sessionDuration ?? this.sessionDuration,
      breakDuration: breakDuration ?? this.breakDuration,
      weakestSubjects: weakestSubjects ?? this.weakestSubjects,
      strengths: strengths ?? this.strengths,
      motivationType: motivationType ?? this.motivationType,
      difficultyPreference: difficultyPreference ?? this.difficultyPreference,
      studyHabits: studyHabits ?? this.studyHabits,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'StudentProfile(id: $id, userId: $userId, learningStyle: $learningStyle, studyGoal: $studyGoal)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudentProfile &&
        other.id == id &&
        other.userId == userId &&
        other.learningStyle == learningStyle &&
        other.studyGoal == studyGoal;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        learningStyle.hashCode ^
        studyGoal.hashCode;
  }
}

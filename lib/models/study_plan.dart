import 'package:cloud_firestore/cloud_firestore.dart';

class StudyPlan {
  StudyPlan({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    required this.studyDuration,
    required this.sessionLength,
    required this.breakLength,
    required this.difficulty,
    required this.learningStyle,
    required this.subjects,
    required this.goals,
    required this.includeWeekends,
    required this.adaptiveDifficulty,
    required this.spacedRepetition,
    required this.createdAt,
    required this.isActive,
  });

  factory StudyPlan.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudyPlan(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      description: data['description'],
      studyDuration: (data['studyDuration'] ?? 0) as int,
      sessionLength: (data['sessionLength'] ?? 0) as int,
      breakLength: (data['breakLength'] ?? 0) as int,
      difficulty: data['difficulty'] ?? 'medium',
      learningStyle: data['learningStyle'] ?? 'mixed',
      subjects: List<String>.from(data['subjects'] ?? const <String>[]),
      goals: List<String>.from(data['goals'] ?? const <String>[]),
      includeWeekends: (data['includeWeekends'] ?? true) as bool,
      adaptiveDifficulty: (data['adaptiveDifficulty'] ?? true) as bool,
      spacedRepetition: (data['spacedRepetition'] ?? true) as bool,
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse('${data['createdAt']}') ?? DateTime.now(),
      isActive: (data['isActive'] ?? true) as bool,
    );
  }

  final String id;
  final String userId;
  final String name;
  final String? description;
  final int studyDuration;
  final int sessionLength;
  final int breakLength;
  final String difficulty;
  final String learningStyle;
  final List<String> subjects;
  final List<String> goals;
  final bool includeWeekends;
  final bool adaptiveDifficulty;
  final bool spacedRepetition;
  final DateTime createdAt;
  final bool isActive;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'name': name,
      'description': description,
      'studyDuration': studyDuration,
      'sessionLength': sessionLength,
      'breakLength': breakLength,
      'difficulty': difficulty,
      'learningStyle': learningStyle,
      'subjects': subjects,
      'goals': goals,
      'includeWeekends': includeWeekends,
      'adaptiveDifficulty': adaptiveDifficulty,
      'spacedRepetition': spacedRepetition,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
    };
  }

  StudyPlan copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    int? studyDuration,
    int? sessionLength,
    int? breakLength,
    String? difficulty,
    String? learningStyle,
    List<String>? subjects,
    List<String>? goals,
    bool? includeWeekends,
    bool? adaptiveDifficulty,
    bool? spacedRepetition,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return StudyPlan(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      studyDuration: studyDuration ?? this.studyDuration,
      sessionLength: sessionLength ?? this.sessionLength,
      breakLength: breakLength ?? this.breakLength,
      difficulty: difficulty ?? this.difficulty,
      learningStyle: learningStyle ?? this.learningStyle,
      subjects: subjects ?? this.subjects,
      goals: goals ?? this.goals,
      includeWeekends: includeWeekends ?? this.includeWeekends,
      adaptiveDifficulty: adaptiveDifficulty ?? this.adaptiveDifficulty,
      spacedRepetition: spacedRepetition ?? this.spacedRepetition,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}

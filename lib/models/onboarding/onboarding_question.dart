/// Onboarding question model for personalized learning profile creation
class OnboardingQuestion {
  final int id;
  final String question;
  final QuestionType type;
  final List<String>? options;
  final double? minValue;
  final double? maxValue;
  final double? defaultValue;
  final String? hint;

  OnboardingQuestion({
    required this.id,
    required this.question,
    required this.type,
    this.options,
    this.minValue,
    this.maxValue,
    this.defaultValue,
    this.hint,
  });
}

/// Types of questions in the onboarding flow
enum QuestionType {
  multiSelect,
  singleSelect,
  slider,
  text,
  duration,
  timeOfDay,
}

/// Learning profile created from onboarding responses
class LearningProfile {
  final int focusDuration; // minutes
  final String learningStyle;
  final String preferredStudyTime;
  final String academicLevel;
  final List<String> goals;
  final Map<String, dynamic> studyPreferences;
  final int optimalSessionLength; // minutes
  final List<String> subjects;
  final DateTime createdAt;

  LearningProfile({
    required this.focusDuration,
    required this.learningStyle,
    required this.preferredStudyTime,
    required this.academicLevel,
    required this.goals,
    required this.studyPreferences,
    required this.optimalSessionLength,
    required this.subjects,
    required this.createdAt,
  });

  factory LearningProfile.fromJson(Map<String, dynamic> json) {
    return LearningProfile(
      focusDuration: json['focusDuration'] as int,
      learningStyle: json['learningStyle'] as String,
      preferredStudyTime: json['preferredStudyTime'] as String,
      academicLevel: json['academicLevel'] as String,
      goals: List<String>.from(json['goals'] as List),
      studyPreferences: json['studyPreferences'] as Map<String, dynamic>,
      optimalSessionLength: json['optimalSessionLength'] as int,
      subjects: List<String>.from(json['subjects'] as List),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'focusDuration': focusDuration,
      'learningStyle': learningStyle,
      'preferredStudyTime': preferredStudyTime,
      'academicLevel': academicLevel,
      'goals': goals,
      'studyPreferences': studyPreferences,
      'optimalSessionLength': optimalSessionLength,
      'subjects': subjects,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

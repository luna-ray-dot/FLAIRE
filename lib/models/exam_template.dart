import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flaire/models/exam.dart';

/// Represents a reusable exam template in the library
/// Teachers can create, duplicate, and reuse templates for consistent exam creation
class ExamTemplate {
  final String id;
  final String title;
  final String description;
  final String subject;
  final String difficultyLevel; // 'easy', 'medium', 'hard'
  final int duration; // in minutes
  final int totalPoints;
  final List<ExamQuestion> questions;
  final Map<String, dynamic> proctoringSettings; // Proctoring configuration
  final Map<String, dynamic> gradingRubric; // AI grading preferences
  final List<String> tags; // For search and filtering
  final String createdBy; // Teacher user ID
  final DateTime createdAt;
  final DateTime updatedAt;
  final int usageCount; // How many times this template has been used
  final bool isPublic; // Whether other teachers can see/use this template
  final bool isArchived; // Soft delete

  ExamTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.subject,
    required this.difficultyLevel,
    required this.duration,
    required this.totalPoints,
    required this.questions,
    required this.proctoringSettings,
    required this.gradingRubric,
    required this.tags,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.usageCount = 0,
    this.isPublic = false,
    this.isArchived = false,
  });

  /// Create a copy of this template with updated fields
  ExamTemplate copyWith({
    String? id,
    String? title,
    String? description,
    String? subject,
    String? difficultyLevel,
    int? duration,
    int? totalPoints,
    List<ExamQuestion>? questions,
    Map<String, dynamic>? proctoringSettings,
    Map<String, dynamic>? gradingRubric,
    List<String>? tags,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? usageCount,
    bool? isPublic,
    bool? isArchived,
  }) {
    return ExamTemplate(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      duration: duration ?? this.duration,
      totalPoints: totalPoints ?? this.totalPoints,
      questions: questions ?? this.questions,
      proctoringSettings: proctoringSettings ?? this.proctoringSettings,
      gradingRubric: gradingRubric ?? this.gradingRubric,
      tags: tags ?? this.tags,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      usageCount: usageCount ?? this.usageCount,
      isPublic: isPublic ?? this.isPublic,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  /// Convert template to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'subject': subject,
      'difficultyLevel': difficultyLevel,
      'duration': duration,
      'totalPoints': totalPoints,
      'questions': questions.map((q) => q.toMap()).toList(),
      'proctoringSettings': proctoringSettings,
      'gradingRubric': gradingRubric,
      'tags': tags,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'usageCount': usageCount,
      'isPublic': isPublic,
      'isArchived': isArchived,
    };
  }

  /// Create template from Firestore document
  factory ExamTemplate.fromMap(Map<String, dynamic> map) {
    return ExamTemplate(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      subject: map['subject'] as String,
      difficultyLevel: map['difficultyLevel'] as String,
      duration: map['duration'] as int,
      totalPoints: map['totalPoints'] as int,
      questions: (map['questions'] as List<dynamic>)
          .map((q) => ExamQuestion.fromMap(q as Map<String, dynamic>))
          .toList(),
      proctoringSettings:
          map['proctoringSettings'] as Map<String, dynamic>? ?? {},
      gradingRubric: map['gradingRubric'] as Map<String, dynamic>? ?? {},
      tags: List<String>.from(map['tags'] as List<dynamic>? ?? []),
      createdBy: map['createdBy'] as String,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      usageCount: map['usageCount'] as int? ?? 0,
      isPublic: map['isPublic'] as bool? ?? false,
      isArchived: map['isArchived'] as bool? ?? false,
    );
  }

  /// Create template from Firestore document snapshot
  factory ExamTemplate.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExamTemplate.fromMap({...data, 'id': doc.id});
  }

  /// Get a summary of the template for display in lists
  String getSummary() {
    return '$subject • ${questions.length} questions • $duration min • $difficultyLevel';
  }

  /// Get detailed statistics about question types
  Map<String, int> getQuestionTypeDistribution() {
    final distribution = <String, int>{};
    for (final question in questions) {
      distribution[question.type] = (distribution[question.type] ?? 0) + 1;
    }
    return distribution;
  }

  /// Check if template matches search query
  bool matchesSearch(String query) {
    final lowerQuery = query.toLowerCase();
    return title.toLowerCase().contains(lowerQuery) ||
        description.toLowerCase().contains(lowerQuery) ||
        subject.toLowerCase().contains(lowerQuery) ||
        tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
  }

  /// Check if template matches filters
  bool matchesFilters({
    String? subject,
    String? difficulty,
    List<String>? tags,
  }) {
    if (subject != null && this.subject != subject) return false;
    if (difficulty != null && difficultyLevel != difficulty) return false;
    if (tags != null && tags.isNotEmpty) {
      if (!tags.any((tag) => this.tags.contains(tag))) return false;
    }
    return true;
  }

  /// Duplicate this template with a new ID and reset usage count
  ExamTemplate duplicate({required String newTitle}) {
    return ExamTemplate(
      id: '', // Will be assigned by Firestore
      title: newTitle,
      description: description,
      subject: subject,
      difficultyLevel: difficultyLevel,
      duration: duration,
      totalPoints: totalPoints,
      questions: questions.map((q) => q.copyWith()).toList(),
      proctoringSettings: Map.from(proctoringSettings),
      gradingRubric: Map.from(gradingRubric),
      tags: List.from(tags),
      createdBy: createdBy,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      usageCount: 0,
      isPublic: isPublic,
      isArchived: false,
    );
  }

  /// Increment usage count when template is used to create an exam
  ExamTemplate incrementUsage() {
    return copyWith(
      usageCount: usageCount + 1,
      updatedAt: DateTime.now(),
    );
  }

  /// Archive this template (soft delete)
  ExamTemplate archive() {
    return copyWith(
      isArchived: true,
      updatedAt: DateTime.now(),
    );
  }

  /// Restore archived template
  ExamTemplate restore() {
    return copyWith(
      isArchived: false,
      updatedAt: DateTime.now(),
    );
  }

  /// Get difficulty color for UI
  String getDifficultyColor() {
    switch (difficultyLevel.toLowerCase()) {
      case 'easy':
        return '#4CAF50'; // Green
      case 'medium':
        return '#FF9800'; // Orange
      case 'hard':
        return '#F44336'; // Red
      default:
        return '#9E9E9E'; // Gray
    }
  }

  /// Get difficulty emoji for UI
  String getDifficultyEmoji() {
    switch (difficultyLevel.toLowerCase()) {
      case 'easy':
        return '😊';
      case 'medium':
        return '🤔';
      case 'hard':
        return '😰';
      default:
        return '📝';
    }
  }

  @override
  String toString() {
    return 'ExamTemplate(id: $id, title: $title, subject: $subject, '
        'difficulty: $difficultyLevel, questions: ${questions.length}, '
        'usageCount: $usageCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExamTemplate && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Helper class for template statistics and analytics
class ExamTemplateStats {
  final int totalTemplates;
  final int activeTemplates;
  final int archivedTemplates;
  final Map<String, int> templatesBySubject;
  final Map<String, int> templatesByDifficulty;
  final ExamTemplate? mostUsedTemplate;
  final double averageQuestionsPerTemplate;
  final double averageDurationMinutes;

  ExamTemplateStats({
    required this.totalTemplates,
    required this.activeTemplates,
    required this.archivedTemplates,
    required this.templatesBySubject,
    required this.templatesByDifficulty,
    this.mostUsedTemplate,
    required this.averageQuestionsPerTemplate,
    required this.averageDurationMinutes,
  });

  /// Calculate stats from a list of templates
  factory ExamTemplateStats.fromTemplates(List<ExamTemplate> templates) {
    final active = templates.where((t) => !t.isArchived).toList();
    final archived = templates.where((t) => t.isArchived).toList();

    final subjectDistribution = <String, int>{};
    final difficultyDistribution = <String, int>{};
    int totalQuestions = 0;
    int totalDuration = 0;

    for (final template in templates) {
      subjectDistribution[template.subject] =
          (subjectDistribution[template.subject] ?? 0) + 1;
      difficultyDistribution[template.difficultyLevel] =
          (difficultyDistribution[template.difficultyLevel] ?? 0) + 1;
      totalQuestions += template.questions.length;
      totalDuration += template.duration;
    }

    final mostUsed = templates.isNotEmpty
        ? templates.reduce((a, b) => a.usageCount > b.usageCount ? a : b)
        : null;

    return ExamTemplateStats(
      totalTemplates: templates.length,
      activeTemplates: active.length,
      archivedTemplates: archived.length,
      templatesBySubject: subjectDistribution,
      templatesByDifficulty: difficultyDistribution,
      mostUsedTemplate: mostUsed,
      averageQuestionsPerTemplate:
          templates.isEmpty ? 0 : totalQuestions / templates.length,
      averageDurationMinutes:
          templates.isEmpty ? 0 : totalDuration / templates.length,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalTemplates': totalTemplates,
      'activeTemplates': activeTemplates,
      'archivedTemplates': archivedTemplates,
      'templatesBySubject': templatesBySubject,
      'templatesByDifficulty': templatesByDifficulty,
      'mostUsedTemplateId': mostUsedTemplate?.id,
      'averageQuestionsPerTemplate': averageQuestionsPerTemplate,
      'averageDurationMinutes': averageDurationMinutes,
    };
  }
}

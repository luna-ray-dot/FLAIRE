import 'package:cloud_firestore/cloud_firestore.dart';

enum GoalType {
  daily,
  weekly,
  monthly,
  custom,
}

enum GoalStatus {
  active,
  completed,
  paused,
  cancelled,
}

enum GoalCategory {
  studyTime,
  flashcards,
  battles,
  subjects,
  streaks,
  custom,
}

class StudyGoal { // For recurring goals

  StudyGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.type,
    required this.category,
    required this.status,
    required this.targetValue,
    required this.currentValue,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.updatedAt,
    this.metadata,
    this.tags,
    this.isRecurring = false,
    this.parentGoalId,
  });

  factory StudyGoal.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudyGoal(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      type: GoalType.values.firstWhere(
        (e) => e.toString() == data['type'],
        orElse: () => GoalType.daily,
      ),
      category: GoalCategory.values.firstWhere(
        (e) => e.toString() == data['category'],
        orElse: () => GoalCategory.studyTime,
      ),
      status: GoalStatus.values.firstWhere(
        (e) => e.toString() == data['status'],
        orElse: () => GoalStatus.active,
      ),
      targetValue: data['targetValue'] ?? 0,
      currentValue: data['currentValue'] ?? 0,
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: data['metadata'],
      tags: List<String>.from(data['tags'] ?? []),
      isRecurring: data['isRecurring'] ?? false,
      parentGoalId: data['parentGoalId'],
    );
  }

  factory StudyGoal.fromMap(Map<String, dynamic> data) {
    return StudyGoal(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      type: GoalType.values.firstWhere(
        (e) => e.toString() == data['type'],
        orElse: () => GoalType.daily,
      ),
      category: GoalCategory.values.firstWhere(
        (e) => e.toString() == data['category'],
        orElse: () => GoalCategory.studyTime,
      ),
      status: GoalStatus.values.firstWhere(
        (e) => e.toString() == data['status'],
        orElse: () => GoalStatus.active,
      ),
      targetValue: data['targetValue'] ?? 0,
      currentValue: data['currentValue'] ?? 0,
      startDate: data['startDate'] is Timestamp 
          ? (data['startDate'] as Timestamp).toDate()
          : DateTime.parse(data['startDate'] ?? DateTime.now().toIso8601String()),
      endDate: data['endDate'] is Timestamp 
          ? (data['endDate'] as Timestamp).toDate()
          : DateTime.parse(data['endDate'] ?? DateTime.now().toIso8601String()),
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.parse(data['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: data['updatedAt'] is Timestamp 
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.parse(data['updatedAt'] ?? DateTime.now().toIso8601String()),
      metadata: data['metadata'],
      tags: List<String>.from(data['tags'] ?? []),
      isRecurring: data['isRecurring'] ?? false,
      parentGoalId: data['parentGoalId'],
    );
  }
  final String id;
  final String userId;
  final String title;
  final String description;
  final GoalType type;
  final GoalCategory category;
  final GoalStatus status;
  final int targetValue;
  final int currentValue;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? metadata;
  final List<String>? tags;
  final bool isRecurring;
  final String? parentGoalId;

  double get progressPercentage {
    if (targetValue == 0) return 0.0;
    return (currentValue / targetValue * 100).clamp(0.0, 100.0);
  }

  bool get isCompleted => status == GoalStatus.completed || currentValue >= targetValue;
  bool get isActive => status == GoalStatus.active;
  bool get isOverdue => DateTime.now().isAfter(endDate) && !isCompleted;

  int get daysRemaining {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays;
  }

  int get daysElapsed {
    final now = DateTime.now();
    if (now.isBefore(startDate)) return 0;
    return now.difference(startDate).inDays + 1;
  }

  int get totalDays {
    return endDate.difference(startDate).inDays + 1;
  }

  double get dailyTarget {
    if (totalDays == 0) return 0.0;
    return targetValue / totalDays;
  }

  double get currentDailyAverage {
    if (daysElapsed == 0) return 0.0;
    return currentValue / daysElapsed;
  }

  StudyGoal copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    GoalType? type,
    GoalCategory? category,
    GoalStatus? status,
    int? targetValue,
    int? currentValue,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
    List<String>? tags,
    bool? isRecurring,
    String? parentGoalId,
  }) {
    return StudyGoal(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      category: category ?? this.category,
      status: status ?? this.status,
      targetValue: targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
      tags: tags ?? this.tags,
      isRecurring: isRecurring ?? this.isRecurring,
      parentGoalId: parentGoalId ?? this.parentGoalId,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'type': type.toString(),
      'category': category.toString(),
      'status': status.toString(),
      'targetValue': targetValue,
      'currentValue': currentValue,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'metadata': metadata,
      'tags': tags,
      'isRecurring': isRecurring,
      'parentGoalId': parentGoalId,
    };
  }
}

extension StudyGoalExtension on StudyGoal {
  String get unit {
    switch (category) {
      case GoalCategory.studyTime:
        return 'minutes';
      case GoalCategory.flashcards:
        return 'cards';
      case GoalCategory.battles:
        return 'battles';
      case GoalCategory.subjects:
        return 'subjects';
      case GoalCategory.streaks:
        return 'days';
      case GoalCategory.custom:
        return 'units';
    }
  }
}

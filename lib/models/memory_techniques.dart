import 'package:cloud_firestore/cloud_firestore.dart';

/// Spaced repetition item model
class SpacedRepetitionItem {

  SpacedRepetitionItem({
    required this.id,
    required this.content,
    required this.answer,
    required this.category,
    this.notes,
    required this.interval,
    required this.repetitions,
    required this.easeFactor,
    required this.nextReview,
    required this.createdAt,
    this.lastReviewed,
  });

  factory SpacedRepetitionItem.fromJson(Map<String, dynamic> json) {
    return SpacedRepetitionItem(
      id: json['id'] ?? '',
      content: json['content'] ?? '',
      answer: json['answer'] ?? '',
      category: json['category'] ?? '',
      notes: json['notes'],
      interval: json['interval'] ?? 1,
      repetitions: json['repetitions'] ?? 0,
      easeFactor: (json['easeFactor'] ?? 2.5).toDouble(),
      nextReview: json['nextReview'] != null 
          ? (json['nextReview'] as Timestamp).toDate() 
          : DateTime.now().add(const Duration(days: 1)),
      createdAt: json['createdAt'] != null 
          ? (json['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      lastReviewed: json['lastReviewed'] != null 
          ? (json['lastReviewed'] as Timestamp).toDate() 
          : null,
    );
  }
  final String id;
  final String content;
  final String answer;
  final String category;
  final String? notes;
  final int interval; // days
  final int repetitions;
  final double easeFactor;
  final DateTime nextReview;
  final DateTime createdAt;
  final DateTime? lastReviewed;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'answer': answer,
      'category': category,
      'notes': notes,
      'interval': interval,
      'repetitions': repetitions,
      'easeFactor': easeFactor,
      'nextReview': Timestamp.fromDate(nextReview),
      'createdAt': Timestamp.fromDate(createdAt),
      'lastReviewed': lastReviewed != null ? Timestamp.fromDate(lastReviewed!) : null,
    };
  }
}

/// Active recall session model
class ActiveRecallSession {

  ActiveRecallSession({
    required this.id,
    required this.title,
    required this.topics,
    required this.duration,
    required this.startTime,
    this.endTime,
    required this.isCompleted,
    required this.questions,
    required this.answers,
    required this.score,
    required this.createdAt,
  });

  factory ActiveRecallSession.fromJson(Map<String, dynamic> json) {
    return ActiveRecallSession(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      topics: List<String>.from(json['topics'] ?? []),
      duration: json['duration'] ?? 30,
      startTime: json['startTime'] != null 
          ? (json['startTime'] as Timestamp).toDate() 
          : DateTime.now(),
      endTime: json['endTime'] != null 
          ? (json['endTime'] as Timestamp).toDate() 
          : null,
      isCompleted: json['isCompleted'] ?? false,
      questions: List<String>.from(json['questions'] ?? []),
      answers: List<String>.from(json['answers'] ?? []),
      score: json['score'] ?? 0,
      createdAt: json['createdAt'] != null 
          ? (json['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final List<String> topics;
  final int duration; // minutes
  final DateTime startTime;
  final DateTime? endTime;
  final bool isCompleted;
  final List<String> questions;
  final List<String> answers;
  final int score;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'topics': topics,
      'duration': duration,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'isCompleted': isCompleted,
      'questions': questions,
      'answers': answers,
      'score': score,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// Memory palace model
class MemoryPalace {

  MemoryPalace({
    required this.id,
    required this.name,
    required this.description,
    required this.locations,
    required this.createdAt,
    this.lastUsed,
  });

  factory MemoryPalace.fromJson(Map<String, dynamic> json) {
    return MemoryPalace(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      locations: (json['locations'] as List<dynamic>?)
          ?.map((location) => MemoryLocation.fromJson(location))
          .toList() ?? [],
      createdAt: json['createdAt'] != null 
          ? (json['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      lastUsed: json['lastUsed'] != null 
          ? (json['lastUsed'] as Timestamp).toDate() 
          : null,
    );
  }
  final String id;
  final String name;
  final String description;
  final List<MemoryLocation> locations;
  final DateTime createdAt;
  final DateTime? lastUsed;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'locations': locations.map((l) => l.toJson()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUsed': lastUsed != null ? Timestamp.fromDate(lastUsed!) : null,
    };
  }
}

/// Memory location model
class MemoryLocation {

  MemoryLocation({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
    required this.associations,
    required this.order,
  });

  factory MemoryLocation.fromJson(Map<String, dynamic> json) {
    return MemoryLocation(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'],
      associations: List<String>.from(json['associations'] ?? []),
      order: json['order'] ?? 0,
    );
  }
  final String id;
  final String name;
  final String description;
  final String? imageUrl;
  final List<String> associations;
  final int order;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'associations': associations,
      'order': order,
    };
  }
}

/// Pomodoro session model
class PomodoroSession {

  PomodoroSession({
    required this.id,
    required this.task,
    required this.workTime,
    required this.breakTime,
    required this.startTime,
    this.endTime,
    required this.isCompleted,
    required this.isBreak,
    required this.cycle,
    required this.createdAt,
  });

  factory PomodoroSession.fromJson(Map<String, dynamic> json) {
    return PomodoroSession(
      id: json['id'] ?? '',
      task: json['task'] ?? '',
      workTime: json['workTime'] ?? 25,
      breakTime: json['breakTime'] ?? 5,
      startTime: json['startTime'] != null 
          ? (json['startTime'] as Timestamp).toDate() 
          : DateTime.now(),
      endTime: json['endTime'] != null 
          ? (json['endTime'] as Timestamp).toDate() 
          : null,
      isCompleted: json['isCompleted'] ?? false,
      isBreak: json['isBreak'] ?? false,
      cycle: json['cycle'] ?? 1,
      createdAt: json['createdAt'] != null 
          ? (json['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String task;
  final int workTime; // minutes
  final int breakTime; // minutes
  final DateTime startTime;
  final DateTime? endTime;
  final bool isCompleted;
  final bool isBreak;
  final int cycle;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'task': task,
      'workTime': workTime,
      'breakTime': breakTime,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'isCompleted': isCompleted,
      'isBreak': isBreak,
      'cycle': cycle,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// Memory techniques settings model
class MemoryTechniquesSettings {

  MemoryTechniquesSettings({
    required this.enableSpacedRepetition,
    required this.enableActiveRecall,
    required this.enableMemoryPalace,
    required this.enablePomodoro,
    required this.spacedRepetitionAlgorithm,
    required this.activeRecallInterval,
    required this.memoryPalaceCapacity,
    required this.pomodoroWorkTime,
    required this.pomodoroBreakTime,
    required this.pomodoroLongBreakTime,
    required this.pomodoroSessionsPerCycle,
    required this.enableNotifications,
    required this.enableSoundEffects,
    required this.enableHapticFeedback,
    required this.lastUpdated,
  });

  factory MemoryTechniquesSettings.defaultSettings() {
    return MemoryTechniquesSettings(
      enableSpacedRepetition: true,
      enableActiveRecall: true,
      enableMemoryPalace: true,
      enablePomodoro: true,
      spacedRepetitionAlgorithm: 'SM-2',
      activeRecallInterval: 24,
      memoryPalaceCapacity: 50,
      pomodoroWorkTime: 25,
      pomodoroBreakTime: 5,
      pomodoroLongBreakTime: 15,
      pomodoroSessionsPerCycle: 4,
      enableNotifications: true,
      enableSoundEffects: true,
      enableHapticFeedback: true,
      lastUpdated: DateTime.now(),
    );
  }

  factory MemoryTechniquesSettings.fromJson(Map<String, dynamic> json) {
    return MemoryTechniquesSettings(
      enableSpacedRepetition: json['enableSpacedRepetition'] ?? true,
      enableActiveRecall: json['enableActiveRecall'] ?? true,
      enableMemoryPalace: json['enableMemoryPalace'] ?? true,
      enablePomodoro: json['enablePomodoro'] ?? true,
      spacedRepetitionAlgorithm: json['spacedRepetitionAlgorithm'] ?? 'SM-2',
      activeRecallInterval: json['activeRecallInterval'] ?? 24,
      memoryPalaceCapacity: json['memoryPalaceCapacity'] ?? 50,
      pomodoroWorkTime: json['pomodoroWorkTime'] ?? 25,
      pomodoroBreakTime: json['pomodoroBreakTime'] ?? 5,
      pomodoroLongBreakTime: json['pomodoroLongBreakTime'] ?? 15,
      pomodoroSessionsPerCycle: json['pomodoroSessionsPerCycle'] ?? 4,
      enableNotifications: json['enableNotifications'] ?? true,
      enableSoundEffects: json['enableSoundEffects'] ?? true,
      enableHapticFeedback: json['enableHapticFeedback'] ?? true,
      lastUpdated: json['lastUpdated'] != null 
          ? (json['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final bool enableSpacedRepetition;
  final bool enableActiveRecall;
  final bool enableMemoryPalace;
  final bool enablePomodoro;
  final String spacedRepetitionAlgorithm; // 'SM-2', 'SM-17', 'FSRS'
  final int activeRecallInterval; // hours
  final int memoryPalaceCapacity;
  final int pomodoroWorkTime; // minutes
  final int pomodoroBreakTime; // minutes
  final int pomodoroLongBreakTime; // minutes
  final int pomodoroSessionsPerCycle;
  final bool enableNotifications;
  final bool enableSoundEffects;
  final bool enableHapticFeedback;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() {
    return {
      'enableSpacedRepetition': enableSpacedRepetition,
      'enableActiveRecall': enableActiveRecall,
      'enableMemoryPalace': enableMemoryPalace,
      'enablePomodoro': enablePomodoro,
      'spacedRepetitionAlgorithm': spacedRepetitionAlgorithm,
      'activeRecallInterval': activeRecallInterval,
      'memoryPalaceCapacity': memoryPalaceCapacity,
      'pomodoroWorkTime': pomodoroWorkTime,
      'pomodoroBreakTime': pomodoroBreakTime,
      'pomodoroLongBreakTime': pomodoroLongBreakTime,
      'pomodoroSessionsPerCycle': pomodoroSessionsPerCycle,
      'enableNotifications': enableNotifications,
      'enableSoundEffects': enableSoundEffects,
      'enableHapticFeedback': enableHapticFeedback,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Memory techniques statistics model
class MemoryTechniquesStats {

  MemoryTechniquesStats({
    required this.totalSpacedRepetitionItems,
    required this.itemsForReview,
    required this.totalActiveRecallSessions,
    required this.completedActiveRecallSessions,
    required this.totalMemoryPalaces,
    required this.totalPomodoroSessions,
    required this.completedPomodoroSessions,
    required this.todaySpacedRepetitionReviews,
    required this.todayActiveRecallSessions,
    required this.todayPomodoroSessions,
    required this.averageActiveRecallScore,
    required this.lastUpdated,
  });

  factory MemoryTechniquesStats.fromJson(Map<String, dynamic> json) {
    return MemoryTechniquesStats(
      totalSpacedRepetitionItems: json['totalSpacedRepetitionItems'] ?? 0,
      itemsForReview: json['itemsForReview'] ?? 0,
      totalActiveRecallSessions: json['totalActiveRecallSessions'] ?? 0,
      completedActiveRecallSessions: json['completedActiveRecallSessions'] ?? 0,
      totalMemoryPalaces: json['totalMemoryPalaces'] ?? 0,
      totalPomodoroSessions: json['totalPomodoroSessions'] ?? 0,
      completedPomodoroSessions: json['completedPomodoroSessions'] ?? 0,
      todaySpacedRepetitionReviews: json['todaySpacedRepetitionReviews'] ?? 0,
      todayActiveRecallSessions: json['todayActiveRecallSessions'] ?? 0,
      todayPomodoroSessions: json['todayPomodoroSessions'] ?? 0,
      averageActiveRecallScore: (json['averageActiveRecallScore'] ?? 0.0).toDouble(),
      lastUpdated: json['lastUpdated'] != null 
          ? (json['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final int totalSpacedRepetitionItems;
  final int itemsForReview;
  final int totalActiveRecallSessions;
  final int completedActiveRecallSessions;
  final int totalMemoryPalaces;
  final int totalPomodoroSessions;
  final int completedPomodoroSessions;
  final int todaySpacedRepetitionReviews;
  final int todayActiveRecallSessions;
  final int todayPomodoroSessions;
  final double averageActiveRecallScore;
  final DateTime lastUpdated;

  Map<String, dynamic> toJson() {
    return {
      'totalSpacedRepetitionItems': totalSpacedRepetitionItems,
      'itemsForReview': itemsForReview,
      'totalActiveRecallSessions': totalActiveRecallSessions,
      'completedActiveRecallSessions': completedActiveRecallSessions,
      'totalMemoryPalaces': totalMemoryPalaces,
      'totalPomodoroSessions': totalPomodoroSessions,
      'completedPomodoroSessions': completedPomodoroSessions,
      'todaySpacedRepetitionReviews': todaySpacedRepetitionReviews,
      'todayActiveRecallSessions': todayActiveRecallSessions,
      'todayPomodoroSessions': todayPomodoroSessions,
      'averageActiveRecallScore': averageActiveRecallScore,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Memory technique recommendation model
class MemoryTechniqueRecommendation {

  MemoryTechniqueRecommendation({
    required this.id,
    required this.technique,
    required this.title,
    required this.description,
    required this.reasoning,
    required this.priority,
    required this.estimatedTime,
    required this.benefits,
    required this.isImplemented,
  });

  factory MemoryTechniqueRecommendation.fromJson(Map<String, dynamic> json) {
    return MemoryTechniqueRecommendation(
      id: json['id'] ?? '',
      technique: json['technique'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      reasoning: json['reasoning'] ?? '',
      priority: json['priority'] ?? 'medium',
      estimatedTime: json['estimatedTime'] ?? 15,
      benefits: List<String>.from(json['benefits'] ?? []),
      isImplemented: json['isImplemented'] ?? false,
    );
  }
  final String id;
  final String technique; // 'spaced_repetition', 'active_recall', 'memory_palace', 'pomodoro'
  final String title;
  final String description;
  final String reasoning;
  final String priority; // 'low', 'medium', 'high'
  final int estimatedTime; // minutes
  final List<String> benefits;
  final bool isImplemented;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'technique': technique,
      'title': title,
      'description': description,
      'reasoning': reasoning,
      'priority': priority,
      'estimatedTime': estimatedTime,
      'benefits': benefits,
      'isImplemented': isImplemented,
    };
  }
}

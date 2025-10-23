// Compatibility extensions to satisfy UI expectations for AI models
import 'ai_insights.dart';

extension LearningPathCompat on LearningPath {
  String get title => 'Learning Path: $subject';
  String get description =>
      metadata['description'] ?? 'Personalized path for $subject';
  String get status => metadata['status'] ?? 'not_started';
  String get type => metadata['type'] ?? 'academic';
  String get level => currentLevel;
  int get estimatedDuration =>
      modules.fold<int>(0, (sum, m) => sum + m.estimatedDuration);
  String get difficulty => currentLevel;
  List<String> get tags => metadata['tags'] is List<String>
      ? metadata['tags'] as List<String>
      : <String>[];
  double get progress => metadata['progress'] is num
      ? (metadata['progress'] as num).toDouble()
      : 0.0;
  int get completedModules => metadata['completedModules'] is int
      ? metadata['completedModules'] as int
      : modules.where((m) => m.completed).length;
  int get inProgressModules => metadata['inProgressModules'] is int
      ? metadata['inProgressModules'] as int
      : 0;
  int get remainingModules => modules.length - completedModules;
  DateTime? get startedAt => metadata['startedAt'] is DateTime
      ? metadata['startedAt'] as DateTime
      : null;
  DateTime? get pausedAt => metadata['pausedAt'] is DateTime
      ? metadata['pausedAt'] as DateTime
      : null;
  DateTime? get completedAt => metadata['completedAt'] is DateTime
      ? metadata['completedAt'] as DateTime
      : null;
  int get currentModuleIndex => metadata['currentModuleIndex'] is int
      ? metadata['currentModuleIndex'] as int
      : 0;
  Map<String, dynamic> get aiInsights =>
      metadata['aiInsights'] is Map<String, dynamic>
          ? metadata['aiInsights'] as Map<String, dynamic>
          : <String, dynamic>{};
  bool get isActive => status == 'in_progress';
  bool get isCompleted => status == 'completed';
}

extension LearningModuleCompat on LearningModule {
  String get status => completed ? 'completed' : 'not_started';
  bool get isCompleted => completed;
}

extension StudySessionCompat on StudySession {
  String get topic => notes.isNotEmpty ? notes : subject;
  String get status {
    final now = DateTime.now();
    if (completed) return 'completed';
    if (now.isAfter(startTime) && now.isBefore(endTime)) return 'in_progress';
    return 'scheduled';
  }

  int get duration => estimatedDuration;
  double get progress => completed ? 1.0 : 0.0;
  List<String> get aiRecommendations => const <String>[];
  DateTime get createdAt => startTime;
  DateTime get startedAt => startTime;
  DateTime? get pausedAt => null;
  DateTime get updatedAt => endTime;
  String get difficulty => priority;
  bool get isCompleted => completed;
}

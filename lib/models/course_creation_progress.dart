/// Course Creation Progress Model
/// Provides granular tracking of the document-to-study pipeline stages
library;

import 'package:flutter/foundation.dart';

/// Individual stage in the course creation pipeline
class PipelineStage {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final double startProgress;
  final double endProgress;
  final List<PipelineSubStage> subStages;

  const PipelineStage({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.startProgress,
    required this.endProgress,
    this.subStages = const [],
  });

  double get duration => endProgress - startProgress;
}

/// Sub-stage within a main stage for even more detail
class PipelineSubStage {
  final String title;
  final String emoji;

  const PipelineSubStage({
    required this.title,
    required this.emoji,
  });
}

/// Status of a stage
enum StageStatus { pending, inProgress, completed, error }

/// Tracked stage with status
class TrackedStage {
  final PipelineStage stage;
  StageStatus status;
  String? currentSubStage;
  String? detail;
  DateTime? startTime;
  DateTime? endTime;

  TrackedStage({
    required this.stage,
    this.status = StageStatus.pending,
    this.currentSubStage,
    this.detail,
    this.startTime,
    this.endTime,
  });

  Duration? get duration {
    if (startTime == null) return null;
    return (endTime ?? DateTime.now()).difference(startTime!);
  }
}

/// Course Creation Progress - Detailed Progress Tracking
class CourseCreationProgress extends ChangeNotifier {
  // All pipeline stages with granular breakdown
  static const List<PipelineStage> allStages = [
    PipelineStage(
      id: 'upload',
      title: 'Document Upload',
      description: 'Uploading and reading your document',
      emoji: '📤',
      startProgress: 0.0,
      endProgress: 0.05,
      subStages: [
        PipelineSubStage(title: 'Reading file', emoji: '📄'),
        PipelineSubStage(title: 'Extracting text', emoji: '📝'),
      ],
    ),
    PipelineStage(
      id: 'analyze',
      title: 'Content Analysis',
      description: 'AI analyzing document structure and topics',
      emoji: '🔍',
      startProgress: 0.05,
      endProgress: 0.15,
      subStages: [
        PipelineSubStage(title: 'Identifying topics', emoji: '🏷️'),
        PipelineSubStage(title: 'Extracting key concepts', emoji: '💡'),
        PipelineSubStage(title: 'Building knowledge map', emoji: '🗺️'),
      ],
    ),
    PipelineStage(
      id: 'course',
      title: 'Course Creation',
      description: 'Structuring your personalized course',
      emoji: '🎓',
      startProgress: 0.15,
      endProgress: 0.30,
      subStages: [
        PipelineSubStage(title: 'Creating course outline', emoji: '📋'),
        PipelineSubStage(title: 'Organizing chapters', emoji: '📚'),
        PipelineSubStage(title: 'Estimating study time', emoji: '⏱️'),
      ],
    ),
    PipelineStage(
      id: 'timetable',
      title: 'Study Timetable',
      description: 'Building your AI-optimized schedule',
      emoji: '📅',
      startProgress: 0.30,
      endProgress: 0.40,
      subStages: [
        PipelineSubStage(title: 'Calculating study load', emoji: '📊'),
        PipelineSubStage(title: 'Distributing lessons', emoji: '🗓️'),
        PipelineSubStage(title: 'Optimizing schedule', emoji: '✨'),
      ],
    ),
    PipelineStage(
      id: 'flashcards',
      title: 'Flashcard Generation',
      description: 'Creating intelligent study cards',
      emoji: '🎴',
      startProgress: 0.40,
      endProgress: 0.85,
      subStages: [
        PipelineSubStage(title: 'Generating questions', emoji: '❓'),
        PipelineSubStage(title: 'Creating answers', emoji: '✅'),
        PipelineSubStage(title: 'Adding explanations', emoji: '💬'),
      ],
    ),
    PipelineStage(
      id: 'diagrams',
      title: 'Visual Diagrams',
      description: 'Generating educational illustrations',
      emoji: '🎨',
      startProgress: 0.85,
      endProgress: 0.92,
      subStages: [
        PipelineSubStage(title: 'Selecting concepts', emoji: '🔬'),
        PipelineSubStage(title: 'Creating visuals', emoji: '🖼️'),
        PipelineSubStage(title: 'Optimizing images', emoji: '✨'),
      ],
    ),
    PipelineStage(
      id: 'spaced_rep',
      title: 'Spaced Repetition',
      description: 'Setting up intelligent review schedule',
      emoji: '🧠',
      startProgress: 0.92,
      endProgress: 0.96,
      subStages: [
        PipelineSubStage(title: 'Initializing FSRS algorithm', emoji: '📈'),
        PipelineSubStage(title: 'Scheduling reviews', emoji: '🔄'),
      ],
    ),
    PipelineStage(
      id: 'finalize',
      title: 'Finalizing',
      description: 'Preparing your study experience',
      emoji: '🚀',
      startProgress: 0.96,
      endProgress: 1.0,
      subStages: [
        PipelineSubStage(title: 'Setting up queue', emoji: '📋'),
        PipelineSubStage(title: 'Ready to study!', emoji: '🎉'),
      ],
    ),
  ];

  // Current state
  double _progress = 0.0;
  int _currentStageIndex = 0;
  String _currentDetail = '';
  String _currentSubStage = '';
  bool _isActive = false;
  bool _hasError = false;
  String? _errorMessage;
  DateTime? _startTime;

  // Retry state tracking
  String? _failedStageId;
  int _retryCount = 0;
  List<String> _completedStageIds = [];

  // Flashcard generation specific tracking
  int _totalLessons = 0;
  int _completedLessons = 0;
  int _totalFlashcards = 0;
  int _generatedFlashcards = 0;
  int _totalDiagrams = 0;
  int _generatedDiagrams = 0;

  // Tracked stages with status
  late List<TrackedStage> _trackedStages;

  CourseCreationProgress() {
    _trackedStages = allStages.map((s) => TrackedStage(stage: s)).toList();
  }

  // Getters
  double get progress => _progress;
  int get progressPercent => (_progress * 100).round();
  int get currentStageIndex => _currentStageIndex;
  PipelineStage get currentStage => allStages[_currentStageIndex];
  String get currentDetail => _currentDetail;
  String get currentSubStage => _currentSubStage;
  bool get isActive => _isActive;
  bool get hasError => _hasError;
  String? get errorMessage => _errorMessage;
  List<TrackedStage> get trackedStages => _trackedStages;
  DateTime? get startTime => _startTime;

  // Retry state getters
  String? get failedStageId => _failedStageId;
  int get retryCount => _retryCount;
  List<String> get completedStageIds => List.unmodifiable(_completedStageIds);
  bool get canRetry => _hasError && _failedStageId != null;

  // Flashcard tracking getters
  int get totalLessons => _totalLessons;
  int get completedLessons => _completedLessons;
  int get totalFlashcards => _totalFlashcards;
  int get generatedFlashcards => _generatedFlashcards;
  int get totalDiagrams => _totalDiagrams;
  int get generatedDiagrams => _generatedDiagrams;

  Duration? get elapsed {
    if (_startTime == null) return null;
    return DateTime.now().difference(_startTime!);
  }

  String get elapsedFormatted {
    final e = elapsed;
    if (e == null) return '0:00';
    final minutes = e.inMinutes;
    final seconds = e.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Start the pipeline tracking
  void start() {
    _isActive = true;
    _hasError = false;
    _errorMessage = null;
    _progress = 0.0;
    _currentStageIndex = 0;
    _startTime = DateTime.now();
    _trackedStages = allStages.map((s) => TrackedStage(stage: s)).toList();
    _trackedStages[0].status = StageStatus.inProgress;
    _trackedStages[0].startTime = DateTime.now();
    notifyListeners();
  }

  /// Update progress with detailed information
  void updateProgress({
    required double progress,
    required String stageId,
    String? subStage,
    String? detail,
  }) {
    _progress = progress.clamp(0.0, 1.0);
    _currentDetail = detail ?? '';
    _currentSubStage = subStage ?? '';

    // Find and update stage
    final stageIndex = allStages.indexWhere((s) => s.id == stageId);
    if (stageIndex >= 0 && stageIndex != _currentStageIndex) {
      // Mark previous stage as completed
      if (_currentStageIndex < _trackedStages.length) {
        _trackedStages[_currentStageIndex].status = StageStatus.completed;
        _trackedStages[_currentStageIndex].endTime = DateTime.now();
      }
      // Mark new stage as in progress
      _currentStageIndex = stageIndex;
      if (stageIndex < _trackedStages.length) {
        _trackedStages[stageIndex].status = StageStatus.inProgress;
        _trackedStages[stageIndex].startTime = DateTime.now();
      }
    }

    // Update current stage detail
    if (_currentStageIndex < _trackedStages.length) {
      _trackedStages[_currentStageIndex].currentSubStage = subStage;
      _trackedStages[_currentStageIndex].detail = detail;
    }

    notifyListeners();
  }

  /// Update lesson/flashcard counts for detailed tracking
  void updateFlashcardProgress({
    int? totalLessons,
    int? completedLessons,
    int? totalFlashcards,
    int? generatedFlashcards,
    int? totalDiagrams,
    int? generatedDiagrams,
  }) {
    if (totalLessons != null) _totalLessons = totalLessons;
    if (completedLessons != null) _completedLessons = completedLessons;
    if (totalFlashcards != null) _totalFlashcards = totalFlashcards;
    if (generatedFlashcards != null) _generatedFlashcards = generatedFlashcards;
    if (totalDiagrams != null) _totalDiagrams = totalDiagrams;
    if (generatedDiagrams != null) _generatedDiagrams = generatedDiagrams;
    notifyListeners();
  }

  /// Mark pipeline as complete
  void complete() {
    _progress = 1.0;
    _isActive = false;

    // Mark all stages as completed
    for (final stage in _trackedStages) {
      if (stage.status != StageStatus.completed) {
        stage.status = StageStatus.completed;
        stage.endTime = DateTime.now();
      }
    }

    _currentDetail = 'Course created successfully!';
    notifyListeners();
  }

  /// Mark pipeline as failed
  void setError(String message) {
    _hasError = true;
    _errorMessage = message;
    _isActive = false;

    // Track the failed stage for retry capability
    _failedStageId = allStages[_currentStageIndex].id;

    // Build list of completed stages
    _completedStageIds = [];
    for (int i = 0; i < _currentStageIndex; i++) {
      if (_trackedStages[i].status == StageStatus.completed) {
        _completedStageIds.add(allStages[i].id);
      }
    }

    // Mark current stage as error
    if (_currentStageIndex < _trackedStages.length) {
      _trackedStages[_currentStageIndex].status = StageStatus.error;
    }

    notifyListeners();
  }

  /// Prepare for retry - preserves completed stages
  void prepareForRetry() {
    _retryCount++;
    _hasError = false;
    _errorMessage = null;
    _isActive = true;

    // Keep completed stages, reset failed and pending stages
    if (_failedStageId != null) {
      final failedIndex = allStages.indexWhere((s) => s.id == _failedStageId);
      if (failedIndex >= 0) {
        _currentStageIndex = failedIndex;
        _trackedStages[failedIndex].status = StageStatus.inProgress;
        _trackedStages[failedIndex].startTime = DateTime.now();

        // Reset pending stages after failed stage
        for (int i = failedIndex + 1; i < _trackedStages.length; i++) {
          _trackedStages[i].status = StageStatus.pending;
          _trackedStages[i].startTime = null;
          _trackedStages[i].endTime = null;
        }
      }
    }

    notifyListeners();
  }

  /// Reset the progress tracker
  void reset() {
    _progress = 0.0;
    _currentStageIndex = 0;
    _currentDetail = '';
    _currentSubStage = '';
    _isActive = false;
    _hasError = false;
    _errorMessage = null;
    _startTime = null;
    _totalLessons = 0;
    _completedLessons = 0;
    _totalFlashcards = 0;
    _generatedFlashcards = 0;
    _totalDiagrams = 0;
    _generatedDiagrams = 0;
    // Reset retry state
    _failedStageId = null;
    _retryCount = 0;
    _completedStageIds = [];
    _trackedStages = allStages.map((s) => TrackedStage(stage: s)).toList();
    notifyListeners();
  }
}

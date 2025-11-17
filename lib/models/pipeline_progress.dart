/// **Pipeline Progress Model**
///
/// Tracks progress through the ContentToFlashcardPipelineService.
/// Used to provide real-time feedback to users during document upload.
library;

/// Pipeline stages
enum PipelineStage {
  extracting, // 10%  - Extracting text from document
  analyzing, // 30%  - AI analyzing content structure
  generating, // 50%  - Generating flashcards
  scheduling, // 70%  - Creating smart timetable
  delivering, // 90%  - Scheduling notifications
  completed, // 100% - Pipeline complete
}

/// Pipeline progress data
class PipelineProgress {
  final PipelineStage stage;
  final double progress; // 0.0 to 1.0
  final String message;
  final Map<String, dynamic>? metadata;

  const PipelineProgress({
    required this.stage,
    required this.progress,
    required this.message,
    this.metadata,
  });

  /// Factory: Extracting stage
  factory PipelineProgress.extracting([String? customMessage]) {
    return PipelineProgress(
      stage: PipelineStage.extracting,
      progress: 0.1,
      message: customMessage ?? 'Extracting text from document...',
    );
  }

  /// Factory: Analyzing stage
  factory PipelineProgress.analyzing([String? customMessage]) {
    return PipelineProgress(
      stage: PipelineStage.analyzing,
      progress: 0.3,
      message: customMessage ?? 'AI is analyzing your content...',
    );
  }

  /// Factory: Generating stage
  factory PipelineProgress.generating([String? customMessage]) {
    return PipelineProgress(
      stage: PipelineStage.generating,
      progress: 0.5,
      message: customMessage ?? 'Generating flashcards...',
    );
  }

  /// Factory: Scheduling stage
  factory PipelineProgress.scheduling([String? customMessage]) {
    return PipelineProgress(
      stage: PipelineStage.scheduling,
      progress: 0.7,
      message: customMessage ?? 'Creating smart timetable...',
    );
  }

  /// Factory: Delivering stage
  factory PipelineProgress.delivering([String? customMessage]) {
    return PipelineProgress(
      stage: PipelineStage.delivering,
      progress: 0.9,
      message: customMessage ?? 'Scheduling notifications...',
    );
  }

  /// Factory: Completed stage
  factory PipelineProgress.completed({
    int? flashcardsCreated,
    int? timetableEntries,
    int? notificationsScheduled,
  }) {
    return PipelineProgress(
      stage: PipelineStage.completed,
      progress: 1.0,
      message: 'Pipeline complete!',
      metadata: {
        if (flashcardsCreated != null) 'flashcardsCreated': flashcardsCreated,
        if (timetableEntries != null)
          'timetableEntriesCreated': timetableEntries,
        if (notificationsScheduled != null)
          'notificationsScheduled': notificationsScheduled,
      },
    );
  }

  /// Copy with new values
  PipelineProgress copyWith({
    PipelineStage? stage,
    double? progress,
    String? message,
    Map<String, dynamic>? metadata,
  }) {
    return PipelineProgress(
      stage: stage ?? this.stage,
      progress: progress ?? this.progress,
      message: message ?? this.message,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Convert to string for debugging
  @override
  String toString() {
    return 'PipelineProgress(stage: $stage, progress: ${(progress * 100).toInt()}%, message: $message)';
  }

  /// Check if completed
  bool get isCompleted => stage == PipelineStage.completed;

  /// Get progress percentage as integer (0-100)
  int get progressPercent => (progress * 100).toInt();
}

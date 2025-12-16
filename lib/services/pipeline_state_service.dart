import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

/// Pipeline State Management Service
///
/// Manages persistent state for document-to-study pipeline operations:
/// - Saves progress at each stage for resumption
/// - Tracks errors with retry capability
/// - Supports background processing when app is closed
/// - Provides styled error/retry notifications
class PipelineStateService {
  static final PipelineStateService _instance =
      PipelineStateService._internal();
  factory PipelineStateService() => _instance;
  PipelineStateService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================================
  // PIPELINE STATE CONSTANTS
  // ============================================================================

  static const String _pipelineCollection = 'pipeline_jobs';

  /// Pipeline stages in order
  static const List<String> pipelineStages = [
    'upload', // Stage 0: Document upload and text extraction
    'analyze', // Stage 1: Content analysis
    'course', // Stage 2: Course structure creation
    'timetable', // Stage 3: Timetable generation
    'flashcards', // Stage 4: Flashcard generation
    'diagrams', // Stage 5: Diagram generation
    'spaced_rep', // Stage 6: Spaced repetition setup
    'finalize', // Stage 7: Queue setup and finalization
  ];

  /// Maximum retry attempts per stage
  static const int maxRetries = 3;

  /// Retry delay multiplier (exponential backoff)
  static const Duration baseRetryDelay = Duration(seconds: 2);

  // ============================================================================
  // CREATE & MANAGE PIPELINE JOBS
  // ============================================================================

  /// Create a new pipeline job
  ///
  /// Returns the job ID for tracking
  Future<String> createPipelineJob({
    required String userId,
    required String documentPath,
    required String documentName,
    required String examSubject,
    DateTime? examDate,
    int studyHoursPerDay = 2,
    String? extractedText,
    int? wordCount,
    int? pageCount,
  }) async {
    final jobId = 'pipeline_${DateTime.now().millisecondsSinceEpoch}_$userId';

    final jobData = PipelineJobData(
      jobId: jobId,
      userId: userId,
      documentPath: documentPath,
      documentName: documentName,
      examSubject: examSubject,
      examDate: examDate ?? DateTime.now().add(const Duration(days: 30)),
      studyHoursPerDay: studyHoursPerDay,
      status: PipelineStatus.pending,
      currentStage: 'upload',
      currentStageIndex: 0,
      progress: 0.0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      extractedText: extractedText,
      wordCount: wordCount,
      pageCount: pageCount,
    );

    // Save to Firestore for persistence across app restarts
    await _firestore
        .collection(_pipelineCollection)
        .doc(jobId)
        .set(jobData.toMap());

    // Also save to local storage for quick access
    await _saveLocalJobState(jobData);

    debugPrint('📋 Created pipeline job: $jobId');
    return jobId;
  }

  /// Get a pipeline job by ID
  Future<PipelineJobData?> getPipelineJob(String jobId) async {
    try {
      final doc =
          await _firestore.collection(_pipelineCollection).doc(jobId).get();

      if (doc.exists) {
        return PipelineJobData.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting pipeline job: $e');
      return null;
    }
  }

  /// Get all pending/in-progress jobs for a user
  Future<List<PipelineJobData>> getUserPendingJobs(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_pipelineCollection)
          .where('userId', isEqualTo: userId)
          .where('status', whereIn: [
            PipelineStatus.pending.name,
            PipelineStatus.inProgress.name,
            PipelineStatus.error.name,
          ])
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => PipelineJobData.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('Error getting user pending jobs: $e');
      return [];
    }
  }

  /// Get jobs that can be retried (have errors but haven't exceeded max retries)
  Future<List<PipelineJobData>> getRetryableJobs(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_pipelineCollection)
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: PipelineStatus.error.name)
          .where('retryCount', isLessThan: maxRetries)
          .get();

      return snapshot.docs
          .map((doc) => PipelineJobData.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('Error getting retryable jobs: $e');
      return [];
    }
  }

  // ============================================================================
  // UPDATE PIPELINE STATE
  // ============================================================================

  /// Update job progress
  Future<void> updateProgress({
    required String jobId,
    required double progress,
    required String currentStage,
    String? subStage,
    String? detail,
    Map<String, int>? stats,
  }) async {
    final stageIndex = pipelineStages.indexOf(currentStage);

    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'status': PipelineStatus.inProgress.name,
      'currentStage': currentStage,
      'currentStageIndex': stageIndex,
      'progress': progress,
      'subStage': subStage,
      'detail': detail,
      'stats': stats,
      'updatedAt': FieldValue.serverTimestamp(),
      'lastSuccessfulStage': currentStage,
      'lastSuccessfulStageIndex': stageIndex,
    });

    debugPrint(
        '📊 Pipeline progress: ${(progress * 100).toInt()}% - $currentStage: $subStage');
  }

  /// Save checkpoint data for stage resumption
  Future<void> saveStageCheckpoint({
    required String jobId,
    required String stage,
    required Map<String, dynamic> checkpointData,
  }) async {
    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'checkpoints.$stage': {
        'data': checkpointData,
        'savedAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    debugPrint('💾 Saved checkpoint for stage: $stage');
  }

  /// Get checkpoint data for a stage
  Future<Map<String, dynamic>?> getStageCheckpoint(
    String jobId,
    String stage,
  ) async {
    try {
      final doc =
          await _firestore.collection(_pipelineCollection).doc(jobId).get();

      if (doc.exists) {
        final checkpoints = doc.data()?['checkpoints'] as Map<String, dynamic>?;
        if (checkpoints != null && checkpoints.containsKey(stage)) {
          return checkpoints[stage]['data'] as Map<String, dynamic>?;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error getting stage checkpoint: $e');
      return null;
    }
  }

  /// Mark stage as completed
  Future<void> markStageCompleted({
    required String jobId,
    required String stage,
    Map<String, dynamic>? resultData,
  }) async {
    final stageIndex = pipelineStages.indexOf(stage);

    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'completedStages': FieldValue.arrayUnion([stage]),
      'lastSuccessfulStage': stage,
      'lastSuccessfulStageIndex': stageIndex,
      'stageResults.$stage': {
        'data': resultData,
        'completedAt': FieldValue.serverTimestamp(),
      },
      'retryCount': 0, // Reset retry count on success
      'lastError': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    debugPrint('✅ Stage completed: $stage');
  }

  // ============================================================================
  // ERROR HANDLING & RETRY
  // ============================================================================

  /// Record an error in the pipeline
  Future<void> recordError({
    required String jobId,
    required String stage,
    required String errorMessage,
    String? errorCode,
    String? stackTrace,
    bool isRetryable = true,
  }) async {
    final doc =
        await _firestore.collection(_pipelineCollection).doc(jobId).get();
    final currentRetryCount = doc.data()?['retryCount'] as int? ?? 0;

    final error = PipelineError(
      stage: stage,
      message: errorMessage,
      code: errorCode,
      stackTrace: stackTrace,
      occurredAt: DateTime.now(),
      isRetryable: isRetryable && currentRetryCount < maxRetries,
      retryCount: currentRetryCount,
    );

    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'status': PipelineStatus.error.name,
      'lastError': error.toMap(),
      'errorHistory': FieldValue.arrayUnion([error.toMap()]),
      'retryCount': currentRetryCount + 1,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    debugPrint(
        '❌ Pipeline error at $stage: $errorMessage (retry ${currentRetryCount + 1}/$maxRetries)');
  }

  /// Get the next retry delay (exponential backoff)
  Duration getRetryDelay(int retryCount) {
    return baseRetryDelay * (1 << retryCount); // 2s, 4s, 8s, 16s...
  }

  /// Check if job can be retried
  Future<bool> canRetry(String jobId) async {
    final job = await getPipelineJob(jobId);
    if (job == null) return false;

    return job.status == PipelineStatus.error &&
        job.retryCount < maxRetries &&
        (job.lastError?.isRetryable ?? true);
  }

  /// Prepare job for retry
  Future<void> prepareForRetry(String jobId) async {
    final job = await getPipelineJob(jobId);
    if (job == null) return;

    // Resume from last successful stage or the error stage
    final resumeStage = job.lastSuccessfulStage ?? job.currentStage;
    final resumeStageIndex = pipelineStages.indexOf(resumeStage);

    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'status': PipelineStatus.pending.name,
      'currentStage': resumeStage,
      'currentStageIndex': resumeStageIndex,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    debugPrint('🔄 Prepared job $jobId for retry from stage: $resumeStage');
  }

  // ============================================================================
  // COMPLETION
  // ============================================================================

  /// Mark pipeline as completed
  Future<void> markCompleted({
    required String jobId,
    required String courseId,
    required String timetableId,
    required String examId,
    required int flashcardsGenerated,
    required int lessonsCreated,
    required int diagramsGenerated,
  }) async {
    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'status': PipelineStatus.completed.name,
      'progress': 1.0,
      'currentStage': 'finalize',
      'completedAt': FieldValue.serverTimestamp(),
      'result': {
        'courseId': courseId,
        'timetableId': timetableId,
        'examId': examId,
        'flashcardsGenerated': flashcardsGenerated,
        'lessonsCreated': lessonsCreated,
        'diagramsGenerated': diagramsGenerated,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Clean up local state
    await _removeLocalJobState(jobId);

    debugPrint('🎉 Pipeline completed: $jobId');
  }

  /// Mark pipeline as failed (max retries exceeded)
  Future<void> markFailed({
    required String jobId,
    required String reason,
  }) async {
    await _firestore.collection(_pipelineCollection).doc(jobId).update({
      'status': PipelineStatus.failed.name,
      'failureReason': reason,
      'failedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Clean up local state
    await _removeLocalJobState(jobId);

    debugPrint('💀 Pipeline failed permanently: $jobId - $reason');
  }

  // ============================================================================
  // LOCAL STORAGE (for quick access and offline support)
  // ============================================================================

  Future<void> _saveLocalJobState(PipelineJobData job) async {
    final prefs = await SharedPreferences.getInstance();
    final jobs = prefs.getStringList('pending_pipeline_jobs') ?? [];

    if (!jobs.contains(job.jobId)) {
      jobs.add(job.jobId);
      await prefs.setStringList('pending_pipeline_jobs', jobs);
    }

    await prefs.setString('pipeline_job_${job.jobId}', jsonEncode(job.toMap()));
  }

  Future<void> _removeLocalJobState(String jobId) async {
    final prefs = await SharedPreferences.getInstance();
    final jobs = prefs.getStringList('pending_pipeline_jobs') ?? [];

    jobs.remove(jobId);
    await prefs.setStringList('pending_pipeline_jobs', jobs);
    await prefs.remove('pipeline_job_$jobId');
  }

  Future<List<String>> getLocalPendingJobIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('pending_pipeline_jobs') ?? [];
  }

  // ============================================================================
  // STREAM FOR REAL-TIME UPDATES
  // ============================================================================

  /// Stream job updates for real-time UI
  Stream<PipelineJobData?> streamJob(String jobId) {
    return _firestore
        .collection(_pipelineCollection)
        .doc(jobId)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return PipelineJobData.fromMap(doc.data()!);
      }
      return null;
    });
  }

  /// Stream all pending jobs for a user
  Stream<List<PipelineJobData>> streamUserJobs(String userId) {
    return _firestore
        .collection(_pipelineCollection)
        .where('userId', isEqualTo: userId)
        .where('status', whereIn: [
          PipelineStatus.pending.name,
          PipelineStatus.inProgress.name,
          PipelineStatus.error.name,
        ])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PipelineJobData.fromMap(doc.data()))
            .toList());
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

enum PipelineStatus {
  pending, // Job created, not started
  inProgress, // Currently processing
  error, // Error occurred, may be retryable
  completed, // Successfully completed
  failed, // Failed permanently (max retries exceeded)
  cancelled, // Cancelled by user
}

class PipelineJobData {
  final String jobId;
  final String userId;
  final String documentPath;
  final String documentName;
  final String examSubject;
  final DateTime examDate;
  final int studyHoursPerDay;
  final PipelineStatus status;
  final String currentStage;
  final int currentStageIndex;
  final double progress;
  final String? subStage;
  final String? detail;
  final Map<String, int>? stats;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final String? lastSuccessfulStage;
  final int? lastSuccessfulStageIndex;
  final List<String> completedStages;
  final PipelineError? lastError;
  final int retryCount;
  final Map<String, dynamic>? result;

  // Document data for resumption
  final String? extractedText;
  final int? wordCount;
  final int? pageCount;

  // Intermediate results
  final String? courseId;
  final String? timetableId;
  final String? examId;

  PipelineJobData({
    required this.jobId,
    required this.userId,
    required this.documentPath,
    required this.documentName,
    required this.examSubject,
    required this.examDate,
    required this.studyHoursPerDay,
    required this.status,
    required this.currentStage,
    required this.currentStageIndex,
    required this.progress,
    this.subStage,
    this.detail,
    this.stats,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.lastSuccessfulStage,
    this.lastSuccessfulStageIndex,
    this.completedStages = const [],
    this.lastError,
    this.retryCount = 0,
    this.result,
    this.extractedText,
    this.wordCount,
    this.pageCount,
    this.courseId,
    this.timetableId,
    this.examId,
  });

  Map<String, dynamic> toMap() {
    return {
      'jobId': jobId,
      'userId': userId,
      'documentPath': documentPath,
      'documentName': documentName,
      'examSubject': examSubject,
      'examDate': Timestamp.fromDate(examDate),
      'studyHoursPerDay': studyHoursPerDay,
      'status': status.name,
      'currentStage': currentStage,
      'currentStageIndex': currentStageIndex,
      'progress': progress,
      'subStage': subStage,
      'detail': detail,
      'stats': stats,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'lastSuccessfulStage': lastSuccessfulStage,
      'lastSuccessfulStageIndex': lastSuccessfulStageIndex,
      'completedStages': completedStages,
      'lastError': lastError?.toMap(),
      'retryCount': retryCount,
      'result': result,
      'extractedText': extractedText,
      'wordCount': wordCount,
      'pageCount': pageCount,
      'courseId': courseId,
      'timetableId': timetableId,
      'examId': examId,
    };
  }

  factory PipelineJobData.fromMap(Map<String, dynamic> map) {
    return PipelineJobData(
      jobId: map['jobId'] as String,
      userId: map['userId'] as String,
      documentPath: map['documentPath'] as String,
      documentName: map['documentName'] as String,
      examSubject: map['examSubject'] as String,
      examDate: (map['examDate'] as Timestamp).toDate(),
      studyHoursPerDay: map['studyHoursPerDay'] as int? ?? 2,
      status: PipelineStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => PipelineStatus.pending,
      ),
      currentStage: map['currentStage'] as String? ?? 'upload',
      currentStageIndex: map['currentStageIndex'] as int? ?? 0,
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      subStage: map['subStage'] as String?,
      detail: map['detail'] as String?,
      stats: map['stats'] != null
          ? Map<String, int>.from(map['stats'] as Map)
          : null,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
      lastSuccessfulStage: map['lastSuccessfulStage'] as String?,
      lastSuccessfulStageIndex: map['lastSuccessfulStageIndex'] as int?,
      completedStages: List<String>.from(map['completedStages'] ?? []),
      lastError: map['lastError'] != null
          ? PipelineError.fromMap(map['lastError'] as Map<String, dynamic>)
          : null,
      retryCount: map['retryCount'] as int? ?? 0,
      result: map['result'] as Map<String, dynamic>?,
      extractedText: map['extractedText'] as String?,
      wordCount: map['wordCount'] as int?,
      pageCount: map['pageCount'] as int?,
      courseId: map['courseId'] as String?,
      timetableId: map['timetableId'] as String?,
      examId: map['examId'] as String?,
    );
  }

  PipelineJobData copyWith({
    PipelineStatus? status,
    String? currentStage,
    int? currentStageIndex,
    double? progress,
    String? subStage,
    String? detail,
    Map<String, int>? stats,
    String? courseId,
    String? timetableId,
    String? examId,
  }) {
    return PipelineJobData(
      jobId: jobId,
      userId: userId,
      documentPath: documentPath,
      documentName: documentName,
      examSubject: examSubject,
      examDate: examDate,
      studyHoursPerDay: studyHoursPerDay,
      status: status ?? this.status,
      currentStage: currentStage ?? this.currentStage,
      currentStageIndex: currentStageIndex ?? this.currentStageIndex,
      progress: progress ?? this.progress,
      subStage: subStage ?? this.subStage,
      detail: detail ?? this.detail,
      stats: stats ?? this.stats,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      completedAt: completedAt,
      lastSuccessfulStage: lastSuccessfulStage,
      lastSuccessfulStageIndex: lastSuccessfulStageIndex,
      completedStages: completedStages,
      lastError: lastError,
      retryCount: retryCount,
      result: result,
      extractedText: extractedText,
      wordCount: wordCount,
      pageCount: pageCount,
      courseId: courseId ?? this.courseId,
      timetableId: timetableId ?? this.timetableId,
      examId: examId ?? this.examId,
    );
  }
}

class PipelineError {
  final String stage;
  final String message;
  final String? code;
  final String? stackTrace;
  final DateTime occurredAt;
  final bool isRetryable;
  final int retryCount;

  PipelineError({
    required this.stage,
    required this.message,
    this.code,
    this.stackTrace,
    required this.occurredAt,
    this.isRetryable = true,
    this.retryCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'stage': stage,
      'message': message,
      'code': code,
      'stackTrace': stackTrace,
      'occurredAt': Timestamp.fromDate(occurredAt),
      'isRetryable': isRetryable,
      'retryCount': retryCount,
    };
  }

  factory PipelineError.fromMap(Map<String, dynamic> map) {
    return PipelineError(
      stage: map['stage'] as String,
      message: map['message'] as String,
      code: map['code'] as String?,
      stackTrace: map['stackTrace'] as String?,
      occurredAt: (map['occurredAt'] as Timestamp).toDate(),
      isRetryable: map['isRetryable'] as bool? ?? true,
      retryCount: map['retryCount'] as int? ?? 0,
    );
  }

  /// Get user-friendly error message
  String get userFriendlyMessage {
    if (message.toLowerCase().contains('network') ||
        message.toLowerCase().contains('socket') ||
        message.toLowerCase().contains('connection')) {
      return 'Network connection issue. Please check your internet and try again.';
    }
    if (message.toLowerCase().contains('timeout')) {
      return 'The operation took too long. We\'ll retry automatically.';
    }
    if (message.toLowerCase().contains('quota') ||
        message.toLowerCase().contains('rate limit')) {
      return 'Service temporarily busy. Retrying in a moment...';
    }
    if (message.toLowerCase().contains('permission') ||
        message.toLowerCase().contains('auth')) {
      return 'Authentication issue. Please sign in again.';
    }
    return 'Something went wrong during "$stage". Tap retry to continue.';
  }

  /// Get appropriate icon for error type
  String get errorIcon {
    if (message.toLowerCase().contains('network') ||
        message.toLowerCase().contains('socket') ||
        message.toLowerCase().contains('connection')) {
      return '📡';
    }
    if (message.toLowerCase().contains('timeout')) {
      return '⏱️';
    }
    if (message.toLowerCase().contains('quota') ||
        message.toLowerCase().contains('rate limit')) {
      return '⏳';
    }
    return '⚠️';
  }
}

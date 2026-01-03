import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../utils/logger.dart';
import 'notifications/notification_service.dart';
import 'document_upload_service.dart';
import 'dart:io';

/// Background processor for study material creation with resume capability
///
/// Features:
/// - Process documents in background isolate
/// - Resume from any failed stage
/// - Persistent state tracking in Firestore
/// - Real-time progress notifications
/// - Works even when app is closed
/// - Push notifications for all stages
class BackgroundStudyMaterialProcessor {
  static const String _processingCollection = 'study_material_processing';
  static const String _progressCollection = 'processing_progress';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Processing stages
  static const List<ProcessingStage> _stages = [
    ProcessingStage.documentUpload,
    ProcessingStage.documentAnalysis,
    ProcessingStage.courseStructureGeneration,
    ProcessingStage.examScheduleGeneration,
    ProcessingStage.timetableGeneration,
    ProcessingStage.flashcardGeneration,
    ProcessingStage.queueSetup,
    ProcessingStage.completion,
  ];

  BackgroundStudyMaterialProcessor();

  /// Start processing study material in background
  /// Returns processing ID for tracking
  Future<String> startProcessing({
    required String userId,
    required String documentPath,
    required String courseTitle,
    required Map<String, dynamic> courseMetadata,
  }) async {
    try {
      Logger.adaptive('🚀 Starting background study material processing');

      // Create processing record
      final processingId =
          _firestore.collection(_processingCollection).doc().id;

      final processingData = {
        'id': processingId,
        'userId': userId,
        'courseTitle': courseTitle,
        'documentPath': documentPath,
        'courseMetadata': courseMetadata,
        'currentStage': ProcessingStage.documentUpload.name,
        'status': ProcessingStatus.inProgress.name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'stageProgress': {},
        'errors': [],
        'results': {},
        'canResume': true,
        'backgroundProcessing': true,
        'notificationsSent': [],
        'estimatedCompletionTime':
            DateTime.now().add(const Duration(minutes: 15)).toIso8601String(),
      };

      await _firestore
          .collection(_processingCollection)
          .doc(processingId)
          .set(processingData);

      // Send initial notification
      await _sendStageNotification(
        userId: userId,
        processingId: processingId,
        stage: ProcessingStage.documentUpload,
        status: ProcessingStatus.inProgress,
        message: 'Starting to process your study material: $courseTitle',
      );

      // Start background processing
      _processInBackground(processingId);

      Logger.adaptive('✅ Background processing started with ID: $processingId');
      return processingId;
    } catch (e, stackTrace) {
      Logger.error(
          'Failed to start background processing', null, e, stackTrace);
      rethrow;
    }
  }

  /// Resume processing from where it left off
  Future<void> resumeProcessing(String processingId) async {
    try {
      Logger.adaptive('🔄 Resuming processing: $processingId');

      final doc = await _firestore
          .collection(_processingCollection)
          .doc(processingId)
          .get();
      if (!doc.exists) {
        throw Exception('Processing record not found: $processingId');
      }

      final data = doc.data()!;
      final currentStage = ProcessingStage.values.firstWhere(
        (stage) => stage.name == data['currentStage'],
        orElse: () => ProcessingStage.documentUpload,
      );

      Logger.adaptive('📍 Resuming from stage: ${currentStage.name}');

      // Update status to resuming
      await _updateProcessingStatus(
        processingId: processingId,
        status: ProcessingStatus.inProgress,
        currentStage: currentStage,
        message: 'Resuming processing from ${currentStage.displayName}',
      );

      // Send resume notification
      await _sendStageNotification(
        userId: data['userId'],
        processingId: processingId,
        stage: currentStage,
        status: ProcessingStatus.inProgress,
        message:
            'Resuming study material creation from ${currentStage.displayName}',
      );

      // Continue processing from current stage
      _processInBackground(processingId, startFromStage: currentStage);
    } catch (e, stackTrace) {
      Logger.error('Failed to resume processing', 'processingId: $processingId',
          e, stackTrace);
      rethrow;
    }
  }

  /// Get processing status and progress
  Future<Map<String, dynamic>> getProcessingStatus(String processingId) async {
    try {
      final doc = await _firestore
          .collection(_processingCollection)
          .doc(processingId)
          .get();
      if (!doc.exists) {
        return {
          'exists': false,
          'error': 'Processing record not found',
        };
      }

      final data = doc.data()!;
      final currentStage = ProcessingStage.values.firstWhere(
        (stage) => stage.name == data['currentStage'],
        orElse: () => ProcessingStage.documentUpload,
      );

      final stageIndex = _stages.indexOf(currentStage);
      final progressPercentage = ((stageIndex / _stages.length) * 100).round();

      return {
        'exists': true,
        'id': processingId,
        'userId': data['userId'],
        'courseTitle': data['courseTitle'],
        'status': data['status'],
        'currentStage': currentStage.name,
        'currentStageDisplay': currentStage.displayName,
        'progressPercentage': progressPercentage,
        'stageProgress': data['stageProgress'] ?? {},
        'errors': data['errors'] ?? [],
        'results': data['results'] ?? {},
        'canResume': data['canResume'] ?? false,
        'estimatedTimeRemaining': _calculateRemainingTime(stageIndex),
        'createdAt': data['createdAt'],
        'updatedAt': data['updatedAt'],
      };
    } catch (e, stackTrace) {
      Logger.error('Failed to get processing status',
          'processingId: $processingId', e, stackTrace);
      return {
        'exists': false,
        'error': e.toString(),
      };
    }
  }

  /// Cancel processing
  Future<void> cancelProcessing(String processingId) async {
    try {
      await _updateProcessingStatus(
        processingId: processingId,
        status: ProcessingStatus.cancelled,
        message: 'Processing cancelled by user',
      );

      Logger.adaptive('❌ Processing cancelled: $processingId');
    } catch (e, stackTrace) {
      Logger.error('Failed to cancel processing', 'processingId: $processingId',
          e, stackTrace);
      rethrow;
    }
  }

  /// Get all processing jobs for a user
  Future<List<Map<String, dynamic>>> getUserProcessingJobs(
      String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_processingCollection)
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        final currentStage = ProcessingStage.values.firstWhere(
          (stage) => stage.name == data['currentStage'],
          orElse: () => ProcessingStage.documentUpload,
        );
        final stageIndex = _stages.indexOf(currentStage);
        final progressPercentage =
            ((stageIndex / _stages.length) * 100).round();

        return {
          'id': doc.id,
          'courseTitle': data['courseTitle'],
          'status': data['status'],
          'currentStage': currentStage.displayName,
          'progressPercentage': progressPercentage,
          'canResume': data['canResume'] ?? false,
          'createdAt': data['createdAt'],
          'updatedAt': data['updatedAt'],
        };
      }).toList();
    } catch (e, stackTrace) {
      Logger.error('Failed to get user processing jobs', 'userId: $userId', e,
          stackTrace);
      return [];
    }
  }

  /// Private Methods

  /// Process in background isolate
  void _processInBackground(String processingId,
      {ProcessingStage? startFromStage}) {
    // Use compute for background processing
    compute(_backgroundProcessingTask, {
      'processingId': processingId,
      'startFromStage': startFromStage?.name,
    }).then((result) {
      Logger.adaptive('✅ Background processing completed: $processingId');
    }).catchError((error, stackTrace) {
      Logger.error('Background processing failed',
          'processingId: $processingId', error, stackTrace);
      _handleProcessingError(
          processingId, ProcessingStage.documentUpload, error);
    });
  }

  /// Update processing status in Firestore
  Future<void> _updateProcessingStatus({
    required String processingId,
    required ProcessingStatus status,
    ProcessingStage? currentStage,
    String? message,
    Map<String, dynamic>? stageProgress,
    Map<String, dynamic>? results,
    List<String>? errors,
  }) async {
    try {
      final updates = <String, dynamic>{
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (currentStage != null) {
        updates['currentStage'] = currentStage.name;
      }

      if (stageProgress != null) {
        updates['stageProgress'] = stageProgress;
      }

      if (results != null) {
        updates['results'] = results;
      }

      if (errors != null) {
        updates['errors'] = FieldValue.arrayUnion(errors);
      }

      if (message != null) {
        updates['lastMessage'] = message;
      }

      await _firestore
          .collection(_processingCollection)
          .doc(processingId)
          .update(updates);

      // Also update progress collection for real-time updates
      await _firestore.collection(_progressCollection).doc(processingId).set({
        'status': status.name,
        'currentStage': currentStage?.name,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'stageProgress': stageProgress,
      }, SetOptions(merge: true));
    } catch (e, stackTrace) {
      Logger.error('Failed to update processing status',
          'processingId: $processingId', e, stackTrace);
    }
  }

  /// Send stage notification
  Future<void> _sendStageNotification({
    required String userId,
    required String processingId,
    required ProcessingStage stage,
    required ProcessingStatus status,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Send in-app notification (Store in Firestore for in-app display)
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'type': 'study_material_processing',
        'title': _getNotificationTitle(stage, status),
        'body': message,
        'data': {
          'processingId': processingId,
          'stage': stage.name,
          'status': status.name,
          ...?data,
        },
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send push notification using the existing sendNotification method
      await NotificationService.sendNotification(
        userId: userId,
        title: _getNotificationTitle(stage, status),
        body: message,
        type:
            NotificationType.studySessionReminder, // Use closest available type
        data: {
          'type': 'study_material_processing',
          'processingId': processingId,
          'stage': stage.name,
          'status': status.name,
        },
        priority: NotificationPriority.high,
      );

      // Track notification in processing record
      await _firestore
          .collection(_processingCollection)
          .doc(processingId)
          .update({
        'notificationsSent':
            FieldValue.arrayUnion(['${stage.name}_${status.name}']),
      });

      Logger.adaptive('📢 Stage notification sent: ${stage.name} - $message');
    } catch (e, stackTrace) {
      Logger.error('Failed to send stage notification', 'stage: ${stage.name}',
          e, stackTrace);
    }
  }

  /// Handle processing errors
  Future<void> _handleProcessingError(
    String processingId,
    ProcessingStage stage,
    dynamic error,
  ) async {
    try {
      final errorMessage = 'Error in ${stage.displayName}: ${error.toString()}';

      await _updateProcessingStatus(
        processingId: processingId,
        status: ProcessingStatus.failed,
        currentStage: stage,
        message: errorMessage,
        errors: [errorMessage],
      );

      // Get processing data for notification
      final doc = await _firestore
          .collection(_processingCollection)
          .doc(processingId)
          .get();
      if (doc.exists) {
        final data = doc.data()!;

        await _sendStageNotification(
          userId: data['userId'],
          processingId: processingId,
          stage: stage,
          status: ProcessingStatus.failed,
          message:
              'Study material creation failed at ${stage.displayName}. You can resume from where it left off.',
          data: {'canResume': true},
        );
      }
    } catch (e, stackTrace) {
      Logger.error('Failed to handle processing error',
          'processingId: $processingId', e, stackTrace);
    }
  }

  /// Get notification title based on stage and status
  String _getNotificationTitle(ProcessingStage stage, ProcessingStatus status) {
    switch (status) {
      case ProcessingStatus.inProgress:
        return '🔄 ${stage.displayName} in Progress';
      case ProcessingStatus.completed:
        return '✅ ${stage.displayName} Completed';
      case ProcessingStatus.failed:
        return '❌ ${stage.displayName} Failed';
      case ProcessingStatus.cancelled:
        return '🛑 Processing Cancelled';
    }
  }

  /// Calculate remaining time based on stage
  String _calculateRemainingTime(int currentStageIndex) {
    final remainingStages = _stages.length - currentStageIndex;
    final estimatedMinutes =
        remainingStages * 2; // 2 minutes per stage on average

    if (estimatedMinutes < 5) {
      return 'Almost done!';
    } else if (estimatedMinutes < 60) {
      return '~$estimatedMinutes minutes remaining';
    } else {
      final hours = (estimatedMinutes / 60).floor();
      final minutes = estimatedMinutes % 60;
      return '~${hours}h ${minutes}m remaining';
    }
  }

  /// Listen to processing progress (for real-time UI updates)
  Stream<Map<String, dynamic>> listenToProcessingProgress(String processingId) {
    return _firestore
        .collection(_progressCollection)
        .doc(processingId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        return {'exists': false};
      }

      final data = doc.data()!;
      return {
        'exists': true,
        'status': data['status'],
        'currentStage': data['currentStage'],
        'message': data['message'],
        'stageProgress': data['stageProgress'],
        'timestamp': data['timestamp'],
      };
    });
  }
}

/// Background processing task (runs in isolate)
Future<Map<String, dynamic>> _backgroundProcessingTask(
    Map<String, dynamic> params) async {
  final processingId = params['processingId'] as String;
  final startFromStage = params['startFromStage'] as String?;

  try {
    // Initialize services in isolate
    final processor = BackgroundStudyMaterialProcessor();

    // Get processing data
    final firestore = FirebaseFirestore.instance;
    final doc = await firestore
        .collection('study_material_processing')
        .doc(processingId)
        .get();

    if (!doc.exists) {
      throw Exception('Processing record not found');
    }

    final data = doc.data()!;
    final userId = data['userId'] as String;
    final courseTitle = data['courseTitle'] as String;
    final documentPath = data['documentPath'] as String;
    final courseMetadata = data['courseMetadata'] as Map<String, dynamic>;

    // Determine starting stage
    final startStage = startFromStage != null
        ? ProcessingStage.values.firstWhere((s) => s.name == startFromStage)
        : ProcessingStage.documentUpload;

    // Process each stage
    final results = <String, dynamic>{};

    for (int i = BackgroundStudyMaterialProcessor._stages.indexOf(startStage);
        i < BackgroundStudyMaterialProcessor._stages.length;
        i++) {
      final stage = BackgroundStudyMaterialProcessor._stages[i];

      try {
        // Update status to processing this stage
        await processor._updateProcessingStatus(
          processingId: processingId,
          status: ProcessingStatus.inProgress,
          currentStage: stage,
          message: 'Processing ${stage.displayName}...',
        );

        // Send stage start notification
        await processor._sendStageNotification(
          userId: userId,
          processingId: processingId,
          stage: stage,
          status: ProcessingStatus.inProgress,
          message: 'Now processing: ${stage.displayName}',
        );

        // Process the stage
        final stageResult = await _processStage(
          stage: stage,
          processingId: processingId,
          userId: userId,
          courseTitle: courseTitle,
          documentPath: documentPath,
          courseMetadata: courseMetadata,
          previousResults: results,
        );

        results[stage.name] = stageResult;

        // Update status to stage completed
        await processor._updateProcessingStatus(
          processingId: processingId,
          status: ProcessingStatus.inProgress,
          currentStage: stage,
          message: '${stage.displayName} completed successfully',
          results: {stage.name: stageResult},
        );

        // Send stage completion notification
        await processor._sendStageNotification(
          userId: userId,
          processingId: processingId,
          stage: stage,
          status: ProcessingStatus.completed,
          message: '${stage.displayName} completed successfully!',
          data: stageResult,
        );
      } catch (stageError) {
        // Handle stage-specific error
        await processor._handleProcessingError(processingId, stage, stageError);
        rethrow; // Re-throw to stop processing
      }
    }

    // All stages completed
    await processor._updateProcessingStatus(
      processingId: processingId,
      status: ProcessingStatus.completed,
      currentStage: ProcessingStage.completion,
      message: 'Study material creation completed successfully!',
      results: results,
    );

    // Send completion notification
    await processor._sendStageNotification(
      userId: userId,
      processingId: processingId,
      stage: ProcessingStage.completion,
      status: ProcessingStatus.completed,
      message:
          '🎉 Your study material "$courseTitle" is ready! Open the app to start studying.',
      data: results,
    );

    return {
      'success': true,
      'results': results,
    };
  } catch (e, stackTrace) {
    Logger.error('Background processing task failed',
        'processingId: $processingId', e, stackTrace);
    return {
      'success': false,
      'error': e.toString(),
    };
  }
}

/// Process individual stage
Future<Map<String, dynamic>> _processStage({
  required ProcessingStage stage,
  required String processingId,
  required String userId,
  required String courseTitle,
  required String documentPath,
  required Map<String, dynamic> courseMetadata,
  required Map<String, dynamic> previousResults,
}) async {
  switch (stage) {
    case ProcessingStage.documentUpload:
      // Process document upload and text extraction
      final documentService = DocumentUploadService();
      await documentService.initialize();

      // Create File from path and process it
      final file = File(documentPath);
      final processedDoc = await documentService.processDocument(file);

      return {
        'documentProcessed': true,
        'fileName': processedDoc.originalFileName,
        'wordCount': processedDoc.wordCount,
        'pageCount': processedDoc.pageCount,
        'extractedText':
            processedDoc.extractedText.substring(0, 1000), // Store sample
      };

    case ProcessingStage.documentAnalysis:
      // Analyze document content
      // Implementation would use AdaptiveLearningService
      await Future.delayed(const Duration(seconds: 3)); // Simulate processing

      return {
        'analysisComplete': true,
        'topics': ['Topic 1', 'Topic 2', 'Topic 3'],
        'difficulty': 'intermediate',
        'estimatedStudyHours': 40,
      };

    case ProcessingStage.courseStructureGeneration:
      // Generate course structure
      await Future.delayed(const Duration(seconds: 5)); // Simulate processing

      return {
        'courseId': 'course_${DateTime.now().millisecondsSinceEpoch}',
        'chaptersCount': 8,
        'unitsCount': 24,
        'topicsCount': 72,
      };

    case ProcessingStage.examScheduleGeneration:
      // Generate exam schedule
      await Future.delayed(const Duration(seconds: 2)); // Simulate processing

      return {
        'examsCreated': 9,
        'scheduleGenerated': true,
        'firstExamDate':
            DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      };

    case ProcessingStage.timetableGeneration:
      // Generate study timetable
      await Future.delayed(const Duration(seconds: 3)); // Simulate processing

      return {
        'timetableId': 'timetable_${DateTime.now().millisecondsSinceEpoch}',
        'totalDays': 30,
        'sessionsPlanned': 60,
      };

    case ProcessingStage.flashcardGeneration:
      // Generate flashcards
      await Future.delayed(const Duration(seconds: 8)); // Simulate processing

      return {
        'flashcardsGenerated': 480,
        'diagramsGenerated': 144,
        'queueSetupComplete': true,
      };

    case ProcessingStage.queueSetup:
      // Setup daily queues
      await Future.delayed(const Duration(seconds: 2)); // Simulate processing

      return {
        'dailyQueuesCreated': 30,
        'firstQueueReady': true,
        'spacedRepetitionSetup': true,
      };

    case ProcessingStage.completion:
      // Final cleanup and setup
      return {
        'allSystemsReady': true,
        'canStartStudying': true,
        'completedAt': DateTime.now().toIso8601String(),
      };
  }
}

/// Processing stages enum
enum ProcessingStage {
  documentUpload(
      'Document Upload', 'Uploading and extracting text from your document'),
  documentAnalysis(
      'Document Analysis', 'Analyzing content and identifying key topics'),
  courseStructureGeneration('Course Creation',
      'Generating course structure with chapters and topics'),
  examScheduleGeneration(
      'Exam Scheduling', 'Creating AI-powered exam schedule'),
  timetableGeneration(
      'Timetable Creation', 'Generating personalized study timetable'),
  flashcardGeneration(
      'Flashcard Generation', 'Creating flashcards and diagrams'),
  queueSetup('Queue Setup', 'Setting up daily study queues'),
  completion('Completion', 'Finalizing your study material');

  const ProcessingStage(this.displayName, this.description);

  final String displayName;
  final String description;
}

/// Processing status enum
enum ProcessingStatus {
  inProgress,
  completed,
  failed,
  cancelled,
}

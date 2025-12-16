import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pipeline_state_service.dart';
import 'document_to_study_pipeline_service.dart';
import 'ai_timetable_service.dart';
import 'ai/claude_service.dart';
import 'document_service.dart';
import 'chatgpt_service.dart';
import 'notifications/notification_service.dart';
import '../config/ai_config.dart';

/// Background Pipeline Service
///
/// Manages background execution of document-to-study pipeline:
/// - Registers pipeline tasks with WorkManager
/// - Handles resumption from where errors occurred
/// - Sends notifications on completion/error
/// - Works even when app is closed
class BackgroundPipelineService {
  static const String _pipelineTaskName = 'document_pipeline_task';
  static const String _pipelineRetryTaskName = 'document_pipeline_retry';
  static const String _pendingJobsKey = 'pending_pipeline_job_ids';

  static final BackgroundPipelineService _instance =
      BackgroundPipelineService._internal();
  factory BackgroundPipelineService() => _instance;
  BackgroundPipelineService._internal();

  final PipelineStateService _stateService = PipelineStateService();

  /// Initialize the background pipeline service
  static Future<void> initialize() async {
    debugPrint('🔧 BackgroundPipelineService: Initialized');

    // Check for pending jobs on app startup
    await _instance._checkPendingJobs();
  }

  /// Schedule a pipeline job for background execution
  Future<void> schedulePipelineJob({
    required String jobId,
    required String documentPath,
  }) async {
    // Store job ID for tracking
    final prefs = await SharedPreferences.getInstance();
    final pendingJobs = prefs.getStringList(_pendingJobsKey) ?? [];
    if (!pendingJobs.contains(jobId)) {
      pendingJobs.add(jobId);
      await prefs.setStringList(_pendingJobsKey, pendingJobs);
    }

    // Register one-off task with WorkManager
    await Workmanager().registerOneOffTask(
      '$_pipelineTaskName:$jobId',
      _pipelineTaskName,
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      inputData: {
        'jobId': jobId,
        'documentPath': documentPath,
      },
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 10),
      existingWorkPolicy: ExistingWorkPolicy.keep,
      tag: 'pipeline',
    );

    debugPrint('📋 Scheduled background pipeline job: $jobId');
  }

  /// Schedule a retry for a failed pipeline job
  Future<void> scheduleRetry({
    required String jobId,
    Duration delay = const Duration(seconds: 30),
  }) async {
    final job = await _stateService.getPipelineJob(jobId);
    if (job == null) return;

    if (!await _stateService.canRetry(jobId)) {
      debugPrint('❌ Job $jobId cannot be retried (max retries exceeded)');
      return;
    }

    // Prepare job for retry
    await _stateService.prepareForRetry(jobId);

    // Schedule retry task
    await Workmanager().registerOneOffTask(
      '$_pipelineRetryTaskName:$jobId',
      _pipelineRetryTaskName,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      inputData: {
        'jobId': jobId,
        'documentPath': job.documentPath,
      },
      initialDelay: delay,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 30),
      existingWorkPolicy: ExistingWorkPolicy.replace,
      tag: 'pipeline_retry',
    );

    debugPrint(
        '🔄 Scheduled pipeline retry for job: $jobId in ${delay.inSeconds}s');
  }

  /// Cancel a pending pipeline job
  Future<void> cancelJob(String jobId) async {
    await Workmanager().cancelByUniqueName('$_pipelineTaskName:$jobId');
    await Workmanager().cancelByUniqueName('$_pipelineRetryTaskName:$jobId');

    // Remove from pending jobs
    final prefs = await SharedPreferences.getInstance();
    final pendingJobs = prefs.getStringList(_pendingJobsKey) ?? [];
    pendingJobs.remove(jobId);
    await prefs.setStringList(_pendingJobsKey, pendingJobs);

    debugPrint('❌ Cancelled pipeline job: $jobId');
  }

  /// Check for pending jobs on app startup
  Future<void> _checkPendingJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final pendingJobIds = prefs.getStringList(_pendingJobsKey) ?? [];

    if (pendingJobIds.isEmpty) return;

    debugPrint('📋 Found ${pendingJobIds.length} pending pipeline jobs');

    for (final jobId in pendingJobIds) {
      final job = await _stateService.getPipelineJob(jobId);
      if (job == null) {
        // Job not found, remove from pending
        pendingJobIds.remove(jobId);
        continue;
      }

      switch (job.status) {
        case PipelineStatus.completed:
          // Job completed, clean up
          pendingJobIds.remove(jobId);
          break;
        case PipelineStatus.failed:
        case PipelineStatus.cancelled:
          // Job failed or cancelled, clean up
          pendingJobIds.remove(jobId);
          break;
        case PipelineStatus.error:
          // Job has error, schedule retry if possible
          if (await _stateService.canRetry(jobId)) {
            await scheduleRetry(jobId: jobId);
          }
          break;
        case PipelineStatus.inProgress:
        case PipelineStatus.pending:
          // Job was interrupted, reschedule
          await schedulePipelineJob(
            jobId: jobId,
            documentPath: job.documentPath,
          );
          break;
      }
    }

    await prefs.setStringList(_pendingJobsKey, pendingJobIds);
  }

  /// Get all pending job IDs
  Future<List<String>> getPendingJobIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_pendingJobsKey) ?? [];
  }
}

/// Background task handler for pipeline execution
/// This is called by WorkManager when a pipeline task runs
@pragma('vm:entry-point')
Future<bool> executePipelineTask(
    String task, Map<String, dynamic>? inputData) async {
  debugPrint('🚀 Executing background pipeline task: $task');

  if (inputData == null) {
    debugPrint('❌ No input data for pipeline task');
    return false;
  }

  final jobId = inputData['jobId'] as String?;
  final documentPath = inputData['documentPath'] as String?;

  if (jobId == null || documentPath == null) {
    debugPrint('❌ Missing jobId or documentPath');
    return false;
  }

  try {
    // Create pipeline service
    final pipelineService = DocumentToStudyPipelineService(
      timetable: AITimetableService(
        claudeService: ClaudeService(),
        documentService: DocumentService(
          chatGPTService: ChatGPTService(apiKey: AIConfig.openAIKey),
        ),
      ),
    );

    // Resume pipeline from last checkpoint
    await pipelineService.resumePipeline(jobId);

    // Clean up pending job
    final prefs = await SharedPreferences.getInstance();
    final pendingJobs = prefs.getStringList('pending_pipeline_job_ids') ?? [];
    pendingJobs.remove(jobId);
    await prefs.setStringList('pending_pipeline_job_ids', pendingJobs);

    debugPrint('✅ Pipeline task completed: $jobId');
    return true;
  } catch (e, stackTrace) {
    debugPrint('❌ Pipeline task failed: $e');
    debugPrint('Stack trace: $stackTrace');

    // Check if should retry
    final stateService = PipelineStateService();
    if (await stateService.canRetry(jobId)) {
      // Schedule automatic retry
      await BackgroundPipelineService().scheduleRetry(
        jobId: jobId,
        delay: Duration(
            seconds: 30 * (2 << (inputData['retryCount'] as int? ?? 0))),
      );
    } else {
      // Mark as failed and notify user
      await stateService.markFailed(
        jobId: jobId,
        reason: 'Maximum retry attempts exceeded: $e',
      );

      // Send failure notification
      try {
        final job = await stateService.getPipelineJob(jobId);
        await NotificationService().showLocalNotification(
          title: '❌ Course Generation Failed',
          body:
              'Could not complete "${job?.documentName ?? 'your document'}". Please try again.',
          data: {
            'type': 'pipeline_failed',
            'jobId': jobId,
          },
        );
      } catch (_) {}
    }

    return false;
  }
}

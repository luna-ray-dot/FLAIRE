import 'dart:io';
import 'package:workmanager/workmanager.dart';
import '../utils/logger.dart';
import 'premium_ai_service.dart';
import 'gemini_service.dart';
import 'notifications/notification_service.dart';

class BackgroundTaskService {
  static final BackgroundTaskService _instance =
      BackgroundTaskService._internal();
  factory BackgroundTaskService() => _instance;
  BackgroundTaskService._internal();

  static const String _generateImageTask = 'generateImageTask';
  static const String _generateVideoTask = 'generateVideoTask';

  Future<void> initialize() async {
    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: false,
      );
      Logger.info('Background task service initialized');
    } catch (e) {
      Logger.error('Failed to initialize background tasks: $e');
    }
  }

  Future<void> scheduleImageGeneration({
    required String prompt,
    required String taskId,
  }) async {
    try {
      await Workmanager().registerOneOffTask(
        taskId,
        _generateImageTask,
        inputData: {
          'prompt': prompt,
          'taskId': taskId,
          'type': 'image',
        },
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
      );
      Logger.info('Scheduled image generation: $taskId');
    } catch (e) {
      Logger.error('Error scheduling image generation: $e');
    }
  }

  Future<void> scheduleVideoGeneration({
    required String prompt,
    required String taskId,
  }) async {
    try {
      await Workmanager().registerOneOffTask(
        taskId,
        _generateVideoTask,
        inputData: {
          'prompt': prompt,
          'taskId': taskId,
          'type': 'video',
        },
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
      );
      Logger.info('Scheduled video generation: $taskId');
    } catch (e) {
      Logger.error('Error scheduling video generation: $e');
    }
  }

  Future<void> cancelTask(String taskId) async {
    try {
      await Workmanager().cancelByUniqueName(taskId);
      Logger.info('Cancelled task: $taskId');
    } catch (e) {
      Logger.error('Error cancelling task: $e');
    }
  }

  Future<void> cancelAllTasks() async {
    try {
      await Workmanager().cancelAll();
      Logger.info('Cancelled all background tasks');
    } catch (e) {
      Logger.error('Error cancelling all tasks: $e');
    }
  }
}

// Background task callback dispatcher
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      Logger.info('Background task started: $task');

      final prompt = inputData?['prompt'] as String?;
      final taskId = inputData?['taskId'] as String?;
      final type = inputData?['type'] as String?;

      if (prompt == null || taskId == null) {
        Logger.error('Invalid task data');
        return Future.value(false);
      }

      final aiService = PremiumAIService();
      await NotificationService.initialize();

      if (type == 'image') {
        await NotificationService.notifyGenerationStarted('image');
        final imagePath = await aiService.generateImage(prompt);
        await NotificationService.notifyImageGenerated(imagePath);
      } else if (type == 'video') {
        await NotificationService.notifyGenerationStarted('video');

        // Use GeminiService with Veo 2 for video generation
        final geminiService = GeminiService();
        final result = await geminiService.generateVideo(
          prompt: prompt,
          durationSeconds: 5,
          aspectRatio: VideoAspectRatio.landscape,
        );

        if (result.isSuccess && result.data != null) {
          // Save video to temp file for notification
          final tempDir = Directory.systemTemp;
          final videoFile = File(
              '${tempDir.path}/bg_video_${DateTime.now().millisecondsSinceEpoch}.mp4');
          await videoFile.writeAsBytes(result.data!.bytes);
          await NotificationService.notifyVideoGenerated(videoFile.path);
        } else {
          await NotificationService.notifyGenerationError(
              result.error?.toString() ?? 'Video generation failed');
        }
      }

      Logger.info('Background task completed: $task');
      return Future.value(true);
    } catch (e) {
      Logger.error('Background task error: $e');
      await NotificationService.notifyGenerationError(e.toString());
      return Future.value(false);
    }
  });
}

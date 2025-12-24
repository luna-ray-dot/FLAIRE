import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flaire/services/image_generation_service.dart';
import 'package:flaire/utils/logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Service to handle background image generation with notifications
/// Images continue generating even if the app is closed
class BackgroundImageGenerationService {
  static final BackgroundImageGenerationService _instance =
      BackgroundImageGenerationService._internal();

  factory BackgroundImageGenerationService() => _instance;

  BackgroundImageGenerationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Set the global navigator key for navigation
  void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
    Logger.info('🔑 Navigator key set for background image generation');
  }

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize notifications with app icon
      // Use 'app_icon' which should exist in all Flutter projects
      const androidSettings = AndroidInitializationSettings('app_icon');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _handleNotificationTap,
      );

      _isInitialized = true;
      Logger.info('✅ BackgroundImageGenerationService initialized');
    } catch (e) {
      Logger.warning(
          '⚠️ Failed to initialize notifications: $e - Notifications will be disabled');
      // Continue without notifications - image generation will still work
      _isInitialized = true;
    }
  }

  /// Start background image generation
  Future<String> startImageGeneration({
    required String prompt,
    required String conversationId,
    int width = 1024,
    int height = 1024,
    bool enhance = true,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      throw Exception('User must be authenticated');
    }

    // Create a task document in Firestore
    final taskRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .doc();

    final taskData = {
      'taskId': taskRef.id,
      'userId': userId,
      'conversationId': conversationId,
      'prompt': prompt,
      'width': width,
      'height': height,
      'enhance': enhance,
      'status': 'pending', // pending, processing, completed, failed
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'imageUrl': null,
      'error': null,
    };

    await taskRef.set(taskData);
    Logger.info('📝 Created image generation task: ${taskRef.id}');

    // Start generation in background
    _generateImageInBackground(taskRef.id, taskData);

    return taskRef.id;
  }

  /// Generate image in background (non-blocking)
  Future<void> _generateImageInBackground(
    String taskId,
    Map<String, dynamic> taskData,
  ) async {
    final userId = taskData['userId'] as String;
    final taskRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .doc(taskId);

    try {
      // Update status to processing
      await taskRef.update({
        'status': 'processing',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('🎨 Starting background image generation for task: $taskId');
      Logger.info('📝 Prompt: ${taskData['prompt']}');
      Logger.info('📐 Size: ${taskData['width']}x${taskData['height']}');

      // Generate the image WITH TIMEOUT PROTECTION
      final imageService = ImageGenerationService();

      Logger.info('⏱️ Calling generateImage() with 200s timeout...');
      final imagePath = await imageService
          .generateImage(
        prompt: taskData['prompt'] as String,
        width: taskData['width'] as int,
        height: taskData['height'] as int,
        enhance: taskData['enhance'] as bool,
        throwOnFailure: true,
      )
          .timeout(
        const Duration(seconds: 200), // Slightly longer than function timeout
        onTimeout: () {
          Logger.error('⏱️ ❌ Image generation TIMEOUT after 200 seconds');
          throw TimeoutException(
              'Image generation timed out after 200 seconds');
        },
      );

      Logger.info('📊 generateImage() returned: $imagePath');

      if (imagePath == null || imagePath.isEmpty) {
        Logger.error('❌ Image generation returned null or empty path');
        throw Exception('Image generation returned null or empty path');
      }

      // Update task with success
      Logger.info('💾 Updating Firestore with completed status...');
      await taskRef.update({
        'status': 'completed',
        'imageUrl': imagePath,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('✅ Background image generation completed: $taskId');

      // Send notification
      await _sendCompletionNotification(
        taskId: taskId,
        prompt: taskData['prompt'] as String,
        success: true,
      );
    } catch (e, stackTrace) {
      Logger.error('❌ Background image generation failed: $taskId',
          e.toString(), stackTrace);

      try {
        // GUARANTEED Firestore update - even if other operations fail
        Logger.info('💾 Updating Firestore with failed status...');
        await taskRef.update({
          'status': 'failed',
          'error': e.toString(),
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 10));

        Logger.info('✅ Firestore updated with failure status');
      } catch (updateError) {
        Logger.error(
            '❌ CRITICAL: Failed to update Firestore with error: $updateError');
      }

      try {
        // Send error notification
        Logger.info('📬 Sending error notification...');
        await _sendCompletionNotification(
          taskId: taskId,
          prompt: taskData['prompt'] as String,
          success: false,
          error: e.toString(),
        ).timeout(const Duration(seconds: 10));
        Logger.info('✅ Error notification sent');
      } catch (notifError) {
        Logger.error('❌ Failed to send error notification: $notifError');
      }
    }
  }

  /// Send notification when image generation completes
  Future<void> _sendCompletionNotification({
    required String taskId,
    required String prompt,
    required bool success,
    String? error,
  }) async {
    try {
      // Use simple icon name without @mipmap prefix
      const androidDetails = AndroidNotificationDetails(
        'image_generation',
        'Image Generation',
        channelDescription: 'Notifications for AI image generation',
        importance: Importance.high,
        priority: Priority.high,
        icon: 'app_icon', // Use app_icon instead of @mipmap/ic_launcher
        styleInformation: BigTextStyleInformation(''),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      if (success) {
        await _notifications.show(
          taskId.hashCode,
          '✅ Image Generated!',
          'Your image is ready: "${_truncatePrompt(prompt)}"',
          notificationDetails,
          payload: taskId,
        );
      } else {
        await _notifications.show(
          taskId.hashCode,
          '❌ Image Generation Failed',
          'Failed to generate: "${_truncatePrompt(prompt)}"',
          notificationDetails,
          payload: taskId,
        );
      }

      Logger.info('📬 Notification sent for task: $taskId');
    } catch (e) {
      Logger.warning('⚠️ Failed to send notification: $e - continuing anyway');
      // Don't throw - notifications are optional
    }
  }

  /// Handle notification tap
  void _handleNotificationTap(NotificationResponse response) async {
    final taskId = response.payload;
    if (taskId == null) return;

    Logger.info('👆 User tapped notification for task: $taskId');

    try {
      // Get task data to retrieve conversation ID
      final taskData = await getTaskStatus(taskId);
      if (taskData == null) {
        Logger.warning('⚠️ Task data not found for: $taskId');
        return;
      }

      final conversationId = taskData['conversationId'] as String?;
      if (conversationId == null) {
        Logger.warning('⚠️ Conversation ID not found in task: $taskId');
        return;
      }

      Logger.info('📍 Navigating to conversation: $conversationId');

      // Navigate to AI Tutor chat with specific conversation
      if (_navigatorKey?.currentState != null) {
        _navigatorKey!.currentState!.pushNamed(
          '/ai-tutor-chat',
          arguments: {'conversationId': conversationId},
        );
        Logger.info('✅ Navigation successful to conversation: $conversationId');
      } else {
        Logger.warning(
            '⚠️ Navigator key not available - cannot navigate to conversation');
      }
    } catch (e, stackTrace) {
      Logger.error(
          '❌ Error handling notification tap: $e', e.toString(), stackTrace);
    }
  }

  /// Get task status
  Future<Map<String, dynamic>?> getTaskStatus(String taskId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return null;

    final doc = await _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .doc(taskId)
        .get();

    return doc.data();
  }

  /// Stream task status updates
  Stream<Map<String, dynamic>?> watchTaskStatus(String taskId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.value(null);
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .doc(taskId)
        .snapshots()
        .map((doc) => doc.data());
  }

  /// Get all pending/processing tasks
  Stream<List<Map<String, dynamic>>> watchActiveTasks() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .where('status', whereIn: ['pending', 'processing'])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  /// Cancel a task
  Future<void> cancelTask(String taskId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .doc(taskId)
        .update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    Logger.info('🚫 Task cancelled: $taskId');
  }

  /// Clean up old completed tasks (older than 7 days)
  Future<void> cleanupOldTasks() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));

    final oldTasks = await _firestore
        .collection('users')
        .doc(userId)
        .collection('imageGenerationTasks')
        .where('status', whereIn: ['completed', 'failed', 'cancelled'])
        .where('createdAt', isLessThan: Timestamp.fromDate(sevenDaysAgo))
        .get();

    final batch = _firestore.batch();
    for (final doc in oldTasks.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
    Logger.info('🧹 Cleaned up ${oldTasks.docs.length} old tasks');
  }

  String _truncatePrompt(String prompt, {int maxLength = 50}) {
    if (prompt.length <= maxLength) return prompt;
    return '${prompt.substring(0, maxLength)}...';
  }
}

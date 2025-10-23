import 'package:flutter/material.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../services/integration_service.dart';
import '../services/performance_service.dart';
import '../models/student_profile.dart';
import '../models/course.dart';
import '../models/flashcard_session.dart';
import '../models/exam.dart';

/// UI Integration service that connects ChatGPT functions with UI components
class UIIntegrationService {
  UIIntegrationService({
    required IntegrationService integrationService,
    required PerformanceService performanceService,
  })  : _integrationService = integrationService,
        _performanceService = performanceService;
  final IntegrationService _integrationService;
  final PerformanceService _performanceService;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  // ============================================================================
  // ONBOARDING UI INTEGRATION
  // ============================================================================

  /// Complete onboarding with loading state and error handling
  Future<Result<StudentProfile>> completeOnboardingWithUI({
    required String userId,
    required Map<String, String> answers,
    required BuildContext context,
    required VoidCallback onLoading,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();

      // Check cache first
      final cacheKey = 'onboarding_$userId';
      final cachedResult =
          await _performanceService.getCachedData<StudentProfile>(cacheKey);
      if (cachedResult.isSuccess) {
        onSuccess();
        return Result.success(cachedResult.data!);
      }

      // Complete onboarding
      final result = await _integrationService.completeOnboarding(
        userId: userId,
        answers: answers,
      );

      if (result.isSuccess) {
        // Cache the result
        await _performanceService.cacheData(
          key: cacheKey,
          data: result.data!,
          expiry: const Duration(days: 30),
          persistToDisk: true,
        );

        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Onboarding completed successfully!');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Complete onboarding with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to complete onboarding: $e');
    }
  }

  // ============================================================================
  // DOCUMENT PROCESSING UI INTEGRATION
  // ============================================================================

  /// Process document with loading state and progress tracking
  Future<Result<Course>> processDocumentWithUI({
    required String userId,
    required String filePath,
    required String fileName,
    required BuildContext context,
    required VoidCallback onLoading,
    required Function(double) onProgress,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();
      onProgress(0.1);

      // Check cache first
      final cacheKey = 'document_${fileName}_$userId';
      final cachedResult =
          await _performanceService.getCachedData<Course>(cacheKey);
      if (cachedResult.isSuccess) {
        onProgress(1.0);
        onSuccess();
        return Result.success(cachedResult.data!);
      }

      onProgress(0.3);

      // Process document
      final result = await _integrationService.processDocument(
        userId: userId,
        filePath: filePath,
        fileName: fileName,
      );

      onProgress(0.8);

      if (result.isSuccess) {
        // Cache the result
        await _performanceService.cacheData(
          key: cacheKey,
          data: result.data!,
          expiry: const Duration(days: 7),
          persistToDisk: true,
        );

        onProgress(1.0);
        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Document processed successfully!');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Process document with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to process document: $e');
    }
  }

  // ============================================================================
  // FLASHCARD SESSION UI INTEGRATION
  // ============================================================================

  /// Start flashcard session with loading state
  Future<Result<FlashcardSession>> startFlashcardSessionWithUI({
    required String userId,
    required String subject,
    required String topic,
    required String sourceMaterial,
    required BuildContext context,
    required VoidCallback onLoading,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();

      // Check rate limit
      if (!_performanceService.isRequestAllowed('flashcard_generation')) {
        const errorMessage =
            'Rate limit exceeded. Please try again in a few minutes.';
        onError(errorMessage);
        if (context.mounted) {
          showErrorSnackBar(context, errorMessage);
        }
        return Result.error(errorMessage);
      }

      // Start session
      final result = await _integrationService.startFlashcardSession(
        userId: userId,
        subject: subject,
        topic: topic,
        sourceMaterial: sourceMaterial,
      );

      if (result.isSuccess) {
        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Flashcard session started!');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Start flashcard session with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to start flashcard session: $e');
    }
  }

  /// Complete flashcard session with loading state
  Future<Result<Map<String, dynamic>>> completeFlashcardSessionWithUI({
    required String sessionId,
    required List<Map<String, dynamic>> answers,
    required BuildContext context,
    required VoidCallback onLoading,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();

      // Complete session
      final result = await _integrationService.completeFlashcardSession(
        sessionId: sessionId,
        answers: answers,
      );

      if (result.isSuccess) {
        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Session completed! Great job!');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Complete flashcard session with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to complete flashcard session: $e');
    }
  }

  // ============================================================================
  // EXAM UI INTEGRATION
  // ============================================================================

  /// Start exam with loading state
  Future<Result<Exam>> startExamWithUI({
    required String userId,
    required String subject,
    required List<Map<String, dynamic>> topicsCovered,
    required BuildContext context,
    required VoidCallback onLoading,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();

      // Check rate limit
      if (!_performanceService.isRequestAllowed('exam_generation')) {
        const errorMessage =
            'Rate limit exceeded. Please try again in a few minutes.';
        onError(errorMessage);
        if (context.mounted) {
          showErrorSnackBar(context, errorMessage);
        }
        return Result.error(errorMessage);
      }

      // Start exam
      final result = await _integrationService.startExam(
        userId: userId,
        subject: subject,
        topicsCovered: topicsCovered,
      );

      if (result.isSuccess) {
        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Exam started! Good luck!');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Start exam with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to start exam: $e');
    }
  }

  /// Complete exam with loading state
  Future<Result<Map<String, dynamic>>> completeExamWithUI({
    required String examId,
    required List<Map<String, dynamic>> studentAnswers,
    required BuildContext context,
    required VoidCallback onLoading,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();

      // Complete exam
      final result = await _integrationService.completeExam(
        examId: examId,
        studentAnswers: studentAnswers,
      );

      if (result.isSuccess) {
        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Exam completed! Results are ready.');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Complete exam with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to complete exam: $e');
    }
  }

  // ============================================================================
  // REVIEW SESSION UI INTEGRATION
  // ============================================================================

  /// Generate review session with loading state
  Future<Result<Map<String, dynamic>>> generateReviewSessionWithUI({
    required String userId,
    required BuildContext context,
    required VoidCallback onLoading,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      onLoading();

      // Check rate limit
      if (!_performanceService.isRequestAllowed('review_generation')) {
        const errorMessage =
            'Rate limit exceeded. Please try again in a few minutes.';
        onError(errorMessage);
        if (context.mounted) {
          showErrorSnackBar(context, errorMessage);
        }
        return Result.error(errorMessage);
      }

      // Generate review session
      final result =
          await _integrationService.generateReviewSession(userId: userId);

      if (result.isSuccess) {
        onSuccess();
        if (context.mounted) {
          showSuccessSnackBar(context, 'Review session generated!');
        }
      } else {
        onError(result.errorMessage!);
        if (context.mounted) {
          showErrorSnackBar(context, result.errorMessage!);
        }
      }

      return result;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Generate review session with UI');
      onError('An unexpected error occurred');
      if (context.mounted) {
        showErrorSnackBar(context, 'An unexpected error occurred');
      }
      return Result.error('Failed to generate review session: $e');
    }
  }

  // ============================================================================
  // LOADING STATES AND UI FEEDBACK
  // ============================================================================

  /// Show loading dialog
  void showLoadingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(message),
          ],
        ),
      ),
    );
  }

  /// Hide loading dialog
  void hideLoadingDialog(BuildContext context) {
    Navigator.of(context).pop();
  }

  /// Show success snackbar
  void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Show error snackbar
  void showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Show confirmation dialog
  Future<bool> showConfirmationDialog(
    BuildContext context,
    String title,
    String message,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Show error dialog
  void showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Show success dialog
  void showSuccessDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // PERFORMANCE MONITORING UI
  // ============================================================================

  /// Show performance statistics dialog
  void showPerformanceDialog(BuildContext context) {
    final cacheStats = _performanceService.getCacheStatistics();
    final performanceStats = _performanceService.getPerformanceStatistics();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Performance Statistics'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Cache Statistics',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('Total Items: ${cacheStats['totalItems']}'),
              Text('Valid Items: ${cacheStats['validItems']}'),
              Text('Expired Items: ${cacheStats['expiredItems']}'),
              Text(
                  'Memory Usage: ${(cacheStats['memoryUsage'] / 1024).toStringAsFixed(1)} KB'),
              const SizedBox(height: 16),
              const Text(
                'Performance Statistics',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...performanceStats.entries.map((entry) {
                final stats = entry.value as Map<String, dynamic>;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${entry.key}:'),
                    Text('  Total Requests: ${stats['totalRequests']}'),
                    Text(
                        '  Average Duration: ${stats['averageDuration']?.toStringAsFixed(1)}ms'),
                    Text('  Median Duration: ${stats['medianDuration']}ms'),
                    const SizedBox(height: 4),
                  ],
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Show rate limit status dialog
  void showRateLimitDialog(BuildContext context, String endpoint) {
    final status = _performanceService.getRateLimitStatus(endpoint);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Rate Limit Status - $endpoint'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Requests Last Minute: ${status['requestsLastMinute']}'),
            Text('Requests Last Hour: ${status['requestsLastHour']}'),
            Text('Total Requests: ${status['totalRequests']}'),
            Text('Is Allowed: ${status['isAllowed'] ? 'Yes' : 'No'}'),
            if (status['nextResetTime'] != null)
              Text('Next Reset: ${status['nextResetTime']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

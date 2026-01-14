import 'dart:io';
import 'package:dio/dio.dart';
import 'logger.dart';
import 'network_helper.dart';

/// Configuration for retry behavior
class RetryConfig {
  /// Maximum number of retry attempts
  final int maxAttempts;

  /// Initial delay before first retry
  final Duration initialDelay;

  /// Maximum delay between retries
  final Duration maxDelay;

  /// Multiplier for exponential backoff
  final double backoffMultiplier;

  /// Whether to check network before retrying
  final bool checkNetworkBeforeRetry;

  const RetryConfig({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(seconds: 30),
    this.backoffMultiplier = 2.0,
    this.checkNetworkBeforeRetry = true,
  });

  /// Aggressive retry for critical operations
  static const RetryConfig aggressive = RetryConfig(
    maxAttempts: 5,
    initialDelay: Duration(seconds: 1),
    maxDelay: Duration(seconds: 60),
    backoffMultiplier: 2.5,
  );

  /// Conservative retry for non-critical operations
  static const RetryConfig conservative = RetryConfig(
    maxAttempts: 2,
    initialDelay: Duration(seconds: 3),
    maxDelay: Duration(seconds: 15),
    backoffMultiplier: 2.0,
  );

  /// No retry
  static const RetryConfig none = RetryConfig(maxAttempts: 0);
}

/// Result of a retry operation
class RetryResult<T> {
  final T? data;
  final bool success;
  final int attempts;
  final Exception? lastError;

  const RetryResult({
    this.data,
    required this.success,
    required this.attempts,
    this.lastError,
  });
}

/// Helper for retrying operations with exponential backoff
class RetryHelper {
  final NetworkHelper _networkHelper = NetworkHelper();

  /// Execute a function with automatic retry on failure
  Future<T> execute<T>({
    required Future<T> Function() operation,
    required String operationName,
    RetryConfig config = const RetryConfig(),
    bool Function(Exception)? shouldRetry,
  }) async {
    Exception? lastException;
    Duration currentDelay = config.initialDelay;

    for (int attempt = 1; attempt <= config.maxAttempts + 1; attempt++) {
      try {
        // Check network before retry (if configured)
        if (config.checkNetworkBeforeRetry && attempt > 1) {
          Logger.info('🔍 Checking network before retry attempt $attempt...');

          final isConnected = await _networkHelper.isConnected();
          if (!isConnected) {
            Logger.warning('⚠️ No network connection - waiting...');

            // Wait for connection (up to delay duration)
            final connected = await _networkHelper.waitForConnection(
              timeout: currentDelay,
            );

            if (!connected) {
              throw NetworkUnavailableException(
                'No internet connection available',
                connectivityType: await _networkHelper.getConnectivityStatus(),
              );
            }
          }
        }

        // Execute the operation
        if (attempt > 1) {
          Logger.info(
              '🔄 Retry attempt $attempt/${config.maxAttempts + 1} for $operationName');
        }

        final result = await operation();

        if (attempt > 1) {
          Logger.info('✅ $operationName succeeded on attempt $attempt');
        }

        return result;
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());

        // Check if we should retry this exception
        if (shouldRetry != null && !shouldRetry(lastException)) {
          Logger.error('❌ $operationName failed with non-retryable error: $e');
          rethrow;
        }

        // Check if this is the last attempt
        if (attempt >= config.maxAttempts + 1) {
          Logger.error(
            '❌ $operationName failed after $attempt attempts',
            null,
            e,
          );
          rethrow;
        }

        // Log retry information
        Logger.warning(
          '⚠️ $operationName failed (attempt $attempt/${config.maxAttempts + 1}): $e',
        );
        Logger.info('⏳ Waiting ${currentDelay.inSeconds}s before retry...');

        // Wait before retry with exponential backoff
        await Future.delayed(currentDelay);

        // Increase delay for next retry (exponential backoff)
        currentDelay = Duration(
          milliseconds:
              (currentDelay.inMilliseconds * config.backoffMultiplier).toInt(),
        );

        // Cap at max delay
        if (currentDelay > config.maxDelay) {
          currentDelay = config.maxDelay;
        }
      }
    }

    // This should never be reached, but just in case
    throw lastException ?? Exception('Unknown error in retry logic');
  }

  /// Execute with result wrapper (doesn't throw on failure)
  Future<RetryResult<T>> executeWithResult<T>({
    required Future<T> Function() operation,
    required String operationName,
    RetryConfig config = const RetryConfig(),
    bool Function(Exception)? shouldRetry,
  }) async {
    int attempts = 0;

    try {
      final result = await execute(
        operation: operation,
        operationName: operationName,
        config: config,
        shouldRetry: shouldRetry,
      );

      return RetryResult(
        data: result,
        success: true,
        attempts: attempts,
      );
    } catch (e) {
      return RetryResult(
        success: false,
        attempts: attempts,
        lastError: e is Exception ? e : Exception(e.toString()),
      );
    }
  }

  /// Check if an exception is retryable (network/timeout errors)
  static bool isRetryableException(Exception exception) {
    // Network-related exceptions
    if (exception is SocketException) return true;
    if (exception is HttpException) return true;
    if (exception is NetworkUnavailableException) return true;

    // Dio-specific exceptions
    if (exception is DioException) {
      switch (exception.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return true;

        case DioExceptionType.badResponse:
          // Retry on server errors (5xx) but not client errors (4xx)
          final statusCode = exception.response?.statusCode;
          return statusCode != null && statusCode >= 500;

        default:
          return false;
      }
    }

    // Check exception message for network-related keywords
    final message = exception.toString().toLowerCase();
    return message.contains('connection') ||
        message.contains('network') ||
        message.contains('timeout') ||
        message.contains('socket') ||
        message.contains('resolve host');
  }
}

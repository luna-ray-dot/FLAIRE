import 'dart:async';

/// API fallback service for handling rate limits and failures
///
/// Provides:
/// - Exponential backoff retry logic
/// - Circuit breaker pattern
/// - Graceful degradation
/// - User-friendly error messages
class APIFallbackService {
  // Circuit breaker state
  CircuitBreakerState _circuitState = CircuitBreakerState.closed;
  int _failureCount = 0;
  DateTime? _lastFailureTime;

  // Circuit breaker thresholds
  static const int _failureThreshold = 5; // Open circuit after 5 failures
  static const Duration _circuitResetDuration =
      Duration(minutes: 5); // Reset after 5 minutes

  // Retry configuration
  static const int _maxRetries = 3;
  static const Duration _baseRetryDelay = Duration(seconds: 2);
  static const double _retryMultiplier = 2.0;

  /// Execute a function with automatic retry and circuit breaker protection
  ///
  /// Usage:
  /// ```dart
  /// final result = await APIFallbackService().executeWithFallback<String>(
  ///   operation: () => chatGPTService.sendChatMessage(messages: messages),
  ///   fallback: () => 'Sorry, I am temporarily unavailable. Please try again later.',
  ///   operationName: 'AI Chat',
  /// );
  /// ```
  Future<T> executeWithFallback<T>({
    required Future<T> Function() operation,
    required T Function() fallback,
    required String operationName,
    int? maxRetries,
  }) async {
    final retries = maxRetries ?? _maxRetries;

    // Check circuit breaker state
    _updateCircuitState();

    if (_circuitState == CircuitBreakerState.open) {
      print('⚠️ Circuit breaker OPEN for $operationName. Using fallback.');
      return fallback();
    }

    // Attempt operation with retry
    for (var attempt = 0; attempt <= retries; attempt++) {
      try {
        final result = await operation();

        // Success! Reset failure count
        _failureCount = 0;
        if (_circuitState == CircuitBreakerState.halfOpen) {
          _circuitState = CircuitBreakerState.closed;
          print('✅ Circuit breaker CLOSED for $operationName');
        }

        return result;
      } on RateLimitException {
        print(
            '⚠️ Rate limit hit for $operationName (attempt ${attempt + 1}/$retries)');

        if (attempt == retries) {
          // Last attempt failed - use fallback
          _recordFailure();
          return fallback();
        }

        // Wait before retry (exponential backoff)
        final delay = _calculateRetryDelay(attempt);
        print('   Retrying in ${delay.inSeconds}s...');
        await Future.delayed(delay);
      } on TimeoutException {
        print(
            '⏱️ Timeout for $operationName (attempt ${attempt + 1}/$retries)');

        if (attempt == retries) {
          _recordFailure();
          return fallback();
        }

        final delay = _calculateRetryDelay(attempt);
        await Future.delayed(delay);
      } catch (e) {
        print(
            '❌ Error in $operationName (attempt ${attempt + 1}/$retries): $e');

        if (attempt == retries) {
          _recordFailure();
          return fallback();
        }

        final delay = _calculateRetryDelay(attempt);
        await Future.delayed(delay);
      }
    }

    // Should never reach here, but just in case
    _recordFailure();
    return fallback();
  }

  /// Execute with streaming fallback
  ///
  /// For streaming operations, falls back to a simple message stream
  Stream<T> executeStreamWithFallback<T>({
    required Stream<T> Function() operation,
    required Stream<T> Function() fallback,
    required String operationName,
  }) async* {
    _updateCircuitState();

    if (_circuitState == CircuitBreakerState.open) {
      print(
          '⚠️ Circuit breaker OPEN for $operationName. Using fallback stream.');
      yield* fallback();
      return;
    }

    try {
      await for (final item in operation()) {
        yield item;
      }

      // Success
      _failureCount = 0;
      if (_circuitState == CircuitBreakerState.halfOpen) {
        _circuitState = CircuitBreakerState.closed;
        print('✅ Circuit breaker CLOSED for $operationName');
      }
    } catch (e) {
      print('❌ Stream error in $operationName: $e');
      _recordFailure();
      yield* fallback();
    }
  }

  /// Calculate retry delay with exponential backoff
  Duration _calculateRetryDelay(int attempt) {
    final multiplier = _retryMultiplier * attempt;
    final delayMs = (_baseRetryDelay.inMilliseconds * multiplier).toInt();
    return Duration(milliseconds: delayMs);
  }

  /// Record a failure and update circuit breaker state
  void _recordFailure() {
    _failureCount++;
    _lastFailureTime = DateTime.now();

    if (_failureCount >= _failureThreshold) {
      _circuitState = CircuitBreakerState.open;
      print(
          '🔴 Circuit breaker OPENED ($_failureCount failures). Will reset in ${_circuitResetDuration.inMinutes} minutes.');
    }
  }

  /// Update circuit breaker state based on time
  void _updateCircuitState() {
    if (_circuitState == CircuitBreakerState.open && _lastFailureTime != null) {
      final timeSinceFailure = DateTime.now().difference(_lastFailureTime!);

      if (timeSinceFailure >= _circuitResetDuration) {
        _circuitState = CircuitBreakerState.halfOpen;
        print('🟡 Circuit breaker HALF-OPEN. Testing with next request...');
      }
    }
  }

  /// Get user-friendly error message based on error type
  static String getUserFriendlyMessage(dynamic error) {
    if (error is RateLimitException) {
      return 'You\'ve made too many requests. Please wait a few minutes and try again.';
    }

    if (error is TimeoutException) {
      return 'The request took too long. Please check your internet connection and try again.';
    }

    if (error is NetworkException) {
      return 'Unable to connect to the server. Please check your internet connection.';
    }

    if (error.toString().contains('429')) {
      return 'Service is temporarily busy. Please try again in a few minutes.';
    }

    if (error.toString().contains('500') || error.toString().contains('503')) {
      return 'The service is temporarily unavailable. Please try again later.';
    }

    if (error.toString().contains('401') || error.toString().contains('403')) {
      return 'Authentication error. Please log out and log in again.';
    }

    // Generic error
    return 'Something went wrong. Please try again later.';
  }

  /// Check if service is healthy (circuit breaker is closed)
  bool get isHealthy => _circuitState == CircuitBreakerState.closed;

  /// Get current circuit breaker state
  CircuitBreakerState get circuitState => _circuitState;

  /// Get failure count
  int get failureCount => _failureCount;

  /// Manually reset the circuit breaker
  void reset() {
    _failureCount = 0;
    _circuitState = CircuitBreakerState.closed;
    _lastFailureTime = null;
    print('🔄 Circuit breaker manually reset');
  }
}

/// Circuit breaker states
enum CircuitBreakerState {
  /// Circuit is closed - requests flow normally
  closed,

  /// Circuit is open - requests are blocked, fallback is used
  open,

  /// Circuit is half-open - testing if service has recovered
  halfOpen,
}

/// Rate limit exception
class RateLimitException implements Exception {
  final String message;
  final Duration? retryAfter;

  RateLimitException(this.message, {this.retryAfter});

  @override
  String toString() => 'RateLimitException: $message';
}

/// Network exception
class NetworkException implements Exception {
  final String message;

  NetworkException(this.message);

  @override
  String toString() => 'NetworkException: $message';
}

/// Extension on String for error type checking
extension ErrorTypeExtension on String {
  bool get isRateLimitError =>
      contains('429') ||
      contains('rate limit') ||
      contains('too many requests');

  bool get isTimeoutError =>
      contains('timeout') || contains('timed out') || contains('deadline');

  bool get isNetworkError =>
      contains('network') ||
      contains('connection') ||
      contains('socket') ||
      contains('SocketException');

  bool get isServerError =>
      contains('500') || contains('502') || contains('503') || contains('504');
}

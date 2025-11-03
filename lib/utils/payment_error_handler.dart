import 'dart:async';
import 'dart:math';
import '../utils/logger.dart';

/// Payment-specific exceptions with user-friendly messages
class PaymentException implements Exception {
  final String code;
  final String message;
  final String userMessage;
  final dynamic originalError;

  PaymentException({
    required this.code,
    required this.message,
    required this.userMessage,
    this.originalError,
  });

  @override
  String toString() => 'PaymentException($code): $message';
}

/// Circuit Breaker pattern for payment gateways
class CircuitBreaker {
  final int failureThreshold;
  final Duration recoveryTimeout;

  int _failureCount = 0;
  DateTime? _lastFailureTime;
  bool _isOpen = false;

  CircuitBreaker({
    required this.failureThreshold,
    required this.recoveryTimeout,
  });

  bool get isOpen => _isOpen;

  Future<T> execute<T>(Future<T> Function() operation) async {
    if (_isOpen) {
      final now = DateTime.now();
      final timeSinceLastFailure = now.difference(_lastFailureTime!);

      if (timeSinceLastFailure > recoveryTimeout) {
        // Try to close circuit after recovery timeout
        _isOpen = false;
        _failureCount = 0;
        Logger.info('Circuit breaker recovered, attempting operation');
      } else {
        throw PaymentException(
          code: 'CIRCUIT_OPEN',
          message:
              'Circuit breaker is open, payment gateway temporarily unavailable',
          userMessage:
              'Payment service temporarily unavailable. Please try again in a few minutes.',
        );
      }
    }

    try {
      final result = await operation();
      // Success - reset failure count
      _failureCount = 0;
      return result;
    } catch (e) {
      _failureCount++;
      _lastFailureTime = DateTime.now();

      if (_failureCount >= failureThreshold) {
        _isOpen = true;
        Logger.error(
          'Circuit breaker opened after $failureThreshold failures',
          null,
          e,
        );
      }

      rethrow;
    }
  }

  void reset() {
    _failureCount = 0;
    _isOpen = false;
    _lastFailureTime = null;
  }
}

/// Comprehensive payment error handler with retry logic and user-friendly messages
class PaymentErrorHandler {
  static const int maxRetries = 3;
  static const Duration initialDelay = Duration(seconds: 1);
  static const Duration maxDelay = Duration(seconds: 30);

  // Circuit breakers for different payment gateways
  static final CircuitBreaker stripeCircuit = CircuitBreaker(
    failureThreshold: 5,
    recoveryTimeout: Duration(minutes: 2),
  );

  static final CircuitBreaker flutterwaveCircuit = CircuitBreaker(
    failureThreshold: 5,
    recoveryTimeout: Duration(minutes: 2),
  );

  /// Retry an operation with exponential backoff
  static Future<T> retryWithBackoff<T>({
    required Future<T> Function() operation,
    int maxAttempts = maxRetries,
    Duration? initialDelayOverride,
    bool Function(dynamic error)? shouldRetry,
  }) async {
    int attempt = 0;
    Duration delay = initialDelayOverride ?? initialDelay;

    while (true) {
      try {
        attempt++;
        Logger.info('Payment operation attempt $attempt/$maxAttempts');
        return await operation();
      } catch (error) {
        final isLastAttempt = attempt >= maxAttempts;
        final shouldRetryError =
            shouldRetry?.call(error) ?? _isRetryableError(error);

        if (isLastAttempt || !shouldRetryError) {
          Logger.error(
            'Payment operation failed after $attempt attempts',
            null,
            error,
          );
          rethrow;
        }

        // Calculate exponential backoff with jitter
        final backoff = _calculateBackoff(attempt, delay);
        Logger.warning(
          'Payment operation failed (attempt $attempt), retrying in ${backoff.inSeconds}s',
          null,
          error,
        );

        await Future.delayed(backoff);
        delay = delay * 2; // Exponential backoff
      }
    }
  }

  /// Calculate backoff with jitter to avoid thundering herd
  static Duration _calculateBackoff(int attempt, Duration baseDelay) {
    final exponentialDelay = baseDelay * pow(2, attempt - 1);
    final capped = exponentialDelay > maxDelay ? maxDelay : exponentialDelay;

    // Add jitter (±25%)
    final jitterFactor = 0.75 + (Random().nextDouble() * 0.5);
    final withJitter = capped * jitterFactor;

    return withJitter;
  }

  /// Determine if an error is retryable
  static bool _isRetryableError(dynamic error) {
    if (error is PaymentException) {
      // Don't retry validation errors, auth failures, etc.
      final nonRetryableCodes = [
        'INVALID_CARD',
        'CARD_DECLINED',
        'INSUFFICIENT_FUNDS',
        'INVALID_API_KEY',
        'AUTHENTICATION_FAILED',
        'VALIDATION_ERROR',
      ];

      return !nonRetryableCodes.contains(error.code);
    }

    // Retry network errors, timeouts, etc.
    return error is TimeoutException ||
        error.toString().contains('network') ||
        error.toString().contains('connection');
  }

  /// Convert technical errors to user-friendly messages
  static String getUserMessage(dynamic error) {
    if (error is PaymentException) {
      return error.userMessage;
    }

    if (error is TimeoutException) {
      return 'Payment request timed out. Please check your internet connection and try again.';
    }

    if (error.toString().contains('network') ||
        error.toString().contains('connection')) {
      return 'Network error occurred. Please check your internet connection and try again.';
    }

    if (error.toString().contains('stripe')) {
      return 'Payment processing error. Please try again or use a different payment method.';
    }

    // Generic fallback
    return 'An unexpected error occurred. Please try again later.';
  }

  /// Get payment exception code from error
  static String getErrorCode(dynamic error) {
    if (error is PaymentException) {
      return error.code;
    }

    if (error is TimeoutException) {
      return 'TIMEOUT';
    }

    if (error.toString().contains('network')) {
      return 'NETWORK_ERROR';
    }

    return 'UNKNOWN_ERROR';
  }

  /// Check if error indicates payment was processed (avoid double charging)
  static bool wasPaymentProcessed(dynamic error) {
    if (error is PaymentException) {
      // Check for idempotency-related codes
      final processedCodes = [
        'ALREADY_PROCESSED',
        'DUPLICATE_TRANSACTION',
        'IDEMPOTENCY_KEY_USED',
      ];
      return processedCodes.contains(error.code);
    }
    return false;
  }

  /// Create standard payment exceptions for common scenarios
  static PaymentException cardDeclined({String? reason}) => PaymentException(
        code: 'CARD_DECLINED',
        message: 'Card was declined${reason != null ? ': $reason' : ''}',
        userMessage: reason ??
            'Your card was declined. Please try a different payment method.',
      );

  static PaymentException insufficientFunds() => PaymentException(
        code: 'INSUFFICIENT_FUNDS',
        message: 'Insufficient funds on card',
        userMessage: 'Insufficient funds. Please use a different card.',
      );

  static PaymentException invalidCard() => PaymentException(
        code: 'INVALID_CARD',
        message: 'Invalid card details',
        userMessage:
            'Invalid card details. Please check your card information.',
      );

  static PaymentException networkError() => PaymentException(
        code: 'NETWORK_ERROR',
        message: 'Network connection failed',
        userMessage:
            'Network error. Please check your internet connection and try again.',
      );

  static PaymentException serverError() => PaymentException(
        code: 'SERVER_ERROR',
        message: 'Payment server error',
        userMessage:
            'Payment service temporarily unavailable. Please try again later.',
      );

  static PaymentException invalidApiKey() => PaymentException(
        code: 'INVALID_API_KEY',
        message: 'Payment gateway API key is invalid',
        userMessage: 'Payment configuration error. Please contact support.',
      );

  static PaymentException timeout() => PaymentException(
        code: 'TIMEOUT',
        message: 'Payment request timed out',
        userMessage: 'Request timed out. Please try again.',
      );

  /// Log payment error with structured data for monitoring
  static void logPaymentError({
    required String gateway,
    required String operation,
    required dynamic error,
    Map<String, dynamic>? metadata,
  }) {
    final errorData = {
      'gateway': gateway,
      'operation': operation,
      'error_code': getErrorCode(error),
      'error_message': error.toString(),
      'was_processed': wasPaymentProcessed(error),
      'timestamp': DateTime.now().toIso8601String(),
      ...?metadata,
    };

    Logger.error(
      'Payment error: $gateway/$operation - ${errorData.toString()}',
      null,
      error,
    );
  }

  /// Create a payment exception from Stripe error
  static PaymentException fromStripeError(dynamic error) {
    final errorMessage = error.toString().toLowerCase();

    if (errorMessage.contains('declined')) {
      return cardDeclined();
    } else if (errorMessage.contains('insufficient')) {
      return insufficientFunds();
    } else if (errorMessage.contains('invalid card')) {
      return invalidCard();
    } else if (errorMessage.contains('api key')) {
      return invalidApiKey();
    } else if (errorMessage.contains('timeout')) {
      return timeout();
    } else if (errorMessage.contains('network') ||
        errorMessage.contains('connection')) {
      return networkError();
    }

    return PaymentException(
      code: 'STRIPE_ERROR',
      message: error.toString(),
      userMessage: 'Payment processing error. Please try again.',
      originalError: error,
    );
  }

  /// Create a payment exception from Flutterwave error
  static PaymentException fromFlutterwaveError(dynamic error) {
    final errorMessage = error.toString().toLowerCase();

    if (errorMessage.contains('declined')) {
      return cardDeclined();
    } else if (errorMessage.contains('insufficient')) {
      return insufficientFunds();
    } else if (errorMessage.contains('invalid card')) {
      return invalidCard();
    } else if (errorMessage.contains('api key') ||
        errorMessage.contains('secret key')) {
      return invalidApiKey();
    } else if (errorMessage.contains('timeout')) {
      return timeout();
    } else if (errorMessage.contains('network') ||
        errorMessage.contains('connection')) {
      return networkError();
    }

    return PaymentException(
      code: 'FLUTTERWAVE_ERROR',
      message: error.toString(),
      userMessage: 'Payment processing error. Please try again.',
      originalError: error,
    );
  }
}

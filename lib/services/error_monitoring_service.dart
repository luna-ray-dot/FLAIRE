import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';

/// Error monitoring service using Sentry
/// Captures errors, crashes, and performance metrics
class ErrorMonitoringService {
  static final ErrorMonitoringService _instance =
      ErrorMonitoringService._internal();
  factory ErrorMonitoringService() => _instance;
  ErrorMonitoringService._internal();

  bool _isInitialized = false;
  String? _userId;
  Map<String, dynamic> _userContext = {};

  /// Initialize Sentry error monitoring
  Future<void> initialize({
    String? dsn,
    String environment = 'production',
    double tracesSampleRate = 0.2,
    bool enableAutoPerformanceMonitoring = true,
  }) async {
    if (_isInitialized) {
      Logger.warning('ErrorMonitoringService already initialized');
      return;
    }

    try {
      // Get DSN from environment or parameter
      final sentryDsn = dsn ?? EnvironmentConfig.sentryDsn;

      if (sentryDsn.isEmpty || sentryDsn == 'YOUR_SENTRY_DSN_HERE') {
        Logger.warning('Sentry DSN not configured, error monitoring disabled');
        return;
      }

      await SentryFlutter.init(
        (options) {
          options.dsn = sentryDsn;
          options.environment = environment;
          options.tracesSampleRate = tracesSampleRate;
          // Note: enableAutoPerformanceMonitoring is automatically enabled in newer versions
          options.attachScreenshot = true;
          options.attachViewHierarchy = true;
          options.sendDefaultPii = false; // Don't send PII by default
          options.maxBreadcrumbs = 100;
          options.debug = kDebugMode;

          // Configure integrations
          options.beforeSend = _beforeSend;
          options.beforeBreadcrumb = (breadcrumb, {hint}) {
            return _beforeBreadcrumb(breadcrumb ?? Breadcrumb());
          };
        },
      );

      _isInitialized = true;
      Logger.info('Sentry error monitoring initialized');
    } catch (e, stackTrace) {
      Logger.error('Failed to initialize Sentry', e.toString(), stackTrace);
    }
  }

  /// Filter events before sending to Sentry
  SentryEvent? _beforeSend(SentryEvent event, {dynamic hint}) {
    // Don't send events in debug mode (optional)
    if (kDebugMode && !EnvironmentConfig.sendErrorsInDebug) {
      return null;
    }

    // Add custom context
    event = event.copyWith(
      user: SentryUser(
        id: _userId,
        data: _userContext,
      ),
    );

    return event;
  }

  /// Filter breadcrumbs before adding
  Breadcrumb? _beforeBreadcrumb(Breadcrumb breadcrumb) {
    // Filter out sensitive data from breadcrumbs
    if (breadcrumb.category == 'http' && breadcrumb.data != null) {
      final data = Map<String, dynamic>.from(breadcrumb.data!);

      // Remove sensitive headers
      if (data.containsKey('headers')) {
        final headers = Map<String, String>.from(data['headers']);
        headers.remove('Authorization');
        headers.remove('Cookie');
        data['headers'] = headers;
      }

      return breadcrumb.copyWith(data: data);
    }

    return breadcrumb;
  }

  /// Set user context for error reports
  void setUser({
    required String userId,
    String? email,
    String? username,
    Map<String, dynamic>? additionalData,
  }) {
    _userId = userId;
    _userContext = {
      'email': email,
      'username': username,
      ...?additionalData,
    };

    if (_isInitialized) {
      Sentry.configureScope((scope) {
        scope.setUser(SentryUser(
          id: userId,
          email: email,
          username: username,
          data: additionalData,
        ));
      });
    }

    Logger.info('User context set for error monitoring: $userId');
  }

  /// Clear user context (on logout)
  void clearUser() {
    _userId = null;
    _userContext = {};

    if (_isInitialized) {
      Sentry.configureScope((scope) {
        scope.setUser(null);
      });
    }

    Logger.info('User context cleared');
  }

  /// Set custom context tags
  void setContext(String key, Map<String, dynamic> data) {
    if (_isInitialized) {
      Sentry.configureScope((scope) {
        scope.setContexts(key, data);
      });
    }
  }

  /// Set custom tags
  void setTag(String key, String value) {
    if (_isInitialized) {
      Sentry.configureScope((scope) {
        scope.setTag(key, value);
      });
    }
  }

  /// Add breadcrumb for debugging
  void addBreadcrumb({
    required String message,
    String? category,
    SentryLevel level = SentryLevel.info,
    Map<String, dynamic>? data,
  }) {
    if (_isInitialized) {
      Sentry.addBreadcrumb(Breadcrumb(
        message: message,
        category: category,
        level: level,
        data: data,
        timestamp: DateTime.now().toUtc(),
      ));
    }

    // Also log locally
    Logger.debug('Breadcrumb: $category - $message');
  }

  /// Capture exception
  Future<void> captureException(
    dynamic exception, {
    dynamic stackTrace,
    String? hint,
    SentryLevel level = SentryLevel.error,
    Map<String, dynamic>? extras,
  }) async {
    if (!_isInitialized) {
      Logger.error(
          'Exception not sent (Sentry not initialized)', exception, stackTrace);
      return;
    }

    try {
      await Sentry.captureException(
        exception,
        stackTrace: stackTrace,
        withScope: (scope) {
          scope.level = level;
          if (extras != null) {
            for (final entry in extras.entries) {
              scope.setExtra(entry.key, entry.value);
            }
          }
        },
      );

      Logger.error('Exception captured by Sentry', exception, stackTrace);
    } catch (e) {
      Logger.error('Failed to capture exception in Sentry', e.toString(), null);
    }
  }

  /// Capture message
  Future<void> captureMessage(
    String message, {
    SentryLevel level = SentryLevel.info,
    Map<String, dynamic>? extras,
  }) async {
    if (!_isInitialized) {
      Logger.warning('Message not sent (Sentry not initialized): $message');
      return;
    }

    try {
      await Sentry.captureMessage(
        message,
        level: level,
        withScope: (scope) {
          if (extras != null) {
            for (final entry in extras.entries) {
              scope.setExtra(entry.key, entry.value);
            }
          }
        },
      );

      Logger.info('Message captured by Sentry: $message');
    } catch (e) {
      Logger.error('Failed to capture message in Sentry', e.toString(), null);
    }
  }

  /// Start performance transaction
  ISentrySpan? startTransaction({
    required String name,
    required String operation,
    Map<String, dynamic>? data,
  }) {
    if (!_isInitialized) return null;

    final transaction = Sentry.startTransaction(
      name,
      operation,
      bindToScope: true,
    );

    if (data != null) {
      for (final entry in data.entries) {
        transaction.setData(entry.key, entry.value);
      }
    }

    addBreadcrumb(
      message: 'Transaction started: $name',
      category: 'performance',
      data: data,
    );

    return transaction;
  }

  /// Finish performance transaction
  Future<void> finishTransaction(
    ISentrySpan transaction, {
    SpanStatus? status,
  }) async {
    if (!_isInitialized) return;

    await transaction.finish(status: status ?? SpanStatus.ok());

    addBreadcrumb(
      message: 'Transaction finished: ${transaction.context.description}',
      category: 'performance',
      data: {
        'duration': transaction.endTimestamp
            ?.difference(transaction.startTimestamp)
            .inMilliseconds,
        'status': status.toString(),
      },
    );
  }

  /// Capture network request
  Future<void> captureNetworkRequest({
    required String url,
    required String method,
    int? statusCode,
    Duration? duration,
    Map<String, String>? headers,
    dynamic requestBody,
    dynamic responseBody,
    dynamic error,
  }) async {
    addBreadcrumb(
      message: '$method $url',
      category: 'http',
      level: error != null ? SentryLevel.error : SentryLevel.info,
      data: {
        'url': url,
        'method': method,
        'status_code': statusCode,
        'duration_ms': duration?.inMilliseconds,
        if (error != null) 'error': error.toString(),
      },
    );

    if (error != null) {
      await captureException(
        error,
        hint: 'HTTP $method $url failed',
        level: SentryLevel.warning,
        extras: {
          'url': url,
          'method': method,
          'status_code': statusCode,
        },
      );
    }
  }

  /// Capture AI interaction
  Future<void> captureAIInteraction({
    required String model,
    required String prompt,
    String? response,
    int? tokensUsed,
    Duration? duration,
    dynamic error,
  }) async {
    addBreadcrumb(
      message: 'AI interaction: $model',
      category: 'ai',
      level: error != null ? SentryLevel.error : SentryLevel.info,
      data: {
        'model': model,
        'prompt_length': prompt.length,
        'response_length': response?.length,
        'tokens_used': tokensUsed,
        'duration_ms': duration?.inMilliseconds,
        if (error != null) 'error': error.toString(),
      },
    );

    if (error != null) {
      await captureException(
        error,
        hint: 'AI interaction with $model failed',
        level: SentryLevel.warning,
        extras: {
          'model': model,
          'tokens_used': tokensUsed,
        },
      );
    }
  }

  /// Capture payment event
  Future<void> capturePaymentEvent({
    required String provider,
    required String eventType,
    required double amount,
    required String currency,
    bool success = true,
    dynamic error,
  }) async {
    addBreadcrumb(
      message: 'Payment $eventType: $provider',
      category: 'payment',
      level: success ? SentryLevel.info : SentryLevel.error,
      data: {
        'provider': provider,
        'event_type': eventType,
        'amount': amount,
        'currency': currency,
        'success': success,
        if (error != null) 'error': error.toString(),
      },
    );

    if (error != null) {
      await captureException(
        error,
        hint: 'Payment $eventType failed',
        level: SentryLevel.error,
        extras: {
          'provider': provider,
          'amount': amount,
          'currency': currency,
        },
      );
    }
  }

  /// Capture performance metric
  void capturePerformanceMetric({
    required String name,
    required double value,
    String? unit,
    Map<String, dynamic>? tags,
  }) {
    addBreadcrumb(
      message: 'Performance metric: $name',
      category: 'performance',
      data: {
        'metric': name,
        'value': value,
        'unit': unit,
        ...?tags,
      },
    );
  }

  /// Check if monitoring is initialized
  bool get isInitialized => _isInitialized;

  /// Get current user ID
  String? get currentUserId => _userId;

  /// Close Sentry connection
  Future<void> close() async {
    if (_isInitialized) {
      await Sentry.close();
      _isInitialized = false;
      Logger.info('Sentry error monitoring closed');
    }
  }
}

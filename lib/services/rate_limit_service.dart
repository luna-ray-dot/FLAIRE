import 'dart:async';
import 'dart:collection';
import '../config/environment_config.dart';
import '../utils/logger.dart';

/// Token bucket for rate limiting
class _TokenBucket {
  final int capacity;
  final Duration refillDuration;
  int tokens;
  DateTime lastRefill;

  _TokenBucket({
    required this.capacity,
    required this.refillDuration,
  })  : tokens = capacity,
        lastRefill = DateTime.now();

  bool tryConsume(int count) {
    _refill();

    if (tokens >= count) {
      tokens -= count;
      return true;
    }
    return false;
  }

  void _refill() {
    final now = DateTime.now();
    final elapsed = now.difference(lastRefill);
    final refills = elapsed.inMilliseconds ~/ refillDuration.inMilliseconds;

    if (refills > 0) {
      tokens = (tokens + refills).clamp(0, capacity);
      lastRefill = now.add(Duration(
        milliseconds: refills * refillDuration.inMilliseconds,
      ));
    }
  }

  int get availableTokens {
    _refill();
    return tokens;
  }

  Duration get timeUntilNextToken {
    if (tokens >= capacity) return Duration.zero;
    return refillDuration - DateTime.now().difference(lastRefill);
  }
}

/// Rate limit result
class RateLimitResult {
  final bool allowed;
  final int remaining;
  final Duration? retryAfter;
  final String? message;

  const RateLimitResult({
    required this.allowed,
    required this.remaining,
    this.retryAfter,
    this.message,
  });
}

/// Rate limiting service for security and API protection
/// Implements token bucket algorithm per user/resource
class RateLimitService {
  static final RateLimitService _instance = RateLimitService._internal();
  factory RateLimitService() => _instance;
  RateLimitService._internal();

  final Map<String, _TokenBucket> _buckets = {};
  final Map<String, Queue<DateTime>> _requestHistory = {};

  // Default limits
  static const int _defaultApiLimit = 100; // requests per minute
  static const int _defaultAILimit = 20; // requests per minute
  static const int _defaultAuthLimit = 5; // requests per minute
  static const int _defaultPaymentLimit = 10; // requests per hour

  /// Check if API request is allowed
  Future<RateLimitResult> checkApiLimit({
    required String userId,
    String? endpoint,
    int tokensRequired = 1,
  }) async {
    final key = 'api_${userId}_${endpoint ?? "global"}';
    final limit = EnvironmentConfig.apiRateLimit;

    return _checkLimit(
      key: key,
      capacity: limit,
      refillDuration: const Duration(minutes: 1),
      tokensRequired: tokensRequired,
      category: 'API',
    );
  }

  /// Check if AI request is allowed
  Future<RateLimitResult> checkAILimit({
    required String userId,
    String? model,
    int tokensRequired = 1,
  }) async {
    final key = 'ai_${userId}_${model ?? "global"}';
    final limit = EnvironmentConfig.aiRateLimit;

    return _checkLimit(
      key: key,
      capacity: limit,
      refillDuration: const Duration(minutes: 1),
      tokensRequired: tokensRequired,
      category: 'AI',
    );
  }

  /// Check if authentication request is allowed
  Future<RateLimitResult> checkAuthLimit({
    required String identifier, // email, IP, etc.
    int tokensRequired = 1,
  }) async {
    final key = 'auth_$identifier';

    return _checkLimit(
      key: key,
      capacity: _defaultAuthLimit,
      refillDuration: const Duration(minutes: 1),
      tokensRequired: tokensRequired,
      category: 'Auth',
    );
  }

  /// Check if payment request is allowed
  Future<RateLimitResult> checkPaymentLimit({
    required String userId,
    int tokensRequired = 1,
  }) async {
    final key = 'payment_$userId';

    return _checkLimit(
      key: key,
      capacity: _defaultPaymentLimit,
      refillDuration: const Duration(hours: 1),
      tokensRequired: tokensRequired,
      category: 'Payment',
    );
  }

  /// Check if document upload is allowed
  Future<RateLimitResult> checkUploadLimit({
    required String userId,
    int tokensRequired = 1,
  }) async {
    final key = 'upload_$userId';

    return _checkLimit(
      key: key,
      capacity: 20, // 20 uploads per hour
      refillDuration: const Duration(hours: 1),
      tokensRequired: tokensRequired,
      category: 'Upload',
    );
  }

  /// Check if message send is allowed (chat/tutor)
  Future<RateLimitResult> checkMessageLimit({
    required String userId,
    int tokensRequired = 1,
  }) async {
    final key = 'message_$userId';

    return _checkLimit(
      key: key,
      capacity: 60, // 60 messages per minute
      refillDuration: const Duration(minutes: 1),
      tokensRequired: tokensRequired,
      category: 'Message',
    );
  }

  /// Generic rate limit check
  Future<RateLimitResult> _checkLimit({
    required String key,
    required int capacity,
    required Duration refillDuration,
    required int tokensRequired,
    required String category,
  }) async {
    // Get or create bucket
    final bucket = _buckets.putIfAbsent(
      key,
      () => _TokenBucket(
        capacity: capacity,
        refillDuration: refillDuration,
      ),
    );

    // Try to consume tokens
    final allowed = bucket.tryConsume(tokensRequired);
    final remaining = bucket.availableTokens;
    final retryAfter = allowed ? null : bucket.timeUntilNextToken;

    if (!allowed) {
      Logger.warning(
        'Rate limit exceeded: $category for $key. '
        'Retry after: ${retryAfter?.inSeconds}s',
      );
    }

    return RateLimitResult(
      allowed: allowed,
      remaining: remaining,
      retryAfter: retryAfter,
      message: allowed
          ? null
          : 'Rate limit exceeded. Please try again in ${retryAfter?.inSeconds} seconds.',
    );
  }

  /// Track request for abuse detection
  void trackRequest(String userId, String category) {
    final key = '${category}_$userId';
    final history = _requestHistory.putIfAbsent(key, () => Queue<DateTime>());

    // Add current request
    history.add(DateTime.now());

    // Clean old requests (keep last hour)
    final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
    while (history.isNotEmpty && history.first.isBefore(oneHourAgo)) {
      history.removeFirst();
    }

    // Check for abuse (> 1000 requests in an hour)
    if (history.length > 1000) {
      Logger.warning('Potential abuse detected: $userId in $category');
      // Could trigger additional security measures here
    }
  }

  /// Get request count in time window
  int getRequestCount(String userId, String category,
      {Duration window = const Duration(minutes: 1)}) {
    final key = '${category}_$userId';
    final history = _requestHistory[key];
    if (history == null) return 0;

    final cutoff = DateTime.now().subtract(window);
    return history.where((time) => time.isAfter(cutoff)).length;
  }

  /// Check if user is likely abusing the system
  bool isLikelyAbuse(String userId) {
    final categories = ['api', 'ai', 'message', 'upload'];
    int totalRequests = 0;

    for (final category in categories) {
      totalRequests += getRequestCount(
        userId,
        category,
        window: const Duration(minutes: 5),
      );
    }

    // More than 500 requests in 5 minutes is suspicious
    return totalRequests > 500;
  }

  /// Reset limits for a user (admin action)
  void resetLimits(String userId) {
    _buckets.removeWhere((key, _) => key.contains(userId));
    _requestHistory.removeWhere((key, _) => key.contains(userId));
    Logger.info('Rate limits reset for user: $userId');
  }

  /// Get current limit status
  Map<String, dynamic> getLimitStatus(String userId) {
    final status = <String, dynamic>{};

    for (final entry in _buckets.entries) {
      if (entry.key.contains(userId)) {
        final parts = entry.key.split('_');
        final category = parts.first;

        status[category] = {
          'available': entry.value.availableTokens,
          'capacity': entry.value.capacity,
          'next_refill': entry.value.timeUntilNextToken.inSeconds,
        };
      }
    }

    return status;
  }

  /// Clear all rate limit data (for testing)
  void clearAll() {
    _buckets.clear();
    _requestHistory.clear();
    Logger.info('All rate limits cleared');
  }

  /// Dispose service
  void dispose() {
    _buckets.clear();
    _requestHistory.clear();
  }
}

/// Rate limit mixin for services
mixin RateLimitedService {
  final RateLimitService _rateLimiter = RateLimitService();

  Future<T> withRateLimit<T>({
    required String userId,
    required Future<T> Function() action,
    required Future<RateLimitResult> Function() checkLimit,
    String? errorMessage,
  }) async {
    final result = await checkLimit();

    if (!result.allowed) {
      throw RateLimitException(
        message: errorMessage ?? result.message ?? 'Rate limit exceeded',
        retryAfter: result.retryAfter,
        remaining: result.remaining,
      );
    }

    return await action();
  }
}

/// Rate limit exception
class RateLimitException implements Exception {
  final String message;
  final Duration? retryAfter;
  final int remaining;

  RateLimitException({
    required this.message,
    this.retryAfter,
    required this.remaining,
  });

  @override
  String toString() => 'RateLimitException: $message';
}

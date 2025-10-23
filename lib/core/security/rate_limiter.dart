import 'dart:async';
import 'package:flutter/foundation.dart';

/// Rate limiting service to prevent API abuse and protect backend resources.
///
/// Features:
/// - Per-user request tracking with configurable limits
/// - Automatic cleanup of expired request logs
/// - Thread-safe implementation
/// - Memory-efficient design with automatic purging
///
/// Usage:
/// ```dart
/// final rateLimiter = RateLimiter.instance;
///
/// if (!rateLimiter.allowRequest('userId123', endpoint: 'chatgpt')) {
///   throw RateLimitException('Too many requests. Please try again later.');
/// }
///
/// // Proceed with API call
/// await chatGPTService.sendMessage(message);
/// ```
class RateLimiter {
  static final RateLimiter instance = RateLimiter._internal();

  factory RateLimiter() => instance;

  RateLimiter._internal() {
    _startCleanupTimer();
  }

  // ============================================================================
  // CONFIGURATION
  // ============================================================================

  /// Maximum requests per minute per user (default)
  static const int maxRequestsPerMinute = 60;

  /// Maximum ChatGPT API requests per minute per user
  static const int chatgptLimit = 20;

  /// Maximum Firestore writes per minute per user
  static const int firestoreWriteLimit = 100;

  /// Maximum file uploads per minute per user
  static const int fileUploadLimit = 10;

  /// Time window for rate limiting (in minutes)
  static const int rateLimitWindowMinutes = 1;

  /// Cleanup interval for expired logs (in minutes)
  static const int cleanupIntervalMinutes = 5;

  // ============================================================================
  // STATE
  // ============================================================================

  /// Request logs: Map<userId, Map<endpoint, List<DateTime>>>
  final Map<String, Map<String, List<DateTime>>> _requestLogs = {};

  /// Cleanup timer
  Timer? _cleanupTimer;

  /// Statistics
  int _totalRequests = 0;
  int _blockedRequests = 0;
  int _uniqueUsers = 0;

  // ============================================================================
  // PUBLIC API
  // ============================================================================

  /// Check if a request is allowed for the given user and endpoint.
  ///
  /// Returns `true` if the request is allowed, `false` if rate limit exceeded.
  ///
  /// Parameters:
  /// - [userId]: The unique identifier of the user making the request
  /// - [endpoint]: Optional endpoint name for granular rate limiting (e.g., 'chatgpt', 'firestore', 'upload')
  /// - [limit]: Optional custom limit. If not provided, uses endpoint-specific or default limit
  bool allowRequest(
    String userId, {
    String? endpoint,
    int? limit,
  }) {
    // Determine the rate limit based on endpoint
    final rateLimit = limit ?? _getRateLimitForEndpoint(endpoint);

    final now = DateTime.now();
    final endpointKey = endpoint ?? 'default';

    // Initialize user logs if not exists
    if (!_requestLogs.containsKey(userId)) {
      _requestLogs[userId] = {};
      _uniqueUsers++;
    }

    // Initialize endpoint logs if not exists
    if (!_requestLogs[userId]!.containsKey(endpointKey)) {
      _requestLogs[userId]![endpointKey] = [];
    }

    // Get user's request log for this endpoint
    final userEndpointLog = _requestLogs[userId]![endpointKey]!;

    // Remove requests older than the rate limit window
    userEndpointLog.removeWhere((requestTime) {
      final age = now.difference(requestTime);
      return age.inMinutes >= rateLimitWindowMinutes;
    });

    // Check if rate limit exceeded
    if (userEndpointLog.length >= rateLimit) {
      _blockedRequests++;

      // Calculate when the user can make the next request
      final oldestRequest = userEndpointLog.first;
      final waitTime =
          rateLimitWindowMinutes - now.difference(oldestRequest).inMinutes;

      debugPrint(
        '⚠️ Rate limit exceeded for user $userId on endpoint "$endpointKey". '
        'Limit: $rateLimit requests/${rateLimitWindowMinutes}min. '
        'Try again in ${waitTime > 0 ? waitTime : 1} minute(s).',
      );

      return false; // Rate limit exceeded
    }

    // Allow request and log it
    userEndpointLog.add(now);
    _totalRequests++;

    return true;
  }

  /// Get the remaining requests for a user on a specific endpoint.
  ///
  /// Returns the number of requests remaining in the current time window.
  int getRemainingRequests(
    String userId, {
    String? endpoint,
    int? limit,
  }) {
    final rateLimit = limit ?? _getRateLimitForEndpoint(endpoint);
    final endpointKey = endpoint ?? 'default';

    if (!_requestLogs.containsKey(userId) ||
        !_requestLogs[userId]!.containsKey(endpointKey)) {
      return rateLimit;
    }

    final now = DateTime.now();
    final userEndpointLog = _requestLogs[userId]![endpointKey]!;

    // Count requests within the time window
    final recentRequests = userEndpointLog.where((requestTime) {
      final age = now.difference(requestTime);
      return age.inMinutes < rateLimitWindowMinutes;
    }).length;

    return rateLimit - recentRequests;
  }

  /// Get time until next request is allowed (in seconds).
  ///
  /// Returns 0 if request is allowed now, otherwise returns seconds to wait.
  int getWaitTimeSeconds(
    String userId, {
    String? endpoint,
    int? limit,
  }) {
    final rateLimit = limit ?? _getRateLimitForEndpoint(endpoint);
    final endpointKey = endpoint ?? 'default';

    if (!_requestLogs.containsKey(userId) ||
        !_requestLogs[userId]!.containsKey(endpointKey)) {
      return 0;
    }

    final now = DateTime.now();
    final userEndpointLog = _requestLogs[userId]![endpointKey]!;

    // Remove expired requests
    userEndpointLog.removeWhere((requestTime) {
      final age = now.difference(requestTime);
      return age.inMinutes >= rateLimitWindowMinutes;
    });

    if (userEndpointLog.length < rateLimit) {
      return 0; // Request allowed now
    }

    // Calculate wait time based on oldest request
    final oldestRequest = userEndpointLog.first;
    final expiryTime = oldestRequest.add(
      Duration(minutes: rateLimitWindowMinutes),
    );
    final waitDuration = expiryTime.difference(now);

    return waitDuration.inSeconds > 0 ? waitDuration.inSeconds : 0;
  }

  /// Clear all rate limit logs for a specific user.
  ///
  /// Useful for testing or when user logs out.
  void clearUserLogs(String userId) {
    if (_requestLogs.containsKey(userId)) {
      _requestLogs.remove(userId);
      _uniqueUsers = _requestLogs.length;
      debugPrint('🗑️ Cleared rate limit logs for user: $userId');
    }
  }

  /// Clear all rate limit logs.
  ///
  /// Useful for testing or administrative purposes.
  void clearAllLogs() {
    _requestLogs.clear();
    _uniqueUsers = 0;
    debugPrint('🗑️ Cleared all rate limit logs');
  }

  /// Get statistics about rate limiting.
  ///
  /// Returns a map with:
  /// - totalRequests: Total number of requests processed
  /// - blockedRequests: Number of requests blocked due to rate limiting
  /// - uniqueUsers: Number of unique users with request logs
  /// - blockRate: Percentage of requests blocked
  Map<String, dynamic> getStatistics() {
    final blockRate = _totalRequests > 0
        ? (_blockedRequests / _totalRequests * 100).toStringAsFixed(2)
        : '0.00';

    return {
      'totalRequests': _totalRequests,
      'blockedRequests': _blockedRequests,
      'uniqueUsers': _uniqueUsers,
      'blockRate': '$blockRate%',
      'activeUsers': _requestLogs.length,
    };
  }

  /// Dispose resources and stop cleanup timer.
  void dispose() {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    _requestLogs.clear();
  }

  // ============================================================================
  // PRIVATE HELPERS
  // ============================================================================

  /// Get the appropriate rate limit for an endpoint.
  int _getRateLimitForEndpoint(String? endpoint) {
    if (endpoint == null) return maxRequestsPerMinute;

    switch (endpoint.toLowerCase()) {
      case 'chatgpt':
      case 'openai':
      case 'ai':
        return chatgptLimit;

      case 'firestore':
      case 'database':
      case 'write':
        return firestoreWriteLimit;

      case 'upload':
      case 'file':
      case 'storage':
        return fileUploadLimit;

      default:
        return maxRequestsPerMinute;
    }
  }

  /// Start periodic cleanup of expired request logs.
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();

    _cleanupTimer = Timer.periodic(
      Duration(minutes: cleanupIntervalMinutes),
      (_) => _performCleanup(),
    );
  }

  /// Perform cleanup of expired request logs.
  void _performCleanup() {
    final now = DateTime.now();
    int removedLogs = 0;

    // Clean up expired requests
    _requestLogs.forEach((userId, endpoints) {
      endpoints.forEach((endpoint, requests) {
        final before = requests.length;
        requests.removeWhere((requestTime) {
          final age = now.difference(requestTime);
          return age.inMinutes >= rateLimitWindowMinutes;
        });
        removedLogs += before - requests.length;
      });

      // Remove empty endpoint logs
      endpoints.removeWhere((_, requests) => requests.isEmpty);
    });

    // Remove users with no active requests
    final usersBefore = _requestLogs.length;
    _requestLogs.removeWhere((_, endpoints) => endpoints.isEmpty);
    _uniqueUsers = _requestLogs.length;

    if (removedLogs > 0 || usersBefore > _requestLogs.length) {
      debugPrint(
        '🧹 Rate limiter cleanup: Removed $removedLogs expired logs, '
        '${usersBefore - _requestLogs.length} inactive users. '
        'Active users: $_uniqueUsers',
      );
    }
  }
}

/// Exception thrown when rate limit is exceeded.
class RateLimitException implements Exception {
  final String message;
  final int waitTimeSeconds;

  RateLimitException(this.message, {this.waitTimeSeconds = 60});

  @override
  String toString() =>
      'RateLimitException: $message (wait: ${waitTimeSeconds}s)';
}

/// Extension methods for easier rate limiting integration.
extension RateLimiterExtension on RateLimiter {
  /// Throws RateLimitException if request is not allowed.
  ///
  /// Usage:
  /// ```dart
  /// await RateLimiter.instance.checkOrThrow('userId', endpoint: 'chatgpt');
  /// // Proceed with API call
  /// ```
  Future<void> checkOrThrow(
    String userId, {
    String? endpoint,
    int? limit,
  }) async {
    if (!allowRequest(userId, endpoint: endpoint, limit: limit)) {
      final waitTime =
          getWaitTimeSeconds(userId, endpoint: endpoint, limit: limit);
      throw RateLimitException(
        'Rate limit exceeded. Please try again in ${waitTime}s.',
        waitTimeSeconds: waitTime,
      );
    }
  }
}

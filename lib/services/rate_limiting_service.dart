import 'dart:collection';
import '../utils/logger.dart';

/// Rate limiting service for API protection
/// Prevents abuse, DDoS, and excessive API calls
class RateLimitingService {
  static final RateLimitingService _instance = RateLimitingService._internal();
  factory RateLimitingService() => _instance;
  RateLimitingService._internal();

  // Rate limit configurations per operation type
  final Map<String, RateLimitConfig> _configs = {
    // AI API calls - expensive operations with strict Claude limits
    'ai_chat': RateLimitConfig(
      maxRequests: 8, // Much more conservative for 8000 token/min limit
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 30),
    ),
    'ai_generation': RateLimitConfig(
      maxRequests: 4, // Very conservative for large generation tasks
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(minutes: 1),
    ),
    'claude_lesson_generation': RateLimitConfig(
      maxRequests: 3, // Lessons use a lot of tokens
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(minutes: 1),
    ),
    'claude_flashcard_generation': RateLimitConfig(
      maxRequests: 5, // Flashcards are smaller
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 45),
    ),
    'podcast_generation': RateLimitConfig(
      maxRequests: 3,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 5),
    ),
    'exam_generation': RateLimitConfig(
      maxRequests: 5,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 2),
    ),

    // Firestore operations
    'firestore_write': RateLimitConfig(
      maxRequests: 100,
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 10),
    ),
    'firestore_read': RateLimitConfig(
      maxRequests: 500,
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 5),
    ),

    // User actions
    'message_send': RateLimitConfig(
      maxRequests: 60,
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 5),
    ),
    'flashcard_review': RateLimitConfig(
      maxRequests: 200,
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 2),
    ),
    'marketplace_publish': RateLimitConfig(
      maxRequests: 10,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 5),
    ),
    'marketplace_purchase': RateLimitConfig(
      maxRequests: 20,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 1),
    ),

    // Authentication
    'login_attempt': RateLimitConfig(
      maxRequests: 5,
      windowDuration: Duration(minutes: 15),
      cooldownDuration: Duration(minutes: 5),
    ),
    'password_reset': RateLimitConfig(
      maxRequests: 3,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 10),
    ),

    // Battle system
    'battle_create': RateLimitConfig(
      maxRequests: 10,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 2),
    ),
    'battle_join': RateLimitConfig(
      maxRequests: 20,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 1),
    ),
    
    // Social features
    'friend_request': RateLimitConfig(
      maxRequests: 10, // Max 10 friend requests per hour
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 5),
    ),

    // File operations
    'file_upload': RateLimitConfig(
      maxRequests: 20,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 2),
    ),
    'document_process': RateLimitConfig(
      maxRequests: 10,
      windowDuration: Duration(hours: 1),
      cooldownDuration: Duration(minutes: 3),
    ),

    // Default fallback
    'default': RateLimitConfig(
      maxRequests: 100,
      windowDuration: Duration(minutes: 1),
      cooldownDuration: Duration(seconds: 10),
    ),
  };

  // Request history per user per operation
  final Map<String, Map<String, Queue<DateTime>>> _requestHistory = {};

  // Cooldown tracking
  final Map<String, Map<String, DateTime>> _cooldowns = {};

  // ========================================
  // CORE RATE LIMITING
  // ========================================

  /// Check if request is allowed and record it
  /// Returns RateLimitResult with status and retry info
  RateLimitResult checkAndRecord({
    required String userId,
    required String operationType,
  }) {
    final config = _configs[operationType] ?? _configs['default']!;
    final key = '${userId}_$operationType';

    // Check if in cooldown
    if (_isInCooldown(key, operationType)) {
      final cooldownEnd = _cooldowns[operationType]?[key];
      final remaining = cooldownEnd?.difference(DateTime.now());
      Logger.warning(
          'Rate limit cooldown active for $operationType: ${remaining?.inSeconds}s remaining');
      return RateLimitResult(
        allowed: false,
        reason: RateLimitReason.cooldown,
        retryAfter: remaining ?? config.cooldownDuration,
        currentCount: _getRequestCount(key, operationType),
        maxAllowed: config.maxRequests,
      );
    }

    // Get current request count in window
    final count = _getRequestCount(key, operationType);

    if (count >= config.maxRequests) {
      // Apply cooldown
      _setCooldown(key, operationType, config.cooldownDuration);
      Logger.warning(
          'Rate limit exceeded for $operationType by user $userId: $count/${config.maxRequests}');
      return RateLimitResult(
        allowed: false,
        reason: RateLimitReason.exceeded,
        retryAfter: config.cooldownDuration,
        currentCount: count,
        maxAllowed: config.maxRequests,
      );
    }

    // Record request
    _recordRequest(key, operationType);

    return RateLimitResult(
      allowed: true,
      reason: RateLimitReason.allowed,
      currentCount: count + 1,
      maxAllowed: config.maxRequests,
    );
  }

  /// Simple check without recording (for UI validation)
  bool canMakeRequest({
    required String userId,
    required String operationType,
  }) {
    final config = _configs[operationType] ?? _configs['default']!;
    final key = '${userId}_$operationType';

    if (_isInCooldown(key, operationType)) return false;

    final count = _getRequestCount(key, operationType);
    return count < config.maxRequests;
  }

  /// Get remaining requests in current window
  int getRemainingRequests({
    required String userId,
    required String operationType,
  }) {
    final config = _configs[operationType] ?? _configs['default']!;
    final key = '${userId}_$operationType';
    final count = _getRequestCount(key, operationType);
    return (config.maxRequests - count).clamp(0, config.maxRequests);
  }

  /// Get time until rate limit resets
  Duration? getTimeUntilReset({
    required String userId,
    required String operationType,
  }) {
    final key = '${userId}_$operationType';

    // Check cooldown first
    final cooldownEnd = _cooldowns[operationType]?[key];
    if (cooldownEnd != null && cooldownEnd.isAfter(DateTime.now())) {
      return cooldownEnd.difference(DateTime.now());
    }

    // Check oldest request in window
    final history = _requestHistory[operationType]?[key];
    if (history == null || history.isEmpty) return null;

    final config = _configs[operationType] ?? _configs['default']!;
    final oldestInWindow = history.first;
    final windowEnd = oldestInWindow.add(config.windowDuration);

    if (windowEnd.isAfter(DateTime.now())) {
      return windowEnd.difference(DateTime.now());
    }

    return null;
  }

  // ========================================
  // INTERNAL HELPERS
  // ========================================

  int _getRequestCount(String key, String operationType) {
    final config = _configs[operationType] ?? _configs['default']!;
    final now = DateTime.now();
    final windowStart = now.subtract(config.windowDuration);

    // Initialize if needed
    _requestHistory.putIfAbsent(operationType, () => {});
    _requestHistory[operationType]!.putIfAbsent(key, () => Queue<DateTime>());

    final history = _requestHistory[operationType]![key]!;

    // Clean up old entries
    while (history.isNotEmpty && history.first.isBefore(windowStart)) {
      history.removeFirst();
    }

    return history.length;
  }

  void _recordRequest(String key, String operationType) {
    _requestHistory.putIfAbsent(operationType, () => {});
    _requestHistory[operationType]!.putIfAbsent(key, () => Queue<DateTime>());
    _requestHistory[operationType]![key]!.add(DateTime.now());
  }

  bool _isInCooldown(String key, String operationType) {
    final cooldownEnd = _cooldowns[operationType]?[key];
    if (cooldownEnd == null) return false;
    return cooldownEnd.isAfter(DateTime.now());
  }

  void _setCooldown(String key, String operationType, Duration duration) {
    _cooldowns.putIfAbsent(operationType, () => {});
    _cooldowns[operationType]![key] = DateTime.now().add(duration);
  }

  // ========================================
  // CONFIGURATION
  // ========================================

  /// Add or update rate limit configuration
  void setConfig(String operationType, RateLimitConfig config) {
    _configs[operationType] = config;
  }

  /// Get current configuration for operation type
  RateLimitConfig? getConfig(String operationType) {
    return _configs[operationType];
  }

  /// Clear rate limit history for a user (e.g., on logout)
  void clearUserHistory(String userId) {
    for (final opHistory in _requestHistory.values) {
      opHistory.removeWhere((key, _) => key.startsWith('${userId}_'));
    }
    for (final opCooldowns in _cooldowns.values) {
      opCooldowns.removeWhere((key, _) => key.startsWith('${userId}_'));
    }
    Logger.info('Cleared rate limit history for user $userId');
  }

  /// Clear all rate limit history
  void clearAllHistory() {
    _requestHistory.clear();
    _cooldowns.clear();
    Logger.info('Cleared all rate limit history');
  }

  // ========================================
  // BURST PROTECTION
  // ========================================

  /// Track rapid-fire requests (anti-spam)
  final Map<String, List<DateTime>> _burstTracking = {};

  /// Check for burst/spam behavior
  bool isBurstBehavior({
    required String userId,
    required String operationType,
    int burstThreshold = 10,
    Duration burstWindow = const Duration(seconds: 5),
  }) {
    final key = '${userId}_$operationType';
    final now = DateTime.now();
    final windowStart = now.subtract(burstWindow);

    _burstTracking.putIfAbsent(key, () => []);
    final bursts = _burstTracking[key]!;

    // Clean old entries
    bursts.removeWhere((t) => t.isBefore(windowStart));

    // Add current
    bursts.add(now);

    final isBurst = bursts.length >= burstThreshold;
    if (isBurst) {
      Logger.warning(
          'Burst behavior detected: $operationType by $userId (${bursts.length} requests in ${burstWindow.inSeconds}s)');
    }

    return isBurst;
  }
}

// ========================================
// DATA CLASSES
// ========================================

/// Rate limit configuration
class RateLimitConfig {
  final int maxRequests;
  final Duration windowDuration;
  final Duration cooldownDuration;

  const RateLimitConfig({
    required this.maxRequests,
    required this.windowDuration,
    required this.cooldownDuration,
  });
}

/// Rate limit check result
class RateLimitResult {
  final bool allowed;
  final RateLimitReason reason;
  final Duration? retryAfter;
  final int currentCount;
  final int maxAllowed;

  const RateLimitResult({
    required this.allowed,
    required this.reason,
    this.retryAfter,
    required this.currentCount,
    required this.maxAllowed,
  });

  String get message {
    switch (reason) {
      case RateLimitReason.allowed:
        return 'Request allowed ($currentCount/$maxAllowed)';
      case RateLimitReason.exceeded:
        return 'Rate limit exceeded. Try again in ${retryAfter?.inSeconds ?? 0}s';
      case RateLimitReason.cooldown:
        return 'In cooldown. Try again in ${retryAfter?.inSeconds ?? 0}s';
    }
  }
}

/// Rate limit rejection reason
enum RateLimitReason {
  allowed,
  exceeded,
  cooldown,
}

/// Exception thrown when rate limit is exceeded
class RateLimitException implements Exception {
  final String message;
  final Duration? retryAfter;

  RateLimitException(this.message, {this.retryAfter});

  @override
  String toString() => 'RateLimitException: $message';
}

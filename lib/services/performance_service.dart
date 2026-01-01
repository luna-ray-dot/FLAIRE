import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import '../core/result/result.dart';
import '../utils/error_handler.dart';
import '../utils/logger.dart';

/// Performance optimization service for caching, rate limiting, and performance monitoring
class PerformanceService {
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  // Cache configuration
  static const int _maxCacheSize = 100; // Maximum number of cached items
  static const Duration _defaultCacheExpiry = Duration(hours: 24);
  // ignore: unused_field
  static const Duration _shortCacheExpiry = Duration(minutes: 30);
  // ignore: unused_field
  static const Duration _longCacheExpiry = Duration(days: 7);

  // Rate limiting configuration
  static const int _maxRequestsPerMinute = 20;
  static const int _maxRequestsPerHour = 1000;
  static const int _maxRequestsPerDay = 10000;

  // Performance monitoring
  final Map<String, List<DateTime>> _requestTimes = {};
  final Map<String, int> _requestCounts = {};
  final Map<String, DateTime> _lastRequestTimes = {};

  // Cache storage
  final Map<String, CacheItem> _memoryCache = {};
  SharedPreferences? _prefs;
  // ignore: unused_field
  Directory? _cacheDirectory;

  /// Initialize the performance service
  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _cacheDirectory = await getApplicationDocumentsDirectory();
      await _loadCacheFromDisk();
      Logger.info('PerformanceService initialized successfully');
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'PerformanceService initialization');
      Logger.error('Failed to initialize PerformanceService: $e');
    }
  }

  // ============================================================================
  // CACHING SYSTEM
  // ============================================================================

  /// Cache data with automatic expiry
  Future<void> cacheData({
    required String key,
    required dynamic data,
    Duration? expiry,
    bool persistToDisk = false,
  }) async {
    try {
      final cacheItem = CacheItem(
        data: data,
        expiry: expiry ?? _defaultCacheExpiry,
        createdAt: DateTime.now(),
        persistToDisk: persistToDisk,
      );

      _memoryCache[key] = cacheItem;

      // Persist to disk if requested
      if (persistToDisk && _prefs != null) {
        final jsonData = jsonEncode({
          'data': data,
          'expiry': cacheItem.expiry.inMilliseconds,
          'createdAt': cacheItem.createdAt.millisecondsSinceEpoch,
        });
        await _prefs!.setString('cache_$key', jsonData);
      }

      // Clean up old cache items
      await _cleanupCache();

      Logger.debug('Cached data for key: $key');
    } catch (e) {
      _errorHandler.handleError(e, context: 'Cache data');
      Logger.error('Failed to cache data for key $key: $e');
    }
  }

  /// Retrieve cached data
  Future<Result<T>> getCachedData<T>(String key) async {
    try {
      // Check memory cache first
      if (_memoryCache.containsKey(key)) {
        final cacheItem = _memoryCache[key]!;
        if (!cacheItem.isExpired) {
          Logger.debug('Cache hit for key: $key');
          return Result.success(cacheItem.data as T);
        } else {
          _memoryCache.remove(key);
        }
      }

      // Check disk cache if not in memory
      if (_prefs != null) {
        final cachedJson = _prefs!.getString('cache_$key');
        if (cachedJson != null) {
          try {
            final cacheData = jsonDecode(cachedJson);

            // Accept expiry as int, String or double
            final rawExpiry = cacheData['expiry'];
            final expiryMs = _toInt(rawExpiry);
            final expiry = Duration(milliseconds: expiryMs);

            // Accept createdAt as int, String or double
            final rawCreated = cacheData['createdAt'];
            final createdAtMs = _toInt(rawCreated);
            final createdAt = DateTime.fromMillisecondsSinceEpoch(createdAtMs);

            if (DateTime.now().difference(createdAt) < expiry) {
              Logger.debug('Cache hit from disk for key: $key');
              return Result.success(cacheData['data'] as T);
            } else {
              await _prefs!.remove('cache_$key');
            }
          } catch (e) {
            // If parsing fails, remove corrupted key and continue
            Logger.warning('Malformed cache entry for key cache_$key: $e');
            try {
              await _prefs!.remove('cache_$key');
            } catch (_) {}
          }
        }
      }

      Logger.debug('Cache miss for key: $key');
      return Result.error('Cache miss');
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get cached data');
      Logger.error('Failed to get cached data for key $key: $e');
      return Result.error('Failed to retrieve cached data: $e');
    }
  }

  /// Remove cached data
  Future<void> removeCachedData(String key) async {
    try {
      _memoryCache.remove(key);
      if (_prefs != null) {
        await _prefs!.remove('cache_$key');
      }
      Logger.debug('Removed cached data for key: $key');
    } catch (e) {
      _errorHandler.handleError(e, context: 'Remove cached data');
      Logger.error('Failed to remove cached data for key $key: $e');
    }
  }

  /// Clear all cached data
  Future<void> clearAllCache() async {
    try {
      _memoryCache.clear();
      if (_prefs != null) {
        final keys =
            _prefs!.getKeys().where((key) => key.startsWith('cache_')).toList();
        for (final key in keys) {
          await _prefs!.remove(key);
        }
      }
      Logger.info('Cleared all cached data');
    } catch (e) {
      _errorHandler.handleError(e, context: 'Clear all cache');
      Logger.error('Failed to clear all cache: $e');
    }
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStatistics() {
    final now = DateTime.now(); // ignore: unused_local_variable
    int expiredItems = 0;
    int validItems = 0;

    for (final item in _memoryCache.values) {
      if (item.isExpired) {
        expiredItems++;
      } else {
        validItems++;
      }
    }

    return {
      'totalItems': _memoryCache.length,
      'validItems': validItems,
      'expiredItems': expiredItems,
      'memoryUsage': _estimateMemoryUsage(),
    };
  }

  // ============================================================================
  // RATE LIMITING
  // ============================================================================

  /// Check if request is allowed based on rate limits
  bool isRequestAllowed(String endpoint) {
    try {
      final now = DateTime.now();
      final oneMinuteAgo = now.subtract(const Duration(minutes: 1));
      final oneHourAgo = now.subtract(const Duration(hours: 1));
      final oneDayAgo = now.subtract(const Duration(days: 1));

      // Initialize request tracking if not exists
      if (!_requestTimes.containsKey(endpoint)) {
        _requestTimes[endpoint] = [];
        _requestCounts[endpoint] = 0;
        _lastRequestTimes[endpoint] = now;
        return true;
      }

      final requestTimes = _requestTimes[endpoint]!;
      final requestCount = _requestCounts[endpoint]!;

      // Remove old requests
      requestTimes.removeWhere((time) => time.isBefore(oneDayAgo));

      // Check minute limit
      final recentRequests =
          requestTimes.where((time) => time.isAfter(oneMinuteAgo)).length;
      if (recentRequests >= _maxRequestsPerMinute) {
        Logger.warning(
            'Rate limit exceeded for endpoint $endpoint (minute limit)');
        return false;
      }

      // Check hour limit
      final hourlyRequests =
          requestTimes.where((time) => time.isAfter(oneHourAgo)).length;
      if (hourlyRequests >= _maxRequestsPerHour) {
        Logger.warning(
            'Rate limit exceeded for endpoint $endpoint (hour limit)');
        return false;
      }

      // Check day limit
      if (requestCount >= _maxRequestsPerDay) {
        Logger.warning(
            'Rate limit exceeded for endpoint $endpoint (day limit)');
        return false;
      }

      // Add current request
      requestTimes.add(now);
      _requestCounts[endpoint] = requestCount + 1;
      _lastRequestTimes[endpoint] = now;

      return true;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Check rate limit');
      Logger.error('Failed to check rate limit for endpoint $endpoint: $e');
      return true; // Allow request on error
    }
  }

  /// Get rate limit status for an endpoint
  Map<String, dynamic> getRateLimitStatus(String endpoint) {
    final now = DateTime.now();
    final oneMinuteAgo = now.subtract(const Duration(minutes: 1));
    final oneHourAgo = now.subtract(const Duration(hours: 1));

    if (!_requestTimes.containsKey(endpoint)) {
      return {
        'endpoint': endpoint,
        'requestsLastMinute': 0,
        'requestsLastHour': 0,
        'totalRequests': 0,
        'isAllowed': true,
        'nextResetTime': null,
      };
    }

    final requestTimes = _requestTimes[endpoint]!;
    final requestCount = _requestCounts[endpoint]!;

    final requestsLastMinute =
        requestTimes.where((time) => time.isAfter(oneMinuteAgo)).length;
    final requestsLastHour =
        requestTimes.where((time) => time.isAfter(oneHourAgo)).length;

    final isAllowed = requestsLastMinute < _maxRequestsPerMinute &&
        requestsLastHour < _maxRequestsPerHour &&
        requestCount < _maxRequestsPerDay;

    final nextResetTime = requestsLastMinute >= _maxRequestsPerMinute
        ? oneMinuteAgo.add(const Duration(minutes: 1))
        : null;

    return {
      'endpoint': endpoint,
      'requestsLastMinute': requestsLastMinute,
      'requestsLastHour': requestsLastHour,
      'totalRequests': requestCount,
      'isAllowed': isAllowed,
      'nextResetTime': nextResetTime,
    };
  }

  /// Reset rate limits for an endpoint
  void resetRateLimit(String endpoint) {
    _requestTimes.remove(endpoint);
    _requestCounts.remove(endpoint);
    _lastRequestTimes.remove(endpoint);
    Logger.info('Reset rate limits for endpoint: $endpoint');
  }

  // ============================================================================
  // PERFORMANCE MONITORING
  // ============================================================================

  /// Start performance monitoring for an operation
  Stopwatch startPerformanceMonitoring(String operation) {
    final stopwatch = Stopwatch()..start();
    Logger.debug('Started performance monitoring for: $operation');
    return stopwatch;
  }

  /// End performance monitoring and log results
  void endPerformanceMonitoring(String operation, Stopwatch stopwatch) {
    stopwatch.stop();
    final duration = Duration(milliseconds: stopwatch.elapsedMilliseconds);

    Logger.info(
        'Performance monitoring for $operation: ${duration.inMilliseconds}ms');

    // Store performance data
    if (!_requestTimes.containsKey(operation)) {
      _requestTimes[operation] = [];
    }
    _requestTimes[operation]!.add(DateTime.now());

    // Log slow operations
    if (duration.inSeconds > 5) {
      Logger.warning(
          'Slow operation detected: $operation took ${duration.inSeconds}s');
    }
  }

  /// Get performance statistics
  Map<String, dynamic> getPerformanceStatistics() {
    final stats = <String, dynamic>{};

    for (final entry in _requestTimes.entries) {
      final endpoint = entry.key;
      final times = entry.value;

      if (times.isNotEmpty) {
        final durations = <int>[];
        for (int i = 1; i < times.length; i++) {
          durations.add(times[i].difference(times[i - 1]).inMilliseconds);
        }

        if (durations.isNotEmpty) {
          durations.sort();
          final avgDuration =
              durations.reduce((a, b) => a + b) / durations.length;
          final medianDuration = durations[durations.length ~/ 2];
          final minDuration = durations.first;
          final maxDuration = durations.last;

          stats[endpoint] = {
            'totalRequests': times.length,
            'averageDuration': avgDuration,
            'medianDuration': medianDuration,
            'minDuration': minDuration,
            'maxDuration': maxDuration,
            'lastRequest': times.last,
          };
        }
      }
    }

    return stats;
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Load cache from disk
  Future<void> _loadCacheFromDisk() async {
    if (_prefs == null) return;

    try {
      final keys =
          _prefs!.getKeys().where((key) => key.startsWith('cache_')).toList();

      // Process keys in small batches to avoid blocking the UI thread
      const batchSize = 20;
      for (var i = 0; i < keys.length; i += batchSize) {
        final batch = keys.skip(i).take(batchSize);
        for (final key in batch) {
          try {
            final cachedJson = _prefs!.getString(key);
            if (cachedJson == null) continue;

            final cacheData = jsonDecode(cachedJson);

            final rawExpiry = cacheData['expiry'];
            final expiryMs = _toInt(rawExpiry);
            final expiry = Duration(milliseconds: expiryMs);

            final rawCreated = cacheData['createdAt'];
            final createdAtMs = _toInt(rawCreated);
            final createdAt = DateTime.fromMillisecondsSinceEpoch(createdAtMs);

            if (DateTime.now().difference(createdAt) < expiry) {
              final cacheKey = key.substring(6); // Remove 'cache_' prefix
              _memoryCache[cacheKey] = CacheItem(
                data: cacheData['data'],
                expiry: expiry,
                createdAt: createdAt,
                persistToDisk: true,
              );
            } else {
              await _prefs!.remove(key);
            }
          } catch (e) {
            Logger.warning('Skipping corrupted cache entry $key: $e');
            try {
              await _prefs!.remove(key);
            } catch (_) {}
          }
        }

        // Yield to event loop so UI can update and avoid jank
        await Future.delayed(Duration.zero);
      }
      Logger.info('Loaded ${_memoryCache.length} items from disk cache');
    } catch (e) {
      _errorHandler.handleError(e, context: 'Load cache from disk');
      Logger.error('Failed to load cache from disk: $e');
    }
  }

  /// Helper to accept int/double/string numeric values safely and return an int
  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final trimmed = value.trim();
      return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt() ?? 0;
    }
    return 0;
  }

  /// Clean up expired cache items
  Future<void> _cleanupCache() async {
    try {
      final expiredKeys = <String>[];

      for (final entry in _memoryCache.entries) {
        if (entry.value.isExpired) {
          expiredKeys.add(entry.key);
        }
      }

      for (final key in expiredKeys) {
        _memoryCache.remove(key);
        if (_prefs != null) {
          await _prefs!.remove('cache_$key');
        }
      }

      // Remove oldest items if cache is too large
      if (_memoryCache.length > _maxCacheSize) {
        final sortedEntries = _memoryCache.entries.toList()
          ..sort((a, b) => a.value.createdAt.compareTo(b.value.createdAt));

        final itemsToRemove =
            sortedEntries.take(_memoryCache.length - _maxCacheSize);
        for (final entry in itemsToRemove) {
          _memoryCache.remove(entry.key);
          if (_prefs != null) {
            await _prefs!.remove('cache_${entry.key}');
          }
        }
      }

      if (expiredKeys.isNotEmpty) {
        Logger.debug('Cleaned up ${expiredKeys.length} expired cache items');
      }
    } catch (e) {
      _errorHandler.handleError(e, context: 'Cleanup cache');
      Logger.error('Failed to cleanup cache: $e');
    }
  }

  /// Estimate memory usage of cache
  int _estimateMemoryUsage() {
    int totalSize = 0;
    for (final item in _memoryCache.values) {
      totalSize += item.estimateSize();
    }
    return totalSize;
  }
}

/// Cache item model
class CacheItem {
  CacheItem({
    required this.data,
    required this.expiry,
    required this.createdAt,
    required this.persistToDisk,
  });
  final dynamic data;
  final Duration expiry;
  final DateTime createdAt;
  final bool persistToDisk;

  /// Check if cache item is expired
  bool get isExpired {
    return DateTime.now().difference(createdAt) > expiry;
  }

  /// Estimate size of cached data
  int estimateSize() {
    try {
      if (data is String) {
        return (data as String).length * 2; // Rough estimate for UTF-16
      } else if (data is Map || data is List) {
        return jsonEncode(data).length * 2;
      } else {
        return 100; // Default estimate
      }
    } catch (e) {
      return 100; // Default estimate on error
    }
  }
}

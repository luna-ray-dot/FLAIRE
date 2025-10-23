import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Enhanced cache service with expiration and memory management
///
/// Features:
/// - Automatic cache expiration
/// - Memory-efficient with size limits
/// - Type-safe caching
/// - Cache statistics
/// - LRU (Least Recently Used) eviction
///
/// Usage:
/// ```dart
/// final cache = EnhancedCacheService.instance;
///
/// // Set cache
/// await cache.set('user_123', userData, duration: Duration(minutes: 5));
///
/// // Get cache
/// final user = await cache.get<UserData>('user_123');
///
/// // Check if exists
/// if (cache.has('user_123')) { ... }
/// ```
class EnhancedCacheService {
  static final EnhancedCacheService instance = EnhancedCacheService._();

  EnhancedCacheService._();

  final Map<String, CachedItem> _cache = {};
  Timer? _cleanupTimer;

  // Configuration
  static const Duration defaultDuration = Duration(minutes: 5);
  static const int maxCacheSize = 1000; // Max number of items
  static const int maxCacheSizeBytes = 50 * 1024 * 1024; // 50MB

  // Statistics
  int _hits = 0;
  int _misses = 0;
  int _evictions = 0;

  /// Initialize cache service with periodic cleanup
  void initialize() {
    // Clean expired items every minute
    _cleanupTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _cleanupExpired();
    });

    debugPrint('✅ EnhancedCacheService initialized');
  }

  /// Store value in cache
  Future<void> set<T>(
    String key,
    T value, {
    Duration duration = defaultDuration,
  }) async {
    try {
      // Serialize value
      final serialized = _serialize(value);
      final sizeBytes = serialized.length;

      // Check if we need to evict items
      _ensureCacheCapacity(sizeBytes);

      _cache[key] = CachedItem(
        value: value,
        serialized: serialized,
        sizeBytes: sizeBytes,
        expiresAt: DateTime.now().add(duration),
        lastAccessed: DateTime.now(),
      );

      debugPrint(
          '✅ Cached: $key (${_formatBytes(sizeBytes)}, expires in ${duration.inMinutes}min)');
    } catch (e) {
      debugPrint('❌ Cache set error for $key: $e');
    }
  }

  /// Get value from cache
  Future<T?> get<T>(String key) async {
    final item = _cache[key];

    if (item == null) {
      _misses++;
      debugPrint('⚠️ Cache miss: $key');
      return null;
    }

    // Check if expired
    if (item.isExpired) {
      _cache.remove(key);
      _misses++;
      debugPrint('⚠️ Cache expired: $key');
      return null;
    }

    // Update last accessed time (LRU)
    item.lastAccessed = DateTime.now();
    _hits++;

    debugPrint('✅ Cache hit: $key (age: ${item.age.inSeconds}s)');
    return item.value as T;
  }

  /// Check if key exists and is not expired
  bool has(String key) {
    final item = _cache[key];
    if (item == null || item.isExpired) {
      return false;
    }
    return true;
  }

  /// Remove item from cache
  void remove(String key) {
    _cache.remove(key);
    debugPrint('🗑️ Cache removed: $key');
  }

  /// Clear all cache
  void clear() {
    final count = _cache.length;
    _cache.clear();
    _hits = 0;
    _misses = 0;
    _evictions = 0;
    debugPrint('🗑️ Cache cleared: $count items removed');
  }

  /// Get cache statistics
  CacheStatistics getStatistics() {
    final totalSize =
        _cache.values.fold<int>(0, (total, item) => total + item.sizeBytes);

    return CacheStatistics(
      itemCount: _cache.length,
      totalSizeBytes: totalSize,
      hits: _hits,
      misses: _misses,
      evictions: _evictions,
      hitRate: _hits + _misses > 0 ? _hits / (_hits + _misses) : 0,
    );
  }

  /// Serialize value to string
  String _serialize<T>(T value) {
    try {
      if (value is String) return value;
      if (value is num) return value.toString();
      if (value is bool) return value.toString();
      if (value is Map || value is List) {
        return jsonEncode(value);
      }
      // For custom objects, try toJson() method
      try {
        final json = (value as dynamic).toJson();
        return jsonEncode(json);
      } catch (_) {
        // Object doesn't have toJson, use toString
      }
      return value.toString();
    } catch (e) {
      throw Exception('Failed to serialize cache value: $e');
    }
  }

  /// Cleanup expired items
  void _cleanupExpired() {
    final before = _cache.length;
    _cache.removeWhere((key, item) => item.isExpired);
    final removed = before - _cache.length;

    if (removed > 0) {
      debugPrint('🧹 Cleaned up $removed expired cache items');
    }
  }

  /// Ensure cache doesn't exceed capacity
  void _ensureCacheCapacity(int newItemSize) {
    // Check item count limit
    if (_cache.length >= maxCacheSize) {
      _evictLRU(1);
    }

    // Check size limit
    final currentSize =
        _cache.values.fold<int>(0, (total, item) => total + item.sizeBytes);

    if (currentSize + newItemSize > maxCacheSizeBytes) {
      // Evict until we have enough space
      final needed = (currentSize + newItemSize) - maxCacheSizeBytes;
      _evictLRUBySize(needed);
    }
  }

  /// Evict least recently used items
  void _evictLRU(int count) {
    final sorted = _cache.entries.toList()
      ..sort((a, b) => a.value.lastAccessed.compareTo(b.value.lastAccessed));

    for (var i = 0; i < count && i < sorted.length; i++) {
      _cache.remove(sorted[i].key);
      _evictions++;
    }

    debugPrint('🗑️ Evicted $count LRU items');
  }

  /// Evict items until we free up enough space
  void _evictLRUBySize(int bytesNeeded) {
    final sorted = _cache.entries.toList()
      ..sort((a, b) => a.value.lastAccessed.compareTo(b.value.lastAccessed));

    int freedBytes = 0;
    int evicted = 0;

    for (var entry in sorted) {
      if (freedBytes >= bytesNeeded) break;

      freedBytes += entry.value.sizeBytes;
      _cache.remove(entry.key);
      evicted++;
      _evictions++;
    }

    debugPrint(
        '🗑️ Evicted $evicted items to free ${_formatBytes(freedBytes)}');
  }

  /// Format bytes for display
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Dispose resources
  void dispose() {
    _cleanupTimer?.cancel();
    clear();
  }
}

/// Cached item with metadata
class CachedItem {
  final dynamic value;
  final String serialized;
  final int sizeBytes;
  final DateTime expiresAt;
  DateTime lastAccessed;

  CachedItem({
    required this.value,
    required this.serialized,
    required this.sizeBytes,
    required this.expiresAt,
    required this.lastAccessed,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  Duration get age => DateTime.now().difference(lastAccessed);
}

/// Cache statistics
class CacheStatistics {
  final int itemCount;
  final int totalSizeBytes;
  final int hits;
  final int misses;
  final int evictions;
  final double hitRate;

  CacheStatistics({
    required this.itemCount,
    required this.totalSizeBytes,
    required this.hits,
    required this.misses,
    required this.evictions,
    required this.hitRate,
  });

  @override
  String toString() {
    return '''
Cache Statistics:
  Items: $itemCount
  Size: ${_formatSize(totalSizeBytes)}
  Hits: $hits
  Misses: $misses
  Evictions: $evictions
  Hit Rate: ${(hitRate * 100).toStringAsFixed(1)}%
''';
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

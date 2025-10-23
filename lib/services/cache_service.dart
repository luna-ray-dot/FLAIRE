import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../utils/logger.dart';

class CacheService {
  factory CacheService() => _instance;
  CacheService._internal();
  static final CacheService _instance = CacheService._internal();

  late SharedPreferences _prefs;
  late Box<String> _hiveBox;
  bool _isInitialized = false;

  // Cache configuration
  static const Duration _defaultTtl = Duration(hours: 1);
  static const int _maxCacheSize = 100; // Maximum number of items in cache
  static const String _cachePrefix = 'cache_';
  static const String _metadataPrefix = 'meta_';

  // Initialize cache service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();
      _hiveBox = await Hive.openBox<String>('app_cache');
      _isInitialized = true;
      
      // Clean expired items on startup
      await _cleanExpiredItems();
      
      Logger.info('Cache service initialized');
    } catch (e) {
      Logger.error('Failed to initialize cache service: $e');
      rethrow;
    }
  }

  // Store data in cache
  Future<void> store<T>({
    required String key,
    required T data,
    Duration? ttl,
    CacheLevel level = CacheLevel.memory,
  }) async {
    if (!_isInitialized) {
      Logger.warning('Cache service not initialized');
      return;
    }

    try {
      final cacheKey = '$_cachePrefix$key';
      final metadataKey = '$_metadataPrefix$key';
      final expiry = DateTime.now().add(ttl ?? _defaultTtl);
      
      final cacheItem = CacheItem<T>(
        key: key,
        data: data,
        expiry: expiry,
        level: level,
        createdAt: DateTime.now(),
      );

      final jsonData = jsonEncode(cacheItem.toJson());
      final metadata = CacheMetadata(
        key: key,
        expiry: expiry,
        level: level,
        size: jsonData.length,
        createdAt: DateTime.now(),
      );

      switch (level) {
        case CacheLevel.memory:
          await _hiveBox.put(cacheKey, jsonData);
          await _hiveBox.put(metadataKey, jsonEncode(metadata.toJson()));
          break;
        case CacheLevel.disk:
          await _prefs.setString(cacheKey, jsonData);
          await _prefs.setString(metadataKey, jsonEncode(metadata.toJson()));
          break;
        case CacheLevel.both:
          await _hiveBox.put(cacheKey, jsonData);
          await _hiveBox.put(metadataKey, jsonEncode(metadata.toJson()));
          await _prefs.setString(cacheKey, jsonData);
          await _prefs.setString(metadataKey, jsonEncode(metadata.toJson()));
          break;
      }

      // Check cache size and clean if needed
      await _checkCacheSize();

      Logger.debug('Data cached: $key');
    } catch (e) {
      Logger.error('Failed to store data in cache: $e');
    }
  }

  // Retrieve data from cache
  Future<T?> retrieve<T>(String key, {CacheLevel? preferredLevel}) async {
    if (!_isInitialized) {
      Logger.warning('Cache service not initialized');
      return null;
    }

    try {
      final cacheKey = '$_cachePrefix$key';
      final metadataKey = '$_metadataPrefix$key';

      // Try to get metadata first
      CacheMetadata? metadata;
      String? jsonData;

      // Check preferred level first
      if (preferredLevel == CacheLevel.memory || preferredLevel == null) {
        final metadataJson = _hiveBox.get(metadataKey);
        if (metadataJson != null) {
          metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
          jsonData = _hiveBox.get(cacheKey);
        }
      }

      // If not found in memory, try disk
      if (metadata == null || jsonData == null) {
        final metadataJson = _prefs.getString(metadataKey);
        if (metadataJson != null) {
          metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
          jsonData = _prefs.getString(cacheKey);
        }
      }

      if (metadata == null || jsonData == null) {
        Logger.debug('Cache miss: $key');
        return null;
      }

      // Check if expired
      if (metadata.expiry.isBefore(DateTime.now())) {
        Logger.debug('Cache expired: $key');
        await _remove(key);
        return null;
      }

      // Parse and return data
      final cacheItem = CacheItem<T>.fromJson(jsonDecode(jsonData));
      Logger.debug('Cache hit: $key');
      return cacheItem.data;
    } catch (e) {
      Logger.error('Failed to retrieve data from cache: $e');
      return null;
    }
  }

  // Remove data from cache
  Future<void> remove(String key) async {
    if (!_isInitialized) return;
    await _remove(key);
  }

  Future<void> _remove(String key) async {
    try {
      final cacheKey = '$_cachePrefix$key';
      final metadataKey = '$_metadataPrefix$key';

      await _hiveBox.delete(cacheKey);
      await _hiveBox.delete(metadataKey);
      await _prefs.remove(cacheKey);
      await _prefs.remove(metadataKey);

      Logger.debug('Data removed from cache: $key');
    } catch (e) {
      Logger.error('Failed to remove data from cache: $e');
    }
  }

  // Clear all cache
  Future<void> clear() async {
    if (!_isInitialized) return;

    try {
      // Clear Hive box
      await _hiveBox.clear();
      
      // Clear SharedPreferences cache items
      final keys = _prefs.getKeys().where((key) => key.startsWith(_cachePrefix) || key.startsWith(_metadataPrefix));
      for (final key in keys) {
        await _prefs.remove(key);
      }

      Logger.info('Cache cleared');
    } catch (e) {
      Logger.error('Failed to clear cache: $e');
    }
  }

  // Check if key exists in cache
  Future<bool> exists(String key) async {
    if (!_isInitialized) return false;

    try {
      final metadataKey = '$_metadataPrefix$key';
      
      // Check memory first
      final metadataJson = _hiveBox.get(metadataKey);
      if (metadataJson != null) {
        final metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
        if (metadata.expiry.isAfter(DateTime.now())) {
          return true;
        }
      }

      // Check disk
      final diskMetadataJson = _prefs.getString(metadataKey);
      if (diskMetadataJson != null) {
        final metadata = CacheMetadata.fromJson(jsonDecode(diskMetadataJson));
        if (metadata.expiry.isAfter(DateTime.now())) {
          return true;
        }
      }

      return false;
    } catch (e) {
      Logger.error('Failed to check cache existence: $e');
      return false;
    }
  }

  // Get cache statistics
  Future<CacheStatistics> getStatistics() async {
    if (!_isInitialized) {
      return CacheStatistics.empty();
    }

    try {
      int memoryItems = 0;
      int diskItems = 0;
      int expiredItems = 0;
      int totalSize = 0;

      // Count memory items
      for (final key in _hiveBox.keys) {
        if (key.toString().startsWith(_metadataPrefix)) {
          final metadataJson = _hiveBox.get(key);
          if (metadataJson != null) {
            final metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
            memoryItems++;
            totalSize += metadata.size;
            
            if (metadata.expiry.isBefore(DateTime.now())) {
              expiredItems++;
            }
          }
        }
      }

      // Count disk items
      final keys = _prefs.getKeys().where((key) => key.startsWith(_metadataPrefix));
      for (final key in keys) {
        final metadataJson = _prefs.getString(key);
        if (metadataJson != null) {
          final metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
          diskItems++;
          totalSize += metadata.size;
          
          if (metadata.expiry.isBefore(DateTime.now())) {
            expiredItems++;
          }
        }
      }

      return CacheStatistics(
        totalItems: memoryItems + diskItems,
        memoryItems: memoryItems,
        diskItems: diskItems,
        expiredItems: expiredItems,
        totalSize: totalSize,
        hitRate: 0.0, // Would need to track hits/misses
      );
    } catch (e) {
      Logger.error('Failed to get cache statistics: $e');
      return CacheStatistics.empty();
    }
  }

  // Clean expired items
  Future<void> cleanExpiredItems() async {
    if (!_isInitialized) return;
    await _cleanExpiredItems();
  }

  Future<void> _cleanExpiredItems() async {
    try {
      final now = DateTime.now();
      final keysToRemove = <String>[];

      // Clean memory cache
      for (final key in _hiveBox.keys) {
        if (key.toString().startsWith(_metadataPrefix)) {
          final metadataJson = _hiveBox.get(key);
          if (metadataJson != null) {
            final metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
            if (metadata.expiry.isBefore(now)) {
              keysToRemove.add(key.toString());
            }
          }
        }
      }

      // Remove expired items from memory
      for (final key in keysToRemove) {
        final dataKey = key.replaceFirst(_metadataPrefix, _cachePrefix);
        await _hiveBox.delete(key);
        await _hiveBox.delete(dataKey);
      }

      // Clean disk cache
      keysToRemove.clear();
      final diskKeys = _prefs.getKeys().where((key) => key.startsWith(_metadataPrefix));
      for (final key in diskKeys) {
        final metadataJson = _prefs.getString(key);
        if (metadataJson != null) {
          final metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
          if (metadata.expiry.isBefore(now)) {
            keysToRemove.add(key);
          }
        }
      }

      // Remove expired items from disk
      for (final key in keysToRemove) {
        final dataKey = key.replaceFirst(_metadataPrefix, _cachePrefix);
        await _prefs.remove(key);
        await _prefs.remove(dataKey);
      }

      Logger.info('Cleaned ${keysToRemove.length} expired items from cache');
    } catch (e) {
      Logger.error('Failed to clean expired items: $e');
    }
  }

  // Check cache size and clean if needed
  Future<void> _checkCacheSize() async {
    try {
      final stats = await getStatistics();
      if (stats.totalItems > _maxCacheSize) {
        // Remove oldest items (simple LRU implementation)
        await _removeOldestItems(stats.totalItems - _maxCacheSize);
      }
    } catch (e) {
      Logger.error('Failed to check cache size: $e');
    }
  }

  // Remove oldest items
  Future<void> _removeOldestItems(int count) async {
    try {
      final items = <CacheMetadata>[];

      // Collect all metadata
      for (final key in _hiveBox.keys) {
        if (key.toString().startsWith(_metadataPrefix)) {
          final metadataJson = _hiveBox.get(key);
          if (metadataJson != null) {
            final metadata = CacheMetadata.fromJson(jsonDecode(metadataJson));
            items.add(metadata);
          }
        }
      }

      // Sort by creation time (oldest first)
      items.sort((a, b) => a.createdAt.compareTo(b.createdAt));

      // Remove oldest items
      for (int i = 0; i < count && i < items.length; i++) {
        await _remove(items[i].key);
      }

      Logger.info('Removed $count oldest items from cache');
    } catch (e) {
      Logger.error('Failed to remove oldest items: $e');
    }
  }

  // Dispose resources
  Future<void> dispose() async {
    if (_isInitialized) {
      await _hiveBox.close();
      _isInitialized = false;
    }
  }
}

// Cache levels
enum CacheLevel {
  memory, // Hive (fast, limited size)
  disk,   // SharedPreferences (slower, persistent)
  both,   // Both memory and disk
}

// Cache item model
class CacheItem<T> {

  CacheItem({
    required this.key,
    required this.data,
    required this.expiry,
    required this.level,
    required this.createdAt,
  });

  factory CacheItem.fromJson(Map<String, dynamic> json) {
    return CacheItem<T>(
      key: json['key'] ?? '',
      data: json['data'] as T,
      expiry: DateTime.parse(json['expiry'] ?? DateTime.now().toIso8601String()),
      level: CacheLevel.values.firstWhere(
        (level) => level.toString().split('.').last == json['level'],
        orElse: () => CacheLevel.memory,
      ),
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
  final String key;
  final T data;
  final DateTime expiry;
  final CacheLevel level;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'data': data,
      'expiry': expiry.toIso8601String(),
      'level': level.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

// Cache metadata model
class CacheMetadata {

  CacheMetadata({
    required this.key,
    required this.expiry,
    required this.level,
    required this.size,
    required this.createdAt,
  });

  factory CacheMetadata.fromJson(Map<String, dynamic> json) {
    return CacheMetadata(
      key: json['key'] ?? '',
      expiry: DateTime.parse(json['expiry'] ?? DateTime.now().toIso8601String()),
      level: CacheLevel.values.firstWhere(
        (level) => level.toString().split('.').last == json['level'],
        orElse: () => CacheLevel.memory,
      ),
      size: json['size'] ?? 0,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
  final String key;
  final DateTime expiry;
  final CacheLevel level;
  final int size;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'expiry': expiry.toIso8601String(),
      'level': level.toString().split('.').last,
      'size': size,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

// Cache statistics model
class CacheStatistics {

  CacheStatistics({
    required this.totalItems,
    required this.memoryItems,
    required this.diskItems,
    required this.expiredItems,
    required this.totalSize,
    required this.hitRate,
  });

  factory CacheStatistics.empty() {
    return CacheStatistics(
      totalItems: 0,
      memoryItems: 0,
      diskItems: 0,
      expiredItems: 0,
      totalSize: 0,
      hitRate: 0.0,
    );
  }
  final int totalItems;
  final int memoryItems;
  final int diskItems;
  final int expiredItems;
  final int totalSize;
  final double hitRate;

  String get totalSizeFormatted {
    if (totalSize < 1024) return '$totalSize B';
    if (totalSize < 1024 * 1024) return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    if (totalSize < 1024 * 1024 * 1024) return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(totalSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}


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

  // Diagram-specific cache configuration
  static const String _diagramPrefix = 'diagram_';
  static const Duration _diagramTtl =
      Duration(days: 30); // Diagrams cached for 30 days
  static const int _maxDiagramCache = 500; // More diagrams can be cached

  // Usage tracking
  final Map<String, int> _usageCount = {};
  final Map<String, DateTime> _lastAccessed = {};

  // Public getter for initialization status
  bool get isInitialized => _isInitialized;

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
      final keys = _prefs.getKeys().where((key) =>
          key.startsWith(_cachePrefix) || key.startsWith(_metadataPrefix));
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
      final keys =
          _prefs.getKeys().where((key) => key.startsWith(_metadataPrefix));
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
      final diskKeys =
          _prefs.getKeys().where((key) => key.startsWith(_metadataPrefix));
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

  // ============================================================================
  // DIAGRAM-SPECIFIC CACHING (Enhancement #1)
  // ============================================================================

  /// Cache diagram with enhanced metadata for intelligent retrieval
  /// NOW SUPPORTS STYLE-AWARE CACHING (Enhancement #2)
  Future<void> cacheDiagram({
    required String prompt,
    required String base64Data,
    required String subject,
    required String topic,
    String? mimeType,
    String? style,
    String? complexity,
    String? colorScheme,
    String? annotationDensity,
  }) async {
    if (!_isInitialized) {
      Logger.warning('Cache service not initialized');
      return;
    }

    try {
      // Generate hash including style parameters for style-aware caching
      final hash = _generatePromptHash(
        prompt,
        style: style,
        complexity: complexity,
        colorScheme: colorScheme,
        annotationDensity: annotationDensity,
      );
      final diagramKey = '$_diagramPrefix$hash';

      final diagramData = {
        'base64': base64Data,
        'prompt': prompt,
        'subject': subject,
        'topic': topic,
        'mimeType': mimeType ?? 'image/png',
        'style': style,
        'complexity': complexity,
        'colorScheme': colorScheme,
        'annotationDensity': annotationDensity,
        'usageCount': 0,
        'generatedAt': DateTime.now().toIso8601String(),
        'hash': hash,
      };

      await store<Map<String, dynamic>>(
        key: diagramKey,
        data: diagramData,
        ttl: _diagramTtl,
        level: CacheLevel.disk, // Persist diagrams to disk
      );

      final styleInfo = style != null ? ' (style: $style)' : '';
      Logger.info('Diagram cached: $hash for $topic$styleInfo');
    } catch (e) {
      Logger.error('Failed to cache diagram: $e');
    }
  }

  /// Get cached diagram by prompt
  /// NOW SUPPORTS STYLE-AWARE RETRIEVAL (Enhancement #2)
  Future<Map<String, dynamic>?> getCachedDiagram(
    String prompt, {
    String? style,
    String? complexity,
    String? colorScheme,
    String? annotationDensity,
  }) async {
    if (!_isInitialized) return null;

    try {
      // Generate hash including style parameters
      final hash = _generatePromptHash(
        prompt,
        style: style,
        complexity: complexity,
        colorScheme: colorScheme,
        annotationDensity: annotationDensity,
      );
      final diagramKey = '$_diagramPrefix$hash';

      final cached = await retrieve<Map<String, dynamic>>(diagramKey);

      if (cached != null) {
        // Track usage
        await _incrementDiagramUsage(hash);
        final styleInfo = style != null ? ' (style: $style)' : '';
        Logger.debug('Diagram cache hit: $hash$styleInfo');
        return cached;
      }

      Logger.debug('Diagram cache miss: $hash');
      return null;
    } catch (e) {
      Logger.error('Failed to get cached diagram: $e');
      return null;
    }
  }

  /// Pre-generate and cache diagrams for upcoming content
  Future<void> preGenerateDiagrams({
    required List<Map<String, dynamic>> diagramPrompts,
    required Function(String prompt) generateFunction,
  }) async {
    if (!_isInitialized) return;

    Logger.info('Pre-generating ${diagramPrompts.length} diagrams...');

    for (final promptData in diagramPrompts) {
      try {
        final prompt = promptData['prompt'] as String;
        // subject and topic available for logging if needed
        final topic = promptData['topic'] as String? ?? 'Unknown';

        // Check if already cached
        final cached = await getCachedDiagram(prompt);
        if (cached != null) {
          Logger.debug(
              'Diagram already cached: ${_generatePromptHash(prompt)}');
          continue;
        }

        // Generate and cache in background
        Logger.info('Pre-generating diagram for: $topic');
        await generateFunction(prompt);

        // Rate limiting to avoid overwhelming API
        await Future.delayed(const Duration(seconds: 2));
      } catch (e) {
        Logger.error('Failed to pre-generate diagram: $e');
        // Continue with next diagram
      }
    }

    Logger.info('Pre-generation complete');
  }

  /// Get diagram usage statistics
  Future<DiagramCacheStats> getDiagramCacheStats() async {
    if (!_isInitialized) {
      return DiagramCacheStats.empty();
    }

    try {
      int totalDiagrams = 0;
      int totalSize = 0;
      int totalUsage = 0;
      final subjects = <String>{};
      final topics = <String>{};

      // Scan for diagram entries
      for (final key in _hiveBox.keys) {
        if (key.toString().startsWith('$_cachePrefix$_diagramPrefix')) {
          final data = await retrieve<Map<String, dynamic>>(
            key.toString().replaceFirst(_cachePrefix, ''),
          );

          if (data != null) {
            totalDiagrams++;
            totalSize += (data['base64'] as String? ?? '').length;
            totalUsage += data['usageCount'] as int? ?? 0;
            if (data['subject'] != null) {
              subjects.add(data['subject'] as String);
            }
            if (data['topic'] != null) topics.add(data['topic'] as String);
          }
        }
      }

      final hitRate = totalDiagrams > 0 ? (totalUsage / totalDiagrams) : 0.0;

      return DiagramCacheStats(
        totalDiagrams: totalDiagrams,
        totalSize: totalSize,
        averageUsage: totalDiagrams > 0 ? totalUsage / totalDiagrams : 0,
        hitRate: hitRate,
        subjectsCovered: subjects.length,
        topicsCovered: topics.length,
      );
    } catch (e) {
      Logger.error('Failed to get diagram stats: $e');
      return DiagramCacheStats.empty();
    }
  }

  /// Clean unused diagrams (LRU strategy)
  /// Clean up least-used diagrams to prevent unlimited cache growth
  /// Keeps most frequently accessed diagrams up to _maxDiagramCache limit
  Future<void> cleanUnusedDiagrams({int? keepCount}) async {
    if (!_isInitialized) return;

    final effectiveKeepCount = keepCount ??
        (_maxDiagramCache ~/ 2.5).toInt(); // Default: 200 for 500 max

    try {
      final diagrams = <({String key, int usage, DateTime accessed})>[];

      // Collect diagram info
      for (final key in _hiveBox.keys) {
        if (key.toString().startsWith('$_cachePrefix$_diagramPrefix')) {
          final dataKey = key.toString().replaceFirst(_cachePrefix, '');
          final data = await retrieve<Map<String, dynamic>>(dataKey);

          if (data != null) {
            final hash = data['hash'] as String? ?? '';
            diagrams.add((
              key: dataKey,
              usage: _usageCount[hash] ?? 0,
              accessed: _lastAccessed[hash] ?? DateTime.now(),
            ));
          }
        }
      }

      if (diagrams.length <= effectiveKeepCount) {
        Logger.info('Diagram cache within limits');
        return;
      }

      // Sort by usage and last accessed
      diagrams.sort((a, b) {
        final usageDiff = a.usage.compareTo(b.usage);
        if (usageDiff != 0) return usageDiff;
        return a.accessed.compareTo(b.accessed);
      });

      // Remove least used diagrams
      final toRemove = diagrams.length - effectiveKeepCount;
      for (int i = 0; i < toRemove; i++) {
        await remove(diagrams[i].key);
      }

      Logger.info(
          'Cleaned $toRemove unused diagrams from cache (kept $effectiveKeepCount)');
    } catch (e) {
      Logger.error('Failed to clean unused diagrams: $e');
    }
  }

  /// Clear all diagram cache entries
  /// Useful for testing or when storage needs to be freed
  Future<void> clearDiagramCache() async {
    if (!_isInitialized) return;

    try {
      int removedCount = 0;
      final keysToRemove = <String>[];

      // Find all diagram cache entries
      for (final key in _hiveBox.keys) {
        if (key.toString().startsWith('$_cachePrefix$_diagramPrefix')) {
          keysToRemove.add(key.toString());
        }
      }

      // Remove from Hive
      for (final key in keysToRemove) {
        await _hiveBox.delete(key);
        removedCount++;
      }

      // Clear from SharedPreferences as well
      final prefKeys = _prefs
          .getKeys()
          .where((key) => key.startsWith('$_cachePrefix$_diagramPrefix'));
      for (final key in prefKeys) {
        await _prefs.remove(key);
      }

      // Clear usage tracking for diagrams
      _usageCount.clear();
      _lastAccessed.clear();

      Logger.info('Cleared $removedCount diagram cache entries');
    } catch (e) {
      Logger.error('Failed to clear diagram cache: $e');
    }
  }

  /// Generate hash from prompt for consistent caching
  /// Generate hash from prompt for consistent caching
  /// NOW SUPPORTS STYLE-AWARE HASHING (Enhancement #2)
  String _generatePromptHash(
    String prompt, {
    String? style,
    String? complexity,
    String? colorScheme,
    String? annotationDensity,
  }) {
    // Build composite key including style parameters
    final styleKey = [
      prompt.trim().toLowerCase(),
      if (style != null) style,
      if (complexity != null) complexity,
      if (colorScheme != null) colorScheme,
      if (annotationDensity != null) annotationDensity,
    ].join('_');

    return styleKey.hashCode.abs().toString();
  }

  /// Increment diagram usage counter
  Future<void> _incrementDiagramUsage(String hash) async {
    try {
      _usageCount[hash] = (_usageCount[hash] ?? 0) + 1;
      _lastAccessed[hash] = DateTime.now();

      // Update stored diagram data
      final diagramKey = '$_diagramPrefix$hash';
      final cached = await retrieve<Map<String, dynamic>>(diagramKey);

      if (cached != null) {
        cached['usageCount'] = _usageCount[hash];
        cached['lastAccessed'] = DateTime.now().toIso8601String();

        await store<Map<String, dynamic>>(
          key: diagramKey,
          data: cached,
          ttl: _diagramTtl,
          level: CacheLevel.disk,
        );
      }
    } catch (e) {
      Logger.error('Failed to increment usage: $e');
    }
  }
}

// Diagram cache statistics
class DiagramCacheStats {
  final int totalDiagrams;
  final int totalSize;
  final double averageUsage;
  final double hitRate;
  final int subjectsCovered;
  final int topicsCovered;

  DiagramCacheStats({
    required this.totalDiagrams,
    required this.totalSize,
    required this.averageUsage,
    required this.hitRate,
    required this.subjectsCovered,
    required this.topicsCovered,
  });

  factory DiagramCacheStats.empty() {
    return DiagramCacheStats(
      totalDiagrams: 0,
      totalSize: 0,
      averageUsage: 0,
      hitRate: 0,
      subjectsCovered: 0,
      topicsCovered: 0,
    );
  }

  String get totalSizeFormatted {
    if (totalSize < 1024) return '$totalSize B';
    if (totalSize < 1024 * 1024) {
      return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    }
    if (totalSize < 1024 * 1024 * 1024) {
      return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(totalSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

// Cache levels
enum CacheLevel {
  memory, // Hive (fast, limited size)
  disk, // SharedPreferences (slower, persistent)
  both, // Both memory and disk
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
      expiry:
          DateTime.parse(json['expiry'] ?? DateTime.now().toIso8601String()),
      level: CacheLevel.values.firstWhere(
        (level) => level.toString().split('.').last == json['level'],
        orElse: () => CacheLevel.memory,
      ),
      createdAt:
          DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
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
      expiry:
          DateTime.parse(json['expiry'] ?? DateTime.now().toIso8601String()),
      level: CacheLevel.values.firstWhere(
        (level) => level.toString().split('.').last == json['level'],
        orElse: () => CacheLevel.memory,
      ),
      size: json['size'] ?? 0,
      createdAt:
          DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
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
    if (totalSize < 1024 * 1024) {
      return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    }
    if (totalSize < 1024 * 1024 * 1024) {
      return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(totalSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

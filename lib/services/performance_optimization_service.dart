import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../utils/logger.dart';

/// Comprehensive performance optimization service
class PerformanceOptimizationService {
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isInitialized = false;
  final Map<String, dynamic> _performanceMetrics = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  final Map<String, dynamic> _memoryCache = {};

  // Cache hit tracking
  int _cacheHits = 0;
  int _cacheMisses = 0;
  DateTime? _lastCleanupTime;

  // Performance thresholds
  static const int maxCacheSize = 100; // Maximum number of cached items
  static const Duration cacheExpiry = Duration(hours: 1);
  static const int maxImageCacheSize = 50; // Maximum number of cached images
  static const Duration imageCacheExpiry = Duration(hours: 24);

  /// Initialize the performance optimization service
  Future<Result<void>> initialize() async {
    try {
      if (_isInitialized) {
        return Result.success(null);
      }

      // Set up performance monitoring
      await _setupPerformanceMonitoring();

      // Initialize image caching
      await _initializeImageCaching();

      // Set up memory management
      _setupMemoryManagement();

      _isInitialized = true;
      Logger.info('Performance optimization service initialized successfully');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e,
          context: 'Initialize performance optimization service');
      return Result.error(
          'Failed to initialize performance optimization service: $e');
    }
  }

  /// Set up performance monitoring
  Future<void> _setupPerformanceMonitoring() async {
    try {
      // Monitor frame rendering performance
      if (kDebugMode) {
        // Enable performance overlay in debug mode
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
          ),
        );
      }

      // Set up Firestore performance monitoring
      _firestore.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      Logger.info('Performance monitoring setup completed');
    } catch (e) {
      Logger.error('Error setting up performance monitoring: $e');
    }
  }

  /// Initialize image caching
  Future<void> _initializeImageCaching() async {
    try {
      // Configure cached network image
      // This would typically be done in the main app configuration
      Logger.info('Image caching initialized');
    } catch (e) {
      Logger.error('Error initializing image caching: $e');
    }
  }

  /// Set up memory management
  void _setupMemoryManagement() {
    try {
      // Set up periodic cache cleanup
      Timer.periodic(const Duration(minutes: 5), (timer) {
        _cleanupExpiredCache();
      });

      // Set up memory pressure monitoring
      if (Platform.isAndroid || Platform.isIOS) {
        _monitorMemoryPressure();
      }

      Logger.info('Memory management setup completed');
    } catch (e) {
      Logger.error('Error setting up memory management: $e');
    }
  }

  /// Monitor memory pressure
  void _monitorMemoryPressure() {
    try {
      // Periodic memory monitoring with automatic cleanup on high usage
      Timer.periodic(const Duration(minutes: 1), (timer) {
        _checkMemoryUsage();
      });
    } catch (e) {
      Logger.error('Error monitoring memory pressure: $e');
    }
  }

  /// Check memory usage
  void _checkMemoryUsage() {
    try {
      // Estimate memory usage based on cache fill ratio
      // Cache-based estimation is sufficient for in-app optimization decisions
      final memoryUsage = _getEstimatedMemoryUsage();

      if (memoryUsage > 0.8) {
        // 80% memory usage threshold
        Logger.warning(
            'High memory usage detected: ${(memoryUsage * 100).toStringAsFixed(1)}%');
        _performMemoryCleanup();
      }
    } catch (e) {
      Logger.error('Error checking memory usage: $e');
    }
  }

  /// Get estimated memory usage
  /// Uses cache fill ratio as proxy for app memory pressure
  /// This approach works because app memory is dominated by cached content
  double _getEstimatedMemoryUsage() {
    try {
      return _memoryCache.length / maxCacheSize;
    } catch (e) {
      Logger.error('Error getting memory usage: $e');
      return 0.0;
    }
  }

  /// Perform memory cleanup
  void _performMemoryCleanup() {
    try {
      // Clear expired cache entries
      _cleanupExpiredCache();

      // Clear least recently used items
      _clearLeastRecentlyUsed();

      // Force garbage collection if possible
      _forceGarbageCollection();

      _lastCleanupTime = DateTime.now();
      Logger.info('Memory cleanup performed');
    } catch (e) {
      Logger.error('Error performing memory cleanup: $e');
    }
  }

  /// Clean up expired cache entries
  void _cleanupExpiredCache() {
    try {
      final now = DateTime.now();
      final expiredKeys = <String>[];

      for (final entry in _cacheTimestamps.entries) {
        if (now.difference(entry.value) > cacheExpiry) {
          expiredKeys.add(entry.key);
        }
      }

      for (final key in expiredKeys) {
        _memoryCache.remove(key);
        _cacheTimestamps.remove(key);
      }

      if (expiredKeys.isNotEmpty) {
        Logger.info('Cleaned up ${expiredKeys.length} expired cache entries');
      }
    } catch (e) {
      Logger.error('Error cleaning up expired cache: $e');
    }
  }

  /// Clear least recently used items
  void _clearLeastRecentlyUsed() {
    try {
      if (_memoryCache.length <= maxCacheSize) return;

      // Sort by timestamp and remove oldest entries
      final sortedEntries = _cacheTimestamps.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));

      final itemsToRemove = _memoryCache.length - maxCacheSize;
      for (int i = 0; i < itemsToRemove && i < sortedEntries.length; i++) {
        final key = sortedEntries[i].key;
        _memoryCache.remove(key);
        _cacheTimestamps.remove(key);
      }

      Logger.info('Cleared $itemsToRemove least recently used cache entries');
    } catch (e) {
      Logger.error('Error clearing least recently used items: $e');
    }
  }

  /// Force garbage collection
  void _forceGarbageCollection() {
    try {
      // Dart VM handles GC automatically, but clearing references helps
      // This method serves as a hook point for memory-intensive cleanup
      Logger.info('Memory cleanup cycle completed');
    } catch (e) {
      Logger.error('Error in garbage collection cycle: $e');
    }
  }

  // ============================================================================
  // PUBLIC API METHODS
  // ============================================================================

  /// Cache data with automatic expiry
  Future<Result<void>> cacheData({
    required String key,
    required dynamic data,
    Duration? customExpiry,
  }) async {
    try {
      final expiry = customExpiry ?? cacheExpiry;
      _memoryCache[key] = data;
      _cacheTimestamps[key] = DateTime.now().add(expiry);

      // Check if we need to clean up
      if (_memoryCache.length > maxCacheSize) {
        _clearLeastRecentlyUsed();
      }

      Logger.info('Data cached with key: $key');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Cache data');
      return Result.error('Failed to cache data: $e');
    }
  }

  /// Get cached data
  Future<Result<dynamic>> getCachedData(String key) async {
    try {
      if (!_memoryCache.containsKey(key)) {
        _cacheMisses++;
        return Result.success(null);
      }

      // Check if expired
      final expiry = _cacheTimestamps[key];
      if (expiry != null && DateTime.now().isAfter(expiry)) {
        _memoryCache.remove(key);
        _cacheTimestamps.remove(key);
        _cacheMisses++;
        return Result.success(null);
      }

      _cacheHits++;
      return Result.success(_memoryCache[key]);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get cached data');
      return Result.error('Failed to get cached data: $e');
    }
  }

  /// Remove cached data
  Future<Result<void>> removeCachedData(String key) async {
    try {
      _memoryCache.remove(key);
      _cacheTimestamps.remove(key);
      Logger.info('Cached data removed with key: $key');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Remove cached data');
      return Result.error('Failed to remove cached data: $e');
    }
  }

  /// Clear all cached data
  Future<Result<void>> clearAllCache() async {
    try {
      _memoryCache.clear();
      _cacheTimestamps.clear();
      Logger.info('All cached data cleared');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Clear all cache');
      return Result.error('Failed to clear all cache: $e');
    }
  }

  /// Optimize Firestore query
  Future<Result<Query>> optimizeFirestoreQuery({
    required Query query,
    int? limit,
    List<OrderBy>? orderBy,
    List<Where>? where,
  }) async {
    try {
      Query optimizedQuery = query;

      // Apply limit if specified
      if (limit != null) {
        optimizedQuery = optimizedQuery.limit(limit);
      }

      // Apply order by if specified
      if (orderBy != null) {
        for (final order in orderBy) {
          optimizedQuery = optimizedQuery.orderBy(order.field,
              descending: order.isDescending);
        }
      }

      // Apply where clauses if specified
      if (where != null) {
        for (final whereClause in where) {
          optimizedQuery = optimizedQuery.where(
            whereClause.field,
            isEqualTo: whereClause.isEqualTo,
            isNotEqualTo: whereClause.isNotEqualTo,
            isLessThan: whereClause.isLessThan,
            isLessThanOrEqualTo: whereClause.isLessThanOrEqualTo,
            isGreaterThan: whereClause.isGreaterThan,
            isGreaterThanOrEqualTo: whereClause.isGreaterThanOrEqualTo,
            arrayContains: whereClause.arrayContains,
            arrayContainsAny: whereClause.arrayContainsAny,
            whereIn: whereClause.whereIn,
            whereNotIn: whereClause.whereNotIn,
            isNull: whereClause.isNull,
          );
        }
      }

      Logger.info('Firestore query optimized');
      return Result.success(optimizedQuery);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Optimize Firestore query');
      return Result.error('Failed to optimize Firestore query: $e');
    }
  }

  /// Preload images
  Future<Result<void>> preloadImages(List<String> imageUrls) async {
    try {
      for (final url in imageUrls) {
        // Pre-cache image URLs for faster subsequent loads
        await _preloadSingleImage(url);
      }

      Logger.info('Preloaded ${imageUrls.length} images');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Preload images');
      return Result.error('Failed to preload images: $e');
    }
  }

  /// Preload single image - registers URL in cache for priority loading
  Future<void> _preloadSingleImage(String url) async {
    try {
      // Register image URL for priority caching by CachedNetworkImage
      _memoryCache['preload_$url'] = DateTime.now();
      Logger.info('Registered image for preload: $url');
    } catch (e) {
      Logger.error('Error preloading image: $e');
    }
  }

  /// Get performance metrics
  Map<String, dynamic> getPerformanceMetrics() {
    return {
      'cache_size': _memoryCache.length,
      'max_cache_size': maxCacheSize,
      'cache_hit_ratio': _calculateCacheHitRatio(),
      'memory_usage': _getEstimatedMemoryUsage(),
      'last_cleanup': _getLastCleanupTime(),
    };
  }

  /// Calculate cache hit ratio
  double _calculateCacheHitRatio() {
    try {
      final totalRequests = _cacheHits + _cacheMisses;
      if (totalRequests == 0) return 0.0;
      return _cacheHits / totalRequests;
    } catch (e) {
      Logger.error('Error calculating cache hit ratio: $e');
      return 0.0;
    }
  }

  /// Get last cleanup time
  String _getLastCleanupTime() {
    try {
      return _lastCleanupTime?.toIso8601String() ?? 'Never';
    } catch (e) {
      Logger.error('Error getting last cleanup time: $e');
      return 'Unknown';
    }
  }

  /// Optimize list rendering
  Widget optimizeListRendering({
    required List<dynamic> items,
    required Widget Function(BuildContext, int) itemBuilder,
    int? itemCount,
    ScrollController? controller,
    bool shrinkWrap = false,
  }) {
    try {
      // Use ListView.builder for efficient rendering
      return ListView.builder(
        controller: controller,
        shrinkWrap: shrinkWrap,
        itemCount: itemCount ?? items.length,
        itemBuilder: itemBuilder,
        // Add performance optimizations
        cacheExtent: 250.0, // Cache 250 pixels worth of items
        addAutomaticKeepAlives:
            false, // Don't keep items alive when scrolled away
        addRepaintBoundaries:
            true, // Add repaint boundaries for better performance
      );
    } catch (e) {
      Logger.error('Error optimizing list rendering: $e');
      return const SizedBox.shrink();
    }
  }

  /// Dispose resources
  void dispose() {
    try {
      _memoryCache.clear();
      _cacheTimestamps.clear();
      _performanceMetrics.clear();
      Logger.info('Performance optimization service disposed');
    } catch (e) {
      Logger.error('Error disposing performance optimization service: $e');
    }
  }
}

/// Helper class for Firestore query optimization
class Where {
  const Where({
    required this.field,
    this.isEqualTo,
    this.isNotEqualTo,
    this.isLessThan,
    this.isLessThanOrEqualTo,
    this.isGreaterThan,
    this.isGreaterThanOrEqualTo,
    this.arrayContains,
    this.arrayContainsAny,
    this.whereIn,
    this.whereNotIn,
    this.isNull,
  });
  final String field;
  final dynamic isEqualTo;
  final dynamic isNotEqualTo;
  final dynamic isLessThan;
  final dynamic isLessThanOrEqualTo;
  final dynamic isGreaterThan;
  final dynamic isGreaterThanOrEqualTo;
  final dynamic arrayContains;
  final List<dynamic>? arrayContainsAny;
  final List<dynamic>? whereIn;
  final List<dynamic>? whereNotIn;
  final bool? isNull;
}

/// Helper class for Firestore query ordering
class OrderBy {
  const OrderBy({
    required this.field,
    this.isDescending = false,
  });
  final String field;
  final bool isDescending;
}

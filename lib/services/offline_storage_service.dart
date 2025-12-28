import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Offline-first storage service using Hive
///
/// Features:
/// - Local data persistence with Hive
/// - Sync queue for offline operations
/// - Automatic sync on reconnection
/// - Conflict resolution strategies
/// - Data versioning
/// - Cache management

/// Sync operation types
enum SyncOperationType {
  create,
  update,
  delete,
}

/// Sync status
enum SyncStatus {
  pending,
  syncing,
  synced,
  failed,
}

/// Sync operation model
class SyncOperation {
  final String id;
  final String collection;
  final SyncOperationType type;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  SyncStatus status;
  int retryCount;
  String? error;

  SyncOperation({
    required this.id,
    required this.collection,
    required this.type,
    required this.data,
    required this.timestamp,
    this.status = SyncStatus.pending,
    this.retryCount = 0,
    this.error,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'collection': collection,
        'type': type.name,
        'data': data,
        'timestamp': timestamp.toIso8601String(),
        'status': status.name,
        'retryCount': retryCount,
        'error': error,
      };

  factory SyncOperation.fromJson(Map<String, dynamic> json) => SyncOperation(
        id: json['id'],
        collection: json['collection'],
        type:
            SyncOperationType.values.firstWhere((e) => e.name == json['type']),
        data: Map<String, dynamic>.from(json['data']),
        timestamp: DateTime.parse(json['timestamp']),
        status: SyncStatus.values.firstWhere((e) => e.name == json['status']),
        retryCount: json['retryCount'] ?? 0,
        error: json['error'],
      );
}

/// Offline storage service
class OfflineStorageService extends ChangeNotifier {
  static const String _syncQueueBox = 'sync_queue';
  static const String _cacheBox = 'cache';
  static const String _metadataBox = 'metadata';
  static const int _maxRetries = 3;

  Box<String>? _syncQueue;
  Box<String>? _cache;
  Box<String>? _metadata;

  bool _isOnline = true;
  bool _isSyncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  final List<SyncOperation> _pendingOperations = [];

  /// Get online status
  bool get isOnline => _isOnline;

  /// Get syncing status
  bool get isSyncing => _isSyncing;

  /// Get pending operations count
  int get pendingOperationsCount => _pendingOperations.length;

  /// Initialize the service
  Future<void> initialize() async {
    try {
      // Initialize Hive
      await Hive.initFlutter();

      // Open boxes
      _syncQueue = await Hive.openBox<String>(_syncQueueBox);
      _cache = await Hive.openBox<String>(_cacheBox);
      _metadata = await Hive.openBox<String>(_metadataBox);

      // Load pending operations
      await _loadPendingOperations();

      // Monitor connectivity
      _monitorConnectivity();

      debugPrint('OfflineStorageService initialized');
    } catch (e) {
      debugPrint('Error initializing OfflineStorageService: $e');
      rethrow;
    }
  }

  /// Monitor connectivity changes
  void _monitorConnectivity() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) async {
      final result =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
      final wasOffline = !_isOnline;
      _isOnline = result != ConnectivityResult.none;
      notifyListeners();

      if (wasOffline && _isOnline) {
        debugPrint('Reconnected! Starting sync...');
        await syncPendingOperations();
      } else if (!_isOnline) {
        debugPrint('Connection lost. Working offline...');
      }
    });

    // Check initial connectivity
    Connectivity().checkConnectivity().then((result) {
      _isOnline =
          result.isNotEmpty && !result.contains(ConnectivityResult.none);
      notifyListeners();
    });
  }

  /// Load pending operations from storage
  Future<void> _loadPendingOperations() async {
    try {
      _pendingOperations.clear();

      for (var key in _syncQueue?.keys ?? []) {
        final json = _syncQueue!.get(key);
        if (json != null) {
          final operation = SyncOperation.fromJson(jsonDecode(json));
          if (operation.status != SyncStatus.synced) {
            _pendingOperations.add(operation);
          }
        }
      }

      _pendingOperations.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      debugPrint('Loaded ${_pendingOperations.length} pending operations');
    } catch (e) {
      debugPrint('Error loading pending operations: $e');
    }
  }

  /// Save data to cache
  Future<void> saveToCache(
    String collection,
    String key,
    Map<String, dynamic> data, {
    Duration? ttl,
  }) async {
    try {
      final cacheKey = '$collection:$key';
      final cacheData = {
        'data': data,
        'timestamp': DateTime.now().toIso8601String(),
        'ttl': ttl?.inSeconds,
      };

      await _cache?.put(cacheKey, jsonEncode(cacheData));
      debugPrint('Saved to cache: $cacheKey');
    } catch (e) {
      debugPrint('Error saving to cache: $e');
    }
  }

  /// Get data from cache
  Future<Map<String, dynamic>?> getFromCache(
    String collection,
    String key,
  ) async {
    try {
      final cacheKey = '$collection:$key';
      final json = _cache?.get(cacheKey);

      if (json == null) return null;

      final cacheData = jsonDecode(json);
      final timestamp = DateTime.parse(cacheData['timestamp']);
      final ttl = cacheData['ttl'] as int?;

      // Check if expired
      if (ttl != null) {
        final expiry = timestamp.add(Duration(seconds: ttl));
        if (DateTime.now().isAfter(expiry)) {
          await _cache?.delete(cacheKey);
          return null;
        }
      }

      return Map<String, dynamic>.from(cacheData['data']);
    } catch (e) {
      debugPrint('Error getting from cache: $e');
      return null;
    }
  }

  /// Queue operation for sync
  Future<void> queueOperation(
    String collection,
    String id,
    SyncOperationType type,
    Map<String, dynamic> data,
  ) async {
    try {
      final operation = SyncOperation(
        id: id,
        collection: collection,
        type: type,
        data: data,
        timestamp: DateTime.now(),
      );

      _pendingOperations.add(operation);
      await _syncQueue?.put(operation.id, jsonEncode(operation.toJson()));

      debugPrint('Queued ${type.name} operation for $collection:$id');
      notifyListeners();

      // Try to sync if online
      if (_isOnline) {
        await syncPendingOperations();
      }
    } catch (e) {
      debugPrint('Error queueing operation: $e');
    }
  }

  /// Sync all pending operations
  Future<void> syncPendingOperations() async {
    if (_isSyncing || !_isOnline || _pendingOperations.isEmpty) {
      return;
    }

    _isSyncing = true;
    notifyListeners();

    try {
      final operations = List<SyncOperation>.from(_pendingOperations);

      for (var operation in operations) {
        if (operation.status == SyncStatus.synced) continue;

        try {
          operation.status = SyncStatus.syncing;
          await _syncQueue?.put(operation.id, jsonEncode(operation.toJson()));

          // Simulate sync operation (replace with actual Firebase/API calls)
          await _performSync(operation);

          operation.status = SyncStatus.synced;
          _pendingOperations.remove(operation);
          await _syncQueue?.delete(operation.id);

          debugPrint(
              'Synced ${operation.type.name} for ${operation.collection}:${operation.id}');
        } catch (e) {
          operation.retryCount++;
          operation.error = e.toString();

          if (operation.retryCount >= _maxRetries) {
            operation.status = SyncStatus.failed;
            debugPrint(
                'Operation failed after $_maxRetries retries: ${operation.id}');
          } else {
            operation.status = SyncStatus.pending;
            debugPrint(
                'Operation retry ${operation.retryCount}/$_maxRetries: ${operation.id}');
          }

          await _syncQueue?.put(operation.id, jsonEncode(operation.toJson()));
        }
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Perform actual sync operation (implement with your backend)
  Future<void> _performSync(SyncOperation operation) async {
    try {
      // Perform actual Firebase/API sync based on operation type
      switch (operation.type) {
        case SyncOperationType.create:
          await FirebaseFirestore.instance
              .collection(operation.collection)
              .doc(operation.id)
              .set(operation.data);
          break;

        case SyncOperationType.update:
          await FirebaseFirestore.instance
              .collection(operation.collection)
              .doc(operation.id)
              .update(operation.data);
          break;

        case SyncOperationType.delete:
          await FirebaseFirestore.instance
              .collection(operation.collection)
              .doc(operation.id)
              .delete();
          break;
      }

      // Simulate network delay for testing purposes
      await Future.delayed(const Duration(milliseconds: 200));
    } catch (e) {
      // Log error and rethrow for sync queue to handle
      debugPrint('Sync operation failed: $e');
      rethrow;
    }
  }

  /// Clear cache
  Future<void> clearCache({String? collection}) async {
    try {
      if (collection != null) {
        final keys =
            _cache?.keys.where((key) => key.startsWith('$collection:'));
        for (var key in keys ?? []) {
          await _cache?.delete(key);
        }
        debugPrint('Cleared cache for $collection');
      } else {
        await _cache?.clear();
        debugPrint('Cleared all cache');
      }
    } catch (e) {
      debugPrint('Error clearing cache: $e');
    }
  }

  /// Get cache size
  int getCacheSize() => _cache?.length ?? 0;

  /// Get sync queue size
  int getSyncQueueSize() => _pendingOperations.length;

  /// Retry failed operations
  Future<void> retryFailedOperations() async {
    final failedOperations = _pendingOperations
        .where((op) => op.status == SyncStatus.failed)
        .toList();

    for (var operation in failedOperations) {
      operation.status = SyncStatus.pending;
      operation.retryCount = 0;
      operation.error = null;
      await _syncQueue?.put(operation.id, jsonEncode(operation.toJson()));
    }

    notifyListeners();
    await syncPendingOperations();
  }

  /// Clear all pending operations (use with caution)
  Future<void> clearSyncQueue() async {
    try {
      _pendingOperations.clear();
      await _syncQueue?.clear();
      debugPrint('Cleared sync queue');
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing sync queue: $e');
    }
  }

  /// Save metadata
  Future<void> saveMetadata(String key, dynamic value) async {
    try {
      await _metadata?.put(key, jsonEncode(value));
    } catch (e) {
      debugPrint('Error saving metadata: $e');
    }
  }

  /// Get metadata
  Future<dynamic> getMetadata(String key) async {
    try {
      final json = _metadata?.get(key);
      return json != null ? jsonDecode(json) : null;
    } catch (e) {
      debugPrint('Error getting metadata: $e');
      return null;
    }
  }

  /// Dispose resources
  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}

/// Extension for easy offline operations
extension OfflineOperations on OfflineStorageService {
  /// Create operation
  Future<void> createOffline(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    await saveToCache(collection, id, data);
    await queueOperation(collection, id, SyncOperationType.create, data);
  }

  /// Update operation
  Future<void> updateOffline(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    await saveToCache(collection, id, data);
    await queueOperation(collection, id, SyncOperationType.update, data);
  }

  /// Delete operation
  Future<void> deleteOffline(
    String collection,
    String id,
  ) async {
    final cacheKey = '$collection:$id';
    await _cache?.delete(cacheKey);
    await queueOperation(collection, id, SyncOperationType.delete, {});
  }

  /// Get with offline fallback
  Future<Map<String, dynamic>?> getWithFallback(
    String collection,
    String id,
    Future<Map<String, dynamic>?> Function() fetchOnline,
  ) async {
    if (isOnline) {
      try {
        final data = await fetchOnline();
        if (data != null) {
          await saveToCache(collection, id, data);
        }
        return data;
      } catch (e) {
        debugPrint('Error fetching online, using cache: $e');
        return await getFromCache(collection, id);
      }
    } else {
      return await getFromCache(collection, id);
    }
  }
}

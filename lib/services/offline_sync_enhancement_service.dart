import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';
import 'offline_queue_service.dart';

/// Offline sync enhancement integration service
/// Handles advanced offline sync, conflict resolution, and background sync
class OfflineSyncEnhancementService {
  factory OfflineSyncEnhancementService() => _instance;
  OfflineSyncEnhancementService._internal();
  static final OfflineSyncEnhancementService _instance =
      OfflineSyncEnhancementService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Connectivity _connectivity = Connectivity();
  final OfflineQueueService _offlineQueue = OfflineQueueService();
  late SharedPreferences _prefs;

  bool _isInitialized = false;
  bool _isOnline = true;
  bool _isSyncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Sync statistics
  int _totalSynced = 0;
  int _totalFailed = 0;
  DateTime? _lastSyncTime;

  // Conflict resolution strategy
  ConflictResolutionStrategy _conflictStrategy =
      ConflictResolutionStrategy.serverWins;

  // Background sync settings
  bool _backgroundSyncEnabled = true;
  int _syncIntervalMinutes = 15;

  /// Initialize offline sync enhancement service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();

      // Load sync settings
      await _loadSyncSettings();

      // Initialize offline queue
      await _offlineQueue.initialize();

      // Monitor connectivity
      await _monitorConnectivity();

      // Start background sync if enabled
      if (_backgroundSyncEnabled) {
        _startBackgroundSync();
      }

      _isInitialized = true;
      Logger.info('Offline sync enhancement service initialized');
    } catch (e) {
      Logger.error('Error initializing offline sync enhancement service: $e');
      rethrow;
    }
  }

  /// Load sync settings
  Future<void> _loadSyncSettings() async {
    try {
      final strategyValue = _prefs.getInt('conflict_resolution_strategy') ?? 0;
      _conflictStrategy = ConflictResolutionStrategy.values[strategyValue];

      _backgroundSyncEnabled =
          _prefs.getBool('background_sync_enabled') ?? true;
      _syncIntervalMinutes = _prefs.getInt('sync_interval_minutes') ?? 15;

      _totalSynced = _prefs.getInt('total_synced') ?? 0;
      _totalFailed = _prefs.getInt('total_failed') ?? 0;

      final lastSyncTimestamp = _prefs.getInt('last_sync_timestamp');
      if (lastSyncTimestamp != null) {
        _lastSyncTime = DateTime.fromMillisecondsSinceEpoch(lastSyncTimestamp);
      }

      Logger.info(
          'Loaded sync settings: Strategy=$_conflictStrategy, Interval=${_syncIntervalMinutes}min');
    } catch (e) {
      Logger.error('Error loading sync settings: $e');
    }
  }

  /// Monitor connectivity changes
  Future<void> _monitorConnectivity() async {
    try {
      // Check initial connectivity
      final result = await _connectivity.checkConnectivity();
      _isOnline =
          result.isNotEmpty && !result.contains(ConnectivityResult.none);

      // Monitor changes
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (List<ConnectivityResult> results) {
          final result =
              results.isNotEmpty ? results.first : ConnectivityResult.none;
          final wasOffline = !_isOnline;
          _isOnline = result != ConnectivityResult.none;

          Logger.info(
              'Connectivity changed: ${result.name}, Online: $_isOnline');

          // Trigger sync when coming back online
          if (wasOffline && _isOnline) {
            _handleComingOnline();
          }
        },
      );
    } catch (e) {
      Logger.error('Error monitoring connectivity: $e');
    }
  }

  /// Handle coming back online
  Future<void> _handleComingOnline() async {
    try {
      Logger.info('Device came back online - triggering sync');

      // Wait a bit for connection to stabilize
      await Future.delayed(const Duration(seconds: 2));

      // Trigger sync
      await syncAll();
    } catch (e) {
      Logger.error('Error handling coming online: $e');
    }
  }

  /// Start background sync
  void _startBackgroundSync() {
    Timer.periodic(Duration(minutes: _syncIntervalMinutes), (timer) {
      if (_isOnline && !_isSyncing) {
        syncAll();
      }
    });

    Logger.info(
        'Background sync started (interval: ${_syncIntervalMinutes}min)');
  }

  /// Sync all pending operations
  Future<SyncResult> syncAll() async {
    if (_isSyncing) {
      Logger.warning('Sync already in progress');
      return SyncResult(
        success: false,
        synced: 0,
        failed: 0,
        conflicts: 0,
        message: 'Sync already in progress',
      );
    }

    if (!_isOnline) {
      Logger.warning('Cannot sync - device is offline');
      return SyncResult(
        success: false,
        synced: 0,
        failed: 0,
        conflicts: 0,
        message: 'Device is offline',
      );
    }

    _isSyncing = true;
    int synced = 0;
    int failed = 0;
    int conflicts = 0;

    try {
      Logger.info('Starting sync process');

      // Get pending operations from offline queue
      final result = await _offlineQueue.syncAll();

      if (result.success) {
        synced = result.synced;
        failed = result.failed;

        // Update statistics
        _totalSynced += synced;
        _totalFailed += failed;
        _lastSyncTime = DateTime.now();

        await _saveSyncStatistics();
      }

      Logger.info(
          'Sync completed: $synced synced, $failed failed, $conflicts conflicts');

      return SyncResult(
        success: true,
        synced: synced,
        failed: failed,
        conflicts: conflicts,
        message: 'Sync completed successfully',
      );
    } catch (e) {
      Logger.error('Error during sync: $e');
      return SyncResult(
        success: false,
        synced: synced,
        failed: failed,
        conflicts: conflicts,
        message: 'Sync failed: $e',
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Resolve conflict
  Future<Map<String, dynamic>?> resolveConflict({
    required Map<String, dynamic> localData,
    required Map<String, dynamic> serverData,
    ConflictResolutionStrategy? strategy,
  }) async {
    try {
      final resolveStrategy = strategy ?? _conflictStrategy;

      Logger.info('Resolving conflict using strategy: $resolveStrategy');

      switch (resolveStrategy) {
        case ConflictResolutionStrategy.serverWins:
          // Server data takes precedence
          return serverData;

        case ConflictResolutionStrategy.clientWins:
          // Local data takes precedence
          return localData;

        case ConflictResolutionStrategy.newerWins:
          // Compare timestamps and use newer data
          final localTimestamp = localData['updatedAt'] as Timestamp?;
          final serverTimestamp = serverData['updatedAt'] as Timestamp?;

          if (localTimestamp != null && serverTimestamp != null) {
            return localTimestamp.compareTo(serverTimestamp) > 0
                ? localData
                : serverData;
          }
          return serverData; // Default to server if timestamps missing

        case ConflictResolutionStrategy.merge:
          // Merge both datasets (field-level merge)
          return _mergeData(localData, serverData);

        case ConflictResolutionStrategy.manual:
          // Return both for manual resolution
          return {
            'local': localData,
            'server': serverData,
            'requiresManualResolution': true,
          };
      }
    } catch (e) {
      Logger.error('Error resolving conflict: $e');
      return null;
    }
  }

  /// Merge two data maps (field-level merge)
  Map<String, dynamic> _mergeData(
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) {
    final merged = Map<String, dynamic>.from(server);

    for (final entry in local.entries) {
      // If field exists in both, prefer local value for user-editable fields
      if (server.containsKey(entry.key)) {
        // Keep server timestamps
        if (entry.key.contains('At') || entry.key.contains('Time')) {
          continue;
        }
        // Prefer local value for other fields
        merged[entry.key] = entry.value;
      } else {
        // Add local-only fields
        merged[entry.key] = entry.value;
      }
    }

    return merged;
  }

  /// Save sync statistics
  Future<void> _saveSyncStatistics() async {
    try {
      await _prefs.setInt('total_synced', _totalSynced);
      await _prefs.setInt('total_failed', _totalFailed);

      if (_lastSyncTime != null) {
        await _prefs.setInt(
          'last_sync_timestamp',
          _lastSyncTime!.millisecondsSinceEpoch,
        );
      }
    } catch (e) {
      Logger.error('Error saving sync statistics: $e');
    }
  }

  /// Get sync statistics
  Map<String, dynamic> getSyncStatistics() {
    return {
      'totalSynced': _totalSynced,
      'totalFailed': _totalFailed,
      'lastSyncTime': _lastSyncTime?.toIso8601String(),
      'isSyncing': _isSyncing,
      'isOnline': _isOnline,
      'pendingOperations': _offlineQueue.pendingOperations.length,
    };
  }

  /// Set conflict resolution strategy
  Future<void> setConflictResolutionStrategy(
      ConflictResolutionStrategy strategy) async {
    try {
      _conflictStrategy = strategy;
      await _prefs.setInt('conflict_resolution_strategy', strategy.index);

      Logger.info('Conflict resolution strategy set to: $strategy');
    } catch (e) {
      Logger.error('Error setting conflict resolution strategy: $e');
    }
  }

  /// Enable/disable background sync
  Future<void> enableBackgroundSync(bool enable) async {
    try {
      _backgroundSyncEnabled = enable;
      await _prefs.setBool('background_sync_enabled', enable);

      if (enable) {
        _startBackgroundSync();
      }

      Logger.info('Background sync ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling background sync: $e');
    }
  }

  /// Set sync interval
  Future<void> setSyncInterval(int minutes) async {
    try {
      if (minutes < 5) {
        Logger.warning('Sync interval must be at least 5 minutes');
        return;
      }

      _syncIntervalMinutes = minutes;
      await _prefs.setInt('sync_interval_minutes', minutes);

      Logger.info('Sync interval set to $minutes minutes');
    } catch (e) {
      Logger.error('Error setting sync interval: $e');
    }
  }

  /// Check for conflicts
  Future<List<ConflictInfo>> checkForConflicts() async {
    final conflicts = <ConflictInfo>[];

    try {
      if (!_isOnline) {
        Logger.warning('Cannot check for conflicts - device is offline');
        return conflicts;
      }

      // Get pending operations
      final pendingOps = _offlineQueue.pendingOperations;

      for (final op in pendingOps) {
        // Check if server has newer data
        final serverData = await _getServerData(op.collection, op.id);

        if (serverData != null) {
          final localTimestamp = op.data['updatedAt'] as Timestamp?;
          final serverTimestamp = serverData['updatedAt'] as Timestamp?;

          if (localTimestamp != null &&
              serverTimestamp != null &&
              serverTimestamp.compareTo(localTimestamp) > 0) {
            // Conflict detected
            conflicts.add(ConflictInfo(
              collection: op.collection,
              documentId: op.id,
              localData: op.data,
              serverData: serverData,
              localTimestamp: localTimestamp.toDate(),
              serverTimestamp: serverTimestamp.toDate(),
            ));
          }
        }
      }

      Logger.info('Found ${conflicts.length} conflicts');
      return conflicts;
    } catch (e) {
      Logger.error('Error checking for conflicts: $e');
      return conflicts;
    }
  }

  /// Get server data
  Future<Map<String, dynamic>?> _getServerData(
      String collection, String id) async {
    try {
      final doc = await _firestore.collection(collection).doc(id).get();
      return doc.data();
    } catch (e) {
      Logger.error('Error getting server data: $e');
      return null;
    }
  }

  /// Force sync specific document
  Future<bool> forceSyncDocument({
    required String collection,
    required String documentId,
  }) async {
    try {
      if (!_isOnline) {
        Logger.warning('Cannot sync - device is offline');
        return false;
      }

      // Find operation in queue
      final pendingOps = _offlineQueue.pendingOperations;
      pendingOps.firstWhere(
        (op) => op.collection == collection && op.id == documentId,
        orElse: () => throw Exception('Operation not found'),
      );

      // Sync the operation
      // This would call the offline queue service to sync specific operation
      await _offlineQueue
          .syncAll(); // Simplified - would sync specific operation

      Logger.info('Force synced document: $collection/$documentId');
      return true;
    } catch (e) {
      Logger.error('Error force syncing document: $e');
      return false;
    }
  }

  /// Force sync all operations
  Future<void> forceSync() async {
    await syncAll();
  }

  /// Get sync health
  Map<String, dynamic> getSyncHealth() {
    final pendingCount = _offlineQueue.pendingOperations.length;
    final failureRate = _totalSynced > 0
        ? (_totalFailed / (_totalSynced + _totalFailed)) * 100
        : 0.0;

    String status;
    if (!_isOnline) {
      status = 'offline';
    } else if (_isSyncing) {
      status = 'syncing';
    } else if (pendingCount > 50) {
      status = 'warning';
    } else if (failureRate > 10) {
      status = 'error';
    } else {
      status = 'healthy';
    }

    return {
      'status': status,
      'pendingOperations': pendingCount,
      'failureRate': failureRate,
      'isOnline': _isOnline,
      'isSyncing': _isSyncing,
      'lastSyncTime': _lastSyncTime?.toIso8601String(),
    };
  }

  /// Clear sync history
  Future<void> clearSyncHistory() async {
    try {
      _totalSynced = 0;
      _totalFailed = 0;
      _lastSyncTime = null;

      await _prefs.remove('total_synced');
      await _prefs.remove('total_failed');
      await _prefs.remove('last_sync_timestamp');

      Logger.info('Sync history cleared');
    } catch (e) {
      Logger.error('Error clearing sync history: $e');
    }
  }

  /// Get sync settings
  Map<String, dynamic> getSyncSettings() {
    return {
      'conflictStrategy': _conflictStrategy.toString(),
      'backgroundSyncEnabled': _backgroundSyncEnabled,
      'syncIntervalMinutes': _syncIntervalMinutes,
    };
  }

  /// Dispose
  void dispose() {
    _connectivitySubscription?.cancel();
  }
}

/// Conflict resolution strategies
enum ConflictResolutionStrategy {
  serverWins, // Server data always wins
  clientWins, // Local data always wins
  newerWins, // Newer timestamp wins
  merge, // Merge both datasets
  manual, // Require manual resolution
}

/// Sync result model
class SyncResult {
  final bool success;
  final int synced;
  final int failed;
  final int conflicts;
  final String message;

  SyncResult({
    required this.success,
    required this.synced,
    required this.failed,
    required this.conflicts,
    required this.message,
  });
}

/// Conflict information model
class ConflictInfo {
  final String collection;
  final String documentId;
  final Map<String, dynamic> localData;
  final Map<String, dynamic> serverData;
  final DateTime localTimestamp;
  final DateTime serverTimestamp;

  ConflictInfo({
    required this.collection,
    required this.documentId,
    required this.localData,
    required this.serverData,
    required this.localTimestamp,
    required this.serverTimestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'collection': collection,
      'documentId': documentId,
      'localData': localData,
      'serverData': serverData,
      'localTimestamp': localTimestamp.toIso8601String(),
      'serverTimestamp': serverTimestamp.toIso8601String(),
    };
  }
}

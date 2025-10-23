import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'dart:convert';

/// Types of operations that can be queued offline
enum OfflineOperationType {
  firestoreWrite,
  firestoreUpdate,
  firestoreDelete,
  xpAward,
  questProgress,
  battleResult,
  studySession,
  achievementUnlock,
  leaderboardUpdate,
  custom,
}

/// Queued operation model
class QueuedOperation {
  final String id;
  final OfflineOperationType type;
  final String collection;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  final int retryCount;
  final bool priority;

  QueuedOperation({
    required this.id,
    required this.type,
    required this.collection,
    required this.data,
    required this.timestamp,
    this.retryCount = 0,
    this.priority = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'collection': collection,
        'data': data,
        'timestamp': timestamp.toIso8601String(),
        'retryCount': retryCount,
        'priority': priority,
      };

  factory QueuedOperation.fromJson(Map<String, dynamic> json) =>
      QueuedOperation(
        id: json['id'] as String,
        type: OfflineOperationType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => OfflineOperationType.custom,
        ),
        collection: json['collection'] as String,
        data: Map<String, dynamic>.from(json['data'] as Map),
        timestamp: DateTime.parse(json['timestamp'] as String),
        retryCount: json['retryCount'] as int? ?? 0,
        priority: json['priority'] as bool? ?? false,
      );

  QueuedOperation copyWith({int? retryCount}) => QueuedOperation(
        id: id,
        type: type,
        collection: collection,
        data: data,
        timestamp: timestamp,
        retryCount: retryCount ?? this.retryCount,
        priority: priority,
      );
}

/// Service that manages offline operation queuing and synchronization
class OfflineQueueService extends ChangeNotifier {
  static final OfflineQueueService _instance = OfflineQueueService._internal();
  factory OfflineQueueService() => _instance;
  OfflineQueueService._internal();

  static const String _boxName = 'offline_queue';
  static const int _maxRetries = 3;
  static const int _syncBatchSize = 10;

  Box<String>? _queueBox;
  bool _isInitialized = false;
  bool _isOnline = true;
  bool _isSyncing = false;

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  final StreamController<SyncEvent> _syncEventController =
      StreamController.broadcast();
  final List<QueuedOperation> _pendingOperations = [];

  int _totalQueued = 0;
  int _successfullySynced = 0;
  int _failedOperations = 0;

  /// Initialize the offline queue service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _queueBox = await Hive.openBox<String>(_boxName);
      await _loadQueuedOperations();
      await _checkConnectivity();
      _startConnectivityMonitoring();

      _isInitialized = true;
      debugPrint(
          'OfflineQueueService: Initialized with ${_pendingOperations.length} pending operations');
    } catch (e) {
      debugPrint('OfflineQueueService: Initialization error: $e');
    }
  }

  /// Stream of sync events for UI updates
  Stream<SyncEvent> get syncEventStream => _syncEventController.stream;

  /// Check if device is online
  Future<void> _checkConnectivity() async {
    final result = await _connectivity.checkConnectivity();
    _isOnline = result != ConnectivityResult.none;

    if (_isOnline && _pendingOperations.isNotEmpty) {
      debugPrint('OfflineQueueService: Online - Starting auto-sync');
      unawaited(syncAll());
    }
  }

  /// Monitor connectivity changes
  void _startConnectivityMonitoring() {
    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen((result) {
      final wasOnline = _isOnline;
      _isOnline = result != ConnectivityResult.none;

      debugPrint(
          'OfflineQueueService: Connectivity changed - Online: $_isOnline');

      if (!wasOnline && _isOnline && _pendingOperations.isNotEmpty) {
        debugPrint(
            'OfflineQueueService: Reconnected - Auto-syncing ${_pendingOperations.length} operations');
        unawaited(syncAll());
      }

      notifyListeners();
    });
  }

  /// Load queued operations from persistent storage
  Future<void> _loadQueuedOperations() async {
    try {
      _pendingOperations.clear();

      final keys = _queueBox?.keys.toList() ?? [];
      for (final key in keys) {
        final jsonStr = _queueBox?.get(key);
        if (jsonStr != null) {
          final json = jsonDecode(jsonStr) as Map<String, dynamic>;
          final operation = QueuedOperation.fromJson(json);
          _pendingOperations.add(operation);
        }
      }

      // Sort by priority (high priority first) then by timestamp (oldest first)
      _pendingOperations.sort((a, b) {
        if (a.priority != b.priority) {
          return a.priority ? -1 : 1;
        }
        return a.timestamp.compareTo(b.timestamp);
      });

      debugPrint(
          'OfflineQueueService: Loaded ${_pendingOperations.length} operations from storage');
    } catch (e) {
      debugPrint('OfflineQueueService: Error loading operations: $e');
    }
  }

  /// Queue a Firestore write operation
  Future<void> queueFirestoreWrite(
    String collection,
    Map<String, dynamic> data, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.firestoreWrite,
      collection,
      data,
      priority: priority,
    );
  }

  /// Queue a Firestore update operation
  Future<void> queueFirestoreUpdate(
    String collection,
    String documentId,
    Map<String, dynamic> data, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.firestoreUpdate,
      collection,
      {'documentId': documentId, ...data},
      priority: priority,
    );
  }

  /// Queue a Firestore delete operation
  Future<void> queueFirestoreDelete(
    String collection,
    String documentId, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.firestoreDelete,
      collection,
      {'documentId': documentId},
      priority: priority,
    );
  }

  /// Queue an XP update operation
  Future<void> queueXPUpdate(
    String eventName,
    int xpAmount, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.xpAward,
      'xp_events',
      {
        'eventName': eventName,
        'xpAmount': xpAmount,
      },
      priority: priority,
    );
  }

  /// Queue a quest progress update
  Future<void> queueQuestProgress(
    String questId,
    int progress, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.questProgress,
      'quest_progress',
      {
        'questId': questId,
        'progress': progress,
      },
      priority: priority,
    );
  }

  /// Queue a battle result
  Future<void> queueBattleResult(
    Map<String, dynamic> battleData, {
    bool priority = true,
  }) async {
    await _queueOperation(
      OfflineOperationType.battleResult,
      'battles',
      battleData,
      priority: priority,
    );
  }

  /// Queue a study session
  Future<void> queueStudySession(
    Map<String, dynamic> sessionData, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.studySession,
      'study_sessions',
      sessionData,
      priority: priority,
    );
  }

  /// Queue a custom operation
  Future<void> queueCustomOperation(
    String collection,
    Map<String, dynamic> data, {
    bool priority = false,
  }) async {
    await _queueOperation(
      OfflineOperationType.custom,
      collection,
      data,
      priority: priority,
    );
  }

  /// Internal method to queue an operation
  Future<void> _queueOperation(
    OfflineOperationType type,
    String collection,
    Map<String, dynamic> data, {
    bool priority = false,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      final operation = QueuedOperation(
        id: '${DateTime.now().millisecondsSinceEpoch}_${_pendingOperations.length}',
        type: type,
        collection: collection,
        data: data,
        timestamp: DateTime.now(),
        priority: priority,
      );

      // Add to in-memory queue
      _pendingOperations.add(operation);

      // Persist to storage
      await _queueBox?.put(operation.id, jsonEncode(operation.toJson()));

      _totalQueued++;

      debugPrint(
          'OfflineQueueService: Queued ${type.name} operation - Total pending: ${_pendingOperations.length}');

      // Notify listeners about queue change
      notifyListeners();

      // Emit sync event
      _syncEventController.add(SyncEvent(
        type: SyncEventType.operationQueued,
        message: 'Operation queued: ${type.name}',
        pendingCount: _pendingOperations.length,
      ));

      // Try to sync if online
      if (_isOnline && !_isSyncing) {
        unawaited(syncAll());
      }
    } catch (e) {
      debugPrint('OfflineQueueService: Error queuing operation: $e');
    }
  }

  /// Sync all pending operations
  Future<SyncResult> syncAll() async {
    if (!_isInitialized) await initialize();

    if (_isSyncing) {
      debugPrint('OfflineQueueService: Sync already in progress');
      return SyncResult(
          success: false, synced: 0, failed: 0, message: 'Sync in progress');
    }

    if (!_isOnline) {
      debugPrint('OfflineQueueService: Cannot sync - Offline');
      return SyncResult(
          success: false, synced: 0, failed: 0, message: 'Device is offline');
    }

    if (_pendingOperations.isEmpty) {
      debugPrint('OfflineQueueService: No operations to sync');
      return SyncResult(
          success: true,
          synced: 0,
          failed: 0,
          message: 'No operations to sync');
    }

    _isSyncing = true;
    int synced = 0;
    int failed = 0;

    try {
      _syncEventController.add(SyncEvent(
        type: SyncEventType.syncStarted,
        message: 'Syncing ${_pendingOperations.length} operations',
        pendingCount: _pendingOperations.length,
      ));

      // Process operations in batches
      while (_pendingOperations.isNotEmpty && _isOnline) {
        final batch = _pendingOperations.take(_syncBatchSize).toList();

        for (final operation in batch) {
          try {
            final success = await _executeOperation(operation);

            if (success) {
              // Remove from queue and storage
              _pendingOperations.remove(operation);
              await _queueBox?.delete(operation.id);
              synced++;
              _successfullySynced++;

              debugPrint(
                  'OfflineQueueService: Synced ${operation.type.name} operation');
            } else {
              // Retry logic
              if (operation.retryCount < _maxRetries) {
                final updatedOperation = operation.copyWith(
                  retryCount: operation.retryCount + 1,
                );

                final index = _pendingOperations.indexOf(operation);
                if (index != -1) {
                  _pendingOperations[index] = updatedOperation;
                  await _queueBox?.put(updatedOperation.id,
                      jsonEncode(updatedOperation.toJson()));
                }

                debugPrint(
                    'OfflineQueueService: Retry ${operation.retryCount + 1}/$_maxRetries for ${operation.type.name}');
              } else {
                // Max retries reached - remove from queue
                _pendingOperations.remove(operation);
                await _queueBox?.delete(operation.id);
                failed++;
                _failedOperations++;

                debugPrint(
                    'OfflineQueueService: Failed ${operation.type.name} after $_maxRetries retries');
              }
            }
          } catch (e) {
            debugPrint('OfflineQueueService: Error processing operation: $e');
            failed++;
          }
        }

        // Small delay between batches
        if (_pendingOperations.isNotEmpty) {
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }

      final result = SyncResult(
        success: failed == 0,
        synced: synced,
        failed: failed,
        message: 'Synced: $synced, Failed: $failed',
      );

      _syncEventController.add(SyncEvent(
        type: SyncEventType.syncCompleted,
        message: result.message,
        pendingCount: _pendingOperations.length,
        syncedCount: synced,
        failedCount: failed,
      ));

      notifyListeners();

      debugPrint('OfflineQueueService: Sync completed - ${result.message}');
      return result;
    } catch (e) {
      debugPrint('OfflineQueueService: Sync error: $e');
      return SyncResult(
          success: false,
          synced: synced,
          failed: failed,
          message: 'Sync error: $e');
    } finally {
      _isSyncing = false;
    }
  }

  /// Execute a queued operation (mock implementation)
  /// In production, this would call actual Firestore/API services
  Future<bool> _executeOperation(QueuedOperation operation) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 100));

    // Mock success (95% success rate for simulation)
    // In production, this would call real services
    return DateTime.now().millisecond % 100 < 95;
  }

  /// Get pending operation count
  int get pendingCount => _pendingOperations.length;

  /// Get total operations queued in session
  int get totalQueued => _totalQueued;

  /// Get successfully synced count
  int get successfullySynced => _successfullySynced;

  /// Get failed operations count
  int get failedOperations => _failedOperations;

  /// Check if currently syncing
  bool get isSyncing => _isSyncing;

  /// Check if online
  bool get isOnline => _isOnline;

  /// Get list of pending operations
  List<QueuedOperation> get pendingOperations =>
      List.unmodifiable(_pendingOperations);

  /// Clear all queued operations (use with caution)
  Future<void> clearQueue() async {
    _pendingOperations.clear();
    await _queueBox?.clear();
    notifyListeners();
    debugPrint('OfflineQueueService: Queue cleared');
  }

  /// Dispose and cleanup
  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _syncEventController.close();
    super.dispose();
  }
}

/// Sync event for UI notifications
class SyncEvent {
  final SyncEventType type;
  final String message;
  final int pendingCount;
  final int syncedCount;
  final int failedCount;

  SyncEvent({
    required this.type,
    required this.message,
    this.pendingCount = 0,
    this.syncedCount = 0,
    this.failedCount = 0,
  });
}

enum SyncEventType {
  operationQueued,
  syncStarted,
  syncCompleted,
  syncFailed,
}

/// Result of a sync operation
class SyncResult {
  final bool success;
  final int synced;
  final int failed;
  final String message;

  SyncResult({
    required this.success,
    required this.synced,
    required this.failed,
    required this.message,
  });
}

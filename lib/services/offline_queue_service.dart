import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  // Research operations
  citationCreate,
  citationUpdate,
  citationDelete,
  sourceCreate,
  sourceUpdate,
  sourceDelete,
  bibliographyCreate,
  bibliographyUpdate,
  bibliographyDelete,
  researchSettingsUpdate,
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
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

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
    _isOnline = result.isNotEmpty && !result.contains(ConnectivityResult.none);

    if (_isOnline && _pendingOperations.isNotEmpty) {
      debugPrint('OfflineQueueService: Online - Starting auto-sync');
      unawaited(syncAll());
    }
  }

  /// Monitor connectivity changes
  void _startConnectivityMonitoring() {
    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen((results) {
      final result =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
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

  /// Execute a queued operation with real Firestore operations
  Future<bool> _executeOperation(QueuedOperation operation) async {
    try {
      // Import required at top of file
      final firestore = FirebaseFirestore.instance;

      switch (operation.type) {
        case OfflineOperationType.firestoreWrite:
          // Add new document
          await firestore.collection(operation.collection).add(operation.data);
          break;

        case OfflineOperationType.firestoreUpdate:
          // Update existing document
          final docId = operation.data['documentId'] as String?;
          if (docId == null) throw Exception('Document ID required for update');

          final updateData = Map<String, dynamic>.from(operation.data);
          updateData.remove('documentId');

          await firestore
              .collection(operation.collection)
              .doc(docId)
              .update(updateData);
          break;

        case OfflineOperationType.firestoreDelete:
          // Delete document
          final docId = operation.data['documentId'] as String?;
          if (docId == null) throw Exception('Document ID required for delete');

          await firestore.collection(operation.collection).doc(docId).delete();
          break;

        case OfflineOperationType.xpAward:
          // Award XP to user
          final userId = operation.data['userId'] as String?;
          final xpAmount = operation.data['amount'] as int? ?? 0;

          if (userId == null) throw Exception('User ID required for XP award');

          await firestore.collection('users').doc(userId).update({
            'totalXP': FieldValue.increment(xpAmount),
            'lastXPUpdate': FieldValue.serverTimestamp(),
          });
          break;

        case OfflineOperationType.questProgress:
          // Update quest progress
          final userId = operation.data['userId'] as String?;
          final questId = operation.data['questId'] as String?;
          final progress = operation.data['progress'] as int? ?? 0;

          if (userId == null || questId == null) {
            throw Exception('User ID and Quest ID required');
          }

          await firestore
              .collection('user_quests')
              .doc('${userId}_$questId')
              .set({
            'userId': userId,
            'questId': questId,
            'progress': progress,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          break;

        case OfflineOperationType.battleResult:
          // Save battle result
          await firestore.collection('battle_results').add({
            ...operation.data,
            'syncedAt': FieldValue.serverTimestamp(),
          });

          // Update user battle stats
          final winnerId = operation.data['winnerId'] as String?;
          if (winnerId != null) {
            await firestore.collection('users').doc(winnerId).update({
              'battleWins': FieldValue.increment(1),
              'totalBattles': FieldValue.increment(1),
            });
          }
          break;

        case OfflineOperationType.studySession:
          // Save study session
          await firestore.collection('study_sessions').add({
            ...operation.data,
            'syncedAt': FieldValue.serverTimestamp(),
          });

          // Update user study stats
          final userId = operation.data['userId'] as String?;
          final cardsStudied = operation.data['cardsStudied'] as int? ?? 0;

          if (userId != null) {
            await firestore.collection('users').doc(userId).update({
              'totalCardsStudied': FieldValue.increment(cardsStudied),
              'lastStudySession': FieldValue.serverTimestamp(),
            });
          }
          break;

        case OfflineOperationType.achievementUnlock:
          // Unlock achievement
          final userId = operation.data['userId'] as String?;
          final achievementId = operation.data['achievementId'] as String?;

          if (userId == null || achievementId == null) {
            throw Exception('User ID and Achievement ID required');
          }

          await firestore
              .collection('user_achievements')
              .doc('${userId}_$achievementId')
              .set({
            'userId': userId,
            'achievementId': achievementId,
            'unlockedAt': FieldValue.serverTimestamp(),
          });
          break;

        case OfflineOperationType.leaderboardUpdate:
          // Update leaderboard entry
          final userId = operation.data['userId'] as String?;
          final category = operation.data['category'] as String?;
          final value = operation.data['value'] as int? ?? 0;

          if (userId == null || category == null) {
            throw Exception('User ID and category required');
          }

          await firestore
              .collection('leaderboard_entries')
              .doc('${userId}_$category')
              .set({
            'userId': userId,
            'category': category,
            'value': value,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          break;

        // Research Operations - Citations
        case OfflineOperationType.citationCreate:
          final userId = operation.data['userId'] as String?;
          if (userId == null) throw Exception('User ID required for citation');

          final citationData = Map<String, dynamic>.from(operation.data);
          citationData.remove('userId');
          citationData['createdAt'] = FieldValue.serverTimestamp();
          citationData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_citations')
              .doc(userId)
              .collection('citations')
              .add(citationData);
          break;

        case OfflineOperationType.citationUpdate:
          final userId = operation.data['userId'] as String?;
          final citationId = operation.data['citationId'] as String?;
          if (userId == null || citationId == null) {
            throw Exception('User ID and Citation ID required');
          }

          final updateData = Map<String, dynamic>.from(operation.data);
          updateData.remove('userId');
          updateData.remove('citationId');
          updateData['updatedAt'] = FieldValue.serverTimestamp();
          updateData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_citations')
              .doc(userId)
              .collection('citations')
              .doc(citationId)
              .update(updateData);
          break;

        case OfflineOperationType.citationDelete:
          final userId = operation.data['userId'] as String?;
          final citationId = operation.data['citationId'] as String?;
          if (userId == null || citationId == null) {
            throw Exception('User ID and Citation ID required');
          }

          await firestore
              .collection('user_citations')
              .doc(userId)
              .collection('citations')
              .doc(citationId)
              .delete();
          break;

        // Research Operations - Sources
        case OfflineOperationType.sourceCreate:
          final userId = operation.data['userId'] as String?;
          if (userId == null) throw Exception('User ID required for source');

          final sourceData = Map<String, dynamic>.from(operation.data);
          sourceData.remove('userId');
          sourceData['createdAt'] = FieldValue.serverTimestamp();
          sourceData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_research_sources')
              .doc(userId)
              .collection('sources')
              .add(sourceData);
          break;

        case OfflineOperationType.sourceUpdate:
          final userId = operation.data['userId'] as String?;
          final sourceId = operation.data['sourceId'] as String?;
          if (userId == null || sourceId == null) {
            throw Exception('User ID and Source ID required');
          }

          final updateData = Map<String, dynamic>.from(operation.data);
          updateData.remove('userId');
          updateData.remove('sourceId');
          updateData['updatedAt'] = FieldValue.serverTimestamp();
          updateData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_research_sources')
              .doc(userId)
              .collection('sources')
              .doc(sourceId)
              .update(updateData);
          break;

        case OfflineOperationType.sourceDelete:
          final userId = operation.data['userId'] as String?;
          final sourceId = operation.data['sourceId'] as String?;
          if (userId == null || sourceId == null) {
            throw Exception('User ID and Source ID required');
          }

          await firestore
              .collection('user_research_sources')
              .doc(userId)
              .collection('sources')
              .doc(sourceId)
              .delete();
          break;

        // Research Operations - Bibliography
        case OfflineOperationType.bibliographyCreate:
          final userId = operation.data['userId'] as String?;
          if (userId == null) {
            throw Exception('User ID required for bibliography');
          }

          final bibData = Map<String, dynamic>.from(operation.data);
          bibData.remove('userId');
          bibData['createdAt'] = FieldValue.serverTimestamp();
          bibData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_bibliography')
              .doc(userId)
              .collection('entries')
              .add(bibData);
          break;

        case OfflineOperationType.bibliographyUpdate:
          final userId = operation.data['userId'] as String?;
          final entryId = operation.data['entryId'] as String?;
          if (userId == null || entryId == null) {
            throw Exception('User ID and Entry ID required');
          }

          final updateData = Map<String, dynamic>.from(operation.data);
          updateData.remove('userId');
          updateData.remove('entryId');
          updateData['updatedAt'] = FieldValue.serverTimestamp();
          updateData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_bibliography')
              .doc(userId)
              .collection('entries')
              .doc(entryId)
              .update(updateData);
          break;

        case OfflineOperationType.bibliographyDelete:
          final userId = operation.data['userId'] as String?;
          final entryId = operation.data['entryId'] as String?;
          if (userId == null || entryId == null) {
            throw Exception('User ID and Entry ID required');
          }

          await firestore
              .collection('user_bibliography')
              .doc(userId)
              .collection('entries')
              .doc(entryId)
              .delete();
          break;

        // Research Operations - Settings
        case OfflineOperationType.researchSettingsUpdate:
          final userId = operation.data['userId'] as String?;
          if (userId == null) throw Exception('User ID required for settings');

          final settingsData = Map<String, dynamic>.from(operation.data);
          settingsData.remove('userId');
          settingsData['updatedAt'] = FieldValue.serverTimestamp();
          settingsData['syncedAt'] = FieldValue.serverTimestamp();

          await firestore
              .collection('user_research_settings')
              .doc(userId)
              .set(settingsData, SetOptions(merge: true));
          break;

        case OfflineOperationType.custom:
          // Custom operation - execute based on data
          final customType = operation.data['customType'] as String?;
          if (customType == null) {
            throw Exception('Custom type required for custom operations');
          }

          // Add custom operation handling here as needed
          debugPrint('Executing custom operation: $customType');
          break;
      }

      debugPrint('Successfully executed operation: ${operation.id}');
      return true;
    } catch (e) {
      debugPrint('Error executing operation ${operation.id}: $e');
      return false;
    }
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

import 'dart:async';
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/result/result.dart';
import '../utils/error_handler.dart';
import '../utils/logger.dart';

/// Comprehensive offline service with real storage and sync
class OfflineService {
  static const String _boxName = 'flaire_offline';
  static const String _syncQueueBoxName = 'sync_queue';
  static const String _userDataBoxName = 'user_data';
  static const String _studyDataBoxName = 'study_data';
  static const String _examDataBoxName = 'exam_data';

  late Box _mainBox;
  late Box _syncQueueBox;
  late Box _userDataBox;
  late Box _studyDataBox;
  late Box _examDataBox;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _syncTimer;
  bool _isOnline = false;
  bool _isInitialized = false;
  bool _offlineModeEnabled = false;
  bool _autoSyncEnabled = true;

  // Sync queue management
  final List<SyncOperation> _syncQueue = [];
  bool _isSyncing = false;

  /// Initialize the offline service
  Future<Result<void>> initialize() async {
    try {
      if (_isInitialized) {
        return Result.success(null);
      }

      // Initialize Hive boxes
      await _initializeHiveBoxes();

      // Set up connectivity monitoring
      await _setupConnectivityMonitoring();

      // Start sync timer
      _startSyncTimer();

      // Load existing sync queue
      await _loadSyncQueue();

      _isInitialized = true;
      Logger.info('Offline service initialized successfully');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Initialize offline service');
      return Result.error('Failed to initialize offline service: $e');
    }
  }

  /// Initialize Hive boxes
  Future<void> _initializeHiveBoxes() async {
    _mainBox = await Hive.openBox(_boxName);
    _syncQueueBox = await Hive.openBox(_syncQueueBoxName);
    _userDataBox = await Hive.openBox(_userDataBoxName);
    _studyDataBox = await Hive.openBox(_studyDataBoxName);
    _examDataBox = await Hive.openBox(_examDataBoxName);
  }

  /// Set up connectivity monitoring
  Future<void> _setupConnectivityMonitoring() async {
    // Check initial connectivity
    final connectivityResult = await _connectivity.checkConnectivity();
    _isOnline = connectivityResult.isNotEmpty &&
        !connectivityResult.contains(ConnectivityResult.none);

    // Listen for connectivity changes
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (results) => _onConnectivityChanged(
        results.isNotEmpty ? results.first : ConnectivityResult.none,
      ),
    );
  }

  /// Handle connectivity changes
  void _onConnectivityChanged(ConnectivityResult result) {
    final wasOnline = _isOnline;
    _isOnline = result != ConnectivityResult.none;

    if (!wasOnline && _isOnline) {
      // Just came online, trigger sync
      Logger.info('Device came online, starting sync');
      _triggerSync();
    } else if (wasOnline && !_isOnline) {
      // Just went offline
      Logger.info('Device went offline');
    }
  }

  /// Start sync timer
  void _startSyncTimer() {
    _syncTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      if (_isOnline && !_isSyncing) {
        _triggerSync();
      }
    });
  }

  /// Trigger sync process
  Future<void> _triggerSync() async {
    if (_isSyncing || !_isOnline) return;

    _isSyncing = true;
    try {
      await _processSyncQueue();
    } finally {
      _isSyncing = false;
    }
  }

  /// Load sync queue from storage
  Future<void> _loadSyncQueue() async {
    try {
      final queueData =
          _syncQueueBox.get('queue', defaultValue: <String>[]) as List<dynamic>;
      _syncQueue.clear();

      for (final item in queueData) {
        final operation = SyncOperation.fromJson(jsonDecode(item as String));
        _syncQueue.add(operation);
      }

      Logger.info('Loaded ${_syncQueue.length} items from sync queue');
    } catch (e) {
      Logger.error('Error loading sync queue: $e');
    }
  }

  /// Save sync queue to storage
  Future<void> _saveSyncQueue() async {
    try {
      final queueData =
          _syncQueue.map((op) => jsonEncode(op.toJson())).toList();
      await _syncQueueBox.put('queue', queueData);
    } catch (e) {
      Logger.error('Error saving sync queue: $e');
    }
  }

  /// Add operation to sync queue
  Future<void> _addToSyncQueue(SyncOperation operation) async {
    _syncQueue.add(operation);
    await _saveSyncQueue();

    // Trigger sync if online
    if (_isOnline) {
      _triggerSync();
    }
  }

  /// Process sync queue
  Future<void> _processSyncQueue() async {
    if (_syncQueue.isEmpty) return;

    Logger.info('Processing ${_syncQueue.length} sync operations');

    final operationsToRemove = <SyncOperation>[];

    for (final operation in _syncQueue) {
      try {
        final success = await _executeSyncOperation(operation);
        if (success) {
          operationsToRemove.add(operation);
        }
      } catch (e) {
        Logger.error('Error executing sync operation: $e');
        // Keep operation in queue for retry
      }
    }

    // Remove successful operations
    for (final operation in operationsToRemove) {
      _syncQueue.remove(operation);
    }

    await _saveSyncQueue();
    Logger.info(
        'Sync completed. ${operationsToRemove.length} operations successful, ${_syncQueue.length} remaining');
  }

  /// Execute individual sync operation
  Future<bool> _executeSyncOperation(SyncOperation operation) async {
    try {
      if (operation.type == SyncOperationType.create) {
        return await _executeCreateOperation(operation);
      } else if (operation.type == SyncOperationType.update) {
        return await _executeUpdateOperation(operation);
      } else if (operation.type == SyncOperationType.delete) {
        return await _executeDeleteOperation(operation);
      }
      return false;
    } catch (e) {
      Logger.error('Error executing ${operation.type} operation: $e');
      return false;
    }
  }

  /// Execute create operation
  Future<bool> _executeCreateOperation(SyncOperation operation) async {
    try {
      await _firestore
          .collection(operation.collection)
          .doc(operation.documentId)
          .set(operation.data);
      return true;
    } catch (e) {
      Logger.error('Error executing create operation: $e');
      return false;
    }
  }

  /// Execute update operation
  Future<bool> _executeUpdateOperation(SyncOperation operation) async {
    try {
      await _firestore
          .collection(operation.collection)
          .doc(operation.documentId)
          .update(operation.data);
      return true;
    } catch (e) {
      Logger.error('Error executing update operation: $e');
      return false;
    }
  }

  /// Execute delete operation
  Future<bool> _executeDeleteOperation(SyncOperation operation) async {
    try {
      await _firestore
          .collection(operation.collection)
          .doc(operation.documentId)
          .delete();
      return true;
    } catch (e) {
      Logger.error('Error executing delete operation: $e');
      return false;
    }
  }

  // ============================================================================
  // PUBLIC API METHODS
  // ============================================================================

  /// Save data offline
  Future<Result<void>> saveOffline({
    required String collection,
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    try {
      // Save to local storage
      final box = _getBoxForCollection(collection);
      await box.put(documentId, data);

      // Add to sync queue if online, otherwise it will sync later
      final operation = SyncOperation.create(
        collection: collection,
        documentId: documentId,
        data: data,
      );

      if (_isOnline) {
        // Try to sync immediately
        final success = await _executeSyncOperation(operation);
        if (!success) {
          await _addToSyncQueue(operation);
        }
      } else {
        await _addToSyncQueue(operation);
      }

      Logger.info('Data saved offline: $collection/$documentId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Save offline data');
      return Result.error('Failed to save offline data: $e');
    }
  }

  /// Get data from offline storage
  Future<Result<Map<String, dynamic>?>> getOffline({
    required String collection,
    required String documentId,
  }) async {
    try {
      final box = _getBoxForCollection(collection);
      final data = box.get(documentId) as Map<String, dynamic>?;
      return Result.success(data);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get offline data');
      return Result.error('Failed to get offline data: $e');
    }
  }

  /// Get all data from collection
  Future<Result<List<Map<String, dynamic>>>> getAllOffline({
    required String collection,
  }) async {
    try {
      final box = _getBoxForCollection(collection);
      final allData = <Map<String, dynamic>>[];

      for (final key in box.keys) {
        final data = box.get(key) as Map<String, dynamic>?;
        if (data != null) {
          allData.add(data);
        }
      }

      return Result.success(allData);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get all offline data');
      return Result.error('Failed to get all offline data: $e');
    }
  }

  /// Delete data from offline storage
  Future<Result<void>> deleteOffline({
    required String collection,
    required String documentId,
  }) async {
    try {
      // Remove from local storage
      final box = _getBoxForCollection(collection);
      await box.delete(documentId);

      // Add delete operation to sync queue
      final operation = SyncOperation.delete(
        collection: collection,
        documentId: documentId,
      );

      if (_isOnline) {
        final success = await _executeSyncOperation(operation);
        if (!success) {
          await _addToSyncQueue(operation);
        }
      } else {
        await _addToSyncQueue(operation);
      }

      Logger.info('Data deleted offline: $collection/$documentId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Delete offline data');
      return Result.error('Failed to delete offline data: $e');
    }
  }

  /// Clear all offline data
  Future<Result<void>> clearAllOffline() async {
    try {
      await _userDataBox.clear();
      await _studyDataBox.clear();
      await _examDataBox.clear();
      await _syncQueueBox.clear();

      _syncQueue.clear();

      Logger.info('All offline data cleared');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Clear all offline data');
      return Result.error('Failed to clear offline data: $e');
    }
  }

  /// Get sync status
  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  int get pendingSyncCount => _syncQueue.length;
  bool get isOfflineModeEnabled => !_isOnline;
  List<SyncOperation> get pendingSync => List.unmodifiable(_syncQueue);
  bool get offlineModePreference => _offlineModeEnabled;
  bool get autoSyncPreference => _autoSyncEnabled;

  /// Force sync
  Future<Result<void>> forceSync() async {
    try {
      if (!_isOnline) {
        return Result.error('Cannot sync while offline');
      }

      await _triggerSync();
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Force sync');
      return Result.error('Failed to force sync: $e');
    }
  }

  /// Expose a lightweight summary of offline content and sync status
  Map<String, dynamic> getOfflineContentSummary() {
    try {
      final totalItems =
          _userDataBox.length + _studyDataBox.length + _examDataBox.length;
      return {
        'totalItems': totalItems,
        'pendingSync': pendingSyncCount,
        // Placeholders for future detailed listings
        'subjects': <String>[],
        'flashcards': <String>[],
        'documents': <String>[],
      };
    } catch (e) {
      Logger.warning('Error building offline content summary: $e');
      return {
        'totalItems': 0,
        'pendingSync': pendingSyncCount,
        'subjects': <String>[],
        'flashcards': <String>[],
        'documents': <String>[],
      };
    }
  }

  /// Toggle offline mode flag (does not alter connectivity, only preference)
  Future<void> setOfflineModeEnabled(bool enabled) async {
    _offlineModeEnabled = enabled;
    try {
      await _mainBox.put('offline_mode_enabled', enabled);
    } catch (e) {
      Logger.warning('Failed to persist offline_mode_enabled: $e');
    }
  }

  /// Toggle auto-sync preference
  Future<void> setAutoSyncEnabled(bool enabled) async {
    _autoSyncEnabled = enabled;
    try {
      await _mainBox.put('auto_sync_enabled', enabled);
    } catch (e) {
      Logger.warning('Failed to persist auto_sync_enabled: $e');
    }
  }

  /// Approximate offline storage size in bytes by summing serialized records
  Future<int> getOfflineStorageSize() async {
    int total = 0;
    try {
      total += _estimateBoxSize(_userDataBox);
      total += _estimateBoxSize(_studyDataBox);
      total += _estimateBoxSize(_examDataBox);
      total += _estimateBoxSize(_syncQueueBox);
      total += _estimateBoxSize(_mainBox);
    } catch (e) {
      Logger.warning('Failed to estimate offline storage size: $e');
    }
    return total;
  }

  int _estimateBoxSize(Box box) {
    int size = 0;
    for (final key in box.keys) {
      final value = box.get(key);
      try {
        size += utf8.encode(jsonEncode(value)).length;
      } catch (_) {
        // Fallback to string length
        size += value.toString().length;
      }
    }
    return size;
  }

  /// Download content for offline access (flashcards, documents, etc.)
  Future<Map<String, dynamic>> downloadContentForOffline({
    required String userId,
    required List<String> subjectIds,
  }) async {
    try {
      Logger.info(
          'Starting offline download for user=$userId subjects=${subjectIds.length}');

      int totalFlashcards = 0;
      int totalDocuments = 0;
      int totalNotes = 0;

      for (final subjectId in subjectIds) {
        // Download flashcards for this subject
        final flashcardsResult = await _downloadFlashcards(userId, subjectId);
        totalFlashcards += flashcardsResult;

        // Download study materials/documents
        final documentsResult = await _downloadDocuments(userId, subjectId);
        totalDocuments += documentsResult;

        // Download notes
        final notesResult = await _downloadNotes(userId, subjectId);
        totalNotes += notesResult;
      }

      Logger.info(
          'Offline download complete: $totalFlashcards flashcards, $totalDocuments documents, $totalNotes notes');

      return {
        'success': true,
        'totalFlashcards': totalFlashcards,
        'totalDocuments': totalDocuments,
        'totalNotes': totalNotes,
        'totalSubjects': subjectIds.length,
      };
    } catch (e) {
      Logger.error('Offline download failed: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Download flashcards for a subject
  Future<int> _downloadFlashcards(String userId, String subjectId) async {
    try {
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: subjectId)
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        await _studyDataBox.put(
          'flashcard_${doc.id}',
          {
            'id': doc.id,
            ...data,
            'downloadedAt': DateTime.now().toIso8601String(),
          },
        );
        count++;
      }

      return count;
    } catch (e) {
      Logger.error('Failed to download flashcards: $e');
      return 0;
    }
  }

  /// Download documents for a subject
  Future<int> _downloadDocuments(String userId, String subjectId) async {
    try {
      final snapshot = await _firestore
          .collection('documents')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: subjectId)
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        await _studyDataBox.put(
          'document_${doc.id}',
          {
            'id': doc.id,
            ...data,
            'downloadedAt': DateTime.now().toIso8601String(),
          },
        );
        count++;
      }

      return count;
    } catch (e) {
      Logger.error('Failed to download documents: $e');
      return 0;
    }
  }

  /// Download notes for a subject
  Future<int> _downloadNotes(String userId, String subjectId) async {
    try {
      final snapshot = await _firestore
          .collection('notes')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: subjectId)
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        await _studyDataBox.put(
          'note_${doc.id}',
          {
            'id': doc.id,
            ...data,
            'downloadedAt': DateTime.now().toIso8601String(),
          },
        );
        count++;
      }

      return count;
    } catch (e) {
      Logger.error('Failed to download notes: $e');
      return 0;
    }
  }

  /// Clear all locally cached offline data (wrapper for clearAllOffline)
  Future<void> clearOfflineData() async {
    final result = await clearAllOffline();
    if (result.isError) {
      throw Exception(result.errorMessage ?? 'Failed to clear offline data');
    }
  }

  /// Perform a sync and return a simple report map for UI consumption
  Future<Map<String, dynamic>> syncOfflineData() async {
    try {
      final before = pendingSyncCount;
      final result = await forceSync();
      final success = result.isSuccess;
      final after = pendingSyncCount;
      final synced = before - after;
      return {
        'success': success,
        'syncedItems': synced < 0 ? 0 : synced,
        'failedItems': success ? 0 : before,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Sync all data
  Future<Result<void>> syncAllData() async {
    return forceSync();
  }

  /// Get appropriate box for collection
  Box _getBoxForCollection(String collection) {
    switch (collection) {
      case 'users':
      case 'student_profiles':
        return _userDataBox;
      case 'study_sessions':
      case 'flashcards':
      case 'courses':
        return _studyDataBox;
      case 'exams':
      case 'exam_results':
        return _examDataBox;
      default:
        return _mainBox;
    }
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _syncTimer?.cancel();
  }
}

/// Sync operation model
class SyncOperation {
  SyncOperation({
    required this.id,
    required this.type,
    required this.collection,
    required this.documentId,
    required this.data,
    required this.timestamp,
  });

  factory SyncOperation.create({
    required String collection,
    required String documentId,
    required Map<String, dynamic> data,
  }) {
    return SyncOperation(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: SyncOperationType.create,
      collection: collection,
      documentId: documentId,
      data: data,
      timestamp: DateTime.now(),
    );
  }

  factory SyncOperation.update({
    required String collection,
    required String documentId,
    required Map<String, dynamic> data,
  }) {
    return SyncOperation(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: SyncOperationType.update,
      collection: collection,
      documentId: documentId,
      data: data,
      timestamp: DateTime.now(),
    );
  }

  factory SyncOperation.delete({
    required String collection,
    required String documentId,
  }) {
    return SyncOperation(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: SyncOperationType.delete,
      collection: collection,
      documentId: documentId,
      data: {},
      timestamp: DateTime.now(),
    );
  }

  factory SyncOperation.fromJson(Map<String, dynamic> json) {
    return SyncOperation(
      id: json['id'] as String,
      type: SyncOperationType.values.firstWhere(
        (e) => e.toString() == json['type'],
      ),
      collection: json['collection'] as String,
      documentId: json['documentId'] as String,
      data: json['data'] as Map<String, dynamic>,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
  final String id;
  final SyncOperationType type;
  final String collection;
  final String documentId;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString(),
      'collection': collection,
      'documentId': documentId,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

/// Sync operation types
enum SyncOperationType {
  create,
  update,
  delete,
}

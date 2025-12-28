/// Offline Flashcard Cache Service
///
/// Manages local caching of flashcard queue data for offline study.
/// Uses Hive for efficient local storage and synchronization.
///
/// Features:
/// - Cache flashcard queue locally
/// - Track offline changes (completions, ratings)
/// - Sync changes when back online
/// - Conflict resolution for concurrent updates
/// - Battery-efficient background sync
library;

import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/flashcard.dart';
import '../services/flashcard_queue_service.dart';
import '../utils/logger.dart';
import 'dart:async';

/// Offline change types for tracking modifications
enum OfflineChangeType {
  reviewCompleted, // Flashcard was reviewed
  ratingUpdated, // Rating was changed
  cardCreated, // New flashcard created offline
  cardDeleted, // Flashcard deleted offline
}

/// Offline change record for sync queue
class OfflineChange {
  final String id;
  final String flashcardId;
  final String userId;
  final OfflineChangeType type;
  final DateTime timestamp;
  final Map<String, dynamic> data;
  bool synced;

  OfflineChange({
    required this.id,
    required this.flashcardId,
    required this.userId,
    required this.type,
    required this.timestamp,
    required this.data,
    this.synced = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'flashcardId': flashcardId,
      'userId': userId,
      'type': type.name,
      'timestamp': timestamp.toIso8601String(),
      'data': data,
      'synced': synced,
    };
  }

  factory OfflineChange.fromMap(Map<String, dynamic> map) {
    return OfflineChange(
      id: map['id'] as String,
      flashcardId: map['flashcardId'] as String,
      userId: map['userId'] as String,
      type: OfflineChangeType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => OfflineChangeType.reviewCompleted,
      ),
      timestamp: DateTime.parse(map['timestamp'] as String),
      data: Map<String, dynamic>.from(map['data'] as Map),
      synced: map['synced'] as bool? ?? false,
    );
  }
}

/// Sync status for UI indicators
enum SyncStatus {
  online, // Connected and synced
  offline, // Offline mode active
  syncing, // Currently syncing changes
  error, // Sync error occurred
}

/// Offline Flashcard Cache Service
class OfflineFlashcardCacheService {
  static final OfflineFlashcardCacheService _instance =
      OfflineFlashcardCacheService._internal();

  factory OfflineFlashcardCacheService() => _instance;

  OfflineFlashcardCacheService._internal();

  // Hive boxes
  static const String _queueBoxName = 'flashcard_queue_cache';
  static const String _changesBoxName = 'offline_changes';
  static const String _metadataBoxName = 'sync_metadata';

  Box<Map<dynamic, dynamic>>? _queueBox;
  Box<Map<dynamic, dynamic>>? _changesBox;
  Box<Map<dynamic, dynamic>>? _metadataBox;

  // Services
  final Connectivity _connectivity = Connectivity();

  // State
  SyncStatus _syncStatus = SyncStatus.offline;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isInitialized = false;
  bool _isSyncing = false;
  DateTime? _lastSyncTime;

  // Stream controllers for status updates
  final _syncStatusController = StreamController<SyncStatus>.broadcast();
  final _offlineChangesController = StreamController<int>.broadcast();

  // Getters
  SyncStatus get syncStatus => _syncStatus;
  DateTime? get lastSyncTime => _lastSyncTime;
  Stream<SyncStatus> get syncStatusStream => _syncStatusController.stream;
  Stream<int> get offlineChangesStream => _offlineChangesController.stream;
  bool get isInitialized => _isInitialized;

  /// Initialize the offline cache service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      Logger.info('Initializing offline flashcard cache service');

      // Initialize Hive boxes
      _queueBox = await Hive.openBox<Map<dynamic, dynamic>>(_queueBoxName);
      _changesBox = await Hive.openBox<Map<dynamic, dynamic>>(_changesBoxName);
      _metadataBox =
          await Hive.openBox<Map<dynamic, dynamic>>(_metadataBoxName);

      // Load last sync time
      final metadata = _metadataBox?.get('sync_info');
      if (metadata != null) {
        final lastSync = metadata['lastSyncTime'] as String?;
        if (lastSync != null) {
          _lastSyncTime = DateTime.parse(lastSync);
        }
      }

      // Start connectivity monitoring
      _startConnectivityMonitoring();

      // Check initial connectivity status
      await _updateConnectivityStatus();

      _isInitialized = true;
      Logger.info('Offline flashcard cache service initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize offline cache service', null, e);
      rethrow;
    }
  }

  /// Start monitoring connectivity changes
  void _startConnectivityMonitoring() {
    _connectivitySubscription = _connectivity.onConnectivityChanged
        .listen((List<ConnectivityResult> results) async {
      await _updateConnectivityStatus();
    });
  }

  /// Update connectivity status and trigger sync if online
  Future<void> _updateConnectivityStatus() async {
    try {
      final result = await _connectivity.checkConnectivity();
      final isConnected =
          result.isNotEmpty && !result.contains(ConnectivityResult.none);

      final previousStatus = _syncStatus;

      if (isConnected) {
        _syncStatus = SyncStatus.online;
        _syncStatusController.add(_syncStatus);

        // If transitioning from offline to online, trigger sync
        if (previousStatus == SyncStatus.offline) {
          Logger.info('Connection restored - triggering sync');
          await syncOfflineChanges();
        }
      } else {
        _syncStatus = SyncStatus.offline;
        _syncStatusController.add(_syncStatus);
      }

      Logger.info('Connectivity status updated: $_syncStatus');
    } catch (e) {
      Logger.error('Failed to update connectivity status', null, e);
    }
  }

  /// Cache flashcard queue locally
  Future<void> cacheQueue({
    required String userId,
    required List<FlashcardQueueItem> queueItems,
    required Map<String, Flashcard> flashcardData,
  }) async {
    if (!_isInitialized) {
      throw Exception('Service not initialized');
    }

    try {
      Logger.info('Caching ${queueItems.length} queue items for user $userId');

      // Store queue items
      final queueMap = <String, dynamic>{
        'userId': userId,
        'cachedAt': DateTime.now().toIso8601String(),
        'items': queueItems.map((item) => item.toMap()).toList(),
      };

      await _queueBox?.put('queue_$userId', queueMap);

      // Store flashcard data (convert to serializable format)
      final flashcardMap = <String, dynamic>{
        'userId': userId,
        'flashcards': flashcardData.map(
          (key, value) => MapEntry(key, _flashcardToMap(value)),
        ),
      };

      await _queueBox?.put('flashcards_$userId', flashcardMap);

      Logger.info('Queue cached successfully');
    } catch (e) {
      Logger.error('Failed to cache queue', null, e);
      rethrow;
    }
  }

  /// Get cached queue for offline use
  Future<List<FlashcardQueueItem>?> getCachedQueue(String userId) async {
    if (!_isInitialized) {
      throw Exception('Service not initialized');
    }

    try {
      final queueData = _queueBox?.get('queue_$userId');
      if (queueData == null) {
        return null;
      }

      final items =
          (queueData['items'] as List?)?.cast<Map<dynamic, dynamic>>();
      if (items == null || items.isEmpty) {
        return null;
      }

      // Convert to FlashcardQueueItem objects
      // Note: We need to create a temporary DocumentSnapshot-like structure
      // This is a simplified version - in production, you'd want proper deserialization
      return items.map((itemMap) {
        final map = Map<String, dynamic>.from(itemMap);
        return FlashcardQueueItem(
          id: map['id'] as String,
          flashcardId: map['flashcardId'] as String,
          userId: map['userId'] as String,
          subjectId: map['subjectId'] as String,
          subjectTitle: map['subjectTitle'] as String,
          position: map['position'] as int,
          lockStatus: FlashcardLockStatus.values.firstWhere(
            (e) => e.name == map['lockStatus'],
            orElse: () => FlashcardLockStatus.locked,
          ),
          unlockedAt: map['unlockedAt'] != null
              ? DateTime.parse(map['unlockedAt'] as String)
              : null,
          answeredAt: map['answeredAt'] != null
              ? DateTime.parse(map['answeredAt'] as String)
              : null,
          wasCorrect: map['wasCorrect'] as bool?,
          attemptCount: map['attemptCount'] as int? ?? 0,
          flashcardData: map['flashcardData'] != null
              ? Map<String, dynamic>.from(map['flashcardData'] as Map)
              : null,
          queuedAt: DateTime.parse(map['queuedAt'] as String),
          lessonId: map['lessonId'] as String?,
          courseId: map['courseId'] as String?,
          lessonDate: map['lessonDate'] != null
              ? DateTime.parse(map['lessonDate'] as String)
              : null,
          topicTitle: map['topicTitle'] as String?,
          priority: map['priority'] as int? ?? 50,
        );
      }).toList();
    } catch (e) {
      Logger.error('Failed to get cached queue', null, e);
      return null;
    }
  }

  /// Get cached flashcard data
  Future<Map<String, Flashcard>?> getCachedFlashcards(String userId) async {
    if (!_isInitialized) {
      throw Exception('Service not initialized');
    }

    try {
      final flashcardData = _queueBox?.get('flashcards_$userId');
      if (flashcardData == null) {
        return null;
      }

      final flashcardsMap =
          flashcardData['flashcards'] as Map<dynamic, dynamic>?;
      if (flashcardsMap == null) {
        return null;
      }

      // Convert to Flashcard objects
      return flashcardsMap.map((key, value) {
        final map = Map<String, dynamic>.from(value as Map);
        return MapEntry(
          key as String,
          Flashcard.fromMap(map),
        );
      });
    } catch (e) {
      Logger.error('Failed to get cached flashcards', null, e);
      return null;
    }
  }

  /// Record an offline change for later sync
  Future<void> recordOfflineChange({
    required String flashcardId,
    required String userId,
    required OfflineChangeType type,
    required Map<String, dynamic> data,
  }) async {
    if (!_isInitialized) {
      throw Exception('Service not initialized');
    }

    try {
      final change = OfflineChange(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        flashcardId: flashcardId,
        userId: userId,
        type: type,
        timestamp: DateTime.now(),
        data: data,
      );

      await _changesBox?.put(change.id, change.toMap());

      // Notify listeners of pending changes
      final pendingCount = await getPendingChangesCount();
      _offlineChangesController.add(pendingCount);

      Logger.info(
          'Recorded offline change: ${type.name} for flashcard $flashcardId');
    } catch (e) {
      Logger.error('Failed to record offline change', null, e);
      rethrow;
    }
  }

  /// Get count of pending offline changes
  Future<int> getPendingChangesCount() async {
    if (!_isInitialized) return 0;

    try {
      final changes = _changesBox?.values ?? [];
      return changes.where((change) {
        final map = Map<String, dynamic>.from(change);
        return !(map['synced'] as bool? ?? false);
      }).length;
    } catch (e) {
      Logger.error('Failed to get pending changes count', null, e);
      return 0;
    }
  }

  /// Sync offline changes to Firestore
  Future<bool> syncOfflineChanges() async {
    if (!_isInitialized) {
      Logger.warning('Cannot sync - service not initialized');
      return false;
    }

    if (_isSyncing) {
      Logger.warning('Sync already in progress');
      return false;
    }

    if (_syncStatus == SyncStatus.offline) {
      Logger.warning('Cannot sync - currently offline');
      return false;
    }

    try {
      _isSyncing = true;
      _syncStatus = SyncStatus.syncing;
      _syncStatusController.add(_syncStatus);

      Logger.info('Starting offline changes sync');

      // Get all unsynced changes
      final changes = _changesBox?.values
              .map((data) =>
                  OfflineChange.fromMap(Map<String, dynamic>.from(data)))
              .where((change) => !change.synced)
              .toList() ??
          [];

      if (changes.isEmpty) {
        Logger.info('No offline changes to sync');
        _syncStatus = SyncStatus.online;
        _syncStatusController.add(_syncStatus);
        _isSyncing = false;
        return true;
      }

      Logger.info('Syncing ${changes.length} offline changes');

      int successCount = 0;
      int failCount = 0;

      // Process each change
      for (final change in changes) {
        try {
          await _syncSingleChange(change);
          successCount++;

          // Mark as synced
          change.synced = true;
          await _changesBox?.put(change.id, change.toMap());
        } catch (e) {
          failCount++;
          Logger.error(
              'Failed to sync change ${change.id} (${change.type.name})',
              null,
              e);
        }
      }

      // Update sync metadata
      final now = DateTime.now();
      _lastSyncTime = now;
      await _metadataBox?.put('sync_info', {
        'lastSyncTime': now.toIso8601String(),
        'successCount': successCount,
        'failCount': failCount,
      });

      Logger.info('Sync completed: $successCount succeeded, $failCount failed');

      _syncStatus = failCount > 0 ? SyncStatus.error : SyncStatus.online;
      _syncStatusController.add(_syncStatus);

      // Notify listeners of updated pending count
      final pendingCount = await getPendingChangesCount();
      _offlineChangesController.add(pendingCount);

      return failCount == 0;
    } catch (e) {
      Logger.error('Failed to sync offline changes', null, e);
      _syncStatus = SyncStatus.error;
      _syncStatusController.add(_syncStatus);
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync a single offline change to Firestore
  Future<void> _syncSingleChange(OfflineChange change) async {
    final firestore = FirebaseFirestore.instance;

    switch (change.type) {
      case OfflineChangeType.reviewCompleted:
        // Update flashcard review data
        final flashcardRef =
            firestore.collection('flashcards').doc(change.flashcardId);

        await flashcardRef.update({
          'lastReviewedAt': Timestamp.fromDate(change.timestamp),
          'reviewCount': FieldValue.increment(1),
          ...change.data,
        });

        // Update queue item if it exists
        if (change.data.containsKey('queueItemId')) {
          final queueItemId = change.data['queueItemId'] as String;
          final queueRef =
              firestore.collection('daily_flashcard_queue').doc(queueItemId);

          await queueRef.update({
            'answeredAt': Timestamp.fromDate(change.timestamp),
            'wasCorrect': change.data['wasCorrect'] as bool? ?? false,
            'lockStatus': FlashcardLockStatus.answered.name,
          });
        }
        break;

      case OfflineChangeType.ratingUpdated:
        // Update spaced repetition data
        final flashcardRef =
            firestore.collection('flashcards').doc(change.flashcardId);

        await flashcardRef.update(change.data);
        break;

      case OfflineChangeType.cardCreated:
        // Create new flashcard
        await firestore.collection('flashcards').doc(change.flashcardId).set({
          ...change.data,
          'userId': change.userId,
          'createdAt': Timestamp.fromDate(change.timestamp),
        });
        break;

      case OfflineChangeType.cardDeleted:
        // Delete flashcard
        await firestore
            .collection('flashcards')
            .doc(change.flashcardId)
            .delete();
        break;
    }

    Logger.info(
        'Successfully synced change ${change.id} (${change.type.name})');
  }

  /// Clear cached data for a user (useful for logout)
  Future<void> clearCache(String userId) async {
    if (!_isInitialized) return;

    try {
      await _queueBox?.delete('queue_$userId');
      await _queueBox?.delete('flashcards_$userId');
      Logger.info('Cleared cache for user $userId');
    } catch (e) {
      Logger.error('Failed to clear cache', null, e);
    }
  }

  /// Clear all offline changes (use with caution!)
  Future<void> clearAllOfflineChanges() async {
    if (!_isInitialized) return;

    try {
      await _changesBox?.clear();
      _offlineChangesController.add(0);
      Logger.info('Cleared all offline changes');
    } catch (e) {
      Logger.error('Failed to clear offline changes', null, e);
    }
  }

  /// Helper method to convert Flashcard to Map
  Map<String, dynamic> _flashcardToMap(Flashcard flashcard) {
    return {
      'id': flashcard.id,
      'userId': flashcard.userId,
      'subjectId': flashcard.subjectId,
      'documentId': flashcard.documentId,
      'deckId': flashcard.deckId,
      'front': flashcard.front,
      'back': flashcard.back,
      'hint': flashcard.hint,
      'topic': flashcard.topic,
      'tags': flashcard.tags,
      'difficulty': flashcard.difficulty,
      'createdAt': flashcard.createdAt.toIso8601String(),
      'nextReviewDate': flashcard.nextReviewDate.toIso8601String(),
      'reviewCount': flashcard.reviewCount,
      'easeFactor': flashcard.easeFactor,
      'lastRating': flashcard.lastRating?.toString().split('.').last,
      'interval': flashcard.interval,
      'repetition': flashcard.repetition,
      'totalReviews': flashcard.totalReviews,
      'correctReviews': flashcard.correctReviews,
      'consecutiveCorrect': flashcard.consecutiveCorrect,
      'lastReviewedAt': flashcard.lastReviewedAt?.toIso8601String(),
      'type': flashcard.type,
      'concept': flashcard.concept,
      'conceptNotes': flashcard.conceptNotes,
      'example': flashcard.example,
      'question': flashcard.question,
      'options': flashcard.options,
      'correctAnswer': flashcard.correctAnswer,
      'explanation': flashcard.explanation,
      'attempts': flashcard.attempts,
      'correctAttempts': flashcard.correctAttempts,
      'lastResult': flashcard.lastResult,
    };
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    await _syncStatusController.close();
    await _offlineChangesController.close();
    _isInitialized = false;
  }
}

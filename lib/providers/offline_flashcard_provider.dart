import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/offline_flashcard_cache_service.dart';
import '../services/flashcard_queue_service.dart';
import '../models/flashcard.dart';
import '../utils/logger.dart';

/// Provider for managing offline flashcard queue state
///
/// Integrates offline caching with the flashcard queue service,
/// providing seamless offline/online transitions for study sessions.
class OfflineFlashcardProvider extends ChangeNotifier {
  final OfflineFlashcardCacheService _cacheService =
      OfflineFlashcardCacheService();
  final FlashcardQueueService _queueService = FlashcardQueueService();

  // State
  SyncStatus _syncStatus = SyncStatus.offline;
  int _pendingChanges = 0;
  DateTime? _lastSyncTime;
  bool _isInitialized = false;
  bool _useCachedData = false;

  // Cached queue data
  List<FlashcardQueueItem>? _cachedQueue;
  Map<String, Flashcard>? _cachedFlashcards;

  // Getters
  SyncStatus get syncStatus => _syncStatus;
  int get pendingChanges => _pendingChanges;
  DateTime? get lastSyncTime => _lastSyncTime;
  bool get isInitialized => _isInitialized;
  bool get useCachedData => _useCachedData;
  List<FlashcardQueueItem>? get cachedQueue => _cachedQueue;
  Map<String, Flashcard>? get cachedFlashcards => _cachedFlashcards;

  /// Sync status display text
  String get syncStatusText {
    switch (_syncStatus) {
      case SyncStatus.online:
        return 'Online';
      case SyncStatus.offline:
        return 'Offline Mode';
      case SyncStatus.syncing:
        return 'Syncing...';
      case SyncStatus.error:
        return 'Sync Error';
    }
  }

  /// Sync status color
  Color get syncStatusColor {
    switch (_syncStatus) {
      case SyncStatus.online:
        return Colors.green;
      case SyncStatus.offline:
        return Colors.orange;
      case SyncStatus.syncing:
        return Colors.blue;
      case SyncStatus.error:
        return Colors.red;
    }
  }

  /// Sync status icon
  IconData get syncStatusIcon {
    switch (_syncStatus) {
      case SyncStatus.online:
        return Icons.cloud_done;
      case SyncStatus.offline:
        return Icons.cloud_off;
      case SyncStatus.syncing:
        return Icons.cloud_sync;
      case SyncStatus.error:
        return Icons.cloud_queue;
    }
  }

  /// Initialize the offline provider
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      Logger.info('Initializing offline flashcard provider');

      await _cacheService.initialize();

      // Listen to sync status changes
      _cacheService.syncStatusStream.listen((status) {
        _syncStatus = status;
        notifyListeners();
      });

      // Listen to offline changes count
      _cacheService.offlineChangesStream.listen((pendingCount) {
        _pendingChanges = pendingCount;
        notifyListeners();
      });

      _syncStatus = _cacheService.syncStatus;
      _lastSyncTime = _cacheService.lastSyncTime;
      _pendingChanges = await _cacheService.getPendingChangesCount();

      _isInitialized = true;
      notifyListeners();

      Logger.info('Offline flashcard provider initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize offline provider', null, e);
      rethrow;
    }
  }

  /// Load queue (tries online first, falls back to cache)
  Future<void> loadQueue(String userId) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      if (_syncStatus == SyncStatus.online) {
        // Try to load from online
        Logger.info('Loading queue from online source');
        final session = await _queueService.getTodaysSession(userId);

        if (session != null) {
          // Load queue items - we'll use the session data instead
          final queueItems = <FlashcardQueueItem>[];

          // Query queue items from Firestore
          final queueSnapshot = await FirebaseFirestore.instance
              .collection('daily_flashcard_queue')
              .where('userId', isEqualTo: userId)
              .orderBy('position')
              .get();

          for (final doc in queueSnapshot.docs) {
            try {
              queueItems.add(FlashcardQueueItem.fromFirestore(doc));
            } catch (e) {
              Logger.error('Failed to parse queue item ${doc.id}', null, e);
            }
          }

          // Load flashcard data
          final flashcardData = <String, Flashcard>{};
          for (final item in queueItems) {
            if (item.flashcardData != null) {
              try {
                final flashcard = Flashcard.fromMap({
                  'id': item.flashcardId,
                  ...item.flashcardData!,
                });
                flashcardData[item.flashcardId] = flashcard;
              } catch (e) {
                Logger.error(
                    'Failed to parse flashcard ${item.flashcardId}', null, e);
              }
            }
          }

          // Cache the data for offline use
          await _cacheService.cacheQueue(
            userId: userId,
            queueItems: queueItems,
            flashcardData: flashcardData,
          );

          _cachedQueue = queueItems;
          _cachedFlashcards = flashcardData;
          _useCachedData = false;

          Logger.info('Queue loaded from online and cached');
          notifyListeners();
          return;
        }
      }

      // Fall back to cached data
      Logger.info('Loading queue from cache');
      _cachedQueue = await _cacheService.getCachedQueue(userId);
      _cachedFlashcards = await _cacheService.getCachedFlashcards(userId);
      _useCachedData = true;

      if (_cachedQueue == null || _cachedQueue!.isEmpty) {
        Logger.warning('No cached queue available');
      } else {
        Logger.info('Loaded ${_cachedQueue!.length} items from cache');
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Failed to load queue', null, e);
      rethrow;
    }
  }

  /// Record flashcard review (works offline)
  Future<void> recordReview({
    required String flashcardId,
    required String userId,
    required int quality,
    required bool wasCorrect,
    String? queueItemId,
  }) async {
    if (!_isInitialized) {
      throw Exception('Provider not initialized');
    }

    try {
      final data = {
        'quality': quality,
        'wasCorrect': wasCorrect,
        'reviewedAt': DateTime.now().toIso8601String(),
        if (queueItemId != null) 'queueItemId': queueItemId,
      };

      // Record offline change
      await _cacheService.recordOfflineChange(
        flashcardId: flashcardId,
        userId: userId,
        type: OfflineChangeType.reviewCompleted,
        data: data,
      );

      // Update cached flashcard if available
      if (_cachedFlashcards != null &&
          _cachedFlashcards!.containsKey(flashcardId)) {
        final flashcard = _cachedFlashcards![flashcardId]!;

        // Simple local update (full SRS calculation happens on sync)
        _cachedFlashcards![flashcardId] = flashcard.copyWith(
          lastReviewedAt: DateTime.now(),
          reviewCount: flashcard.reviewCount + 1,
          correctReviews: wasCorrect
              ? flashcard.correctReviews + 1
              : flashcard.correctReviews,
          totalReviews: flashcard.totalReviews + 1,
        );
      }

      // Update cached queue item if available
      if (_cachedQueue != null && queueItemId != null) {
        final index =
            _cachedQueue!.indexWhere((item) => item.id == queueItemId);
        if (index != -1) {
          _cachedQueue![index] = _cachedQueue![index].copyWith(
            answeredAt: DateTime.now(),
            wasCorrect: wasCorrect,
            lockStatus: FlashcardLockStatus.answered,
          );
        }
      }

      Logger.info('Recorded review for flashcard $flashcardId (offline-safe)');
      notifyListeners();

      // Try to sync immediately if online
      if (_syncStatus == SyncStatus.online) {
        await syncChanges();
      }
    } catch (e) {
      Logger.error('Failed to record review', null, e);
      rethrow;
    }
  }

  /// Sync offline changes to server
  Future<bool> syncChanges() async {
    if (!_isInitialized) {
      Logger.warning('Cannot sync - provider not initialized');
      return false;
    }

    try {
      final success = await _cacheService.syncOfflineChanges();
      _lastSyncTime = _cacheService.lastSyncTime;
      notifyListeners();
      return success;
    } catch (e) {
      Logger.error('Failed to sync changes', null, e);
      return false;
    }
  }

  /// Force refresh queue from online (if connected)
  Future<void> refreshQueue(String userId) async {
    if (_syncStatus != SyncStatus.online) {
      Logger.warning('Cannot refresh - currently offline');
      return;
    }

    try {
      // First sync any pending changes
      await syncChanges();

      // Then reload queue
      await loadQueue(userId);
    } catch (e) {
      Logger.error('Failed to refresh queue', null, e);
      rethrow;
    }
  }

  /// Clear cached data for user
  Future<void> clearCache(String userId) async {
    if (!_isInitialized) return;

    try {
      await _cacheService.clearCache(userId);
      _cachedQueue = null;
      _cachedFlashcards = null;
      _useCachedData = false;
      notifyListeners();
    } catch (e) {
      Logger.error('Failed to clear cache', null, e);
    }
  }

  @override
  void dispose() {
    _cacheService.dispose();
    super.dispose();
  }
}

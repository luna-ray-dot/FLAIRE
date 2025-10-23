import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../utils/logger.dart';

class OfflineSyncProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic> _syncStatus = {};
  List<Map<String, dynamic>> _pendingSyncItems = [];
  List<Map<String, dynamic>> _syncHistory = [];
  List<Map<String, dynamic>> _downloadQueue = [];
  Map<String, dynamic> _storageInfo = {};
  Map<String, dynamic> _downloadedContent = {};

  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic> get syncStatus => _syncStatus;
  List<Map<String, dynamic>> get pendingSyncItems => _pendingSyncItems;
  List<Map<String, dynamic>> get syncHistory => _syncHistory;
  List<Map<String, dynamic>> get downloadQueue => _downloadQueue;
  Map<String, dynamic> get storageInfo => _storageInfo;
  Map<String, dynamic> get downloadedContent => _downloadedContent;

  // Load sync status for a user
  Future<void> loadSyncStatus(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      // Load sync status from local storage
      final box = await Hive.openBox('sync_status');
      _syncStatus = Map<String, dynamic>.from(box.get('user_$userId') ?? {});

      // Load pending sync items
      await _loadPendingSyncItems(userId);

      // Load sync history
      await _loadSyncHistory(userId);

      // Load download queue
      await _loadDownloadQueue(userId);

      // Load storage info
      _loadStorageInfo();

      // Load downloaded content
      await _loadDownloadedContent(userId);

      Logger.info('Sync status loaded for user: $userId');
    } catch (e) {
      Logger.error('Error loading sync status: $e');
      _setError('Failed to load sync status');
    } finally {
      _setLoading(false);
    }
  }

  // Sync all data
  Future<void> syncAll() async {
    try {
      _setLoading(true);
      _clearError();

      // Sync pending items
      for (final item in _pendingSyncItems) {
        await _syncItem(item);
      }

      // Clear pending items
      _pendingSyncItems.clear();

      // Add to sync history
      _addToSyncHistory('All data synced successfully', 'success');

      Logger.info('All data synced successfully');
    } catch (e) {
      Logger.error('Error syncing all data: $e');
      _setError('Failed to sync all data');
      _addToSyncHistory('Sync failed: $e', 'failed');
    } finally {
      _setLoading(false);
    }
  }

  // Get sync statistics
  Map<String, dynamic> getSyncStats() {
    final syncedItems =
        _syncHistory.where((item) => item['result'] == 'success').length;
    final failedItems =
        _syncHistory.where((item) => item['result'] == 'failed').length;
    final totalItems = _syncHistory.length;
    final syncProgress = totalItems > 0 ? syncedItems / totalItems : 0.0;

    return {
      'syncedItems': syncedItems,
      'pendingItems': _pendingSyncItems.length,
      'failedItems': failedItems,
      'totalItems': totalItems,
      'syncProgress': syncProgress,
    };
  }

  // Get storage information
  Map<String, dynamic> getStorageInfo() {
    return _storageInfo;
  }

  // Get rewards overview
  Map<String, dynamic> getRewardsOverview() {
    return {
      'available': 5,
      'redeemed': 12,
      'points': 1250,
      'total': 17,
    };
  }

  // Get progress overview
  Map<String, dynamic> getProgressOverview() {
    return {
      'studyTime': 45.5,
      'flashcards': 234,
      'exams': 8,
      'battles': 15,
    };
  }

  // Get streak information
  Map<String, dynamic> getStreakInfo() {
    return {
      'current': 7,
      'longest': 21,
    };
  }

  // Get goals
  List<Map<String, dynamic>> getGoals() {
    return [
      {
        'title': 'Study 2 hours daily',
        'current': 1.5,
        'target': 2.0,
        'unit': 'hours',
      },
      {
        'title': 'Review 50 flashcards',
        'current': 35,
        'target': 50,
        'unit': 'cards',
      },
      {
        'title': 'Complete 3 exams',
        'current': 2,
        'target': 3,
        'unit': 'exams',
      },
    ];
  }

  // Get recent achievements
  List<Map<String, dynamic>> getRecentAchievements() {
    return [
      {
        'title': 'Study Streak Master',
        'description': 'Maintained a 7-day study streak',
        'date': '2 days ago',
      },
      {
        'title': 'Flashcard Expert',
        'description': 'Reviewed 100 flashcards in one session',
        'date': '1 week ago',
      },
      {
        'title': 'Exam Champion',
        'description': 'Scored 95% on a difficult exam',
        'date': '2 weeks ago',
      },
    ];
  }

  // Get next steps
  List<String> getNextSteps() {
    return [
      'Complete your daily study goal',
      'Review pending flashcards',
      'Take the next exam in your path',
      'Join a study group session',
    ];
  }

  // Load pending sync items
  Future<void> _loadPendingSyncItems(String userId) async {
    try {
      final box = await Hive.openBox('offline_data');
      final pendingItems = <Map<String, dynamic>>[];

      // Get all offline items that need syncing
      final keys =
          box.keys.where((key) => key.toString().startsWith('pending_'));

      for (final key in keys) {
        final item = box.get(key);
        if (item != null) {
          pendingItems.add({
            'id': key.toString(),
            'type': item['type'] ?? 'unknown',
            'title': item['title'] ?? 'Unknown Item',
            'timestamp': item['timestamp'] ?? DateTime.now(),
          });
        }
      }

      _pendingSyncItems = pendingItems;
    } catch (e) {
      Logger.error('Error loading pending sync items: $e');
    }
  }

  // Load sync history
  Future<void> _loadSyncHistory(String userId) async {
    try {
      final box = await Hive.openBox('sync_history');
      final history = <Map<String, dynamic>>[];

      final keys =
          box.keys.where((key) => key.toString().startsWith('user_${userId}_'));

      for (final key in keys) {
        final item = box.get(key);
        if (item != null) {
          history.add({
            'description': item['description'] ?? 'Unknown action',
            'result': item['result'] ?? 'unknown',
            'timestamp': item['timestamp'] ?? DateTime.now().toString(),
          });
        }
      }

      // Sort by timestamp (newest first)
      history.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
      _syncHistory = history.take(20).toList(); // Keep last 20 items
    } catch (e) {
      Logger.error('Error loading sync history: $e');
    }
  }

  // Load download queue
  Future<void> _loadDownloadQueue(String userId) async {
    try {
      final box = await Hive.openBox('download_queue');
      final queue = <Map<String, dynamic>>[];

      final keys =
          box.keys.where((key) => key.toString().startsWith('user_${userId}_'));

      for (final key in keys) {
        final item = box.get(key);
        if (item != null) {
          queue.add({
            'id': key.toString(),
            'type': item['type'] ?? 'unknown',
            'title': item['title'] ?? 'Unknown Item',
            'progress': item['progress'] ?? 0,
          });
        }
      }

      _downloadQueue = queue;
    } catch (e) {
      Logger.error('Error loading download queue: $e');
    }
  }

  // Load storage info
  void _loadStorageInfo() {
    try {
      // Calculate storage usage (mock data for now)
      _storageInfo = {
        'used': 2500, // MB
        'available': 7500, // MB
        'usagePercentage': 25,
        'documents': 1200,
        'images': 800,
        'audio': 300,
        'cache': 200,
      };
    } catch (e) {
      Logger.error('Error loading storage info: $e');
    }
  }

  // Load downloaded content
  Future<void> _loadDownloadedContent(String userId) async {
    try {
      final box = await Hive.openBox('downloaded_content');
      final content = box.get('user_$userId') ?? {};

      _downloadedContent = {
        'documents': content['documents'] ?? 0,
        'images': content['images'] ?? 0,
        'audio': content['audio'] ?? 0,
        'videos': content['videos'] ?? 0,
      };
    } catch (e) {
      Logger.error('Error loading downloaded content: $e');
    }
  }

  // Sync individual item
  Future<void> _syncItem(Map<String, dynamic> item) async {
    try {
      // Simulate sync process
      await Future.delayed(const Duration(milliseconds: 500));

      // Remove from pending items
      final box = await Hive.openBox('offline_data');
      await box.delete(item['id']);

      // Add to sync history
      _addToSyncHistory('Synced ${item['title']}', 'success');

      Logger.info('Synced item: ${item['title']}');
    } catch (e) {
      Logger.error('Error syncing item: $e');
      _addToSyncHistory('Failed to sync ${item['title']}: $e', 'failed');
    }
  }

  // Add to sync history
  void _addToSyncHistory(String description, String result) {
    final historyItem = {
      'description': description,
      'result': result,
      'timestamp': DateTime.now().toString(),
    };

    _syncHistory.insert(0, historyItem);

    // Keep only last 20 items
    if (_syncHistory.length > 20) {
      _syncHistory = _syncHistory.take(20).toList();
    }

    notifyListeners();
  }

  // Clear cache
  Future<void> clearCache() async {
    try {
      _setLoading(true);

      // Clear image cache
      PaintingBinding.instance.imageCache.clear();

      // Clear temporary files
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }

      // Clear application support cache
      final appSupportDir = await getApplicationSupportDirectory();
      final cacheDir = Directory('${appSupportDir.path}/cache');
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
      }

      Logger.info('Cache cleared successfully');
    } catch (e) {
      Logger.error('Error clearing cache: $e');
      _setError('Failed to clear cache');
    } finally {
      _setLoading(false);
    }
  }

  // Export data
  Future<void> exportData() async {
    try {
      _setLoading(true);

      // Get downloads directory
      final downloadsDir = await getDownloadsDirectory();
      if (downloadsDir != null) {
        final file = File(
            '${downloadsDir.path}/flaire_data_export_${DateTime.now().millisecondsSinceEpoch}.json');

        // Create export data
        final exportData = {
          'syncStatus': _syncStatus,
          'syncHistory': _syncHistory,
          'storageInfo': _storageInfo,
          'downloadedContent': _downloadedContent,
          'exportedAt': DateTime.now().toIso8601String(),
        };

        await file.writeAsString(exportData.toString());
        Logger.info('Data exported successfully');
      }
    } catch (e) {
      Logger.error('Error exporting data: $e');
      _setError('Failed to export data');
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}

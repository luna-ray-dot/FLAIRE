import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Centralized Offline Storage Manager
/// Provides offline caching capabilities for all app features
class OfflineStorageManager {
  static final OfflineStorageManager _instance =
      OfflineStorageManager._internal();
  factory OfflineStorageManager() => _instance;
  OfflineStorageManager._internal();

  // Storage keys
  static const String _achievementsKey = 'offline_achievements';
  static const String _xpProgressKey = 'offline_xp_progress';
  static const String _timetableKey = 'offline_timetable';
  static const String _voiceNotesKey = 'offline_voice_notes';
  static const String _learningPathsKey = 'offline_learning_paths';
  static const String _battlesKey = 'offline_battles';
  static const String _tournamentsKey = 'offline_tournaments';
  static const String _socialFeedKey = 'offline_social_feed';
  static const String _analyticsKey = 'offline_analytics';
  static const String _notesKey = 'offline_notes';

  // Last sync times
  static const String _achievementsSync = 'achievements_last_sync';
  static const String _xpSync = 'xp_last_sync';
  static const String _timetableSync = 'timetable_last_sync';
  static const String _voiceNotesSync = 'voice_notes_last_sync';
  static const String _learningPathsSync = 'learning_paths_last_sync';
  static const String _battlesSync = 'battles_last_sync';
  static const String _tournamentsSync = 'tournaments_last_sync';
  static const String _socialFeedSync = 'social_feed_last_sync';
  static const String _analyticsSync = 'analytics_last_sync';
  static const String _notesSync = 'notes_last_sync';

  // ============================================================================
  // ACHIEVEMENTS & XP
  // ============================================================================

  /// Save achievements to offline cache
  Future<void> saveAchievements(List<Map<String, dynamic>> achievements) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_achievementsKey, jsonEncode(achievements));
      await prefs.setString(
          _achievementsSync, DateTime.now().toIso8601String());
      debugPrint(
          'OfflineStorageManager: Saved ${achievements.length} achievements');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving achievements: $e');
    }
  }

  /// Load achievements from offline cache
  Future<List<Map<String, dynamic>>> loadAchievements() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_achievementsKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading achievements: $e');
    }
    return [];
  }

  /// Save XP progress to offline cache
  Future<void> saveXPProgress(Map<String, dynamic> xpData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_xpProgressKey, jsonEncode(xpData));
      await prefs.setString(_xpSync, DateTime.now().toIso8601String());
      debugPrint('OfflineStorageManager: Saved XP progress');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving XP progress: $e');
    }
  }

  /// Load XP progress from offline cache
  Future<Map<String, dynamic>?> loadXPProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_xpProgressKey);
      if (data != null) {
        return jsonDecode(data) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading XP progress: $e');
    }
    return null;
  }

  // ============================================================================
  // TIMETABLE & SCHEDULE
  // ============================================================================

  /// Save timetable to offline cache
  Future<void> saveTimetable(List<Map<String, dynamic>> timetable) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_timetableKey, jsonEncode(timetable));
      await prefs.setString(_timetableSync, DateTime.now().toIso8601String());
      debugPrint(
          'OfflineStorageManager: Saved timetable with ${timetable.length} entries');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving timetable: $e');
    }
  }

  /// Load timetable from offline cache
  Future<List<Map<String, dynamic>>> loadTimetable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_timetableKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading timetable: $e');
    }
    return [];
  }

  // ============================================================================
  // NOTES
  // ============================================================================

  /// Save notes to offline cache
  Future<void> saveNotes(List<Map<String, dynamic>> notes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_notesKey, jsonEncode(notes));
      await prefs.setString(_notesSync, DateTime.now().toIso8601String());
      debugPrint('OfflineStorageManager: Saved ${notes.length} notes');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving notes: $e');
    }
  }

  /// Load notes from offline cache
  Future<List<Map<String, dynamic>>> loadNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_notesKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading notes: $e');
    }
    return [];
  }

  // ============================================================================
  // VOICE NOTES (TRANSCRIBED TEXT ONLY)
  // ============================================================================

  /// Save voice notes (transcribed text) to offline cache
  Future<void> saveVoiceNotes(List<Map<String, dynamic>> voiceNotes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_voiceNotesKey, jsonEncode(voiceNotes));
      await prefs.setString(_voiceNotesSync, DateTime.now().toIso8601String());
      debugPrint(
          'OfflineStorageManager: Saved ${voiceNotes.length} voice notes');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving voice notes: $e');
    }
  }

  /// Load voice notes from offline cache
  Future<List<Map<String, dynamic>>> loadVoiceNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_voiceNotesKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading voice notes: $e');
    }
    return [];
  }

  // ============================================================================
  // LEARNING PATHS
  // ============================================================================

  /// Save learning paths to offline cache
  Future<void> saveLearningPaths(List<Map<String, dynamic>> paths) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_learningPathsKey, jsonEncode(paths));
      await prefs.setString(
          _learningPathsSync, DateTime.now().toIso8601String());
      debugPrint('OfflineStorageManager: Saved ${paths.length} learning paths');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving learning paths: $e');
    }
  }

  /// Load learning paths from offline cache
  Future<List<Map<String, dynamic>>> loadLearningPaths() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_learningPathsKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading learning paths: $e');
    }
    return [];
  }

  // ============================================================================
  // BATTLES & TOURNAMENTS (READ-ONLY)
  // ============================================================================

  /// Save battle history to offline cache (last 10)
  Future<void> saveBattles(List<Map<String, dynamic>> battles) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep only last 10
      final limitedBattles = battles.take(10).toList();
      await prefs.setString(_battlesKey, jsonEncode(limitedBattles));
      await prefs.setString(_battlesSync, DateTime.now().toIso8601String());
      debugPrint(
          'OfflineStorageManager: Saved ${limitedBattles.length} battles');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving battles: $e');
    }
  }

  /// Load battle history from offline cache
  Future<List<Map<String, dynamic>>> loadBattles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_battlesKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading battles: $e');
    }
    return [];
  }

  /// Save tournament history to offline cache (last 10)
  Future<void> saveTournaments(List<Map<String, dynamic>> tournaments) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep only last 10
      final limitedTournaments = tournaments.take(10).toList();
      await prefs.setString(_tournamentsKey, jsonEncode(limitedTournaments));
      await prefs.setString(_tournamentsSync, DateTime.now().toIso8601String());
      debugPrint(
          'OfflineStorageManager: Saved ${limitedTournaments.length} tournaments');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving tournaments: $e');
    }
  }

  /// Load tournament history from offline cache
  Future<List<Map<String, dynamic>>> loadTournaments() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_tournamentsKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading tournaments: $e');
    }
    return [];
  }

  // ============================================================================
  // SOCIAL FEED (READ-ONLY)
  // ============================================================================

  /// Save social feed to offline cache (last 50 posts)
  Future<void> saveSocialFeed(List<Map<String, dynamic>> posts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep only last 50
      final limitedPosts = posts.take(50).toList();
      await prefs.setString(_socialFeedKey, jsonEncode(limitedPosts));
      await prefs.setString(_socialFeedSync, DateTime.now().toIso8601String());
      debugPrint(
          'OfflineStorageManager: Saved ${limitedPosts.length} social posts');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving social feed: $e');
    }
  }

  /// Load social feed from offline cache
  Future<List<Map<String, dynamic>>> loadSocialFeed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_socialFeedKey);
      if (data != null) {
        final List<dynamic> list = jsonDecode(data);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading social feed: $e');
    }
    return [];
  }

  // ============================================================================
  // ANALYTICS DASHBOARD
  // ============================================================================

  /// Save analytics snapshot to offline cache
  Future<void> saveAnalytics(Map<String, dynamic> analyticsData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_analyticsKey, jsonEncode(analyticsData));
      await prefs.setString(_analyticsSync, DateTime.now().toIso8601String());
      debugPrint('OfflineStorageManager: Saved analytics snapshot');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error saving analytics: $e');
    }
  }

  /// Load analytics snapshot from offline cache
  Future<Map<String, dynamic>?> loadAnalytics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_analyticsKey);
      if (data != null) {
        return jsonDecode(data) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error loading analytics: $e');
    }
    return null;
  }

  // ============================================================================
  // UTILITY METHODS
  // ============================================================================

  /// Get last sync time for a feature
  Future<DateTime?> getLastSyncTime(String feature) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '${feature}_last_sync';
      final syncStr = prefs.getString(key);
      if (syncStr != null) {
        return DateTime.parse(syncStr);
      }
    } catch (e) {
      debugPrint('OfflineStorageManager: Error getting sync time: $e');
    }
    return null;
  }

  /// Check if cache exists for a feature
  Future<bool> hasCacheFor(String featureKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(featureKey);
    } catch (e) {
      debugPrint('OfflineStorageManager: Error checking cache: $e');
      return false;
    }
  }

  /// Clear specific feature cache
  Future<void> clearFeatureCache(String featureKey, String syncKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(featureKey);
      await prefs.remove(syncKey);
      debugPrint('OfflineStorageManager: Cleared cache for $featureKey');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error clearing cache: $e');
    }
  }

  /// Clear all offline caches
  Future<void> clearAllCaches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = [
        _achievementsKey,
        _xpProgressKey,
        _timetableKey,
        _voiceNotesKey,
        _learningPathsKey,
        _battlesKey,
        _tournamentsKey,
        _socialFeedKey,
        _analyticsKey,
        _notesKey,
        _achievementsSync,
        _xpSync,
        _timetableSync,
        _voiceNotesSync,
        _learningPathsSync,
        _battlesSync,
        _tournamentsSync,
        _socialFeedSync,
        _analyticsSync,
        _notesSync,
      ];

      for (final key in keys) {
        await prefs.remove(key);
      }

      debugPrint('OfflineStorageManager: Cleared all offline caches');
    } catch (e) {
      debugPrint('OfflineStorageManager: Error clearing all caches: $e');
    }
  }

  /// Get total cache size estimate
  Future<Map<String, dynamic>> getCacheStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stats = <String, dynamic>{};

      final features = {
        'achievements': _achievementsKey,
        'xp_progress': _xpProgressKey,
        'timetable': _timetableKey,
        'voice_notes': _voiceNotesKey,
        'learning_paths': _learningPathsKey,
        'battles': _battlesKey,
        'tournaments': _tournamentsKey,
        'social_feed': _socialFeedKey,
        'analytics': _analyticsKey,
        'notes': _notesKey,
      };

      int totalSize = 0;
      for (final entry in features.entries) {
        final data = prefs.getString(entry.value);
        final size = data?.length ?? 0;
        stats[entry.key] = {
          'size_bytes': size,
          'size_kb': (size / 1024).toStringAsFixed(2),
          'has_cache': data != null,
          'last_sync': await getLastSyncTime(entry.key),
        };
        totalSize += size;
      }

      stats['total'] = {
        'size_bytes': totalSize,
        'size_kb': (totalSize / 1024).toStringAsFixed(2),
        'size_mb': (totalSize / (1024 * 1024)).toStringAsFixed(2),
      };

      return stats;
    } catch (e) {
      debugPrint('OfflineStorageManager: Error getting cache stats: $e');
      return {};
    }
  }

  /// Export all cached data (for debugging/migration)
  Future<Map<String, dynamic>> exportAllData() async {
    try {
      return {
        'achievements': await loadAchievements(),
        'xp_progress': await loadXPProgress(),
        'timetable': await loadTimetable(),
        'voice_notes': await loadVoiceNotes(),
        'learning_paths': await loadLearningPaths(),
        'battles': await loadBattles(),
        'tournaments': await loadTournaments(),
        'social_feed': await loadSocialFeed(),
        'analytics': await loadAnalytics(),
        'notes': await loadNotes(),
        'export_time': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('OfflineStorageManager: Error exporting data: $e');
      return {};
    }
  }
}

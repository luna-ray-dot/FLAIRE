import 'package:hive_flutter/hive_flutter.dart';

/// Service to save and restore flashcard study position
/// Allows users to resume from where they left off when reopening the app
class FlashcardPositionService {
  static const String _boxName = 'flashcard_positions';
  static const String _currentPositionKey = 'current_position';
  static const String _timestampKey = 'timestamp';

  Box<dynamic>? _box;

  /// Initialize the service
  Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      _box = await Hive.openBox(_boxName);
    } else {
      _box = Hive.box(_boxName);
    }
  }

  /// Save the current flashcard position for a lesson/session
  Future<void> savePosition({
    required String lessonId,
    required int currentIndex,
  }) async {
    await _ensureBoxOpen();

    await _box!.put('${lessonId}_$_currentPositionKey', currentIndex);
    await _box!
        .put('${lessonId}_$_timestampKey', DateTime.now().toIso8601String());

    // Also save the last studied lesson ID globally
    await _box!.put('last_lesson_id', lessonId);
  }

  /// Get the saved position for a lesson/session
  /// Returns null if no position is saved or if it's older than 24 hours
  Future<int?> getPosition({required String lessonId}) async {
    await _ensureBoxOpen();

    // Check if we have a saved position
    final position = _box!.get('${lessonId}_$_currentPositionKey') as int?;
    if (position == null) return null;

    // Check timestamp - don't restore if older than 24 hours
    final timestampStr = _box!.get('${lessonId}_$_timestampKey') as String?;
    if (timestampStr != null) {
      final timestamp = DateTime.parse(timestampStr);
      final hoursSinceLastStudy = DateTime.now().difference(timestamp).inHours;

      // If more than 24 hours, start fresh
      if (hoursSinceLastStudy > 24) {
        await clearPosition(lessonId: lessonId);
        return null;
      }
    }

    return position;
  }

  /// Clear the saved position for a lesson (e.g., when deck is completed)
  Future<void> clearPosition({required String lessonId}) async {
    await _ensureBoxOpen();
    await _box!.delete('${lessonId}_$_currentPositionKey');
    await _box!.delete('${lessonId}_$_timestampKey');
  }

  /// Get the last studied lesson ID
  Future<String?> getLastLessonId() async {
    await _ensureBoxOpen();
    return _box!.get('last_lesson_id') as String?;
  }

  /// Clear all saved positions (e.g., for debugging or reset)
  Future<void> clearAll() async {
    await _ensureBoxOpen();
    await _box!.clear();
  }

  /// Ensure the box is open before any operation
  Future<void> _ensureBoxOpen() async {
    if (_box == null || !_box!.isOpen) {
      await init();
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _box?.close();
    _box = null;
  }
}

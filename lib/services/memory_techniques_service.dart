import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/memory_techniques.dart';
import '../utils/logger.dart';

/// Memory techniques service for spaced repetition, active recall, memory palace, and Pomodoro integration
class MemoryTechniquesService {
  factory MemoryTechniquesService() => _instance;
  MemoryTechniquesService._internal();
  static final MemoryTechniquesService _instance =
      MemoryTechniquesService._internal();

  late SharedPreferences _prefs;

  bool _isInitialized = false;
  List<SpacedRepetitionItem> _spacedRepetitionItems = [];
  List<ActiveRecallSession> _activeRecallSessions = [];
  List<MemoryPalace> _memoryPalaces = [];
  List<PomodoroSession> _pomodoroSessions = [];
  MemoryTechniquesSettings _settings =
      MemoryTechniquesSettings.defaultSettings();

  /// Initialize memory techniques service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize SharedPreferences instance
      _prefs = await SharedPreferences.getInstance();

      // Load spaced repetition items
      await _loadSpacedRepetitionItems();

      // Load active recall sessions
      await _loadActiveRecallSessions();

      // Load memory palaces
      await _loadMemoryPalaces();

      // Load Pomodoro sessions
      await _loadPomodoroSessions();

      // Load settings
      await _loadSettings();

      _isInitialized = true;
      Logger.info('Memory techniques service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing memory techniques service: $e');
      rethrow;
    }
  }

  /// Load spaced repetition items from storage
  Future<void> _loadSpacedRepetitionItems() async {
    try {
      final prefs = _prefs;
      final itemsJson = prefs.getString('spaced_repetition_items');

      if (itemsJson != null) {
        final itemsList = json.decode(itemsJson) as List;
        _spacedRepetitionItems = itemsList
            .map((item) => SpacedRepetitionItem.fromJson(item))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading spaced repetition items: $e');
    }
  }

  /// Load active recall sessions from storage
  Future<void> _loadActiveRecallSessions() async {
    try {
      final prefs = _prefs;
      final sessionsJson = prefs.getString('active_recall_sessions');

      if (sessionsJson != null) {
        final sessionsList = json.decode(sessionsJson) as List;
        _activeRecallSessions = sessionsList
            .map((session) => ActiveRecallSession.fromJson(session))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading active recall sessions: $e');
    }
  }

  /// Load memory palaces from storage
  Future<void> _loadMemoryPalaces() async {
    try {
      final prefs = _prefs;
      final palacesJson = prefs.getString('memory_palaces');

      if (palacesJson != null) {
        final palacesList = json.decode(palacesJson) as List;
        _memoryPalaces =
            palacesList.map((palace) => MemoryPalace.fromJson(palace)).toList();
      }
    } catch (e) {
      Logger.error('Error loading memory palaces: $e');
    }
  }

  /// Load Pomodoro sessions from storage
  Future<void> _loadPomodoroSessions() async {
    try {
      final prefs = _prefs;
      final sessionsJson = prefs.getString('pomodoro_sessions');

      if (sessionsJson != null) {
        final sessionsList = json.decode(sessionsJson) as List;
        _pomodoroSessions = sessionsList
            .map((session) => PomodoroSession.fromJson(session))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading Pomodoro sessions: $e');
    }
  }

  /// Load settings from storage
  Future<void> _loadSettings() async {
    try {
      final prefs = _prefs;

      _settings = MemoryTechniquesSettings(
        enableSpacedRepetition:
            prefs.getBool('enable_spaced_repetition') ?? true,
        enableActiveRecall: prefs.getBool('enable_active_recall') ?? true,
        enableMemoryPalace: prefs.getBool('enable_memory_palace') ?? true,
        enablePomodoro: prefs.getBool('enable_pomodoro') ?? true,
        spacedRepetitionAlgorithm:
            prefs.getString('spaced_repetition_algorithm') ?? 'SM-2',
        activeRecallInterval: prefs.getInt('active_recall_interval') ?? 24,
        memoryPalaceCapacity: prefs.getInt('memory_palace_capacity') ?? 50,
        pomodoroWorkTime: prefs.getInt('pomodoro_work_time') ?? 25,
        pomodoroBreakTime: prefs.getInt('pomodoro_break_time') ?? 5,
        pomodoroLongBreakTime: prefs.getInt('pomodoro_long_break_time') ?? 15,
        pomodoroSessionsPerCycle:
            prefs.getInt('pomodoro_sessions_per_cycle') ?? 4,
        enableNotifications: prefs.getBool('enable_notifications') ?? true,
        enableSoundEffects: prefs.getBool('enable_sound_effects') ?? true,
        enableHapticFeedback: prefs.getBool('enable_haptic_feedback') ?? true,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error loading memory techniques settings: $e');
    }
  }

  /// Save spaced repetition items to storage
  Future<void> _saveSpacedRepetitionItems() async {
    try {
      final prefs = _prefs;
      final itemsJson =
          json.encode(_spacedRepetitionItems.map((i) => i.toJson()).toList());
      await prefs.setString('spaced_repetition_items', itemsJson);
    } catch (e) {
      Logger.error('Error saving spaced repetition items: $e');
    }
  }

  /// Save active recall sessions to storage
  Future<void> _saveActiveRecallSessions() async {
    try {
      final prefs = _prefs;
      final sessionsJson =
          json.encode(_activeRecallSessions.map((s) => s.toJson()).toList());
      await prefs.setString('active_recall_sessions', sessionsJson);
    } catch (e) {
      Logger.error('Error saving active recall sessions: $e');
    }
  }

  /// Save memory palaces to storage
  Future<void> _saveMemoryPalaces() async {
    try {
      final prefs = _prefs;
      final palacesJson =
          json.encode(_memoryPalaces.map((p) => p.toJson()).toList());
      await prefs.setString('memory_palaces', palacesJson);
    } catch (e) {
      Logger.error('Error saving memory palaces: $e');
    }
  }

  /// Save Pomodoro sessions to storage
  Future<void> _savePomodoroSessions() async {
    try {
      final prefs = _prefs;
      final sessionsJson =
          json.encode(_pomodoroSessions.map((s) => s.toJson()).toList());
      await prefs.setString('pomodoro_sessions', sessionsJson);
    } catch (e) {
      Logger.error('Error saving Pomodoro sessions: $e');
    }
  }

  /// Save settings to storage
  Future<void> _saveSettings() async {
    try {
      final prefs = _prefs;

      await prefs.setBool(
          'enable_spaced_repetition', _settings.enableSpacedRepetition);
      await prefs.setBool('enable_active_recall', _settings.enableActiveRecall);
      await prefs.setBool('enable_memory_palace', _settings.enableMemoryPalace);
      await prefs.setBool('enable_pomodoro', _settings.enablePomodoro);
      await prefs.setString(
          'spaced_repetition_algorithm', _settings.spacedRepetitionAlgorithm);
      await prefs.setInt(
          'active_recall_interval', _settings.activeRecallInterval);
      await prefs.setInt(
          'memory_palace_capacity', _settings.memoryPalaceCapacity);
      await prefs.setInt('pomodoro_work_time', _settings.pomodoroWorkTime);
      await prefs.setInt('pomodoro_break_time', _settings.pomodoroBreakTime);
      await prefs.setInt(
          'pomodoro_long_break_time', _settings.pomodoroLongBreakTime);
      await prefs.setInt(
          'pomodoro_sessions_per_cycle', _settings.pomodoroSessionsPerCycle);
      await prefs.setBool(
          'enable_notifications', _settings.enableNotifications);
      await prefs.setBool('enable_sound_effects', _settings.enableSoundEffects);
      await prefs.setBool(
          'enable_haptic_feedback', _settings.enableHapticFeedback);
    } catch (e) {
      Logger.error('Error saving memory techniques settings: $e');
    }
  }

  /// Add spaced repetition item
  Future<SpacedRepetitionItem> addSpacedRepetitionItem({
    required String content,
    required String answer,
    required String category,
    String? notes,
  }) async {
    try {
      final item = SpacedRepetitionItem(
        id: 'sr_item_${DateTime.now().millisecondsSinceEpoch}',
        content: content,
        answer: answer,
        category: category,
        notes: notes,
        interval: 1,
        repetitions: 0,
        easeFactor: 2.5,
        nextReview: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
        lastReviewed: null,
      );

      _spacedRepetitionItems.add(item);
      await _saveSpacedRepetitionItems();

      Logger.info('Added spaced repetition item: ${item.id}');
      return item;
    } catch (e) {
      Logger.error('Error adding spaced repetition item: $e');
      rethrow;
    }
  }

  /// Get spaced repetition items for review
  List<SpacedRepetitionItem> getSpacedRepetitionItemsForReview() {
    final now = DateTime.now();
    return _spacedRepetitionItems
        .where((item) => item.nextReview.isBefore(now))
        .toList();
  }

  /// Review spaced repetition item
  Future<void> reviewSpacedRepetitionItem({
    required String itemId,
    required int quality, // 0-5
  }) async {
    try {
      final index =
          _spacedRepetitionItems.indexWhere((item) => item.id == itemId);
      if (index == -1) {
        throw Exception('Spaced repetition item not found: $itemId');
      }

      final item = _spacedRepetitionItems[index];
      final updatedItem = _updateSpacedRepetitionItem(item, quality);

      _spacedRepetitionItems[index] = updatedItem;
      await _saveSpacedRepetitionItems();

      Logger.info(
          'Reviewed spaced repetition item: $itemId with quality: $quality');
    } catch (e) {
      Logger.error('Error reviewing spaced repetition item: $e');
      rethrow;
    }
  }

  /// Update spaced repetition item using SM-2 algorithm
  SpacedRepetitionItem _updateSpacedRepetitionItem(
      SpacedRepetitionItem item, int quality) {
    if (quality < 3) {
      // Failed review, reset interval
      return SpacedRepetitionItem(
        id: item.id,
        content: item.content,
        answer: item.answer,
        category: item.category,
        notes: item.notes,
        interval: 1,
        repetitions: 0,
        easeFactor: item.easeFactor,
        nextReview: DateTime.now().add(const Duration(days: 1)),
        createdAt: item.createdAt,
        lastReviewed: DateTime.now(),
      );
    } else {
      // Successful review, update interval
      final newRepetitions = item.repetitions + 1;
      final newInterval = newRepetitions == 1
          ? 1
          : newRepetitions == 2
              ? 6
              : (item.interval * item.easeFactor).round();

      final newEaseFactor = item.easeFactor +
          (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
      final clampedEaseFactor = newEaseFactor.clamp(1.3, 2.5);

      return SpacedRepetitionItem(
        id: item.id,
        content: item.content,
        answer: item.answer,
        category: item.category,
        notes: item.notes,
        interval: newInterval,
        repetitions: newRepetitions,
        easeFactor: clampedEaseFactor,
        nextReview: DateTime.now().add(Duration(days: newInterval)),
        createdAt: item.createdAt,
        lastReviewed: DateTime.now(),
      );
    }
  }

  /// Start active recall session
  Future<ActiveRecallSession> startActiveRecallSession({
    required String title,
    required List<String> topics,
    int? duration,
  }) async {
    try {
      final session = ActiveRecallSession(
        id: 'ar_session_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        topics: topics,
        duration: duration ?? 30,
        startTime: DateTime.now(),
        endTime: null,
        isCompleted: false,
        questions: [],
        answers: [],
        score: 0,
        createdAt: DateTime.now(),
      );

      _activeRecallSessions.add(session);
      await _saveActiveRecallSessions();

      Logger.info('Started active recall session: ${session.id}');
      return session;
    } catch (e) {
      Logger.error('Error starting active recall session: $e');
      rethrow;
    }
  }

  /// End active recall session
  Future<void> endActiveRecallSession({
    required String sessionId,
    required List<String> questions,
    required List<String> answers,
    required int score,
  }) async {
    try {
      final index = _activeRecallSessions.indexWhere((s) => s.id == sessionId);
      if (index == -1) {
        throw Exception('Active recall session not found: $sessionId');
      }

      final session = _activeRecallSessions[index];
      final updatedSession = ActiveRecallSession(
        id: session.id,
        title: session.title,
        topics: session.topics,
        duration: session.duration,
        startTime: session.startTime,
        endTime: DateTime.now(),
        isCompleted: true,
        questions: questions,
        answers: answers,
        score: score,
        createdAt: session.createdAt,
      );

      _activeRecallSessions[index] = updatedSession;
      await _saveActiveRecallSessions();

      Logger.info('Ended active recall session: $sessionId with score: $score');
    } catch (e) {
      Logger.error('Error ending active recall session: $e');
      rethrow;
    }
  }

  /// Create memory palace
  Future<MemoryPalace> createMemoryPalace({
    required String name,
    required String description,
    required List<MemoryLocation> locations,
  }) async {
    try {
      final palace = MemoryPalace(
        id: 'palace_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        description: description,
        locations: locations,
        createdAt: DateTime.now(),
        lastUsed: null,
      );

      _memoryPalaces.add(palace);
      await _saveMemoryPalaces();

      Logger.info('Created memory palace: ${palace.id}');
      return palace;
    } catch (e) {
      Logger.error('Error creating memory palace: $e');
      rethrow;
    }
  }

  /// Get memory palaces
  List<MemoryPalace> getMemoryPalaces() {
    return List.unmodifiable(_memoryPalaces);
  }

  /// Start Pomodoro session
  Future<PomodoroSession> startPomodoroSession({
    required String task,
    int? workTime,
    int? breakTime,
  }) async {
    try {
      final session = PomodoroSession(
        id: 'pomodoro_${DateTime.now().millisecondsSinceEpoch}',
        task: task,
        workTime: workTime ?? _settings.pomodoroWorkTime,
        breakTime: breakTime ?? _settings.pomodoroBreakTime,
        startTime: DateTime.now(),
        endTime: null,
        isCompleted: false,
        isBreak: false,
        cycle: 1,
        createdAt: DateTime.now(),
      );

      _pomodoroSessions.add(session);
      await _savePomodoroSessions();

      Logger.info('Started Pomodoro session: ${session.id}');
      return session;
    } catch (e) {
      Logger.error('Error starting Pomodoro session: $e');
      rethrow;
    }
  }

  /// End Pomodoro session
  Future<void> endPomodoroSession({
    required String sessionId,
    required bool isCompleted,
  }) async {
    try {
      final index = _pomodoroSessions.indexWhere((s) => s.id == sessionId);
      if (index == -1) {
        throw Exception('Pomodoro session not found: $sessionId');
      }

      final session = _pomodoroSessions[index];
      final updatedSession = PomodoroSession(
        id: session.id,
        task: session.task,
        workTime: session.workTime,
        breakTime: session.breakTime,
        startTime: session.startTime,
        endTime: DateTime.now(),
        isCompleted: isCompleted,
        isBreak: session.isBreak,
        cycle: session.cycle,
        createdAt: session.createdAt,
      );

      _pomodoroSessions[index] = updatedSession;
      await _savePomodoroSessions();

      Logger.info('Ended Pomodoro session: $sessionId');
    } catch (e) {
      Logger.error('Error ending Pomodoro session: $e');
      rethrow;
    }
  }

  /// Get memory techniques statistics
  MemoryTechniquesStats getMemoryTechniquesStats() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return MemoryTechniquesStats(
      totalSpacedRepetitionItems: _spacedRepetitionItems.length,
      itemsForReview: _spacedRepetitionItems
          .where((item) => item.nextReview.isBefore(now))
          .length,
      totalActiveRecallSessions: _activeRecallSessions.length,
      completedActiveRecallSessions:
          _activeRecallSessions.where((s) => s.isCompleted).length,
      totalMemoryPalaces: _memoryPalaces.length,
      totalPomodoroSessions: _pomodoroSessions.length,
      completedPomodoroSessions:
          _pomodoroSessions.where((s) => s.isCompleted).length,
      todaySpacedRepetitionReviews: _spacedRepetitionItems
          .where((item) =>
              item.lastReviewed != null && item.lastReviewed!.isAfter(today))
          .length,
      todayActiveRecallSessions:
          _activeRecallSessions.where((s) => s.startTime.isAfter(today)).length,
      todayPomodoroSessions:
          _pomodoroSessions.where((s) => s.startTime.isAfter(today)).length,
      averageActiveRecallScore:
          _activeRecallSessions.where((s) => s.isCompleted).isNotEmpty
              ? _activeRecallSessions
                      .where((s) => s.isCompleted)
                      .map((s) => s.score)
                      .reduce((a, b) => a + b) /
                  _activeRecallSessions.where((s) => s.isCompleted).length
              : 0.0,
      lastUpdated: DateTime.now(),
    );
  }

  /// Update memory techniques settings
  Future<void> updateMemoryTechniquesSettings(
      MemoryTechniquesSettings settings) async {
    try {
      _settings = settings;
      await _saveSettings();
    } catch (e) {
      Logger.error('Error updating memory techniques settings: $e');
      rethrow;
    }
  }

  /// Get memory techniques settings
  MemoryTechniquesSettings getMemoryTechniquesSettings() {
    return _settings;
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
}

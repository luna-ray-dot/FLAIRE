import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/services/service_registry.dart';
import 'integration_service.dart';
import 'service_notifications.dart';
import 'app_sound_notification_service.dart';

/// Session status enum
enum SessionStatus {
  active,
  paused,
  completed,
}

/// Study session data model
class StudySession {
  final String id;
  final String topicId;
  final String? materialId;
  final String userId;
  final DateTime startTime;
  DateTime? endTime;
  DateTime? pausedAt;
  int totalPausedTime;
  SessionStatus status;

  StudySession({
    required this.id,
    required this.topicId,
    this.materialId,
    required this.userId,
    required this.startTime,
    this.endTime,
    this.pausedAt,
    this.totalPausedTime = 0,
    required this.status,
  });

  // Serialization for offline storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'topicId': topicId,
        'materialId': materialId,
        'userId': userId,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'pausedAt': pausedAt?.toIso8601String(),
        'totalPausedTime': totalPausedTime,
        'status': status.toString().split('.').last,
      };

  factory StudySession.fromJson(Map<String, dynamic> json) => StudySession(
        id: json['id'] as String,
        topicId: json['topicId'] as String,
        materialId: json['materialId'] as String?,
        userId: json['userId'] as String,
        startTime: DateTime.parse(json['startTime'] as String),
        endTime: json['endTime'] != null
            ? DateTime.parse(json['endTime'] as String)
            : null,
        pausedAt: json['pausedAt'] != null
            ? DateTime.parse(json['pausedAt'] as String)
            : null,
        totalPausedTime: json['totalPausedTime'] as int? ?? 0,
        status: SessionStatus.values.firstWhere(
          (e) => e.toString().split('.').last == json['status'],
          orElse: () => SessionStatus.active,
        ),
      );
}

/// Study progress data model
class StudyProgress {
  final String topicId;
  final String userId;
  double completionPercentage;
  int timeSpent;
  int sessionsCompleted;
  DateTime lastStudied;

  StudyProgress({
    required this.topicId,
    required this.userId,
    required this.completionPercentage,
    required this.timeSpent,
    required this.sessionsCompleted,
    required this.lastStudied,
  });

  // Serialization for offline storage
  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'userId': userId,
        'completionPercentage': completionPercentage,
        'timeSpent': timeSpent,
        'sessionsCompleted': sessionsCompleted,
        'lastStudied': lastStudied.toIso8601String(),
      };

  factory StudyProgress.fromJson(Map<String, dynamic> json) => StudyProgress(
        topicId: json['topicId'] as String,
        userId: json['userId'] as String,
        completionPercentage:
            (json['completionPercentage'] as num?)?.toDouble() ?? 0.0,
        timeSpent: json['timeSpent'] as int? ?? 0,
        sessionsCompleted: json['sessionsCompleted'] as int? ?? 0,
        lastStudied: DateTime.parse(json['lastStudied'] as String),
      );
}

/// Study material data model
class StudyMaterial {
  final String id;
  final String userId;
  final String topicId;
  final String title;
  final String type;
  final String difficulty;
  final int estimatedTime;

  StudyMaterial({
    required this.id,
    required this.userId,
    required this.topicId,
    required this.title,
    required this.type,
    required this.difficulty,
    required this.estimatedTime,
  });

  // Serialization for offline storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'topicId': topicId,
        'title': title,
        'type': type,
        'difficulty': difficulty,
        'estimatedTime': estimatedTime,
      };

  factory StudyMaterial.fromJson(Map<String, dynamic> json) => StudyMaterial(
        id: json['id'] as String,
        userId: json['userId'] as String,
        topicId: json['topicId'] as String,
        title: json['title'] as String,
        type: json['type'] as String,
        difficulty: json['difficulty'] as String? ?? 'medium',
        estimatedTime: json['estimatedTime'] as int? ?? 1800,
      );
}

/// Study Service - Manages study sessions and materials
class StudyService implements Disposable {
  // In-memory storage for study sessions and progress
  final Map<String, StudySession> _activeSessions = {};
  final Map<String, StudyProgress> _topicProgress = {};
  final Map<String, List<StudyMaterial>> _userMaterials = {};

  // Completed sessions history (for offline access)
  final List<StudySession> _completedSessions = [];

  // Offline storage keys
  static const String _sessionsOfflineKey = 'offline_study_sessions';
  static const String _progressOfflineKey = 'offline_study_progress';
  static const String _materialsOfflineKey = 'offline_study_materials';
  static const String _lastSyncKey = 'study_last_sync';
  static const int _maxOfflineSessions = 30; // Last 30 days worth

  StudyService({IntegrationService? integrationService}) {
    _loadFromLocalCache();
  }

  /// Start a study session
  Future<String> startStudySession({
    required String topicId,
    String? materialId,
    required String userId,
  }) async {
    debugPrint('StudyService: Starting study session for topic: $topicId');

    final sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    final session = StudySession(
      id: sessionId,
      topicId: topicId,
      materialId: materialId,
      userId: userId,
      startTime: DateTime.now(),
      status: SessionStatus.active,
    );

    _activeSessions[sessionId] = session;

    // Initialize or update progress
    _topicProgress.putIfAbsent(
      topicId,
      () => StudyProgress(
        topicId: topicId,
        userId: userId,
        completionPercentage: 0.0,
        timeSpent: 0,
        sessionsCompleted: 0,
        lastStudied: DateTime.now(),
      ),
    );

    // Send session started notification
    await StudyServiceNotifications.scheduleSessionReminder(
      userId: userId,
      subject: topicId,
      sessionId: sessionId,
      sessionTime: DateTime.now(),
    );

    return sessionId;
  }

  /// Pause a study session
  Future<void> pauseStudySession(String sessionId) async {
    final session = _activeSessions[sessionId];
    if (session == null) {
      throw Exception('Session not found: $sessionId');
    }

    if (session.status == SessionStatus.active) {
      session.status = SessionStatus.paused;
      session.pausedAt = DateTime.now();
      debugPrint('StudyService: Paused session: $sessionId');
    }
  }

  /// Resume a paused study session
  Future<void> resumeStudySession(String sessionId) async {
    final session = _activeSessions[sessionId];
    if (session == null) {
      throw Exception('Session not found: $sessionId');
    }

    if (session.status == SessionStatus.paused) {
      session.status = SessionStatus.active;
      if (session.pausedAt != null) {
        final pauseDuration = DateTime.now().difference(session.pausedAt!);
        session.totalPausedTime += pauseDuration.inSeconds;
      }
      session.pausedAt = null;
      debugPrint('StudyService: Resumed session: $sessionId');
    }
  }

  /// End a study session
  Future<void> endStudySession(String sessionId) async {
    debugPrint('StudyService: Ending study session: $sessionId');

    final session = _activeSessions[sessionId];
    if (session == null) {
      throw Exception('Session not found: $sessionId');
    }

    session.status = SessionStatus.completed;
    session.endTime = DateTime.now();

    // Calculate actual study time (excluding paused time)
    final totalDuration =
        session.endTime!.difference(session.startTime).inSeconds;
    final actualStudyTime = totalDuration - session.totalPausedTime;

    // Update topic progress
    final progress = _topicProgress[session.topicId];
    if (progress != null) {
      progress.timeSpent += actualStudyTime;
      progress.sessionsCompleted++;
      progress.lastStudied = DateTime.now();

      // Update completion percentage based on time spent (example heuristic)
      // In a real app, this would be based on actual content completion
      final targetTimePerTopic = 3600; // 1 hour target
      progress.completionPercentage =
          (progress.timeSpent / targetTimePerTopic * 100).clamp(0.0, 100.0);
    }

    // Add to completed sessions history
    _completedSessions.add(session);

    // Keep only last 30 sessions for offline storage
    if (_completedSessions.length > _maxOfflineSessions) {
      _completedSessions.removeAt(0);
    }

    // Remove from active sessions
    _activeSessions.remove(sessionId);

    await _saveToLocalCache(); // Save to offline storage

    // 🔊 Play session complete sound
    await AppSoundNotificationService.instance.onStudySessionComplete(
      userId: session.userId,
      cardsStudied: progress?.sessionsCompleted ?? 1,
      correctAnswers: 0, // Study service doesn't track correct answers
      xpEarned: actualStudyTime ~/ 60, // 1 XP per minute as estimate
    );

    debugPrint(
        'StudyService: Session completed. Time studied: ${actualStudyTime}s');
  }

  /// Get study progress for a topic
  Future<Map<String, dynamic>> getStudyProgress(String topicId) async {
    debugPrint('StudyService: Fetching study progress for: $topicId');

    final progress = _topicProgress[topicId];

    if (progress == null) {
      return {
        'topicId': topicId,
        'completionPercentage': 0.0,
        'timeSpent': 0,
        'sessionsCompleted': 0,
        'lastStudied': null,
      };
    }

    return {
      'topicId': progress.topicId,
      'completionPercentage': progress.completionPercentage,
      'timeSpent': progress.timeSpent,
      'sessionsCompleted': progress.sessionsCompleted,
      'lastStudied': progress.lastStudied.toIso8601String(),
    };
  }

  /// Get recommended study materials based on progress
  Future<List<Map<String, dynamic>>> getRecommendedMaterials(
      String userId) async {
    debugPrint('StudyService: Fetching recommended materials for: $userId');

    // Get user's materials or return sample recommendations
    final materials =
        _userMaterials[userId] ?? _generateSampleMaterials(userId);

    // Sort by relevance (prioritize incomplete topics)
    materials.sort((a, b) {
      final progressA = _topicProgress[a.topicId]?.completionPercentage ?? 0.0;
      final progressB = _topicProgress[b.topicId]?.completionPercentage ?? 0.0;
      return progressA.compareTo(progressB); // Lower completion first
    });

    return materials
        .take(10)
        .map((m) => {
              'id': m.id,
              'title': m.title,
              'topicId': m.topicId,
              'type': m.type,
              'difficulty': m.difficulty,
              'estimatedTime': m.estimatedTime,
            })
        .toList();
  }

  /// Add study material for a user
  Future<void> addStudyMaterial({
    required String userId,
    required String topicId,
    required String title,
    required String type,
    String difficulty = 'medium',
    int estimatedTime = 1800,
  }) async {
    final material = StudyMaterial(
      id: 'material_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      topicId: topicId,
      title: title,
      type: type,
      difficulty: difficulty,
      estimatedTime: estimatedTime,
    );

    _userMaterials.putIfAbsent(userId, () => []).add(material);
    debugPrint('StudyService: Added material: $title');
  }

  /// Get active session for a user
  StudySession? getActiveSession(String userId) {
    return _activeSessions.values.firstWhere(
      (s) => s.userId == userId && s.status == SessionStatus.active,
      orElse: () => _activeSessions.values.first,
    );
  }

  /// Get completed sessions history
  List<StudySession> getCompletedSessions({int? limit}) {
    final sessions = List<StudySession>.from(_completedSessions);
    sessions.sort(
        (a, b) => b.startTime.compareTo(a.startTime)); // Most recent first
    if (limit != null && sessions.length > limit) {
      return sessions.take(limit).toList();
    }
    return sessions;
  }

  List<StudyMaterial> _generateSampleMaterials(String userId) {
    return [
      StudyMaterial(
        id: 'sample_1',
        userId: userId,
        topicId: 'math_basics',
        title: 'Introduction to Algebra',
        type: 'video',
        difficulty: 'easy',
        estimatedTime: 1200,
      ),
      StudyMaterial(
        id: 'sample_2',
        userId: userId,
        topicId: 'math_advanced',
        title: 'Calculus Fundamentals',
        type: 'document',
        difficulty: 'hard',
        estimatedTime: 2400,
      ),
      StudyMaterial(
        id: 'sample_3',
        userId: userId,
        topicId: 'science_physics',
        title: 'Newton\'s Laws',
        type: 'interactive',
        difficulty: 'medium',
        estimatedTime: 1800,
      ),
    ];
  }

  // ============================================================================
  // OFFLINE STORAGE METHODS
  // ============================================================================

  /// Save study sessions, progress, and materials to local cache
  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save completed sessions (last 30)
      final sessionsJson =
          _completedSessions.map((session) => session.toJson()).toList();
      await prefs.setString(_sessionsOfflineKey, jsonEncode(sessionsJson));

      // Save topic progress
      final progressJson =
          _topicProgress.values.map((progress) => progress.toJson()).toList();
      await prefs.setString(_progressOfflineKey, jsonEncode(progressJson));

      // Save user materials
      final materialsJson = <String, dynamic>{};
      _userMaterials.forEach((userId, materials) {
        materialsJson[userId] =
            materials.map((material) => material.toJson()).toList();
      });
      await prefs.setString(_materialsOfflineKey, jsonEncode(materialsJson));

      // Save last sync time
      await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());

      debugPrint(
          'StudyService: Saved ${_completedSessions.length} sessions to offline cache');
    } catch (e) {
      debugPrint('StudyService: Error saving to cache: $e');
    }
  }

  /// Load study data from local cache
  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load completed sessions
      final sessionsJson = prefs.getString(_sessionsOfflineKey);
      if (sessionsJson != null) {
        final List<dynamic> sessionsList = jsonDecode(sessionsJson);
        _completedSessions.clear();
        for (final sessionJson in sessionsList) {
          final session =
              StudySession.fromJson(sessionJson as Map<String, dynamic>);
          _completedSessions.add(session);
        }
      }

      // Load topic progress
      final progressJson = prefs.getString(_progressOfflineKey);
      if (progressJson != null) {
        final List<dynamic> progressList = jsonDecode(progressJson);
        _topicProgress.clear();
        for (final progressJson in progressList) {
          final progress =
              StudyProgress.fromJson(progressJson as Map<String, dynamic>);
          _topicProgress[progress.topicId] = progress;
        }
      }

      // Load user materials
      final materialsJson = prefs.getString(_materialsOfflineKey);
      if (materialsJson != null) {
        final Map<String, dynamic> allMaterials = jsonDecode(materialsJson);
        _userMaterials.clear();
        allMaterials.forEach((userId, materialsList) {
          final materials = (materialsList as List<dynamic>)
              .map((materialJson) =>
                  StudyMaterial.fromJson(materialJson as Map<String, dynamic>))
              .toList();
          _userMaterials[userId] = materials;
        });
      }

      final lastSync = prefs.getString(_lastSyncKey);
      debugPrint(
          'StudyService: Loaded ${_completedSessions.length} sessions from offline cache (last sync: $lastSync)');
    } catch (e) {
      debugPrint('StudyService: Error loading from cache: $e');
    }
  }

  /// Get last sync time
  Future<DateTime?> getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSyncStr = prefs.getString(_lastSyncKey);
      if (lastSyncStr != null) {
        return DateTime.parse(lastSyncStr);
      }
    } catch (e) {
      debugPrint('StudyService: Error getting last sync time: $e');
    }
    return null;
  }

  /// Check if offline cache exists
  Future<bool> hasOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_sessionsOfflineKey);
    } catch (e) {
      debugPrint('StudyService: Error checking cache: $e');
      return false;
    }
  }

  /// Clear offline cache
  Future<void> clearOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionsOfflineKey);
      await prefs.remove(_progressOfflineKey);
      await prefs.remove(_materialsOfflineKey);
      await prefs.remove(_lastSyncKey);
      debugPrint('StudyService: Cleared offline cache');
    } catch (e) {
      debugPrint('StudyService: Error clearing cache: $e');
    }
  }

  /// Sync study data
  Future<void> syncStudyData() async {
    await _saveToLocalCache();
    debugPrint('StudyService: Synced study data to offline storage');
  }

  /// Complete study session with full data synchronization
  /// 
  /// This method performs atomic batch updates to sync session data across
  /// all relevant Firestore collections for proper data flow.
  Future<void> completeStudySession({
    required String sessionId,
    required String userId,
    required String courseId,
    required int cardsReviewed,
    required int correctAnswers,
    Map<String, dynamic>? performance,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final now = FieldValue.serverTimestamp();
    
    try {
      // 1. Update study session
      final sessionRef = firestore.collection('study_sessions').doc(sessionId);
      batch.update(sessionRef, {
        'completedAt': now,
        'status': 'completed',
        'cardsReviewed': cardsReviewed,
        'correctAnswers': correctAnswers,
        'accuracy': cardsReviewed > 0 ? (correctAnswers / cardsReviewed * 100) : 0,
      });
      
      // 2. Update user progress
      final progressRef = firestore.collection('user_progress').doc(userId);
      batch.set(progressRef, {
        'lastStudySession': now,
        'totalSessions': FieldValue.increment(1),
        'totalCardsReviewed': FieldValue.increment(cardsReviewed),
        'totalCorrectAnswers': FieldValue.increment(correctAnswers),
        'updatedAt': now,
      }, SetOptions(merge: true));
      
      // 3. Update course progress
      final courseRef = firestore.collection('courses').doc(courseId);
      batch.update(courseRef, {
        'lastStudiedAt': now,
        'studySessions': FieldValue.increment(1),
        'totalCardsReviewed': FieldValue.increment(cardsReviewed),
      });
      
      // 4. Log to timetable completions if session is part of timetable
      final completionRef = firestore
          .collection('timetable_completions')
          .doc(userId)
          .collection('completions')
          .doc();
      batch.set(completionRef, {
        'sessionId': sessionId,
        'courseId': courseId,
        'completedAt': now,
        'cardsReviewed': cardsReviewed,
        'accuracy': cardsReviewed > 0 ? (correctAnswers / cardsReviewed * 100) : 0,
        'wasOnTime': true, // Can be calculated based on scheduled time
      });
      
      // 5. Update analytics
      final analyticsRef = firestore.collection('analytics_events').doc();
      batch.set(analyticsRef, {
        'userId': userId,
        'eventType': 'study_session_completed',
        'sessionId': sessionId,
        'courseId': courseId,
        'cardsReviewed': cardsReviewed,
        'correctAnswers': correctAnswers,
        'timestamp': now,
      });
      
      // Commit all updates atomically
      await batch.commit();
      
      debugPrint('StudyService: Session $sessionId completed successfully with full sync');
    } catch (e) {
      debugPrint('StudyService: Error completing session: $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    _activeSessions.clear();
    _topicProgress.clear();
    _userMaterials.clear();
    _completedSessions.clear();
    debugPrint('StudyService: Disposed');
  }
}

import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';
import 'integration_service.dart';
import 'service_notifications.dart';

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
}

/// Study Service - Manages study sessions and materials
class StudyService implements Disposable {
  // In-memory storage for study sessions and progress
  final Map<String, StudySession> _activeSessions = {};
  final Map<String, StudyProgress> _topicProgress = {};
  final Map<String, List<StudyMaterial>> _userMaterials = {};

  StudyService({IntegrationService? integrationService});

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

    // Remove from active sessions
    _activeSessions.remove(sessionId);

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

  @override
  void dispose() {
    _activeSessions.clear();
    _topicProgress.clear();
    _userMaterials.clear();
    debugPrint('StudyService: Disposed');
  }
}

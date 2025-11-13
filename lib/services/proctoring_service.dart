import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flaire/models/proctoring_setting.dart';

/// Service for managing exam proctoring and monitoring
class ProctoringService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection references
  CollectionReference get _settingsCollection =>
      _firestore.collection('proctoring_settings');
  CollectionReference get _eventsCollection =>
      _firestore.collection('proctoring_events');
  CollectionReference get _sessionsCollection =>
      _firestore.collection('proctoring_sessions');

  // Current user ID
  String get _currentUserId => _auth.currentUser?.uid ?? '';

  // Active monitoring state
  final Map<String, StreamSubscription> _activeMonitors = {};
  final Map<String, int> _tabSwitchCounts = {};
  final Map<String, int> _suspiciousActivityCounts = {};
  final Map<String, ProctoringSession> _activeSessions = {};

  /// Create proctoring settings for an exam
  Future<ProctoringSetting> createSettings({
    required String examId,
    bool requireWebcam = true,
    bool continuousRecording = false,
    int snapshotIntervalSeconds = 30,
    bool detectTabSwitch = true,
    bool detectWindowSwitch = true,
    int maxTabSwitches = 3,
    bool requireFaceDetection = false,
    bool verifyIdentity = false,
    bool detectMultipleFaces = true,
    int faceDetectionIntervalSeconds = 10,
    bool preventScreenshots = true,
    bool fullScreenRequired = true,
    bool notifyTeacherOnSuspiciousActivity = true,
    List<String> teacherNotificationEmails = const [],
  }) async {
    try {
      final id = _settingsCollection.doc().id;
      final settings = ProctoringSetting(
        id: id,
        examId: examId,
        requireWebcam: requireWebcam,
        continuousRecording: continuousRecording,
        snapshotIntervalSeconds: snapshotIntervalSeconds,
        detectTabSwitch: detectTabSwitch,
        detectWindowSwitch: detectWindowSwitch,
        maxTabSwitches: maxTabSwitches,
        requireFaceDetection: requireFaceDetection,
        verifyIdentity: verifyIdentity,
        detectMultipleFaces: detectMultipleFaces,
        faceDetectionIntervalSeconds: faceDetectionIntervalSeconds,
        preventScreenshots: preventScreenshots,
        fullScreenRequired: fullScreenRequired,
        notifyTeacherOnSuspiciousActivity: notifyTeacherOnSuspiciousActivity,
        teacherNotificationEmails: teacherNotificationEmails,
      );

      // Validate
      final validationError = settings.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Save to Firestore
      await _settingsCollection.doc(id).set(settings.toMap());

      return settings;
    } catch (e) {
      throw Exception('Failed to create proctoring settings: $e');
    }
  }

  /// Get proctoring settings for an exam
  Future<ProctoringSetting?> getSettings(String examId) async {
    try {
      final snapshot = await _settingsCollection
          .where('examId', isEqualTo: examId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      return ProctoringSetting.fromMap(
          snapshot.docs.first.data() as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to get proctoring settings: $e');
    }
  }

  /// Update proctoring settings
  Future<void> updateSettings(ProctoringSetting settings) async {
    try {
      final validationError = settings.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      final updated = settings.copyWith(updatedAt: DateTime.now());
      await _settingsCollection.doc(settings.id).update(updated.toMap());
    } catch (e) {
      throw Exception('Failed to update proctoring settings: $e');
    }
  }

  /// Delete proctoring settings
  Future<void> deleteSettings(String settingsId) async {
    try {
      await _settingsCollection.doc(settingsId).delete();
    } catch (e) {
      throw Exception('Failed to delete proctoring settings: $e');
    }
  }

  /// Log a proctoring event
  Future<ProctoringEvent> logEvent({
    required String examId,
    required String studentId,
    required String examSubmissionId,
    required ProctoringEventType type,
    required String description,
    String? imageUrl,
    Map<String, dynamic>? metadata,
    ProctoringEventSeverity severity = ProctoringEventSeverity.medium,
  }) async {
    try {
      final id = _eventsCollection.doc().id;
      final event = ProctoringEvent(
        id: id,
        examId: examId,
        studentId: studentId,
        examSubmissionId: examSubmissionId,
        type: type,
        description: description,
        imageUrl: imageUrl,
        metadata: metadata,
        severity: severity,
      );

      // Save to Firestore
      await _eventsCollection.doc(id).set(event.toMap());

      // Update suspicious activity count
      _suspiciousActivityCounts[examSubmissionId] =
          (_suspiciousActivityCounts[examSubmissionId] ?? 0) + 1;

      return event;
    } catch (e) {
      throw Exception('Failed to log proctoring event: $e');
    }
  }

  /// Get all events for an exam submission
  Stream<List<ProctoringEvent>> getEventsForSubmission(
      String examSubmissionId) {
    return _eventsCollection
        .where('examSubmissionId', isEqualTo: examSubmissionId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) =>
              ProctoringEvent.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Get all events for an exam (for teacher dashboard)
  Stream<List<ProctoringEvent>> getEventsForExam(String examId) {
    return _eventsCollection
        .where('examId', isEqualTo: examId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) =>
              ProctoringEvent.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Get high-severity events for an exam
  Stream<List<ProctoringEvent>> getHighSeverityEvents(String examId) {
    return _eventsCollection
        .where('examId', isEqualTo: examId)
        .where('severity', whereIn: ['high', 'critical'])
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) =>
                  ProctoringEvent.fromMap(doc.data() as Map<String, dynamic>))
              .toList();
        });
  }

  /// Mark event as acknowledged by teacher
  Future<void> acknowledgeEvent(String eventId, String? teacherNotes) async {
    try {
      await _eventsCollection.doc(eventId).update({
        'acknowledged': true,
        'teacherNotes': teacherNotes,
      });
    } catch (e) {
      throw Exception('Failed to acknowledge event: $e');
    }
  }

  /// Start monitoring for an exam session
  Future<void> startMonitoring({
    required String examId,
    required String examSubmissionId,
    required ProctoringSetting settings,
  }) async {
    try {
      // Create proctoring session
      final sessionId = _sessionsCollection.doc().id;
      final session = ProctoringSession(
        id: sessionId,
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
      );

      // Save session to Firestore
      await _sessionsCollection.doc(sessionId).set(session.toMap());

      // Store in memory
      _activeSessions[examSubmissionId] = session;

      // Log exam started
      await logEvent(
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.examStarted,
        description: 'Student started exam',
        severity: ProctoringEventSeverity.low,
      );

      // Initialize counters
      _tabSwitchCounts[examSubmissionId] = 0;
      _suspiciousActivityCounts[examSubmissionId] = 0;

      // Start tab/window visibility monitoring
      if (settings.detectTabSwitch || settings.detectWindowSwitch) {
        _startVisibilityMonitoring(examId, examSubmissionId, settings);
      }

      // Start periodic snapshot monitoring (if webcam enabled)
      if (settings.requireWebcam && settings.continuousRecording) {
        _startSnapshotMonitoring(examId, examSubmissionId, settings);
      }

      // Start face detection monitoring (if enabled)
      if (settings.requireFaceDetection) {
        _startFaceDetectionMonitoring(examId, examSubmissionId, settings);
      }
    } catch (e) {
      throw Exception('Failed to start monitoring: $e');
    }
  }

  /// Get active session
  ProctoringSession? getActiveSession(String examSubmissionId) {
    return _activeSessions[examSubmissionId];
  }

  /// Get session from Firestore
  Future<ProctoringSession?> getSession(String sessionId) async {
    try {
      final doc = await _sessionsCollection.doc(sessionId).get();
      if (!doc.exists) return null;
      return ProctoringSession.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to get session: $e');
    }
  }

  /// Get session by exam ID and user ID
  Future<ProctoringSession?> getSessionByExamAndUser(
      String examId, String userId) async {
    try {
      final snapshot = await _sessionsCollection
          .where('examId', isEqualTo: examId)
          .where('userId', isEqualTo: userId)
          .orderBy('startTime', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      return ProctoringSession.fromMap(
          snapshot.docs.first.data() as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to get session by exam and user: $e');
    }
  }

  /// Update session in Firestore and memory
  Future<void> _updateSession(ProctoringSession session) async {
    try {
      await _sessionsCollection.doc(session.id).update(session.toMap());
      _activeSessions[session.examSubmissionId] = session;
    } catch (e) {
      throw Exception('Failed to update session: $e');
    }
  }

  /// Handle violation with automatic penalty
  Future<void> handleViolation({
    required String examId,
    required String examSubmissionId,
    required ProctoringEventType type,
    required String description,
    required ProctoringSetting settings,
    String? imageUrl,
    Map<String, dynamic>? metadata,
    ProctoringEventSeverity? severity,
  }) async {
    try {
      // Get active session
      final session = _activeSessions[examSubmissionId];
      if (session == null) {
        throw Exception('No active session found');
      }

      // Calculate penalty
      final penaltyPoints = settings.getPenaltyForViolation(type);

      // Create event
      final eventId = _eventsCollection.doc().id;
      final event = ProctoringEvent(
        id: eventId,
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: type,
        description: description,
        imageUrl: imageUrl,
        metadata: {
          ...?metadata,
          'penaltyPoints': penaltyPoints,
        },
        severity: severity ?? _getSeverityForType(type),
      );

      // Save event
      await _eventsCollection.doc(eventId).set(event.toMap());

      // Update session with violation and penalty
      final updatedSession = session.addViolation(event, penaltyPoints);

      // Check if max penalty reached
      if (updatedSession.totalPenaltyPoints >= settings.maxPenaltyPoints &&
          settings.terminateOnMaxPenalty) {
        final terminatedSession = updatedSession.terminate(
            'Maximum penalty points reached (${updatedSession.totalPenaltyPoints}/${settings.maxPenaltyPoints})');
        await _updateSession(terminatedSession);

        // Log termination
        await logEvent(
          examId: examId,
          studentId: _currentUserId,
          examSubmissionId: examSubmissionId,
          type: ProctoringEventType.suspiciousBehavior,
          description:
              'Exam terminated due to maximum penalty points: ${terminatedSession.totalPenaltyPoints}',
          severity: ProctoringEventSeverity.critical,
        );
      } else {
        await _updateSession(updatedSession);
      }
    } catch (e) {
      throw Exception('Failed to handle violation: $e');
    }
  }

  /// Get total penalty points for a session
  int getPenaltyPoints(String examSubmissionId) {
    final session = _activeSessions[examSubmissionId];
    return session?.totalPenaltyPoints ?? 0;
  }

  /// Check if session should be terminated
  bool shouldTerminateSession(
      String examSubmissionId, ProctoringSetting settings) {
    final session = _activeSessions[examSubmissionId];
    if (session == null) return false;

    return settings.terminateOnMaxPenalty &&
        session.totalPenaltyPoints >= settings.maxPenaltyPoints;
  }

  /// Get severity level based on event type
  ProctoringEventSeverity _getSeverityForType(ProctoringEventType type) {
    switch (type) {
      case ProctoringEventType.multipleFacesDetected:
      case ProctoringEventType.differentPersonDetected:
      case ProctoringEventType.screenshotAttempt:
        return ProctoringEventSeverity.critical;

      case ProctoringEventType.noFaceDetected:
      case ProctoringEventType.fullScreenExit:
      case ProctoringEventType.screenSharingDetected:
        return ProctoringEventSeverity.high;

      case ProctoringEventType.tabSwitch:
      case ProctoringEventType.windowSwitch:
      case ProctoringEventType.lookingAway:
      case ProctoringEventType.copyPasteAttempt:
        return ProctoringEventSeverity.medium;

      default:
        return ProctoringEventSeverity.low;
    }
  }

  /// Stop monitoring for an exam session
  Future<void> stopMonitoring(String examSubmissionId) async {
    try {
      // Get session and mark as completed
      final session = _activeSessions[examSubmissionId];
      if (session != null && session.isActive) {
        final completedSession = ProctoringSession(
          id: session.id,
          examId: session.examId,
          studentId: session.studentId,
          examSubmissionId: session.examSubmissionId,
          startTime: session.startTime,
          endTime: DateTime.now(),
          events: session.events,
          totalViolations: session.totalViolations,
          totalPenaltyPoints: session.totalPenaltyPoints,
          isActive: false,
          isTerminated: session.isTerminated,
          terminationReason: session.terminationReason,
          wsConnectionId: session.wsConnectionId,
          lastHeartbeat: session.lastHeartbeat,
          facePresent: session.facePresent,
          faceCount: session.faceCount,
          headYaw: session.headYaw,
          headPitch: session.headPitch,
          lastFaceDetection: session.lastFaceDetection,
          appInForeground: session.appInForeground,
          tabSwitchCount: session.tabSwitchCount,
          windowSwitchCount: session.windowSwitchCount,
          lastActivityCheck: session.lastActivityCheck,
        );

        await _updateSession(completedSession);
      }

      // Cancel all active subscriptions
      _activeMonitors[examSubmissionId]?.cancel();
      _activeMonitors.remove(examSubmissionId);

      // Clear counters and session
      _tabSwitchCounts.remove(examSubmissionId);
      _suspiciousActivityCounts.remove(examSubmissionId);
      _activeSessions.remove(examSubmissionId);
    } catch (e) {
      throw Exception('Failed to stop monitoring: $e');
    }
  }

  /// Handle tab switch detection
  Future<void> handleTabSwitch({
    required String examId,
    required String examSubmissionId,
    required ProctoringSetting settings,
  }) async {
    try {
      // Increment counter
      _tabSwitchCounts[examSubmissionId] =
          (_tabSwitchCounts[examSubmissionId] ?? 0) + 1;

      final count = _tabSwitchCounts[examSubmissionId]!;

      // Update session state
      final session = _activeSessions[examSubmissionId];
      if (session != null) {
        final updatedSession = session.updateAppState(
          appInForeground: false,
          tabSwitchCount: count,
        );
        await _updateSession(updatedSession);
      }

      // Determine severity
      ProctoringEventSeverity severity;
      if (count >= settings.maxTabSwitches) {
        severity = ProctoringEventSeverity.high;
      } else if (count >= settings.maxTabSwitches - 1) {
        severity = ProctoringEventSeverity.medium;
      } else {
        severity = ProctoringEventSeverity.low;
      }

      // Handle violation with penalty
      await handleViolation(
        examId: examId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.tabSwitch,
        description: 'Student switched tabs (count: $count)',
        settings: settings,
        metadata: {'count': count, 'maxAllowed': settings.maxTabSwitches},
        severity: severity,
      );

      // Check if should auto-submit
      if (settings.autoSubmitOnExcessiveSwitching &&
          count >= settings.maxTabSwitches) {
        await handleViolation(
          examId: examId,
          examSubmissionId: examSubmissionId,
          type: ProctoringEventType.suspiciousBehavior,
          description: 'Exam auto-submitted due to excessive tab switching',
          settings: settings,
          severity: ProctoringEventSeverity.critical,
        );
      }
    } catch (e) {
      throw Exception('Failed to handle tab switch: $e');
    }
  }

  /// Handle window switch detection
  Future<void> handleWindowSwitch({
    required String examId,
    required String examSubmissionId,
    required ProctoringSetting settings,
  }) async {
    try {
      await logEvent(
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.windowSwitch,
        description: 'Student switched windows',
        severity: ProctoringEventSeverity.medium,
      );
    } catch (e) {
      throw Exception('Failed to handle window switch: $e');
    }
  }

  /// Handle no face detected
  Future<void> handleNoFaceDetected({
    required String examId,
    required String examSubmissionId,
  }) async {
    try {
      await logEvent(
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.noFaceDetected,
        description: 'No face detected in webcam',
        severity: ProctoringEventSeverity.high,
      );
    } catch (e) {
      throw Exception('Failed to handle no face detected: $e');
    }
  }

  /// Handle multiple faces detected
  Future<void> handleMultipleFacesDetected({
    required String examId,
    required String examSubmissionId,
    required int faceCount,
    required ProctoringSetting settings,
  }) async {
    try {
      // Update session with face state
      final session = _activeSessions[examSubmissionId];
      if (session != null) {
        final updatedSession = session.updateFaceState(
          facePresent: true,
          faceCount: faceCount,
        );
        await _updateSession(updatedSession);
      }

      await handleViolation(
        examId: examId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.multipleFacesDetected,
        description: 'Multiple faces detected: $faceCount faces',
        settings: settings,
        metadata: {'faceCount': faceCount},
        severity: ProctoringEventSeverity.critical,
      );
    } catch (e) {
      throw Exception('Failed to handle multiple faces: $e');
    }
  }

  /// Handle screenshot attempt
  Future<void> handleScreenshotAttempt({
    required String examId,
    required String examSubmissionId,
  }) async {
    try {
      await logEvent(
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.screenshotAttempt,
        description: 'Student attempted to take screenshot',
        severity: ProctoringEventSeverity.high,
      );
    } catch (e) {
      throw Exception('Failed to handle screenshot attempt: $e');
    }
  }

  /// Handle copy/paste attempt
  Future<void> handleCopyPasteAttempt({
    required String examId,
    required String examSubmissionId,
  }) async {
    try {
      await logEvent(
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.copyPasteAttempt,
        description: 'Student attempted to copy/paste',
        severity: ProctoringEventSeverity.medium,
      );
    } catch (e) {
      throw Exception('Failed to handle copy/paste attempt: $e');
    }
  }

  /// Handle full screen exit
  Future<void> handleFullScreenExit({
    required String examId,
    required String examSubmissionId,
  }) async {
    try {
      await logEvent(
        examId: examId,
        studentId: _currentUserId,
        examSubmissionId: examSubmissionId,
        type: ProctoringEventType.fullScreenExit,
        description: 'Student exited full screen mode',
        severity: ProctoringEventSeverity.high,
      );
    } catch (e) {
      throw Exception('Failed to handle full screen exit: $e');
    }
  }

  /// Get tab switch count for submission
  int getTabSwitchCount(String examSubmissionId) {
    return _tabSwitchCounts[examSubmissionId] ?? 0;
  }

  /// Get suspicious activity count for submission
  int getSuspiciousActivityCount(String examSubmissionId) {
    return _suspiciousActivityCounts[examSubmissionId] ?? 0;
  }

  /// Check if should show warning
  bool shouldShowWarning(String examSubmissionId, ProctoringSetting settings) {
    final count = _suspiciousActivityCounts[examSubmissionId] ?? 0;
    return count >= settings.suspiciousActivityThreshold - 1;
  }

  /// Check if should auto-submit
  bool shouldAutoSubmit(String examSubmissionId, ProctoringSetting settings) {
    final tabSwitches = _tabSwitchCounts[examSubmissionId] ?? 0;
    return settings.autoSubmitOnExcessiveSwitching &&
        tabSwitches >= settings.maxTabSwitches;
  }

  /// Private: Start visibility monitoring
  void _startVisibilityMonitoring(
    String examId,
    String examSubmissionId,
    ProctoringSetting settings,
  ) {
    // This will be connected to WidgetsBindingObserver in the UI
    // The UI will call handleTabSwitch() when visibility changes
  }

  /// Private: Start snapshot monitoring
  void _startSnapshotMonitoring(
    String examId,
    String examSubmissionId,
    ProctoringSetting settings,
  ) {
    // Timer for periodic snapshots
    Timer.periodic(
      Duration(seconds: settings.snapshotIntervalSeconds),
      (timer) async {
        // Take snapshot (implemented in UI with camera controller)
        // This is a placeholder for the snapshot mechanism
      },
    );

    // Note: Timer reference could be stored in _activeMonitors if needed
  }

  /// Private: Start face detection monitoring
  void _startFaceDetectionMonitoring(
    String examId,
    String examSubmissionId,
    ProctoringSetting settings,
  ) {
    // Timer for periodic face detection
    Timer.periodic(
      Duration(seconds: settings.faceDetectionIntervalSeconds),
      (timer) async {
        // Perform face detection (implemented in UI with ML Kit)
        // This is a placeholder for the face detection mechanism
      },
    );

    // Note: Timer reference could be stored in _activeMonitors if needed
  }

  /// Get statistics for an exam
  Future<Map<String, dynamic>> getExamStatistics(String examId) async {
    try {
      final snapshot =
          await _eventsCollection.where('examId', isEqualTo: examId).get();

      final events = snapshot.docs
          .map((doc) =>
              ProctoringEvent.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Calculate statistics
      final totalEvents = events.length;
      final highSeverityEvents = events
          .where((e) =>
              e.severity == ProctoringEventSeverity.high ||
              e.severity == ProctoringEventSeverity.critical)
          .length;

      final eventsByType = <String, int>{};
      for (var event in events) {
        final type = event.type.toString().split('.').last;
        eventsByType[type] = (eventsByType[type] ?? 0) + 1;
      }

      final studentEvents = <String, int>{};
      for (var event in events) {
        studentEvents[event.studentId] =
            (studentEvents[event.studentId] ?? 0) + 1;
      }

      return {
        'totalEvents': totalEvents,
        'highSeverityEvents': highSeverityEvents,
        'eventsByType': eventsByType,
        'studentEvents': studentEvents,
        'mostActiveStudent': studentEvents.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key,
      };
    } catch (e) {
      throw Exception('Failed to get exam statistics: $e');
    }
  }

  /// Dispose service and clean up resources
  void dispose() {
    for (var monitor in _activeMonitors.values) {
      monitor.cancel();
    }
    _activeMonitors.clear();
    _tabSwitchCounts.clear();
    _suspiciousActivityCounts.clear();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Proctoring Settings Model
/// Defines security and monitoring settings for exams
class ProctoringSetting {
  final String id;
  final String examId;

  // Webcam monitoring
  final bool requireWebcam;
  final bool continuousRecording;
  final int snapshotIntervalSeconds; // Take snapshot every N seconds

  // Tab/Window detection
  final bool detectTabSwitch;
  final bool detectWindowSwitch;
  final int maxTabSwitches; // Maximum allowed before warning
  final bool autoSubmitOnExcessiveSwitching;

  // Face detection
  final bool requireFaceDetection;
  final bool verifyIdentity; // Compare with enrolled photo
  final bool detectMultipleFaces;
  final int faceDetectionIntervalSeconds;

  // Screen monitoring
  final bool preventScreenshots;
  final bool preventCopyPaste;
  final bool fullScreenRequired;
  final bool detectScreenSharing;

  // Audio monitoring
  final bool requireMicrophone;
  final bool detectAudioAnomalies; // Detect other voices

  // Suspicious activity detection
  final bool detectEyeMovement; // Looking away from screen
  final bool detectObjectsInFrame; // Phones, books, etc.
  final int suspiciousActivityThreshold; // Warnings before action

  // Time-based restrictions
  final bool enforceTimeLimit;
  final Duration? maxTimePerQuestion;
  final bool randomizeQuestions;

  // Session settings
  final bool requireRoomScan;
  final bool requireIdVerification;
  final List<String> allowedBrowsers; // Chrome, Firefox, etc.
  final bool blockVirtualMachines;

  // Notification settings
  final bool notifyTeacherOnSuspiciousActivity;
  final bool sendRealTimeAlerts;
  final List<String> teacherNotificationEmails;

  // Penalty system (score deductions)
  final bool enableAutomaticPenalties;
  final int penaltyPointsPerViolation; // Points deducted per violation
  final int maxPenaltyPoints; // Maximum total penalty
  final bool terminateOnMaxPenalty; // Auto-submit exam when max penalty reached
  final Map<String, int> customPenalties; // Custom penalties per violation type

  final DateTime createdAt;
  final DateTime updatedAt;

  ProctoringSetting({
    required this.id,
    required this.examId,
    this.requireWebcam = true,
    this.continuousRecording = false,
    this.snapshotIntervalSeconds = 30,
    this.detectTabSwitch = true,
    this.detectWindowSwitch = true,
    this.maxTabSwitches = 3,
    this.autoSubmitOnExcessiveSwitching = false,
    this.requireFaceDetection = false,
    this.verifyIdentity = false,
    this.detectMultipleFaces = true,
    this.faceDetectionIntervalSeconds = 10,
    this.preventScreenshots = true,
    this.preventCopyPaste = false,
    this.fullScreenRequired = true,
    this.detectScreenSharing = false,
    this.requireMicrophone = false,
    this.detectAudioAnomalies = false,
    this.detectEyeMovement = false,
    this.detectObjectsInFrame = false,
    this.suspiciousActivityThreshold = 5,
    this.enforceTimeLimit = false,
    this.maxTimePerQuestion,
    this.randomizeQuestions = false,
    this.requireRoomScan = false,
    this.requireIdVerification = false,
    this.allowedBrowsers = const ['chrome', 'firefox', 'safari', 'edge'],
    this.blockVirtualMachines = false,
    this.notifyTeacherOnSuspiciousActivity = true,
    this.sendRealTimeAlerts = false,
    this.teacherNotificationEmails = const [],
    this.enableAutomaticPenalties = true,
    this.penaltyPointsPerViolation = 10,
    this.maxPenaltyPoints = 50,
    this.terminateOnMaxPenalty = false,
    this.customPenalties = const {},
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Create from Firestore document
  factory ProctoringSetting.fromMap(Map<String, dynamic> map) {
    return ProctoringSetting(
      id: map['id'] ?? '',
      examId: map['examId'] ?? '',
      requireWebcam: map['requireWebcam'] ?? true,
      continuousRecording: map['continuousRecording'] ?? false,
      snapshotIntervalSeconds: map['snapshotIntervalSeconds'] ?? 30,
      detectTabSwitch: map['detectTabSwitch'] ?? true,
      detectWindowSwitch: map['detectWindowSwitch'] ?? true,
      maxTabSwitches: map['maxTabSwitches'] ?? 3,
      autoSubmitOnExcessiveSwitching:
          map['autoSubmitOnExcessiveSwitching'] ?? false,
      requireFaceDetection: map['requireFaceDetection'] ?? false,
      verifyIdentity: map['verifyIdentity'] ?? false,
      detectMultipleFaces: map['detectMultipleFaces'] ?? true,
      faceDetectionIntervalSeconds: map['faceDetectionIntervalSeconds'] ?? 10,
      preventScreenshots: map['preventScreenshots'] ?? true,
      preventCopyPaste: map['preventCopyPaste'] ?? false,
      fullScreenRequired: map['fullScreenRequired'] ?? true,
      detectScreenSharing: map['detectScreenSharing'] ?? false,
      requireMicrophone: map['requireMicrophone'] ?? false,
      detectAudioAnomalies: map['detectAudioAnomalies'] ?? false,
      detectEyeMovement: map['detectEyeMovement'] ?? false,
      detectObjectsInFrame: map['detectObjectsInFrame'] ?? false,
      suspiciousActivityThreshold: map['suspiciousActivityThreshold'] ?? 5,
      enforceTimeLimit: map['enforceTimeLimit'] ?? false,
      maxTimePerQuestion: map['maxTimePerQuestion'] != null
          ? Duration(seconds: map['maxTimePerQuestion'])
          : null,
      randomizeQuestions: map['randomizeQuestions'] ?? false,
      requireRoomScan: map['requireRoomScan'] ?? false,
      requireIdVerification: map['requireIdVerification'] ?? false,
      allowedBrowsers: List<String>.from(
          map['allowedBrowsers'] ?? ['chrome', 'firefox', 'safari', 'edge']),
      blockVirtualMachines: map['blockVirtualMachines'] ?? false,
      notifyTeacherOnSuspiciousActivity:
          map['notifyTeacherOnSuspiciousActivity'] ?? true,
      sendRealTimeAlerts: map['sendRealTimeAlerts'] ?? false,
      teacherNotificationEmails:
          List<String>.from(map['teacherNotificationEmails'] ?? []),
      enableAutomaticPenalties: map['enableAutomaticPenalties'] ?? true,
      penaltyPointsPerViolation: map['penaltyPointsPerViolation'] ?? 10,
      maxPenaltyPoints: map['maxPenaltyPoints'] ?? 50,
      terminateOnMaxPenalty: map['terminateOnMaxPenalty'] ?? false,
      customPenalties: map['customPenalties'] != null
          ? Map<String, int>.from(map['customPenalties'])
          : {},
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'examId': examId,
      'requireWebcam': requireWebcam,
      'continuousRecording': continuousRecording,
      'snapshotIntervalSeconds': snapshotIntervalSeconds,
      'detectTabSwitch': detectTabSwitch,
      'detectWindowSwitch': detectWindowSwitch,
      'maxTabSwitches': maxTabSwitches,
      'autoSubmitOnExcessiveSwitching': autoSubmitOnExcessiveSwitching,
      'requireFaceDetection': requireFaceDetection,
      'verifyIdentity': verifyIdentity,
      'detectMultipleFaces': detectMultipleFaces,
      'faceDetectionIntervalSeconds': faceDetectionIntervalSeconds,
      'preventScreenshots': preventScreenshots,
      'preventCopyPaste': preventCopyPaste,
      'fullScreenRequired': fullScreenRequired,
      'detectScreenSharing': detectScreenSharing,
      'requireMicrophone': requireMicrophone,
      'detectAudioAnomalies': detectAudioAnomalies,
      'detectEyeMovement': detectEyeMovement,
      'detectObjectsInFrame': detectObjectsInFrame,
      'suspiciousActivityThreshold': suspiciousActivityThreshold,
      'enforceTimeLimit': enforceTimeLimit,
      'maxTimePerQuestion': maxTimePerQuestion?.inSeconds,
      'randomizeQuestions': randomizeQuestions,
      'requireRoomScan': requireRoomScan,
      'requireIdVerification': requireIdVerification,
      'allowedBrowsers': allowedBrowsers,
      'blockVirtualMachines': blockVirtualMachines,
      'notifyTeacherOnSuspiciousActivity': notifyTeacherOnSuspiciousActivity,
      'sendRealTimeAlerts': sendRealTimeAlerts,
      'teacherNotificationEmails': teacherNotificationEmails,
      'enableAutomaticPenalties': enableAutomaticPenalties,
      'penaltyPointsPerViolation': penaltyPointsPerViolation,
      'maxPenaltyPoints': maxPenaltyPoints,
      'terminateOnMaxPenalty': terminateOnMaxPenalty,
      'customPenalties': customPenalties,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  ProctoringSetting copyWith({
    String? id,
    String? examId,
    bool? requireWebcam,
    bool? continuousRecording,
    int? snapshotIntervalSeconds,
    bool? detectTabSwitch,
    bool? detectWindowSwitch,
    int? maxTabSwitches,
    bool? autoSubmitOnExcessiveSwitching,
    bool? requireFaceDetection,
    bool? verifyIdentity,
    bool? detectMultipleFaces,
    int? faceDetectionIntervalSeconds,
    bool? preventScreenshots,
    bool? preventCopyPaste,
    bool? fullScreenRequired,
    bool? detectScreenSharing,
    bool? requireMicrophone,
    bool? detectAudioAnomalies,
    bool? detectEyeMovement,
    bool? detectObjectsInFrame,
    int? suspiciousActivityThreshold,
    bool? enforceTimeLimit,
    Duration? maxTimePerQuestion,
    bool? randomizeQuestions,
    bool? requireRoomScan,
    bool? requireIdVerification,
    List<String>? allowedBrowsers,
    bool? blockVirtualMachines,
    bool? notifyTeacherOnSuspiciousActivity,
    bool? sendRealTimeAlerts,
    List<String>? teacherNotificationEmails,
    bool? enableAutomaticPenalties,
    int? penaltyPointsPerViolation,
    int? maxPenaltyPoints,
    bool? terminateOnMaxPenalty,
    Map<String, int>? customPenalties,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProctoringSetting(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      requireWebcam: requireWebcam ?? this.requireWebcam,
      continuousRecording: continuousRecording ?? this.continuousRecording,
      snapshotIntervalSeconds:
          snapshotIntervalSeconds ?? this.snapshotIntervalSeconds,
      detectTabSwitch: detectTabSwitch ?? this.detectTabSwitch,
      detectWindowSwitch: detectWindowSwitch ?? this.detectWindowSwitch,
      maxTabSwitches: maxTabSwitches ?? this.maxTabSwitches,
      autoSubmitOnExcessiveSwitching:
          autoSubmitOnExcessiveSwitching ?? this.autoSubmitOnExcessiveSwitching,
      requireFaceDetection: requireFaceDetection ?? this.requireFaceDetection,
      verifyIdentity: verifyIdentity ?? this.verifyIdentity,
      detectMultipleFaces: detectMultipleFaces ?? this.detectMultipleFaces,
      faceDetectionIntervalSeconds:
          faceDetectionIntervalSeconds ?? this.faceDetectionIntervalSeconds,
      preventScreenshots: preventScreenshots ?? this.preventScreenshots,
      preventCopyPaste: preventCopyPaste ?? this.preventCopyPaste,
      fullScreenRequired: fullScreenRequired ?? this.fullScreenRequired,
      detectScreenSharing: detectScreenSharing ?? this.detectScreenSharing,
      requireMicrophone: requireMicrophone ?? this.requireMicrophone,
      detectAudioAnomalies: detectAudioAnomalies ?? this.detectAudioAnomalies,
      detectEyeMovement: detectEyeMovement ?? this.detectEyeMovement,
      detectObjectsInFrame: detectObjectsInFrame ?? this.detectObjectsInFrame,
      suspiciousActivityThreshold:
          suspiciousActivityThreshold ?? this.suspiciousActivityThreshold,
      enforceTimeLimit: enforceTimeLimit ?? this.enforceTimeLimit,
      maxTimePerQuestion: maxTimePerQuestion ?? this.maxTimePerQuestion,
      randomizeQuestions: randomizeQuestions ?? this.randomizeQuestions,
      requireRoomScan: requireRoomScan ?? this.requireRoomScan,
      requireIdVerification:
          requireIdVerification ?? this.requireIdVerification,
      allowedBrowsers: allowedBrowsers ?? this.allowedBrowsers,
      blockVirtualMachines: blockVirtualMachines ?? this.blockVirtualMachines,
      notifyTeacherOnSuspiciousActivity: notifyTeacherOnSuspiciousActivity ??
          this.notifyTeacherOnSuspiciousActivity,
      sendRealTimeAlerts: sendRealTimeAlerts ?? this.sendRealTimeAlerts,
      teacherNotificationEmails:
          teacherNotificationEmails ?? this.teacherNotificationEmails,
      enableAutomaticPenalties:
          enableAutomaticPenalties ?? this.enableAutomaticPenalties,
      penaltyPointsPerViolation:
          penaltyPointsPerViolation ?? this.penaltyPointsPerViolation,
      maxPenaltyPoints: maxPenaltyPoints ?? this.maxPenaltyPoints,
      terminateOnMaxPenalty:
          terminateOnMaxPenalty ?? this.terminateOnMaxPenalty,
      customPenalties: customPenalties ?? this.customPenalties,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get security level description
  String get securityLevel {
    int score = 0;
    if (requireWebcam) score += 2;
    if (continuousRecording) score += 3;
    if (detectTabSwitch) score += 2;
    if (detectWindowSwitch) score += 2;
    if (requireFaceDetection) score += 3;
    if (verifyIdentity) score += 4;
    if (detectMultipleFaces) score += 3;
    if (preventScreenshots) score += 1;
    if (fullScreenRequired) score += 2;
    if (requireIdVerification) score += 3;
    if (requireRoomScan) score += 2;

    if (score >= 20) return 'Maximum Security';
    if (score >= 15) return 'High Security';
    if (score >= 10) return 'Medium Security';
    if (score >= 5) return 'Low Security';
    return 'Minimal Security';
  }

  /// Get enabled features count
  int get enabledFeaturesCount {
    int count = 0;
    if (requireWebcam) count++;
    if (continuousRecording) count++;
    if (detectTabSwitch) count++;
    if (detectWindowSwitch) count++;
    if (requireFaceDetection) count++;
    if (verifyIdentity) count++;
    if (detectMultipleFaces) count++;
    if (preventScreenshots) count++;
    if (preventCopyPaste) count++;
    if (fullScreenRequired) count++;
    if (detectScreenSharing) count++;
    if (requireMicrophone) count++;
    if (detectAudioAnomalies) count++;
    if (detectEyeMovement) count++;
    if (detectObjectsInFrame) count++;
    if (enforceTimeLimit) count++;
    if (randomizeQuestions) count++;
    if (requireRoomScan) count++;
    if (requireIdVerification) count++;
    if (blockVirtualMachines) count++;
    return count;
  }

  /// Validate settings
  String? validate() {
    if (examId.trim().isEmpty) {
      return 'Exam ID is required';
    }
    if (snapshotIntervalSeconds < 5) {
      return 'Snapshot interval must be at least 5 seconds';
    }
    if (snapshotIntervalSeconds > 300) {
      return 'Snapshot interval must be less than 5 minutes';
    }
    if (maxTabSwitches < 0) {
      return 'Max tab switches cannot be negative';
    }
    if (faceDetectionIntervalSeconds < 5) {
      return 'Face detection interval must be at least 5 seconds';
    }
    if (suspiciousActivityThreshold < 1) {
      return 'Suspicious activity threshold must be at least 1';
    }
    if (requireFaceDetection && !requireWebcam) {
      return 'Webcam is required for face detection';
    }
    if (verifyIdentity && !requireFaceDetection) {
      return 'Face detection is required for identity verification';
    }
    if (continuousRecording && !requireWebcam) {
      return 'Webcam is required for continuous recording';
    }
    if (detectAudioAnomalies && !requireMicrophone) {
      return 'Microphone is required for audio anomaly detection';
    }
    if (penaltyPointsPerViolation < 0) {
      return 'Penalty points cannot be negative';
    }
    if (maxPenaltyPoints < penaltyPointsPerViolation) {
      return 'Max penalty must be greater than or equal to penalty per violation';
    }
    return null;
  }

  /// Get penalty points for a specific violation type
  int getPenaltyForViolation(ProctoringEventType type) {
    if (!enableAutomaticPenalties) return 0;

    // Check if custom penalty is defined
    final typeKey = type.toString().split('.').last;
    if (customPenalties.containsKey(typeKey)) {
      return customPenalties[typeKey]!;
    }

    // Use default penalty
    return penaltyPointsPerViolation;
  }

  @override
  String toString() {
    return 'ProctoringSetting(id: $id, examId: $examId, securityLevel: $securityLevel, enabledFeatures: $enabledFeaturesCount)';
  }
}

/// Proctoring Event Model
/// Records suspicious activities and monitoring events
class ProctoringEvent {
  final String id;
  final String examId;
  final String studentId;
  final String examSubmissionId;
  final ProctoringEventType type;
  final String description;
  final String? imageUrl; // Snapshot if available
  final Map<String, dynamic>? metadata; // Additional data
  final ProctoringEventSeverity severity;
  final DateTime timestamp;
  final bool acknowledged; // Teacher acknowledged
  final String? teacherNotes;

  ProctoringEvent({
    required this.id,
    required this.examId,
    required this.studentId,
    required this.examSubmissionId,
    required this.type,
    required this.description,
    this.imageUrl,
    this.metadata,
    required this.severity,
    DateTime? timestamp,
    this.acknowledged = false,
    this.teacherNotes,
  }) : timestamp = timestamp ?? DateTime.now();

  factory ProctoringEvent.fromMap(Map<String, dynamic> map) {
    return ProctoringEvent(
      id: map['id'] ?? '',
      examId: map['examId'] ?? '',
      studentId: map['studentId'] ?? '',
      examSubmissionId: map['examSubmissionId'] ?? '',
      type: ProctoringEventType.values.firstWhere(
        (e) => e.toString() == 'ProctoringEventType.${map['type']}',
        orElse: () => ProctoringEventType.other,
      ),
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'],
      metadata: map['metadata'] != null
          ? Map<String, dynamic>.from(map['metadata'])
          : null,
      severity: ProctoringEventSeverity.values.firstWhere(
        (e) => e.toString() == 'ProctoringEventSeverity.${map['severity']}',
        orElse: () => ProctoringEventSeverity.low,
      ),
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      acknowledged: map['acknowledged'] ?? false,
      teacherNotes: map['teacherNotes'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'examId': examId,
      'studentId': studentId,
      'examSubmissionId': examSubmissionId,
      'type': type.toString().split('.').last,
      'description': description,
      'imageUrl': imageUrl,
      'metadata': metadata,
      'severity': severity.toString().split('.').last,
      'timestamp': Timestamp.fromDate(timestamp),
      'acknowledged': acknowledged,
      'teacherNotes': teacherNotes,
    };
  }

  ProctoringEvent copyWith({
    String? id,
    String? examId,
    String? studentId,
    String? examSubmissionId,
    ProctoringEventType? type,
    String? description,
    String? imageUrl,
    Map<String, dynamic>? metadata,
    ProctoringEventSeverity? severity,
    DateTime? timestamp,
    bool? acknowledged,
    String? teacherNotes,
  }) {
    return ProctoringEvent(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      studentId: studentId ?? this.studentId,
      examSubmissionId: examSubmissionId ?? this.examSubmissionId,
      type: type ?? this.type,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      metadata: metadata ?? this.metadata,
      severity: severity ?? this.severity,
      timestamp: timestamp ?? this.timestamp,
      acknowledged: acknowledged ?? this.acknowledged,
      teacherNotes: teacherNotes ?? this.teacherNotes,
    );
  }
}

/// Types of proctoring events
enum ProctoringEventType {
  tabSwitch,
  windowSwitch,
  noFaceDetected,
  multipleFacesDetected,
  differentPersonDetected,
  lookingAway,
  objectDetected,
  audioAnomaly,
  screenshotAttempt,
  copyPasteAttempt,
  fullScreenExit,
  screenSharingDetected,
  suspiciousBehavior,
  examStarted,
  examCompleted,
  other,
}

/// Severity levels for proctoring events
enum ProctoringEventSeverity {
  low,
  medium,
  high,
  critical,
}

/// Proctoring Session Model
/// Tracks active monitoring session with real-time violations and penalties
class ProctoringSession {
  final String id;
  final String examId;
  final String studentId;
  final String examSubmissionId;
  final DateTime startTime;
  DateTime? endTime;

  // Violation tracking
  final List<ProctoringEvent> events;
  int totalViolations;
  int totalPenaltyPoints;

  // Session state
  bool isActive;
  bool isTerminated;
  String? terminationReason;

  // WebSocket connection
  String? wsConnectionId;
  DateTime? lastHeartbeat;

  // Face detection state
  bool facePresent;
  int faceCount;
  double? headYaw; // Left-right rotation
  double? headPitch; // Up-down rotation
  DateTime? lastFaceDetection;

  // Activity state
  bool appInForeground;
  int tabSwitchCount;
  int windowSwitchCount;
  DateTime? lastActivityCheck;

  ProctoringSession({
    required this.id,
    required this.examId,
    required this.studentId,
    required this.examSubmissionId,
    DateTime? startTime,
    this.endTime,
    List<ProctoringEvent>? events,
    this.totalViolations = 0,
    this.totalPenaltyPoints = 0,
    this.isActive = true,
    this.isTerminated = false,
    this.terminationReason,
    this.wsConnectionId,
    this.lastHeartbeat,
    this.facePresent = false,
    this.faceCount = 0,
    this.headYaw,
    this.headPitch,
    this.lastFaceDetection,
    this.appInForeground = true,
    this.tabSwitchCount = 0,
    this.windowSwitchCount = 0,
    this.lastActivityCheck,
  })  : startTime = startTime ?? DateTime.now(),
        events = events ?? [];

  factory ProctoringSession.fromMap(Map<String, dynamic> map) {
    return ProctoringSession(
      id: map['id'] ?? '',
      examId: map['examId'] ?? '',
      studentId: map['studentId'] ?? '',
      examSubmissionId: map['examSubmissionId'] ?? '',
      startTime: (map['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (map['endTime'] as Timestamp?)?.toDate(),
      events: (map['events'] as List<dynamic>?)
              ?.map((e) => ProctoringEvent.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      totalViolations: map['totalViolations'] ?? 0,
      totalPenaltyPoints: map['totalPenaltyPoints'] ?? 0,
      isActive: map['isActive'] ?? true,
      isTerminated: map['isTerminated'] ?? false,
      terminationReason: map['terminationReason'],
      wsConnectionId: map['wsConnectionId'],
      lastHeartbeat: (map['lastHeartbeat'] as Timestamp?)?.toDate(),
      facePresent: map['facePresent'] ?? false,
      faceCount: map['faceCount'] ?? 0,
      headYaw: map['headYaw']?.toDouble(),
      headPitch: map['headPitch']?.toDouble(),
      lastFaceDetection: (map['lastFaceDetection'] as Timestamp?)?.toDate(),
      appInForeground: map['appInForeground'] ?? true,
      tabSwitchCount: map['tabSwitchCount'] ?? 0,
      windowSwitchCount: map['windowSwitchCount'] ?? 0,
      lastActivityCheck: (map['lastActivityCheck'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'examId': examId,
      'studentId': studentId,
      'examSubmissionId': examSubmissionId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'events': events.map((e) => e.toMap()).toList(),
      'totalViolations': totalViolations,
      'totalPenaltyPoints': totalPenaltyPoints,
      'isActive': isActive,
      'isTerminated': isTerminated,
      'terminationReason': terminationReason,
      'wsConnectionId': wsConnectionId,
      'lastHeartbeat':
          lastHeartbeat != null ? Timestamp.fromDate(lastHeartbeat!) : null,
      'facePresent': facePresent,
      'faceCount': faceCount,
      'headYaw': headYaw,
      'headPitch': headPitch,
      'lastFaceDetection': lastFaceDetection != null
          ? Timestamp.fromDate(lastFaceDetection!)
          : null,
      'appInForeground': appInForeground,
      'tabSwitchCount': tabSwitchCount,
      'windowSwitchCount': windowSwitchCount,
      'lastActivityCheck': lastActivityCheck != null
          ? Timestamp.fromDate(lastActivityCheck!)
          : null,
    };
  }

  /// Add a violation event and apply penalty
  ProctoringSession addViolation(
    ProctoringEvent event,
    int penaltyPoints,
  ) {
    final updatedEvents = List<ProctoringEvent>.from(events)..add(event);
    return ProctoringSession(
      id: id,
      examId: examId,
      studentId: studentId,
      examSubmissionId: examSubmissionId,
      startTime: startTime,
      endTime: endTime,
      events: updatedEvents,
      totalViolations: totalViolations + 1,
      totalPenaltyPoints: totalPenaltyPoints + penaltyPoints,
      isActive: isActive,
      isTerminated: isTerminated,
      terminationReason: terminationReason,
      wsConnectionId: wsConnectionId,
      lastHeartbeat: lastHeartbeat,
      facePresent: facePresent,
      faceCount: faceCount,
      headYaw: headYaw,
      headPitch: headPitch,
      lastFaceDetection: lastFaceDetection,
      appInForeground: appInForeground,
      tabSwitchCount: tabSwitchCount,
      windowSwitchCount: windowSwitchCount,
      lastActivityCheck: lastActivityCheck,
    );
  }

  /// Update face detection state
  ProctoringSession updateFaceState({
    required bool facePresent,
    required int faceCount,
    double? headYaw,
    double? headPitch,
  }) {
    return ProctoringSession(
      id: id,
      examId: examId,
      studentId: studentId,
      examSubmissionId: examSubmissionId,
      startTime: startTime,
      endTime: endTime,
      events: events,
      totalViolations: totalViolations,
      totalPenaltyPoints: totalPenaltyPoints,
      isActive: isActive,
      isTerminated: isTerminated,
      terminationReason: terminationReason,
      wsConnectionId: wsConnectionId,
      lastHeartbeat: lastHeartbeat,
      facePresent: facePresent,
      faceCount: faceCount,
      headYaw: headYaw,
      headPitch: headPitch,
      lastFaceDetection: DateTime.now(),
      appInForeground: appInForeground,
      tabSwitchCount: tabSwitchCount,
      windowSwitchCount: windowSwitchCount,
      lastActivityCheck: lastActivityCheck,
    );
  }

  /// Update app state (foreground/background)
  ProctoringSession updateAppState({
    required bool appInForeground,
    int? tabSwitchCount,
    int? windowSwitchCount,
  }) {
    return ProctoringSession(
      id: id,
      examId: examId,
      studentId: studentId,
      examSubmissionId: examSubmissionId,
      startTime: startTime,
      endTime: endTime,
      events: events,
      totalViolations: totalViolations,
      totalPenaltyPoints: totalPenaltyPoints,
      isActive: isActive,
      isTerminated: isTerminated,
      terminationReason: terminationReason,
      wsConnectionId: wsConnectionId,
      lastHeartbeat: lastHeartbeat,
      facePresent: facePresent,
      faceCount: faceCount,
      headYaw: headYaw,
      headPitch: headPitch,
      lastFaceDetection: lastFaceDetection,
      appInForeground: appInForeground,
      tabSwitchCount: tabSwitchCount ?? this.tabSwitchCount,
      windowSwitchCount: windowSwitchCount ?? this.windowSwitchCount,
      lastActivityCheck: DateTime.now(),
    );
  }

  /// Terminate session
  ProctoringSession terminate(String reason) {
    return ProctoringSession(
      id: id,
      examId: examId,
      studentId: studentId,
      examSubmissionId: examSubmissionId,
      startTime: startTime,
      endTime: DateTime.now(),
      events: events,
      totalViolations: totalViolations,
      totalPenaltyPoints: totalPenaltyPoints,
      isActive: false,
      isTerminated: true,
      terminationReason: reason,
      wsConnectionId: wsConnectionId,
      lastHeartbeat: lastHeartbeat,
      facePresent: facePresent,
      faceCount: faceCount,
      headYaw: headYaw,
      headPitch: headPitch,
      lastFaceDetection: lastFaceDetection,
      appInForeground: appInForeground,
      tabSwitchCount: tabSwitchCount,
      windowSwitchCount: windowSwitchCount,
      lastActivityCheck: lastActivityCheck,
    );
  }

  /// Get session duration
  Duration get duration {
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }

  /// Check if looking away (based on head pose)
  bool get isLookingAway {
    if (headYaw == null || headPitch == null) return false;
    // Threshold: looking away if yaw > 30° or pitch > 30°
    return (headYaw!.abs() > 30) || (headPitch!.abs() > 30);
  }

  /// Check if session should be terminated due to severe violations
  bool shouldTerminate() {
    return totalPenaltyPoints >= 30 || // 3+ major violations (10 points each)
        isTerminated ||
        (events
                .where(
                    (e) => e.type == ProctoringEventType.multipleFacesDetected)
                .length >=
            2) ||
        (events
                .where((e) => e.type == ProctoringEventType.noFaceDetected)
                .length >=
            5);
  }

  /// Get violation summary for reporting
  String getViolationSummary() {
    if (events.isEmpty) {
      return 'No violations detected';
    }

    final summary = StringBuffer();
    summary.writeln('Total Violations: $totalViolations');
    summary.writeln('Total Penalty: -$totalPenaltyPoints points');
    summary.writeln('\nRecent Events:');

    final recentEvents = events.take(10);
    for (var event in recentEvents) {
      final type = event.type.toString().split('.').last;
      summary.writeln('  • $type at ${event.timestamp.toLocal()}');
    }

    return summary.toString();
  }
}

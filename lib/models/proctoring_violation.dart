enum ViolationType {
  noFaceDetected,
  multipleFaces,
  lookingAway,
  suspiciousObject,
  suspiciousPose,
  eyeTrackingLost,
  keyboardMonitoring,
  screenRecording,
  appSwitch,
  timeAway,
}

enum ViolationSeverity {
  low,
  medium,
  high,
  critical,
}

class ProctoringViolation {

  ProctoringViolation({
    required this.type,
    required this.severity,
    required this.description,
    required this.timestamp,
    required this.confidence,
    this.metadata = const {},
  }) : id = DateTime.now().millisecondsSinceEpoch.toString();

  factory ProctoringViolation.fromMap(Map<String, dynamic> map) {
    return ProctoringViolation(
      type: ViolationType.values.firstWhere(
        (type) => type.toString().split('.').last == map['type'],
        orElse: () => ViolationType.noFaceDetected,
      ),
      severity: ViolationSeverity.values.firstWhere(
        (severity) => severity.toString().split('.').last == map['severity'],
        orElse: () => ViolationSeverity.medium,
      ),
      description: map['description'] ?? '',
      timestamp: DateTime.parse(map['timestamp']),
      confidence: map['confidence']?.toDouble() ?? 0.0,
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }
  final String id;
  final ViolationType type;
  final ViolationSeverity severity;
  final String description;
  final DateTime timestamp;
  final double confidence;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'severity': severity.toString().split('.').last,
      'description': description,
      'timestamp': timestamp.toIso8601String(),
      'confidence': confidence,
      'metadata': metadata,
    };
  }

  String get severityColor {
    switch (severity) {
      case ViolationSeverity.low:
        return 'green';
      case ViolationSeverity.medium:
        return 'yellow';
      case ViolationSeverity.high:
        return 'orange';
      case ViolationSeverity.critical:
        return 'red';
    }
  }

  String get severityText {
    switch (severity) {
      case ViolationSeverity.low:
        return 'Low';
      case ViolationSeverity.medium:
        return 'Medium';
      case ViolationSeverity.high:
        return 'High';
      case ViolationSeverity.critical:
        return 'Critical';
    }
  }

  String get typeText {
    switch (type) {
      case ViolationType.noFaceDetected:
        return 'No Face Detected';
      case ViolationType.multipleFaces:
        return 'Multiple Faces';
      case ViolationType.lookingAway:
        return 'Looking Away';
      case ViolationType.suspiciousObject:
        return 'Suspicious Object';
      case ViolationType.suspiciousPose:
        return 'Suspicious Pose';
      case ViolationType.eyeTrackingLost:
        return 'Eye Tracking Lost';
      case ViolationType.keyboardMonitoring:
        return 'Keyboard Activity';
      case ViolationType.screenRecording:
        return 'Screen Recording';
      case ViolationType.appSwitch:
        return 'App Switch';
      case ViolationType.timeAway:
        return 'Time Away';
    }
  }
}


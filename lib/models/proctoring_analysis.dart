import 'package:cloud_firestore/cloud_firestore.dart';

enum ProctoringStatus {
  normal,
  noFaceDetected,
  multipleFaces,
  lookingAway,
  eyesClosed,
  facePosition,
  unusualMovement,
  faceOccluded,
  suspiciousPosition,
  cameraNotReady,
  error,
}

class ProctoringAnalysis {

  ProctoringAnalysis({
    required this.status,
    required this.suspiciousActivities,
    required this.faceCount,
    required this.faceDetected,
    required this.confidence,
    required this.timestamp,
  });

  factory ProctoringAnalysis.fromMap(Map<String, dynamic> map) {
    return ProctoringAnalysis(
      status: ProctoringStatus.values.firstWhere(
        (e) => e.toString().split('.').last == map['status'],
        orElse: () => ProctoringStatus.normal,
      ),
      suspiciousActivities: List<String>.from(map['suspiciousActivities'] ?? []),
      faceCount: map['faceCount'] ?? 0,
      faceDetected: map['faceDetected'] ?? false,
      confidence: (map['confidence'] ?? 0.0).toDouble(),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
  final ProctoringStatus status;
  final List<String> suspiciousActivities;
  final int faceCount;
  final bool faceDetected;
  final double confidence;
  final DateTime timestamp;

  Map<String, dynamic> toMap() {
    return {
      'status': status.toString().split('.').last,
      'suspiciousActivities': suspiciousActivities,
      'faceCount': faceCount,
      'faceDetected': faceDetected,
      'confidence': confidence,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  ProctoringAnalysis copyWith({
    ProctoringStatus? status,
    List<String>? suspiciousActivities,
    int? faceCount,
    bool? faceDetected,
    double? confidence,
    DateTime? timestamp,
  }) {
    return ProctoringAnalysis(
      status: status ?? this.status,
      suspiciousActivities: suspiciousActivities ?? this.suspiciousActivities,
      faceCount: faceCount ?? this.faceCount,
      faceDetected: faceDetected ?? this.faceDetected,
      confidence: confidence ?? this.confidence,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

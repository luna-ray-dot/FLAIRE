import 'package:cloud_firestore/cloud_firestore.dart';

class SecurityEvent {

  SecurityEvent({
    required this.id,
    required this.userId,
    required this.eventType,
    required this.details,
    required this.timestamp,
    this.ipAddress,
    this.userAgent,
    this.metadata,
  });

  factory SecurityEvent.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return SecurityEvent(
      id: doc.id,
      userId: data['userId'] ?? '',
      eventType: SecurityEventType.values.firstWhere(
        (type) => type.toString().split('.').last == data['eventType'],
        orElse: () => SecurityEventType.unknown,
      ),
      details: data['details'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      ipAddress: data['ipAddress'],
      userAgent: data['userAgent'],
      metadata: data['metadata'] != null ? Map<String, dynamic>.from(data['metadata']) : null,
    );
  }
  final String id;
  final String userId;
  final SecurityEventType eventType;
  final String details;
  final DateTime timestamp;
  final String? ipAddress;
  final String? userAgent;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'eventType': eventType.toString().split('.').last,
      'details': details,
      'timestamp': Timestamp.fromDate(timestamp),
      'ipAddress': ipAddress,
      'userAgent': userAgent,
      'metadata': metadata,
    };
  }

  String get severity {
    switch (eventType) {
      case SecurityEventType.loginSuccess:
      case SecurityEventType.emailVerificationSent:
      case SecurityEventType.profileUpdated:
        return 'low';
      case SecurityEventType.accountCreated:
      case SecurityEventType.logout:
      case SecurityEventType.securitySettingsChanged:
        return 'medium';
      case SecurityEventType.loginFailed:
      case SecurityEventType.passwordResetRequested:
        return 'high';
      case SecurityEventType.unknown:
        return 'critical';
    }
  }

  String get description {
    switch (eventType) {
      case SecurityEventType.accountCreated:
        return 'New account created';
      case SecurityEventType.loginSuccess:
        return 'Successful login';
      case SecurityEventType.loginFailed:
        return 'Failed login attempt';
      case SecurityEventType.logout:
        return 'User logged out';
      case SecurityEventType.passwordResetRequested:
        return 'Password reset requested';
      case SecurityEventType.emailVerificationSent:
        return 'Email verification sent';
      case SecurityEventType.profileUpdated:
        return 'Profile updated';
      case SecurityEventType.securitySettingsChanged:
        return 'Security settings changed';
      case SecurityEventType.unknown:
        return 'Unknown security event';
    }
  }
}

enum SecurityEventType {
  accountCreated,
  loginSuccess,
  loginFailed,
  logout,
  passwordResetRequested,
  emailVerificationSent,
  profileUpdated,
  securitySettingsChanged,
  unknown,
}


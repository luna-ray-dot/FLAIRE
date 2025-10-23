import 'package:cloud_firestore/cloud_firestore.dart';

class UserSession {

  UserSession({
    required this.id,
    required this.userId,
    this.deviceId,
    this.deviceInfo,
    required this.createdAt,
    required this.expiresAt,
    required this.isActive,
    this.endedAt,
    this.ipAddress,
    this.userAgent,
    this.metadata,
  });

  factory UserSession.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return UserSession(
      id: doc.id,
      userId: data['userId'] ?? '',
      deviceId: data['deviceId'],
      deviceInfo: data['deviceInfo'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      expiresAt: (data['expiresAt'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
      endedAt: data['endedAt'] != null ? (data['endedAt'] as Timestamp).toDate() : null,
      ipAddress: data['ipAddress'],
      userAgent: data['userAgent'],
      metadata: data['metadata'] != null ? Map<String, dynamic>.from(data['metadata']) : null,
    );
  }

  /// Create from Map
  factory UserSession.fromMap(Map<String, dynamic> data) {
    return UserSession(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      deviceId: data['deviceId'],
      deviceInfo: data['deviceInfo'],
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      expiresAt: data['expiresAt'] is Timestamp
          ? (data['expiresAt'] as Timestamp).toDate()
          : data['expiresAt'] is String
              ? DateTime.parse(data['expiresAt'])
              : DateTime.now().add(const Duration(hours: 24)),
      isActive: data['isActive'] ?? true,
      endedAt: data['endedAt'] is Timestamp
          ? (data['endedAt'] as Timestamp).toDate()
          : data['endedAt'] is String
              ? DateTime.parse(data['endedAt'])
              : null,
      ipAddress: data['ipAddress'],
      userAgent: data['userAgent'],
      metadata: data['metadata'] != null ? Map<String, dynamic>.from(data['metadata']) : null,
    );
  }
  final String id;
  final String userId;
  final String? deviceId;
  final String? deviceInfo;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isActive;
  final DateTime? endedAt;
  final String? ipAddress;
  final String? userAgent;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'deviceId': deviceId,
      'deviceInfo': deviceInfo,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'isActive': isActive,
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
      'ipAddress': ipAddress,
      'userAgent': userAgent,
      'metadata': metadata,
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isValid => isActive && !isExpired;

  Duration get remainingTime {
    if (isExpired) return Duration.zero;
    return expiresAt.difference(DateTime.now());
  }

  UserSession copyWith({
    String? id,
    String? userId,
    String? deviceId,
    String? deviceInfo,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isActive,
    DateTime? endedAt,
    String? ipAddress,
    String? userAgent,
    Map<String, dynamic>? metadata,
  }) {
    return UserSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      deviceId: deviceId ?? this.deviceId,
      deviceInfo: deviceInfo ?? this.deviceInfo,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isActive: isActive ?? this.isActive,
      endedAt: endedAt ?? this.endedAt,
      ipAddress: ipAddress ?? this.ipAddress,
      userAgent: userAgent ?? this.userAgent,
      metadata: metadata ?? this.metadata,
    );
  }
}


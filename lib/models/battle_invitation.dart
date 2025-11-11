import 'package:cloud_firestore/cloud_firestore.dart';

/// Battle invitation status
enum InvitationStatus {
  pending,
  accepted,
  declined,
  cancelled,
  expired,
}

/// Battle invitation model
class BattleInvitation {
  final String id;
  final String battleId;
  final String senderId;
  final String senderName;
  final String recipientId;
  final String battleSubject;
  final String battleDifficulty;
  final String? message;
  final InvitationStatus status;
  final DateTime sentAt;
  final DateTime? respondedAt;
  final DateTime? expiresAt;

  BattleInvitation({
    required this.id,
    required this.battleId,
    required this.senderId,
    required this.senderName,
    required this.recipientId,
    required this.battleSubject,
    required this.battleDifficulty,
    this.message,
    required this.status,
    required this.sentAt,
    this.respondedAt,
    this.expiresAt,
  });

  /// Create from Firestore map
  factory BattleInvitation.fromMap(Map<String, dynamic> map) {
    return BattleInvitation(
      id: map['id'] as String? ?? '',
      battleId: map['battleId'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? 'Unknown',
      recipientId: map['recipientId'] as String? ?? '',
      battleSubject: map['battleSubject'] as String? ?? 'Unknown',
      battleDifficulty: map['battleDifficulty'] as String? ?? 'medium',
      message: map['message'] as String?,
      status: _parseStatus(map['status'] as String?),
      sentAt: (map['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      respondedAt: (map['respondedAt'] as Timestamp?)?.toDate(),
      expiresAt: (map['expiresAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'battleId': battleId,
      'senderId': senderId,
      'senderName': senderName,
      'recipientId': recipientId,
      'battleSubject': battleSubject,
      'battleDifficulty': battleDifficulty,
      'message': message,
      'status': status.toString(),
      'sentAt': Timestamp.fromDate(sentAt),
      'respondedAt':
          respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    };
  }

  /// Parse status from string
  static InvitationStatus _parseStatus(String? statusString) {
    if (statusString == null) return InvitationStatus.pending;

    switch (statusString) {
      case 'InvitationStatus.pending':
        return InvitationStatus.pending;
      case 'InvitationStatus.accepted':
        return InvitationStatus.accepted;
      case 'InvitationStatus.declined':
        return InvitationStatus.declined;
      case 'InvitationStatus.cancelled':
        return InvitationStatus.cancelled;
      case 'InvitationStatus.expired':
        return InvitationStatus.expired;
      default:
        return InvitationStatus.pending;
    }
  }

  /// Check if invitation is expired
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Check if invitation is active (pending and not expired)
  bool get isActive {
    return status == InvitationStatus.pending && !isExpired;
  }

  /// Get status display text
  String get statusText {
    switch (status) {
      case InvitationStatus.pending:
        return 'Pending';
      case InvitationStatus.accepted:
        return 'Accepted';
      case InvitationStatus.declined:
        return 'Declined';
      case InvitationStatus.cancelled:
        return 'Cancelled';
      case InvitationStatus.expired:
        return 'Expired';
    }
  }

  /// Get status color
  String get statusColor {
    switch (status) {
      case InvitationStatus.pending:
        return 'orange';
      case InvitationStatus.accepted:
        return 'green';
      case InvitationStatus.declined:
        return 'red';
      case InvitationStatus.cancelled:
        return 'grey';
      case InvitationStatus.expired:
        return 'grey';
    }
  }

  /// Copy with new values
  BattleInvitation copyWith({
    String? id,
    String? battleId,
    String? senderId,
    String? senderName,
    String? recipientId,
    String? battleSubject,
    String? battleDifficulty,
    String? message,
    InvitationStatus? status,
    DateTime? sentAt,
    DateTime? respondedAt,
    DateTime? expiresAt,
  }) {
    return BattleInvitation(
      id: id ?? this.id,
      battleId: battleId ?? this.battleId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      recipientId: recipientId ?? this.recipientId,
      battleSubject: battleSubject ?? this.battleSubject,
      battleDifficulty: battleDifficulty ?? this.battleDifficulty,
      message: message ?? this.message,
      status: status ?? this.status,
      sentAt: sentAt ?? this.sentAt,
      respondedAt: respondedAt ?? this.respondedAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  @override
  String toString() {
    return 'BattleInvitation(id: $id, battleId: $battleId, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is BattleInvitation && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

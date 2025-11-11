import 'package:cloud_firestore/cloud_firestore.dart';

/// Message delivery and read status
enum MessageStatus {
  pending, // Not yet sent to server
  sent, // Sent to server
  delivered, // Delivered to at least one recipient
  read, // Read by at least one recipient
  failed, // Failed to send
}

/// Type of message receipt
enum ReceiptType {
  delivered, // Message was delivered to user
  read, // Message was read by user
}

/// Individual message receipt from a user
class MessageReceipt {
  final String messageId;
  final String userId;
  final String userName;
  final ReceiptType type;
  final DateTime timestamp;

  const MessageReceipt({
    required this.messageId,
    required this.userId,
    required this.userName,
    required this.type,
    required this.timestamp,
  });

  /// Create from Firestore document
  factory MessageReceipt.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MessageReceipt(
      messageId: data['messageId'] as String,
      userId: data['userId'] as String,
      userName: data['userName'] as String,
      type: ReceiptType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => ReceiptType.delivered,
      ),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'messageId': messageId,
      'userId': userId,
      'userName': userName,
      'type': type.name,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  /// Create copy with updated fields
  MessageReceipt copyWith({
    String? messageId,
    String? userId,
    String? userName,
    ReceiptType? type,
    DateTime? timestamp,
  }) {
    return MessageReceipt(
      messageId: messageId ?? this.messageId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MessageReceipt &&
        other.messageId == messageId &&
        other.userId == userId &&
        other.type == type;
  }

  @override
  int get hashCode => messageId.hashCode ^ userId.hashCode ^ type.hashCode;
}

/// Complete status information for a message
class MessageStatusInfo {
  final String messageId;
  final MessageStatus status;
  final DateTime sentAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final List<MessageReceipt> receipts;
  final int totalRecipients;

  const MessageStatusInfo({
    required this.messageId,
    required this.status,
    required this.sentAt,
    this.deliveredAt,
    this.readAt,
    required this.receipts,
    required this.totalRecipients,
  });

  /// Number of users who received the message
  int get deliveredCount => receipts
      .where(
          (r) => r.type == ReceiptType.delivered || r.type == ReceiptType.read)
      .length;

  /// Number of users who read the message
  int get readCount => receipts.where((r) => r.type == ReceiptType.read).length;

  /// Whether all recipients have read the message
  bool get isFullyRead => readCount >= totalRecipients;

  /// Whether all recipients have received the message
  bool get isFullyDelivered => deliveredCount >= totalRecipients;

  /// Get list of users who read the message
  List<MessageReceipt> get readReceipts =>
      receipts.where((r) => r.type == ReceiptType.read).toList();

  /// Get list of users who received but haven't read the message
  List<MessageReceipt> get deliveredReceipts {
    final readUserIds = readReceipts.map((r) => r.userId).toSet();
    return receipts
        .where((r) =>
            r.type == ReceiptType.delivered && !readUserIds.contains(r.userId))
        .toList();
  }

  /// Create from Firestore document
  factory MessageStatusInfo.fromFirestore(
    DocumentSnapshot doc,
    List<MessageReceipt> receipts,
  ) {
    final data = doc.data() as Map<String, dynamic>;

    // Parse status enum
    final statusStr = data['status'] as String? ?? 'sent';
    final status = MessageStatus.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => MessageStatus.sent,
    );

    return MessageStatusInfo(
      messageId: doc.id,
      status: status,
      sentAt: (data['sentAt'] as Timestamp).toDate(),
      deliveredAt: data['deliveredAt'] != null
          ? (data['deliveredAt'] as Timestamp).toDate()
          : null,
      readAt: data['readAt'] != null
          ? (data['readAt'] as Timestamp).toDate()
          : null,
      receipts: receipts,
      totalRecipients: data['totalRecipients'] as int? ?? 0,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'status': status.name,
      'sentAt': Timestamp.fromDate(sentAt),
      'deliveredAt':
          deliveredAt != null ? Timestamp.fromDate(deliveredAt!) : null,
      'readAt': readAt != null ? Timestamp.fromDate(readAt!) : null,
      'deliveredCount': deliveredCount,
      'readCount': readCount,
      'totalRecipients': totalRecipients,
    };
  }

  /// Create copy with updated fields
  MessageStatusInfo copyWith({
    String? messageId,
    MessageStatus? status,
    DateTime? sentAt,
    DateTime? deliveredAt,
    DateTime? readAt,
    List<MessageReceipt>? receipts,
    int? totalRecipients,
  }) {
    return MessageStatusInfo(
      messageId: messageId ?? this.messageId,
      status: status ?? this.status,
      sentAt: sentAt ?? this.sentAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      receipts: receipts ?? this.receipts,
      totalRecipients: totalRecipients ?? this.totalRecipients,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MessageStatusInfo &&
        other.messageId == messageId &&
        other.status == status;
  }

  @override
  int get hashCode => messageId.hashCode ^ status.hashCode;
}

/// User presence information
class UserPresence {
  final String userId;
  final DateTime lastSeen;
  final bool isOnline;
  final bool isTyping;

  const UserPresence({
    required this.userId,
    required this.lastSeen,
    required this.isOnline,
    required this.isTyping,
  });

  /// Create from Firestore document
  factory UserPresence.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserPresence(
      userId: doc.id,
      lastSeen: (data['lastSeen'] as Timestamp).toDate(),
      isOnline: data['isOnline'] as bool? ?? false,
      isTyping: data['isTyping'] as bool? ?? false,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'lastSeen': Timestamp.fromDate(lastSeen),
      'isOnline': isOnline,
      'isTyping': isTyping,
    };
  }

  /// Whether user was recently active (within 5 minutes)
  bool get isRecentlyActive {
    final now = DateTime.now();
    final diff = now.difference(lastSeen);
    return diff.inMinutes < 5;
  }

  /// Format last seen as relative time
  String get lastSeenFormatted {
    final now = DateTime.now();
    final diff = now.difference(lastSeen);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return 'Long ago';
    }
  }

  /// Create copy with updated fields
  UserPresence copyWith({
    String? userId,
    DateTime? lastSeen,
    bool? isOnline,
    bool? isTyping,
  }) {
    return UserPresence(
      userId: userId ?? this.userId,
      lastSeen: lastSeen ?? this.lastSeen,
      isOnline: isOnline ?? this.isOnline,
      isTyping: isTyping ?? this.isTyping,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserPresence &&
        other.userId == userId &&
        other.isOnline == isOnline &&
        other.isTyping == isTyping;
  }

  @override
  int get hashCode => userId.hashCode ^ isOnline.hashCode ^ isTyping.hashCode;
}

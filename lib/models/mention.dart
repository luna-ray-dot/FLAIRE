import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a mention in a message
///
/// Contains:
/// - User information
/// - Position in text
/// - Notification status
class Mention {
  final String userId;
  final String userName;
  final int startIndex;
  final int length;
  final bool notified;

  Mention({
    required this.userId,
    required this.userName,
    required this.startIndex,
    required this.length,
    this.notified = false,
  });

  /// Create from JSON map
  factory Mention.fromJson(Map<String, dynamic> json) {
    return Mention(
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? '',
      startIndex: json['startIndex'] as int? ?? 0,
      length: json['length'] as int? ?? 0,
      notified: json['notified'] as bool? ?? false,
    );
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userName': userName,
      'startIndex': startIndex,
      'length': length,
      'notified': notified,
    };
  }

  /// Create from Firestore data
  factory Mention.fromFirestore(Map<String, dynamic> data) {
    return Mention(
      userId: data['userId'] as String? ?? '',
      userName: data['userName'] as String? ?? '',
      startIndex: data['startIndex'] as int? ?? 0,
      length: data['length'] as int? ?? 0,
      notified: data['notified'] as bool? ?? false,
    );
  }

  /// Convert to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'startIndex': startIndex,
      'length': length,
      'notified': notified,
    };
  }

  /// Copy with updated fields
  Mention copyWith({
    String? userId,
    String? userName,
    int? startIndex,
    int? length,
    bool? notified,
  }) {
    return Mention(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      startIndex: startIndex ?? this.startIndex,
      length: length ?? this.length,
      notified: notified ?? this.notified,
    );
  }
}

/// Notification for a mention
class MentionNotification {
  final String id;
  final String groupId;
  final String groupName;
  final String messageId;
  final String messageContent;
  final String senderId;
  final String senderName;
  final String mentionedUserId;
  final DateTime timestamp;
  final bool isRead;
  final String? messageType; // 'message' or 'thread_reply'
  final String? threadId;
  final String? parentMessageId;

  MentionNotification({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.messageId,
    required this.messageContent,
    required this.senderId,
    required this.senderName,
    required this.mentionedUserId,
    required this.timestamp,
    this.isRead = false,
    this.messageType = 'message',
    this.threadId,
    this.parentMessageId,
  });

  /// Create from Firestore document
  factory MentionNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return MentionNotification(
      id: doc.id,
      groupId: data['groupId'] as String? ?? '',
      groupName: data['groupName'] as String? ?? '',
      messageId: data['messageId'] as String? ?? '',
      messageContent: data['messageContent'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? '',
      mentionedUserId: data['mentionedUserId'] as String? ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] as bool? ?? false,
      messageType: data['messageType'] as String? ?? 'message',
      threadId: data['threadId'] as String?,
      parentMessageId: data['parentMessageId'] as String?,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'groupName': groupName,
      'messageId': messageId,
      'messageContent': messageContent,
      'senderId': senderId,
      'senderName': senderName,
      'mentionedUserId': mentionedUserId,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'messageType': messageType,
      'threadId': threadId,
      'parentMessageId': parentMessageId,
    };
  }

  /// Copy with updated fields
  MentionNotification copyWith({
    String? id,
    String? groupId,
    String? groupName,
    String? messageId,
    String? messageContent,
    String? senderId,
    String? senderName,
    String? mentionedUserId,
    DateTime? timestamp,
    bool? isRead,
    String? messageType,
    String? threadId,
    String? parentMessageId,
  }) {
    return MentionNotification(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      messageId: messageId ?? this.messageId,
      messageContent: messageContent ?? this.messageContent,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      mentionedUserId: mentionedUserId ?? this.mentionedUserId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      messageType: messageType ?? this.messageType,
      threadId: threadId ?? this.threadId,
      parentMessageId: parentMessageId ?? this.parentMessageId,
    );
  }
}

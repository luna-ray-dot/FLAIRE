import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a thread of replies to a message
///
/// A thread contains:
/// - Parent message reference
/// - List of reply messages
/// - Participant information
/// - Thread metadata
class MessageThread {
  final String id;
  final String groupId;
  final String parentMessageId;
  final String parentMessageContent;
  final String parentSenderId;
  final String parentSenderName;
  final DateTime parentTimestamp;
  final int replyCount;
  final List<String> participantIds;
  final List<String> participantNames;
  final DateTime lastReplyAt;
  final String? lastReplyContent;
  final String? lastReplySenderId;
  final String? lastReplySenderName;

  MessageThread({
    required this.id,
    required this.groupId,
    required this.parentMessageId,
    required this.parentMessageContent,
    required this.parentSenderId,
    required this.parentSenderName,
    required this.parentTimestamp,
    required this.replyCount,
    required this.participantIds,
    required this.participantNames,
    required this.lastReplyAt,
    this.lastReplyContent,
    this.lastReplySenderId,
    this.lastReplySenderName,
  });

  /// Create from Firestore document
  factory MessageThread.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return MessageThread(
      id: doc.id,
      groupId: data['groupId'] as String? ?? '',
      parentMessageId: data['parentMessageId'] as String? ?? '',
      parentMessageContent: data['parentMessageContent'] as String? ?? '',
      parentSenderId: data['parentSenderId'] as String? ?? '',
      parentSenderName: data['parentSenderName'] as String? ?? 'Unknown',
      parentTimestamp:
          (data['parentTimestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      replyCount: data['replyCount'] as int? ?? 0,
      participantIds: List<String>.from(data['participantIds'] as List? ?? []),
      participantNames:
          List<String>.from(data['participantNames'] as List? ?? []),
      lastReplyAt:
          (data['lastReplyAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastReplyContent: data['lastReplyContent'] as String?,
      lastReplySenderId: data['lastReplySenderId'] as String?,
      lastReplySenderName: data['lastReplySenderName'] as String?,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'parentMessageId': parentMessageId,
      'parentMessageContent': parentMessageContent,
      'parentSenderId': parentSenderId,
      'parentSenderName': parentSenderName,
      'parentTimestamp': Timestamp.fromDate(parentTimestamp),
      'replyCount': replyCount,
      'participantIds': participantIds,
      'participantNames': participantNames,
      'lastReplyAt': Timestamp.fromDate(lastReplyAt),
      'lastReplyContent': lastReplyContent,
      'lastReplySenderId': lastReplySenderId,
      'lastReplySenderName': lastReplySenderName,
    };
  }

  /// Copy with updated fields
  MessageThread copyWith({
    String? id,
    String? groupId,
    String? parentMessageId,
    String? parentMessageContent,
    String? parentSenderId,
    String? parentSenderName,
    DateTime? parentTimestamp,
    int? replyCount,
    List<String>? participantIds,
    List<String>? participantNames,
    DateTime? lastReplyAt,
    String? lastReplyContent,
    String? lastReplySenderId,
    String? lastReplySenderName,
  }) {
    return MessageThread(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      parentMessageId: parentMessageId ?? this.parentMessageId,
      parentMessageContent: parentMessageContent ?? this.parentMessageContent,
      parentSenderId: parentSenderId ?? this.parentSenderId,
      parentSenderName: parentSenderName ?? this.parentSenderName,
      parentTimestamp: parentTimestamp ?? this.parentTimestamp,
      replyCount: replyCount ?? this.replyCount,
      participantIds: participantIds ?? this.participantIds,
      participantNames: participantNames ?? this.participantNames,
      lastReplyAt: lastReplyAt ?? this.lastReplyAt,
      lastReplyContent: lastReplyContent ?? this.lastReplyContent,
      lastReplySenderId: lastReplySenderId ?? this.lastReplySenderId,
      lastReplySenderName: lastReplySenderName ?? this.lastReplySenderName,
    );
  }
}

/// Represents a reply in a thread
class ThreadReply {
  final String id;
  final String threadId;
  final String groupId;
  final String parentMessageId;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final List<String> reactions;
  final Map<String, List<String>> reactionsByType;
  final bool isEdited;
  final DateTime? editedAt;
  final bool isDeleted;
  final Map<String, dynamic>? metadata;

  ThreadReply({
    required this.id,
    required this.threadId,
    required this.groupId,
    required this.parentMessageId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    this.reactions = const [],
    this.reactionsByType = const {},
    this.isEdited = false,
    this.editedAt,
    this.isDeleted = false,
    this.metadata,
  });

  /// Create from Firestore document
  factory ThreadReply.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return ThreadReply(
      id: doc.id,
      threadId: data['threadId'] as String? ?? '',
      groupId: data['groupId'] as String? ?? '',
      parentMessageId: data['parentMessageId'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Unknown',
      content: data['content'] as String? ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reactions: List<String>.from(data['reactions'] as List? ?? []),
      reactionsByType: Map<String, List<String>>.from(
        (data['reactionsByType'] as Map<String, dynamic>?)?.map(
              (key, value) => MapEntry(key, List<String>.from(value as List)),
            ) ??
            {},
      ),
      isEdited: data['isEdited'] as bool? ?? false,
      editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
      isDeleted: data['isDeleted'] as bool? ?? false,
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'threadId': threadId,
      'groupId': groupId,
      'parentMessageId': parentMessageId,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'reactions': reactions,
      'reactionsByType': reactionsByType,
      'isEdited': isEdited,
      'editedAt': editedAt != null ? Timestamp.fromDate(editedAt!) : null,
      'isDeleted': isDeleted,
      'metadata': metadata,
    };
  }

  /// Copy with updated fields
  ThreadReply copyWith({
    String? id,
    String? threadId,
    String? groupId,
    String? parentMessageId,
    String? senderId,
    String? senderName,
    String? content,
    DateTime? timestamp,
    List<String>? reactions,
    Map<String, List<String>>? reactionsByType,
    bool? isEdited,
    DateTime? editedAt,
    bool? isDeleted,
    Map<String, dynamic>? metadata,
  }) {
    return ThreadReply(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      groupId: groupId ?? this.groupId,
      parentMessageId: parentMessageId ?? this.parentMessageId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      reactions: reactions ?? this.reactions,
      reactionsByType: reactionsByType ?? this.reactionsByType,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      metadata: metadata ?? this.metadata,
    );
  }
}

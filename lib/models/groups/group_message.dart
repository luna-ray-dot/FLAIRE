import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType {
  text,
  image,
  video,
  audio,
  document,
  code,
  poll,
  event,
  system,
  youtube, // YouTube video preview
  // Compatibility aliases
  voice,
  file,
  flashcard,
}

enum MessagePriority {
  normal,
  important,
  urgent,
}

/// Compatibility alias for MessageDeliveryStatus
typedef MessageStatus = MessageDeliveryStatus;

/// Message delivery status for read receipts (WhatsApp parity)
enum MessageDeliveryStatus {
  /// Message is being sent
  sending,

  /// Message sent to server (single gray check)
  sent,

  /// Message delivered to recipient(s) (double gray check)
  delivered,

  /// Message read by recipient(s) (double blue check)
  read,

  /// Message failed to send
  failed,
}

class GroupMessage {
  final String id;
  final String groupId;
  final String channelId;
  final String senderId;
  final String senderName;
  final String? senderAvatar;
  final MessageType type;
  final String content;
  final List<MessageMedia> media;
  final MessageCode? code;
  final String? pollId;
  final String? eventId;
  final DateTime timestamp;
  final bool isEdited;
  final DateTime? editedAt;
  final bool isDeleted;
  final String? deletedBy;
  final DateTime? deletedAt;
  final String? replyToMessageId;
  final GroupMessage? replyToMessage;
  final List<MessageReaction> reactions;
  final List<String> mentions;
  final List<String> hashtags;
  final MessagePriority priority;
  final bool isPinned;
  final DateTime? pinnedAt;
  final String? pinnedBy;
  final Map<String, DateTime> readBy;
  final MessageDeliveryStatus deliveryStatus;
  final Map<String, DateTime> deliveredTo;

  // Compatibility properties
  final MessageDeliveryStatus? status;
  final Map<String, List<String>>? reactionsByType;
  final String? voiceUrl;
  final Duration? voiceDuration;
  final Map<String, dynamic>? metadata;
  final int readCount;

  GroupMessage({
    required this.id,
    required this.groupId,
    this.channelId = '', // Made optional with default for compatibility
    required this.senderId,
    this.senderName = 'Unknown', // Made optional with default for compatibility
    this.senderAvatar,
    required this.type,
    required this.content,
    this.media = const [],
    this.code,
    this.pollId,
    this.eventId,
    required this.timestamp,
    this.isEdited = false,
    this.editedAt,
    this.isDeleted = false,
    this.deletedBy,
    this.deletedAt,
    this.replyToMessageId,
    this.replyToMessage,
    this.reactions = const [],
    this.mentions = const [],
    this.hashtags = const [],
    this.priority = MessagePriority.normal,
    this.isPinned = false,
    this.pinnedAt,
    this.pinnedBy,
    // Compatibility properties
    this.status,
    this.reactionsByType,
    this.voiceUrl,
    this.voiceDuration,
    this.metadata,
    this.readCount = 0,
    this.readBy = const {},
    this.deliveryStatus = MessageDeliveryStatus.sent,
    this.deliveredTo = const {},
  });

  factory GroupMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return GroupMessage(
      id: doc.id,
      groupId: data['groupId'] as String,
      channelId: data['channelId'] as String,
      senderId: data['senderId'] as String,
      senderName: data['senderName'] as String,
      senderAvatar: data['senderAvatar'] as String?,
      type: MessageType.values.byName(data['type'] as String),
      content: data['content'] as String,
      media: (data['media'] as List? ?? [])
          .map((m) => MessageMedia.fromMap(m as Map<String, dynamic>))
          .toList(),
      code: data['code'] != null
          ? MessageCode.fromMap(data['code'] as Map<String, dynamic>)
          : null,
      pollId: data['pollId'] as String?,
      eventId: data['eventId'] as String?,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      isEdited: data['isEdited'] as bool? ?? false,
      editedAt: data['editedAt'] != null
          ? (data['editedAt'] as Timestamp).toDate()
          : null,
      isDeleted: data['isDeleted'] as bool? ?? false,
      deletedBy: data['deletedBy'] as String?,
      deletedAt: data['deletedAt'] != null
          ? (data['deletedAt'] as Timestamp).toDate()
          : null,
      replyToMessageId: data['replyToMessageId'] as String?,
      reactions: (data['reactions'] as List? ?? [])
          .map((r) => MessageReaction.fromMap(r as Map<String, dynamic>))
          .toList(),
      mentions: List<String>.from(data['mentions'] ?? []),
      hashtags: List<String>.from(data['hashtags'] ?? []),
      priority: MessagePriority.values.byName(
        data['priority'] as String? ?? 'normal',
      ),
      isPinned: data['isPinned'] as bool? ?? false,
      pinnedAt: data['pinnedAt'] != null
          ? (data['pinnedAt'] as Timestamp).toDate()
          : null,
      pinnedBy: data['pinnedBy'] as String?,
      readBy: Map<String, DateTime>.from(
        (data['readBy'] as Map? ?? {}).map(
          (key, value) => MapEntry(
            key as String,
            (value as Timestamp).toDate(),
          ),
        ),
      ),
      deliveryStatus: MessageDeliveryStatus.values.byName(
        data['deliveryStatus'] as String? ?? 'sent',
      ),
      deliveredTo: Map<String, DateTime>.from(
        (data['deliveredTo'] as Map? ?? {}).map(
          (key, value) => MapEntry(
            key as String,
            (value as Timestamp).toDate(),
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'channelId': channelId,
      'senderId': senderId,
      'senderName': senderName,
      'senderAvatar': senderAvatar,
      'type': type.name,
      'content': content,
      'media': media.map((m) => m.toMap()).toList(),
      'code': code?.toMap(),
      'pollId': pollId,
      'eventId': eventId,
      'timestamp': Timestamp.fromDate(timestamp),
      'isEdited': isEdited,
      'editedAt': editedAt != null ? Timestamp.fromDate(editedAt!) : null,
      'isDeleted': isDeleted,
      'deletedBy': deletedBy,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'replyToMessageId': replyToMessageId,
      'reactions': reactions.map((r) => r.toMap()).toList(),
      'mentions': mentions,
      'hashtags': hashtags,
      'priority': priority.name,
      'isPinned': isPinned,
      'pinnedAt': pinnedAt != null ? Timestamp.fromDate(pinnedAt!) : null,
      'pinnedBy': pinnedBy,
      'readBy': readBy.map(
        (key, value) => MapEntry(key, Timestamp.fromDate(value)),
      ),
      'deliveryStatus': deliveryStatus.name,
      'deliveredTo': deliveredTo.map(
        (key, value) => MapEntry(key, Timestamp.fromDate(value)),
      ),
    };
  }

  /// Alias for toFirestore() for compatibility
  Map<String, dynamic> toMap() => toFirestore();

  GroupMessage copyWith({
    String? content,
    bool? isEdited,
    DateTime? editedAt,
    bool? isDeleted,
    String? deletedBy,
    DateTime? deletedAt,
    List<MessageReaction>? reactions,
    bool? isPinned,
    DateTime? pinnedAt,
    String? pinnedBy,
    Map<String, DateTime>? readBy,
    MessageDeliveryStatus? deliveryStatus,
    Map<String, DateTime>? deliveredTo,
    // Compatibility parameters
    MessageDeliveryStatus? status,
    Map<String, List<String>>? reactionsByType,
    String? voiceUrl,
    Duration? voiceDuration,
    Map<String, dynamic>? metadata,
    int? readCount,
  }) {
    return GroupMessage(
      id: id,
      groupId: groupId,
      channelId: channelId,
      senderId: senderId,
      senderName: senderName,
      senderAvatar: senderAvatar,
      type: type,
      content: content ?? this.content,
      media: media,
      code: code,
      pollId: pollId,
      eventId: eventId,
      timestamp: timestamp,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      replyToMessageId: replyToMessageId,
      replyToMessage: replyToMessage,
      reactions: reactions ?? this.reactions,
      mentions: mentions,
      hashtags: hashtags,
      priority: priority,
      isPinned: isPinned ?? this.isPinned,
      pinnedAt: pinnedAt ?? this.pinnedAt,
      pinnedBy: pinnedBy ?? this.pinnedBy,
      readBy: readBy ?? this.readBy,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      deliveredTo: deliveredTo ?? this.deliveredTo,
      // Compatibility parameters
      status: status ?? this.status,
      reactionsByType: reactionsByType ?? this.reactionsByType,
      voiceUrl: voiceUrl ?? this.voiceUrl,
      voiceDuration: voiceDuration ?? this.voiceDuration,
      metadata: metadata ?? this.metadata,
      readCount: readCount ?? this.readCount,
    );
  }

  /// Check if message is read by a specific user
  bool isReadBy(String userId) => readBy.containsKey(userId);

  /// Check if message is delivered to a specific user
  bool isDeliveredTo(String userId) => deliveredTo.containsKey(userId);

  /// Get the effective delivery status for display
  /// (Computed from readBy/deliveredTo maps for accuracy)
  MessageDeliveryStatus get effectiveDeliveryStatus {
    if (readBy.isNotEmpty) return MessageDeliveryStatus.read;
    if (deliveredTo.isNotEmpty) return MessageDeliveryStatus.delivered;
    return deliveryStatus;
  }

  int get reactionCount =>
      reactions.fold(0, (total, reaction) => total + reaction.count);

  List<String> get readerIds => readBy.keys.toList();
}

class MessageMedia {
  final String url;
  final String type; // image, video, audio, document
  final String? thumbnail;
  final String? filename;
  final int? size;
  final int? duration; // for audio/video in seconds
  final int? width;
  final int? height;

  MessageMedia({
    required this.url,
    required this.type,
    this.thumbnail,
    this.filename,
    this.size,
    this.duration,
    this.width,
    this.height,
  });

  factory MessageMedia.fromMap(Map<String, dynamic> map) {
    return MessageMedia(
      url: map['url'] as String,
      type: map['type'] as String,
      thumbnail: map['thumbnail'] as String?,
      filename: map['filename'] as String?,
      size: map['size'] as int?,
      duration: map['duration'] as int?,
      width: map['width'] as int?,
      height: map['height'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'type': type,
      'thumbnail': thumbnail,
      'filename': filename,
      'size': size,
      'duration': duration,
      'width': width,
      'height': height,
    };
  }
}

class MessageCode {
  final String code;
  final String language;
  final String? filename;

  MessageCode({
    required this.code,
    required this.language,
    this.filename,
  });

  factory MessageCode.fromMap(Map<String, dynamic> map) {
    return MessageCode(
      code: map['code'] as String,
      language: map['language'] as String,
      filename: map['filename'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'language': language,
      'filename': filename,
    };
  }
}

class MessageReaction {
  final String emoji;
  final List<String> userIds;

  MessageReaction({
    required this.emoji,
    required this.userIds,
  });

  factory MessageReaction.fromMap(Map<String, dynamic> map) {
    return MessageReaction(
      emoji: map['emoji'] as String,
      userIds: List<String>.from(map['userIds'] as List),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'emoji': emoji,
      'userIds': userIds,
    };
  }

  int get count => userIds.length;

  bool hasUserReacted(String userId) => userIds.contains(userId);
}

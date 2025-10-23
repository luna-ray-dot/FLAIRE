import 'package:cloud_firestore/cloud_firestore.dart';

// Expanded message types to support rich content used by provider
enum MessageType { text, image, file, system, voice, video, flashcard }

// Delivery/status states for messages
enum MessageStatus { sending, sent, delivered, read }

class GroupMessage {
  GroupMessage({
    required this.id,
    required this.groupId,
    required this.senderId,
    this.senderName,
    required this.content,
    this.type = MessageType.text,
    required this.timestamp,
    this.status = MessageStatus.sending,
    this.reactions = const [],
    this.reactionsByType = const {},
    this.mentions = const [],
    this.voiceUrl,
    this.voiceDuration,
    this.isPinned = false,
    this.isDeleted = false,
    this.metadata,
  });

  factory GroupMessage.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return GroupMessage(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] as String?,
      content: data['content'] ?? '',
      type: MessageType.values.firstWhere(
        (e) =>
            e.toString().split('.').last ==
            (data['type'] ?? data['messageType'] ?? 'text'),
        orElse: () => MessageType.text,
      ),
      timestamp: (data['timestamp'] is Timestamp)
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.tryParse(data['timestamp']?.toString() ?? '') ??
              DateTime.now(),
      status: MessageStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (data['status'] ?? 'sent'),
        orElse: () => MessageStatus.sent,
      ),
      reactions: (data['reactions'] is List)
          ? List<String>.from(data['reactions'] as List)
          : const <String>[],
      reactionsByType: (data['reactionsByType'] is Map)
          ? Map<String, List<String>>.from((data['reactionsByType'] as Map).map(
              (k, v) => MapEntry(k.toString(), List<String>.from(v as List))))
          : const <String, List<String>>{},
      mentions: (data['mentions'] is List)
          ? List<String>.from(data['mentions'] as List)
          : const <String>[],
      voiceUrl: data['voiceUrl'] as String?,
      voiceDuration:
          (data['voiceDuration'] is int) ? data['voiceDuration'] as int : null,
      isPinned: (data['isPinned'] as bool?) ?? false,
      isDeleted: (data['isDeleted'] as bool?) ?? false,
      metadata: (data['metadata'] is Map)
          ? Map<String, dynamic>.from(data['metadata'] as Map)
          : null,
    );
  }

  final String id;
  final String groupId;
  final String senderId;
  final String? senderName;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final MessageStatus status;
  final List<String> reactions;
  final Map<String, List<String>> reactionsByType;
  final List<String> mentions;
  final String? voiceUrl;
  final int? voiceDuration;
  final bool isPinned;
  final bool isDeleted;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toFirestore() => toMap();

  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'senderId': senderId,
      if (senderName != null) 'senderName': senderName,
      'content': content,
      'type': type.toString().split('.').last,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status.toString().split('.').last,
      if (reactions.isNotEmpty) 'reactions': reactions,
      if (reactionsByType.isNotEmpty) 'reactionsByType': reactionsByType,
      if (mentions.isNotEmpty) 'mentions': mentions,
      if (voiceUrl != null) 'voiceUrl': voiceUrl,
      if (voiceDuration != null) 'voiceDuration': voiceDuration,
      'isPinned': isPinned,
      'isDeleted': isDeleted,
      if (metadata != null) 'metadata': metadata,
    };
  }

  GroupMessage copyWith({
    String? id,
    String? groupId,
    String? senderId,
    String? senderName,
    String? content,
    MessageType? type,
    DateTime? timestamp,
    MessageStatus? status,
    List<String>? reactions,
    Map<String, List<String>>? reactionsByType,
    List<String>? mentions,
    String? voiceUrl,
    int? voiceDuration,
    bool? isPinned,
    bool? isDeleted,
    Map<String, dynamic>? metadata,
  }) {
    return GroupMessage(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      reactions: reactions ?? this.reactions,
      reactionsByType: reactionsByType ?? this.reactionsByType,
      mentions: mentions ?? this.mentions,
      voiceUrl: voiceUrl ?? this.voiceUrl,
      voiceDuration: voiceDuration ?? this.voiceDuration,
      isPinned: isPinned ?? this.isPinned,
      isDeleted: isDeleted ?? this.isDeleted,
      metadata: metadata ?? this.metadata,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType {
  text,
  image,
  video,
  youtube,
  error,
}

class AIChatMessage {
  final String id;
  final String content;
  final MessageType type;
  final bool isUser;
  final DateTime timestamp;
  final String? mediaPath;
  final String? thumbnailUrl;
  final Map<String, dynamic>? metadata;

  // ChatGPT-style features
  final String? feedback; // 'thumbs_up', 'thumbs_down', or null
  final bool isPinned;
  final String? shareToken; // For shareable links
  final int regenerationCount; // How many times regenerated
  final bool isEdited; // Whether message was edited
  final String? originalContent; // Original content before edit

  AIChatMessage({
    required this.id,
    required this.content,
    required this.type,
    required this.isUser,
    required this.timestamp,
    this.mediaPath,
    this.thumbnailUrl,
    this.metadata,
    this.feedback,
    this.isPinned = false,
    this.shareToken,
    this.regenerationCount = 0,
    this.isEdited = false,
    this.originalContent,
  });

  factory AIChatMessage.fromFirestore(Map<String, dynamic> data, String id) {
    return AIChatMessage(
      id: id,
      content: data['content'] ?? '',
      type: MessageType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => MessageType.text,
      ),
      isUser: data['is_user'] ?? false,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      mediaPath: data['media_path'],
      thumbnailUrl: data['thumbnail_url'],
      metadata: data['metadata'],
      feedback: data['feedback'],
      isPinned: data['is_pinned'] ?? false,
      shareToken: data['share_token'],
      regenerationCount: data['regeneration_count'] ?? 0,
      isEdited: data['is_edited'] ?? false,
      originalContent: data['original_content'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'content': content,
      'type': type.name,
      'is_user': isUser,
      'timestamp': Timestamp.fromDate(timestamp),
      if (mediaPath != null) 'media_path': mediaPath,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      if (metadata != null) 'metadata': metadata,
      if (feedback != null) 'feedback': feedback,
      'is_pinned': isPinned,
      if (shareToken != null) 'share_token': shareToken,
      'regeneration_count': regenerationCount,
      'is_edited': isEdited,
      if (originalContent != null) 'original_content': originalContent,
    };
  }

  // Helper method to create a copy with updated fields
  AIChatMessage copyWith({
    String? id,
    String? content,
    MessageType? type,
    bool? isUser,
    DateTime? timestamp,
    String? mediaPath,
    String? thumbnailUrl,
    Map<String, dynamic>? metadata,
    String? feedback,
    bool? isPinned,
    String? shareToken,
    int? regenerationCount,
    bool? isEdited,
    String? originalContent,
  }) {
    return AIChatMessage(
      id: id ?? this.id,
      content: content ?? this.content,
      type: type ?? this.type,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      mediaPath: mediaPath ?? this.mediaPath,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      metadata: metadata ?? this.metadata,
      feedback: feedback ?? this.feedback,
      isPinned: isPinned ?? this.isPinned,
      shareToken: shareToken ?? this.shareToken,
      regenerationCount: regenerationCount ?? this.regenerationCount,
      isEdited: isEdited ?? this.isEdited,
      originalContent: originalContent ?? this.originalContent,
    );
  }
}

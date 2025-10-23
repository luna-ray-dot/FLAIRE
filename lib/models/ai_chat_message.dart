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

  AIChatMessage({
    required this.id,
    required this.content,
    required this.type,
    required this.isUser,
    required this.timestamp,
    this.mediaPath,
    this.thumbnailUrl,
    this.metadata,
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
    };
  }
}

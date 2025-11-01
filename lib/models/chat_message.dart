import 'group_message.dart';

enum MessageSender {
  user,
  ai,
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.content,
    required this.sender,
    required this.timestamp,
    this.context,
    this.conversationId,
    this.type,
    this.imagePath,
    this.feedback,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] ?? '',
      content: map['content'] ?? '',
      sender: MessageSender.values.firstWhere(
        (sender) => sender.toString().split('.').last == map['sender'],
        orElse: () => MessageSender.user,
      ),
      timestamp: DateTime.parse(map['timestamp']),
      context: map['context'],
      conversationId: map['conversationId'],
      type: map['type'] != null
          ? MessageType.values.firstWhere(
              (type) => type.toString().split('.').last == map['type'],
              orElse: () => MessageType.text,
            )
          : null,
      imagePath: map['imagePath'],
      feedback: map['feedback'] as bool?,
    );
  }
  final String id;
  final String content;
  final MessageSender sender;
  final DateTime timestamp;
  final String? context;
  final String? conversationId;
  final MessageType? type;
  final String? imagePath;
  final bool? feedback; // true = positive, false = negative, null = no feedback

  // Getters for UI compatibility
  bool get isUser => sender == MessageSender.user;
  String get messageType => type?.toString().split('.').last ?? 'text';
  List<String> get attachments => imagePath != null ? [imagePath!] : [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'content': content,
      'sender': sender.toString().split('.').last,
      'timestamp': timestamp.toIso8601String(),
      'context': context,
      'conversationId': conversationId,
      'type': type?.toString().split('.').last,
      'imagePath': imagePath,
      'feedback': feedback,
    };
  }

  ChatMessage copyWith({
    String? id,
    String? content,
    MessageSender? sender,
    DateTime? timestamp,
    String? context,
    String? conversationId,
    MessageType? type,
    String? imagePath,
    bool? feedback,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      content: content ?? this.content,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      context: context ?? this.context,
      conversationId: conversationId ?? this.conversationId,
      type: type ?? this.type,
      imagePath: imagePath ?? this.imagePath,
      feedback: feedback ?? this.feedback,
    );
  }
}

class ChatConversation {

  ChatConversation({
    required this.id,
    required this.title,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.messageCount,
    this.isPinned = false,
    this.metadata = const {},
  }); // Default empty list, should be loaded separately

  factory ChatConversation.fromMap(Map<String, dynamic> map) {
    return ChatConversation(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      lastMessage: map['lastMessage'] ?? '',
      lastMessageTime: DateTime.parse(map['lastMessageTime']),
      messageCount: map['messageCount'] ?? 0,
      isPinned: map['isPinned'] ?? false,
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }
  final String id;
  final String title;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int messageCount;
  final bool isPinned;
  final Map<String, dynamic> metadata;

  // Getters for UI compatibility
  DateTime get createdAt => lastMessageTime; // Use lastMessageTime as createdAt
  DateTime get updatedAt => lastMessageTime; // Use lastMessageTime as updatedAt
  List<dynamic> get messages => [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime.toIso8601String(),
      'messageCount': messageCount,
      'isPinned': isPinned,
      'metadata': metadata,
    };
  }

  ChatConversation copyWith({
    String? id,
    String? title,
    String? lastMessage,
    DateTime? lastMessageTime,
    int? messageCount,
    bool? isPinned,
    Map<String, dynamic>? metadata,
  }) {
    return ChatConversation(
      id: id ?? this.id,
      title: title ?? this.title,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      messageCount: messageCount ?? this.messageCount,
      isPinned: isPinned ?? this.isPinned,
      metadata: metadata ?? this.metadata,
    );
  }
}


import 'groups/group_message.dart';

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
    this.tokenCount,
    this.modelId,
    this.estimatedCost,
    this.parentMessageId,
    this.branchId,
    this.branchName,
    this.youtubeVideoId,
    this.youtubeVideoTitle,
    this.youtubeChannelTitle,
    this.youtubeThumbnailUrl,
    this.youtubeVideoUrl,
    this.uploadedImagePath, // ✅ NEW: For user-uploaded images (vision analysis)
    this.uploadedImageUrl, // ✅ NEW: Firebase Storage URL for uploaded image
    this.reactions, // ✅ NEW: Message reactions (emoji)
    this.isFavorite, // ✅ NEW: Starred/favorite messages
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
      tokenCount: map['tokenCount'] as int?,
      modelId: map['modelId'] as String?,
      estimatedCost: map['estimatedCost'] as double?,
      parentMessageId: map['parentMessageId'] as String?,
      branchId: map['branchId'] as String?,
      branchName: map['branchName'] as String?,
      youtubeVideoId: map['youtubeVideoId'] as String?,
      youtubeVideoTitle: map['youtubeVideoTitle'] as String?,
      youtubeChannelTitle: map['youtubeChannelTitle'] as String?,
      youtubeThumbnailUrl: map['youtubeThumbnailUrl'] as String?,
      youtubeVideoUrl: map['youtubeVideoUrl'] as String?,
      uploadedImagePath: map['uploadedImagePath'] as String?,
      uploadedImageUrl: map['uploadedImageUrl'] as String?,
      reactions:
          map['reactions'] != null ? List<String>.from(map['reactions']) : null,
      isFavorite: map['isFavorite'] as bool?,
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

  // Token tracking fields (backend analytics only)
  final int? tokenCount; // Estimated token count for this message
  final String? modelId; // AI model used for this message (if AI response)
  final double? estimatedCost; // Estimated cost for this message (USD)

  // Conversation branching fields (ChatGPT parity)
  final String?
      parentMessageId; // ID of the message this branches from (if any)
  final String? branchId; // Unique ID for this branch path
  final String? branchName; // User-friendly name for this branch

  // YouTube video data (for MessageType.youtube)
  final String? youtubeVideoId;
  final String? youtubeVideoTitle;
  final String? youtubeChannelTitle;
  final String? youtubeThumbnailUrl;
  final String? youtubeVideoUrl;

  // ✅ CHATGPT FEATURES: Image upload & vision analysis
  final String? uploadedImagePath; // Local path to uploaded image
  final String? uploadedImageUrl; // Firebase Storage URL

  // ✅ CHATGPT FEATURES: Message reactions & favorites
  final List<String>? reactions; // Array of emoji reactions
  final bool? isFavorite; // Star/favorite flag

  // Getters for UI compatibility
  bool get isUser => sender == MessageSender.user;
  bool get isBranch => parentMessageId != null;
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
      'tokenCount': tokenCount,
      'modelId': modelId,
      'estimatedCost': estimatedCost,
      'parentMessageId': parentMessageId,
      'branchId': branchId,
      'branchName': branchName,
      'youtubeVideoId': youtubeVideoId,
      'youtubeVideoTitle': youtubeVideoTitle,
      'youtubeChannelTitle': youtubeChannelTitle,
      'youtubeThumbnailUrl': youtubeThumbnailUrl,
      'youtubeVideoUrl': youtubeVideoUrl,
      'uploadedImagePath': uploadedImagePath,
      'uploadedImageUrl': uploadedImageUrl,
      'reactions': reactions,
      'isFavorite': isFavorite,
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
    int? tokenCount,
    String? modelId,
    double? estimatedCost,
    String? parentMessageId,
    String? branchId,
    String? branchName,
    String? youtubeVideoId,
    String? youtubeVideoTitle,
    String? youtubeChannelTitle,
    String? youtubeThumbnailUrl,
    String? youtubeVideoUrl,
    String? uploadedImagePath,
    String? uploadedImageUrl,
    List<String>? reactions,
    bool? isFavorite,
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
      tokenCount: tokenCount ?? this.tokenCount,
      modelId: modelId ?? this.modelId,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      parentMessageId: parentMessageId ?? this.parentMessageId,
      branchId: branchId ?? this.branchId,
      branchName: branchName ?? this.branchName,
      youtubeVideoId: youtubeVideoId ?? this.youtubeVideoId,
      youtubeVideoTitle: youtubeVideoTitle ?? this.youtubeVideoTitle,
      youtubeChannelTitle: youtubeChannelTitle ?? this.youtubeChannelTitle,
      youtubeThumbnailUrl: youtubeThumbnailUrl ?? this.youtubeThumbnailUrl,
      youtubeVideoUrl: youtubeVideoUrl ?? this.youtubeVideoUrl,
      uploadedImagePath: uploadedImagePath ?? this.uploadedImagePath,
      uploadedImageUrl: uploadedImageUrl ?? this.uploadedImageUrl,
      reactions: reactions ?? this.reactions,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

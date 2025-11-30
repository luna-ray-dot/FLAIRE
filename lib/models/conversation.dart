import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a branch point in a conversation (ChatGPT parity)
class ConversationBranch {
  ConversationBranch({
    required this.id,
    required this.name,
    required this.parentMessageId,
    required this.createdAt,
    this.messageCount = 0,
  });

  factory ConversationBranch.fromMap(Map<String, dynamic> map) {
    return ConversationBranch(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'Branch',
      parentMessageId: map['parentMessageId'] as String? ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.parse(
              map['createdAt'] as String? ?? DateTime.now().toIso8601String()),
      messageCount: map['messageCount'] as int? ?? 0,
    );
  }

  final String id;
  final String name;
  final String parentMessageId;
  final DateTime createdAt;
  final int messageCount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'parentMessageId': parentMessageId,
      'createdAt': Timestamp.fromDate(createdAt),
      'messageCount': messageCount,
    };
  }
}

class Conversation {
  Conversation({
    required this.id,
    required this.title,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.isArchived = false,
    this.messageCount = 0,
    this.lastMessage,
    this.selectedModelId,
    this.totalTokens = 0,
    this.totalCost = 0.0,
    this.branches = const [],
    this.activeBranchId,
  });

  factory Conversation.fromMap(Map<String, dynamic> map) {
    return Conversation(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Untitled',
      userId: map['userId'] as String? ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.parse(
              map['createdAt'] as String? ?? DateTime.now().toIso8601String()),
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.parse(
              map['updatedAt'] as String? ?? DateTime.now().toIso8601String()),
      isPinned: map['isPinned'] as bool? ?? false,
      isArchived: map['isArchived'] as bool? ?? false,
      messageCount: map['messageCount'] as int? ?? 0,
      lastMessage: map['lastMessage'] as String?,
      selectedModelId: map['selectedModelId'] as String?,
      totalTokens: map['totalTokens'] as int? ?? 0,
      totalCost: (map['totalCost'] as num?)?.toDouble() ?? 0.0,
      branches: (map['branches'] as List<dynamic>?)
              ?.map(
                  (b) => ConversationBranch.fromMap(b as Map<String, dynamic>))
              .toList() ??
          [],
      activeBranchId: map['activeBranchId'] as String?,
    );
  }

  final String id;
  final String title;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;
  final bool isArchived;
  final int messageCount;
  final String? lastMessage;

  // Token tracking fields (backend analytics only)
  final String? selectedModelId; // AI model selected for this conversation
  final int totalTokens; // Cumulative token count for entire conversation
  final double totalCost; // Cumulative cost for entire conversation (USD)

  // Conversation branching fields (ChatGPT parity)
  final List<ConversationBranch> branches; // All branches in this conversation
  final String? activeBranchId; // Currently active branch (null = main thread)

  // Branching helper methods
  bool get hasBranches => branches.isNotEmpty;
  int get branchCount => branches.length;
  ConversationBranch? get activeBranch => activeBranchId != null
      ? branches.firstWhere((b) => b.id == activeBranchId,
          orElse: () => branches.first)
      : null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'userId': userId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isPinned': isPinned,
      'isArchived': isArchived,
      'messageCount': messageCount,
      'lastMessage': lastMessage,
      'selectedModelId': selectedModelId,
      'totalTokens': totalTokens,
      'totalCost': totalCost,
      'branches': branches.map((b) => b.toMap()).toList(),
      'activeBranchId': activeBranchId,
    };
  }

  Conversation copyWith({
    String? id,
    String? title,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPinned,
    bool? isArchived,
    int? messageCount,
    String? lastMessage,
    String? selectedModelId,
    int? totalTokens,
    double? totalCost,
    List<ConversationBranch>? branches,
    String? activeBranchId,
  }) {
    return Conversation(
      id: id ?? this.id,
      title: title ?? this.title,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      messageCount: messageCount ?? this.messageCount,
      lastMessage: lastMessage ?? this.lastMessage,
      selectedModelId: selectedModelId ?? this.selectedModelId,
      totalTokens: totalTokens ?? this.totalTokens,
      totalCost: totalCost ?? this.totalCost,
      branches: branches ?? this.branches,
      activeBranchId: activeBranchId ?? this.activeBranchId,
    );
  }

  // Helper method for display formatting
  String getRelativeTime() {
    final now = DateTime.now();
    final difference = now.difference(updatedAt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else {
      return '${(difference.inDays / 30).floor()}mo ago';
    }
  }

  // Preview text for subtitle (truncated)
  String getLastMessagePreview({int maxLength = 50}) {
    if (lastMessage == null || lastMessage!.isEmpty) {
      return 'No messages yet';
    }
    if (lastMessage!.length <= maxLength) {
      return lastMessage!;
    }
    return '${lastMessage!.substring(0, maxLength)}...';
  }
}

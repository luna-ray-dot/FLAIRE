import 'package:cloud_firestore/cloud_firestore.dart';

/// Poll model for group polls
class GroupPoll {
  final String id;
  final String groupId;
  final String question;
  final List<PollOption> options;
  final String createdBy;
  final String createdByName;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool isClosed;
  final bool allowMultipleVotes;
  final bool isAnonymous;
  final int totalVotes;
  final Map<String, dynamic>? metadata;

  GroupPoll({
    required this.id,
    required this.groupId,
    required this.question,
    required this.options,
    required this.createdBy,
    required this.createdByName,
    required this.createdAt,
    this.expiresAt,
    this.isClosed = false,
    this.allowMultipleVotes = false,
    this.isAnonymous = false,
    this.totalVotes = 0,
    this.metadata,
  });

  factory GroupPoll.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GroupPoll(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      question: data['question'] ?? '',
      options: (data['options'] as List<dynamic>?)
              ?.map((opt) => PollOption.fromMap(opt as Map<String, dynamic>))
              .toList() ??
          [],
      createdBy: data['createdBy'] ?? '',
      createdByName: data['createdByName'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      isClosed: data['isClosed'] ?? false,
      allowMultipleVotes: data['allowMultipleVotes'] ?? false,
      isAnonymous: data['isAnonymous'] ?? false,
      totalVotes: data['totalVotes'] ?? 0,
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'question': question,
      'options': options.map((opt) => opt.toMap()).toList(),
      'createdBy': createdBy,
      'createdByName': createdByName,
      'createdAt': Timestamp.fromDate(createdAt),
      if (expiresAt != null) 'expiresAt': Timestamp.fromDate(expiresAt!),
      'isClosed': isClosed,
      'allowMultipleVotes': allowMultipleVotes,
      'isAnonymous': isAnonymous,
      'totalVotes': totalVotes,
      if (metadata != null) 'metadata': metadata,
    };
  }

  /// Check if poll is expired
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Check if poll is active (not closed and not expired)
  bool get isActive => !isClosed && !isExpired;

  /// Get poll results as percentages
  List<PollResult> get results {
    if (totalVotes == 0) {
      return options
          .map((opt) => PollResult(
                optionId: opt.id,
                optionText: opt.text,
                votes: 0,
                percentage: 0.0,
              ))
          .toList();
    }

    return options
        .map((opt) => PollResult(
              optionId: opt.id,
              optionText: opt.text,
              votes: opt.votes,
              percentage: (opt.votes / totalVotes) * 100,
            ))
        .toList();
  }

  /// Get winning option(s)
  List<PollOption> get winners {
    if (options.isEmpty) return [];
    final maxVotes =
        options.map((o) => o.votes).reduce((a, b) => a > b ? a : b);
    return options.where((o) => o.votes == maxVotes).toList();
  }

  GroupPoll copyWith({
    String? id,
    String? groupId,
    String? question,
    List<PollOption>? options,
    String? createdBy,
    String? createdByName,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isClosed,
    bool? allowMultipleVotes,
    bool? isAnonymous,
    int? totalVotes,
    Map<String, dynamic>? metadata,
  }) {
    return GroupPoll(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      question: question ?? this.question,
      options: options ?? this.options,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isClosed: isClosed ?? this.isClosed,
      allowMultipleVotes: allowMultipleVotes ?? this.allowMultipleVotes,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      totalVotes: totalVotes ?? this.totalVotes,
      metadata: metadata ?? this.metadata,
    );
  }
}

/// Poll option model
class PollOption {
  final String id;
  final String text;
  final int votes;
  final List<String> voterIds; // Empty if anonymous

  PollOption({
    required this.id,
    required this.text,
    this.votes = 0,
    this.voterIds = const [],
  });

  factory PollOption.fromMap(Map<String, dynamic> map) {
    return PollOption(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      votes: map['votes'] ?? 0,
      voterIds: (map['voterIds'] as List<dynamic>?)
              ?.map((id) => id.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'votes': votes,
      'voterIds': voterIds,
    };
  }

  PollOption copyWith({
    String? id,
    String? text,
    int? votes,
    List<String>? voterIds,
  }) {
    return PollOption(
      id: id ?? this.id,
      text: text ?? this.text,
      votes: votes ?? this.votes,
      voterIds: voterIds ?? this.voterIds,
    );
  }
}

/// Poll result for display
class PollResult {
  final String optionId;
  final String optionText;
  final int votes;
  final double percentage;

  PollResult({
    required this.optionId,
    required this.optionText,
    required this.votes,
    required this.percentage,
  });
}

/// User's vote on a poll
class PollVote {
  final String pollId;
  final String userId;
  final List<String> optionIds; // Multiple if allowMultipleVotes
  final DateTime votedAt;

  PollVote({
    required this.pollId,
    required this.userId,
    required this.optionIds,
    required this.votedAt,
  });

  factory PollVote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PollVote(
      pollId: data['pollId'] ?? '',
      userId: data['userId'] ?? '',
      optionIds: (data['optionIds'] as List<dynamic>?)
              ?.map((id) => id.toString())
              .toList() ??
          [],
      votedAt: (data['votedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'pollId': pollId,
      'userId': userId,
      'optionIds': optionIds,
      'votedAt': Timestamp.fromDate(votedAt),
    };
  }
}

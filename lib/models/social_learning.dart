import 'package:cloud_firestore/cloud_firestore.dart';

/// Virtual study room model
class VirtualStudyRoom {
  VirtualStudyRoom({
    required this.id,
    required this.name,
    required this.description,
    required this.subject,
    required this.hostId,
    required this.participants,
    required this.maxParticipants,
    required this.isPublic,
    this.password,
    required this.isActive,
    required this.startTime,
    this.endTime,
    required this.currentActivity,
    required this.sharedResources,
    required this.chatMessages,
    required this.createdAt,
    required this.updatedAt,
  });

  factory VirtualStudyRoom.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VirtualStudyRoom(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      subject: data['subject'] ?? '',
      hostId: data['hostId'] ?? '',
      participants: List<String>.from(data['participants'] ?? []),
      maxParticipants: data['maxParticipants'] ?? 10,
      isPublic: data['isPublic'] ?? true,
      password: data['password'],
      isActive: data['isActive'] ?? true,
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      currentActivity: data['currentActivity'] ?? 'waiting',
      sharedResources: List<String>.from(data['sharedResources'] ?? []),
      chatMessages: List<String>.from(data['chatMessages'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String name;
  final String description;
  final String subject;
  final String hostId;
  final List<String> participants;
  final int maxParticipants;
  final bool isPublic;
  final String? password;
  final bool isActive;
  final DateTime startTime;
  final DateTime? endTime;
  final String currentActivity; // 'waiting', 'studying', 'break', 'discussion'
  final List<String> sharedResources;
  final List<String> chatMessages;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'subject': subject,
      'hostId': hostId,
      'participants': participants,
      'maxParticipants': maxParticipants,
      'isPublic': isPublic,
      'password': password,
      'isActive': isActive,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'currentActivity': currentActivity,
      'sharedResources': sharedResources,
      'chatMessages': chatMessages,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Chat message model
class ChatMessage {
  ChatMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.message,
    this.replyToMessageId,
    required this.timestamp,
    required this.isEdited,
    required this.isDeleted,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      roomId: data['roomId'] ?? '',
      senderId: data['senderId'] ?? '',
      message: data['message'] ?? '',
      replyToMessageId: data['replyToMessageId'],
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      isEdited: data['isEdited'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
    );
  }
  final String id;
  final String roomId;
  final String senderId;
  final String message;
  final String? replyToMessageId;
  final DateTime timestamp;
  final bool isEdited;
  final bool isDeleted;

  Map<String, dynamic> toMap() {
    return {
      'roomId': roomId,
      'senderId': senderId,
      'message': message,
      'replyToMessageId': replyToMessageId,
      'timestamp': Timestamp.fromDate(timestamp),
      'isEdited': isEdited,
      'isDeleted': isDeleted,
    };
  }
}

/// Collaborative note model
class CollaborativeNote {
  CollaborativeNote({
    required this.id,
    required this.title,
    required this.content,
    required this.subject,
    this.ownerId = '',
    this.collaborators = const [],
    this.isPublic = false,
    this.version = 1,
    this.lastEditedBy = '',
    DateTime? lastEditedAt,
    List<EditHistoryEntry>? editHistory,
    List<NoteComment>? comments,
    DateTime? createdAt,
    DateTime? updatedAt,
    // Optional extended fields
    this.topic,
    this.category = 'general',
    this.tags = const [],
    this.allowComments = true,
    this.allowEditing = true,
    this.authorId = '',
    this.authorName = '',
    this.likes = 0,
    this.views = 0,
  })  : lastEditedAt = lastEditedAt ?? DateTime.now(),
        editHistory = editHistory ?? const [],
        comments = comments ?? const [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory CollaborativeNote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CollaborativeNote(
      id: doc.id,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      subject: data['subject'] ?? '',
      ownerId: data['ownerId'] ?? '',
      collaborators: List<String>.from(data['collaborators'] ?? []),
      isPublic: data['isPublic'] ?? false,
      version: data['version'] ?? 1,
      lastEditedBy: data['lastEditedBy'] ?? '',
      lastEditedAt: (data['lastEditedAt'] is Timestamp)
          ? (data['lastEditedAt'] as Timestamp).toDate()
          : DateTime.now(),
      editHistory: (data['editHistory'] as List? ?? [])
          .map((e) => EditHistoryEntry.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      comments: (data['comments'] as List? ?? [])
          .map((e) => NoteComment.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: (data['updatedAt'] is Timestamp)
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      topic: data['topic'],
      category: data['category'] ?? 'general',
      tags: List<String>.from(data['tags'] ?? []),
      allowComments: data['allowComments'] ?? true,
      allowEditing: data['allowEditing'] ?? true,
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? '',
      likes: (data['likes'] ?? 0) as int,
      views: (data['views'] ?? 0) as int,
    );
  }

  final String id;
  final String title;
  final String content;
  final String subject;
  final String ownerId;
  final List<String> collaborators;
  final bool isPublic;
  final int version;
  final String lastEditedBy;
  final DateTime lastEditedAt;
  final List<EditHistoryEntry> editHistory;
  final List<NoteComment> comments;
  final DateTime createdAt;
  final DateTime updatedAt;
  // Extended fields
  final String? topic;
  final String category;
  final List<String> tags;
  final bool allowComments;
  final bool allowEditing;
  final String authorId;
  final String authorName;
  final int likes;
  final int views;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'subject': subject,
      'ownerId': ownerId,
      'collaborators': collaborators,
      'isPublic': isPublic,
      'version': version,
      'lastEditedBy': lastEditedBy,
      'lastEditedAt': Timestamp.fromDate(lastEditedAt),
      'editHistory': editHistory.map((e) => e.toMap()).toList(),
      'comments': comments.map((c) => c.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'topic': topic,
      'category': category,
      'tags': tags,
      'allowComments': allowComments,
      'allowEditing': allowEditing,
      'authorId': authorId,
      'authorName': authorName,
      'likes': likes,
      'views': views,
    };
  }
}

class EditHistoryEntry {
  EditHistoryEntry({
    required this.id,
    required this.userId,
    required this.oldContent,
    required this.newContent,
    this.comment,
    required this.timestamp,
  });

  final String id;
  final String userId;
  final String oldContent;
  final String newContent;
  final String? comment;
  final DateTime timestamp;

  factory EditHistoryEntry.fromMap(Map<String, dynamic> map) {
    return EditHistoryEntry(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      oldContent: map['oldContent'] ?? '',
      newContent: map['newContent'] ?? '',
      comment: map['comment'],
      timestamp: map['timestamp'] is Timestamp
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'oldContent': oldContent,
      'newContent': newContent,
      'comment': comment,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

class NoteComment {
  NoteComment({
    required this.id,
    required this.noteId,
    required this.userId,
    required this.comment,
    this.replyToCommentId,
    required this.timestamp,
    required this.isEdited,
    required this.isDeleted,
  });

  final String id;
  final String noteId;
  final String userId;
  final String comment;
  final String? replyToCommentId;
  final DateTime timestamp;
  final bool isEdited;
  final bool isDeleted;

  factory NoteComment.fromMap(Map<String, dynamic> map) {
    return NoteComment(
      id: map['id'] ?? '',
      noteId: map['noteId'] ?? '',
      userId: map['userId'] ?? '',
      comment: map['comment'] ?? '',
      replyToCommentId: map['replyToCommentId'],
      timestamp: map['timestamp'] is Timestamp
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      isEdited: map['isEdited'] ?? false,
      isDeleted: map['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'noteId': noteId,
      'userId': userId,
      'comment': comment,
      'replyToCommentId': replyToCommentId,
      'timestamp': Timestamp.fromDate(timestamp),
      'isEdited': isEdited,
      'isDeleted': isDeleted,
    };
  }
}

class PeerReviewRequest {
  PeerReviewRequest({
    required this.id,
    required this.title,
    required this.content,
    required this.subject,
    required this.reviewType,
    required this.requesterId,
    required this.requestedReviewers,
    required this.deadline,
    required this.status,
    required this.reviews,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final String subject;
  final String reviewType;
  final String requesterId;
  final List<String> requestedReviewers;
  final DateTime deadline;
  final String status;
  final List<String> reviews;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'subject': subject,
      'reviewType': reviewType,
      'requesterId': requesterId,
      'requestedReviewers': requestedReviewers,
      'deadline': Timestamp.fromDate(deadline),
      'status': status,
      'reviews': reviews,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class PeerReview {
  PeerReview({
    required this.id,
    required this.requestId,
    required this.reviewerId,
    required this.review,
    required this.rating,
    required this.strengths,
    required this.improvements,
    required this.submittedAt,
  });

  final String id;
  final String requestId;
  final String reviewerId;
  final String review;
  final double rating;
  final List<String> strengths;
  final List<String> improvements;
  final DateTime submittedAt;

  Map<String, dynamic> toMap() {
    return {
      'requestId': requestId,
      'reviewerId': reviewerId,
      'review': review,
      'rating': rating,
      'strengths': strengths,
      'improvements': improvements,
      'submittedAt': Timestamp.fromDate(submittedAt),
    };
  }
}

class StudyBuddy {
  StudyBuddy({
    required this.id,
    required this.name,
    required this.email,
    required this.level,
    required this.subjects,
    required this.interests,
    required this.compatibilityScore,
    required this.isOnline,
    required this.lastActive,
    this.rating = 4.5,
    this.studySessionsCompleted = 0,
    this.bio = '',
    this.availability = 'any',
  });

  final String id;
  final String name;
  final String email;
  final String level;
  final List<String> subjects;
  final List<String> interests;
  final double compatibilityScore;
  final bool isOnline;
  final DateTime lastActive;
  // Extended fields for UI
  final double rating;
  final int studySessionsCompleted;
  final String bio;
  final String availability;
}

class StudyBuddyRequest {
  StudyBuddyRequest({
    required this.id,
    required this.requesterId,
    required this.requestedId,
    required this.status,
    required this.createdAt,
    this.respondedAt,
  });

  final String id;
  final String requesterId;
  final String requestedId;
  final String status;
  final DateTime createdAt;
  final DateTime? respondedAt;

  Map<String, dynamic> toMap() {
    return {
      'requesterId': requesterId,
      'requestedId': requestedId,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'respondedAt':
          respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
    };
  }
}

class StudyBuddyRelationship {
  StudyBuddyRelationship({
    required this.id,
    required this.userId1,
    required this.userId2,
    required this.status,
    required this.createdAt,
    required this.lastInteraction,
  });

  final String id;
  final String userId1;
  final String userId2;
  final String status;
  final DateTime createdAt;
  final DateTime lastInteraction;

  Map<String, dynamic> toMap() {
    return {
      'userId1': userId1,
      'userId2': userId2,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastInteraction': Timestamp.fromDate(lastInteraction),
    };
  }
}

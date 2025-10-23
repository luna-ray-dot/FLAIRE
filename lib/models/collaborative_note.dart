import 'package:cloud_firestore/cloud_firestore.dart';

// DEPRECATION NOTICE
// This legacy CollaborativeNote model is superseded by canonical models in `lib/models/social_learning.dart`.
// Prefer using `social_learning.CollaborativeNote` going forward. Retained temporarily for backward-compat.

/// Collaborative note model
class CollaborativeNote {
  CollaborativeNote({
    required this.id,
    required this.title,
    required this.content,
    required this.authorId,
    required this.authorName,
    required this.collaborators,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
    this.isPublic = false,
    this.courseId,
    this.subjectId,
    required this.metadata,
    required this.comments,
    this.version = 1,
    this.parentNoteId,
    required this.attachments,
  });

  factory CollaborativeNote.fromMap(Map<String, dynamic> map) {
    return CollaborativeNote(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      collaborators: List<String>.from(map['collaborators'] ?? []),
      tags: List<String>.from(map['tags'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isPublic: map['isPublic'] ?? false,
      courseId: map['courseId'],
      subjectId: map['subjectId'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
      comments: List<Map<String, dynamic>>.from(map['comments'] ?? []),
      version: map['version'] ?? 1,
      parentNoteId: map['parentNoteId'],
      attachments: List<String>.from(map['attachments'] ?? []),
    );
  }
  final String id;
  final String title;
  final String content;
  final String authorId;
  final String authorName;
  final List<String> collaborators;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPublic;
  final String? courseId;
  final String? subjectId;
  final Map<String, dynamic> metadata;
  final List<Map<String, dynamic>> comments;
  final int version;
  final String? parentNoteId;
  final List<String> attachments;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'authorId': authorId,
      'authorName': authorName,
      'collaborators': collaborators,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isPublic': isPublic,
      'courseId': courseId,
      'subjectId': subjectId,
      'metadata': metadata,
      'comments': comments,
      'version': version,
      'parentNoteId': parentNoteId,
      'attachments': attachments,
    };
  }

  CollaborativeNote copyWith({
    String? id,
    String? title,
    String? content,
    String? authorId,
    String? authorName,
    List<String>? collaborators,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPublic,
    String? courseId,
    String? subjectId,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? comments,
    int? version,
    String? parentNoteId,
    List<String>? attachments,
  }) {
    return CollaborativeNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      collaborators: collaborators ?? this.collaborators,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPublic: isPublic ?? this.isPublic,
      courseId: courseId ?? this.courseId,
      subjectId: subjectId ?? this.subjectId,
      metadata: metadata ?? this.metadata,
      comments: comments ?? this.comments,
      version: version ?? this.version,
      parentNoteId: parentNoteId ?? this.parentNoteId,
      attachments: attachments ?? this.attachments,
    );
  }
}

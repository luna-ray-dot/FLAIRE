import 'package:cloud_firestore/cloud_firestore.dart';

/// Note Snippet Model
/// Represents a small chunk of study notes related to a topic
/// Used to show relevant notes alongside weak spots in Review section
class NoteSnippet {
  final String id;
  final String userId;
  final String subject;
  final String topic;
  final String content;
  final String noteType; // 'summary', 'key_point', 'example', 'formula'
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> tags;
  final String? source; // 'manual', 'study_session', 'ai_generated'
  final int relevanceScore; // 0-100, calculated based on weak spot correlation
  // DIAGRAM FIELDS - Imagen 3 generated educational diagrams
  final String? diagramData; // Base64 encoded image data
  final String? diagramMimeType; // 'image/png' or 'image/jpeg'
  final String? diagramPrompt; // Prompt used to generate the diagram
  final bool diagramGenerated; // Whether diagram has been generated

  NoteSnippet({
    required this.id,
    required this.userId,
    required this.subject,
    required this.topic,
    required this.content,
    required this.noteType,
    required this.createdAt,
    required this.updatedAt,
    this.tags = const [],
    this.source,
    this.relevanceScore = 50,
    this.diagramData,
    this.diagramMimeType,
    this.diagramPrompt,
    this.diagramGenerated = false,
  });

  /// Create from Firestore document
  factory NoteSnippet.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NoteSnippet(
      id: doc.id,
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      topic: data['topic'] ?? '',
      content: data['content'] ?? '',
      noteType: data['noteType'] ?? 'summary',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      tags: List<String>.from(data['tags'] ?? []),
      source: data['source'],
      relevanceScore: (data['relevanceScore'] as num?)?.toInt() ?? 50,
      diagramData: data['diagramData'] as String?,
      diagramMimeType: data['diagramMimeType'] as String?,
      diagramPrompt: data['diagramPrompt'] as String?,
      diagramGenerated: data['diagramGenerated'] as bool? ?? false,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subject': subject,
      'topic': topic,
      'content': content,
      'noteType': noteType,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'tags': tags,
      'source': source,
      'relevanceScore': relevanceScore,
      'diagramData': diagramData,
      'diagramMimeType': diagramMimeType,
      'diagramPrompt': diagramPrompt,
      'diagramGenerated': diagramGenerated,
    };
  }

  /// Get icon for note type
  String get icon {
    switch (noteType) {
      case 'summary':
        return '📝';
      case 'key_point':
        return '🔑';
      case 'example':
        return '💡';
      case 'formula':
        return '🔢';
      default:
        return '📄';
    }
  }

  /// Get truncated content for preview (first 100 chars)
  String get preview {
    if (content.length <= 100) return content;
    return '${content.substring(0, 100)}...';
  }

  /// Copy with method for immutability
  NoteSnippet copyWith({
    String? id,
    String? userId,
    String? subject,
    String? topic,
    String? content,
    String? noteType,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? tags,
    String? source,
    int? relevanceScore,
    String? diagramData,
    String? diagramMimeType,
    String? diagramPrompt,
    bool? diagramGenerated,
  }) {
    return NoteSnippet(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subject: subject ?? this.subject,
      topic: topic ?? this.topic,
      content: content ?? this.content,
      noteType: noteType ?? this.noteType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      source: source ?? this.source,
      relevanceScore: relevanceScore ?? this.relevanceScore,
      diagramData: diagramData ?? this.diagramData,
      diagramMimeType: diagramMimeType ?? this.diagramMimeType,
      diagramPrompt: diagramPrompt ?? this.diagramPrompt,
      diagramGenerated: diagramGenerated ?? this.diagramGenerated,
    );
  }
}

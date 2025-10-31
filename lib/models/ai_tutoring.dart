import 'package:cloud_firestore/cloud_firestore.dart';

class TutoringSession {
  TutoringSession({
    required this.id,
    required this.userId,
    required this.question,
    required this.response,
    required this.explanation,
    required this.examples,
    required this.subject,
    required this.difficulty,
    required this.timestamp,
    this.isHelpful,
    this.isPinned = false,
    this.imageUrl,
    this.isEdited = false,
    this.originalQuestion,
  });

  factory TutoringSession.fromMap(Map<String, dynamic> map) {
    return TutoringSession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      question: map['question'] ?? '',
      response: map['response'] ?? '',
      explanation: map['explanation'] ?? '',
      examples: List<String>.from(map['examples'] ?? const []),
      subject: map['subject'] ?? 'general',
      difficulty: map['difficulty'] ?? 'beginner',
      timestamp: (map['timestamp'] is Timestamp)
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
              DateTime.now(),
      isHelpful: map['isHelpful'],
      isPinned: map['isPinned'] ?? false,
      imageUrl: map['imageUrl'],
      isEdited: map['isEdited'] ?? false,
      originalQuestion: map['originalQuestion'],
    );
  }

  TutoringSession copyWith({
    String? id,
    String? userId,
    String? question,
    String? response,
    String? explanation,
    List<String>? examples,
    String? subject,
    String? difficulty,
    DateTime? timestamp,
    bool? isHelpful,
    bool? isPinned,
    String? imageUrl,
    bool? isEdited,
    String? originalQuestion,
  }) {
    return TutoringSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      question: question ?? this.question,
      response: response ?? this.response,
      explanation: explanation ?? this.explanation,
      examples: examples ?? this.examples,
      subject: subject ?? this.subject,
      difficulty: difficulty ?? this.difficulty,
      timestamp: timestamp ?? this.timestamp,
      isHelpful: isHelpful ?? this.isHelpful,
      isPinned: isPinned ?? this.isPinned,
      imageUrl: imageUrl ?? this.imageUrl,
      isEdited: isEdited ?? this.isEdited,
      originalQuestion: originalQuestion ?? this.originalQuestion,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'question': question,
      'response': response,
      'explanation': explanation,
      'examples': examples,
      'subject': subject,
      'difficulty': difficulty,
      'timestamp': Timestamp.fromDate(timestamp),
      'isHelpful': isHelpful,
      'isPinned': isPinned,
      'imageUrl': imageUrl,
      'isEdited': isEdited,
      'originalQuestion': originalQuestion,
    };
  }

  final String id;
  final String userId;
  final String question;
  final String response;
  final String explanation;
  final List<String> examples;
  final String subject;
  final String difficulty;
  final DateTime timestamp;
  final bool? isHelpful;
  final bool isPinned;
  final String? imageUrl;
  final bool isEdited;
  final String? originalQuestion;
}

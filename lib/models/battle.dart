import 'package:cloud_firestore/cloud_firestore.dart';

class Battle {
  Battle({
    required this.id,
    required this.hostId,
    required this.subjectId,
    required this.difficulty,
    required this.questionCount,
    required this.timePerQuestion,
    required this.status,
    required this.participants,
    required this.currentQuestion,
    required this.questions,
    required this.results,
    required this.createdAt,
    this.startedAt,
    this.endedAt,
    required this.settings,
  });

  factory Battle.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Battle(
      id: doc.id,
      hostId: data['hostId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      difficulty: data['difficulty'] ?? '',
      questionCount: (data['questionCount'] ?? 0) as int,
      timePerQuestion: (data['timePerQuestion'] ?? 0) as int,
      status: data['status'] ?? 'waiting',
      participants: List<String>.from(data['participants'] ?? const []),
      currentQuestion: (data['currentQuestion'] ?? 0) as int,
      questions: List<Map<String, dynamic>>.from(data['questions'] ?? const []),
      results: Map<String, dynamic>.from(data['results'] ?? const {}),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
      settings: Map<String, dynamic>.from(data['settings'] ?? const {}),
    );
  }

  final String id;
  final String hostId;
  final String subjectId;
  final String difficulty;
  final int questionCount;
  final int timePerQuestion;
  final String status;
  final List<String> participants;
  final int currentQuestion;
  final List<Map<String, dynamic>> questions;
  final Map<String, dynamic> results;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final Map<String, dynamic> settings;

  Map<String, dynamic> toFirestore() {
    return {
      'hostId': hostId,
      'subjectId': subjectId,
      'difficulty': difficulty,
      'questionCount': questionCount,
      'timePerQuestion': timePerQuestion,
      'status': status,
      'participants': participants,
      'currentQuestion': currentQuestion,
      'questions': questions,
      'results': results,
      'createdAt': Timestamp.fromDate(createdAt),
      'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
      'settings': settings,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Flashcard session model for tracking study sessions
class FlashcardSession {
  FlashcardSession({
    required this.id,
    required this.userId,
    required this.subject,
    required this.topic,
    required this.flashcards,
    required this.reviewCards,
    required this.startTime,
    this.endTime,
    required this.totalCards,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.accuracy,
    required this.timeSpent,
    required this.performanceData,
    required this.sessionGoals,
    required this.successCriteria,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from Firestore document
  factory FlashcardSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FlashcardSession(
      id: doc.id,
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      topic: data['topic'] ?? '',
      flashcards: (data['flashcards'] as List<dynamic>?)
              ?.map((f) => Flashcard.fromMap(f as Map<String, dynamic>))
              .toList() ??
          [],
      reviewCards: (data['reviewCards'] as List<dynamic>?)
              ?.map((f) => Flashcard.fromMap(f as Map<String, dynamic>))
              .toList() ??
          [],
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      totalCards: data['totalCards'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      incorrectAnswers: data['incorrectAnswers'] ?? 0,
      accuracy: (data['accuracy'] ?? 0.0).toDouble(),
      timeSpent: data['timeSpent'] ?? 0,
      performanceData: Map<String, dynamic>.from(data['performanceData'] ?? {}),
      sessionGoals: List<String>.from(data['sessionGoals'] ?? []),
      successCriteria: Map<String, dynamic>.from(data['successCriteria'] ?? {}),
      status: data['status'] ?? 'active',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final String subject;
  final String topic;
  final List<Flashcard> flashcards;
  final List<Flashcard> reviewCards;
  final DateTime startTime;
  final DateTime? endTime;
  final int totalCards;
  final int correctAnswers;
  final int incorrectAnswers;
  final double accuracy;
  final int timeSpent; // in seconds
  final Map<String, dynamic> performanceData;
  final List<String> sessionGoals;
  final Map<String, dynamic> successCriteria;
  final String status; // 'active', 'completed', 'abandoned'
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subject': subject,
      'topic': topic,
      'flashcards': flashcards.map((f) => f.toMap()).toList(),
      'reviewCards': reviewCards.map((f) => f.toMap()).toList(),
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'totalCards': totalCards,
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'accuracy': accuracy,
      'timeSpent': timeSpent,
      'performanceData': performanceData,
      'sessionGoals': sessionGoals,
      'successCriteria': successCriteria,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  FlashcardSession copyWith({
    String? id,
    String? userId,
    String? subject,
    String? topic,
    List<Flashcard>? flashcards,
    List<Flashcard>? reviewCards,
    DateTime? startTime,
    DateTime? endTime,
    int? totalCards,
    int? correctAnswers,
    int? incorrectAnswers,
    double? accuracy,
    int? timeSpent,
    Map<String, dynamic>? performanceData,
    List<String>? sessionGoals,
    Map<String, dynamic>? successCriteria,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FlashcardSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subject: subject ?? this.subject,
      topic: topic ?? this.topic,
      flashcards: flashcards ?? this.flashcards,
      reviewCards: reviewCards ?? this.reviewCards,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      totalCards: totalCards ?? this.totalCards,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      incorrectAnswers: incorrectAnswers ?? this.incorrectAnswers,
      accuracy: accuracy ?? this.accuracy,
      timeSpent: timeSpent ?? this.timeSpent,
      performanceData: performanceData ?? this.performanceData,
      sessionGoals: sessionGoals ?? this.sessionGoals,
      successCriteria: successCriteria ?? this.successCriteria,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Check if session meets success criteria
  bool meetsSuccessCriteria() {
    final minCorrect = successCriteria['minCorrectAnswers'] ?? 0;
    final targetAccuracy = successCriteria['targetAccuracy'] ?? 0.0;

    return correctAnswers >= minCorrect && accuracy >= targetAccuracy;
  }

  /// Get session duration in minutes
  double get durationInMinutes => timeSpent / 60.0;

  /// Get completion percentage
  double get completionPercentage {
    if (totalCards == 0) return 0.0;
    return (correctAnswers + incorrectAnswers) / totalCards;
  }

  @override
  String toString() {
    return 'FlashcardSession(id: $id, subject: $subject, topic: $topic, accuracy: $accuracy, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FlashcardSession &&
        other.id == id &&
        other.userId == userId &&
        other.subject == subject &&
        other.topic == topic;
  }

  @override
  int get hashCode {
    return id.hashCode ^ userId.hashCode ^ subject.hashCode ^ topic.hashCode;
  }
}

/// Individual flashcard model - CONCEPT-TEST FORMAT (Learn-Then-Test)
///
/// PRIMARY FORMAT: Concept-Test Flashcard
/// - FRONT: Study material (conceptNotes) - User reads and learns
/// - BACK: Question with multiple choice options - User answers, system grades
///
/// The old question/answer format is maintained for backward compatibility
/// but conceptNotes, options, and correctAnswerIndex are the primary fields.
class Flashcard {
  Flashcard({
    required this.id,
    // DEPRECATED: Use conceptNotes for study material
    required this.question,
    // DEPRECATED: Use options[correctAnswerIndex] for answer
    required this.answer,
    required this.type,
    required this.difficulty,
    required this.isReview,
    this.originalCardId,
    required this.hints,
    required this.explanation,
    required this.tags,
    this.userAnswer,
    this.isCorrect,
    this.timeSpent,
    this.answeredAt,
    // DIAGRAM FIELDS
    this.diagramData,
    this.diagramMimeType,
    this.diagramPrompt,
    this.diagramGenerated,
    // CONCEPT-TEST FIELDS (Primary)
    this.concept,
    this.conceptNotes,
    this.example,
    this.options,
    this.correctAnswerIndex,
    // IMAGE OCCLUSION FIELDS
    this.occlusionImageUrl,
    this.occlusionRegions,
  });

  /// Helper method to convert difficulty from both string and numeric formats
  static String _parseDifficulty(dynamic value) {
    if (value is String) return value;
    if (value is num) {
      // Convert numeric difficulty to string representation
      // 0.0-0.5 = easy, 0.6-1.5 = medium, 1.6+ = hard
      if (value <= 0.5) return 'easy';
      if (value <= 1.5) return 'medium';
      return 'hard';
    }
    return 'medium'; // default
  }

  /// Create from map
  factory Flashcard.fromMap(Map<String, dynamic> map) {
    return Flashcard(
      id: map['id'] ?? '',
      question: map['question'] ?? map['conceptNotes'] ?? '',
      answer: map['answer'] ?? '',
      type: map['type'] ?? 'concept_test',
      difficulty: _parseDifficulty(map['difficulty']),
      isReview: map['isReview'] ?? false,
      originalCardId: map['originalCardId'],
      hints: List<String>.from(map['hints'] ?? []),
      explanation: map['explanation'] ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      userAnswer: map['userAnswer'],
      isCorrect: map['isCorrect'],
      timeSpent: map['timeSpent'],
      answeredAt:
          map['answeredAt'] != null ? DateTime.parse(map['answeredAt']) : null,
      // DIAGRAM FIELDS
      diagramData: map['diagramData'],
      diagramMimeType: map['diagramMimeType'],
      diagramPrompt: map['diagramPrompt'],
      diagramGenerated: map['diagramGenerated'],
      // CONCEPT-TEST FIELDS
      concept: map['concept'],
      conceptNotes: map['conceptNotes'],
      example: map['example'],
      options:
          map['options'] != null ? List<String>.from(map['options']) : null,
      correctAnswerIndex: map['correctAnswerIndex'] ?? map['correctAnswer'],
      // IMAGE OCCLUSION FIELDS
      occlusionImageUrl: map['occlusionImageUrl'],
      occlusionRegions: map['occlusionRegions'] != null
          ? List<Map<String, dynamic>>.from((map['occlusionRegions'] as List)
              .map((r) => Map<String, dynamic>.from(r)))
          : null,
    );
  }
  final String id;
  // DEPRECATED: Use conceptNotes instead
  final String question;
  // DEPRECATED: Use options[correctAnswerIndex] instead
  final String answer;
  final String
      type; // 'concept_test' (default), 'definition', 'concept', 'example', 'problem', 'review'
  final String difficulty; // 'easy', 'medium', 'hard'
  final bool isReview;
  final String? originalCardId;
  final List<String> hints;
  final String explanation;
  final List<String> tags;
  final String? userAnswer;
  final bool? isCorrect;
  final int? timeSpent; // in seconds
  final DateTime? answeredAt;
  // DIAGRAM FIELDS - Imagen 3 generated diagrams
  final String? diagramData; // Base64 encoded image data
  final String? diagramMimeType; // e.g., 'image/png'
  final String? diagramPrompt; // Original prompt used to generate diagram
  final bool? diagramGenerated; // Whether diagram was successfully generated
  // CONCEPT-TEST FIELDS (Primary)
  final String? concept; // Concept title/name
  final String? conceptNotes; // Study material (shown on front)
  final String? example; // Practical example
  final List<String>? options; // Multiple choice options (4 options)
  final int? correctAnswerIndex; // Index of correct option (0-3)

  // IMAGE OCCLUSION FIELDS - For image-based flashcards
  final String? occlusionImageUrl; // URL or base64 of the source image
  final List<Map<String, dynamic>>? occlusionRegions; // Hidden regions data

  /// Check if this is an image occlusion card
  bool get isImageOcclusion =>
      type == 'image_occlusion' &&
      (occlusionImageUrl != null || diagramData != null);

  // ============================================================================
  // HELPER GETTERS FOR UNIFIED ACCESS
  // ============================================================================

  /// Get the display content for the FRONT of the card (study material)
  /// Alias: displayContent
  String get displayFront =>
      conceptNotes?.isNotEmpty == true ? conceptNotes! : question;

  /// Alias for displayFront - used in widgets for LEARNING PHASE
  String get displayContent => displayFront;

  /// Get the display content for the BACK of the card (question/test)
  String get displayQuestion =>
      question.isNotEmpty ? question : (concept ?? '');

  /// Alias for displayQuestion - used in widgets for TESTING PHASE
  String get testContent => displayQuestion;

  /// Get the title/header for the card
  String get displayTitle => concept?.isNotEmpty == true ? concept! : '';

  /// Check if this is a concept-test flashcard
  bool get isConceptTest =>
      type == 'concept_test' && conceptNotes != null && options != null;

  /// Get all options for multiple choice
  List<String> get displayOptions =>
      options ?? [answer, 'Option B', 'Option C', 'Option D'];

  /// Get the correct answer text
  String get correctAnswerText {
    if (options != null &&
        correctAnswerIndex != null &&
        correctAnswerIndex! < options!.length) {
      return options![correctAnswerIndex!];
    }
    return answer;
  }

  /// Check if selected answer is correct
  bool checkAnswer(int selectedIndex) => selectedIndex == correctAnswerIndex;

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'answer': answer,
      'type': type,
      'difficulty': difficulty,
      'isReview': isReview,
      'originalCardId': originalCardId,
      'hints': hints,
      'explanation': explanation,
      'tags': tags,
      'userAnswer': userAnswer,
      'isCorrect': isCorrect,
      'timeSpent': timeSpent,
      'answeredAt': answeredAt?.toIso8601String(),
      // DIAGRAM FIELDS
      'diagramData': diagramData,
      'diagramMimeType': diagramMimeType,
      'diagramPrompt': diagramPrompt,
      'diagramGenerated': diagramGenerated,
      // CONCEPT-TEST FIELDS
      'concept': concept,
      'conceptNotes': conceptNotes,
      'example': example,
      'options': options,
      'correctAnswerIndex': correctAnswerIndex,
      // IMAGE OCCLUSION FIELDS
      'occlusionImageUrl': occlusionImageUrl,
      'occlusionRegions': occlusionRegions,
    };
  }

  /// Create a copy with updated fields
  Flashcard copyWith({
    String? id,
    String? question,
    String? answer,
    String? type,
    String? difficulty,
    bool? isReview,
    String? originalCardId,
    List<String>? hints,
    String? explanation,
    List<String>? tags,
    String? userAnswer,
    bool? isCorrect,
    int? timeSpent,
    DateTime? answeredAt,
    // DIAGRAM FIELDS
    String? diagramData,
    String? diagramMimeType,
    String? diagramPrompt,
    bool? diagramGenerated,
    // CONCEPT-TEST FIELDS
    String? concept,
    String? conceptNotes,
    String? example,
    List<String>? options,
    int? correctAnswerIndex,
    // IMAGE OCCLUSION FIELDS
    String? occlusionImageUrl,
    List<Map<String, dynamic>>? occlusionRegions,
  }) {
    return Flashcard(
      id: id ?? this.id,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      type: type ?? this.type,
      difficulty: difficulty ?? this.difficulty,
      isReview: isReview ?? this.isReview,
      originalCardId: originalCardId ?? this.originalCardId,
      hints: hints ?? this.hints,
      explanation: explanation ?? this.explanation,
      tags: tags ?? this.tags,
      userAnswer: userAnswer ?? this.userAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
      timeSpent: timeSpent ?? this.timeSpent,
      answeredAt: answeredAt ?? this.answeredAt,
      // DIAGRAM FIELDS
      diagramData: diagramData ?? this.diagramData,
      diagramMimeType: diagramMimeType ?? this.diagramMimeType,
      diagramPrompt: diagramPrompt ?? this.diagramPrompt,
      diagramGenerated: diagramGenerated ?? this.diagramGenerated,
      // CONCEPT-TEST FIELDS
      concept: concept ?? this.concept,
      conceptNotes: conceptNotes ?? this.conceptNotes,
      example: example ?? this.example,
      options: options ?? this.options,
      correctAnswerIndex: correctAnswerIndex ?? this.correctAnswerIndex,
      // IMAGE OCCLUSION FIELDS
      occlusionImageUrl: occlusionImageUrl ?? this.occlusionImageUrl,
      occlusionRegions: occlusionRegions ?? this.occlusionRegions,
    );
  }

  @override
  String toString() {
    return 'Flashcard(id: $id, question: $question, type: $type, difficulty: $difficulty)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Flashcard &&
        other.id == id &&
        other.question == question &&
        other.answer == answer;
  }

  @override
  int get hashCode {
    return id.hashCode ^ question.hashCode ^ answer.hashCode;
  }
}

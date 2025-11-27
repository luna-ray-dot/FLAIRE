class ExamQuestion {
  ExamQuestion({
    required this.id,
    required this.question,
    required this.questionType,
    this.options,
    this.correctAnswer,
    this.explanation,
    required this.points,
    required this.timeLimit,
    required this.difficulty,
    required this.subject,
    this.tags = const [],
    // DIAGRAM FIELDS - Imagen 3 generated diagrams
    this.diagramData,
    this.diagramMimeType,
    this.diagramPrompt,
    this.diagramGenerated,
    // DOCUMENT REFERENCE - for diagram-based questions
    this.documentReference,
    this.documentPageNumber,
  });

  factory ExamQuestion.fromJson(Map<String, dynamic> json) {
    return ExamQuestion(
      id: json['id'] ?? '',
      question: json['question'] ?? '',
      questionType: json['questionType'] ?? 'multiple_choice',
      options:
          json['options'] != null ? List<String>.from(json['options']) : null,
      correctAnswer: json['correctAnswer'],
      explanation: json['explanation'],
      points: json['points'] ?? 1,
      timeLimit: json['timeLimit'] ?? 60,
      difficulty: json['difficulty'] ?? 'medium',
      subject: json['subject'] ?? '',
      tags: List<String>.from(json['tags'] ?? []),
      // DIAGRAM FIELDS
      diagramData: json['diagramData'],
      diagramMimeType: json['diagramMimeType'],
      diagramPrompt: json['diagramPrompt'],
      diagramGenerated: json['diagramGenerated'],
      // DOCUMENT REFERENCE
      documentReference: json['documentReference'],
      documentPageNumber: json['documentPageNumber'],
    );
  }

  /// Create from Map (alias for fromJson)
  factory ExamQuestion.fromMap(Map<String, dynamic> data) {
    return ExamQuestion.fromJson(data);
  }
  final String id;
  final String question;
  final String
      questionType; // 'multiple_choice', 'true_false', 'essay', 'fill_blank'
  final List<String>? options; // for multiple choice
  final String? correctAnswer;
  final String? explanation;
  final int points;
  final int timeLimit; // in seconds
  final String difficulty;
  final String subject;
  final List<String> tags;
  // DIAGRAM FIELDS - Imagen 3 generated diagrams
  final String? diagramData; // Base64 encoded image data
  final String? diagramMimeType; // e.g., 'image/png'
  final String? diagramPrompt; // Original prompt used to generate diagram
  final bool? diagramGenerated; // Whether diagram was successfully generated
  // DOCUMENT REFERENCE - for diagram-based questions
  final String? documentReference; // Reference to source document
  final int? documentPageNumber; // Page number in source document

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'questionType': questionType,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'points': points,
      'timeLimit': timeLimit,
      'difficulty': difficulty,
      'subject': subject,
      'tags': tags,
      // DIAGRAM FIELDS
      'diagramData': diagramData,
      'diagramMimeType': diagramMimeType,
      'diagramPrompt': diagramPrompt,
      'diagramGenerated': diagramGenerated,
      // DOCUMENT REFERENCE
      'documentReference': documentReference,
      'documentPageNumber': documentPageNumber,
    };
  }

  /// Check if this question has a diagram
  bool get hasDiagram => diagramData != null && diagramData!.isNotEmpty;

  /// Check if this question references a document
  bool get hasDocumentReference =>
      documentReference != null && documentReference!.isNotEmpty;
}

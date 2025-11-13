import 'package:cloud_firestore/cloud_firestore.dart';

/// Exam status enum
enum ExamStatus {
  notStarted,
  inProgress,
  completed,
  graded,
  draft,
  expired,
}

/// Exam model for storing exam data and results
class Exam {
  Exam({
    required this.id,
    required this.userId,
    this.type = 'weekly_auto_generated', // Default to AI-generated
    required this.title,
    required this.subject,
    required this.totalPoints,
    required this.timeLimit,
    required this.questions,
    required this.topics,
    required this.difficultyDistribution,
    required this.instructions,
    required this.passingScore,
    required this.status,
    this.startTime,
    this.endTime,
    this.timeSpent,
    this.score,
    this.percentage,
    this.passed,
    this.analysis,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from Firestore document
  factory Exam.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Exam(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: data['type'] ?? 'weekly_auto_generated',
      title: data['title'] ?? '',
      subject: data['subject'] ?? '',
      totalPoints: data['totalPoints'] ?? 0,
      timeLimit: data['timeLimit'] ?? 60,
      questions: (data['questions'] as List<dynamic>?)
              ?.map((q) => ExamQuestion.fromMap(q as Map<String, dynamic>))
              .toList() ??
          [],
      topics: List<String>.from(data['topics'] ?? []),
      difficultyDistribution:
          Map<String, int>.from(data['difficultyDistribution'] ?? {}),
      instructions: data['instructions'] ?? '',
      passingScore: data['passingScore'] ?? 70,
      status: data['status'] ?? 'draft',
      startTime: data['startTime'] != null
          ? (data['startTime'] as Timestamp).toDate()
          : null,
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      timeSpent: data['timeSpent'],
      score: data['score'],
      percentage: data['percentage']?.toDouble(),
      passed: data['passed'],
      analysis: data['analysis'] != null
          ? Map<String, dynamic>.from(data['analysis'])
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  /// Create from Map
  factory Exam.fromMap(Map<String, dynamic> data) {
    return Exam(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      type: data['type'] ?? 'weekly_auto_generated',
      title: data['title'] ?? '',
      subject: data['subject'] ?? '',
      totalPoints: data['totalPoints'] ?? 0,
      timeLimit: data['timeLimit'] ?? 60,
      questions: (data['questions'] as List<dynamic>?)
              ?.map((q) => ExamQuestion.fromMap(q as Map<String, dynamic>))
              .toList() ??
          [],
      topics: List<String>.from(data['topics'] ?? []),
      difficultyDistribution:
          Map<String, int>.from(data['difficultyDistribution'] ?? {}),
      instructions: data['instructions'] ?? '',
      passingScore: data['passingScore'] ?? 70,
      status: data['status'] ?? 'draft',
      startTime: data['startTime'] != null
          ? (data['startTime'] is Timestamp
              ? (data['startTime'] as Timestamp).toDate()
              : DateTime.parse(data['startTime']))
          : null,
      endTime: data['endTime'] != null
          ? (data['endTime'] is Timestamp
              ? (data['endTime'] as Timestamp).toDate()
              : DateTime.parse(data['endTime']))
          : null,
      timeSpent: data['timeSpent'],
      score: data['score'],
      percentage: data['percentage']?.toDouble(),
      passed: data['passed'],
      analysis: data['analysis'] != null
          ? Map<String, dynamic>.from(data['analysis'])
          : null,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String type; // 'weekly_auto_generated', 'practice', 'manual' (legacy)
  final String title;
  final String subject;
  final int totalPoints;
  final int timeLimit; // in minutes
  final List<ExamQuestion> questions;
  final List<String> topics;
  final Map<String, int> difficultyDistribution;
  final String instructions;
  final int passingScore;
  final String status; // 'draft', 'active', 'completed', 'graded'
  final DateTime? startTime;
  final DateTime? endTime;
  final int? timeSpent; // in seconds
  final int? score;
  final double? percentage;
  final bool? passed;
  final Map<String, dynamic>? analysis;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': type,
      'title': title,
      'subject': subject,
      'totalPoints': totalPoints,
      'timeLimit': timeLimit,
      'questions': questions.map((q) => q.toMap()).toList(),
      'topics': topics,
      'difficultyDistribution': difficultyDistribution,
      'instructions': instructions,
      'passingScore': passingScore,
      'status': status,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'timeSpent': timeSpent,
      'score': score,
      'percentage': percentage,
      'passed': passed,
      'analysis': analysis,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  Exam copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? subject,
    int? totalPoints,
    int? timeLimit,
    List<ExamQuestion>? questions,
    List<String>? topics,
    Map<String, int>? difficultyDistribution,
    String? instructions,
    int? passingScore,
    String? status,
    DateTime? startTime,
    DateTime? endTime,
    int? timeSpent,
    int? score,
    double? percentage,
    bool? passed,
    Map<String, dynamic>? analysis,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Exam(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      totalPoints: totalPoints ?? this.totalPoints,
      timeLimit: timeLimit ?? this.timeLimit,
      questions: questions ?? this.questions,
      topics: topics ?? this.topics,
      difficultyDistribution:
          difficultyDistribution ?? this.difficultyDistribution,
      instructions: instructions ?? this.instructions,
      passingScore: passingScore ?? this.passingScore,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      timeSpent: timeSpent ?? this.timeSpent,
      score: score ?? this.score,
      percentage: percentage ?? this.percentage,
      passed: passed ?? this.passed,
      analysis: analysis ?? this.analysis,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get total questions count
  int get totalQuestions => questions.length;

  /// Get exam duration in minutes
  double? get durationInMinutes => timeSpent != null ? timeSpent! / 60.0 : null;

  /// Check if exam is completed
  bool get isCompleted => status == 'completed' || status == 'graded';

  /// Check if exam is passed
  bool get isPassed => passed ?? false;

  /// Get remaining time in seconds
  int? get remainingTime {
    if (startTime == null || timeSpent == null) return null;
    final elapsed = timeSpent!;
    final total = timeLimit * 60; // Convert minutes to seconds
    return total - elapsed;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'subject': subject,
      'totalPoints': totalPoints,
      'timeLimit': timeLimit,
      'questions': questions.map((q) => q.toMap()).toList(),
      'topics': topics,
      'difficultyDistribution': difficultyDistribution,
      'instructions': instructions,
      'passingScore': passingScore,
      'status': status,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'timeSpent': timeSpent,
      'score': score,
      'percentage': percentage,
      'passed': passed,
      'analysis': analysis,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  @override
  String toString() {
    return 'Exam(id: $id, title: $title, subject: $subject, status: $status, score: $score)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Exam &&
        other.id == id &&
        other.userId == userId &&
        other.title == title;
  }

  @override
  int get hashCode {
    return id.hashCode ^ userId.hashCode ^ title.hashCode;
  }

  // Additional getters for UI compatibility
  String get subjectId => subject; // Alias for subject
  int get durationMinutes => timeLimit; // Alias for timeLimit
  String get difficulty => 'medium'; // Default difficulty
  bool get isProctored => false; // Default to false
  // Legacy/compatibility getters used by older screens
  String get description => instructions; // Older screens use description
  int get duration => timeLimit; // Older screens use duration (minutes)
  int get attempts => 1; // Default attempts if not tracked per exam
}

/// Exam question model
class ExamQuestion {
  ExamQuestion({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.points,
    required this.difficulty,
    required this.topic,
    required this.explanation,
    required this.hints,
    this.userAnswer,
    this.isCorrect,
    this.timeSpent,
    this.answeredAt,
    // Essay question fields
    this.rubric,
    this.minWords,
    this.maxWords,
    this.keyPoints,
    // Code question fields
    this.programmingLanguage,
    this.starterCode,
    this.testCases,
    this.expectedOutput,
    // Math question fields
    this.latexFormula,
    this.requiresWorkShown,
    this.acceptableFormats,
    this.workShown,
    // Matching question fields
    this.matchingPairs,
    this.matchingOptions,
    // Partial credit fields
    this.allowPartialCredit,
    this.partialCreditRubric,
    this.pointsEarned,
  });

  /// Create from map
  factory ExamQuestion.fromMap(Map<String, dynamic> map) {
    return ExamQuestion(
      id: map['id'] ?? '',
      type: map['type'] ?? 'multiple_choice',
      question: map['question'] ?? '',
      options: List<String>.from(map['options'] ?? []),
      correctAnswer: map['correctAnswer'] ?? '',
      points: map['points'] ?? 0,
      difficulty: map['difficulty'] ?? 'medium',
      topic: map['topic'] ?? '',
      explanation: map['explanation'] ?? '',
      hints: List<String>.from(map['hints'] ?? []),
      userAnswer: map['userAnswer'],
      isCorrect: map['isCorrect'],
      timeSpent: map['timeSpent'],
      answeredAt:
          map['answeredAt'] != null ? DateTime.parse(map['answeredAt']) : null,
      // Essay fields
      rubric: map['rubric'],
      minWords: map['minWords'],
      maxWords: map['maxWords'],
      keyPoints:
          map['keyPoints'] != null ? List<String>.from(map['keyPoints']) : null,
      // Code fields
      programmingLanguage: map['programmingLanguage'],
      starterCode: map['starterCode'],
      testCases: map['testCases'] != null
          ? List<Map<String, dynamic>>.from(map['testCases'])
          : null,
      expectedOutput: map['expectedOutput'],
      // Math fields
      latexFormula: map['latexFormula'],
      requiresWorkShown: map['requiresWorkShown'],
      acceptableFormats: map['acceptableFormats'] != null
          ? List<String>.from(map['acceptableFormats'])
          : null,
      workShown: map['workShown'],
      // Matching fields
      matchingPairs: map['matchingPairs'] != null
          ? Map<String, String>.from(map['matchingPairs'])
          : null,
      matchingOptions: map['matchingOptions'] != null
          ? List<String>.from(map['matchingOptions'])
          : null,
      // Partial credit
      allowPartialCredit: map['allowPartialCredit'] ?? false,
      partialCreditRubric: map['partialCreditRubric'] != null
          ? Map<String, int>.from(map['partialCreditRubric'])
          : null,
      pointsEarned: map['pointsEarned']?.toDouble(),
    );
  }
  final String id;
  final String
      type; // 'multiple_choice', 'true_false', 'short_answer', 'essay', 'code', 'math', 'matching', 'fill_blank'
  final String question;
  final List<String> options;
  final String correctAnswer;
  final int points;
  final String difficulty; // 'easy', 'medium', 'hard'
  final String topic;
  final String explanation;
  final List<String> hints;
  final String? userAnswer;
  final bool? isCorrect;
  final int? timeSpent; // in seconds
  final DateTime? answeredAt;

  // Essay question specific fields
  final String? rubric; // Grading rubric in markdown format
  final int? minWords; // Minimum word count
  final int? maxWords; // Maximum word count
  final List<String>? keyPoints; // Key points that should be covered

  // Code question specific fields
  final String? programmingLanguage; // e.g., 'python', 'java', 'javascript'
  final String? starterCode; // Template code for students
  final List<Map<String, dynamic>>?
      testCases; // Test cases: [{'input': ..., 'expectedOutput': ...}]
  final String? expectedOutput; // Expected output for validation

  // Math question specific fields
  final String? latexFormula; // LaTeX formula for rendering
  final bool? requiresWorkShown; // Whether work must be shown
  final List<String>? acceptableFormats; // Acceptable answer formats
  final String? workShown; // Student's work (if required)

  // Matching question specific fields
  final Map<String, String>?
      matchingPairs; // Correct pairs: {'term1': 'def1', ...}
  final List<String>? matchingOptions; // All options to match from

  // Partial credit fields
  final bool? allowPartialCredit; // Whether partial credit is allowed
  final Map<String, int>?
      partialCreditRubric; // Points breakdown: {'criterion1': 2, 'criterion2': 3}
  final double? pointsEarned; // Actual points earned (can be fractional)

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'points': points,
      'difficulty': difficulty,
      'topic': topic,
      'explanation': explanation,
      'hints': hints,
      'userAnswer': userAnswer,
      'isCorrect': isCorrect,
      'timeSpent': timeSpent,
      'answeredAt': answeredAt?.toIso8601String(),
      // Essay fields
      if (rubric != null) 'rubric': rubric,
      if (minWords != null) 'minWords': minWords,
      if (maxWords != null) 'maxWords': maxWords,
      if (keyPoints != null) 'keyPoints': keyPoints,
      // Code fields
      if (programmingLanguage != null)
        'programmingLanguage': programmingLanguage,
      if (starterCode != null) 'starterCode': starterCode,
      if (testCases != null) 'testCases': testCases,
      if (expectedOutput != null) 'expectedOutput': expectedOutput,
      // Math fields
      if (latexFormula != null) 'latexFormula': latexFormula,
      if (requiresWorkShown != null) 'requiresWorkShown': requiresWorkShown,
      if (acceptableFormats != null) 'acceptableFormats': acceptableFormats,
      if (workShown != null) 'workShown': workShown,
      // Matching fields
      if (matchingPairs != null) 'matchingPairs': matchingPairs,
      if (matchingOptions != null) 'matchingOptions': matchingOptions,
      // Partial credit
      if (allowPartialCredit != null) 'allowPartialCredit': allowPartialCredit,
      if (partialCreditRubric != null)
        'partialCreditRubric': partialCreditRubric,
      if (pointsEarned != null) 'pointsEarned': pointsEarned,
    };
  }

  /// Create a copy with updated fields
  ExamQuestion copyWith({
    String? id,
    String? type,
    String? question,
    List<String>? options,
    String? correctAnswer,
    int? points,
    String? difficulty,
    String? topic,
    String? explanation,
    List<String>? hints,
    String? userAnswer,
    bool? isCorrect,
    int? timeSpent,
    DateTime? answeredAt,
    // Essay fields
    String? rubric,
    int? minWords,
    int? maxWords,
    List<String>? keyPoints,
    // Code fields
    String? programmingLanguage,
    String? starterCode,
    List<Map<String, dynamic>>? testCases,
    String? expectedOutput,
    // Math fields
    String? latexFormula,
    bool? requiresWorkShown,
    List<String>? acceptableFormats,
    String? workShown,
    // Matching fields
    Map<String, String>? matchingPairs,
    List<String>? matchingOptions,
    // Partial credit
    bool? allowPartialCredit,
    Map<String, int>? partialCreditRubric,
    double? pointsEarned,
  }) {
    return ExamQuestion(
      id: id ?? this.id,
      type: type ?? this.type,
      question: question ?? this.question,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      points: points ?? this.points,
      difficulty: difficulty ?? this.difficulty,
      topic: topic ?? this.topic,
      explanation: explanation ?? this.explanation,
      hints: hints ?? this.hints,
      userAnswer: userAnswer ?? this.userAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
      timeSpent: timeSpent ?? this.timeSpent,
      answeredAt: answeredAt ?? this.answeredAt,
      // Essay fields
      rubric: rubric ?? this.rubric,
      minWords: minWords ?? this.minWords,
      maxWords: maxWords ?? this.maxWords,
      keyPoints: keyPoints ?? this.keyPoints,
      // Code fields
      programmingLanguage: programmingLanguage ?? this.programmingLanguage,
      starterCode: starterCode ?? this.starterCode,
      testCases: testCases ?? this.testCases,
      expectedOutput: expectedOutput ?? this.expectedOutput,
      // Math fields
      latexFormula: latexFormula ?? this.latexFormula,
      requiresWorkShown: requiresWorkShown ?? this.requiresWorkShown,
      acceptableFormats: acceptableFormats ?? this.acceptableFormats,
      workShown: workShown ?? this.workShown,
      // Matching fields
      matchingPairs: matchingPairs ?? this.matchingPairs,
      matchingOptions: matchingOptions ?? this.matchingOptions,
      // Partial credit
      allowPartialCredit: allowPartialCredit ?? this.allowPartialCredit,
      partialCreditRubric: partialCreditRubric ?? this.partialCreditRubric,
      pointsEarned: pointsEarned ?? this.pointsEarned,
    );
  }

  /// Check if question is answered
  bool get isAnswered => userAnswer != null && userAnswer!.isNotEmpty;

  /// Check if question is correct
  bool get isCorrectAnswer => isCorrect ?? false;

  @override
  String toString() {
    return 'ExamQuestion(id: $id, type: $type, difficulty: $difficulty, points: $points)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExamQuestion &&
        other.id == id &&
        other.question == question &&
        other.correctAnswer == correctAnswer;
  }

  @override
  int get hashCode {
    return id.hashCode ^ question.hashCode ^ correctAnswer.hashCode;
  }
}

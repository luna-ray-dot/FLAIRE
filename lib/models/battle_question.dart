class BattleQuestion {

  BattleQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.timeLimit,
    required this.difficulty,
    required this.subject,
  });

  factory BattleQuestion.fromJson(Map<String, dynamic> json) {
    return BattleQuestion(
      id: json['id'] ?? '',
      question: json['question'] ?? '',
      options: List<String>.from(json['options'] ?? []),
      correctAnswer: json['correctAnswer'] ?? '',
      explanation: json['explanation'] ?? '',
      timeLimit: json['timeLimit'] ?? 30,
      difficulty: json['difficulty'] ?? 'medium',
      subject: json['subject'] ?? '',
    );
  }
  final String id;
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String explanation;
  final int timeLimit; // in seconds
  final String difficulty;
  final String subject;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'timeLimit': timeLimit,
      'difficulty': difficulty,
      'subject': subject,
    };
  }
}


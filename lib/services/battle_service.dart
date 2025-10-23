import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

/// Battle status enum
enum BattleStatus {
  waiting,
  active,
  completed,
}

/// Battle question data model
class BattleQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final int timeLimit;

  BattleQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.timeLimit,
  });
}

/// Battle participant data model
class BattleParticipant {
  final String userId;
  int score;
  int correctAnswers;
  int totalAnswers;
  final Map<String, bool> answeredQuestions;

  BattleParticipant({
    required this.userId,
    this.score = 0,
    this.correctAnswers = 0,
    this.totalAnswers = 0,
    Map<String, bool>? answeredQuestions,
  }) : answeredQuestions = answeredQuestions ?? {};
}

/// Battle data model
class Battle {
  final String id;
  final String topicId;
  final int questionCount;
  final int? timeLimit;
  final List<String> invitedUsers;
  BattleStatus status;
  final List<BattleParticipant> participants;
  final List<BattleQuestion> questions;
  int currentQuestionIndex;
  DateTime? startTime;
  DateTime? endTime;

  Battle({
    required this.id,
    required this.topicId,
    required this.questionCount,
    this.timeLimit,
    required this.invitedUsers,
    this.status = BattleStatus.waiting,
    List<BattleParticipant>? participants,
    List<BattleQuestion>? questions,
    this.currentQuestionIndex = 0,
    this.startTime,
    this.endTime,
  })  : participants = participants ?? [],
        questions = questions ?? [];
}

/// Battle Service - Manages competitive learning battles
class BattleService implements Disposable {
  final Map<String, Battle> _battles = {};

  BattleService();

  /// Create a new battle
  Future<String> createBattle({
    required String topicId,
    required int questionCount,
    int? timeLimit,
    List<String>? invitedUsers,
  }) async {
    debugPrint('BattleService: Creating battle for topic: $topicId');

    final battleId = 'battle_${DateTime.now().millisecondsSinceEpoch}';

    // Generate questions for the battle
    final questions = _generateQuestions(topicId, questionCount);

    final battle = Battle(
      id: battleId,
      topicId: topicId,
      questionCount: questionCount,
      timeLimit: timeLimit,
      invitedUsers: invitedUsers ?? [],
      questions: questions,
    );

    _battles[battleId] = battle;

    return battleId;
  }

  /// Join an existing battle
  Future<void> joinBattle(String battleId, String userId) async {
    debugPrint('BattleService: User $userId joining battle: $battleId');

    final battle = _battles[battleId];
    if (battle == null) {
      throw Exception('Battle not found: $battleId');
    }

    if (battle.status != BattleStatus.waiting) {
      throw Exception('Battle has already started or ended');
    }

    // Check if user is already in battle
    final existing = battle.participants.any((p) => p.userId == userId);
    if (existing) {
      throw Exception('User already in battle');
    }

    battle.participants.add(BattleParticipant(userId: userId));

    // Start battle if minimum participants (2) are present
    if (battle.participants.length >= 2) {
      battle.status = BattleStatus.active;
      battle.startTime = DateTime.now();
      debugPrint('BattleService: Battle $battleId started!');
    }
  }

  /// Submit an answer during a battle
  Future<Map<String, dynamic>> submitAnswer({
    required String battleId,
    required String questionId,
    required String userId,
    required int answerIndex,
    required int timeSpent,
  }) async {
    debugPrint('BattleService: Submitting answer for question: $questionId');

    final battle = _battles[battleId];
    if (battle == null) {
      throw Exception('Battle not found: $battleId');
    }

    if (battle.status != BattleStatus.active) {
      throw Exception('Battle is not active');
    }

    // Find the question
    final question = battle.questions.firstWhere(
      (q) => q.id == questionId,
      orElse: () => throw Exception('Question not found'),
    );

    // Find the participant
    final participant = battle.participants.firstWhere(
      (p) => p.userId == userId,
      orElse: () => throw Exception('Participant not found'),
    );

    // Check if already answered
    if (participant.answeredQuestions.containsKey(questionId)) {
      throw Exception('Question already answered');
    }

    // Validate answer
    final isCorrect = answerIndex == question.correctIndex;

    // Calculate points (faster = more points)
    int points = 0;
    if (isCorrect) {
      final basePoints = 100;
      final timeFactor = (question.timeLimit - timeSpent) / question.timeLimit;
      points = (basePoints * (0.5 + 0.5 * timeFactor.clamp(0, 1))).round();

      participant.score += points;
      participant.correctAnswers++;
    }

    participant.totalAnswers++;
    participant.answeredQuestions[questionId] = isCorrect;

    // Check if battle should end
    _checkBattleCompletion(battle);

    return {
      'correct': isCorrect,
      'points': points,
      'correctAnswer': question.options[question.correctIndex],
      'explanation': question.explanation,
      'userScore': participant.score,
      'ranking': _getCurrentRanking(battle, userId),
    };
  }

  /// Get current battle state
  Future<Map<String, dynamic>> getBattleState(String battleId) async {
    debugPrint('BattleService: Fetching state for battle: $battleId');

    final battle = _battles[battleId];
    if (battle == null) {
      throw Exception('Battle not found: $battleId');
    }

    final currentQuestion =
        battle.currentQuestionIndex < battle.questions.length
            ? battle.questions[battle.currentQuestionIndex]
            : null;

    return {
      'battleId': battle.id,
      'status': battle.status.name,
      'participants': battle.participants
          .map((p) => {
                'userId': p.userId,
                'score': p.score,
                'correctAnswers': p.correctAnswers,
                'totalAnswers': p.totalAnswers,
              })
          .toList(),
      'currentQuestion': currentQuestion != null
          ? {
              'id': currentQuestion.id,
              'question': currentQuestion.question,
              'options': currentQuestion.options,
              'timeLimit': currentQuestion.timeLimit,
            }
          : null,
      'currentQuestionIndex': battle.currentQuestionIndex,
      'totalQuestions': battle.questions.length,
      'startTime': battle.startTime?.toIso8601String(),
    };
  }

  /// Get battle results
  Future<Map<String, dynamic>> getBattleResults(String battleId) async {
    debugPrint('BattleService: Fetching results for battle: $battleId');

    final battle = _battles[battleId];
    if (battle == null) {
      throw Exception('Battle not found: $battleId');
    }

    // Sort participants by score
    final sortedParticipants = List<BattleParticipant>.from(battle.participants)
      ..sort((a, b) => b.score.compareTo(a.score));

    final winner =
        sortedParticipants.isNotEmpty ? sortedParticipants.first : null;

    return {
      'battleId': battle.id,
      'status': battle.status.name,
      'winner': winner?.userId,
      'rankings': sortedParticipants.asMap().entries.map((entry) {
        final rank = entry.key + 1;
        final p = entry.value;
        return {
          'rank': rank,
          'userId': p.userId,
          'score': p.score,
          'correctAnswers': p.correctAnswers,
          'accuracy': p.totalAnswers > 0
              ? (p.correctAnswers / p.totalAnswers * 100).toStringAsFixed(1)
              : '0.0',
        };
      }).toList(),
      'duration': battle.startTime != null && battle.endTime != null
          ? battle.endTime!.difference(battle.startTime!).inSeconds
          : 0,
    };
  }

  /// Generate sample questions for a battle
  List<BattleQuestion> _generateQuestions(String topicId, int count) {
    final sampleQuestions = [
      {
        'question': 'What is 2 + 2?',
        'options': ['3', '4', '5', '6'],
        'correctIndex': 1,
        'explanation': '2 + 2 = 4',
      },
      {
        'question': 'What is the capital of France?',
        'options': ['London', 'Berlin', 'Paris', 'Madrid'],
        'correctIndex': 2,
        'explanation': 'Paris is the capital of France',
      },
      {
        'question': 'What is 5 × 3?',
        'options': ['12', '13', '14', '15'],
        'correctIndex': 3,
        'explanation': '5 × 3 = 15',
      },
    ];

    return List.generate(count, (index) {
      final template = sampleQuestions[index % sampleQuestions.length];
      return BattleQuestion(
        id: 'question_${index}_${DateTime.now().millisecondsSinceEpoch}',
        question: template['question'] as String,
        options: List<String>.from(template['options'] as List),
        correctIndex: template['correctIndex'] as int,
        explanation: template['explanation'] as String,
        timeLimit: 30, // 30 seconds per question
      );
    });
  }

  void _checkBattleCompletion(Battle battle) {
    // Check if all participants have answered all questions
    final allAnswered = battle.participants
        .every((p) => p.totalAnswers >= battle.questions.length);

    if (allAnswered) {
      battle.status = BattleStatus.completed;
      battle.endTime = DateTime.now();
      debugPrint('BattleService: Battle ${battle.id} completed!');
    }
  }

  int _getCurrentRanking(Battle battle, String userId) {
    final sortedParticipants = List<BattleParticipant>.from(battle.participants)
      ..sort((a, b) => b.score.compareTo(a.score));

    return sortedParticipants.indexWhere((p) => p.userId == userId) + 1;
  }

  @override
  void dispose() {
    _battles.clear();
    debugPrint('BattleService: Disposed');
  }
}

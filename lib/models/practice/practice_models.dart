import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../enhanced_battle.dart';

/// Practice mode types available in battle practice
enum PracticeModeType {
  /// AI Duel - Battle against adaptive AI opponent
  aiDuel,

  /// Time Attack - Race against the clock
  timeAttack,

  /// Weakness Trainer - Focus on weak topics
  weaknessTrainer,

  /// Mock Battle - Full battle simulation
  mockBattle,

  /// Skill Builder - Targeted skill drills
  skillBuilder,

  /// Endurance Mode - Marathon practice
  endurance,
}

extension PracticeModeTypeExtension on PracticeModeType {
  String get displayName {
    switch (this) {
      case PracticeModeType.aiDuel:
        return 'AI Duel';
      case PracticeModeType.timeAttack:
        return 'Time Attack';
      case PracticeModeType.weaknessTrainer:
        return 'Weakness Trainer';
      case PracticeModeType.mockBattle:
        return 'Mock Battle';
      case PracticeModeType.skillBuilder:
        return 'Skill Builder';
      case PracticeModeType.endurance:
        return 'Endurance Mode';
    }
  }

  String get description {
    switch (this) {
      case PracticeModeType.aiDuel:
        return 'Battle against an adaptive AI opponent that learns from your performance';
      case PracticeModeType.timeAttack:
        return 'Answer as many questions as you can before time runs out';
      case PracticeModeType.weaknessTrainer:
        return 'Focus on topics where you need the most improvement';
      case PracticeModeType.mockBattle:
        return 'Full battle simulation to prepare for real matches';
      case PracticeModeType.skillBuilder:
        return 'Drill specific skills with targeted practice';
      case PracticeModeType.endurance:
        return 'Test your stamina with a marathon practice session';
    }
  }

  IconData get icon {
    switch (this) {
      case PracticeModeType.aiDuel:
        return Icons.smart_toy;
      case PracticeModeType.timeAttack:
        return Icons.timer;
      case PracticeModeType.weaknessTrainer:
        return Icons.trending_up;
      case PracticeModeType.mockBattle:
        return Icons.sports_esports;
      case PracticeModeType.skillBuilder:
        return Icons.build;
      case PracticeModeType.endurance:
        return Icons.fitness_center;
    }
  }

  Color get color {
    switch (this) {
      case PracticeModeType.aiDuel:
        return Colors.purple;
      case PracticeModeType.timeAttack:
        return Colors.orange;
      case PracticeModeType.weaknessTrainer:
        return Colors.red;
      case PracticeModeType.mockBattle:
        return Colors.blue;
      case PracticeModeType.skillBuilder:
        return Colors.teal;
      case PracticeModeType.endurance:
        return Colors.green;
    }
  }

  int get defaultQuestionCount {
    switch (this) {
      case PracticeModeType.aiDuel:
        return 15;
      case PracticeModeType.timeAttack:
        return 50; // As many as possible
      case PracticeModeType.weaknessTrainer:
        return 20;
      case PracticeModeType.mockBattle:
        return 20;
      case PracticeModeType.skillBuilder:
        return 10;
      case PracticeModeType.endurance:
        return 50;
    }
  }

  int? get defaultTimeLimit {
    switch (this) {
      case PracticeModeType.aiDuel:
        return null; // Per question
      case PracticeModeType.timeAttack:
        return 300; // 5 minutes total
      case PracticeModeType.weaknessTrainer:
        return null;
      case PracticeModeType.mockBattle:
        return null; // Per question like real battle
      case PracticeModeType.skillBuilder:
        return null;
      case PracticeModeType.endurance:
        return 1800; // 30 minutes
    }
  }
}

/// AI opponent personality types for AI Duel mode
enum AIOpponentPersonality {
  /// Encouraging and supportive
  mentor,

  /// Competitive but fair
  rival,

  /// Challenging and tough
  champion,

  /// Adaptive to player level
  adaptive,
}

extension AIOpponentPersonalityExtension on AIOpponentPersonality {
  String get displayName {
    switch (this) {
      case AIOpponentPersonality.mentor:
        return 'Professor Sage';
      case AIOpponentPersonality.rival:
        return 'Alex the Rival';
      case AIOpponentPersonality.champion:
        return 'Grand Master';
      case AIOpponentPersonality.adaptive:
        return 'Mirror Match';
    }
  }

  String get description {
    switch (this) {
      case AIOpponentPersonality.mentor:
        return 'Encouraging and provides helpful hints';
      case AIOpponentPersonality.rival:
        return 'Competitive but fair, pushes you to improve';
      case AIOpponentPersonality.champion:
        return 'Tough opponent that rarely makes mistakes';
      case AIOpponentPersonality.adaptive:
        return 'Matches your skill level precisely';
    }
  }

  String get avatar {
    switch (this) {
      case AIOpponentPersonality.mentor:
        return '🎓';
      case AIOpponentPersonality.rival:
        return '🔥';
      case AIOpponentPersonality.champion:
        return '👑';
      case AIOpponentPersonality.adaptive:
        return '🪞';
    }
  }

  /// Accuracy range for this AI type (min, max)
  (double, double) get accuracyRange {
    switch (this) {
      case AIOpponentPersonality.mentor:
        return (0.50, 0.70); // Easier
      case AIOpponentPersonality.rival:
        return (0.65, 0.85); // Moderate
      case AIOpponentPersonality.champion:
        return (0.85, 0.98); // Very tough
      case AIOpponentPersonality.adaptive:
        return (0.0, 1.0); // Adapts to player
    }
  }

  /// Response time range in seconds (min, max)
  (double, double) get responseTimeRange {
    switch (this) {
      case AIOpponentPersonality.mentor:
        return (4.0, 10.0); // Slow, gives player time
      case AIOpponentPersonality.rival:
        return (2.5, 6.0); // Moderate
      case AIOpponentPersonality.champion:
        return (1.5, 4.0); // Fast
      case AIOpponentPersonality.adaptive:
        return (2.0, 8.0); // Varies
    }
  }
}

/// Enhanced practice session with advanced features
class BattlePracticeSession {
  const BattlePracticeSession({
    required this.id,
    required this.userId,
    required this.mode,
    required this.questions,
    required this.difficulty,
    required this.status,
    required this.startTime,
    this.endTime,
    required this.answers,
    required this.questionResults,
    this.aiOpponent,
    this.targetSubjects,
    this.targetSkills,
    this.timeLimit,
    this.timePerQuestion,
    required this.currentQuestionIndex,
    this.streak = 0,
    this.maxStreak = 0,
    this.totalTimeSpent = 0,
    this.hintsUsed = 0,
    this.skipsUsed = 0,
    this.difficultyAdjustments = 0,
    this.currentDifficulty,
    this.performanceHistory = const [],
    this.xpEarned = 0,
    this.coinsEarned = 0,
    this.achievementsUnlocked = const [],
  });

  factory BattlePracticeSession.fromMap(Map<String, dynamic> map) {
    return BattlePracticeSession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      mode: PracticeModeType.values.firstWhere(
        (e) => e.name == map['mode'],
        orElse: () => PracticeModeType.aiDuel,
      ),
      questions: (map['questions'] as List<dynamic>?)
              ?.map((q) => BattleQuestion.fromMap(q))
              .toList() ??
          [],
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      status: PracticeSessionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => PracticeSessionStatus.active,
      ),
      startTime: (map['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (map['endTime'] as Timestamp?)?.toDate(),
      answers: List<String>.from(map['answers'] ?? []),
      questionResults: (map['questionResults'] as List<dynamic>?)
              ?.map((r) => PracticeQuestionResult.fromMap(r))
              .toList() ??
          [],
      aiOpponent: map['aiOpponent'] != null
          ? AIOpponentState.fromMap(map['aiOpponent'])
          : null,
      targetSubjects: (map['targetSubjects'] as List<dynamic>?)?.cast<String>(),
      targetSkills: (map['targetSkills'] as List<dynamic>?)?.cast<String>(),
      timeLimit: map['timeLimit'],
      timePerQuestion: map['timePerQuestion'],
      currentQuestionIndex: map['currentQuestionIndex'] ?? 0,
      streak: map['streak'] ?? 0,
      maxStreak: map['maxStreak'] ?? 0,
      totalTimeSpent: map['totalTimeSpent'] ?? 0,
      hintsUsed: map['hintsUsed'] ?? 0,
      skipsUsed: map['skipsUsed'] ?? 0,
      difficultyAdjustments: map['difficultyAdjustments'] ?? 0,
      currentDifficulty: map['currentDifficulty'] != null
          ? BattleDifficulty.values.firstWhere(
              (e) => e.name == map['currentDifficulty'],
              orElse: () => BattleDifficulty.medium,
            )
          : null,
      performanceHistory: (map['performanceHistory'] as List<dynamic>?)
              ?.map((p) => PerformanceSnapshot.fromMap(p))
              .toList() ??
          [],
      xpEarned: map['xpEarned'] ?? 0,
      coinsEarned: map['coinsEarned'] ?? 0,
      achievementsUnlocked:
          (map['achievementsUnlocked'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  final String id;
  final String userId;
  final PracticeModeType mode;
  final List<BattleQuestion> questions;
  final BattleDifficulty difficulty;
  final PracticeSessionStatus status;
  final DateTime startTime;
  final DateTime? endTime;
  final List<String> answers;
  final List<PracticeQuestionResult> questionResults;

  // AI opponent state (for AI Duel mode)
  final AIOpponentState? aiOpponent;

  // Targeting options
  final List<String>? targetSubjects;
  final List<String>? targetSkills;

  // Time settings
  final int? timeLimit; // Total session time limit
  final int? timePerQuestion; // Per-question time limit

  // Progress tracking
  final int currentQuestionIndex;
  final int streak;
  final int maxStreak;
  final int totalTimeSpent;
  final int hintsUsed;
  final int skipsUsed;

  // Adaptive difficulty
  final int difficultyAdjustments;
  final BattleDifficulty? currentDifficulty;
  final List<PerformanceSnapshot> performanceHistory;

  // Rewards
  final int xpEarned;
  final int coinsEarned;
  final List<String> achievementsUnlocked;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'mode': mode.name,
      'questions': questions.map((q) => q.toMap()).toList(),
      'difficulty': difficulty.name,
      'status': status.name,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'answers': answers,
      'questionResults': questionResults.map((r) => r.toMap()).toList(),
      'aiOpponent': aiOpponent?.toMap(),
      'targetSubjects': targetSubjects,
      'targetSkills': targetSkills,
      'timeLimit': timeLimit,
      'timePerQuestion': timePerQuestion,
      'currentQuestionIndex': currentQuestionIndex,
      'streak': streak,
      'maxStreak': maxStreak,
      'totalTimeSpent': totalTimeSpent,
      'hintsUsed': hintsUsed,
      'skipsUsed': skipsUsed,
      'difficultyAdjustments': difficultyAdjustments,
      'currentDifficulty': currentDifficulty?.name,
      'performanceHistory': performanceHistory.map((p) => p.toMap()).toList(),
      'xpEarned': xpEarned,
      'coinsEarned': coinsEarned,
      'achievementsUnlocked': achievementsUnlocked,
    };
  }

  BattlePracticeSession copyWith({
    String? id,
    String? userId,
    PracticeModeType? mode,
    List<BattleQuestion>? questions,
    BattleDifficulty? difficulty,
    PracticeSessionStatus? status,
    DateTime? startTime,
    DateTime? endTime,
    List<String>? answers,
    List<PracticeQuestionResult>? questionResults,
    AIOpponentState? aiOpponent,
    List<String>? targetSubjects,
    List<String>? targetSkills,
    int? timeLimit,
    int? timePerQuestion,
    int? currentQuestionIndex,
    int? streak,
    int? maxStreak,
    int? totalTimeSpent,
    int? hintsUsed,
    int? skipsUsed,
    int? difficultyAdjustments,
    BattleDifficulty? currentDifficulty,
    List<PerformanceSnapshot>? performanceHistory,
    int? xpEarned,
    int? coinsEarned,
    List<String>? achievementsUnlocked,
  }) {
    return BattlePracticeSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      mode: mode ?? this.mode,
      questions: questions ?? this.questions,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      answers: answers ?? this.answers,
      questionResults: questionResults ?? this.questionResults,
      aiOpponent: aiOpponent ?? this.aiOpponent,
      targetSubjects: targetSubjects ?? this.targetSubjects,
      targetSkills: targetSkills ?? this.targetSkills,
      timeLimit: timeLimit ?? this.timeLimit,
      timePerQuestion: timePerQuestion ?? this.timePerQuestion,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      streak: streak ?? this.streak,
      maxStreak: maxStreak ?? this.maxStreak,
      totalTimeSpent: totalTimeSpent ?? this.totalTimeSpent,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      skipsUsed: skipsUsed ?? this.skipsUsed,
      difficultyAdjustments:
          difficultyAdjustments ?? this.difficultyAdjustments,
      currentDifficulty: currentDifficulty ?? this.currentDifficulty,
      performanceHistory: performanceHistory ?? this.performanceHistory,
      xpEarned: xpEarned ?? this.xpEarned,
      coinsEarned: coinsEarned ?? this.coinsEarned,
      achievementsUnlocked: achievementsUnlocked ?? this.achievementsUnlocked,
    );
  }

  // Getters
  bool get isComplete => status == PracticeSessionStatus.completed;
  bool get isActive => status == PracticeSessionStatus.active;
  bool get isPaused => status == PracticeSessionStatus.paused;

  BattleQuestion? get currentQuestion {
    if (currentQuestionIndex >= questions.length) return null;
    return questions[currentQuestionIndex];
  }

  int get correctAnswers => questionResults.where((r) => r.isCorrect).length;

  int get incorrectAnswers => questionResults.where((r) => !r.isCorrect).length;

  double get accuracy {
    if (questionResults.isEmpty) return 0.0;
    return correctAnswers / questionResults.length;
  }

  double get progressPercentage {
    if (questions.isEmpty) return 0.0;
    return currentQuestionIndex / questions.length;
  }

  Duration get duration {
    final endT = endTime ?? DateTime.now();
    return endT.difference(startTime);
  }

  int? get remainingTime {
    if (timeLimit == null) return null;
    final elapsed = duration.inSeconds;
    return (timeLimit! - elapsed).clamp(0, timeLimit!);
  }

  bool get isTimeUp {
    if (timeLimit == null) return false;
    return remainingTime! <= 0;
  }
}

/// Practice session status
enum PracticeSessionStatus {
  active,
  paused,
  completed,
  abandoned,
}

/// AI opponent state during a duel
class AIOpponentState {
  const AIOpponentState({
    required this.personality,
    required this.score,
    required this.correctAnswers,
    required this.responseTimes,
    this.currentStreak = 0,
    this.maxStreak = 0,
    this.lastMessage,
  });

  factory AIOpponentState.fromMap(Map<String, dynamic> map) {
    return AIOpponentState(
      personality: AIOpponentPersonality.values.firstWhere(
        (e) => e.name == map['personality'],
        orElse: () => AIOpponentPersonality.adaptive,
      ),
      score: map['score'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      responseTimes: (map['responseTimes'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
      currentStreak: map['currentStreak'] ?? 0,
      maxStreak: map['maxStreak'] ?? 0,
      lastMessage: map['lastMessage'],
    );
  }

  final AIOpponentPersonality personality;
  final int score;
  final int correctAnswers;
  final List<double> responseTimes;
  final int currentStreak;
  final int maxStreak;
  final String? lastMessage;

  Map<String, dynamic> toMap() {
    return {
      'personality': personality.name,
      'score': score,
      'correctAnswers': correctAnswers,
      'responseTimes': responseTimes,
      'currentStreak': currentStreak,
      'maxStreak': maxStreak,
      'lastMessage': lastMessage,
    };
  }

  AIOpponentState copyWith({
    AIOpponentPersonality? personality,
    int? score,
    int? correctAnswers,
    List<double>? responseTimes,
    int? currentStreak,
    int? maxStreak,
    String? lastMessage,
  }) {
    return AIOpponentState(
      personality: personality ?? this.personality,
      score: score ?? this.score,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      responseTimes: responseTimes ?? this.responseTimes,
      currentStreak: currentStreak ?? this.currentStreak,
      maxStreak: maxStreak ?? this.maxStreak,
      lastMessage: lastMessage ?? this.lastMessage,
    );
  }

  double get averageResponseTime {
    if (responseTimes.isEmpty) return 0.0;
    return responseTimes.reduce((a, b) => a + b) / responseTimes.length;
  }
}

/// Result of a single practice question
class PracticeQuestionResult {
  const PracticeQuestionResult({
    required this.questionId,
    required this.userAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.timeSpent,
    required this.difficulty,
    this.hintUsed = false,
    this.skipped = false,
    this.aiAnswer,
    this.aiCorrect,
    this.aiResponseTime,
    this.pointsEarned = 0,
    this.bonusPoints = 0,
  });

  factory PracticeQuestionResult.fromMap(Map<String, dynamic> map) {
    return PracticeQuestionResult(
      questionId: map['questionId'] ?? '',
      userAnswer: map['userAnswer'] ?? '',
      correctAnswer: map['correctAnswer'] ?? '',
      isCorrect: map['isCorrect'] ?? false,
      timeSpent: map['timeSpent'] ?? 0,
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      hintUsed: map['hintUsed'] ?? false,
      skipped: map['skipped'] ?? false,
      aiAnswer: map['aiAnswer'],
      aiCorrect: map['aiCorrect'],
      aiResponseTime: (map['aiResponseTime'] as num?)?.toDouble(),
      pointsEarned: map['pointsEarned'] ?? 0,
      bonusPoints: map['bonusPoints'] ?? 0,
    );
  }

  final String questionId;
  final String userAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final int timeSpent; // in seconds
  final BattleDifficulty difficulty;
  final bool hintUsed;
  final bool skipped;

  // AI opponent data (for AI Duel mode)
  final String? aiAnswer;
  final bool? aiCorrect;
  final double? aiResponseTime;

  // Points
  final int pointsEarned;
  final int bonusPoints;

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'userAnswer': userAnswer,
      'correctAnswer': correctAnswer,
      'isCorrect': isCorrect,
      'timeSpent': timeSpent,
      'difficulty': difficulty.name,
      'hintUsed': hintUsed,
      'skipped': skipped,
      'aiAnswer': aiAnswer,
      'aiCorrect': aiCorrect,
      'aiResponseTime': aiResponseTime,
      'pointsEarned': pointsEarned,
      'bonusPoints': bonusPoints,
    };
  }

  int get totalPoints => pointsEarned + bonusPoints;

  bool get beatAI {
    if (aiCorrect == null) return false;
    if (isCorrect && !aiCorrect!) return true;
    if (isCorrect && aiCorrect! && aiResponseTime != null) {
      return timeSpent < aiResponseTime!;
    }
    return false;
  }
}

/// Performance snapshot for adaptive difficulty
class PerformanceSnapshot {
  const PerformanceSnapshot({
    required this.timestamp,
    required this.questionIndex,
    required this.accuracy,
    required this.avgResponseTime,
    required this.difficulty,
    required this.streak,
  });

  factory PerformanceSnapshot.fromMap(Map<String, dynamic> map) {
    return PerformanceSnapshot(
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      questionIndex: map['questionIndex'] ?? 0,
      accuracy: (map['accuracy'] ?? 0.0).toDouble(),
      avgResponseTime: (map['avgResponseTime'] ?? 0.0).toDouble(),
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      streak: map['streak'] ?? 0,
    );
  }

  final DateTime timestamp;
  final int questionIndex;
  final double accuracy;
  final double avgResponseTime;
  final BattleDifficulty difficulty;
  final int streak;

  Map<String, dynamic> toMap() {
    return {
      'timestamp': Timestamp.fromDate(timestamp),
      'questionIndex': questionIndex,
      'accuracy': accuracy,
      'avgResponseTime': avgResponseTime,
      'difficulty': difficulty.name,
      'streak': streak,
    };
  }
}

/// User's practice statistics
class PracticeStats {
  const PracticeStats({
    required this.userId,
    required this.totalSessions,
    required this.completedSessions,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.totalTimeSpent,
    required this.averageAccuracy,
    required this.averageSessionDuration,
    required this.longestStreak,
    required this.currentDailyStreak,
    required this.totalXpEarned,
    required this.totalCoinsEarned,
    required this.achievementsCount,
    required this.modeStats,
    required this.subjectStats,
    required this.weeklyProgress,
    required this.lastSessionDate,
  });

  factory PracticeStats.fromMap(Map<String, dynamic> map) {
    return PracticeStats(
      userId: map['userId'] ?? '',
      totalSessions: map['totalSessions'] ?? 0,
      completedSessions: map['completedSessions'] ?? 0,
      totalQuestions: map['totalQuestions'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      totalTimeSpent: map['totalTimeSpent'] ?? 0,
      averageAccuracy: (map['averageAccuracy'] ?? 0.0).toDouble(),
      averageSessionDuration: (map['averageSessionDuration'] ?? 0.0).toDouble(),
      longestStreak: map['longestStreak'] ?? 0,
      currentDailyStreak: map['currentDailyStreak'] ?? 0,
      totalXpEarned: map['totalXpEarned'] ?? 0,
      totalCoinsEarned: map['totalCoinsEarned'] ?? 0,
      achievementsCount: map['achievementsCount'] ?? 0,
      modeStats: (map['modeStats'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              PracticeModeType.values.firstWhere(
                (e) => e.name == key,
                orElse: () => PracticeModeType.aiDuel,
              ),
              PracticeModeStats.fromMap(value),
            ),
          ) ??
          {},
      subjectStats: (map['subjectStats'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, SubjectStats.fromMap(value)),
          ) ??
          {},
      weeklyProgress: (map['weeklyProgress'] as List<dynamic>?)
              ?.map((p) => DailyProgress.fromMap(p))
              .toList() ??
          [],
      lastSessionDate: (map['lastSessionDate'] as Timestamp?)?.toDate(),
    );
  }

  factory PracticeStats.empty(String userId) {
    return PracticeStats(
      userId: userId,
      totalSessions: 0,
      completedSessions: 0,
      totalQuestions: 0,
      correctAnswers: 0,
      totalTimeSpent: 0,
      averageAccuracy: 0.0,
      averageSessionDuration: 0.0,
      longestStreak: 0,
      currentDailyStreak: 0,
      totalXpEarned: 0,
      totalCoinsEarned: 0,
      achievementsCount: 0,
      modeStats: {},
      subjectStats: {},
      weeklyProgress: [],
      lastSessionDate: null,
    );
  }

  final String userId;
  final int totalSessions;
  final int completedSessions;
  final int totalQuestions;
  final int correctAnswers;
  final int totalTimeSpent; // in seconds
  final double averageAccuracy;
  final double averageSessionDuration; // in minutes
  final int longestStreak;
  final int currentDailyStreak;
  final int totalXpEarned;
  final int totalCoinsEarned;
  final int achievementsCount;
  final Map<PracticeModeType, PracticeModeStats> modeStats;
  final Map<String, SubjectStats> subjectStats;
  final List<DailyProgress> weeklyProgress;
  final DateTime? lastSessionDate;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'totalSessions': totalSessions,
      'completedSessions': completedSessions,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'totalTimeSpent': totalTimeSpent,
      'averageAccuracy': averageAccuracy,
      'averageSessionDuration': averageSessionDuration,
      'longestStreak': longestStreak,
      'currentDailyStreak': currentDailyStreak,
      'totalXpEarned': totalXpEarned,
      'totalCoinsEarned': totalCoinsEarned,
      'achievementsCount': achievementsCount,
      'modeStats': modeStats.map(
        (key, value) => MapEntry(key.name, value.toMap()),
      ),
      'subjectStats': subjectStats.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
      'weeklyProgress': weeklyProgress.map((p) => p.toMap()).toList(),
      'lastSessionDate':
          lastSessionDate != null ? Timestamp.fromDate(lastSessionDate!) : null,
    };
  }

  double get overallAccuracy {
    if (totalQuestions == 0) return 0.0;
    return correctAnswers / totalQuestions;
  }

  String get formattedTotalTime {
    final hours = totalTimeSpent ~/ 3600;
    final minutes = (totalTimeSpent % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Get weakest subjects based on accuracy
  List<MapEntry<String, SubjectStats>> get weakestSubjects {
    final entries = subjectStats.entries.toList()
      ..sort((a, b) => a.value.accuracy.compareTo(b.value.accuracy));
    return entries.take(3).toList();
  }

  /// Get strongest subjects based on accuracy
  List<MapEntry<String, SubjectStats>> get strongestSubjects {
    final entries = subjectStats.entries.toList()
      ..sort((a, b) => b.value.accuracy.compareTo(a.value.accuracy));
    return entries.take(3).toList();
  }
}

/// Stats for a specific practice mode
class PracticeModeStats {
  const PracticeModeStats({
    required this.sessionsPlayed,
    required this.questionsAnswered,
    required this.correctAnswers,
    required this.totalTimeSpent,
    required this.bestScore,
    required this.averageScore,
  });

  factory PracticeModeStats.fromMap(Map<String, dynamic> map) {
    return PracticeModeStats(
      sessionsPlayed: map['sessionsPlayed'] ?? 0,
      questionsAnswered: map['questionsAnswered'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      totalTimeSpent: map['totalTimeSpent'] ?? 0,
      bestScore: map['bestScore'] ?? 0,
      averageScore: (map['averageScore'] ?? 0.0).toDouble(),
    );
  }

  final int sessionsPlayed;
  final int questionsAnswered;
  final int correctAnswers;
  final int totalTimeSpent;
  final int bestScore;
  final double averageScore;

  Map<String, dynamic> toMap() {
    return {
      'sessionsPlayed': sessionsPlayed,
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'totalTimeSpent': totalTimeSpent,
      'bestScore': bestScore,
      'averageScore': averageScore,
    };
  }

  double get accuracy {
    if (questionsAnswered == 0) return 0.0;
    return correctAnswers / questionsAnswered;
  }
}

/// Stats for a specific subject
class SubjectStats {
  const SubjectStats({
    required this.questionsAnswered,
    required this.correctAnswers,
    required this.averageTimePerQuestion,
    required this.lastPracticed,
  });

  factory SubjectStats.fromMap(Map<String, dynamic> map) {
    return SubjectStats(
      questionsAnswered: map['questionsAnswered'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      averageTimePerQuestion: (map['averageTimePerQuestion'] ?? 0.0).toDouble(),
      lastPracticed: (map['lastPracticed'] as Timestamp?)?.toDate(),
    );
  }

  final int questionsAnswered;
  final int correctAnswers;
  final double averageTimePerQuestion;
  final DateTime? lastPracticed;

  Map<String, dynamic> toMap() {
    return {
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'averageTimePerQuestion': averageTimePerQuestion,
      'lastPracticed':
          lastPracticed != null ? Timestamp.fromDate(lastPracticed!) : null,
    };
  }

  double get accuracy {
    if (questionsAnswered == 0) return 0.0;
    return correctAnswers / questionsAnswered;
  }

  bool get needsReview {
    if (lastPracticed == null) return true;
    final daysSincePractice = DateTime.now().difference(lastPracticed!).inDays;
    return daysSincePractice > 7 || accuracy < 0.6;
  }
}

/// Daily progress entry
class DailyProgress {
  const DailyProgress({
    required this.date,
    required this.questionsAnswered,
    required this.correctAnswers,
    required this.timeSpent,
    required this.sessionsCompleted,
  });

  factory DailyProgress.fromMap(Map<String, dynamic> map) {
    return DailyProgress(
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      questionsAnswered: map['questionsAnswered'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      timeSpent: map['timeSpent'] ?? 0,
      sessionsCompleted: map['sessionsCompleted'] ?? 0,
    );
  }

  final DateTime date;
  final int questionsAnswered;
  final int correctAnswers;
  final int timeSpent;
  final int sessionsCompleted;

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'timeSpent': timeSpent,
      'sessionsCompleted': sessionsCompleted,
    };
  }

  double get accuracy {
    if (questionsAnswered == 0) return 0.0;
    return correctAnswers / questionsAnswered;
  }
}

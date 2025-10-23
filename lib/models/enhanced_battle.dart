import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// Enums
enum BattleType { quick, library }

enum BattleStatus { waiting, active, completed, cancelled }

enum BattleAccess { public, private, friendsOnly }

enum BattleDifficulty { easy, medium, hard, mixed }

extension BattleDifficultyExtension on BattleDifficulty {
  String get displayName {
    switch (this) {
      case BattleDifficulty.easy:
        return 'EASY';
      case BattleDifficulty.medium:
        return 'MEDIUM';
      case BattleDifficulty.hard:
        return 'HARD';
      case BattleDifficulty.mixed:
        return 'MIXED';
    }
  }
}

enum BattleModifier {
  lifelines,
  speedRound,
  bonusQuestions,
  accuracyMode,
  teamMode,
  handicap,
}

enum MessageType { text, image, system }

enum LifelineType { fiftyFifty, extraTime, skip }

/// Battle gameplay mode
enum BattleMode {
  /// Turn-based: Players take sequential turns (Player 1 → Player 2 → Player 3...)
  /// Specification compliant, strategic gameplay
  turnBased,

  /// Simultaneous: All players answer at the same time
  /// Fast-paced race mode, higher engagement
  simultaneous,
}

extension BattleModeExtension on BattleMode {
  String get displayName {
    switch (this) {
      case BattleMode.turnBased:
        return 'Turn-Based';
      case BattleMode.simultaneous:
        return 'Speed Battle';
    }
  }

  String get description {
    switch (this) {
      case BattleMode.turnBased:
        return 'Strategic play - players take turns answering each question';
      case BattleMode.simultaneous:
        return 'Race mode - all players answer questions at the same time';
    }
  }

  IconData get icon {
    switch (this) {
      case BattleMode.turnBased:
        return Icons.swap_horiz; // Turn arrows
      case BattleMode.simultaneous:
        return Icons.bolt; // Speed lightning
    }
  }
}

// Main Battle Model
class EnhancedBattle {
  const EnhancedBattle({
    required this.id,
    required this.name,
    required this.type,
    required this.creatorId,
    required this.subject,
    required this.questionCount,
    required this.difficulty,
    required this.timePerQuestion,
    required this.maxPlayers,
    required this.access,
    this.battleCode,
    required this.status,
    required this.questions,
    required this.participants,
    required this.settings,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.currentQuestionIndex = 0,
    this.results,
    this.mode = BattleMode.turnBased, // Default to spec-compliant mode
    this.currentTurnIndex = 0,
    this.turnOrder = const [],
    this.turnStartedAt,
    this.turnTimeoutSeconds = 30,
  });

  factory EnhancedBattle.fromMap(Map<String, dynamic> map) {
    return EnhancedBattle(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: BattleType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => BattleType.quick,
      ),
      creatorId: map['creatorId'] ?? '',
      subject: map['subject'] ?? '',
      questionCount: map['questionCount'] ?? 0,
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      timePerQuestion: map['timePerQuestion'] ?? 30,
      maxPlayers: map['maxPlayers'] ?? 2,
      access: BattleAccess.values.firstWhere(
        (e) => e.name == map['access'],
        orElse: () => BattleAccess.public,
      ),
      battleCode: map['battleCode'],
      status: BattleStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => BattleStatus.waiting,
      ),
      questions: (map['questions'] as List<dynamic>?)
              ?.map((q) => BattleQuestion.fromMap(q))
              .toList() ??
          [],
      participants: (map['participants'] as List<dynamic>?)
              ?.map((p) => BattleParticipant.fromMap(p))
              .toList() ??
          [],
      settings: BattleSettings.fromMap(map['settings'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startedAt: (map['startedAt'] as Timestamp?)?.toDate(),
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
      currentQuestionIndex: map['currentQuestionIndex'] ?? 0,
      results:
          map['results'] != null ? BattleResult.fromMap(map['results']) : null,
      mode: BattleMode.values.firstWhere(
        (e) => e.name == map['mode'],
        orElse: () => BattleMode.turnBased,
      ),
      currentTurnIndex: map['currentTurnIndex'] ?? 0,
      turnOrder: (map['turnOrder'] as List<dynamic>?)?.cast<String>() ?? [],
      turnStartedAt: (map['turnStartedAt'] as Timestamp?)?.toDate(),
      turnTimeoutSeconds: map['turnTimeoutSeconds'] ?? 30,
    );
  }
  final String id;
  final String name;
  final BattleType type;
  final String creatorId;
  final String subject;
  final int questionCount;
  final BattleDifficulty difficulty;
  final int timePerQuestion;
  final int maxPlayers;
  final BattleAccess access;
  final String? battleCode;
  final BattleStatus status;
  final List<BattleQuestion> questions;
  final List<BattleParticipant> participants;
  final BattleSettings settings;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int currentQuestionIndex;
  final BattleResult? results;

  // Turn-based mode fields
  final BattleMode mode;
  final int currentTurnIndex;
  final List<String> turnOrder; // List of participant userIds in turn order
  final DateTime? turnStartedAt;
  final int turnTimeoutSeconds;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'creatorId': creatorId,
      'subject': subject,
      'questionCount': questionCount,
      'difficulty': difficulty.name,
      'timePerQuestion': timePerQuestion,
      'maxPlayers': maxPlayers,
      'access': access.name,
      'battleCode': battleCode,
      'status': status.name,
      'questions': questions.map((q) => q.toMap()).toList(),
      'participants': participants.map((p) => p.toMap()).toList(),
      'settings': settings.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'currentQuestionIndex': currentQuestionIndex,
      'results': results?.toMap(),
      'mode': mode.name,
      'currentTurnIndex': currentTurnIndex,
      'turnOrder': turnOrder,
      'turnStartedAt':
          turnStartedAt != null ? Timestamp.fromDate(turnStartedAt!) : null,
      'turnTimeoutSeconds': turnTimeoutSeconds,
    };
  }

  EnhancedBattle copyWith({
    String? id,
    String? name,
    BattleType? type,
    String? creatorId,
    String? subject,
    int? questionCount,
    BattleDifficulty? difficulty,
    int? timePerQuestion,
    int? maxPlayers,
    BattleAccess? access,
    String? battleCode,
    BattleStatus? status,
    List<BattleQuestion>? questions,
    List<BattleParticipant>? participants,
    BattleSettings? settings,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    int? currentQuestionIndex,
    BattleResult? results,
    BattleMode? mode,
    int? currentTurnIndex,
    List<String>? turnOrder,
    DateTime? turnStartedAt,
    int? turnTimeoutSeconds,
  }) {
    return EnhancedBattle(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      creatorId: creatorId ?? this.creatorId,
      subject: subject ?? this.subject,
      questionCount: questionCount ?? this.questionCount,
      difficulty: difficulty ?? this.difficulty,
      timePerQuestion: timePerQuestion ?? this.timePerQuestion,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      access: access ?? this.access,
      battleCode: battleCode ?? this.battleCode,
      status: status ?? this.status,
      questions: questions ?? this.questions,
      participants: participants ?? this.participants,
      settings: settings ?? this.settings,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      results: results ?? this.results,
      mode: mode ?? this.mode,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      turnOrder: turnOrder ?? this.turnOrder,
      turnStartedAt: turnStartedAt ?? this.turnStartedAt,
      turnTimeoutSeconds: turnTimeoutSeconds ?? this.turnTimeoutSeconds,
    );
  }

  // Getters
  bool get isWaiting => status == BattleStatus.waiting;
  bool get isActive => status == BattleStatus.active;
  bool get isCompleted => status == BattleStatus.completed;
  bool get isCancelled => status == BattleStatus.cancelled;

  bool get isFull => participants.length >= maxPlayers;
  bool get canJoin => isWaiting && !isFull;

  BattleParticipant? get creator {
    try {
      return participants.firstWhere((p) => p.userId == creatorId);
    } catch (e) {
      return participants.isNotEmpty ? participants.first : null;
    }
  }

  Duration? get duration {
    if (startedAt == null) return null;
    final endTime = completedAt ?? DateTime.now();
    return endTime.difference(startedAt!);
  }

  BattleQuestion? get currentQuestion {
    if (currentQuestionIndex >= questions.length) return null;
    return questions[currentQuestionIndex];
  }

  List<BattleParticipant> get sortedParticipants {
    final sorted = List<BattleParticipant>.from(participants);
    sorted.sort((a, b) => b.score.compareTo(a.score));
    return sorted;
  }
}

// Battle Question Model
class BattleQuestion {
  const BattleQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    required this.subject,
    required this.timeLimit,
    required this.points,
    this.hint,
    this.metadata,
  });

  factory BattleQuestion.fromMap(Map<String, dynamic> map) {
    return BattleQuestion(
      id: map['id'] ?? '',
      question: map['question'] ?? '',
      options: List<String>.from(map['options'] ?? []),
      correctAnswer: map['correctAnswer'] ?? '',
      explanation: map['explanation'] ?? '',
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      subject: map['subject'] ?? '',
      timeLimit: map['timeLimit'] ?? 30,
      points: map['points'] ?? 10,
      hint: map['hint'],
      metadata: map['metadata'],
    );
  }
  final String id;
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String explanation;
  final BattleDifficulty difficulty;
  final String subject;
  final int timeLimit;
  final int points;
  final String? hint;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'difficulty': difficulty.name,
      'subject': subject,
      'timeLimit': timeLimit,
      'points': points,
      'hint': hint,
      'metadata': metadata,
    };
  }

  BattleQuestion copyWith({
    String? id,
    String? question,
    List<String>? options,
    String? correctAnswer,
    String? explanation,
    BattleDifficulty? difficulty,
    String? subject,
    int? timeLimit,
    int? points,
    String? hint,
    Map<String, dynamic>? metadata,
  }) {
    return BattleQuestion(
      id: id ?? this.id,
      question: question ?? this.question,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation: explanation ?? this.explanation,
      difficulty: difficulty ?? this.difficulty,
      subject: subject ?? this.subject,
      timeLimit: timeLimit ?? this.timeLimit,
      points: points ?? this.points,
      hint: hint ?? this.hint,
      metadata: metadata ?? this.metadata,
    );
  }
}

// Battle Participant Model
class BattleParticipant {
  const BattleParticipant({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.level,
    required this.score,
    required this.answers,
    required this.xpEarned,
    this.grade,
    required this.joinedAt,
    required this.isReady,
    this.lifelinesUsed = const {},
    this.answerTimes = const [],
    this.metadata,
  });

  factory BattleParticipant.fromMap(Map<String, dynamic> map) {
    return BattleParticipant(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      avatarUrl: map['avatarUrl'],
      level: map['level'] ?? 1,
      score: map['score'] ?? 0,
      answers: List<String>.from(map['answers'] ?? []),
      xpEarned: map['xpEarned'] ?? 0,
      grade: map['grade'],
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isReady: map['isReady'] ?? false,
      lifelinesUsed: (map['lifelinesUsed'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(
                    LifelineType.values.firstWhere((e) => e.name == k),
                    v as bool,
                  )) ??
          {},
      answerTimes: List<int>.from(map['answerTimes'] ?? []),
      metadata: map['metadata'],
    );
  }
  final String userId;
  final String username;
  final String? avatarUrl;
  final int level;
  final int score;
  final List<String> answers;
  final int xpEarned;
  final String? grade;
  final DateTime joinedAt;
  final bool isReady;
  final Map<LifelineType, bool> lifelinesUsed;
  final List<int> answerTimes;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'avatarUrl': avatarUrl,
      'level': level,
      'score': score,
      'answers': answers,
      'xpEarned': xpEarned,
      'grade': grade,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'isReady': isReady,
      'lifelinesUsed': lifelinesUsed.map((k, v) => MapEntry(k.name, v)),
      'answerTimes': answerTimes,
      'metadata': metadata,
    };
  }

  BattleParticipant copyWith({
    String? userId,
    String? username,
    String? avatarUrl,
    int? level,
    int? score,
    List<String>? answers,
    int? xpEarned,
    String? grade,
    DateTime? joinedAt,
    bool? isReady,
    Map<LifelineType, bool>? lifelinesUsed,
    List<int>? answerTimes,
    Map<String, dynamic>? metadata,
  }) {
    return BattleParticipant(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      level: level ?? this.level,
      score: score ?? this.score,
      answers: answers ?? this.answers,
      xpEarned: xpEarned ?? this.xpEarned,
      grade: grade ?? this.grade,
      joinedAt: joinedAt ?? this.joinedAt,
      isReady: isReady ?? this.isReady,
      lifelinesUsed: lifelinesUsed ?? this.lifelinesUsed,
      answerTimes: answerTimes ?? this.answerTimes,
      metadata: metadata ?? this.metadata,
    );
  }

  // Getters
  int get correctAnswers => answers.where((a) => a.isNotEmpty).length;
  double get accuracy =>
      answers.isEmpty ? 0.0 : correctAnswers / answers.length;
  int get averageAnswerTime => answerTimes.isEmpty
      ? 0
      : answerTimes.reduce((a, b) => a + b) ~/ answerTimes.length;
  bool get hasUsedAllLifelines => lifelinesUsed.values.every((used) => used);
  List<LifelineType> get availableLifelines =>
      LifelineType.values.where((l) => !lifelinesUsed[l]!).toList();
}

// Battle Settings Model
class BattleSettings {
  const BattleSettings({
    required this.enableGrading,
    required this.modifiers,
    required this.allowLateJoins,
    required this.enableHandicap,
    this.customSettings,
  });

  factory BattleSettings.fromMap(Map<String, dynamic> map) {
    return BattleSettings(
      enableGrading: map['enableGrading'] ?? false,
      modifiers: (map['modifiers'] as List<dynamic>?)
              ?.map((m) => BattleModifier.values.firstWhere(
                    (e) => e.name == m,
                    orElse: () => BattleModifier.lifelines,
                  ))
              .toList() ??
          [],
      allowLateJoins: map['allowLateJoins'] ?? false,
      enableHandicap: map['enableHandicap'] ?? false,
      customSettings: map['customSettings'],
    );
  }
  final bool enableGrading;
  final List<BattleModifier> modifiers;
  final bool allowLateJoins;
  final bool enableHandicap;
  final Map<String, dynamic>? customSettings;

  Map<String, dynamic> toMap() {
    return {
      'enableGrading': enableGrading,
      'modifiers': modifiers.map((m) => m.name).toList(),
      'allowLateJoins': allowLateJoins,
      'enableHandicap': enableHandicap,
      'customSettings': customSettings,
    };
  }

  BattleSettings copyWith({
    bool? enableGrading,
    List<BattleModifier>? modifiers,
    bool? allowLateJoins,
    bool? enableHandicap,
    Map<String, dynamic>? customSettings,
  }) {
    return BattleSettings(
      enableGrading: enableGrading ?? this.enableGrading,
      modifiers: modifiers ?? this.modifiers,
      allowLateJoins: allowLateJoins ?? this.allowLateJoins,
      enableHandicap: enableHandicap ?? this.enableHandicap,
      customSettings: customSettings ?? this.customSettings,
    );
  }

  // Getters
  bool get hasLifelines => modifiers.contains(BattleModifier.lifelines);
  bool get hasSpeedRound => modifiers.contains(BattleModifier.speedRound);
  bool get hasBonusQuestions =>
      modifiers.contains(BattleModifier.bonusQuestions);
  bool get hasAccuracyMode => modifiers.contains(BattleModifier.accuracyMode);
  bool get hasTeamMode => modifiers.contains(BattleModifier.teamMode);
  bool get hasHandicap => modifiers.contains(BattleModifier.handicap);
}

// Battle Result Model
class BattleResult {
  const BattleResult({
    required this.battleId,
    required this.participants,
    required this.averageScore,
    required this.averageGrade,
    required this.completedAt,
    this.analytics,
  });

  factory BattleResult.fromMap(Map<String, dynamic> map) {
    return BattleResult(
      battleId: map['battleId'] ?? '',
      participants: (map['participants'] as List<dynamic>?)
              ?.map((p) => ParticipantResult.fromMap(p))
              .toList() ??
          [],
      averageScore: (map['averageScore'] ?? 0.0).toDouble(),
      averageGrade: map['averageGrade'] ?? 'F',
      completedAt:
          (map['completedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      analytics: map['analytics'],
    );
  }
  final String battleId;
  final List<ParticipantResult> participants;
  final double averageScore;
  final String averageGrade;
  final DateTime completedAt;
  final Map<String, dynamic>? analytics;

  Map<String, dynamic> toMap() {
    return {
      'battleId': battleId,
      'participants': participants.map((p) => p.toMap()).toList(),
      'averageScore': averageScore,
      'averageGrade': averageGrade,
      'completedAt': Timestamp.fromDate(completedAt),
      'analytics': analytics,
    };
  }

  BattleResult copyWith({
    String? battleId,
    List<ParticipantResult>? participants,
    double? averageScore,
    String? averageGrade,
    DateTime? completedAt,
    Map<String, dynamic>? analytics,
  }) {
    return BattleResult(
      battleId: battleId ?? this.battleId,
      participants: participants ?? this.participants,
      averageScore: averageScore ?? this.averageScore,
      averageGrade: averageGrade ?? this.averageGrade,
      completedAt: completedAt ?? this.completedAt,
      analytics: analytics ?? this.analytics,
    );
  }

  // Getters
  ParticipantResult? get winner =>
      participants.isNotEmpty ? participants.first : null;
  List<ParticipantResult> get topThree => participants.take(3).toList();
  int get totalParticipants => participants.length;
}

// Participant Result Model
class ParticipantResult {
  const ParticipantResult({
    required this.userId,
    required this.username,
    required this.rank,
    required this.score,
    required this.percentage,
    required this.grade,
    required this.xpEarned,
    required this.correctAnswers,
    required this.totalQuestions,
    this.xpBreakdown,
    this.performance,
  });

  factory ParticipantResult.fromMap(Map<String, dynamic> map) {
    return ParticipantResult(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      rank: map['rank'] ?? 1,
      score: map['score'] ?? 0,
      percentage: (map['percentage'] ?? 0.0).toDouble(),
      grade: map['grade'] ?? 'F',
      xpEarned: map['xpEarned'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      totalQuestions: map['totalQuestions'] ?? 0,
      xpBreakdown: map['xpBreakdown'],
      performance: map['performance'],
    );
  }
  final String userId;
  final String username;
  final int rank;
  final int score;
  final double percentage;
  final String grade;
  final int xpEarned;
  final int correctAnswers;
  final int totalQuestions;
  final Map<String, dynamic>? xpBreakdown;
  final Map<String, dynamic>? performance;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'rank': rank,
      'score': score,
      'percentage': percentage,
      'grade': grade,
      'xpEarned': xpEarned,
      'correctAnswers': correctAnswers,
      'totalQuestions': totalQuestions,
      'xpBreakdown': xpBreakdown,
      'performance': performance,
    };
  }

  ParticipantResult copyWith({
    String? userId,
    String? username,
    int? rank,
    int? score,
    double? percentage,
    String? grade,
    int? xpEarned,
    int? correctAnswers,
    int? totalQuestions,
    Map<String, dynamic>? xpBreakdown,
    Map<String, dynamic>? performance,
  }) {
    return ParticipantResult(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      rank: rank ?? this.rank,
      score: score ?? this.score,
      percentage: percentage ?? this.percentage,
      grade: grade ?? this.grade,
      xpEarned: xpEarned ?? this.xpEarned,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      xpBreakdown: xpBreakdown ?? this.xpBreakdown,
      performance: performance ?? this.performance,
    );
  }

  // Getters
  bool get isWinner => rank == 1;
  bool get isTopThree => rank <= 3;
  double get accuracy =>
      totalQuestions > 0 ? correctAnswers / totalQuestions : 0.0;
  String get rankDisplay {
    switch (rank) {
      case 1:
        return '🥇 1st';
      case 2:
        return '🥈 2nd';
      case 3:
        return '🥉 3rd';
      default:
        return '$rank${_getOrdinalSuffix(rank)}';
    }
  }

  String _getOrdinalSuffix(int number) {
    if (number >= 11 && number <= 13) return 'th';
    switch (number % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }
}

// Battle Message Model
class BattleMessage {
  const BattleMessage({
    required this.id,
    required this.userId,
    required this.username,
    required this.message,
    required this.timestamp,
    required this.type,
    this.imageUrl,
    this.metadata,
  });

  factory BattleMessage.fromMap(Map<String, dynamic> map) {
    return BattleMessage(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      message: map['message'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: MessageType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => MessageType.text,
      ),
      imageUrl: map['imageUrl'],
      metadata: map['metadata'],
    );
  }
  final String id;
  final String userId;
  final String username;
  final String message;
  final DateTime timestamp;
  final MessageType type;
  final String? imageUrl;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'username': username,
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
      'type': type.name,
      'imageUrl': imageUrl,
      'metadata': metadata,
    };
  }

  BattleMessage copyWith({
    String? id,
    String? userId,
    String? username,
    String? message,
    DateTime? timestamp,
    MessageType? type,
    String? imageUrl,
    Map<String, dynamic>? metadata,
  }) {
    return BattleMessage(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      imageUrl: imageUrl ?? this.imageUrl,
      metadata: metadata ?? this.metadata,
    );
  }

  // Getters
  bool get isSystemMessage => type == MessageType.system;
  bool get isImageMessage => type == MessageType.image;
  String get timeDisplay {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

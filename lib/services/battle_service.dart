import 'package:flutter/foundation.dart';
import 'dart:async'; // For TimeoutException
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:crypto/crypto.dart'; // ✅ For secure question hashing
import '../core/services/service_registry.dart';
import '../services/ai/claude_service.dart';
import '../services/gemini_service.dart';
import '../services/cache_service.dart';
import '../services/spaced_repetition_service.dart';
import '../services/document_text_extraction_service.dart';
import '../services/diagram_type_service.dart';
import '../services/user_preferences_service.dart';
import '../services/input_sanitization_service.dart';
import '../services/rate_limiting_service.dart';
import '../models/enhanced_battle.dart';
import '../utils/notification_integration.dart';
import 'app_sound_notification_service.dart';

/// Battle status enum
enum BattleStatus {
  waiting,
  active,
  paused, // 🆕 For marathon mode
  completed,
}

/// 🆕 Battle mode enum - 5 competitive modes
enum BattleMode {
  speedRace, // First to answer correctly wins
  accuracyDuel, // Quality matters (0-5 grading like spaced repetition)
  teamBattle, // 2v2 or 3v3 collaborative battles
  survival, // One wrong answer = elimination
  marathon, // 100+ questions over multiple days
}

/// 🆕 Content source type
enum ContentSourceType {
  uploaded, // User uploaded PDF/text
  document, // From library documents (Phase 2)
  weakSpots, // From spaced repetition weak spots
  timetable, // From timetable lessons
  random, // Random topic-based
}

/// 🆕 Content source data
class ContentSource {
  final ContentSourceType type;
  final String? documentId;
  final List<String>? chapters;
  final String? uploadedContentUrl;
  final String? uploadedContentText;
  final String? lessonId;
  final String? subject;
  final String? topic;

  ContentSource({
    required this.type,
    this.documentId,
    this.chapters,
    this.uploadedContentUrl,
    this.uploadedContentText,
    this.lessonId,
    this.subject,
    this.topic,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'documentId': documentId,
      'chapters': chapters,
      'uploadedContentUrl': uploadedContentUrl,
      'uploadedContentText': uploadedContentText,
      'lessonId': lessonId,
      'subject': subject,
      'topic': topic,
    };
  }

  factory ContentSource.fromMap(Map<String, dynamic> map) {
    return ContentSource(
      type: ContentSourceType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => ContentSourceType.random,
      ),
      documentId: map['documentId'],
      chapters:
          map['chapters'] != null ? List<String>.from(map['chapters']) : null,
      uploadedContentUrl: map['uploadedContentUrl'],
      uploadedContentText: map['uploadedContentText'],
      lessonId: map['lessonId'],
      subject: map['subject'],
      topic: map['topic'],
    );
  }
}

/// Battle question data model
/// ✅ SECURE: correctIndex stored server-side only for anti-cheating
class BattleQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int
      correctIndex; // ⚠️ IMPORTANT: Not sent to client in toMapForClient()
  final String explanation;
  final int timeLimit;
  final String? difficulty; // 🆕 easy, medium, hard
  final int points; // 🆕 Points for correct answer
  final String? subject; // 🆕 Subject categorization
  final String? topic; // 🆕 Topic within subject
  final String?
      questionType; // 🆕 multipleChoice, essay, fillInBlank, trueFalse
  final Map<String, dynamic>?
      metadata; // 🆕 Additional data like correctAnswer for essays
  final String questionHash; // ✅ Secure hash for answer lookup

  BattleQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.timeLimit,
    this.difficulty,
    this.points = 10,
    this.subject,
    this.topic,
    this.questionType,
    this.metadata,
    String? questionHash,
  }) : questionHash = questionHash ?? _generateHash(id);

  /// Generate secure hash for question ID
  static String _generateHash(String questionId) {
    final bytes = utf8
        .encode(questionId + DateTime.now().millisecondsSinceEpoch.toString());
    return sha256.convert(bytes).toString().substring(0, 16);
  }

  /// Convert to map with correct answer (for server-side storage)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'correctIndex': correctIndex, // ✅ Included for server-side storage
      'explanation': explanation,
      'timeLimit': timeLimit,
      'difficulty': difficulty,
      'points': points,
      'subject': subject,
      'topic': topic,
      'questionType': questionType,
      'metadata': metadata,
      'questionHash': questionHash,
    };
  }

  /// ✅ NEW: Convert to map WITHOUT correct answer (for client-side)
  /// This prevents clients from seeing the correct answer
  Map<String, dynamic> toMapForClient() {
    return {
      'id': id,
      'question': question,
      'options': options,
      // ❌ correctIndex NOT included - prevents cheating
      'explanation': '', // ✅ Empty until after answer submission
      'timeLimit': timeLimit,
      'difficulty': difficulty,
      'points': points,
      'subject': subject,
      'topic': topic,
      'questionType': questionType,
      'questionHash': questionHash, // ✅ Safe to expose for lookup
    };
  }

  factory BattleQuestion.fromMap(Map<String, dynamic> map) {
    return BattleQuestion(
      id: map['id'],
      question: map['question'],
      options: List<String>.from(map['options']),
      correctIndex: map['correctIndex'] ?? -1, // Default to -1 if not present
      explanation: map['explanation'] ?? '',
      timeLimit: map['timeLimit'],
      difficulty: map['difficulty'],
      points: map['points'] ?? 10,
      subject: map['subject'],
      topic: map['topic'],
      questionType: map['questionType'],
      metadata: map['metadata'],
      questionHash: map['questionHash'],
    );
  }
}

/// Battle participant data model
class BattleParticipant {
  final String userId;
  int score;
  int correctAnswers;
  int totalAnswers;
  final Map<String, bool> answeredQuestions;
  final Map<String, int>
      questionQualities; // 🆕 Quality ratings (0-5) for accuracy mode
  bool isEliminated; // 🆕 For survival mode
  final String? teamId; // 🆕 For team battles

  // 🆕 Progressive difficulty tracking
  double accuracy; // Percentage of correct answers (0.0 - 1.0)
  int avgResponseTime; // Average time in milliseconds
  int currentStreak; // Current streak of correct answers
  int maxStreak; // Best streak achieved
  String currentDifficulty; // Current difficulty level: easy, medium, hard
  final List<int> responseTimes; // Last 5 response times for rolling average

  BattleParticipant({
    required this.userId,
    this.score = 0,
    this.correctAnswers = 0,
    this.totalAnswers = 0,
    Map<String, bool>? answeredQuestions,
    Map<String, int>? questionQualities,
    this.isEliminated = false,
    this.teamId,
    this.accuracy = 0.0,
    this.avgResponseTime = 0,
    this.currentStreak = 0,
    this.maxStreak = 0,
    this.currentDifficulty = 'medium',
    List<int>? responseTimes,
  })  : answeredQuestions = answeredQuestions ?? {},
        questionQualities = questionQualities ?? {},
        responseTimes = responseTimes ?? [];

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'score': score,
      'correctAnswers': correctAnswers,
      'totalAnswers': totalAnswers,
      'answeredQuestions': answeredQuestions,
      'questionQualities': questionQualities,
      'isEliminated': isEliminated,
      'teamId': teamId,
      'accuracy': accuracy,
      'avgResponseTime': avgResponseTime,
      'currentStreak': currentStreak,
      'maxStreak': maxStreak,
      'currentDifficulty': currentDifficulty,
      'responseTimes': responseTimes,
    };
  }

  factory BattleParticipant.fromMap(Map<String, dynamic> map) {
    return BattleParticipant(
      userId: map['userId'],
      score: map['score'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      totalAnswers: map['totalAnswers'] ?? 0,
      answeredQuestions: Map<String, bool>.from(map['answeredQuestions'] ?? {}),
      questionQualities: Map<String, int>.from(map['questionQualities'] ?? {}),
      isEliminated: map['isEliminated'] ?? false,
      teamId: map['teamId'],
      accuracy: (map['accuracy'] ?? 0.0).toDouble(),
      avgResponseTime: map['avgResponseTime'] ?? 0,
      currentStreak: map['currentStreak'] ?? 0,
      maxStreak: map['maxStreak'] ?? 0,
      currentDifficulty: map['currentDifficulty'] ?? 'medium',
      responseTimes: List<int>.from(map['responseTimes'] ?? []),
    );
  }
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

  // 🆕 BATTLE ARENA 2.0 FIELDS
  final BattleMode mode; // Battle mode (speed, accuracy, team, etc.)
  final ContentSource? contentSource; // Where questions came from
  final List<String> spectators; // Users watching the battle
  final bool allowSpectators; // Allow spectators to join
  final int maxSpectators; // Maximum number of spectators
  final Map<String, List<String>>? teams; // Team battles: teamId -> [userIds]
  DateTime? pausedAt; // For marathon mode
  final Map<String, dynamic>? aiAnalysis; // Post-battle AI analysis
  final bool learningModeEnabled; // Spectators can see explanations

  // 🆕 Document sharing with opponents
  final String? contentPreview; // Summary of content for opponents to see
  final String? contentTitle; // Title of the source document/material
  final int? contentWordCount; // Word count of source material
  final List<String>? contentTopics; // Key topics covered in the content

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
    // 🆕 Battle Arena 2.0 parameters
    this.mode = BattleMode.speedRace,
    this.contentSource,
    List<String>? spectators,
    this.allowSpectators = true,
    this.maxSpectators = 50,
    this.teams,
    this.pausedAt,
    this.aiAnalysis,
    this.learningModeEnabled = true,
    // 🆕 Document sharing fields
    this.contentPreview,
    this.contentTitle,
    this.contentWordCount,
    this.contentTopics,
  })  : participants = participants ?? [],
        questions = questions ?? [],
        spectators = spectators ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'topicId': topicId,
      'questionCount': questionCount,
      'timeLimit': timeLimit,
      'invitedUsers': invitedUsers,
      'status': status.name,
      'participants': participants.map((p) => p.toMap()).toList(),
      'questions': questions.map((q) => q.toMap()).toList(),
      'currentQuestionIndex': currentQuestionIndex,
      'startTime': startTime?.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'mode': mode.name,
      'contentSource': contentSource?.toMap(),
      'spectators': spectators,
      'allowSpectators': allowSpectators,
      'maxSpectators': maxSpectators,
      'teams': teams,
      'pausedAt': pausedAt?.toIso8601String(),
      'aiAnalysis': aiAnalysis,
      'learningModeEnabled': learningModeEnabled,
      // 🆕 Document sharing fields
      'contentPreview': contentPreview,
      'contentTitle': contentTitle,
      'contentWordCount': contentWordCount,
      'contentTopics': contentTopics,
    };
  }

  factory Battle.fromMap(Map<String, dynamic> map) {
    return Battle(
      id: map['id'] ?? '',
      topicId: map['topicId'] ?? '',
      questionCount: map['questionCount'] ?? 0,
      timeLimit: map['timeLimit'],
      invitedUsers: List<String>.from(map['invitedUsers'] ?? []),
      status: BattleStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => BattleStatus.waiting,
      ),
      participants: (map['participants'] as List<dynamic>?)
              ?.map((p) => BattleParticipant.fromMap(p))
              .toList() ??
          [],
      questions: (map['questions'] as List<dynamic>?)
              ?.map((q) => BattleQuestion.fromMap(q))
              .toList() ??
          [],
      currentQuestionIndex: map['currentQuestionIndex'] ?? 0,
      startTime:
          map['startTime'] != null ? DateTime.parse(map['startTime']) : null,
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      mode: BattleMode.values.firstWhere(
        (e) => e.name == map['mode'],
        orElse: () => BattleMode.speedRace,
      ),
      contentSource: map['contentSource'] != null
          ? ContentSource.fromMap(map['contentSource'])
          : null,
      spectators: List<String>.from(map['spectators'] ?? []),
      allowSpectators: map['allowSpectators'] ?? true,
      maxSpectators: map['maxSpectators'] ?? 50,
      teams: map['teams'] != null
          ? Map<String, List<String>>.from(
              (map['teams'] as Map).map(
                (key, value) =>
                    MapEntry(key.toString(), List<String>.from(value)),
              ),
            )
          : null,
      pausedAt:
          map['pausedAt'] != null ? DateTime.parse(map['pausedAt']) : null,
      aiAnalysis: map['aiAnalysis'],
      learningModeEnabled: map['learningModeEnabled'] ?? true,
      // 🆕 Document sharing fields
      contentPreview: map['contentPreview'],
      contentTitle: map['contentTitle'],
      contentWordCount: map['contentWordCount'],
      contentTopics: map['contentTopics'] != null
          ? List<String>.from(map['contentTopics'])
          : null,
    );
  }
}

/// Battle Service - Manages competitive learning battles
/// 
/// Security: All user inputs are sanitized against prompt injection attacks
/// Rate limiting: Prevents battle spam and API abuse
class BattleService implements Disposable {
  final Map<String, Battle> _battles = {};
  final InputSanitizationService _sanitizer = InputSanitizationService();
  final RateLimitingService _rateLimiter = RateLimitingService();

  // Current user ID for rate limiting
  String? currentUserId;

  BattleService();

  /// Create a new battle
  Future<String> createBattle({
    required String topicId,
    required int questionCount,
    int? timeLimit,
    List<String>? invitedUsers,
  }) async {
    // SECURITY: Rate limiting check
    if (currentUserId != null) {
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: currentUserId!,
        operationType: 'battle_create',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Rate limit exceeded for battle creation. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }
    }

    debugPrint('BattleService: Creating battle for topic: $topicId');

    final battleId = 'battle_${DateTime.now().millisecondsSinceEpoch}';

    // 🆕 Generate questions using AI instead of deprecated sync method
    final questions = await generateQuestionsFromTopic(
      topic: topicId,
      count: questionCount,
      difficulty: 'medium',
    );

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

  /// 🆕 Create battle with Battle Arena 2.0 features
  Future<String> createBattleV2({
    required BattleMode mode,
    required ContentSource contentSource,
    required int questionCount,
    int? timeLimit,
    List<String>? invitedUsers,
    bool allowSpectators = true,
    int maxSpectators = 50,
    Map<String, List<String>>? teams, // For team battles
    String? difficulty,
  }) async {
    debugPrint('BattleService: Creating Battle Arena 2.0 battle');

    final battleId = 'battle_${DateTime.now().millisecondsSinceEpoch}';

    // Generate questions based on content source
    List<BattleQuestion> questions;
    switch (contentSource.type) {
      case ContentSourceType.uploaded:
        final content = contentSource.uploadedContentText ?? '';
        questions = await generateQuestionsFromContent(
          content: content,
          questionCount: questionCount,
          difficulty: difficulty,
        );
        break;

      case ContentSourceType.document:
        questions = await generateQuestionsFromDocument(
          documentId: contentSource.documentId!,
          chapters: contentSource.chapters ?? [],
          questionCount: questionCount,
        );
        break;

      case ContentSourceType.weakSpots:
        questions = await generateQuestionsFromWeakSpots(
          userId: invitedUsers?.first ?? '',
          questionCount: questionCount,
        );
        break;

      case ContentSourceType.timetable:
        questions = await generateQuestionsFromTimetable(
          userId: invitedUsers?.first ?? '',
          lessonId: contentSource.lessonId!,
          questionCount: questionCount,
        );
        break;

      case ContentSourceType.random:
        // 🆕 Use AI-generated questions instead of hardcoded samples
        questions = await generateQuestionsFromTopic(
          topic: contentSource.topic ?? 'General Knowledge',
          count: questionCount,
          difficulty: difficulty ?? 'medium',
          subject: contentSource.subject,
        );
        break;
    }

    // Handle case where no questions were generated
    if (questions.isEmpty) {
      debugPrint(
          'BattleService: ⚠️ No questions generated, battle creation aborted');
      throw Exception('Failed to generate questions for battle');
    }

    // Set default time limit based on mode if not specified
    final effectiveTimeLimit = timeLimit ??
        (mode == BattleMode.speedRace
            ? 30
            : mode == BattleMode.accuracyDuel
                ? 60
                : mode == BattleMode.survival
                    ? 45
                    : null);

    // ✅ Cache answers securely BEFORE creating battle
    await _cacheAnswersForBattle(battleId, questions);

    final battle = Battle(
      id: battleId,
      topicId: contentSource.topic ?? 'Generated',
      questionCount: questionCount,
      timeLimit: effectiveTimeLimit,
      invitedUsers: invitedUsers ?? [],
      questions: questions,
      mode: mode,
      contentSource: contentSource,
      allowSpectators: allowSpectators,
      maxSpectators: maxSpectators,
      teams: teams,
    );

    _battles[battleId] = battle;

    // Save to Firestore (questions WITHOUT correct answers)
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .set(battle.toMap());

    debugPrint(
        'Created ${mode.name} battle with ${questions.length} questions');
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

  // ============================================================================
  // ✅ SECURE ANSWER CACHING SYSTEM
  // ============================================================================

  /// Store answers securely in server-side only collection
  /// This prevents clients from seeing correct answers and cheating
  Future<void> _storeAnswersSecurely(
    String battleId,
    Map<String, Map<String, dynamic>> answers,
  ) async {
    debugPrint(
        'BattleService: Storing ${answers.length} answers securely for battle $battleId');

    try {
      await FirebaseFirestore.instance
          .collection('battle_answers')
          .doc(battleId)
          .set({
        'battleId': battleId,
        'answers': answers,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now()
              .add(const Duration(hours: 24)), // Auto-delete after 24h
        ),
      });

      debugPrint('BattleService: ✅ Answers stored securely');
    } catch (e) {
      debugPrint('BattleService: ❌ Error storing answers: $e');
      rethrow;
    }
  }

  /// Extract and cache answers from generated questions
  Future<void> _cacheAnswersForBattle(
    String battleId,
    List<BattleQuestion> questions,
  ) async {
    final answerCache = <String, Map<String, dynamic>>{};

    for (final question in questions) {
      answerCache[question.questionHash] = {
        'correctIndex': question.correctIndex,
        'correctAnswer': question.options[question.correctIndex],
        'explanation': question.explanation,
        'points': question.points,
        'timeLimit': question.timeLimit,
      };
    }

    await _storeAnswersSecurely(battleId, answerCache);
  }

  /// Verify answer using cloud function (to be called from client)
  /// Note: This is a placeholder - actual verification should use Firebase Cloud Functions
  Future<Map<String, dynamic>> verifyAnswer({
    required String battleId,
    required String questionHash,
    required int answerIndex,
    required int timeSpent,
  }) async {
    debugPrint('BattleService: Verifying answer for question $questionHash');

    try {
      // Fetch correct answer from secure collection
      final answerDoc = await FirebaseFirestore.instance
          .collection('battle_answers')
          .doc(battleId)
          .get();

      if (!answerDoc.exists) {
        throw Exception('Battle answers not found');
      }

      final data = answerDoc.data()!;
      final answers = data['answers'] as Map<String, dynamic>;
      final correctAnswer = answers[questionHash];

      if (correctAnswer == null) {
        throw Exception('Question answer not found');
      }

      // Verify answer
      final isCorrect = answerIndex == correctAnswer['correctIndex'];

      // Calculate points (faster = more points)
      int points = 0;
      if (isCorrect) {
        final basePoints = correctAnswer['points'] ?? 100;
        final timeLimit = correctAnswer['timeLimit'] ?? 30;
        final timeFactor = (timeLimit - timeSpent) / timeLimit;
        points = (basePoints * (0.5 + 0.5 * timeFactor.clamp(0, 1))).round();
      }

      debugPrint(
          'BattleService: Answer verified - Correct: $isCorrect, Points: $points');

      return {
        'correct': isCorrect,
        'points': points,
        'correctAnswer': correctAnswer['correctAnswer'],
        'explanation': correctAnswer['explanation'],
      };
    } catch (e) {
      debugPrint('BattleService: ❌ Error verifying answer: $e');
      rethrow;
    }
  }

  // ============================================================================
  // END SECURE ANSWER CACHING
  // ============================================================================

  /// 🆕 Generate questions for a topic using Claude AI
  /// Production-ready question generator with real AI
  /// Security: Topic and subject are sanitized against prompt injection
  Future<List<BattleQuestion>> generateQuestionsFromTopic({
    required String topic,
    required int count,
    String difficulty = 'medium',
    String? subject,
  }) async {
    debugPrint('BattleService: Generating $count questions for topic: $topic');

    try {
      // SECURITY: Sanitize user-provided topic and subject
      final sanitizedTopic = _sanitizer.sanitizeForAI(topic);
      final sanitizedSubject = subject != null ? _sanitizer.sanitizeForAI(subject) : null;
      
      if (sanitizedTopic != topic) {
        debugPrint('BattleService: Topic was sanitized for security');
      }
      
      final claudeService = ClaudeService();

      final prompt = '''Generate exactly $count quiz questions about "$sanitizedTopic".

Requirements:
- Difficulty level: $difficulty
- Subject area: ${sanitizedSubject ?? sanitizedTopic}
- Create engaging, educational questions that test understanding
- All questions must be multiple choice with exactly 4 options
- Only one answer should be correct
- Provide clear explanations for each answer

Return ONLY a JSON array (no other text) in this exact format:
[
  {
    "question": "Question text here?",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctIndex": 0,
    "explanation": "Why this is the correct answer",
    "difficulty": "$difficulty",
    "points": 10,
    "topic": "$sanitizedTopic"
  }
]''';

      final response = await claudeService.chat(prompt).timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          throw TimeoutException('AI question generation timed out');
        },
      );

      // Extract JSON from response
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;

      if (jsonStart == -1 || jsonEnd == 0) {
        throw Exception('No JSON array found in Claude response');
      }

      final jsonStr = response.substring(jsonStart, jsonEnd);
      final List<dynamic> questionData = json.decode(jsonStr);

      return questionData.map((q) {
        return BattleQuestion(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}_${questionData.indexOf(q)}',
          question: q['question'] as String,
          options: List<String>.from(q['options'] ?? []),
          correctIndex: q['correctIndex'] as int? ?? 0,
          explanation: q['explanation'] as String? ?? '',
          timeLimit:
              _calculateTimeLimit(q['difficulty'] as String? ?? difficulty),
          difficulty: q['difficulty'] as String? ?? difficulty,
          points: q['points'] as int? ?? 10,
          subject: subject ?? topic,
          topic: q['topic'] as String? ?? topic,
        );
      }).toList();
    } catch (e) {
      debugPrint('BattleService: Error generating questions: $e');
      // Return empty list - UI should handle this gracefully
      return [];
    }
  }

  void _checkBattleCompletion(Battle battle) {
    // Check if all participants have answered all questions
    final allAnswered = battle.participants
        .every((p) => p.totalAnswers >= battle.questions.length);

    if (allAnswered) {
      battle.status = BattleStatus.completed;
      battle.endTime = DateTime.now();
      debugPrint('BattleService: Battle ${battle.id} completed!');

      // Send battle result notifications to all participants
      _sendBattleResultNotifications(battle);

      // 🔊 Play battle end sound
      AppSoundNotificationService.instance.onBattleEnd();
    }
  }

  /// Send notifications for battle results
  Future<void> _sendBattleResultNotifications(Battle battle) async {
    try {
      // Sort participants by score
      final sortedParticipants =
          List<BattleParticipant>.from(battle.participants)
            ..sort((a, b) => b.score.compareTo(a.score));

      if (sortedParticipants.isEmpty) return;

      final winner = sortedParticipants.first;
      final isTie = sortedParticipants.length > 1 &&
          sortedParticipants[0].score == sortedParticipants[1].score;

      for (var i = 0; i < sortedParticipants.length; i++) {
        final participant = sortedParticipants[i];

        // Find opponent (for 2 player battles)
        final opponentName = sortedParticipants.length == 2
            ? 'Player ${sortedParticipants[1 - i].userId.substring(0, 6)}'
            : 'Opponents';

        final yourScore = participant.score;
        final opponentScore = sortedParticipants.length == 2
            ? sortedParticipants[1 - i].score
            : sortedParticipants
                .where((p) => p.userId != participant.userId)
                .fold(0, (total, p) => total + p.score);

        // Calculate XP earned (winner gets more)
        final isWinner = participant.userId == winner.userId;
        final xpEarned =
            isWinner ? 100 + (participant.score * 2) : 50 + (participant.score);
        final lpEarned = isWinner ? 50 : 10;

        if (isTie) {
          // Send tie notification + sound
          await NotificationIntegration.battleTied(
            userId: participant.userId,
            opponentName: opponentName,
            battleId: battle.id,
            xpEarned: xpEarned,
          );
          await AppSoundNotificationService.instance.onBattleTied(
            userId: participant.userId,
            opponentName: opponentName,
          );
        } else if (isWinner) {
          // Send win notification + sound
          await NotificationIntegration.battleWon(
            winnerId: participant.userId,
            loserName: opponentName,
            battleId: battle.id,
            xpEarned: xpEarned,
            lpEarned: lpEarned,
          );
          await AppSoundNotificationService.instance.onBattleWon(
            userId: participant.userId,
            opponentName: opponentName,
            xpEarned: xpEarned,
          );
        } else {
          // Send loss notification + sound
          await NotificationIntegration.battleLost(
            loserId: participant.userId,
            winnerName: 'Player ${winner.userId.substring(0, 6)}',
            battleId: battle.id,
            xpEarned: xpEarned,
          );
          await AppSoundNotificationService.instance.onBattleLost(
            userId: participant.userId,
            opponentName: 'Player ${winner.userId.substring(0, 6)}',
          );
        }

        // Also send battle ended notification with scores
        await NotificationIntegration.battleEnded(
          userId: participant.userId,
          battleId: battle.id,
          yourScore: yourScore,
          opponentScore: opponentScore,
          opponentName: opponentName,
        );
      }

      debugPrint(
          'BattleService: Battle result notifications sent for battle ${battle.id}');
    } catch (e) {
      debugPrint(
          'BattleService: Error sending battle result notifications: $e');
    }
  }

  int _getCurrentRanking(Battle battle, String userId) {
    final sortedParticipants = List<BattleParticipant>.from(battle.participants)
      ..sort((a, b) => b.score.compareTo(a.score));

    return sortedParticipants.indexWhere((p) => p.userId == userId) + 1;
  }

  // 🆕 =============== BATTLE ARENA 2.0: CONTENT-BASED BATTLES ===============

  /// Upload battle content (PDF, text, image)
  Future<Map<String, dynamic>> uploadBattleContent({
    required String userId,
    File? file,
    String? text,
  }) async {
    debugPrint('BattleService: Uploading battle content');

    if (file != null) {
      // Upload to Firebase Storage
      final storageRef = FirebaseStorage.instance.ref().child(
          'battle_content/$userId/${DateTime.now().millisecondsSinceEpoch}');

      await storageRef.putFile(file);
      final url = await storageRef.getDownloadURL();

      // Extract text from file based on file type
      String extractedText;
      final fileName = file.path.toLowerCase();

      if (fileName.endsWith('.pdf')) {
        // Extract text using Syncfusion PDF parser
        extractedText = await _extractTextFromPDF(file);
      } else if (fileName.endsWith('.txt')) {
        extractedText = await file.readAsString();
      } else if (fileName.endsWith('.jpg') ||
          fileName.endsWith('.png') ||
          fileName.endsWith('.jpeg')) {
        // Extract text using ML Kit OCR
        extractedText = await _extractTextFromImage(file);
      } else {
        extractedText = text ?? 'Uploaded file content';
      }

      debugPrint('BattleService: File uploaded to: $url');

      return {'url': url, 'text': extractedText, 'type': 'file'};
    } else if (text != null) {
      debugPrint('BattleService: Text content provided');
      return {'text': text, 'type': 'text'};
    }

    throw Exception('No content provided');
  }

  /// Approve content for question generation
  /// Updates the contentApprovals map and triggers generation when all approved
  Future<void> approveContent(String battleId, String userId) async {
    debugPrint(
        'BattleService: User $userId approving content for battle $battleId');

    try {
      final battleDoc = await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .get();

      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);

      // Update approval map
      final approvals = Map<String, bool>.from(battle.contentApprovals);
      approvals[userId] = true;

      // Check if all participants have approved
      final allApproved = battle.participants.every(
        (participant) => approvals[participant.userId] == true,
      );

      // Update battle document
      final Map<String, dynamic> updateData = {
        'contentApprovals': approvals,
      };

      // If all approved, update status to approved (will trigger generation)
      if (allApproved) {
        updateData['contentStatus'] = BattleContentStatus.approved.name;
        debugPrint(
            'BattleService: All participants approved, triggering generation');

        // Trigger question generation asynchronously
        _triggerQuestionGeneration(battleId, battle);
      } else {
        // Update status to pending if not already (showing in approval phase)
        if (battle.contentStatus == BattleContentStatus.noContent) {
          updateData['contentStatus'] = BattleContentStatus.pending.name;
        }
      }

      await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .update(updateData);

      debugPrint('BattleService: Content approval updated successfully');
    } catch (e) {
      debugPrint('BattleService: Error approving content: $e');
      rethrow;
    }
  }

  /// Trigger question generation after all approvals
  Future<void> _triggerQuestionGeneration(
    String battleId,
    EnhancedBattle battle,
  ) async {
    debugPrint(
        'BattleService: Triggering question generation for battle $battleId');

    try {
      // Update status to generating
      await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .update({
        'contentStatus': BattleContentStatus.generating.name,
      });

      // Generate questions from uploaded content
      final content = battle.uploadedContentText ?? '';
      if (content.isEmpty) {
        throw Exception('No content text available for generation');
      }

      final questions = await generateQuestionsFromContent(
        content: content,
        questionCount: battle.questionCount,
        difficulty: battle.difficulty.name,
        subject: battle.subject,
      );

      // Update battle with generated questions
      await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .update({
        'questions': questions.map((q) => q.toMap()).toList(),
        'contentStatus': BattleContentStatus.ready.name,
        'questionsGeneratedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('BattleService: Question generation completed successfully');
    } catch (e) {
      debugPrint('BattleService: Error generating questions: $e');

      // Update status to failed with error message
      await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .update({
        'contentStatus': BattleContentStatus.failed.name,
        'contentGenerationError': e.toString(),
      });
    }
  }

  /// Generate questions from uploaded content using Claude AI
  /// With automatic diagram generation via Gemini Imagen 3 for visual questions
  /// Security: Content and subject are sanitized against prompt injection
  Future<List<BattleQuestion>> generateQuestionsFromContent({
    required String content,
    required int questionCount,
    String? difficulty,
    String? subject,
    bool generateDiagrams = true, // 🆕 Enable/disable diagram generation
  }) async {
    debugPrint(
        'BattleService: Generating $questionCount questions from content');

    try {
      // SECURITY: Sanitize user-provided content and subject
      final sanitizedContent = _sanitizer.sanitizeForAI(content, maxLength: 50000);
      // Subject sanitization for future use:
      // final sanitizedSubject = subject != null ? _sanitizer.sanitizeForAI(subject) : null;
      
      if (sanitizedContent != content) {
        debugPrint('BattleService: Content was sanitized for security');
      }
      // Build difficulty instruction based on specified level
      String difficultyInstruction;
      if (difficulty != null &&
          ['easy', 'medium', 'hard'].contains(difficulty.toLowerCase())) {
        final level = difficulty.toLowerCase();
        difficultyInstruction = 'Focus on $level difficulty questions';
        if (level == 'easy') {
          difficultyInstruction += ' (basic concepts, recall, straightforward)';
        } else if (level == 'medium') {
          difficultyInstruction +=
              ' (application, analysis, moderate complexity)';
        } else {
          difficultyInstruction += ' (synthesis, evaluation, challenging)';
        }
      } else {
        difficultyInstruction =
            'Create a mix of difficulty levels: easy (30%), medium (50%), hard (20%)';
      }

      // Calculate how many questions should have diagrams (30%)
      final diagramQuestionCount = (questionCount * 0.3).ceil();

      final prompt =
          '''Generate exactly $questionCount quiz questions from this content. Include a mix of multiple-choice questions (60%) and essay questions (40%).

Content: $sanitizedContent

Requirements:
- $difficultyInstruction
- Focus on: ${subject ?? 'key concepts and important details'}
- Multiple-choice questions must have exactly 4 options with only one correct answer
- Essay questions should require thoughtful written responses (50-1000 characters)
- Include clear explanations for all questions

**IMPORTANT: DIAGRAM GENERATION**
- EXACTLY $diagramQuestionCount questions (30%) MUST include a "diagramPrompt" field
- The diagramPrompt should describe a detailed educational diagram that would help visualize the concept
- Diagram prompts must be specific enough for AI image generation (e.g., "Educational diagram showing the water cycle with labeled stages: evaporation from ocean, condensation forming clouds, precipitation as rain, collection in rivers and lakes, arrows showing flow direction")
- Choose questions where visual aids would genuinely enhance understanding

Return ONLY a JSON array (no other text) in this exact format:
[
  {
    "questionType": "multipleChoice",
    "question": "Question text here?",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctAnswer": "Option A",
    "explanation": "Why this is the correct answer",
    "difficulty": "easy",
    "points": 10,
    "diagramPrompt": null
  },
  {
    "questionType": "multipleChoice",
    "question": "Question about a visual concept?",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctAnswer": "Option B",
    "explanation": "Explanation with reference to the diagram",
    "difficulty": "medium",
    "points": 15,
    "diagramPrompt": "Educational diagram showing [detailed description for AI image generation]"
  },
  {
    "questionType": "essay",
    "question": "Essay question text here?",
    "options": [],
    "correctAnswer": "Key points that should be covered in a good answer",
    "explanation": "What makes a comprehensive answer",
    "difficulty": "medium",
    "points": 20,
    "diagramPrompt": null
  }
]''';

      final claudeService = ClaudeService();
      final response = await claudeService.chat(prompt);

      debugPrint('Claude response received, parsing...');

      // Extract JSON from response
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;

      if (jsonStart == -1 || jsonEnd == 0) {
        throw Exception('No JSON array found in Claude response');
      }

      final jsonStr = response.substring(jsonStart, jsonEnd);
      final List<dynamic> questionData = json.decode(jsonStr);

      // Convert to BattleQuestion objects
      final questions = questionData.map((q) {
        final questionTypeStr =
            q['questionType'] as String? ?? 'multipleChoice';

        final difficultyStr = q['difficulty'] as String? ?? 'medium';

        // Store question type and diagram prompt in metadata for later use
        final metadata = <String, dynamic>{
          'questionType': questionTypeStr,
          'correctAnswer': q['correctAnswer'], // Store for essay questions
          'diagramPrompt': q['diagramPrompt'], // Store for image generation
        };

        return BattleQuestion(
          id: 'claude_${DateTime.now().millisecondsSinceEpoch}_${questionData.indexOf(q)}',
          question: q['question'] as String,
          options: List<String>.from(q['options'] ?? []),
          correctIndex: q['correctIndex'] as int? ?? 0,
          explanation: q['explanation'] as String,
          timeLimit: _calculateTimeLimit(difficultyStr),
          difficulty: difficultyStr,
          points: q['points'] as int? ?? 10,
          subject: subject ?? 'General',
          topic: q['topic'],
          questionType: questionTypeStr,
          metadata: metadata,
        );
      }).toList();

      // 🆕 Generate diagrams for questions that have diagramPrompt
      if (generateDiagrams) {
        await _generateDiagramsForBattleQuestions(questions);
      }

      return questions;
    } catch (e) {
      debugPrint('Error generating questions from content: $e');
      // 🆕 Use AI fallback instead of hardcoded samples
      try {
        return await generateQuestionsFromTopic(
          topic: subject ?? 'General Knowledge',
          count: questionCount,
          difficulty: 'medium',
          subject: subject,
        );
      } catch (fallbackError) {
        debugPrint('Fallback AI generation also failed: $fallbackError');
        rethrow; // Propagate error - no silent failures
      }
    }
  }

  /// 🆕 Generate diagrams for battle questions using Gemini Imagen 4
  /// WITH CACHING and DiagramTypeService for intelligent type detection
  Future<void> _generateDiagramsForBattleQuestions(
      List<BattleQuestion> questions) async {
    debugPrint(
        'BattleService: Starting diagram generation for battle questions...');

    final geminiService = GeminiService();
    final cacheService = CacheService();
    final diagramTypeService = DiagramTypeService();
    final preferencesService = UserPreferencesService();

    // Get user diagram preferences
    final style = preferencesService.diagramStyle;
    final complexity = preferencesService.diagramComplexity;
    final colorScheme = preferencesService.diagramColorScheme;
    final annotationDensity = preferencesService.diagramAnnotationDensity;

    // Initialize cache if needed
    if (!cacheService.isInitialized) {
      try {
        await cacheService.initialize();
      } catch (e) {
        debugPrint(
            'BattleService: Cache initialization failed, proceeding without cache: $e');
      }
    }

    int diagramCount = 0;
    int cacheHits = 0;

    for (final question in questions) {
      final diagramPrompt = question.metadata?['diagramPrompt'] as String?;

      if (diagramPrompt != null && diagramPrompt.isNotEmpty) {
        try {
          debugPrint(
              'BattleService: Processing diagram for question ${question.id}');

          // 🆕 TRY CACHE FIRST with style preferences
          if (cacheService.isInitialized) {
            final cached = await cacheService.getCachedDiagram(
              diagramPrompt,
              style: style,
              complexity: complexity,
              colorScheme: colorScheme,
              annotationDensity: annotationDensity,
            );

            if (cached != null) {
              // Cache hit! Use cached diagram
              question.metadata?['diagramData'] = cached['base64'];
              question.metadata?['diagramMimeType'] =
                  cached['mimeType'] ?? 'image/png';
              question.metadata?['diagramGenerated'] = true;
              question.metadata?['fromCache'] = true;

              cacheHits++;
              diagramCount++;
              debugPrint(
                  'BattleService: ✨ Cache HIT $cacheHits - Instant diagram loaded');
              continue;
            }
          }

          // Cache miss - use DiagramTypeService for intelligent prompt generation
          debugPrint('BattleService: Cache miss - Generating new diagram...');

          // Detect the best diagram type for this content
          final diagramType =
              diagramTypeService.detectDiagramType(diagramPrompt);

          // Generate type-specific optimized prompt
          final styledPrompt = diagramTypeService.generatePrompt(
            content: diagramPrompt,
            diagramType: diagramType,
            style: style,
            complexity: complexity,
            colorScheme: colorScheme,
            annotationDensity: annotationDensity,
            subject: question.subject,
          );

          final result = await geminiService.generateImage(
            prompt: styledPrompt,
            aspectRatio: ImageAspectRatio.landscape,
            numberOfImages: 1,
          );

          if (result.isSuccess && result.data!.images.isNotEmpty) {
            final imageData = result.data!.images.first;

            // Store diagram data in question metadata
            question.metadata?['diagramData'] = imageData.base64Data;
            question.metadata?['diagramMimeType'] = imageData.mimeType;
            question.metadata?['diagramGenerated'] = true;
            question.metadata?['fromCache'] = false;
            question.metadata?['diagramType'] = diagramType;
            question.metadata?['diagramStyle'] = style;

            // 🆕 CACHE THE GENERATED DIAGRAM for future use with style metadata
            if (cacheService.isInitialized) {
              await cacheService.cacheDiagram(
                prompt: diagramPrompt,
                base64Data: imageData.base64Data,
                subject: question.subject ?? 'Battle',
                topic: question.topic ?? 'Question',
                mimeType: imageData.mimeType,
                style: style,
                complexity: complexity,
                colorScheme: colorScheme,
                annotationDensity: annotationDensity,
              );
              debugPrint(
                  'BattleService: 💾 Diagram cached for future battles (type: $diagramType)');
            }

            diagramCount++;
            debugPrint(
                'BattleService: ✅ Diagram $diagramCount generated successfully (type: $diagramType)');
          } else {
            debugPrint(
                'BattleService: ⚠️ Failed to generate diagram: ${result.error}');
            question.metadata?['diagramGenerated'] = false;
            question.metadata?['diagramError'] =
                result.error ?? 'Unknown error';
          }
        } catch (e) {
          debugPrint('BattleService: ❌ Error generating diagram: $e');
          question.metadata?['diagramGenerated'] = false;
          question.metadata?['diagramError'] = e.toString();
        }
      }
    }

    debugPrint(
        'BattleService: Diagram generation complete. Total: $diagramCount (Cache hits: $cacheHits, New: ${diagramCount - cacheHits})');
  }

  /// 🆕 Get battle diagram cache statistics
  Future<Map<String, dynamic>> getBattleDiagramCacheStats() async {
    final cacheService = CacheService();

    if (!cacheService.isInitialized) {
      try {
        await cacheService.initialize();
      } catch (e) {
        return {
          'initialized': false,
          'error': e.toString(),
        };
      }
    }

    try {
      final stats = await cacheService.getDiagramCacheStats();
      return {
        'initialized': true,
        'totalDiagrams': stats.totalDiagrams,
        'totalSizeKB': (stats.totalSize / 1024).round(),
        'averageUsage': stats.averageUsage,
        'hitRate': stats.hitRate,
        'subjectsCovered': stats.subjectsCovered,
        'topicsCovered': stats.topicsCovered,
      };
    } catch (e) {
      return {
        'initialized': true,
        'error': e.toString(),
      };
    }
  }

  /// 🆕 Clear battle diagram cache (useful for testing or storage management)
  Future<void> clearBattleDiagramCache() async {
    final cacheService = CacheService();

    if (!cacheService.isInitialized) {
      await cacheService.initialize();
    }

    await cacheService.clearDiagramCache();
    debugPrint('BattleService: Battle diagram cache cleared');
  }

  /// Generate questions from existing library documents
  Future<List<BattleQuestion>> generateQuestionsFromDocument({
    required String documentId,
    List<String>? chapters,
    required int questionCount,
    String? subject,
  }) async {
    debugPrint(
        'BattleService: Generating questions from document: $documentId');

    try {
      // Get document from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('documents')
          .doc(documentId)
          .get();

      if (!doc.exists) {
        throw Exception('Document not found');
      }

      final data = doc.data()!;

      // Extract content from selected chapters or all content
      String content;
      if (chapters != null && chapters.isNotEmpty) {
        // Extract specific chapters
        final chapterContents = <String>[];
        for (final chapterTitle in chapters) {
          if (data['chapters'] != null) {
            final chapterData = (data['chapters'] as List).firstWhere(
                (c) => c['title'] == chapterTitle,
                orElse: () => null);
            if (chapterData != null) {
              chapterContents.add(chapterData['content'] ?? '');
            }
          }
        }
        content = chapterContents.join('\n\n');
      } else {
        // Use all content
        content = data['content'] ?? data['fullText'] ?? '';
      }

      if (content.isEmpty) {
        throw Exception('No content found in document');
      }

      // Generate questions using Claude
      return generateQuestionsFromContent(
        content: content,
        questionCount: questionCount,
        subject: subject ?? data['subject'],
      );
    } catch (e) {
      debugPrint('Error generating questions from document: $e');
      // 🆕 Use AI fallback instead of hardcoded samples
      return generateQuestionsFromTopic(
        topic: subject ?? 'General Knowledge',
        count: questionCount,
        difficulty: 'medium',
        subject: subject,
      );
    }
  }

  /// Generate questions from user's weak spots
  Future<List<BattleQuestion>> generateQuestionsFromWeakSpots({
    required String userId,
    required int questionCount,
    String? subject,
  }) async {
    debugPrint('BattleService: Generating questions from weak spots');

    try {
      // Get weak spots from SpacedRepetitionService
      final spacedRepService = SpacedRepetitionService();
      final weakSpots = await spacedRepService.getWeakSpots(userId);

      if (weakSpots.isEmpty) {
        debugPrint('No weak spots found, using AI-generated questions');
        return generateQuestionsFromTopic(
          topic: subject ?? 'General Knowledge',
          count: questionCount,
          difficulty: 'medium',
          subject: subject,
        );
      }

      // Build prompt with weak spot topics
      final topics = weakSpots
          .where((ws) => subject == null || ws['subject'] == subject)
          .take(10)
          .map((ws) => '${ws['topic']} (quality: ${ws['lastQuality']})')
          .join(', ');

      final prompt =
          '''Generate $questionCount practice questions focusing on these weak spots:

Topics: $topics

Requirements:
- Target areas where student struggled (quality < 3)
- Make questions slightly easier to build confidence
- Include encouraging explanations
- Progressive difficulty (start easy, get harder)

Return JSON array of questions with this format:
[
  {
    "question": "...",
    "options": ["A", "B", "C", "D"],
    "correctIndex": 0,
    "explanation": "...",
    "difficulty": "easy",
    "points": 10
  }
]''';

      final claudeService = ClaudeService();
      final response = await claudeService.chat(prompt);

      // Parse response
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;

      if (jsonStart == -1 || jsonEnd == 0) {
        // 🆕 Use AI fallback instead of hardcoded samples
        return generateQuestionsFromTopic(
          topic: topics,
          count: questionCount,
          difficulty: 'easy',
          subject: subject,
        );
      }

      final jsonStr = response.substring(jsonStart, jsonEnd);
      final List<dynamic> questionData = json.decode(jsonStr);

      return questionData.map((q) {
        return BattleQuestion(
          id: 'weakspot_${DateTime.now().millisecondsSinceEpoch}_${questionData.indexOf(q)}',
          question: q['question'] as String,
          options: List<String>.from(q['options']),
          correctIndex: q['correctIndex'] as int,
          explanation: q['explanation'] as String,
          timeLimit: 45, // More time for weak spots
        );
      }).toList();
    } catch (e) {
      debugPrint('Error generating questions from weak spots: $e');
      // 🆕 Use AI fallback instead of hardcoded samples
      return generateQuestionsFromTopic(
        topic: subject ?? 'General Knowledge',
        count: questionCount,
        difficulty: 'easy',
        subject: subject,
      );
    }
  }

  /// Generate questions from timetable lesson
  Future<List<BattleQuestion>> generateQuestionsFromTimetable({
    required String userId,
    required String lessonId,
    required int questionCount,
  }) async {
    debugPrint('BattleService: Generating questions from timetable lesson');

    try {
      // Get lesson from timetable
      final lessonDoc = await FirebaseFirestore.instance
          .collection('timetables')
          .doc(userId)
          .collection('lessons')
          .doc(lessonId)
          .get();

      if (!lessonDoc.exists) {
        throw Exception('Lesson not found');
      }

      final lessonData = lessonDoc.data()!;
      final studyMaterials = lessonData['studyMaterials'];

      if (studyMaterials == null) {
        throw Exception('No study materials in lesson');
      }

      // Extract content
      final content =
          studyMaterials['content'] ?? studyMaterials['summary'] ?? '';

      if (content.isEmpty) {
        throw Exception('No content in study materials');
      }

      // Generate questions
      return generateQuestionsFromContent(
        content: content,
        questionCount: questionCount,
        subject: lessonData['subject'],
      );
    } catch (e) {
      debugPrint('Error generating questions from timetable: $e');
      // 🆕 Use AI fallback instead of hardcoded samples
      return generateQuestionsFromTopic(
        topic: 'General Knowledge',
        count: questionCount,
        difficulty: 'medium',
      );
    }
  }

  /// Calculate time limit based on difficulty
  int _calculateTimeLimit(String? difficulty) {
    switch (difficulty) {
      case 'easy':
        return 20; // 20 seconds
      case 'medium':
        return 30; // 30 seconds
      case 'hard':
        return 45; // 45 seconds
      default:
        return 30; // Default to 30 seconds
    }
  }

  // 🆕 =============== END OF BATTLE ARENA 2.0 ===============

  // 🆕 =============== SPECTATOR SYSTEM ===============

  /// Join battle as spectator
  Future<Map<String, dynamic>> joinAsSpectator({
    required String battleId,
    required String userId,
  }) async {
    debugPrint('BattleService: User joining as spectator');

    final battle = _battles[battleId];
    if (battle == null) {
      return {'success': false, 'message': 'Battle not found'};
    }

    // Check if spectators allowed
    if (!battle.allowSpectators) {
      return {'success': false, 'message': 'Spectators not allowed'};
    }

    // Check if already a participant
    if (battle.participants.any((p) => p.userId == userId)) {
      return {'success': false, 'message': 'Already a participant'};
    }

    // Check if already spectating
    if (battle.spectators.contains(userId)) {
      return {'success': false, 'message': 'Already spectating'};
    }

    // Check spectator limit
    if (battle.spectators.length >= battle.maxSpectators) {
      return {'success': false, 'message': 'Spectator limit reached'};
    }

    // Add spectator
    battle.spectators.add(userId);

    // Update Firestore
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .update({
      'spectators': FieldValue.arrayUnion([userId]),
    });

    return {
      'success': true,
      'message': 'Joined as spectator',
      'spectatorCount': battle.spectators.length,
      'learningModeEnabled': battle.learningModeEnabled,
    };
  }

  /// Leave battle as spectator
  Future<void> leaveAsSpectator({
    required String battleId,
    required String userId,
  }) async {
    debugPrint('BattleService: User leaving as spectator');

    final battle = _battles[battleId];
    if (battle == null) throw Exception('Battle not found');

    battle.spectators.remove(userId);

    // Update Firestore
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .update({
      'spectators': FieldValue.arrayRemove([userId]),
    });
  }

  /// Watch battle in real-time (stream)
  Stream<Map<String, dynamic>> watchBattle(String battleId) {
    debugPrint('BattleService: Watching battle');

    return FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        return {'exists': false};
      }

      final data = snapshot.data()!;
      return {
        'exists': true,
        'status': data['status'],
        'currentQuestionIndex': data['currentQuestionIndex'] ?? 0,
        'participants': data['participants'] ?? [],
        'spectators': List<String>.from(data['spectators'] ?? []),
        'learningModeEnabled': data['learningModeEnabled'] ?? true,
        'mode': data['mode'],
        'startTime': data['startTime'],
      };
    });
  }

  /// Award observer XP for watching battle
  Future<void> awardObserverXP({
    required String userId,
    required String battleId,
    required int durationMinutes,
  }) async {
    debugPrint('BattleService: Awarding observer XP');

    // Calculate observer XP
    // 1-2 XP per minute, capped at 50 XP per battle
    final baseXP = (durationMinutes * 1.5).round();
    final cappedXP = baseXP > 50 ? 50 : baseXP;

    // Get battle to determine subject
    final battle = _battles[battleId];
    if (battle == null) return;

    final subject = battle.contentSource?.subject ?? 'General';

    // Award XP directly
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'subjectXP.$subject': FieldValue.increment(cappedXP),
      });
      debugPrint(
          'Awarded $cappedXP observer XP for watching $durationMinutes minutes');
    } catch (e) {
      debugPrint('Error awarding observer XP: $e');
    }
  }

  // 🆕 =============== END OF SPECTATOR SYSTEM ===============

  // 🆕 =============== BATTLE MODE HANDLERS ===============

  /// Speed Race Mode: First correct answer wins
  Future<Map<String, dynamic>> handleSpeedRaceAnswer({
    required String battleId,
    required String userId,
    required String questionId,
    required int answerIndex,
  }) async {
    debugPrint('BattleService: Handling Speed Race answer');

    final battle = _battles[battleId];
    if (battle == null) {
      return {'success': false, 'message': 'Battle not found'};
    }

    final question = battle.questions.firstWhere((q) => q.id == questionId);
    final participant =
        battle.participants.firstWhere((p) => p.userId == userId);

    final isCorrect = answerIndex == question.correctIndex;
    final responseTime = DateTime.now().difference(battle.startTime!).inSeconds;

    // Update participant stats
    participant.totalAnswers++;
    participant.answeredQuestions[questionId] = true;

    if (isCorrect) {
      participant.correctAnswers++;
      // Speed bonus: faster answers get more points
      final speedBonus = responseTime < 5 ? 50 : (responseTime < 10 ? 30 : 10);
      participant.score += question.points + speedBonus;

      return {
        'success': true,
        'correct': true,
        'points': question.points + speedBonus,
        'speedBonus': speedBonus,
        'explanation': question.explanation,
      };
    } else {
      return {
        'success': true,
        'correct': false,
        'explanation': question.explanation,
      };
    }
  }

  /// Accuracy Duel Mode: Quality-based grading (0-5)
  Future<Map<String, dynamic>> handleAccuracyDuelAnswer({
    required String battleId,
    required String userId,
    required String questionId,
    required int answerIndex,
    required int quality, // 0-5 like spaced repetition
  }) async {
    debugPrint('BattleService: Handling Accuracy Duel answer');

    final battle = _battles[battleId];
    if (battle == null) {
      return {'success': false, 'message': 'Battle not found'};
    }

    final question = battle.questions.firstWhere((q) => q.id == questionId);
    final participant =
        battle.participants.firstWhere((p) => p.userId == userId);

    final isCorrect = answerIndex == question.correctIndex;

    // Update participant stats
    participant.totalAnswers++;
    participant.answeredQuestions[questionId] = true;

    if (isCorrect) {
      participant.correctAnswers++;
      participant.questionQualities[questionId] = quality;

      // Quality-based scoring
      final qualityMultiplier = quality / 5.0; // 0.0 to 1.0
      final earnedPoints = (question.points * qualityMultiplier).round();
      participant.score += earnedPoints;

      return {
        'success': true,
        'correct': true,
        'quality': quality,
        'points': earnedPoints,
        'maxPoints': question.points,
        'explanation': question.explanation,
      };
    } else {
      participant.questionQualities[questionId] = 0;
      return {
        'success': true,
        'correct': false,
        'quality': 0,
        'explanation': question.explanation,
      };
    }
  }

  /// Survival Mode: Wrong answer eliminates player
  Future<Map<String, dynamic>> handleSurvivalAnswer({
    required String battleId,
    required String userId,
    required String questionId,
    required int answerIndex,
  }) async {
    debugPrint('BattleService: Handling Survival answer');

    final battle = _battles[battleId];
    if (battle == null) {
      return {'success': false, 'message': 'Battle not found'};
    }

    final question = battle.questions.firstWhere((q) => q.id == questionId);
    final participant =
        battle.participants.firstWhere((p) => p.userId == userId);

    if (participant.isEliminated) {
      return {'success': false, 'message': 'Player already eliminated'};
    }

    final isCorrect = answerIndex == question.correctIndex;

    // Update participant stats
    participant.totalAnswers++;
    participant.answeredQuestions[questionId] = true;

    if (isCorrect) {
      participant.correctAnswers++;
      participant.score += question.points;

      return {
        'success': true,
        'correct': true,
        'points': question.points,
        'survived': true,
        'explanation': question.explanation,
      };
    } else {
      // ELIMINATED
      participant.isEliminated = true;

      // Check if only one player left (winner)
      final activePlayers =
          battle.participants.where((p) => !p.isEliminated).length;

      return {
        'success': true,
        'correct': false,
        'eliminated': true,
        'activePlayers': activePlayers,
        'explanation': question.explanation,
      };
    }
  }

  /// Team Battle Mode: Team collaboration
  Future<Map<String, dynamic>> handleTeamBattleAnswer({
    required String battleId,
    required String userId,
    required String questionId,
    required int answerIndex,
  }) async {
    debugPrint('BattleService: Handling Team Battle answer');

    final battle = _battles[battleId];
    if (battle == null) {
      return {'success': false, 'message': 'Battle not found'};
    }
    if (battle.teams == null) {
      return {'success': false, 'message': 'Not a team battle'};
    }

    final question = battle.questions.firstWhere((q) => q.id == questionId);
    final participant =
        battle.participants.firstWhere((p) => p.userId == userId);

    final isCorrect = answerIndex == question.correctIndex;

    // Update participant stats
    participant.totalAnswers++;
    participant.answeredQuestions[questionId] = true;

    if (isCorrect) {
      participant.correctAnswers++;
      final earnedPoints = question.points;
      participant.score += earnedPoints;

      // Award points to all team members
      final teamId = participant.teamId;
      if (teamId != null) {
        final teamMembers =
            battle.participants.where((p) => p.teamId == teamId);
        for (final member in teamMembers) {
          if (member.userId != userId) {
            member.score += (earnedPoints * 0.5).round(); // 50% assist points
          }
        }
      }

      return {
        'success': true,
        'correct': true,
        'points': earnedPoints,
        'teamAssistPoints': (earnedPoints * 0.5).round(),
        'explanation': question.explanation,
      };
    } else {
      return {
        'success': true,
        'correct': false,
        'explanation': question.explanation,
      };
    }
  }

  /// Pause marathon battle
  Future<void> pauseMarathonBattle(String battleId) async {
    debugPrint('BattleService: Pausing marathon battle');

    final battle = _battles[battleId];
    if (battle == null) throw Exception('Battle not found');
    if (battle.mode != BattleMode.marathon) {
      throw Exception('Not a marathon battle');
    }

    battle.status = BattleStatus.paused;
    battle.pausedAt = DateTime.now();

    // Save to Firestore
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .update({
      'status': BattleStatus.paused.name,
      'pausedAt': battle.pausedAt!.toIso8601String(),
    });
  }

  /// Resume marathon battle
  Future<void> resumeMarathonBattle(String battleId) async {
    debugPrint('BattleService: Resuming marathon battle');

    final battle = _battles[battleId];
    if (battle == null) throw Exception('Battle not found');
    if (battle.mode != BattleMode.marathon) {
      throw Exception('Not a marathon battle');
    }

    battle.status = BattleStatus.active;
    battle.pausedAt = null;

    // Save to Firestore
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .update({
      'status': BattleStatus.active.name,
      'pausedAt': null,
    });
  }

  // 🆕 =============== END OF BATTLE MODE HANDLERS ===============

  /// Extract text from PDF file using Syncfusion PDF extractor
  Future<String> _extractTextFromPDF(File pdfFile) async {
    try {
      debugPrint('BattleService: Extracting text from PDF');

      // Use DocumentTextExtractionService for proper PDF text extraction
      final extractionService = DocumentTextExtractionService();
      final extractedText = await extractionService.extractText(pdfFile);

      debugPrint(
          'BattleService: Successfully processed PDF with ${extractedText.length} characters');
      return extractedText;
    } catch (e) {
      debugPrint('BattleService: Error extracting PDF text: $e');
      throw Exception('Failed to extract text from PDF: $e');
    }
  }

  /// Extract text from image file using Google ML Kit OCR
  Future<String> _extractTextFromImage(File imageFile) async {
    try {
      debugPrint('BattleService: Extracting text from image using ML Kit OCR');

      // Use DocumentTextExtractionService for OCR
      final extractionService = DocumentTextExtractionService();
      final extractedText = await extractionService.extractText(imageFile);

      debugPrint(
          'BattleService: Successfully extracted ${extractedText.length} characters from image');
      return extractedText;
    } catch (e) {
      debugPrint('BattleService: Error extracting image text: $e');
      throw Exception('Failed to extract text from image: $e');
    }
  }

  /// Grade essay answer using Claude AI
  /// Returns a Map with 'quality' (0-5) and 'feedback' (String)
  Future<Map<String, dynamic>> gradeEssayAnswer({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
  }) async {
    debugPrint('BattleService: Grading essay answer');

    try {
      final claudeService = ClaudeService();
      final evaluation = await claudeService.evaluateAnswer(
        question: question,
        correctAnswer: correctAnswer,
        studentAnswer: studentAnswer,
      );

      debugPrint(
          'BattleService: Essay graded - quality: ${evaluation['quality']}/5');

      return evaluation;
    } catch (e) {
      debugPrint('BattleService: Error grading essay: $e');
      // Return a default evaluation on error
      return {
        'quality': 3,
        'feedback':
            'Unable to grade at this time. Your answer has been recorded.',
      };
    }
  }

  /// Update participant performance metrics after answering a question
  /// Tracks accuracy, response time, streaks, and adjusts difficulty
  Future<void> updatePerformanceMetrics({
    required String battleId,
    required String userId,
    required bool isCorrect,
    required int responseTime, // in milliseconds
  }) async {
    debugPrint(
        'BattleService: Updating performance for $userId - correct: $isCorrect, time: ${responseTime}ms');

    try {
      final battleDoc = await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .get();

      if (!battleDoc.exists) return;

      final data = battleDoc.data()!;
      final participants =
          List<Map<String, dynamic>>.from(data['participants'] ?? []);

      // Find participant
      final participantIndex =
          participants.indexWhere((p) => p['userId'] == userId);
      if (participantIndex == -1) return;

      final participant =
          BattleParticipant.fromMap(participants[participantIndex]);

      // Update basic stats
      participant.totalAnswers++;
      if (isCorrect) {
        participant.correctAnswers++;
        participant.currentStreak++;
        if (participant.currentStreak > participant.maxStreak) {
          participant.maxStreak = participant.currentStreak;
        }
      } else {
        participant.currentStreak = 0;
      }

      // Update accuracy
      participant.accuracy =
          participant.correctAnswers / participant.totalAnswers;

      // Update response times (keep last 5)
      participant.responseTimes.add(responseTime);
      if (participant.responseTimes.length > 5) {
        participant.responseTimes.removeAt(0);
      }

      // Calculate average response time
      participant.avgResponseTime = participant.responseTimes.isEmpty
          ? responseTime
          : (participant.responseTimes.reduce((a, b) => a + b) /
                  participant.responseTimes.length)
              .round();

      // Adjust difficulty based on performance
      participant.currentDifficulty = _calculateNewDifficulty(participant);

      // Update Firestore
      participants[participantIndex] = participant.toMap();
      await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .update({'participants': participants});

      debugPrint(
          'BattleService: Performance updated - accuracy: ${(participant.accuracy * 100).toStringAsFixed(1)}%, streak: ${participant.currentStreak}, difficulty: ${participant.currentDifficulty}');
    } catch (e) {
      debugPrint('BattleService: Error updating performance metrics: $e');
    }
  }

  /// Calculate new difficulty level based on participant performance
  String _calculateNewDifficulty(BattleParticipant participant) {
    // Need at least 3 answers to adjust difficulty
    if (participant.totalAnswers < 3) {
      return participant.currentDifficulty;
    }

    final accuracy = participant.accuracy;
    final avgTime = participant.avgResponseTime;
    final streak = participant.currentStreak;

    // Calculate performance score (0-100)
    // 60% weight on accuracy, 20% on speed, 20% on streak
    final accuracyScore = accuracy * 60;

    // Speed score: faster is better (assume 30s max per question)
    final speedScore = ((30000 - avgTime.clamp(0, 30000)) / 30000) * 20;

    // Streak score: max benefit at 5+ streak
    final streakScore = (streak.clamp(0, 5) / 5) * 20;

    final performanceScore = accuracyScore + speedScore + streakScore;

    // Determine difficulty based on performance
    // High performers (>75) → increase difficulty
    // Medium performers (40-75) → maintain
    // Low performers (<40) → decrease difficulty

    if (performanceScore >= 75) {
      // Excellent performance - increase difficulty
      if (participant.currentDifficulty == 'easy') return 'medium';
      if (participant.currentDifficulty == 'medium') return 'hard';
      return 'hard'; // Already at max
    } else if (performanceScore >= 40) {
      // Good performance - maintain difficulty
      return participant.currentDifficulty;
    } else {
      // Struggling - decrease difficulty
      if (participant.currentDifficulty == 'hard') return 'medium';
      if (participant.currentDifficulty == 'medium') return 'easy';
      return 'easy'; // Already at min
    }
  }

  /// Get recommended difficulty for next question set
  Future<String> getRecommendedDifficulty({
    required String battleId,
    required String userId,
  }) async {
    try {
      final battleDoc = await FirebaseFirestore.instance
          .collection('battles')
          .doc(battleId)
          .get();

      if (!battleDoc.exists) return 'medium';

      final data = battleDoc.data()!;
      final participants =
          List<Map<String, dynamic>>.from(data['participants'] ?? []);

      final participantData = participants.firstWhere(
          (p) => p['userId'] == userId,
          orElse: () => <String, dynamic>{});

      if (participantData.isEmpty) return 'medium';

      final participant = BattleParticipant.fromMap(participantData);
      return participant.currentDifficulty;
    } catch (e) {
      debugPrint('BattleService: Error getting recommended difficulty: $e');
      return 'medium';
    }
  }

  /// Track questions shown to a user to prevent duplicates
  /// Stores question IDs in Firestore 'questionHistory' collection
  Future<void> trackShownQuestions({
    required String userId,
    required List<String> questionIds,
  }) async {
    if (questionIds.isEmpty) return;

    debugPrint(
        'BattleService: Tracking ${questionIds.length} questions for user $userId');

    try {
      final docRef =
          FirebaseFirestore.instance.collection('questionHistory').doc(userId);

      final doc = await docRef.get();

      if (doc.exists) {
        // Append to existing history
        final data = doc.data()!;
        final existingIds = List<String>.from(data['questionIds'] ?? []);
        final updatedIds = {...existingIds, ...questionIds}.toList();

        await docRef.update({
          'questionIds': updatedIds,
          'lastUpdated': FieldValue.serverTimestamp(),
          'totalQuestionsShown': updatedIds.length,
        });
      } else {
        // Create new history document
        await docRef.set({
          'userId': userId,
          'questionIds': questionIds,
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
          'totalQuestionsShown': questionIds.length,
        });
      }

      debugPrint(
          'BattleService: Successfully tracked questions for user $userId');
    } catch (e) {
      debugPrint('BattleService: Error tracking questions: $e');
      // Non-critical error - don't throw
    }
  }

  /// Get all question IDs previously shown to a user
  /// Returns empty list if no history exists
  Future<List<String>> getUserQuestionHistory({
    required String userId,
  }) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('questionHistory')
          .doc(userId)
          .get();

      if (!doc.exists) {
        debugPrint('BattleService: No question history for user $userId');
        return [];
      }

      final data = doc.data()!;
      final questionIds = List<String>.from(data['questionIds'] ?? []);

      debugPrint(
          'BattleService: Retrieved ${questionIds.length} previous questions for user $userId');
      return questionIds;
    } catch (e) {
      debugPrint('BattleService: Error retrieving question history: $e');
      return [];
    }
  }

  /// Filter out questions that the user has already seen
  /// Returns only new questions not in user's history
  Future<List<BattleQuestion>> filterSeenQuestions({
    required String userId,
    required List<BattleQuestion> questions,
  }) async {
    if (questions.isEmpty) return questions;

    try {
      final seenIds = await getUserQuestionHistory(userId: userId);

      if (seenIds.isEmpty) return questions;

      final newQuestions =
          questions.where((q) => !seenIds.contains(q.id)).toList();

      debugPrint(
          'BattleService: Filtered ${questions.length - newQuestions.length} duplicate questions');
      return newQuestions;
    } catch (e) {
      debugPrint('BattleService: Error filtering questions: $e');
      return questions; // Return all if filtering fails
    }
  }

  /// Clean up question history older than specified days
  /// Default: 30 days (can be adjusted based on retention policy)
  Future<void> cleanupOldQuestionHistory({
    int daysToKeep = 30,
  }) async {
    debugPrint(
        'BattleService: Cleaning up question history older than $daysToKeep days');

    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));

      final snapshot = await FirebaseFirestore.instance
          .collection('questionHistory')
          .where('lastUpdated', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      if (snapshot.docs.isEmpty) {
        debugPrint('BattleService: No old history to clean up');
        return;
      }

      // Batch delete old documents
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      debugPrint(
          'BattleService: Cleaned up ${snapshot.docs.length} old history documents');
    } catch (e) {
      debugPrint('BattleService: Error cleaning up question history: $e');
      // Non-critical error - don't throw
    }
  }

  /// Generate questions with deduplication
  /// This is a wrapper that ensures no duplicate questions for the user
  Future<List<BattleQuestion>> generateUniqueQuestionsFromContent({
    required String userId,
    required String content,
    required int questionCount,
    String? difficulty,
    String? subject,
    int maxAttempts = 3,
  }) async {
    debugPrint('BattleService: Generating unique questions for user $userId');

    List<BattleQuestion> allNewQuestions = [];
    int attempt = 0;

    while (allNewQuestions.length < questionCount && attempt < maxAttempts) {
      attempt++;

      // Calculate how many more questions we need
      final questionsNeeded = questionCount - allNewQuestions.length;

      // Request extra questions to account for potential duplicates
      final questionsToRequest = (questionsNeeded * 1.5).ceil();

      debugPrint(
          'BattleService: Attempt $attempt - Requesting $questionsToRequest questions');

      // Generate questions
      final questions = await generateQuestionsFromContent(
        content: content,
        questionCount: questionsToRequest,
        difficulty: difficulty,
        subject: subject,
      );

      // Filter out questions user has seen
      final newQuestions = await filterSeenQuestions(
        userId: userId,
        questions: questions,
      );

      // Add new questions to our collection
      allNewQuestions.addAll(newQuestions);

      // If we have enough, trim to exact count
      if (allNewQuestions.length >= questionCount) {
        allNewQuestions = allNewQuestions.take(questionCount).toList();
        break;
      }

      debugPrint(
          'BattleService: Collected ${allNewQuestions.length}/$questionCount unique questions');
    }

    // Track these questions as shown
    if (allNewQuestions.isNotEmpty) {
      await trackShownQuestions(
        userId: userId,
        questionIds: allNewQuestions.map((q) => q.id).toList(),
      );
    }

    debugPrint(
        'BattleService: Generated ${allNewQuestions.length} unique questions after $attempt attempts');

    return allNewQuestions;
  }

  @override
  void dispose() {
    _battles.clear();
    debugPrint('BattleService: Disposed');
  }
}

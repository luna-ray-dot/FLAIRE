import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/practice/practice_models.dart';
import '../../models/enhanced_battle.dart';
import '../study_materials_service.dart';
import '../enhanced_gamification_service.dart';
import '../../utils/logger.dart';

/// Comprehensive Battle Practice Mode Service
/// Handles all practice mode logic including AI opponent, adaptive difficulty,
/// performance tracking, and rewards
class BattlePracticeService {
  factory BattlePracticeService() => _instance;
  BattlePracticeService._internal();
  static final BattlePracticeService _instance =
      BattlePracticeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final StudyMaterialsService _materialsService = StudyMaterialsService();
  final EnhancedGamificationService _gamificationService =
      EnhancedGamificationService();
  final Random _random = Random();

  // Active session tracking
  final Map<String, StreamSubscription> _sessionListeners = {};

  // ============================================================================
  // SESSION CREATION
  // ============================================================================

  /// Create a new practice session based on mode type
  Future<BattlePracticeSession> createPracticeSession({
    required PracticeModeType mode,
    required BattleDifficulty difficulty,
    int? questionCount,
    List<String>? targetSubjects,
    List<String>? targetSkills,
    AIOpponentPersonality? aiOpponent,
    int? timeLimit,
    int? timePerQuestion,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get questions based on mode and settings
      final questions = await _getQuestionsForMode(
        mode: mode,
        difficulty: difficulty,
        questionCount: questionCount ?? mode.defaultQuestionCount,
        targetSubjects: targetSubjects,
        targetSkills: targetSkills,
        userId: user.uid,
      );

      if (questions.isEmpty) {
        throw Exception(
            'No questions available. Please add study materials first.');
      }

      // Create AI opponent state if AI Duel mode
      AIOpponentState? aiState;
      if (mode == PracticeModeType.aiDuel && aiOpponent != null) {
        aiState = AIOpponentState(
          personality: aiOpponent,
          score: 0,
          correctAnswers: 0,
          responseTimes: [],
        );
      }

      // Create the session
      final session = BattlePracticeSession(
        id: '',
        userId: user.uid,
        mode: mode,
        questions: questions,
        difficulty: difficulty,
        status: PracticeSessionStatus.active,
        startTime: DateTime.now(),
        answers: [],
        questionResults: [],
        aiOpponent: aiState,
        targetSubjects: targetSubjects,
        targetSkills: targetSkills,
        timeLimit: timeLimit ?? mode.defaultTimeLimit,
        timePerQuestion: timePerQuestion ?? _getTimePerQuestion(difficulty),
        currentQuestionIndex: 0,
        currentDifficulty: difficulty,
        performanceHistory: [],
      );

      // Save to Firestore
      final docRef = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .add(session.toMap());

      final savedSession = session.copyWith(id: docRef.id);

      // Update session with ID
      await docRef.update({'id': docRef.id});

      Logger.info(
          'Created practice session: ${docRef.id} (Mode: ${mode.displayName})');

      return savedSession;
    } catch (e) {
      Logger.error('Failed to create practice session: $e');
      rethrow;
    }
  }

  /// Get questions based on mode type
  Future<List<BattleQuestion>> _getQuestionsForMode({
    required PracticeModeType mode,
    required BattleDifficulty difficulty,
    required int questionCount,
    List<String>? targetSubjects,
    List<String>? targetSkills,
    required String userId,
  }) async {
    switch (mode) {
      case PracticeModeType.weaknessTrainer:
        return _getWeaknessQuestions(userId, questionCount, difficulty);

      case PracticeModeType.skillBuilder:
        if (targetSkills != null && targetSkills.isNotEmpty) {
          return _getSkillFocusedQuestions(
              targetSkills, questionCount, difficulty);
        }
        return _getGeneralQuestions(questionCount, difficulty, targetSubjects);

      case PracticeModeType.timeAttack:
      case PracticeModeType.endurance:
        // Get more questions for longer modes
        return _getGeneralQuestions(
            questionCount, BattleDifficulty.mixed, targetSubjects);

      case PracticeModeType.mockBattle:
        // Simulate real battle question distribution
        return _getMockBattleQuestions(
            questionCount, difficulty, targetSubjects);

      case PracticeModeType.aiDuel:
        return _getGeneralQuestions(questionCount, difficulty, targetSubjects);
    }
  }

  /// Get questions from user's weak areas
  Future<List<BattleQuestion>> _getWeaknessQuestions(
    String userId,
    int count,
    BattleDifficulty difficulty,
  ) async {
    try {
      // Get user's practice stats
      final stats = await getPracticeStats(userId);

      // Find weak subjects
      final weakSubjects = stats.weakestSubjects
          .where((e) => e.value.accuracy < 0.7)
          .map((e) => e.key)
          .toList();

      if (weakSubjects.isEmpty) {
        // No weak subjects, get general questions
        return _getGeneralQuestions(count, difficulty, null);
      }

      // Get questions focused on weak subjects
      return _getGeneralQuestions(count, difficulty, weakSubjects);
    } catch (e) {
      Logger.warning(
          'Failed to get weakness questions, falling back to general: $e');
      return _getGeneralQuestions(count, difficulty, null);
    }
  }

  /// Get questions focused on specific skills
  Future<List<BattleQuestion>> _getSkillFocusedQuestions(
    List<String> skills,
    int count,
    BattleDifficulty difficulty,
  ) async {
    try {
      // Get covered materials that match the skills
      final materials = await _materialsService.getCoveredMaterials();

      if (materials.isEmpty) {
        throw Exception('No study materials found');
      }

      // Filter materials by skill keywords - use topic and subject
      final matchingMaterials = materials.where((m) {
        final materialTopic = m.topic?.toLowerCase() ?? '';
        final materialSubject = m.subject.toLowerCase();
        return skills.any((skill) =>
            materialTopic.contains(skill.toLowerCase()) ||
            materialSubject.contains(skill.toLowerCase()));
      }).toList();

      final materialIds = matchingMaterials.isNotEmpty
          ? matchingMaterials.map((m) => m.id).toList()
          : materials.map((m) => m.id).take(5).toList();

      return _materialsService.getQuestionsFromPools(
        materialIds: materialIds,
        questionCount: count,
        difficulty: difficulty,
      );
    } catch (e) {
      Logger.error('Failed to get skill-focused questions: $e');
      return _getGeneralQuestions(count, difficulty, null);
    }
  }

  /// Get general questions from all available materials
  Future<List<BattleQuestion>> _getGeneralQuestions(
    int count,
    BattleDifficulty difficulty,
    List<String>? targetSubjects,
  ) async {
    try {
      final materials = await _materialsService.getCoveredMaterials();

      if (materials.isEmpty) {
        throw Exception(
            'No study materials found. Please add some documents to practice.');
      }

      // Filter by subject if specified
      var filteredMaterials = materials;
      if (targetSubjects != null && targetSubjects.isNotEmpty) {
        filteredMaterials = materials.where((m) {
          return targetSubjects.any((subject) =>
              m.subject.toLowerCase().contains(subject.toLowerCase()));
        }).toList();

        if (filteredMaterials.isEmpty) {
          filteredMaterials = materials;
        }
      }

      final materialIds = filteredMaterials.map((m) => m.id).toList();

      return _materialsService.getQuestionsFromPools(
        materialIds: materialIds,
        questionCount: count,
        difficulty: difficulty,
      );
    } catch (e) {
      Logger.error('Failed to get general questions: $e');
      rethrow;
    }
  }

  /// Get questions for mock battle simulation
  Future<List<BattleQuestion>> _getMockBattleQuestions(
    int count,
    BattleDifficulty difficulty,
    List<String>? targetSubjects,
  ) async {
    try {
      // Mix difficulties like a real battle
      final easyCount = (count * 0.3).round();
      final mediumCount = (count * 0.4).round();
      final hardCount = count - easyCount - mediumCount;

      final materials = await _materialsService.getCoveredMaterials();
      if (materials.isEmpty) {
        throw Exception('No study materials found');
      }

      final materialIds = materials.map((m) => m.id).take(5).toList();

      final easyQuestions = await _materialsService.getQuestionsFromPools(
        materialIds: materialIds,
        questionCount: easyCount,
        difficulty: BattleDifficulty.easy,
      );

      final mediumQuestions = await _materialsService.getQuestionsFromPools(
        materialIds: materialIds,
        questionCount: mediumCount,
        difficulty: BattleDifficulty.medium,
      );

      final hardQuestions = await _materialsService.getQuestionsFromPools(
        materialIds: materialIds,
        questionCount: hardCount,
        difficulty: BattleDifficulty.hard,
      );

      // Combine and shuffle
      final allQuestions = [
        ...easyQuestions,
        ...mediumQuestions,
        ...hardQuestions
      ];
      allQuestions.shuffle(_random);

      return allQuestions;
    } catch (e) {
      return _getGeneralQuestions(count, difficulty, targetSubjects);
    }
  }

  int _getTimePerQuestion(BattleDifficulty difficulty) {
    switch (difficulty) {
      case BattleDifficulty.easy:
        return 20;
      case BattleDifficulty.medium:
        return 30;
      case BattleDifficulty.hard:
        return 45;
      case BattleDifficulty.mixed:
        return 30;
    }
  }

  // ============================================================================
  // ANSWER SUBMISSION
  // ============================================================================

  /// Submit an answer for the current question
  Future<PracticeQuestionResult> submitAnswer({
    required String sessionId,
    required String answer,
    required int timeSpent,
    bool hintUsed = false,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final sessionRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId);

      final sessionDoc = await sessionRef.get();
      if (!sessionDoc.exists) throw Exception('Session not found');

      final session = BattlePracticeSession.fromMap(sessionDoc.data()!);

      if (session.status != PracticeSessionStatus.active) {
        throw Exception('Session is not active');
      }

      final currentQuestion = session.currentQuestion;
      if (currentQuestion == null) {
        throw Exception('No current question');
      }

      // Check if answer is correct
      final isCorrect = answer.toLowerCase().trim() ==
          currentQuestion.correctAnswer.toLowerCase().trim();

      // Calculate points
      final basePoints = currentQuestion.points;
      int pointsEarned = 0;
      int bonusPoints = 0;

      if (isCorrect) {
        pointsEarned = basePoints;

        // Streak bonus
        final newStreak = session.streak + 1;
        if (newStreak >= 3) {
          bonusPoints += (newStreak * 2).clamp(0, 20);
        }

        // Speed bonus
        final timeLimit = session.timePerQuestion ?? 30;
        if (timeSpent < timeLimit * 0.5) {
          bonusPoints += 5;
        }

        // No hint bonus
        if (!hintUsed) {
          bonusPoints += 2;
        }
      }

      // Simulate AI opponent answer if in AI Duel mode
      String? aiAnswer;
      bool? aiCorrect;
      double? aiResponseTime;
      AIOpponentState? updatedAiState;

      if (session.mode == PracticeModeType.aiDuel &&
          session.aiOpponent != null) {
        final aiResult = _simulateAIAnswer(
          session.aiOpponent!,
          currentQuestion,
          session.accuracy,
        );
        aiAnswer = aiResult.answer;
        aiCorrect = aiResult.isCorrect;
        aiResponseTime = aiResult.responseTime;
        updatedAiState = aiResult.updatedState;
      }

      // Create question result
      final result = PracticeQuestionResult(
        questionId: currentQuestion.id,
        userAnswer: answer,
        correctAnswer: currentQuestion.correctAnswer,
        isCorrect: isCorrect,
        timeSpent: timeSpent,
        difficulty: currentQuestion.difficulty,
        hintUsed: hintUsed,
        aiAnswer: aiAnswer,
        aiCorrect: aiCorrect,
        aiResponseTime: aiResponseTime,
        pointsEarned: pointsEarned,
        bonusPoints: bonusPoints,
      );

      // Update session
      final newStreak = isCorrect ? session.streak + 1 : 0;
      final newMaxStreak = max(session.maxStreak, newStreak);
      final newQuestionIndex = session.currentQuestionIndex + 1;
      final isComplete = newQuestionIndex >= session.questions.length;

      // Check for difficulty adjustment (adaptive mode)
      BattleDifficulty? newDifficulty;
      int adjustments = session.difficultyAdjustments;

      if (_shouldAdjustDifficulty(session, isCorrect)) {
        newDifficulty = _getAdjustedDifficulty(session, isCorrect);
        adjustments++;
      }

      // Create performance snapshot
      final updatedResults = [...session.questionResults, result];
      final snapshot = PerformanceSnapshot(
        timestamp: DateTime.now(),
        questionIndex: newQuestionIndex,
        accuracy: updatedResults.where((r) => r.isCorrect).length /
            updatedResults.length,
        avgResponseTime:
            updatedResults.fold<int>(0, (total, r) => total + r.timeSpent) /
                updatedResults.length,
        difficulty: session.currentDifficulty ?? session.difficulty,
        streak: newStreak,
      );

      // Update Firestore
      await sessionRef.update({
        'answers': FieldValue.arrayUnion([answer]),
        'questionResults': FieldValue.arrayUnion([result.toMap()]),
        'currentQuestionIndex': newQuestionIndex,
        'streak': newStreak,
        'maxStreak': newMaxStreak,
        'totalTimeSpent': session.totalTimeSpent + timeSpent,
        'hintsUsed': hintUsed ? session.hintsUsed + 1 : session.hintsUsed,
        if (newDifficulty != null) 'currentDifficulty': newDifficulty.name,
        'difficultyAdjustments': adjustments,
        'performanceHistory': FieldValue.arrayUnion([snapshot.toMap()]),
        if (updatedAiState != null) 'aiOpponent': updatedAiState.toMap(),
        if (isComplete) 'status': PracticeSessionStatus.completed.name,
        if (isComplete) 'endTime': FieldValue.serverTimestamp(),
      });

      // Update XP if complete
      if (isComplete) {
        await _awardSessionRewards(sessionId, user.uid, updatedResults);
      }

      return result;
    } catch (e) {
      Logger.error('Failed to submit answer: $e');
      rethrow;
    }
  }

  /// Skip the current question
  Future<PracticeQuestionResult> skipQuestion({
    required String sessionId,
    required int timeSpent,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final sessionRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId);

      final sessionDoc = await sessionRef.get();
      if (!sessionDoc.exists) throw Exception('Session not found');

      final session = BattlePracticeSession.fromMap(sessionDoc.data()!);
      final currentQuestion = session.currentQuestion;

      if (currentQuestion == null) {
        throw Exception('No current question');
      }

      final result = PracticeQuestionResult(
        questionId: currentQuestion.id,
        userAnswer: '',
        correctAnswer: currentQuestion.correctAnswer,
        isCorrect: false,
        timeSpent: timeSpent,
        difficulty: currentQuestion.difficulty,
        skipped: true,
      );

      final newQuestionIndex = session.currentQuestionIndex + 1;
      final isComplete = newQuestionIndex >= session.questions.length;

      await sessionRef.update({
        'answers': FieldValue.arrayUnion(['__SKIPPED__']),
        'questionResults': FieldValue.arrayUnion([result.toMap()]),
        'currentQuestionIndex': newQuestionIndex,
        'streak': 0, // Reset streak on skip
        'skipsUsed': session.skipsUsed + 1,
        'totalTimeSpent': session.totalTimeSpent + timeSpent,
        if (isComplete) 'status': PracticeSessionStatus.completed.name,
        if (isComplete) 'endTime': FieldValue.serverTimestamp(),
      });

      return result;
    } catch (e) {
      Logger.error('Failed to skip question: $e');
      rethrow;
    }
  }

  // ============================================================================
  // AI OPPONENT SIMULATION
  // ============================================================================

  /// Simulate AI opponent answering a question
  _AIAnswerResult _simulateAIAnswer(
    AIOpponentState aiState,
    BattleQuestion question,
    double playerAccuracy,
  ) {
    final personality = aiState.personality;

    // Determine AI accuracy based on personality
    double targetAccuracy;
    if (personality == AIOpponentPersonality.adaptive) {
      // Match player accuracy with slight variation
      targetAccuracy = (playerAccuracy + 0.1).clamp(0.4, 0.95);
    } else {
      final (minAcc, maxAcc) = personality.accuracyRange;
      targetAccuracy = minAcc + _random.nextDouble() * (maxAcc - minAcc);
    }

    // Adjust for question difficulty
    switch (question.difficulty) {
      case BattleDifficulty.easy:
        targetAccuracy += 0.1;
        break;
      case BattleDifficulty.hard:
        targetAccuracy -= 0.1;
        break;
      default:
        break;
    }
    targetAccuracy = targetAccuracy.clamp(0.0, 1.0);

    // Determine if AI gets it right
    final isCorrect = _random.nextDouble() < targetAccuracy;

    // Generate response time
    final (minTime, maxTime) = personality.responseTimeRange;
    final responseTime = minTime + _random.nextDouble() * (maxTime - minTime);

    // Generate answer
    String answer;
    if (isCorrect) {
      answer = question.correctAnswer;
    } else {
      // Pick a random wrong answer
      final wrongOptions =
          question.options.where((o) => o != question.correctAnswer).toList();
      answer = wrongOptions.isNotEmpty
          ? wrongOptions[_random.nextInt(wrongOptions.length)]
          : question.options.first;
    }

    // Update AI state
    final newScore =
        isCorrect ? aiState.score + question.points : aiState.score;
    final newCorrect =
        isCorrect ? aiState.correctAnswers + 1 : aiState.correctAnswers;
    final newStreak = isCorrect ? aiState.currentStreak + 1 : 0;

    // Generate AI message based on personality
    String? message = _generateAIMessage(personality, isCorrect, newStreak);

    final updatedState = aiState.copyWith(
      score: newScore,
      correctAnswers: newCorrect,
      responseTimes: [...aiState.responseTimes, responseTime],
      currentStreak: newStreak,
      maxStreak: max(aiState.maxStreak, newStreak),
      lastMessage: message,
    );

    return _AIAnswerResult(
      answer: answer,
      isCorrect: isCorrect,
      responseTime: responseTime,
      updatedState: updatedState,
    );
  }

  String? _generateAIMessage(
    AIOpponentPersonality personality,
    bool isCorrect,
    int streak,
  ) {
    final messages = <String>[];

    switch (personality) {
      case AIOpponentPersonality.mentor:
        if (isCorrect) {
          messages.addAll([
            'Keep up the great work!',
            'You\'re learning fast!',
            'Excellent progress!',
          ]);
        } else {
          messages.addAll([
            'Don\'t worry, mistakes help us learn!',
            'Take your time on the next one.',
            'You\'ve got this!',
          ]);
        }
        break;

      case AIOpponentPersonality.rival:
        if (isCorrect && streak >= 3) {
          messages.addAll([
            'Not bad, but I\'m just warming up!',
            'Good answer! Let\'s see if you can keep up.',
            'You\'re making me work for this!',
          ]);
        } else if (!isCorrect) {
          messages.addAll([
            'I\'ll take that point!',
            'Better luck next time!',
            'Keep trying!',
          ]);
        }
        break;

      case AIOpponentPersonality.champion:
        if (streak >= 5) {
          messages.addAll([
            'Impressive streak.',
            'You\'re a worthy opponent.',
          ]);
        }
        break;

      case AIOpponentPersonality.adaptive:
        if (streak >= 3) {
          messages.addAll([
            'Nice streak!',
            'You\'re on fire!',
          ]);
        }
        break;
    }

    if (messages.isEmpty) return null;
    return messages[_random.nextInt(messages.length)];
  }

  // ============================================================================
  // ADAPTIVE DIFFICULTY
  // ============================================================================

  bool _shouldAdjustDifficulty(
      BattlePracticeSession session, bool lastCorrect) {
    // Only adjust every 5 questions
    if ((session.currentQuestionIndex + 1) % 5 != 0) return false;

    // Check recent performance
    final recentResults = session.questionResults.length >= 5
        ? session.questionResults.sublist(session.questionResults.length - 5)
        : session.questionResults;

    if (recentResults.isEmpty) return false;

    final recentAccuracy =
        recentResults.where((r) => r.isCorrect).length / recentResults.length;

    // Adjust if doing very well or struggling
    return recentAccuracy >= 0.9 || recentAccuracy <= 0.4;
  }

  BattleDifficulty _getAdjustedDifficulty(
    BattlePracticeSession session,
    bool lastCorrect,
  ) {
    final currentDiff = session.currentDifficulty ?? session.difficulty;

    final recentResults = session.questionResults.length >= 5
        ? session.questionResults.sublist(session.questionResults.length - 5)
        : session.questionResults;

    final recentAccuracy = recentResults.isNotEmpty
        ? recentResults.where((r) => r.isCorrect).length / recentResults.length
        : 0.5;

    if (recentAccuracy >= 0.9) {
      // Doing very well, increase difficulty
      switch (currentDiff) {
        case BattleDifficulty.easy:
          return BattleDifficulty.medium;
        case BattleDifficulty.medium:
          return BattleDifficulty.hard;
        case BattleDifficulty.hard:
        case BattleDifficulty.mixed:
          return BattleDifficulty.hard;
      }
    } else if (recentAccuracy <= 0.4) {
      // Struggling, decrease difficulty
      switch (currentDiff) {
        case BattleDifficulty.hard:
          return BattleDifficulty.medium;
        case BattleDifficulty.medium:
          return BattleDifficulty.easy;
        case BattleDifficulty.easy:
        case BattleDifficulty.mixed:
          return BattleDifficulty.easy;
      }
    }

    return currentDiff;
  }

  // ============================================================================
  // SESSION MANAGEMENT
  // ============================================================================

  /// Pause a practice session
  Future<void> pauseSession(String sessionId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId)
        .update({'status': PracticeSessionStatus.paused.name});
  }

  /// Resume a paused session
  Future<void> resumeSession(String sessionId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId)
        .update({'status': PracticeSessionStatus.active.name});
  }

  /// Abandon a session
  Future<void> abandonSession(String sessionId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId)
        .update({
      'status': PracticeSessionStatus.abandoned.name,
      'endTime': FieldValue.serverTimestamp(),
    });
  }

  /// Complete a session
  Future<BattlePracticeSession> completeSession(String sessionId) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final sessionRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId);

    await sessionRef.update({
      'status': PracticeSessionStatus.completed.name,
      'endTime': FieldValue.serverTimestamp(),
    });

    final updatedDoc = await sessionRef.get();
    final session = BattlePracticeSession.fromMap(updatedDoc.data()!);

    // Award rewards
    await _awardSessionRewards(sessionId, user.uid, session.questionResults);

    return session;
  }

  /// Get a specific session
  Future<BattlePracticeSession?> getSession(String sessionId) async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId)
        .get();

    if (!doc.exists) return null;
    return BattlePracticeSession.fromMap(doc.data()!);
  }

  /// Watch a session for real-time updates
  Stream<BattlePracticeSession?> watchSession(String sessionId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId)
        .snapshots()
        .map((doc) =>
            doc.exists ? BattlePracticeSession.fromMap(doc.data()!) : null);
  }

  /// Get recent practice sessions
  Future<List<BattlePracticeSession>> getRecentSessions(
      {int limit = 10}) async {
    final user = _auth.currentUser;
    if (user == null) return [];

    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .orderBy('startTime', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => BattlePracticeSession.fromMap(doc.data()))
        .toList();
  }

  // ============================================================================
  // STATISTICS
  // ============================================================================

  /// Get user's practice statistics
  Future<PracticeStats> getPracticeStats([String? userId]) async {
    final uid = userId ?? _auth.currentUser?.uid;
    if (uid == null) return PracticeStats.empty('');

    try {
      // Check if we have cached stats
      final statsDoc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('stats')
          .doc('practice')
          .get();

      if (statsDoc.exists) {
        return PracticeStats.fromMap(statsDoc.data()!);
      }

      // Calculate from sessions
      return _calculatePracticeStats(uid);
    } catch (e) {
      Logger.error('Failed to get practice stats: $e');
      return PracticeStats.empty(uid);
    }
  }

  /// Calculate practice stats from sessions
  Future<PracticeStats> _calculatePracticeStats(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('practice_sessions')
        .orderBy('startTime', descending: true)
        .limit(100)
        .get();

    final sessions = snapshot.docs
        .map((doc) => BattlePracticeSession.fromMap(doc.data()))
        .toList();

    if (sessions.isEmpty) {
      return PracticeStats.empty(userId);
    }

    int totalSessions = sessions.length;
    int completedSessions = sessions.where((s) => s.isComplete).length;
    int totalQuestions = 0;
    int correctAnswers = 0;
    int totalTimeSpent = 0;
    int longestStreak = 0;
    int totalXp = 0;
    int totalCoins = 0;

    final modeStats = <PracticeModeType, _ModeStatsBuilder>{};
    final subjectStats = <String, _SubjectStatsBuilder>{};

    for (final session in sessions) {
      totalQuestions += session.questionResults.length;
      correctAnswers += session.correctAnswers;
      totalTimeSpent += session.totalTimeSpent;
      longestStreak = max(longestStreak, session.maxStreak);
      totalXp += session.xpEarned;
      totalCoins += session.coinsEarned;

      // Mode stats
      modeStats.putIfAbsent(session.mode, () => _ModeStatsBuilder());
      modeStats[session.mode]!.addSession(session);

      // Subject stats
      for (final result in session.questionResults) {
        final question = session.questions.firstWhere(
          (q) => q.id == result.questionId,
          orElse: () => session.questions.first,
        );
        final subject = question.subject;
        subjectStats.putIfAbsent(subject, () => _SubjectStatsBuilder());
        subjectStats[subject]!.addResult(result, session.startTime);
      }
    }

    // Calculate daily streak
    int currentDailyStreak = 0;
    DateTime? lastDate;
    for (final session in sessions) {
      if (!session.isComplete) continue;

      final sessionDate = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );

      if (lastDate == null) {
        lastDate = sessionDate;
        currentDailyStreak = 1;
      } else {
        final diff = lastDate.difference(sessionDate).inDays;
        if (diff == 1) {
          currentDailyStreak++;
          lastDate = sessionDate;
        } else if (diff > 1) {
          break;
        }
      }
    }

    // Calculate weekly progress
    final weeklyProgress = <DailyProgress>[];
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final daySessions = sessions.where(
          (s) => s.startTime.isAfter(dayStart) && s.startTime.isBefore(dayEnd));

      int dayQuestions = 0;
      int dayCorrect = 0;
      int dayTime = 0;
      int dayCompleted = 0;

      for (final s in daySessions) {
        dayQuestions += s.questionResults.length;
        dayCorrect += s.correctAnswers;
        dayTime += s.totalTimeSpent;
        if (s.isComplete) dayCompleted++;
      }

      weeklyProgress.add(DailyProgress(
        date: dayStart,
        questionsAnswered: dayQuestions,
        correctAnswers: dayCorrect,
        timeSpent: dayTime,
        sessionsCompleted: dayCompleted,
      ));
    }

    final stats = PracticeStats(
      userId: userId,
      totalSessions: totalSessions,
      completedSessions: completedSessions,
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      totalTimeSpent: totalTimeSpent,
      averageAccuracy:
          totalQuestions > 0 ? correctAnswers / totalQuestions : 0.0,
      averageSessionDuration: completedSessions > 0
          ? (totalTimeSpent / completedSessions) / 60
          : 0.0,
      longestStreak: longestStreak,
      currentDailyStreak: currentDailyStreak,
      totalXpEarned: totalXp,
      totalCoinsEarned: totalCoins,
      achievementsCount: 0, // Would need to track separately
      modeStats: modeStats.map((k, v) => MapEntry(k, v.build())),
      subjectStats: subjectStats.map((k, v) => MapEntry(k, v.build())),
      weeklyProgress: weeklyProgress,
      lastSessionDate: sessions.first.startTime,
    );

    // Cache the stats
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('stats')
        .doc('practice')
        .set(stats.toMap());

    return stats;
  }

  // ============================================================================
  // REWARDS
  // ============================================================================

  Future<void> _awardSessionRewards(
    String sessionId,
    String userId,
    List<PracticeQuestionResult> results,
  ) async {
    try {
      // Calculate XP
      int xpEarned = 0;
      for (final result in results) {
        xpEarned += result.totalPoints;
      }

      // Bonus XP for completing a session
      xpEarned += 25;

      // Accuracy bonus
      final accuracy = results.isNotEmpty
          ? results.where((r) => r.isCorrect).length / results.length
          : 0.0;

      if (accuracy >= 0.9) {
        xpEarned += 50; // Perfect bonus
      } else if (accuracy >= 0.8) {
        xpEarned += 25; // Good bonus
      }

      // Award XP
      await _gamificationService.awardXP(
        userId: userId,
        xp: xpEarned,
        source: 'practice',
        activity: 'Practice session completed',
      );

      // Update session with rewards
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('practice_sessions')
          .doc(sessionId)
          .update({
        'xpEarned': xpEarned,
        'coinsEarned': (xpEarned * 0.1).round(),
      });

      Logger.info('Awarded $xpEarned XP for practice session $sessionId');
    } catch (e) {
      Logger.error('Failed to award session rewards: $e');
    }
  }

  /// Cleanup
  void dispose() {
    for (final sub in _sessionListeners.values) {
      sub.cancel();
    }
    _sessionListeners.clear();
  }
}

/// Helper class for AI answer simulation
class _AIAnswerResult {
  final String answer;
  final bool isCorrect;
  final double responseTime;
  final AIOpponentState updatedState;

  _AIAnswerResult({
    required this.answer,
    required this.isCorrect,
    required this.responseTime,
    required this.updatedState,
  });
}

/// Builder for mode stats
class _ModeStatsBuilder {
  int sessionsPlayed = 0;
  int questionsAnswered = 0;
  int correctAnswers = 0;
  int totalTimeSpent = 0;
  int bestScore = 0;
  double totalScore = 0;

  void addSession(BattlePracticeSession session) {
    sessionsPlayed++;
    questionsAnswered += session.questionResults.length;
    correctAnswers += session.correctAnswers;
    totalTimeSpent += session.totalTimeSpent;

    final score = session.questionResults.fold<int>(
      0,
      (total, r) => total + r.totalPoints,
    );
    if (score > bestScore) bestScore = score;
    totalScore += score;
  }

  PracticeModeStats build() {
    return PracticeModeStats(
      sessionsPlayed: sessionsPlayed,
      questionsAnswered: questionsAnswered,
      correctAnswers: correctAnswers,
      totalTimeSpent: totalTimeSpent,
      bestScore: bestScore,
      averageScore: sessionsPlayed > 0 ? totalScore / sessionsPlayed : 0,
    );
  }
}

/// Builder for subject stats
class _SubjectStatsBuilder {
  int questionsAnswered = 0;
  int correctAnswers = 0;
  int totalTime = 0;
  DateTime? lastPracticed;

  void addResult(PracticeQuestionResult result, DateTime sessionTime) {
    questionsAnswered++;
    if (result.isCorrect) correctAnswers++;
    totalTime += result.timeSpent;
    if (lastPracticed == null || sessionTime.isAfter(lastPracticed!)) {
      lastPracticed = sessionTime;
    }
  }

  SubjectStats build() {
    return SubjectStats(
      questionsAnswered: questionsAnswered,
      correctAnswers: correctAnswers,
      averageTimePerQuestion:
          questionsAnswered > 0 ? totalTime / questionsAnswered : 0,
      lastPracticed: lastPracticed,
    );
  }
}

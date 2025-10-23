import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart' as eb;
import '../services/ai_service.dart';
import '../utils/logger.dart';
import '../services/quest_integration_service.dart';
import '../services/xp_integration_service.dart';

class EnhancedBattleService {
  factory EnhancedBattleService() => _instance;
  EnhancedBattleService._internal();
  static final EnhancedBattleService _instance =
      EnhancedBattleService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AIService _aiService = AIService();
  final QuestIntegrationService _questIntegration = QuestIntegrationService();
  final XPIntegrationService _xpIntegration = XPIntegrationService();

  // Real-time listeners
  final Map<String, StreamSubscription> _battleListeners = {};
  final Map<String, StreamSubscription> _chatListeners = {};

  // Battle creation methods
  Future<String?> createQuickBattle({
    required String name,
    required String documentText,
    required String subject,
    required int questionCount,
    required eb.BattleDifficulty difficulty,
    required int timePerQuestion,
    required int maxPlayers,
    required eb.BattleAccess access,
    required bool enableGrading,
    required List<eb.BattleModifier> modifiers,
    String? battleCode,
    eb.BattleMode mode = eb.BattleMode.turnBased, // Default to spec-compliant
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      // Generate questions from document
      final questions = await _generateQuestionsFromText(
        documentText: documentText,
        questionCount: questionCount,
        difficulty: difficulty,
        subject: subject,
      );

      if (questions.isEmpty) return 'Failed to generate questions';

      // Generate battle code if private
      final code = access == eb.BattleAccess.private
          ? _generateBattleCode()
          : battleCode;

      // Create battle document
      final battle = eb.EnhancedBattle(
        id: '',
        name: name,
        type: eb.BattleType.quick,
        creatorId: user.uid,
        subject: subject,
        questionCount: questionCount,
        difficulty: difficulty,
        timePerQuestion: timePerQuestion,
        maxPlayers: maxPlayers,
        access: access,
        battleCode: code,
        status: eb.BattleStatus.waiting,
        questions: questions,
        participants: [],
        settings: eb.BattleSettings(
          enableGrading: enableGrading,
          modifiers: modifiers,
          allowLateJoins: false,
          enableHandicap: false,
        ),
        createdAt: DateTime.now(),
        startedAt: null,
        completedAt: null,
        mode: mode,
        turnOrder: [], // Will be populated when battle starts
        currentTurnIndex: 0,
        turnStartedAt: null,
        turnTimeoutSeconds: timePerQuestion,
      );

      final docRef = await _firestore.collection('battles').add(battle.toMap());

      // Update battle with ID
      await docRef.update({'id': docRef.id});

      // Store battle code if private
      if (code != null) {
        await _storeBattleCode(code, docRef.id);
      }

      return null; // Success
    } catch (e) {
      return 'Failed to create battle: $e';
    }
  }

  Future<String?> createLibraryBattle({
    required String name,
    required List<String> materialIds,
    required int questionCount,
    required eb.BattleDifficulty difficulty,
    required int timePerQuestion,
    required int maxPlayers,
    required eb.BattleAccess access,
    required bool enableGrading,
    required List<eb.BattleModifier> modifiers,
    String? battleCode,
    eb.BattleMode mode = eb.BattleMode.turnBased, // Default to spec-compliant
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      // Get questions from material pools
      final questions = await _selectQuestionsFromPools(
        materialIds: materialIds,
        questionCount: questionCount,
        difficulty: difficulty,
        userId: user.uid,
      );

      if (questions.isEmpty) {
        return 'No questions available from selected materials';
      }

      // Generate battle code if private
      final code = access == eb.BattleAccess.private
          ? _generateBattleCode()
          : battleCode;

      // Get subject from materials
      final subject = await _getSubjectFromMaterials(materialIds);

      // Create battle document
      final battle = eb.EnhancedBattle(
        id: '',
        name: name,
        type: eb.BattleType.library,
        creatorId: user.uid,
        subject: subject,
        questionCount: questionCount,
        difficulty: difficulty,
        timePerQuestion: timePerQuestion,
        maxPlayers: maxPlayers,
        access: access,
        battleCode: code,
        status: eb.BattleStatus.waiting,
        questions: questions,
        participants: [],
        settings: eb.BattleSettings(
          enableGrading: enableGrading,
          modifiers: modifiers,
          allowLateJoins: false,
          enableHandicap: false,
        ),
        createdAt: DateTime.now(),
        startedAt: null,
        completedAt: null,
        mode: mode,
        turnOrder: [], // Will be populated when battle starts
        currentTurnIndex: 0,
        turnStartedAt: null,
        turnTimeoutSeconds: timePerQuestion,
      );

      final docRef = await _firestore.collection('battles').add(battle.toMap());

      // Update battle with ID
      await docRef.update({'id': docRef.id});

      // Store battle code if private
      if (code != null) {
        await _storeBattleCode(code, docRef.id);
      }

      return null; // Success
    } catch (e) {
      return 'Failed to create battle: $e';
    }
  }

  // Battle joining methods
  Future<String?> joinBattle(String battleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Check if battle is joinable
      if (battle.status != eb.BattleStatus.waiting) {
        return 'Battle is not accepting new players';
      }

      if (battle.participants.length >= battle.maxPlayers) {
        return 'Battle is full';
      }

      // Check if user already joined
      if (battle.participants.any((p) => p.userId == user.uid)) {
        return 'You have already joined this battle';
      }

      // Add participant
      final participant = eb.BattleParticipant(
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        avatarUrl: user.photoURL,
        level: await _getUserLevel(user.uid),
        score: 0,
        answers: [],
        xpEarned: 0,
        grade: null,
        joinedAt: DateTime.now(),
        isReady: false,
      );

      await _firestore.collection('battles').doc(battleId).update({
        'participants': FieldValue.arrayUnion([participant.toMap()])
      });

      return null; // Success
    } catch (e) {
      return 'Failed to join battle: $e';
    }
  }

  Future<String?> joinBattleWithCode(String code) async {
    try {
      // Find battle by code
      final codeDoc = await _firestore
          .collection('battle_codes')
          .where('code', isEqualTo: code.toUpperCase())
          .where('expiresAt', isGreaterThan: DateTime.now())
          .limit(1)
          .get();

      if (codeDoc.docs.isEmpty) {
        return 'Invalid or expired battle code';
      }

      final battleId = codeDoc.docs.first.data()['battleId'] as String;

      // Update code usage
      await _firestore
          .collection('battle_codes')
          .doc(codeDoc.docs.first.id)
          .update({
        'usageCount': FieldValue.increment(1),
        'lastUsedAt': DateTime.now(),
      });

      return joinBattle(battleId);
    } catch (e) {
      return 'Failed to join battle with code: $e';
    }
  }

  // Battle management methods
  Future<String?> startBattle(String battleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Check if user is creator
      if (battle.creatorId != user.uid) {
        return 'Only the battle creator can start the battle';
      }

      // Check if battle can be started
      if (battle.status != eb.BattleStatus.waiting) {
        return 'Battle cannot be started';
      }

      if (battle.participants.length < 2) {
        return 'Need at least 2 players to start';
      }

      // Initialize turn order for turn-based mode
      final Map<String, dynamic> updateData = {
        'status': eb.BattleStatus.active.name,
        'startedAt': DateTime.now(),
        'currentQuestionIndex': 0,
      };

      // If turn-based mode, initialize turn order
      if (battle.mode == eb.BattleMode.turnBased) {
        final turnOrder = battle.participants.map((p) => p.userId).toList();
        // Optionally shuffle for fairness
        turnOrder.shuffle();

        updateData['turnOrder'] = turnOrder;
        updateData['currentTurnIndex'] = 0;
        updateData['turnStartedAt'] = DateTime.now();
      }

      // Start battle
      await _firestore.collection('battles').doc(battleId).update(updateData);

      return null; // Success
    } catch (e) {
      return 'Failed to start battle: $e';
    }
  }

  Future<String?> submitAnswer({
    required String battleId,
    required int questionIndex,
    required String answer,
    required int timeSpent,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Check if battle is active
      if (battle.status != eb.BattleStatus.active) {
        return 'Battle is not active';
      }

      // Check if question is current
      if (questionIndex != battle.currentQuestionIndex) {
        return 'Question is not current';
      }

      // Find participant
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == user.uid);
      if (participantIndex == -1) {
        return 'User not in battle';
      }

      // Check if already answered
      if (battle.participants[participantIndex].answers.length >
          questionIndex) {
        return 'Already answered this question';
      }

      // MODE-SPECIFIC LOGIC: Turn-based requires it to be player's turn
      if (battle.mode == eb.BattleMode.turnBased) {
        // Check if it's this player's turn
        if (battle.turnOrder.isEmpty) {
          return 'Turn order not initialized';
        }

        final currentTurnPlayerId = battle.turnOrder[battle.currentTurnIndex];
        if (user.uid != currentTurnPlayerId) {
          final currentPlayer = battle.participants.firstWhere(
            (p) => p.userId == currentTurnPlayerId,
            orElse: () => battle.participants.first,
          );
          return 'Not your turn! Waiting for ${currentPlayer.username}';
        }

        // Check if turn has expired
        if (battle.turnStartedAt != null) {
          final turnDuration = DateTime.now().difference(battle.turnStartedAt!);
          if (turnDuration.inSeconds > battle.turnTimeoutSeconds) {
            // Turn expired, auto-skip
            await _advanceToNextTurn(battleId, battle, timeoutSkip: true);
            return 'Your turn expired! Moving to next player';
          }
        }
      }

      // Get question
      if (questionIndex >= battle.questions.length) {
        return 'Invalid question index';
      }

      final question = battle.questions[questionIndex];
      final isCorrect = answer == question.correctAnswer;
      final points = isCorrect ? 10 : 0;

      // Update participant
      final updatedParticipants =
          List<eb.BattleParticipant>.from(battle.participants);
      updatedParticipants[participantIndex] =
          updatedParticipants[participantIndex].copyWith(
        score: updatedParticipants[participantIndex].score + points,
        answers: [...updatedParticipants[participantIndex].answers, answer],
      );

      await _firestore.collection('battles').doc(battleId).update({
        'participants': updatedParticipants.map((p) => p.toMap()).toList(),
      });

      // MODE-SPECIFIC LOGIC: Advance turn in turn-based mode
      if (battle.mode == eb.BattleMode.turnBased) {
        await _advanceToNextTurn(
            battleId, battle.copyWith(participants: updatedParticipants));
      }

      return null; // Success
    } catch (e) {
      return 'Failed to submit answer: $e';
    }
  }

  /// Advance to the next player's turn (Turn-Based mode only)
  Future<void> _advanceToNextTurn(
    String battleId,
    eb.EnhancedBattle battle, {
    bool timeoutSkip = false,
  }) async {
    // Calculate next turn index
    final nextTurnIndex =
        (battle.currentTurnIndex + 1) % battle.turnOrder.length;

    // Check if all players have answered the current question
    final allAnsweredCurrentQuestion = battle.participants.every(
      (p) => p.answers.length > battle.currentQuestionIndex,
    );

    if (allAnsweredCurrentQuestion) {
      // All players completed this question, move to next question
      final nextQuestionIndex = battle.currentQuestionIndex + 1;

      if (nextQuestionIndex >= battle.questions.length) {
        // Battle complete!
        await completeBattle(battleId);
        return;
      }

      // Move to next question, reset to first player
      await _firestore.collection('battles').doc(battleId).update({
        'currentQuestionIndex': nextQuestionIndex,
        'currentTurnIndex': 0,
        'turnStartedAt': DateTime.now(),
      });
    } else {
      // Continue with next player on same question
      await _firestore.collection('battles').doc(battleId).update({
        'currentTurnIndex': nextTurnIndex,
        'turnStartedAt': DateTime.now(),
      });
    }
  }

  Future<String?> completeBattle(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Check if battle is active
      if (battle.status != eb.BattleStatus.active) {
        return 'Battle is not active';
      }

      // Calculate final results
      final results = await _calculateBattleResults(battle);

      // Update battle status
      await _firestore.collection('battles').doc(battleId).update({
        'status': eb.BattleStatus.completed,
        'completedAt': DateTime.now(),
        'results': results.toMap(),
      });

      // Award XP to participants
      await _awardXP(battleId, results);

      return null; // Success
    } catch (e) {
      return 'Failed to complete battle: $e';
    }
  }

  // Real-time listeners
  Stream<eb.EnhancedBattle> watchBattle(String battleId) {
    return _firestore
        .collection('battles')
        .doc(battleId)
        .snapshots()
        .map((doc) => eb.EnhancedBattle.fromMap(doc.data()!));
  }

  Stream<List<eb.BattleMessage>> watchBattleChat(String battleId) {
    return _firestore
        .collection('battles')
        .doc(battleId)
        .collection('chat')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => eb.BattleMessage.fromMap(doc.data()))
            .toList());
  }

  Future<String?> sendChatMessage({
    required String battleId,
    required String message,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final chatMessage = eb.BattleMessage(
        id: '',
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        message: message,
        timestamp: DateTime.now(),
        type: eb.MessageType.text,
      );

      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('chat')
          .add(chatMessage.toMap());

      return null; // Success
    } catch (e) {
      return 'Failed to send message: $e';
    }
  }

  // Battle discovery methods
  Future<List<eb.EnhancedBattle>> getPublicBattles({
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection('battles')
          .where('access', isEqualTo: eb.BattleAccess.public.name)
          .where('status', isEqualTo: eb.BattleStatus.waiting.name)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) =>
              eb.EnhancedBattle.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<eb.EnhancedBattle>> getUserBattles(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .where('participants', arrayContains: {'userId': userId})
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) => eb.EnhancedBattle.fromMap(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // Helper methods
  Future<List<eb.BattleQuestion>> _generateQuestionsFromText({
    required String documentText,
    required int questionCount,
    required eb.BattleDifficulty difficulty,
    required String subject,
  }) async {
    try {
      final questions = await _aiService.generateQuestions(
        text: documentText,
        count: questionCount,
        difficulty: difficulty.name,
        subject: subject,
      );

      return questions
          .map((q) => eb.BattleQuestion(
                id: q['id'] ?? '',
                question: q['question'] ?? '',
                options: List<String>.from(q['options'] ?? []),
                correctAnswer: q['correctAnswer'] ?? '',
                explanation: q['explanation'] ?? '',
                difficulty: eb.BattleDifficulty.values.firstWhere(
                  (d) => d.name == q['difficulty'],
                  orElse: () => difficulty,
                ),
                subject: subject,
                timeLimit: 30,
                points: 10,
                hint: q['hint'],
              ))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<eb.BattleQuestion>> _selectQuestionsFromPools({
    required List<String> materialIds,
    required int questionCount,
    required eb.BattleDifficulty difficulty,
    required String userId,
  }) async {
    try {
      final questions = <eb.BattleQuestion>[];

      for (final materialId in materialIds) {
        // Get unused questions from material pool
        final poolSnapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('study_materials')
            .doc(materialId)
            .collection('question_pool')
            .where('timesUsed', isEqualTo: 0)
            .limit(questionCount ~/ materialIds.length + 1)
            .get();

        final poolQuestions = poolSnapshot.docs
            .map((doc) => eb.BattleQuestion.fromMap(doc.data()))
            .toList();

        questions.addAll(poolQuestions);
      }

      // Shuffle and select required count
      questions.shuffle();
      return questions.take(questionCount).toList();
    } catch (e) {
      return [];
    }
  }

  String _generateBattleCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
          6, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  Future<void> _storeBattleCode(String code, String battleId) async {
    await _firestore.collection('battle_codes').add({
      'code': code,
      'battleId': battleId,
      'createdAt': DateTime.now(),
      'expiresAt': DateTime.now().add(const Duration(days: 7)),
      'usageCount': 0,
      'lastUsedAt': null,
    });
  }

  Future<String> _getSubjectFromMaterials(List<String> materialIds) async {
    try {
      if (materialIds.isEmpty) {
        return 'Mixed';
      }

      // Query the first material to get its subject
      final materialDoc = await _firestore
          .collection('flashcards')
          .doc(materialIds.first)
          .get();

      if (materialDoc.exists) {
        final data = materialDoc.data();
        final subjectId = data?['subjectId'] as String?;

        if (subjectId != null) {
          // Get subject name
          final subjectDoc =
              await _firestore.collection('subjects').doc(subjectId).get();

          if (subjectDoc.exists) {
            return subjectDoc.data()?['title'] ?? 'Mixed';
          }
        }
      }

      return 'Mixed';
    } catch (e) {
      Logger.error('Error getting subject from materials: $e');
      return 'Mixed';
    }
  }

  Future<int> _getUserLevel(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data()!;
        final totalXP = data['totalXP'] ?? 0;
        return _calculateLevel(totalXP);
      }
      return 1;
    } catch (e) {
      return 1;
    }
  }

  int _calculateLevel(int totalXP) {
    // Level formula: level = sqrt(totalXP / 50)
    return (sqrt(totalXP / 50) + 1).floor();
  }

  Future<eb.BattleResult> _calculateBattleResults(
      eb.EnhancedBattle battle) async {
    // Calculate grades, rankings, and XP for all participants
    final participants = battle.participants;

    // Sort by score
    participants.sort((a, b) => b.score.compareTo(a.score));

    final results = <eb.ParticipantResult>[];

    for (int i = 0; i < participants.length; i++) {
      final participant = participants[i];
      final percentage =
          (participant.score / (battle.questionCount * 10)) * 100;
      final grade = _calculateGrade(percentage);
      final xpEarned = _calculateXP(participant, i + 1, battle);

      results.add(eb.ParticipantResult(
        userId: participant.userId,
        username: participant.username,
        rank: i + 1,
        score: participant.score,
        percentage: percentage,
        grade: grade,
        xpEarned: xpEarned,
        correctAnswers: participant.answers.where((a) => a.isNotEmpty).length,
        totalQuestions: battle.questionCount,
      ));
    }

    return eb.BattleResult(
      battleId: battle.id,
      participants: results,
      averageScore:
          results.map((r) => r.score).reduce((a, b) => a + b) / results.length,
      averageGrade:
          _calculateAverageGrade(results.map((r) => r.grade).toList()),
      completedAt: DateTime.now(),
    );
  }

  String _calculateGrade(double percentage) {
    if (percentage >= 97) return 'A+';
    if (percentage >= 93) return 'A';
    if (percentage >= 90) return 'A-';
    if (percentage >= 87) return 'B+';
    if (percentage >= 83) return 'B';
    if (percentage >= 80) return 'B-';
    if (percentage >= 77) return 'C+';
    if (percentage >= 73) return 'C';
    if (percentage >= 70) return 'C-';
    if (percentage >= 67) return 'D+';
    if (percentage >= 63) return 'D';
    if (percentage >= 60) return 'D-';
    return 'F';
  }

  String _calculateAverageGrade(List<String> grades) {
    // Convert grades to numeric values and calculate average
    final gradeValues = grades.map((g) => _gradeToNumeric(g)).toList();
    final average = gradeValues.reduce((a, b) => a + b) / gradeValues.length;
    return _numericToGrade(average);
  }

  double _gradeToNumeric(String grade) {
    switch (grade) {
      case 'A+':
        return 4.0;
      case 'A':
        return 4.0;
      case 'A-':
        return 3.7;
      case 'B+':
        return 3.3;
      case 'B':
        return 3.0;
      case 'B-':
        return 2.7;
      case 'C+':
        return 2.3;
      case 'C':
        return 2.0;
      case 'C-':
        return 1.7;
      case 'D+':
        return 1.3;
      case 'D':
        return 1.0;
      case 'D-':
        return 0.7;
      default:
        return 0.0;
    }
  }

  String _numericToGrade(double numeric) {
    if (numeric >= 3.7) return 'A-';
    if (numeric >= 3.3) return 'B+';
    if (numeric >= 3.0) return 'B';
    if (numeric >= 2.7) return 'B-';
    if (numeric >= 2.3) return 'C+';
    if (numeric >= 2.0) return 'C';
    if (numeric >= 1.7) return 'C-';
    if (numeric >= 1.3) return 'D+';
    if (numeric >= 1.0) return 'D';
    if (numeric >= 0.7) return 'D-';
    return 'F';
  }

  int _calculateXP(
      eb.BattleParticipant participant, int rank, eb.EnhancedBattle battle) {
    int xp = 0;

    // Base XP
    xp += 20; // Participation
    xp += (participant.score ~/ 2); // 5 XP per correct answer (10 points each)
    xp += 30; // Completion bonus

    // Rank bonus
    switch (rank) {
      case 1:
        xp += 100;
        break;
      case 2:
        xp += 75;
        break;
      case 3:
        xp += 50;
        break;
      default:
        xp += 25;
        break;
    }

    // Performance bonus
    final percentage = (participant.score / (battle.questionCount * 10)) * 100;
    if (percentage == 100) {
      xp += 50; // Perfect score
    } else if (percentage >= 90) {
      xp += 30; // High score
    } else if (percentage >= 80) {
      xp += 15; // Good score
    }

    return xp;
  }

  Future<void> _awardXP(String battleId, eb.BattleResult results) async {
    final batch = _firestore.batch();
    final currentUserId = _auth.currentUser?.uid;

    for (final result in results.participants) {
      final userRef = _firestore.collection('users').doc(result.userId);
      batch.update(userRef, {
        'totalXP': FieldValue.increment(result.xpEarned),
        'battlesCompleted': FieldValue.increment(1),
        'lastBattleAt': DateTime.now(),
      });

      // Integrate quest and XP systems for current user
      if (result.userId == currentUserId) {
        final isWinner = result.score ==
            results.participants
                .map((p) => p.score)
                .reduce((a, b) => a > b ? a : b);
        final isPerfect = result.accuracy >= 100.0;

        if (isWinner) {
          // Update quest progress
          await _questIntegration.onBattleWon(
            battleId: battleId,
            opponentId: results.participants
                .firstWhere((p) => p.userId != currentUserId)
                .userId,
            score: result.score,
            opponentScore: results.participants
                .firstWhere((p) => p.userId != currentUserId)
                .score,
            perfect: isPerfect,
          );

          // Award XP through integration service
          await _xpIntegration.awardXP(
            isPerfect ? XPEventType.perfectBattle : XPEventType.battleWon,
            context: {
              'battleId': battleId,
              'score': result.score,
              'accuracy': result.accuracy,
            },
          );
        } else {
          // Award participation XP even for losses
          await _xpIntegration.awardXP(
            XPEventType.battleLost,
            context: {
              'battleId': battleId,
              'score': result.score,
            },
          );
        }
      }
    }

    await batch.commit();
  }

  // Cleanup methods
  void dispose() {
    for (final listener in _battleListeners.values) {
      listener.cancel();
    }
    for (final listener in _chatListeners.values) {
      listener.cancel();
    }
    _battleListeners.clear();
    _chatListeners.clear();
  }
}

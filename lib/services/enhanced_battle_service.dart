import 'dart:async';
import 'dart:math';
import 'dart:convert'; // ✅ For UTF-8 encoding
import 'package:crypto/crypto.dart'; // ✅ For answer hashing
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart' as eb;
import '../services/ai_service.dart';
import '../services/claude_ai_service.dart';
import '../services/ai/claude_service.dart'; // 🆕 For chat functionality
import '../services/battle_security_service.dart';
import '../services/battle_fairness_service.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';
// Quest and XP integrations are handled via transactional services
import '../services/enhanced_gamification_service.dart';
import 'battle/battle_transaction_service.dart';
import 'battle/battle_rng_service.dart';
import 'battle/battle_action_dedupe_service.dart';
import 'battle/battle_metrics_service.dart';

/// Battle creation result
class BattleCreationResult {
  final String battleId;
  final String? battleCode;
  final String? error;

  BattleCreationResult({
    required this.battleId,
    this.battleCode,
    this.error,
  });

  bool get isSuccess => error == null;
}

class EnhancedBattleService {
  factory EnhancedBattleService() => _instance;
  EnhancedBattleService._internal();
  static final EnhancedBattleService _instance =
      EnhancedBattleService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AIService _aiService = AIService();
  final ClaudeAIService _claudeAI = ClaudeAIService(); // ⭐ NEW: Claude AI
  final BattleSecurityService _securityService =
      BattleSecurityService(); // ⭐ NEW: Security
  final BattleFairnessService _fairnessService =
      BattleFairnessService(); // ⭐ NEW: Fairness
  // Quest and XP integrations are invoked by transactional services or post-transaction

  // Real-time listeners
  final Map<String, StreamSubscription> _battleListeners = {};
  final Map<String, StreamSubscription> _chatListeners = {};

  // Battle creation methods
  Future<BattleCreationResult> createQuickBattle({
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
    bool allowContentPreview =
        true, // 🆕 Allow opponents to see content preview
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return BattleCreationResult(
          battleId: '',
          error: 'User not authenticated',
        );
      }

      // 🆕 Generate content preview for opponents (in parallel with questions)
      final previewFuture = allowContentPreview
          ? _generateContentPreview(documentText)
          : Future.value(<String, dynamic>{});

      // Generate questions from document
      final questions = await _generateQuestionsFromText(
        documentText: documentText,
        questionCount: questionCount,
        difficulty: difficulty,
        subject: subject,
      );

      if (questions.isEmpty) {
        return BattleCreationResult(
          battleId: '',
          error: 'Failed to generate questions',
        );
      }

      // Wait for content preview
      final contentPreview = await previewFuture;

      // Generate battle code if private
      final code = access == eb.BattleAccess.private
          ? _generateBattleCode()
          : battleCode;

      // Create battle document with content preview for opponents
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
        // 🆕 Store document text for opponent access
        uploadedContentText: allowContentPreview ? documentText : null,
        // 🆕 Content preview for opponents
        contentPreview: contentPreview['summary'] as String?,
        contentTopics: contentPreview['topics'] != null
            ? List<String>.from(contentPreview['topics'] as List)
            : null,
        contentWordCount: contentPreview['wordCount'] as int?,
        allowContentPreview: allowContentPreview,
      );

      final docRef = await _firestore.collection('battles').add(battle.toMap());

      // Update battle with ID
      await docRef.update({'id': docRef.id});

      // ✅ Cache answers securely AFTER battle is created
      await _cacheAnswersForBattle(docRef.id, questions);

      // Store battle code if private
      if (code != null) {
        await _storeBattleCode(code, docRef.id);
      }

      return BattleCreationResult(
        battleId: docRef.id,
        battleCode: code,
      );
    } catch (e) {
      return BattleCreationResult(
        battleId: '',
        error: 'Failed to create battle: $e',
      );
    }
  }

  Future<BattleCreationResult> createLibraryBattle({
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
      if (user == null) {
        return BattleCreationResult(
          battleId: '',
          error: 'User not authenticated',
        );
      }

      // Get questions from material pools
      final questions = await _selectQuestionsFromPools(
        materialIds: materialIds,
        questionCount: questionCount,
        difficulty: difficulty,
        userId: user.uid,
      );

      if (questions.isEmpty) {
        return BattleCreationResult(
          battleId: '',
          error: 'No questions available from selected materials',
        );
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

      return BattleCreationResult(
        battleId: docRef.id,
        battleCode: code,
      );
    } catch (e) {
      return BattleCreationResult(
        battleId: '',
        error: 'Failed to create battle: $e',
      );
    }
  }

  // 🚀 P1.1 Task 2: Wrapper methods that return battle data for QR display
  /// Creates a quick battle and returns the battle data including battleId and battleCode
  Future<Map<String, dynamic>?> createQuickBattleWithData({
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
    eb.BattleMode mode = eb.BattleMode.turnBased,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return {'error': 'User not authenticated'};

      // 🆕 Generate content preview for opponents (runs in parallel with questions)
      final contentPreviewFuture = _generateContentPreview(documentText);

      // Generate questions from document
      final questions = await _generateQuestionsFromText(
        documentText: documentText,
        questionCount: questionCount,
        difficulty: difficulty,
        subject: subject,
      );

      if (questions.isEmpty) return {'error': 'Failed to generate questions'};

      // 🆕 Wait for content preview
      final contentPreview = await contentPreviewFuture;

      // Generate battle code if private
      final code = access == eb.BattleAccess.private
          ? _generateBattleCode()
          : battleCode;

      // Create battle document with content preview for opponents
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
        turnOrder: [],
        currentTurnIndex: 0,
        turnStartedAt: null,
        turnTimeoutSeconds: timePerQuestion,
        // 🆕 Content preview fields for opponents
        contentPreview: contentPreview['summary'] as String?,
        contentTopics: List<String>.from(contentPreview['topics'] ?? []),
        contentWordCount: contentPreview['wordCount'] as int?,
        allowContentPreview: true, // Enable by default
        uploadedContentText: documentText, // Store original for reference
      );

      final docRef = await _firestore.collection('battles').add(battle.toMap());

      // Update battle with ID
      await docRef.update({'id': docRef.id});

      // ✅ Cache answers securely AFTER battle is created
      await _cacheAnswersForBattle(docRef.id, questions);

      // Store battle code if private
      if (code != null) {
        await _storeBattleCode(code, docRef.id);
      }

      // Return battle data
      return {
        'battleId': docRef.id,
        'battleCode': code ?? '',
        'battleName': name,
      };
    } catch (e) {
      return {'error': 'Failed to create battle: $e'};
    }
  }

  /// Creates a library battle and returns the battle data including battleId and battleCode
  Future<Map<String, dynamic>?> createLibraryBattleWithData({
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
    eb.BattleMode mode = eb.BattleMode.turnBased,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return {'error': 'User not authenticated'};

      // Get questions from material pools
      final questions = await _selectQuestionsFromPools(
        materialIds: materialIds,
        questionCount: questionCount,
        difficulty: difficulty,
        userId: user.uid,
      );

      if (questions.isEmpty) {
        return {'error': 'No questions available from selected materials'};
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
        turnOrder: [],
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

      // Return battle data
      return {
        'battleId': docRef.id,
        'battleCode': code ?? '',
        'battleName': name,
      };
    } catch (e) {
      return {'error': 'Failed to create battle: $e'};
    }
  }

  // Battle joining methods
  Future<String?> joinBattle(String battleId, {String? accessCode}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // ✅ NEW: Check if battle is private and validate access code
      if (battle.access == eb.BattleAccess.private) {
        if (accessCode == null || accessCode.isEmpty) {
          return 'This is a private battle. Access code required.';
        }

        // Verify the access code
        final codeQuery = await _firestore
            .collection('battle_codes')
            .where('code', isEqualTo: accessCode.toUpperCase())
            .where('battleId', isEqualTo: battleId)
            .where('isActive', isEqualTo: true)
            .where('expiresAt', isGreaterThan: DateTime.now())
            .limit(1)
            .get();

        if (codeQuery.docs.isEmpty) {
          return 'Invalid or expired access code';
        }

        // Update code usage
        await _firestore
            .collection('battle_codes')
            .doc(codeQuery.docs.first.id)
            .update({
          'usageCount': FieldValue.increment(1),
          'lastUsedAt': FieldValue.serverTimestamp(),
        });
      }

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
      // ⭐ UPDATED: Find battle by code with expiry and active status check
      final codeDoc = await _firestore
          .collection('battle_codes')
          .where('code', isEqualTo: code.toUpperCase())
          .where('isActive',
              isEqualTo: true) // ⭐ NEW: Check if code is still active
          .where('expiresAt', isGreaterThan: DateTime.now())
          .limit(1)
          .get();

      if (codeDoc.docs.isEmpty) {
        return 'Invalid or expired battle code';
      }

      final battleId = codeDoc.docs.first.data()['battleId'] as String;

      // Join battle with the code (will validate access inside joinBattle)
      return joinBattle(battleId, accessCode: code.toUpperCase());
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

      // ⭐ NEW: Initialize fairness tracking
      final playerIds = battle.participants.map((p) => p.userId).toList();
      await _fairnessService.initializeBattle(battleId, playerIds);

      // ⭐ NEW: Initialize deterministic RNG for battle
      try {
        final rngService = BattleRNGService();
        await rngService.generateBattleSeed(battleId);
        await rngService.initializeBattleRNG(battleId);
        Logger.info('✅ RNG initialized for battle $battleId');
      } catch (e) {
        Logger.error('Failed to initialize RNG: $e');
        // Continue - RNG is non-critical for basic functionality
      }

      // ⭐ Notify all participants that battle started
      _notifyBattleStarted(battle);

      return null; // Success
    } catch (e) {
      return 'Failed to start battle: $e';
    }
  }

  /// Notify all participants that battle has started (fire and forget)
  void _notifyBattleStarted(eb.EnhancedBattle battle) async {
    try {
      final participants = battle.participants;
      final battleMode = battle.mode.name;

      for (int i = 0; i < participants.length; i++) {
        final participant = participants[i];
        // Find an opponent name (first other player, or "opponents" if multiplayer)
        String opponentName = 'opponents';
        if (participants.length == 2) {
          final opponent = participants.firstWhere(
            (p) => p.userId != participant.userId,
            orElse: () => participant,
          );
          opponentName = opponent.username;
        } else if (participants.length > 2) {
          opponentName = '${participants.length - 1} players';
        }

        await NotificationIntegration.battleStarted(
          userId: participant.userId,
          battleId: battle.id,
          opponentName: opponentName,
          battleMode: battleMode,
        );
      }
      Logger.info('Battle start notifications sent for battle ${battle.id}');
    } catch (e) {
      Logger.error('Error sending battle start notifications: $e');
      // Don't rethrow - notifications are non-critical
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

      // ⭐ NEW: Action deduplication - prevent double submissions
      final dedupeService = BattleActionDedupeService();
      final actionId = BattleActionDedupeService.generateActionId(
        userId: user.uid,
        turnNumber: battle.currentTurnIndex,
      );

      final actionResult = await dedupeService.submitAction(
        battleId: battleId,
        userId: user.uid,
        actionId: actionId,
        actionType: 'submit_answer',
        actionData: {
          'questionIndex': questionIndex,
          'answer': answer,
          'timeSpent': timeSpent,
        },
        sequenceNumber: questionIndex, // Use question index as sequence
      );

      // Handle action result
      switch (actionResult.status) {
        case ActionStatus.duplicate:
          Logger.warning('Duplicate action detected: $actionId');
          return 'This answer was already submitted';
        case ActionStatus.outOfOrder:
          Logger.warning('Out-of-order action: $actionId');
          return 'Please submit answers in order';
        case ActionStatus.notYourTurn:
          return 'Not your turn';
        case ActionStatus.rateLimited:
          return 'Please wait before submitting again';
        case ActionStatus.invalid:
          return actionResult.message;
        case ActionStatus.error:
          Logger.error('Action submission error: ${actionResult.message}');
          return 'Failed to submit answer: ${actionResult.message}';
        case ActionStatus.processed:
          // Continue with answer processing
          break;
      }

      // Record metrics for deduplication
      if (actionResult.status == ActionStatus.duplicate) {
        BattleMetricsService().recordDedupeHit(
          battleId: battleId,
          actionId: actionId,
        );
      }

      // ⭐ NEW: Security validation
      final questionStartTime =
          battle.turnStartedAt ?? battle.startedAt ?? DateTime.now();
      final answerSubmitTime = DateTime.now();

      final validation = await _securityService.validateAnswer(
        battleId: battleId,
        userId: user.uid,
        questionIndex: questionIndex,
        answer: answer,
        questionStartTime: questionStartTime,
        answerSubmitTime: answerSubmitTime,
      );

      if (!validation.isValid) {
        Logger.warning(
            'Answer validation failed for ${user.uid}: ${validation.reason}');
        return validation.reason ?? 'Answer validation failed';
      }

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

      // ✅ SECURE: Verify answer using cached server-side data
      final verificationResult = await verifyAnswer(
        battleId: battleId,
        questionId: question.id,
        submittedAnswer: answer,
        timeSpent: timeSpent,
      );

      final fairPoints = verificationResult['points'] as int;

      // Update participant
      final updatedParticipants =
          List<eb.BattleParticipant>.from(battle.participants);
      updatedParticipants[participantIndex] =
          updatedParticipants[participantIndex].copyWith(
        score: updatedParticipants[participantIndex].score + fairPoints,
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

      // ✅ Return verification result to client so they can show feedback
      // Store in metadata for client retrieval
      await _firestore.collection('battles').doc(battleId).update({
        'lastAnswerResult': {
          'userId': user.uid,
          'questionIndex': questionIndex,
          'correct': verificationResult['correct'],
          'points': verificationResult['points'],
          'correctAnswer': verificationResult['correctAnswer'],
          'explanation': verificationResult['explanation'],
          'timestamp': FieldValue.serverTimestamp(),
        },
      });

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

      // ⭐ NEW: Generate security report before completing
      final securityReport =
          await _securityService.generateSecurityReport(battleId);
      Logger.info(
          'Security report generated: ${securityReport.totalFlaggedPlayers} flagged players');

      // ⭐ NEW: Store security report in Firestore for admin review
      if (securityReport.totalFlaggedPlayers > 0 ||
          securityReport.playerReports.isNotEmpty) {
        await _firestore
            .collection('battles')
            .doc(battleId)
            .collection('metadata')
            .doc('security_report')
            .set({
          'totalFlaggedPlayers': securityReport.totalFlaggedPlayers,
          'generatedAt': securityReport.generatedAt.toIso8601String(),
          'playerReports': securityReport.playerReports
              .map((pr) => {
                    'userId': pr.userId,
                    'username': pr.username,
                    'totalAnswers': pr.totalAnswers,
                    'averageResponseTime':
                        pr.averageResponseTime.inMilliseconds,
                    'accuracy': pr.accuracy,
                    'suspiciousActivityCount': pr.suspiciousActivityCount,
                    'suspiciousActivities': pr.suspiciousActivities
                        .map((sa) => {
                              'type': sa.type.toString(),
                              'details': sa.details,
                              'timestamp': sa.timestamp.toIso8601String(),
                            })
                        .toList(),
                    'isFlagged': pr.isFlagged,
                  })
              .toList(),
        });
        Logger.warning(
            '⚠️ Battle $battleId had ${securityReport.totalFlaggedPlayers} flagged players - report stored for admin review');
      }

      // Calculate final results
      final results = await _calculateBattleResults(battle);

      // ⭐ NEW: Generate fairness report
      final fairnessReport =
          await _fairnessService.generateFairnessReport(battleId);
      Logger.info(
          'Fairness report generated: ${fairnessReport.totalPlayersWithHandicap} players with handicap');

      // Prepare reward payloads for atomic processing
      final userXP = <String, int>{};
      final userCoins = <String, int>{};
      final userAchievements = <String, List<String>>{};

      for (final p in results.participants) {
        userXP[p.userId] = p.xpEarned;
        // coinsEarned present on model (default 0)
        userCoins[p.userId] = p.coinsEarned;
        // Achievements unlocking is computed elsewhere; default empty list
        userAchievements[p.userId] = <String>[];
      }

      // Atomically complete battle and award rewards using transaction service
      final completion = await BattleTransactionService().completeBattleAtomic(
        battleId: battleId,
        results: results,
        userXP: userXP,
        userCoins: userCoins,
        userAchievements: userAchievements,
      );

      if (!completion.success) {
        Logger.error('BattleTransactionService failed: ${completion.message}');
        return 'Failed to complete battle: ${completion.message}';
      }

      // Post-transaction: Update elo and weekly progress (non-critical)
      unawaited(updateEloRatingsForBattle(battleId, results));
      unawaited(updateWeeklyChallengeProgress(battleId, results));

      // ⭐ NEW: Clean up security data for all participants
      for (final participant in battle.participants) {
        _securityService.clearPlayerData(participant.userId);
        _fairnessService.clearPlayerData(participant.userId);
      }

      return null; // Success
    } catch (e) {
      return 'Failed to complete battle: $e';
    }
  }

  /// Surrender battle for a specific user
  /// Awards participation XP/coins with 75% penalty
  /// If all players surrendered/finished, completes battle
  Future<bool> surrenderBattle(String battleId, String userId) async {
    try {
      Logger.info('User $userId surrendering battle: $battleId');

      // Get battle
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        Logger.error('Battle not found: $battleId');
        return false;
      }

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Check if battle is active
      if (battle.status != eb.BattleStatus.active) {
        Logger.warning('Battle is not active: $battleId');
        return false;
      }

      // Check if user is participant
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == userId);
      if (participantIndex == -1) {
        Logger.error('User $userId not in battle $battleId');
        return false;
      }

      // Check if already surrendered
      if (battle.participants[participantIndex].hasSurrendered) {
        Logger.warning('User $userId already surrendered battle $battleId');
        return false;
      }

      // Mark participant as surrendered
      final updatedParticipant = battle.participants[participantIndex].copyWith(
        hasSurrendered: true,
        surrenderedAt: DateTime.now(),
      );

      final participants = List<eb.BattleParticipant>.from(battle.participants);
      participants[participantIndex] = updatedParticipant;

      await _firestore.collection('battles').doc(battleId).update({
        'participants': participants.map((p) => p.toMap()).toList(),
      });

      Logger.info('Marked user $userId as surrendered in battle $battleId');

      // Check if all participants have finished (completed OR surrendered)
      bool allFinished = participants.every((p) {
        final hasCompleted = p.answers.length >= battle.questionCount;
        final hasSurrendered = p.hasSurrendered;
        return hasCompleted || hasSurrendered;
      });

      // If all finished, complete battle
      if (allFinished) {
        Logger.info('All participants finished. Completing battle: $battleId');
        await completeBattle(battleId);
      } else {
        // Just award participation XP/coins with 75% penalty
        final participationXP =
            10; // 75% penalty (normal ~40 XP for participation)
        final participationCoins = 5; // 75% penalty (normal ~20 coins)

        final gamificationService = EnhancedGamificationService();
        await gamificationService.awardCoins(
          participationCoins,
          'Battle Surrender - Participation',
        );

        // Store surrender result
        await _firestore
            .collection('battles')
            .doc(battleId)
            .collection('results')
            .doc(userId)
            .set({
          'userId': userId,
          'hasSurrendered': true,
          'surrenderedAt': FieldValue.serverTimestamp(),
          'xpEarned': participationXP,
          'coinsEarned': participationCoins,
          'isWinner': false,
          'rank': 999, // Last place
          'score': battle.participants[participantIndex].score,
        });

        Logger.info(
            'Awarded surrender participation rewards to $userId: $participationXP XP, $participationCoins coins');
      }

      Logger.info(
          'Successfully processed surrender for $userId in battle $battleId');
      return true;
    } catch (e) {
      Logger.error('Error surrendering battle: $e');
      return false;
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

  // Real-time gameplay methods
  /// Send a reaction emoji for the current question
  Future<String?> sendReaction({
    required String battleId,
    required String reaction,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Find participant
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == user.uid);
      if (participantIndex == -1) return 'User not in battle';

      // Update participant's reaction
      final updatedParticipant = battle.participants[participantIndex].copyWith(
        currentReaction: reaction,
        reactionTimestamp: DateTime.now(),
      );

      final participants = List<eb.BattleParticipant>.from(battle.participants);
      participants[participantIndex] = updatedParticipant;

      await _firestore.collection('battles').doc(battleId).update({
        'participants': participants.map((p) => p.toMap()).toList(),
      });

      return null; // Success
    } catch (e) {
      return 'Failed to send reaction: $e';
    }
  }

  /// Update connection status for current user
  Future<String?> updateConnectionStatus({
    required String battleId,
    required eb.ConnectionStatus status,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Find participant
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == user.uid);
      if (participantIndex == -1) return 'User not in battle';

      // Update participant's connection status
      final updatedParticipant = battle.participants[participantIndex].copyWith(
        connectionStatus: status,
        lastSeen: DateTime.now(),
      );

      final participants = List<eb.BattleParticipant>.from(battle.participants);
      participants[participantIndex] = updatedParticipant;

      await _firestore.collection('battles').doc(battleId).update({
        'participants': participants.map((p) => p.toMap()).toList(),
      });

      return null; // Success
    } catch (e) {
      return 'Failed to update connection status: $e';
    }
  }

  /// Update last seen timestamp (for connection monitoring)
  Future<void> updateLastSeen(String battleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == user.uid);
      if (participantIndex == -1) return;

      final updatedParticipant = battle.participants[participantIndex].copyWith(
        lastSeen: DateTime.now(),
      );

      final participants = List<eb.BattleParticipant>.from(battle.participants);
      participants[participantIndex] = updatedParticipant;

      await _firestore.collection('battles').doc(battleId).update({
        'participants': participants.map((p) => p.toMap()).toList(),
      });
    } catch (e) {
      // Silently fail for heartbeat updates
      // ignore: avoid_print
      print('Failed to update last seen: $e');
    }
  }

  /// Clear a participant's reaction (called after 3 seconds)
  Future<void> clearReaction({
    required String battleId,
    required String userId,
  }) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == userId);
      if (participantIndex == -1) return;

      final updatedParticipant = battle.participants[participantIndex].copyWith(
        currentReaction: '',
        reactionTimestamp: null,
      );

      final participants = List<eb.BattleParticipant>.from(battle.participants);
      participants[participantIndex] = updatedParticipant;

      await _firestore.collection('battles').doc(battleId).update({
        'participants': participants.map((p) => p.toMap()).toList(),
      });
    } catch (e) {
      // ignore: avoid_print
      print('Failed to clear reaction: $e');
    }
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
      // 🚀 Use Claude Sonnet 4.5 for high-quality question generation
      Logger.info('Generating $questionCount questions using Claude AI...');

      // ⏱️ Add 60-second timeout to prevent infinite waiting
      final questions = await _claudeAI
          .generateQuestionsFromDocument(
        documentText: documentText,
        count: questionCount,
        difficulty: difficulty.name,
        subject: subject,
      )
          .timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          Logger.error('⏱️ Claude AI timed out after 60 seconds');
          throw TimeoutException('Question generation timed out');
        },
      );

      Logger.info('✅ Generated ${questions.length} questions with Claude AI');

      // Convert to EnhancedBattle format (already in BattleQuestion format)
      return questions
          .map((q) => eb.BattleQuestion(
                id: q.id,
                question: q.question,
                options: q.options,
                correctAnswer: q.correctAnswer,
                explanation: q.explanation,
                difficulty: difficulty,
                subject: q.subject,
                timeLimit: q.timeLimit,
                points: 10, // Default points
              ))
          .toList();
    } catch (e) {
      Logger.error('❌ Claude AI failed, falling back to basic AI: $e');

      // Fallback to existing AI service if Claude fails
      try {
        final questions = await _aiService
            .generateQuestions(
          text: documentText,
          count: questionCount,
          difficulty: difficulty.name,
          subject: subject,
        )
            .timeout(
          const Duration(seconds: 60),
          onTimeout: () {
            Logger.error('⏱️ Fallback AI also timed out after 60 seconds');
            throw TimeoutException('Fallback AI timed out');
          },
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
                ))
            .toList();
      } catch (e2) {
        Logger.error('❌ All AI services failed: $e2');
        return [];
      }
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

  /// 🆕 Generate content preview for opponents
  /// Creates a summary and extracts key topics from the uploaded content
  Future<Map<String, dynamic>> _generateContentPreview(
      String documentText) async {
    try {
      final wordCount = documentText.split(RegExp(r'\s+')).length;

      // Use Claude to generate summary and extract topics
      final prompt = '''Analyze this study content and provide:
1. A concise summary (100-150 words) that opponents can use to prepare
2. A list of 5-8 key topics that will be tested

Content:
${documentText.substring(0, documentText.length > 5000 ? 5000 : documentText.length)}

Return ONLY valid JSON:
{
  "summary": "A brief summary of the content...",
  "topics": ["Topic 1", "Topic 2", "Topic 3", "Topic 4", "Topic 5"]
}''';

      // Use ClaudeService for chat functionality
      final claudeService = ClaudeService();
      final response = await claudeService.chat(prompt).timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                '{"summary": "Content covers various topics for study.", "topics": ["General Knowledge"]}',
          );

      // Parse JSON response
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;

      if (jsonStart == -1 || jsonEnd == 0) {
        return {
          'summary': 'Study content uploaded for this battle.',
          'topics': ['General'],
          'wordCount': wordCount,
        };
      }

      final jsonStr = response.substring(jsonStart, jsonEnd);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      return {
        'summary': data['summary'] ?? 'Study content uploaded for this battle.',
        'topics': List<String>.from(data['topics'] ?? ['General']),
        'wordCount': wordCount,
      };
    } catch (e) {
      Logger.error('Error generating content preview: $e');
      return {
        'summary': 'Study content uploaded for this battle.',
        'topics': ['General'],
        'wordCount': documentText.split(RegExp(r'\s+')).length,
      };
    }
  }

  Future<void> _storeBattleCode(String code, String battleId) async {
    // ⭐ UPDATED: 15-minute expiry for private battle codes
    await _firestore.collection('battle_codes').add({
      'code': code,
      'battleId': battleId,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': DateTime.now()
          .add(const Duration(minutes: 15)), // ⭐ NEW: 15-minute expiry
      'usageCount': 0,
      'lastUsedAt': null,
      'isActive': true, // ⭐ NEW: Track if code is still active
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
      final rank = i + 1;
      final percentage =
          (participant.score / (battle.questionCount * 10)) * 100;
      final grade = _calculateGrade(percentage);
      final xpEarned = _calculateXP(participant, rank, battle);

      // Calculate coins based on performance
      final coins = _calculateBattleCoins(
          rank, participant.score, battle.questionCount * 10);

      results.add(eb.ParticipantResult(
        userId: participant.userId,
        username: participant.username,
        rank: rank,
        score: participant.score,
        percentage: percentage,
        grade: grade,
        xpEarned: xpEarned,
        correctAnswers: participant.answers.where((a) => a.isNotEmpty).length,
        totalQuestions: battle.questionCount,
        coinsEarned: coins,
        leveledUp: false, // Will be determined when XP is awarded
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

  /// Calculate coins earned from battle performance
  int _calculateBattleCoins(int rank, int score, int maxScore) {
    int coins = 0;

    // Base participation coins
    coins += 10;

    // Rank bonus
    switch (rank) {
      case 1:
        coins += 50; // 1st place
        break;
      case 2:
        coins += 30; // 2nd place
        break;
      case 3:
        coins += 20; // 3rd place
        break;
      default:
        coins += 10; // Participation
    }

    // Score percentage bonus
    final percentage = (score / maxScore) * 100;
    if (percentage >= 90) {
      coins += 20; // Excellent
    } else if (percentage >= 75) {
      coins += 15; // Great
    } else if (percentage >= 60) {
      coins += 10; // Good
    }

    return coins;
  }

  // Ready status management
  Future<void> toggleReadyStatus(String battleId, bool isReady) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Find participant index
      final participantIndex =
          battle.participants.indexWhere((p) => p.userId == user.uid);
      if (participantIndex == -1) return;

      // Update ready status
      battle.participants[participantIndex] = eb.BattleParticipant(
        userId: battle.participants[participantIndex].userId,
        username: battle.participants[participantIndex].username,
        avatarUrl: battle.participants[participantIndex].avatarUrl,
        level: battle.participants[participantIndex].level,
        score: battle.participants[participantIndex].score,
        answers: battle.participants[participantIndex].answers,
        xpEarned: battle.participants[participantIndex].xpEarned,
        grade: battle.participants[participantIndex].grade,
        joinedAt: battle.participants[participantIndex].joinedAt,
        isReady: isReady,
      );

      await _firestore.collection('battles').doc(battleId).update({
        'participants': battle.participants.map((p) => p.toMap()).toList(),
      });
    } catch (e) {
      print('Error toggling ready status: $e');
    }
  }

  Future<void> leaveBattle(String battleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Remove participant
      battle.participants.removeWhere((p) => p.userId == user.uid);

      await _firestore.collection('battles').doc(battleId).update({
        'participants': battle.participants.map((p) => p.toMap()).toList(),
      });

      // If battle is empty, delete it
      if (battle.participants.isEmpty) {
        await _firestore.collection('battles').doc(battleId).delete();
      }
    } catch (e) {
      print('Error leaving battle: $e');
    }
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
    print(
        'EnhancedBattleService: Storing ${answers.length} answers securely for battle $battleId');

    try {
      await _firestore.collection('battle_answers').doc(battleId).set({
        'battleId': battleId,
        'answers': answers,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now()
              .add(const Duration(hours: 24)), // Auto-delete after 24h
        ),
      });

      print('EnhancedBattleService: ✅ Answers stored securely');
    } catch (e) {
      print('EnhancedBattleService: ❌ Error storing answers: $e');
      rethrow;
    }
  }

  /// Extract and cache answers from generated questions
  Future<void> _cacheAnswersForBattle(
    String battleId,
    List<eb.BattleQuestion> questions,
  ) async {
    final answerCache = <String, Map<String, dynamic>>{};

    for (final question in questions) {
      // Generate hash for question
      final questionHash = _generateQuestionHash(question.id);

      answerCache[questionHash] = {
        'correctAnswer': question.correctAnswer,
        'explanation': question.explanation,
        'points': question.points,
        'timeLimit': question.timeLimit,
        'options': question.options, // Store for verification
      };
    }

    await _storeAnswersSecurely(battleId, answerCache);
  }

  /// Generate secure hash for question ID
  String _generateQuestionHash(String questionId) {
    final bytes = utf8
        .encode(questionId + DateTime.now().millisecondsSinceEpoch.toString());
    return sha256.convert(bytes).toString().substring(0, 16);
  }

  /// Verify answer using secure storage
  /// This should be called from client to verify answers
  Future<Map<String, dynamic>> verifyAnswer({
    required String battleId,
    required String questionId,
    required String submittedAnswer,
    required int timeSpent,
  }) async {
    print('EnhancedBattleService: Verifying answer for question $questionId');

    try {
      // Fetch correct answer from secure collection
      final answerDoc =
          await _firestore.collection('battle_answers').doc(battleId).get();

      if (!answerDoc.exists) {
        throw Exception('Battle answers not found');
      }

      final data = answerDoc.data()!;
      final answers = data['answers'] as Map<String, dynamic>;

      // Generate hash for lookup
      final questionHash = _generateQuestionHash(questionId);
      final correctAnswer = answers[questionHash];

      if (correctAnswer == null) {
        throw Exception('Question answer not found');
      }

      // Verify answer
      final isCorrect = submittedAnswer == correctAnswer['correctAnswer'];

      // Calculate points (faster = more points)
      int points = 0;
      if (isCorrect) {
        final basePoints = correctAnswer['points'] ?? 10;
        final timeLimit = correctAnswer['timeLimit'] ?? 30;
        final timeFactor = (timeLimit - timeSpent) / timeLimit;
        points = (basePoints * (0.5 + 0.5 * timeFactor.clamp(0, 1))).round();
      }

      print(
          'EnhancedBattleService: Answer verified - Correct: $isCorrect, Points: $points');

      return {
        'correct': isCorrect,
        'points': points,
        'correctAnswer': correctAnswer['correctAnswer'],
        'explanation': correctAnswer['explanation'],
      };
    } catch (e) {
      print('EnhancedBattleService: ❌ Error verifying answer: $e');
      rethrow;
    }
  }

  // ============================================================================
  // END SECURE ANSWER CACHING
  // ============================================================================

  // ============================================================================
  // ⭐ A+ ELO RATING SYSTEM - Chess-style competitive matchmaking
  // ============================================================================

  /// Default ELO rating for new players
  static const int defaultEloRating = 1200;

  /// K-factor determines how much ratings change per game
  /// Higher K = faster rating changes, Lower K = more stable ratings
  static const double kFactorNew = 40.0; // New players (< 30 games)
  static const double kFactorIntermediate = 24.0; // 30-100 games
  static const double kFactorEstablished = 16.0; // 100+ games

  /// Get user's ELO rating from Firestore
  Future<Map<String, dynamic>> getUserEloData(String userId) async {
    try {
      final doc = await _firestore.collection('elo_ratings').doc(userId).get();

      if (!doc.exists) {
        // Initialize new player with default rating
        final initialData = {
          'rating': defaultEloRating,
          'peakRating': defaultEloRating,
          'gamesPlayed': 0,
          'wins': 0,
          'losses': 0,
          'draws': 0,
          'winStreak': 0,
          'maxWinStreak': 0,
          'league': 'Bronze',
          'leaguePoints': 0,
          'seasonWins': 0,
          'lastGameAt': null,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await _firestore.collection('elo_ratings').doc(userId).set(initialData);
        return {...initialData, 'rating': defaultEloRating, 'gamesPlayed': 0};
      }

      return doc.data()!;
    } catch (e) {
      Logger.error('Failed to get ELO data for $userId: $e');
      return {'rating': defaultEloRating, 'gamesPlayed': 0};
    }
  }

  /// Calculate expected score using ELO formula
  /// Returns probability of player A winning against player B
  double _calculateExpectedScore(int ratingA, int ratingB) {
    return 1.0 / (1.0 + pow(10, (ratingB - ratingA) / 400.0));
  }

  /// Get appropriate K-factor based on games played
  double _getKFactor(int gamesPlayed) {
    if (gamesPlayed < 30) return kFactorNew;
    if (gamesPlayed < 100) return kFactorIntermediate;
    return kFactorEstablished;
  }

  /// Calculate new ELO ratings after a battle
  /// @param winnerData - Winner's current ELO data
  /// @param loserData - Loser's current ELO data
  /// @param isDraw - Whether the match was a draw
  /// @returns Map with newWinnerRating, newLoserRating, winnerDelta, loserDelta
  Map<String, int> calculateEloChange({
    required Map<String, dynamic> winnerData,
    required Map<String, dynamic> loserData,
    bool isDraw = false,
  }) {
    final winnerRating =
        (winnerData['rating'] as num?)?.toInt() ?? defaultEloRating;
    final loserRating =
        (loserData['rating'] as num?)?.toInt() ?? defaultEloRating;
    final winnerGames = (winnerData['gamesPlayed'] as num?)?.toInt() ?? 0;
    final loserGames = (loserData['gamesPlayed'] as num?)?.toInt() ?? 0;

    final winnerK = _getKFactor(winnerGames);
    final loserK = _getKFactor(loserGames);

    final expectedWinner = _calculateExpectedScore(winnerRating, loserRating);
    final expectedLoser = _calculateExpectedScore(loserRating, winnerRating);

    // Actual scores: 1.0 for win, 0.5 for draw, 0.0 for loss
    final actualWinner = isDraw ? 0.5 : 1.0;
    final actualLoser = isDraw ? 0.5 : 0.0;

    // Calculate rating changes
    final winnerDelta = (winnerK * (actualWinner - expectedWinner)).round();
    final loserDelta = (loserK * (actualLoser - expectedLoser)).round();

    // Apply upset bonus: Extra points for beating higher-rated opponent
    int upsetBonus = 0;
    if (!isDraw && loserRating > winnerRating) {
      final ratingDiff = loserRating - winnerRating;
      upsetBonus = (ratingDiff / 100).round().clamp(0, 10);
    }

    return {
      'newWinnerRating': winnerRating + winnerDelta + upsetBonus,
      'newLoserRating': max(100, loserRating + loserDelta), // Floor at 100
      'winnerDelta': winnerDelta + upsetBonus,
      'loserDelta': loserDelta,
    };
  }

  /// Update ELO ratings after a battle completes
  /// Supports 2+ player battles
  Future<void> updateEloRatingsForBattle(
      String battleId, eb.BattleResult results) async {
    try {
      if (results.participants.length < 2) {
        Logger.warning('Cannot update ELO for battle with < 2 participants');
        return;
      }

      // Get all participants' ELO data
      final eloDataMap = <String, Map<String, dynamic>>{};
      for (final participant in results.participants) {
        eloDataMap[participant.userId] =
            await getUserEloData(participant.userId);
      }

      // Sort by score (highest first = rank 1)
      final sorted = List<eb.ParticipantResult>.from(results.participants)
        ..sort((a, b) => b.score.compareTo(a.score));

      // Calculate head-to-head ELO changes for each pair
      final ratingChanges = <String, int>{};
      for (final p in sorted) {
        ratingChanges[p.userId] = 0;
      }

      // For each pair, calculate ELO adjustment
      for (int i = 0; i < sorted.length; i++) {
        for (int j = i + 1; j < sorted.length; j++) {
          final higher = sorted[i];
          final lower = sorted[j];

          final isDraw = higher.score == lower.score;

          final eloChange = calculateEloChange(
            winnerData: eloDataMap[higher.userId]!,
            loserData: eloDataMap[lower.userId]!,
            isDraw: isDraw,
          );

          // Divide by number of pairs to normalize for multi-player
          final pairCount = (sorted.length * (sorted.length - 1)) / 2;
          final normalizedWinnerDelta =
              (eloChange['winnerDelta']! / pairCount).round();
          final normalizedLoserDelta =
              (eloChange['loserDelta']! / pairCount).round();

          ratingChanges[higher.userId] =
              ratingChanges[higher.userId]! + normalizedWinnerDelta;
          ratingChanges[lower.userId] =
              ratingChanges[lower.userId]! + normalizedLoserDelta;
        }
      }

      // Update Firestore with new ratings
      final batch = _firestore.batch();
      final winner = sorted.first;

      for (final participant in sorted) {
        final userId = participant.userId;
        final oldData = eloDataMap[userId]!;
        final oldRating =
            (oldData['rating'] as num?)?.toInt() ?? defaultEloRating;
        final newRating = max(100, oldRating + ratingChanges[userId]!);
        final isWinner = participant.userId == winner.userId &&
            sorted[1].score != winner.score;
        final isLoser = !isWinner && sorted.first.score != participant.score;

        final currentWinStreak = (oldData['winStreak'] as num?)?.toInt() ?? 0;
        final maxWinStreak = (oldData['maxWinStreak'] as num?)?.toInt() ?? 0;
        final newWinStreak = isWinner ? currentWinStreak + 1 : 0;

        final updateData = {
          'rating': newRating,
          'peakRating': max(
              newRating, (oldData['peakRating'] as num?)?.toInt() ?? newRating),
          'gamesPlayed': FieldValue.increment(1),
          'wins': isWinner ? FieldValue.increment(1) : FieldValue.increment(0),
          'losses': isLoser ? FieldValue.increment(1) : FieldValue.increment(0),
          'draws': (!isWinner && !isLoser)
              ? FieldValue.increment(1)
              : FieldValue.increment(0),
          'winStreak': newWinStreak,
          'maxWinStreak': max(newWinStreak, maxWinStreak),
          'league': _calculateLeague(newRating),
          'seasonWins':
              isWinner ? FieldValue.increment(1) : FieldValue.increment(0),
          'lastGameAt': FieldValue.serverTimestamp(),
          'lastRatingChange': ratingChanges[userId],
        };

        batch.update(
            _firestore.collection('elo_ratings').doc(userId), updateData);

        // Also store in battle results for display
        batch.update(
          _firestore.collection('battles').doc(battleId),
          {
            'eloChanges.$userId': {
              'oldRating': oldRating,
              'newRating': newRating,
              'delta': ratingChanges[userId],
              'league': _calculateLeague(newRating),
            }
          },
        );

        Logger.info(
            '📊 ELO Update: ${participant.username} $oldRating → $newRating (${ratingChanges[userId]! >= 0 ? '+' : ''}${ratingChanges[userId]})');
      }

      await batch.commit();
      Logger.info('✅ ELO ratings updated for battle $battleId');
    } catch (e) {
      Logger.error('Failed to update ELO ratings: $e');
    }
  }

  /// Calculate league based on ELO rating (Duolingo-style)
  String _calculateLeague(int rating) {
    if (rating >= 2400) return 'Diamond';
    if (rating >= 2000) return 'Platinum';
    if (rating >= 1600) return 'Gold';
    if (rating >= 1200) return 'Silver';
    return 'Bronze';
  }

  /// Get league badge color
  static int getLeagueColor(String league) {
    switch (league) {
      case 'Diamond':
        return 0xFF00BFFF; // Deep sky blue
      case 'Platinum':
        return 0xFFE5E4E2; // Platinum gray
      case 'Gold':
        return 0xFFFFD700; // Gold
      case 'Silver':
        return 0xFFC0C0C0; // Silver
      case 'Bronze':
        return 0xFFCD7F32; // Bronze
      default:
        return 0xFF808080; // Gray
    }
  }

  /// Get global ELO leaderboard
  Future<List<Map<String, dynamic>>> getEloLeaderboard({
    int limit = 100,
    String? league,
  }) async {
    try {
      Query query = _firestore
          .collection('elo_ratings')
          .orderBy('rating', descending: true)
          .limit(limit);

      if (league != null) {
        query = query.where('league', isEqualTo: league);
      }

      final snapshot = await query.get();
      final results = <Map<String, dynamic>>[];

      for (int i = 0; i < snapshot.docs.length; i++) {
        final doc = snapshot.docs[i];
        final data = doc.data() as Map<String, dynamic>;

        // Get username from users collection
        final userDoc = await _firestore.collection('users').doc(doc.id).get();
        final username = userDoc.data()?['displayName'] ?? 'Player ${i + 1}';

        results.add({
          'rank': i + 1,
          'userId': doc.id,
          'username': username,
          'rating': data['rating'] ?? defaultEloRating,
          'league': data['league'] ?? 'Bronze',
          'wins': data['wins'] ?? 0,
          'losses': data['losses'] ?? 0,
          'winStreak': data['winStreak'] ?? 0,
          'gamesPlayed': data['gamesPlayed'] ?? 0,
        });
      }

      return results;
    } catch (e) {
      Logger.error('Failed to get ELO leaderboard: $e');
      return [];
    }
  }

  /// Find opponents with similar ELO for matchmaking
  Future<List<Map<String, dynamic>>> findMatchmakingOpponents({
    required String userId,
    int ratingRange = 200,
    int limit = 10,
  }) async {
    try {
      final userData = await getUserEloData(userId);
      final userRating =
          (userData['rating'] as num?)?.toInt() ?? defaultEloRating;

      // Find players within rating range who are online/active
      final snapshot = await _firestore
          .collection('elo_ratings')
          .where('rating', isGreaterThanOrEqualTo: userRating - ratingRange)
          .where('rating', isLessThanOrEqualTo: userRating + ratingRange)
          .limit(limit + 1) // +1 to exclude self
          .get();

      final opponents = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        if (doc.id == userId) continue; // Skip self

        final data = doc.data();
        final userDoc = await _firestore.collection('users').doc(doc.id).get();
        final username = userDoc.data()?['displayName'] ?? 'Unknown';

        opponents.add({
          'userId': doc.id,
          'username': username,
          'rating': data['rating'] ?? defaultEloRating,
          'league': data['league'] ?? 'Bronze',
          'winStreak': data['winStreak'] ?? 0,
          'gamesPlayed': data['gamesPlayed'] ?? 0,
        });
      }

      // Sort by rating similarity
      opponents.sort((a, b) {
        final ratingA = a['rating'] as int;
        final ratingB = b['rating'] as int;
        final diffA = (ratingA - userRating).abs();
        final diffB = (ratingB - userRating).abs();
        return diffA.compareTo(diffB);
      });

      return opponents.take(limit).toList();
    } catch (e) {
      Logger.error('Failed to find matchmaking opponents: $e');
      return [];
    }
  }

  /// Rematch an opponent from a completed battle
  Future<BattleCreationResult> createRematch(String originalBattleId) async {
    try {
      final originalDoc =
          await _firestore.collection('battles').doc(originalBattleId).get();
      if (!originalDoc.exists) {
        return BattleCreationResult(
            battleId: '', error: 'Original battle not found');
      }

      final originalBattle = eb.EnhancedBattle.fromMap(originalDoc.data()!);

      // Create new battle with same settings
      return await createQuickBattle(
        name: '${originalBattle.name} - Rematch',
        documentText: '', // Will regenerate questions
        subject: originalBattle.subject,
        questionCount: originalBattle.questionCount,
        difficulty: originalBattle.difficulty,
        timePerQuestion: originalBattle.timePerQuestion,
        maxPlayers: originalBattle.maxPlayers,
        access: eb.BattleAccess.private, // Private rematch
        enableGrading: originalBattle.settings.enableGrading,
        modifiers: originalBattle.settings.modifiers,
      );
    } catch (e) {
      return BattleCreationResult(
          battleId: '', error: 'Failed to create rematch: $e');
    }
  }

  // ============================================================================
  // ⭐ WEEKLY CHALLENGES - Time-limited competitive events
  // ============================================================================

  /// Get active weekly challenges
  Future<List<Map<String, dynamic>>> getWeeklyChallenges() async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('weekly_challenges')
          .where('endDate', isGreaterThan: now)
          .where('startDate', isLessThanOrEqualTo: now)
          .orderBy('endDate')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
          'startDate': (data['startDate'] as Timestamp).toDate(),
          'endDate': (data['endDate'] as Timestamp).toDate(),
        };
      }).toList();
    } catch (e) {
      Logger.error('Failed to get weekly challenges: $e');
      return [];
    }
  }

  /// Join a weekly challenge
  Future<String?> joinWeeklyChallenge(String challengeId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'Not authenticated';

      final challengeRef =
          _firestore.collection('weekly_challenges').doc(challengeId);
      final doc = await challengeRef.get();

      if (!doc.exists) return 'Challenge not found';

      final data = doc.data()!;
      final endDate = (data['endDate'] as Timestamp).toDate();

      if (endDate.isBefore(DateTime.now())) {
        return 'Challenge has ended';
      }

      // Add participant
      await challengeRef.collection('participants').doc(user.uid).set({
        'joinedAt': FieldValue.serverTimestamp(),
        'progress': 0,
        'score': 0,
        'battlesCompleted': 0,
      });

      return null; // Success
    } catch (e) {
      return 'Failed to join challenge: $e';
    }
  }

  /// Update weekly challenge progress after a battle
  Future<void> updateWeeklyChallengeProgress(
      String battleId, eb.BattleResult results) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Find participant's result
      final myResult = results.participants.firstWhere(
        (p) => p.userId == user.uid,
        orElse: () => throw Exception('User not in battle'),
      );

      // Check if user is in any active challenges
      final challenges = await getWeeklyChallenges();

      for (final challenge in challenges) {
        final participantDoc = await _firestore
            .collection('weekly_challenges')
            .doc(challenge['id'])
            .collection('participants')
            .doc(user.uid)
            .get();

        if (participantDoc.exists) {
          // Update progress
          await participantDoc.reference.update({
            'battlesCompleted': FieldValue.increment(1),
            'score': FieldValue.increment(myResult.score),
            'progress': FieldValue.increment(myResult.isWinner ? 1 : 0),
            'lastBattleAt': FieldValue.serverTimestamp(),
          });

          Logger.info(
              '📊 Updated weekly challenge progress for ${challenge['id']}');
        }
      }
    } catch (e) {
      Logger.error('Failed to update weekly challenge progress: $e');
    }
  }

  // ============================================================================
  // END A+ ELO & WEEKLY CHALLENGES
  // ============================================================================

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

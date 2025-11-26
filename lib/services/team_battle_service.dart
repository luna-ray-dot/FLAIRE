import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/team_service.dart';
import '../services/team_rating_service.dart';
import '../services/team_statistics_service.dart';
import '../services/ai/claude_service.dart';
import '../utils/logger.dart';

/// Enterprise Team Battle Service
///
/// Extends EnhancedBattleService for team-based gameplay.
/// Features:
/// - Multi-member answer submission
/// - Best answer selection (fastest correct)
/// - Team score aggregation
/// - Real-time contribution tracking
/// - MVP determination
/// - Battle state sync for all team members
/// - Integration with ratings and statistics
class TeamBattleService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TeamService _teamService = TeamService();
  final TeamRatingService _ratingService = TeamRatingService();
  final TeamStatisticsService _statsService = TeamStatisticsService();

  // Collection references
  CollectionReference get _teamBattlesRef =>
      _firestore.collection('teamBattles');
  CollectionReference get _teamAnswersRef =>
      _firestore.collection('teamAnswers');
  CollectionReference get _teamContributionsRef =>
      _firestore.collection('teamContributions');

  // Real-time listeners
  final Map<String, StreamSubscription> _battleListeners = {};

  // ============================================================================
  // BATTLE CREATION & INITIALIZATION
  // ============================================================================

  /// Create team battle from matched teams
  Future<String> createTeamBattle({
    required String team1Id,
    required String team2Id,
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      // Get both teams
      final team1 = await _teamService.getTeam(team1Id);
      final team2 = await _teamService.getTeam(team2Id);

      if (team1 == null || team2 == null) {
        throw Exception('Team not found');
      }

      // Create battle document
      final battleDoc = _teamBattlesRef.doc();
      final battleData = {
        'battleId': battleDoc.id,
        'team1Id': team1Id,
        'team2Id': team2Id,
        'team1Name': team1.teamName,
        'team2Name': team2.teamName,
        'team1Members': team1.memberIds,
        'team2Members': team2.memberIds,
        'subject': subject,
        'difficulty': difficulty,
        'teamSize': teamSize,
        'status': 'preparing',
        'currentQuestionIndex': 0,
        'team1Score': 0,
        'team2Score': 0,
        'team1Contributions': {}, // userId -> contribution data
        'team2Contributions': {}, // userId -> contribution data
        'questionAnswers': {}, // questionIndex -> answer data
        'startedAt': null,
        'endedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
      };

      await battleDoc.set(battleData);

      // Initialize contribution tracking for all members
      await _initializeContributions(
          battleDoc.id, team1.memberIds, team2.memberIds);

      Logger.info('Team battle created: ${battleDoc.id}');
      return battleDoc.id;
    } catch (e) {
      Logger.error('Failed to create team battle: $e');
      rethrow;
    }
  }

  /// Initialize contribution tracking for all team members
  Future<void> _initializeContributions(
    String battleId,
    List<String> team1Members,
    List<String> team2Members,
  ) async {
    final batch = _firestore.batch();

    // Initialize for team 1
    for (final memberId in team1Members) {
      final doc = _teamContributionsRef.doc('${battleId}_$memberId');
      batch.set(doc, {
        'battleId': battleId,
        'userId': memberId,
        'teamNumber': 1,
        'questionsAnswered': 0,
        'correctAnswers': 0,
        'incorrectAnswers': 0,
        'pointsEarned': 0,
        'answersSubmitted': [],
        'fastestAnswerTime': null,
        'totalAnswerTime': 0,
        'averageAnswerTime': 0.0,
      });
    }

    // Initialize for team 2
    for (final memberId in team2Members) {
      final doc = _teamContributionsRef.doc('${battleId}_$memberId');
      batch.set(doc, {
        'battleId': battleId,
        'userId': memberId,
        'teamNumber': 2,
        'questionsAnswered': 0,
        'correctAnswers': 0,
        'incorrectAnswers': 0,
        'pointsEarned': 0,
        'answersSubmitted': [],
        'fastestAnswerTime': null,
        'totalAnswerTime': 0,
        'averageAnswerTime': 0.0,
      });
    }

    await batch.commit();
  }

  /// Start team battle (generate questions)
  Future<void> startTeamBattle({
    required String battleId,
    required String documentText,
    required int questionCount,
  }) async {
    try {
      final battleDoc = await _teamBattlesRef.doc(battleId).get();
      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final data = battleDoc.data() as Map<String, dynamic>;

      // Generate questions using Claude AI service
      final questions = await _generateTeamQuestions(
        subject: data['subject'],
        difficulty: data['difficulty'],
        questionCount: questionCount,
      );

      // Update battle with questions
      await _teamBattlesRef.doc(battleId).update({
        'questions': questions,
        'totalQuestions': questions.length,
        'status': 'active',
        'startedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team battle started: $battleId');
    } catch (e) {
      Logger.error('Failed to start team battle: $e');
      rethrow;
    }
  }

  /// Generate questions for team battle using Claude AI
  Future<List<Map<String, dynamic>>> _generateTeamQuestions({
    required String subject,
    required String difficulty,
    required int questionCount,
  }) async {
    try {
      final claudeService = ClaudeService();

      final prompt =
          '''Generate exactly $questionCount quiz questions for a team battle.

Subject: $subject
Difficulty: $difficulty

Requirements:
- 70% multiple choice (4 options each)
- 30% short answer
- Questions should be competitive and engaging
- Include varying point values (100, 150, 200)

Return JSON array with format:
[{
  "questionId": "q_1",
  "questionText": "Question here",
  "questionType": "multiple_choice" or "short_answer",
  "options": ["A", "B", "C", "D"] (for multiple choice only),
  "correctAnswer": "A" or "answer text",
  "points": 100,
  "timeLimit": 30
}]

Return ONLY valid JSON array, no explanation.''';

      final response = await claudeService.chat(prompt);

      // Parse JSON response
      String jsonStr = response.trim();
      if (jsonStr.startsWith('```')) {
        jsonStr = jsonStr
            .replaceAll(RegExp(r'^```\w*\n?'), '')
            .replaceAll(RegExp(r'\n?```$'), '');
      }

      final List<dynamic> parsed = jsonDecode(jsonStr);
      return parsed.cast<Map<String, dynamic>>();
    } catch (e) {
      Logger.error('Failed to generate questions with AI: $e');
      // Fallback to basic questions
      return _generateFallbackQuestions(subject, questionCount);
    }
  }

  /// Generate fallback questions when AI fails
  List<Map<String, dynamic>> _generateFallbackQuestions(
      String subject, int count) {
    final questions = <Map<String, dynamic>>[];
    for (int i = 0; i < count; i++) {
      questions.add({
        'questionId': 'q_$i',
        'questionText': 'Question ${i + 1} about $subject',
        'questionType': i % 3 == 0 ? 'short_answer' : 'multiple_choice',
        'options': i % 3 == 0
            ? null
            : ['Option A', 'Option B', 'Option C', 'Option D'],
        'correctAnswer': i % 3 == 0 ? 'Sample answer' : 'Option A',
        'points': 100 + (i % 3) * 50,
        'timeLimit': 30,
      });
    }
    return questions;
  }

  // ============================================================================
  // ANSWER SUBMISSION & PROCESSING
  // ============================================================================

  /// Submit answer from team member
  Future<void> submitTeamAnswer({
    required String battleId,
    required String userId,
    required int questionIndex,
    required String answer,
    required int answerTimeMs,
  }) async {
    try {
      final battleDoc = await _teamBattlesRef.doc(battleId).get();
      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final battleData = battleDoc.data() as Map<String, dynamic>;

      // Determine which team the user is on
      final team1Members = List<String>.from(battleData['team1Members'] ?? []);
      final team2Members = List<String>.from(battleData['team2Members'] ?? []);

      final isTeam1 = team1Members.contains(userId);
      final isTeam2 = team2Members.contains(userId);

      if (!isTeam1 && !isTeam2) {
        throw Exception('User not in battle');
      }

      // Store answer submission
      final answerDoc =
          _teamAnswersRef.doc('${battleId}_${questionIndex}_$userId');
      await answerDoc.set({
        'battleId': battleId,
        'userId': userId,
        'questionIndex': questionIndex,
        'answer': answer,
        'answerTimeMs': answerTimeMs,
        'submittedAt': FieldValue.serverTimestamp(),
      });

      // Update contribution tracking
      await _updateContribution(
          battleId, userId, questionIndex, answer, answerTimeMs);

      // Check if all team members have answered
      await _checkTeamAnswersComplete(battleId, questionIndex);

      Logger.info('Answer submitted: $battleId by $userId');
    } catch (e) {
      Logger.error('Failed to submit team answer: $e');
      rethrow;
    }
  }

  /// Update member contribution stats
  Future<void> _updateContribution(
    String battleId,
    String userId,
    int questionIndex,
    String answer,
    int answerTimeMs,
  ) async {
    final contributionDoc =
        await _teamContributionsRef.doc('${battleId}_$userId').get();

    if (!contributionDoc.exists) {
      Logger.error('Contribution doc not found for $userId');
      return;
    }

    final data = contributionDoc.data() as Map<String, dynamic>;

    // Get correct answer from battle
    final battleDoc = await _teamBattlesRef.doc(battleId).get();
    final battleData = battleDoc.data() as Map<String, dynamic>;
    final questions =
        List<Map<String, dynamic>>.from(battleData['questions'] ?? []);

    if (questionIndex >= questions.length) return;

    final correctAnswer = questions[questionIndex]['correctAnswer'];
    final isCorrect = answer == correctAnswer;
    final points = isCorrect ? (questions[questionIndex]['points'] ?? 100) : 0;

    // Update stats
    final questionsAnswered = (data['questionsAnswered'] ?? 0) + 1;
    final correctAnswers = (data['correctAnswers'] ?? 0) + (isCorrect ? 1 : 0);
    final incorrectAnswers =
        (data['incorrectAnswers'] ?? 0) + (isCorrect ? 0 : 1);
    final pointsEarned = (data['pointsEarned'] ?? 0) + points;
    final totalAnswerTime = (data['totalAnswerTime'] ?? 0) + answerTimeMs;
    final averageAnswerTime = totalAnswerTime / questionsAnswered;

    // Update fastest answer time
    final currentFastest = data['fastestAnswerTime'];
    final fastestAnswerTime = currentFastest == null
        ? answerTimeMs
        : (answerTimeMs < currentFastest ? answerTimeMs : currentFastest);

    final answersSubmitted = List.from(data['answersSubmitted'] ?? [])
      ..add({
        'questionIndex': questionIndex,
        'answer': answer,
        'isCorrect': isCorrect,
        'points': points,
        'answerTimeMs': answerTimeMs,
      });

    await _teamContributionsRef.doc('${battleId}_$userId').update({
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'pointsEarned': pointsEarned,
      'answersSubmitted': answersSubmitted,
      'fastestAnswerTime': fastestAnswerTime,
      'totalAnswerTime': totalAnswerTime,
      'averageAnswerTime': averageAnswerTime,
    });
  }

  /// Check if all team members have answered current question
  Future<void> _checkTeamAnswersComplete(
      String battleId, int questionIndex) async {
    try {
      final battleDoc = await _teamBattlesRef.doc(battleId).get();
      final battleData = battleDoc.data() as Map<String, dynamic>;

      final team1Members = List<String>.from(battleData['team1Members'] ?? []);
      final team2Members = List<String>.from(battleData['team2Members'] ?? []);

      // Check team 1 answers
      final team1Answers =
          await _getTeamAnswers(battleId, questionIndex, team1Members);
      final team1Complete = team1Answers.length == team1Members.length;

      // Check team 2 answers
      final team2Answers =
          await _getTeamAnswers(battleId, questionIndex, team2Members);
      final team2Complete = team2Answers.length == team2Members.length;

      // If both teams completed, select best answers and award points
      if (team1Complete && team2Complete) {
        await _processQuestionResults(
            battleId, questionIndex, team1Answers, team2Answers);
      }
    } catch (e) {
      Logger.error('Failed to check team answers: $e');
    }
  }

  /// Get all answers from team for a question
  Future<List<Map<String, dynamic>>> _getTeamAnswers(
    String battleId,
    int questionIndex,
    List<String> memberIds,
  ) async {
    final answers = <Map<String, dynamic>>[];

    for (final memberId in memberIds) {
      final answerDoc = await _teamAnswersRef
          .doc('${battleId}_${questionIndex}_$memberId')
          .get();

      if (answerDoc.exists) {
        final data = answerDoc.data() as Map<String, dynamic>;
        answers.add({
          'userId': memberId,
          'answer': data['answer'],
          'answerTimeMs': data['answerTimeMs'],
        });
      }
    }

    return answers;
  }

  /// Process question results and select best answer per team
  Future<void> _processQuestionResults(
    String battleId,
    int questionIndex,
    List<Map<String, dynamic>> team1Answers,
    List<Map<String, dynamic>> team2Answers,
  ) async {
    try {
      final battleDoc = await _teamBattlesRef.doc(battleId).get();
      final battleData = battleDoc.data() as Map<String, dynamic>;
      final questions =
          List<Map<String, dynamic>>.from(battleData['questions'] ?? []);

      if (questionIndex >= questions.length) return;

      final correctAnswer = questions[questionIndex]['correctAnswer'];
      final pointsPerQuestion = questions[questionIndex]['points'] ?? 100;

      // Select best answer for team 1 (fastest correct, or fastest if none correct)
      final team1BestAnswer = _selectBestAnswer(team1Answers, correctAnswer);
      final team1Points =
          team1BestAnswer != null && team1BestAnswer['answer'] == correctAnswer
              ? pointsPerQuestion
              : 0;

      // Select best answer for team 2
      final team2BestAnswer = _selectBestAnswer(team2Answers, correctAnswer);
      final team2Points =
          team2BestAnswer != null && team2BestAnswer['answer'] == correctAnswer
              ? pointsPerQuestion
              : 0;

      // Update battle scores
      final currentTeam1Score = battleData['team1Score'] ?? 0;
      final currentTeam2Score = battleData['team2Score'] ?? 0;

      await _teamBattlesRef.doc(battleId).update({
        'team1Score': currentTeam1Score + team1Points,
        'team2Score': currentTeam2Score + team2Points,
        'questionAnswers.$questionIndex': {
          'team1BestAnswer': team1BestAnswer,
          'team2BestAnswer': team2BestAnswer,
          'team1Points': team1Points,
          'team2Points': team2Points,
        },
      });

      // Check if battle is complete
      final totalQuestions = battleData['totalQuestions'] ?? questions.length;
      if (questionIndex + 1 >= totalQuestions) {
        await _completeBattle(battleId);
      } else {
        // Move to next question
        await _teamBattlesRef.doc(battleId).update({
          'currentQuestionIndex': questionIndex + 1,
        });
      }

      Logger.info('Question $questionIndex processed for battle $battleId');
    } catch (e) {
      Logger.error('Failed to process question results: $e');
      rethrow;
    }
  }

  /// Select best answer (fastest correct, or fastest if none correct)
  Map<String, dynamic>? _selectBestAnswer(
    List<Map<String, dynamic>> answers,
    String correctAnswer,
  ) {
    if (answers.isEmpty) return null;

    // Filter correct answers
    final correctAnswers =
        answers.where((a) => a['answer'] == correctAnswer).toList();

    // If any correct answers, return fastest
    if (correctAnswers.isNotEmpty) {
      correctAnswers.sort((a, b) =>
          (a['answerTimeMs'] as int).compareTo(b['answerTimeMs'] as int));
      return correctAnswers.first;
    }

    // Otherwise return fastest answer overall
    answers.sort((a, b) =>
        (a['answerTimeMs'] as int).compareTo(b['answerTimeMs'] as int));
    return answers.first;
  }

  // ============================================================================
  // BATTLE COMPLETION
  // ============================================================================

  /// Complete battle and update all services
  Future<void> _completeBattle(String battleId) async {
    try {
      final battleDoc = await _teamBattlesRef.doc(battleId).get();
      final battleData = battleDoc.data() as Map<String, dynamic>;

      final team1Id = battleData['team1Id'];
      final team2Id = battleData['team2Id'];
      final team1Score = battleData['team1Score'] ?? 0;
      final team2Score = battleData['team2Score'] ?? 0;

      // Determine winner
      String result1, result2;
      if (team1Score > team2Score) {
        result1 = 'win';
        result2 = 'loss';
      } else if (team2Score > team1Score) {
        result1 = 'loss';
        result2 = 'win';
      } else {
        result1 = result2 = 'draw';
      }

      // Calculate battle duration
      final startedAt = (battleData['startedAt'] as Timestamp?)?.toDate();
      final durationSeconds = startedAt != null
          ? DateTime.now().difference(startedAt).inSeconds
          : 0;

      // Get contributions for both teams
      final team1Contributions = await _getTeamContributions(
          battleId, List<String>.from(battleData['team1Members']));
      final team2Contributions = await _getTeamContributions(
          battleId, List<String>.from(battleData['team2Members']));

      // Determine MVPs
      final team1MVP = _determineMVP(team1Contributions);
      final team2MVP = _determineMVP(team2Contributions);

      // Update battle status
      await _teamBattlesRef.doc(battleId).update({
        'status': 'completed',
        'result': {
          'team1Result': result1,
          'team2Result': result2,
          'team1MVP': team1MVP,
          'team2MVP': team2MVP,
        },
        'endedAt': FieldValue.serverTimestamp(),
      });

      // Update ratings
      if (result1 == 'win') {
        await _ratingService.updateRatingsAfterBattle(
          winningTeamId: team1Id,
          losingTeamId: team2Id,
          winningTeamScore: team1Score,
          losingTeamScore: team2Score,
          battleId: battleId,
        );
      } else if (result2 == 'win') {
        await _ratingService.updateRatingsAfterBattle(
          winningTeamId: team2Id,
          losingTeamId: team1Id,
          winningTeamScore: team2Score,
          losingTeamScore: team1Score,
          battleId: battleId,
        );
      }

      // Update statistics
      await _statsService.recordMatchResult(
        teamId: team1Id,
        battleId: battleId,
        opponentTeamId: team2Id,
        result: result1,
        teamScore: team1Score,
        opponentScore: team2Score,
        subject: battleData['subject'],
        difficulty: battleData['difficulty'],
        durationSeconds: durationSeconds,
        contributions: team1Contributions,
        mvpUserId: team1MVP,
      );

      await _statsService.recordMatchResult(
        teamId: team2Id,
        battleId: battleId,
        opponentTeamId: team1Id,
        result: result2,
        teamScore: team2Score,
        opponentScore: team1Score,
        subject: battleData['subject'],
        difficulty: battleData['difficulty'],
        durationSeconds: durationSeconds,
        contributions: team2Contributions,
        mvpUserId: team2MVP,
      );

      // Update team statuses (permanent teams stay ready, temporary disband)
      await _teamService.updateTeamAfterBattle(
          teamId: team1Id, won: result1 == 'win');
      await _teamService.updateTeamAfterBattle(
          teamId: team2Id, won: result2 == 'win');

      Logger.info('Battle completed: $battleId');
    } catch (e) {
      Logger.error('Failed to complete battle: $e');
      rethrow;
    }
  }

  /// Get contributions for all team members
  Future<Map<String, MemberContribution>> _getTeamContributions(
    String battleId,
    List<String> memberIds,
  ) async {
    final contributions = <String, MemberContribution>{};

    for (final memberId in memberIds) {
      final doc =
          await _teamContributionsRef.doc('${battleId}_$memberId').get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        contributions[memberId] = MemberContribution(
          username: data['username'] ?? 'Unknown',
          questionsAnswered: data['questionsAnswered'] ?? 0,
          correctAnswers: data['correctAnswers'] ?? 0,
          pointsEarned: data['pointsEarned'] ?? 0,
          fastestAnswerTimeMs: data['fastestAnswerTime']?.toDouble(),
          averageAnswerTimeMs: data['averageAnswerTime']?.toDouble(),
        );
      }
    }

    return contributions;
  }

  /// Determine MVP (most points, then highest accuracy, then fastest)
  String? _determineMVP(Map<String, MemberContribution> contributions) {
    if (contributions.isEmpty) return null;

    final entries = contributions.entries.toList();

    entries.sort((a, b) {
      // First: Most points
      final pointsCompare =
          b.value.pointsEarned.compareTo(a.value.pointsEarned);
      if (pointsCompare != 0) return pointsCompare;

      // Second: Highest accuracy
      final aAccuracy = a.value.questionsAnswered > 0
          ? a.value.correctAnswers / a.value.questionsAnswered
          : 0.0;
      final bAccuracy = b.value.questionsAnswered > 0
          ? b.value.correctAnswers / b.value.questionsAnswered
          : 0.0;
      final accuracyCompare = bAccuracy.compareTo(aAccuracy);
      if (accuracyCompare != 0) return accuracyCompare;

      // Third: Fastest average answer time
      final aTime = a.value.averageAnswerTimeMs ?? double.infinity;
      final bTime = b.value.averageAnswerTimeMs ?? double.infinity;
      return aTime.compareTo(bTime);
    });

    return entries.first.key;
  }

  // ============================================================================
  // REAL-TIME STREAMING
  // ============================================================================

  /// Watch battle in real-time
  Stream<Map<String, dynamic>> watchBattle(String battleId) {
    return _teamBattlesRef.doc(battleId).snapshots().map((snapshot) {
      if (!snapshot.exists) return {};
      return snapshot.data() as Map<String, dynamic>;
    });
  }

  /// Watch team contributions in real-time
  Stream<Map<String, MemberContribution>> watchTeamContributions(
    String battleId,
    List<String> memberIds,
  ) {
    return Stream.periodic(const Duration(seconds: 1)).asyncMap((_) async {
      return await _getTeamContributions(battleId, memberIds);
    });
  }

  /// Clean up listeners
  void dispose() {
    for (final listener in _battleListeners.values) {
      listener.cancel();
    }
    _battleListeners.clear();
  }
}

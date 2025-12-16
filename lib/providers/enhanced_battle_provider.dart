import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart';
import '../models/study_material.dart';
import '../services/enhanced_battle_service.dart';
import '../services/study_materials_service.dart';
import '../services/practice_mode_service.dart';
import '../services/tournament_service.dart';
import '../services/spectator_service.dart';

class EnhancedBattleProvider extends ChangeNotifier {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final StudyMaterialsService _materialsService = StudyMaterialsService();
  // XPService and GradingService can be injected/used when needed; removed for analyzer cleanliness
  final PracticeModeService _practiceService = PracticeModeService();
  final TournamentService _tournamentService = TournamentService();
  final SpectatorService _spectatorService = SpectatorService();

  // State variables
  List<EnhancedBattle> _publicBattles = [];
  List<EnhancedBattle> _userBattles = [];
  List<StudyMaterial> _coveredMaterials = [];
  List<Tournament> _activeTournaments = [];
  List<Tournament> _userTournaments = [];
  List<PracticeSession> _practiceSessions = [];

  EnhancedBattle? _currentBattle;
  PracticeSession? _currentPracticeSession;
  Tournament? _currentTournament;

  bool _isLoading = false;
  String? _error;
  String? _currentUserId;
  bool _isInitialized = false;

  // Getters
  List<EnhancedBattle> get publicBattles => _publicBattles;
  List<EnhancedBattle> get userBattles => _userBattles;
  List<StudyMaterial> get coveredMaterials => _coveredMaterials;
  List<Tournament> get activeTournaments => _activeTournaments;
  List<Tournament> get userTournaments => _userTournaments;
  List<PracticeSession> get practiceSessions => _practiceSessions;

  EnhancedBattle? get currentBattle => _currentBattle;
  PracticeSession? get currentPracticeSession => _currentPracticeSession;
  Tournament? get currentTournament => _currentTournament;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get currentUserId => _currentUserId;

  // Initialize provider
  void initialize() {
    if (_isInitialized) return; // Prevent multiple initializations

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _currentUserId = user.uid;
      _isInitialized = true;
      _loadInitialData();
    }
  }

  Future<void> _loadInitialData() async {
    if (_currentUserId == null) return;

    _setLoading(true);
    try {
      await Future.wait([
        loadPublicBattles(),
        loadUserBattles(),
        loadCoveredMaterials(),
        loadActiveTournaments(),
        loadUserTournaments(),
        loadPracticeSessions(),
      ]);
    } catch (e) {
      _setError('Failed to load initial data: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Battle management
  Future<void> loadPublicBattles() async {
    try {
      _publicBattles = await _battleService.getPublicBattles();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load public battles: $e');
    }
  }

  Future<void> loadUserBattles() async {
    if (_currentUserId == null) return;

    try {
      _userBattles = await _battleService.getUserBattles(_currentUserId!);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load user battles: $e');
    }
  }

  Future<String?> createQuickBattle({
    required String name,
    required String documentText,
    required String subject,
    required int questionCount,
    required BattleDifficulty difficulty,
    required int timePerQuestion,
    required int maxPlayers,
    required BattleAccess access,
    required bool enableGrading,
    required List<BattleModifier> modifiers,
  }) async {
    _setLoading(true);
    try {
      final result = await _battleService.createQuickBattle(
        name: name,
        documentText: documentText,
        subject: subject,
        questionCount: questionCount,
        difficulty: difficulty,
        timePerQuestion: timePerQuestion,
        maxPlayers: maxPlayers,
        access: access,
        enableGrading: enableGrading,
        modifiers: modifiers,
      );

      if (result.isSuccess) {
        await loadPublicBattles();
        await loadUserBattles();
        return null; // Success - no error
      }

      return result.error; // Return error message if failed
    } catch (e) {
      _setError('Failed to create battle: $e');
      return 'Failed to create battle: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> createLibraryBattle({
    required String name,
    required List<String> materialIds,
    required int questionCount,
    required BattleDifficulty difficulty,
    required int timePerQuestion,
    required int maxPlayers,
    required BattleAccess access,
    required bool enableGrading,
    required List<BattleModifier> modifiers,
  }) async {
    _setLoading(true);
    try {
      final result = await _battleService.createLibraryBattle(
        name: name,
        materialIds: materialIds,
        questionCount: questionCount,
        difficulty: difficulty,
        timePerQuestion: timePerQuestion,
        maxPlayers: maxPlayers,
        access: access,
        enableGrading: enableGrading,
        modifiers: modifiers,
      );

      if (result.isSuccess) {
        await loadPublicBattles();
        await loadUserBattles();
        return null; // Success - no error
      }

      return result.error; // Return error message if failed
    } catch (e) {
      _setError('Failed to create battle: $e');
      return 'Failed to create battle: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> joinBattle(String battleId) async {
    _setLoading(true);
    try {
      final result = await _battleService.joinBattle(battleId);
      if (result == null) {
        await loadPublicBattles();
        await loadUserBattles();
      }
      return result;
    } catch (e) {
      _setError('Failed to join battle: $e');
      return 'Failed to join battle: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> joinBattleWithCode(String code) async {
    _setLoading(true);
    try {
      final result = await _battleService.joinBattleWithCode(code);
      if (result == null) {
        await loadPublicBattles();
        await loadUserBattles();
      }
      return result;
    } catch (e) {
      _setError('Failed to join battle with code: $e');
      return 'Failed to join battle with code: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> startBattle(String battleId) async {
    _setLoading(true);
    try {
      final result = await _battleService.startBattle(battleId);
      return result;
    } catch (e) {
      _setError('Failed to start battle: $e');
      return 'Failed to start battle: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> submitAnswer({
    required String battleId,
    required int questionIndex,
    required String answer,
    required int timeSpent,
  }) async {
    try {
      final result = await _battleService.submitAnswer(
        battleId: battleId,
        questionIndex: questionIndex,
        answer: answer,
        timeSpent: timeSpent,
      );
      return result;
    } catch (e) {
      _setError('Failed to submit answer: $e');
      return 'Failed to submit answer: $e';
    }
  }

  Future<String?> completeBattle(String battleId) async {
    _setLoading(true);
    try {
      final result = await _battleService.completeBattle(battleId);
      if (result == null) {
        await loadUserBattles();
      }
      return result;
    } catch (e) {
      _setError('Failed to complete battle: $e');
      return 'Failed to complete battle: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> sendChatMessage({
    required String battleId,
    required String message,
  }) async {
    try {
      return await _battleService.sendChatMessage(
        battleId: battleId,
        message: message,
      );
    } catch (e) {
      _setError('Failed to send message: $e');
      return 'Failed to send message: $e';
    }
  }

  // Study materials management
  Future<void> loadCoveredMaterials() async {
    try {
      _coveredMaterials = await _materialsService.getCoveredMaterials();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load covered materials: $e');
    }
  }

  Future<String?> uploadMaterial({
    required File file,
    required String name,
    required String subject,
    String? chapter,
    String? topic,
    String? description,
  }) async {
    _setLoading(true);
    try {
      final result = await _materialsService.uploadMaterial(
        file: file,
        name: name,
        subject: subject,
        chapter: chapter,
        topic: topic,
        description: description,
      );

      if (result == null) {
        await loadCoveredMaterials();
      }

      return result;
    } catch (e) {
      _setError('Failed to upload material: $e');
      return 'Failed to upload material: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> markAsCovered(String materialId) async {
    _setLoading(true);
    try {
      final result = await _materialsService.markAsCovered(materialId);
      if (result == null) {
        await loadCoveredMaterials();
      }
      return result;
    } catch (e) {
      _setError('Failed to mark as covered: $e');
      return 'Failed to mark as covered: $e';
    } finally {
      _setLoading(false);
    }
  }

  // Practice mode management
  Future<void> loadPracticeSessions() async {
    try {
      _practiceSessions = await _practiceService.getUserPracticeSessions();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load practice sessions: $e');
    }
  }

  Future<String?> createPracticeSession({
    required List<String> materialIds,
    required int questionCount,
    required BattleDifficulty difficulty,
    required bool isTimed,
    required int? timeLimit,
    required bool showHints,
    required bool showExplanations,
  }) async {
    _setLoading(true);
    try {
      _currentPracticeSession = await _practiceService.createPracticeSession(
        materialIds: materialIds,
        questionCount: questionCount,
        difficulty: difficulty,
        isTimed: isTimed,
        timeLimit: timeLimit,
        showHints: showHints,
        showExplanations: showExplanations,
      );

      await loadPracticeSessions();
      notifyListeners();
      return null;
    } catch (e) {
      _setError('Failed to create practice session: $e');
      return 'Failed to create practice session: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> submitPracticeAnswer({
    required String sessionId,
    required String answer,
    required int timeSpent,
  }) async {
    try {
      final result = await _practiceService.submitAnswer(
        sessionId: sessionId,
        answer: answer,
        timeSpent: timeSpent,
      );
      return result;
    } catch (e) {
      _setError('Failed to submit practice answer: $e');
      return 'Failed to submit practice answer: $e';
    }
  }

  Future<PracticeResult?> completePracticeSession(String sessionId) async {
    _setLoading(true);
    try {
      final result = await _practiceService.completeSession(sessionId);
      await loadPracticeSessions();
      notifyListeners();
      return result;
    } catch (e) {
      _setError('Failed to complete practice session: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Tournament management
  Future<void> loadActiveTournaments() async {
    try {
      _activeTournaments = await _tournamentService.getActiveTournaments();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load active tournaments: $e');
    }
  }

  Future<void> loadUserTournaments() async {
    if (_currentUserId == null) return;

    try {
      _userTournaments =
          await _tournamentService.getUserTournaments(_currentUserId!);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load user tournaments: $e');
    }
  }

  Future<String?> createTournament({
    required String name,
    required String description,
    required TournamentType type,
    required int maxParticipants,
    required List<String> materialIds,
    required int questionsPerMatch,
    required BattleDifficulty difficulty,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, dynamic> prizes,
  }) async {
    _setLoading(true);
    try {
      final result = await _tournamentService.createTournament(
        name: name,
        description: description,
        type: type,
        maxParticipants: maxParticipants,
        materialIds: materialIds,
        questionsPerMatch: questionsPerMatch,
        difficulty: difficulty,
        startDate: startDate,
        endDate: endDate,
        prizes: prizes,
      );

      if (result == null) {
        await loadActiveTournaments();
        await loadUserTournaments();
      }

      return result;
    } catch (e) {
      _setError('Failed to create tournament: $e');
      return 'Failed to create tournament: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> joinTournament(String tournamentId) async {
    _setLoading(true);
    try {
      final result = await _tournamentService.joinTournament(tournamentId);
      if (result == null) {
        await loadActiveTournaments();
        await loadUserTournaments();
      }
      return result;
    } catch (e) {
      _setError('Failed to join tournament: $e');
      return 'Failed to join tournament: $e';
    } finally {
      _setLoading(false);
    }
  }

  // Spectator mode management
  Future<String?> joinAsSpectator(String battleId) async {
    _setLoading(true);
    try {
      final result = await _spectatorService.joinAsSpectator(battleId);
      return result;
    } catch (e) {
      _setError('Failed to join as spectator: $e');
      return 'Failed to join as spectator: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> sendSpectatorMessage({
    required String battleId,
    required String message,
  }) async {
    try {
      return await _spectatorService.sendSpectatorMessage(
        battleId: battleId,
        message: message,
      );
    } catch (e) {
      _setError('Failed to send spectator message: $e');
      return 'Failed to send spectator message: $e';
    }
  }

  // Stream methods for real-time updates
  Stream<EnhancedBattle> watchBattle(String battleId) {
    return _battleService.watchBattle(battleId);
  }

  Stream<List<BattleMessage>> watchBattleChat(String battleId) {
    return _battleService.watchBattleChat(battleId);
  }

  Stream<PracticeSession?> watchPracticeSession(String sessionId) {
    return _practiceService.watchPracticeSession(sessionId);
  }

  Stream<Tournament> watchTournament(String tournamentId) {
    return _tournamentService.watchTournament(tournamentId);
  }

  Stream<BattleSpectatorData> watchBattleAsSpectator(String battleId) {
    return _spectatorService.watchBattleAsSpectator(battleId);
  }

  Stream<List<SpectatorMessage>> watchSpectatorChat(String battleId) {
    return _spectatorService.watchSpectatorChat(battleId);
  }

  // ============================================================================
  // ⭐ A+ ELO RATING & MATCHMAKING METHODS
  // ============================================================================

  /// Get current user's ELO rating data
  Future<Map<String, dynamic>> getMyEloData() async {
    if (_currentUserId == null) return {};
    return await _battleService.getUserEloData(_currentUserId!);
  }

  /// Get ELO data for any user
  Future<Map<String, dynamic>> getUserEloData(String userId) async {
    return await _battleService.getUserEloData(userId);
  }

  /// Get global ELO leaderboard
  Future<List<Map<String, dynamic>>> getEloLeaderboard({
    int limit = 100,
    String? league,
  }) async {
    return await _battleService.getEloLeaderboard(limit: limit, league: league);
  }

  /// Find opponents with similar ELO for matchmaking
  Future<List<Map<String, dynamic>>> findMatchmakingOpponents({
    int ratingRange = 200,
    int limit = 10,
  }) async {
    if (_currentUserId == null) return [];
    return await _battleService.findMatchmakingOpponents(
      userId: _currentUserId!,
      ratingRange: ratingRange,
      limit: limit,
    );
  }

  /// Create a rematch from a previous battle
  Future<String?> createRematch(String originalBattleId) async {
    _setLoading(true);
    try {
      final result = await _battleService.createRematch(originalBattleId);
      if (result.isSuccess) {
        await loadPublicBattles();
        await loadUserBattles();
        return result.battleId;
      }
      return null;
    } catch (e) {
      _setError('Failed to create rematch: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Get active weekly challenges
  Future<List<Map<String, dynamic>>> getWeeklyChallenges() async {
    return await _battleService.getWeeklyChallenges();
  }

  /// Join a weekly challenge
  Future<String?> joinWeeklyChallenge(String challengeId) async {
    _setLoading(true);
    try {
      final result = await _battleService.joinWeeklyChallenge(challengeId);
      return result;
    } catch (e) {
      _setError('Failed to join weekly challenge: $e');
      return 'Failed to join weekly challenge: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Get league color for display
  static int getLeagueColor(String league) {
    return EnhancedBattleService.getLeagueColor(league);
  }

  // ============================================================================
  // END A+ ELO & MATCHMAKING
  // ============================================================================

  // Utility methods
  void setCurrentBattle(EnhancedBattle? battle) {
    _currentBattle = battle;
    notifyListeners();
  }

  void setCurrentPracticeSession(PracticeSession? session) {
    _currentPracticeSession = session;
    notifyListeners();
  }

  void setCurrentTournament(Tournament? tournament) {
    _currentTournament = tournament;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _battleService.dispose();
    _spectatorService.dispose();
    super.dispose();
  }
}

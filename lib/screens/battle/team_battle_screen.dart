import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/enhanced_battle.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/battle_service.dart' as battle_svc;
import '../../widgets/battle/question_flashcard.dart';
import '../../widgets/battle/essay_flashcard.dart';
import 'enhanced_battle_results_screen.dart';

/// Team Battle Screen - Shows team battles with team member info and collaboration
class TeamBattleScreen extends StatefulWidget {
  const TeamBattleScreen({
    super.key,
    required this.battleId,
  });

  final String battleId;

  @override
  State<TeamBattleScreen> createState() => _TeamBattleScreenState();
}

class _TeamBattleScreenState extends State<TeamBattleScreen>
    with TickerProviderStateMixin {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final battle_svc.BattleService _performanceService =
      battle_svc.BattleService();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  EnhancedBattle? _battle;
  int _currentQuestionIndex = 0;
  String? _selectedAnswer;
  bool _isAnswered = false;
  int _timeRemaining = 30;
  Timer? _timer;

  // Team battle specific - Split participants in half for teams
  List<BattleParticipant> _teamA = [];
  List<BattleParticipant> _teamB = [];
  bool _isTeamA = true;
  int _teamAScore = 0;
  int _teamBScore = 0;

  // Animations
  late AnimationController _celebrationController;
  late AnimationController _pulseController;
  late Animation<double> _celebrationAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadBattle();
  }

  void _initAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _celebrationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _celebrationController, curve: Curves.elasticOut),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _celebrationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadBattle() async {
    _battleService.watchBattle(widget.battleId).listen((battle) {
      if (!mounted) return;
      setState(() {
        _battle = battle;
        _updateTeamData();
        if (battle.status == BattleStatus.completed) {
          _navigateToResults();
        }
      });
      if (_timer == null) {
        _startTimer();
      }
    });
  }

  void _updateTeamData() {
    if (_battle == null || _currentUserId == null) return;

    // Split participants into two teams (first half vs second half)
    final participants = _battle!.participants.toList();
    final midPoint = (participants.length / 2).ceil();

    _teamA = participants.take(midPoint).toList();
    _teamB = participants.skip(midPoint).toList();

    // Check which team current user is on
    _isTeamA = _teamA.any((p) => p.userId == _currentUserId);

    // Calculate team scores
    _teamAScore = _teamA.fold(0, (sum, p) => sum + p.score);
    _teamBScore = _teamB.fold(0, (sum, p) => sum + p.score);
  }

  void _startTimer() {
    _timeRemaining = _battle?.questions[_currentQuestionIndex].timeLimit ?? 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_timeRemaining > 0) {
          _timeRemaining--;
        } else {
          _handleTimeout();
        }
      });
    });
  }

  void _handleTimeout() {
    if (_isAnswered) return;
    _submitAnswer('');
  }

  Future<void> _submitAnswer(String answer) async {
    if (_isAnswered || _battle == null) return;

    setState(() {
      _isAnswered = true;
      _selectedAnswer = answer;
    });

    try {
      final question = _battle!.questions[_currentQuestionIndex];
      final isCorrect = answer == question.correctAnswer;

      // Calculate response time (how long it took to answer)
      final timePerQuestion = _battle!.timePerQuestion;
      final responseTime = timePerQuestion - _timeRemaining;

      // Update performance metrics using battle_service's performance tracking
      await _performanceService.updatePerformanceMetrics(
        battleId: widget.battleId,
        userId: _currentUserId!,
        isCorrect: isCorrect,
        responseTime: responseTime,
      );

      if (isCorrect) {
        _celebrationController.forward(from: 0.0);
      }

      // Wait before moving to next question
      await Future.delayed(const Duration(seconds: 2));

      if (_currentQuestionIndex < _battle!.questions.length - 1) {
        setState(() {
          _currentQuestionIndex++;
          _isAnswered = false;
          _selectedAnswer = null;
        });
        _startTimer();
      } else {
        // Battle complete
        await _battleService.completeBattle(widget.battleId);
      }
    } catch (e) {
      debugPrint('Error submitting answer: $e');
    }
  }

  void _navigateToResults() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => EnhancedBattleResultsScreen(
          battleId: widget.battleId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_battle == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.deepPurple.shade900,
                Colors.purple.shade700,
              ],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.deepPurple.shade900,
              Colors.purple.shade700,
              Colors.pink.shade600,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Team Battle Header
              _buildTeamHeader(),

              // Team Members Display
              _buildTeamMembersRow(),

              // Question Display
              Expanded(
                child: _buildQuestionContent(),
              ),

              // MVP Tracker
              _buildMVPTracker(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          // Team A Score
          Expanded(
            child: _buildTeamScoreCard(
              score: _teamAScore,
              teamName: _isTeamA ? 'Your Team (A)' : 'Team A',
              color: Colors.green,
              isMyTeam: _isTeamA,
            ),
          ),

          // VS Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.5), width: 2),
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Team B Score
          Expanded(
            child: _buildTeamScoreCard(
              score: _teamBScore,
              teamName: !_isTeamA ? 'Your Team (B)' : 'Team B',
              color: Colors.red,
              isMyTeam: !_isTeamA,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamScoreCard({
    required int score,
    required String teamName,
    required Color color,
    required bool isMyTeam,
  }) {
    final opponentScore = isMyTeam
        ? (_isTeamA ? _teamBScore : _teamAScore)
        : (_isTeamA ? _teamAScore : _teamBScore);

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale:
              isMyTeam && score > opponentScore ? _pulseAnimation.value : 1.0,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.3),
                  color.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: color.withValues(alpha: 0.5),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Text(
                  teamName,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  score.toString(),
                  style: TextStyle(
                    color: color,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTeamMembersRow() {
    final myTeam = _isTeamA ? _teamA : _teamB;
    final opponentTeam = _isTeamA ? _teamB : _teamA;

    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          // My Team Members
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 20),
              itemCount: myTeam.length,
              itemBuilder: (context, index) {
                return _buildTeamMemberAvatar(
                  myTeam[index],
                  isMyTeam: true,
                );
              },
            ),
          ),

          // Separator
          Container(
            width: 2,
            height: 60,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.1),
                  Colors.white.withValues(alpha: 0.5),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),

          // Opponent Team Members
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 20),
              itemCount: opponentTeam.length,
              reverse: true,
              itemBuilder: (context, index) {
                return _buildTeamMemberAvatar(
                  opponentTeam[index],
                  isMyTeam: false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamMemberAvatar(BattleParticipant member,
      {required bool isMyTeam}) {
    final isCurrentUser = member.userId == _currentUserId;
    final hasAnswered = _isAnswered && isCurrentUser;

    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Column(
        children: [
          Stack(
            children: [
              // Avatar
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isMyTeam ? Colors.green : Colors.red,
                    width: isCurrentUser ? 3 : 2,
                  ),
                  gradient: LinearGradient(
                    colors: [
                      (isMyTeam ? Colors.green : Colors.red)
                          .withValues(alpha: 0.3),
                      (isMyTeam ? Colors.green : Colors.red)
                          .withValues(alpha: 0.1),
                    ],
                  ),
                ),
                child: member.avatarUrl != null
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: member.avatarUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              const CircularProgressIndicator(),
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.person, color: Colors.white),
                        ),
                      )
                    : const Icon(Icons.person, color: Colors.white, size: 28),
              ),

              // Answer status indicator
              if (hasAnswered)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _selectedAnswer ==
                              _battle!.questions[_currentQuestionIndex]
                                  .correctAnswer
                          ? Colors.green
                          : Colors.red,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      _selectedAnswer ==
                              _battle!.questions[_currentQuestionIndex]
                                  .correctAnswer
                          ? Icons.check
                          : Icons.close,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          // Member score
          Text(
            member.score.toString(),
            style: TextStyle(
              color: isMyTeam ? Colors.green : Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionContent() {
    if (_currentQuestionIndex >= _battle!.questions.length) {
      return const Center(
        child: Text(
          'Battle Complete!',
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      );
    }

    final question = _battle!.questions[_currentQuestionIndex];

    // Check if essay question
    final isEssay = question.questionType == 'essay' ||
        (question.metadata?['questionType'] == 'essay');

    if (isEssay) {
      return EssayFlashcard(
        question: question,
        questionNumber: _currentQuestionIndex + 1,
        totalQuestions: _battle!.questions.length,
        timeRemaining: Duration(seconds: _timeRemaining),
        onAnswerSubmitted: _submitAnswer,
        isAnswered: _isAnswered,
        submittedAnswer: _selectedAnswer,
        showResults: _isAnswered,
      );
    }

    return QuestionFlashcard(
      question: question,
      questionNumber: _currentQuestionIndex + 1,
      totalQuestions: _battle!.questions.length,
      timeRemaining: Duration(seconds: _timeRemaining),
      onAnswerSelected: _submitAnswer,
      isAnswered: _isAnswered,
      selectedAnswer: _selectedAnswer,
      showCorrectAnswer: _isAnswered,
    );
  }

  Widget _buildMVPTracker() {
    if (_battle == null || _battle!.participants.isEmpty) {
      return const SizedBox.shrink();
    }

    // Find MVP (highest scorer from all participants)
    final allParticipants = _battle!.participants.toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    if (allParticipants.isEmpty) return const SizedBox.shrink();

    final topPlayer = allParticipants.first;
    final myTeam = _isTeamA ? _teamA : _teamB;
    final isMyTeamMVP = myTeam.any((p) => p.userId == topPlayer.userId);

    return AnimatedBuilder(
      animation: _celebrationAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.amber.withValues(alpha: 0.3),
                Colors.orange.withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.amber.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.emoji_events,
                color: Colors.amber.shade400,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Current MVP',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      topPlayer.username,
                      style: TextStyle(
                        color: isMyTeamMVP ? Colors.green : Colors.red,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${topPlayer.score} pts',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/enhanced_battle.dart';
import '../../services/enhanced_battle_service.dart';
import '../../widgets/battle/flashcard_deck.dart';
import 'enhanced_battle_results_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
// Real-time gameplay widgets
import '../../widgets/battle/connection_indicator.dart';
import '../../widgets/battle/reconnection_overlay.dart';
import '../../widgets/battle/reaction_button.dart';

class EnhancedBattleFlashcardScreen extends StatefulWidget {
  const EnhancedBattleFlashcardScreen({
    super.key,
    required this.battleId,
  });
  final String battleId;

  @override
  State<EnhancedBattleFlashcardScreen> createState() =>
      _EnhancedBattleFlashcardScreenState();
}

class _EnhancedBattleFlashcardScreenState
    extends State<EnhancedBattleFlashcardScreen> with TickerProviderStateMixin {
  EnhancedBattle? battle;
  String? _selectedAnswer;
  bool _hasSubmitted = false;
  Timer? _battleTimer;
  int _timeRemaining = 0;

  late AnimationController _scoreAnimationController;
  late Animation<double> _scoreAnimation;

  // Real-time gameplay state
  Timer? _heartbeatTimer;
  ConnectionStatus _myConnectionStatus = ConnectionStatus.online;
  int _reconnectAttempts = 0;
  // ignore: unused_field
  bool _isReconnecting = false;
  final EnhancedBattleService _battleService = EnhancedBattleService();

  @override
  void initState() {
    super.initState();

    _scoreAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _scoreAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scoreAnimationController,
      curve: Curves.elasticOut,
    ));

    _loadBattle();
    _startConnectionMonitoring();
  }

  @override
  void dispose() {
    _battleTimer?.cancel();
    _heartbeatTimer?.cancel();
    _scoreAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadBattle() async {
    try {
      final battleService = EnhancedBattleService();
      // Use watchBattle stream instead of a one-time get
      battleService.watchBattle(widget.battleId).listen((loadedBattle) {
        if (!mounted) return;
        setState(() {
          battle = loadedBattle;
          _timeRemaining = battle?.timePerQuestion ?? 120;
        });
        if (battle != null && _battleTimer == null) {
          _startBattleTimer();
        }
        if (loadedBattle.status == BattleStatus.completed) {
          _handleBattleCompleted();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading battle: $e')),
        );
      }
    }
  }

  void _startBattleTimer() {
    _battleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _timeRemaining--;
          if (_timeRemaining <= 0) {
            _timeRemaining = 0;
            timer.cancel();
            _handleTimeUp();
          }
        });
      }
    });
  }

  // Real-time updates handled via watchBattle in _loadBattle

  void _handleTimeUp() {
    if (!_hasSubmitted && _selectedAnswer != null) {
      _submitAnswer(_selectedAnswer!);
    } else if (!_hasSubmitted) {
      _submitAnswer(''); // Submit empty answer if no selection
    }
  }

  void _submitAnswer(String answer) {
    if (_hasSubmitted) return;

    setState(() {
      _hasSubmitted = true;
    });

    final battleService = EnhancedBattleService();
    if (battle != null) {
      battleService
          .submitAnswer(
        battleId: battle!.id,
        questionIndex: battle!.currentQuestionIndex,
        answer: answer,
        timeSpent: (battle!.timePerQuestion - _timeRemaining),
      )
          .then((result) {
        if (result != null) {
          _scoreAnimationController.forward();
        }
      });
    }
  }

  void _handleBattleCompleted() {
    _battleTimer?.cancel();
    _heartbeatTimer?.cancel();

    // Navigate to results screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => EnhancedBattleResultsScreen(
            battleId: widget.battleId,
          ),
        ),
      );
    });
  }

  // Real-time gameplay methods
  void _startConnectionMonitoring() {
    // Set initial status as online
    _battleService.updateConnectionStatus(
      battleId: widget.battleId,
      status: ConnectionStatus.online,
    );

    // Start heartbeat timer (update every 10 seconds)
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted && battle != null) {
        _battleService.updateLastSeen(widget.battleId);
      }
    });
  }

  void _handleReaction(String emoji) {
    if (battle == null) return;

    // Send reaction to Firestore
    _battleService.sendReaction(
      battleId: widget.battleId,
      reaction: emoji,
    );

    // Auto-clear after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && mounted) {
        _battleService.clearReaction(
          battleId: widget.battleId,
          userId: user.uid,
        );
      }
    });
  }

  Future<void> _attemptReconnection() async {
    setState(() {
      _isReconnecting = true;
      _reconnectAttempts++;
      _myConnectionStatus = ConnectionStatus.reconnecting;
    });

    try {
      // Update status to reconnecting
      await _battleService.updateConnectionStatus(
        battleId: widget.battleId,
        status: ConnectionStatus.reconnecting,
      );

      // Simulate reconnection attempt (check if we can reach Firestore)
      await _battleService.updateLastSeen(widget.battleId);

      // Success! Update to online
      await _battleService.updateConnectionStatus(
        battleId: widget.battleId,
        status: ConnectionStatus.online,
      );

      if (mounted) {
        setState(() {
          _myConnectionStatus = ConnectionStatus.online;
          _isReconnecting = false;
          _reconnectAttempts = 0;
        });
      }
    } catch (e) {
      // Reconnection failed
      if (mounted) {
        setState(() {
          _myConnectionStatus = ConnectionStatus.offline;
          _isReconnecting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (battle == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Battle: ${battle!.name}',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${_timeRemaining}s',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient:
                  gradientProvider.getGradientForType(GradientType.battle),
            ),
            child: Column(
              children: [
                _buildBattleInfo(),
                Expanded(
                  child: _buildQuestionArea(),
                ),
                _buildLeaderboard(),
                // Reaction buttons
                if (battle!.status == BattleStatus.active)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: ReactionButtonRow(
                      onReaction: _handleReaction,
                    ),
                  ),
              ],
            ),
          ),
          // Reconnection overlay
          if (_myConnectionStatus == ConnectionStatus.offline)
            ReconnectionOverlay(
              onReconnect: _attemptReconnection,
              attemptCount: _reconnectAttempts,
            ),
          // Compact reconnection indicator
          if (_myConnectionStatus == ConnectionStatus.reconnecting)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: CompactReconnectionIndicator(
                attemptCount: _reconnectAttempts,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBattleInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.deepPurple,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                battle!.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${battle!.participants.length} players',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Question ${battle!.currentQuestionIndex + 1}/${battle!.questionCount}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionArea() {
    if (battle!.questions.isEmpty) {
      return const Center(
        child: Text('No questions available'),
      );
    }

    return FlashcardDeck(
      questions: battle!.questions,
      timePerQuestion: Duration(seconds: battle!.timePerQuestion),
      onAnswerSubmitted: (ans, _) => _submitAnswer(ans),
      onDeckCompleted: _handleBattleCompleted,
      showExplanations: true,
      allowFlip: true,
    );
  }

  Widget _buildLeaderboard() {
    if (battle!.participants.isEmpty) {
      return const SizedBox.shrink();
    }

    // Sort participants by score
    final sortedParticipants =
        List<BattleParticipant>.from(battle!.participants);
    sortedParticipants.sort((a, b) => b.score.compareTo(a.score));

    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Leaderboard',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sortedParticipants.length,
              itemBuilder: (context, index) {
                final participant = sortedParticipants[index];
                final rank = index + 1;

                return Container(
                  width: 80,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      // Rank Badge
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _getRankColor(rank),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            rank.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Avatar with connection indicator and reaction
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.grey.shade100,
                            backgroundImage: participant.avatarUrl != null
                                ? CachedNetworkImageProvider(
                                    participant.avatarUrl!)
                                : null,
                            child: participant.avatarUrl == null
                                ? Text(
                                    participant.username.isNotEmpty
                                        ? participant.username[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepPurple,
                                    ),
                                  )
                                : null,
                          ),
                          // Connection indicator
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: ConnectionIndicator(
                              status: participant.connectionStatus,
                              size: 10,
                            ),
                          ),
                          // Reaction display
                          if (participant.hasRecentReaction)
                            PlayerReactionDisplay(
                              reaction: participant.currentReaction!,
                              timestamp: participant.reactionTimestamp!,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Username
                      Text(
                        participant.username,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Score
                      AnimatedBuilder(
                        animation: _scoreAnimation,
                        builder: (context, child) {
                          return Text(
                            '${participant.score}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey[400]!;
      case 3:
        return Colors.brown[400]!;
      default:
        return Colors.grey[600]!;
    }
  }
}

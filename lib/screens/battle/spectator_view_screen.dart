import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/enhanced_battle.dart';
import '../../services/spectator_service.dart';
import '../../services/websocket_service.dart';
import '../../services/sound_service.dart';
import '../../services/haptic_feedback_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

/// Spectator View Screen
/// Real-time battle viewing with WebSocket updates, live stats, and chat
class SpectatorViewScreen extends StatefulWidget {
  final String battleId;

  const SpectatorViewScreen({
    super.key,
    required this.battleId,
  });

  @override
  State<SpectatorViewScreen> createState() => _SpectatorViewScreenState();
}

class _SpectatorViewScreenState extends State<SpectatorViewScreen>
    with TickerProviderStateMixin {
  final SpectatorService _spectatorService = SpectatorService();
  final WebSocketService _wsService = WebSocketService();
  final SoundService _soundService = SoundService();
  final HapticFeedbackService _hapticService = HapticFeedbackService();
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  StreamSubscription? _battleSubscription;
  StreamSubscription? _wsSubscription;

  BattleSpectatorData? _battleData;
  bool _isLoading = true;
  String? _error;

  late AnimationController _scoreAnimationController;
  late AnimationController _questionTransitionController;
  late Animation<double> _scoreAnimation;
  late Animation<Offset> _questionSlideAnimation;

  int _previousQuestionIndex = 0;
  Map<String, int> _previousScores = {};

  bool _showChat = false;
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startSpectating();
    _logAnalytics();
  }

  void _initializeAnimations() {
    _scoreAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _questionTransitionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scoreAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _scoreAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    _questionSlideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _questionTransitionController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  Future<void> _startSpectating() async {
    try {
      // Subscribe to battle updates via Firestore
      _battleSubscription =
          _spectatorService.watchBattleAsSpectator(widget.battleId).listen(
        _onBattleUpdate,
        onError: (error) {
          Logger.error('Battle subscription error: $error');
          setState(() {
            _error = 'Failed to watch battle: $error';
            _isLoading = false;
          });
        },
      );

      // Subscribe to WebSocket updates for real-time events
      await _wsService.initialize();
      _wsSubscription = _wsService.battleStream.listen(_onWebSocketUpdate);

      // Subscribe to specific battle channel
      await _wsService.sendMessage(WebSocketMessage(
        type: 'subscribe_battle',
        data: {'battleId': widget.battleId},
        timestamp: DateTime.now(),
      ));
    } catch (e) {
      Logger.error('Error starting spectator mode: $e');
      setState(() {
        _error = 'Failed to start spectating: $e';
        _isLoading = false;
      });
    }
  }

  void _onBattleUpdate(BattleSpectatorData data) {
    if (!mounted) return;

    final previousData = _battleData;

    setState(() {
      _battleData = data;
      _isLoading = false;
      _error = null;
    });

    // Detect changes and trigger animations
    if (previousData != null) {
      _detectAndAnimateChanges(previousData, data);
    }
  }

  void _onWebSocketUpdate(BattleUpdate update) {
    if (update.battleId != widget.battleId) return;

    switch (update.type) {
      case 'answer_submitted':
        _onAnswerSubmitted(update.data);
        break;
      case 'question_changed':
        _onQuestionChanged(update.data);
        break;
      case 'battle_ended':
        _onBattleEnded(update.data);
        break;
      case 'spectator_joined':
        _onSpectatorJoined(update.data);
        break;
    }
  }

  void _detectAndAnimateChanges(
      BattleSpectatorData previous, BattleSpectatorData current) {
    // Animate score changes
    for (final participant in current.battle.participants) {
      final prevScore = _previousScores[participant.userId] ?? 0;
      final currentScore = participant.score;

      if (currentScore != prevScore) {
        _animateScoreChange(participant.userId, prevScore, currentScore);
        _previousScores[participant.userId] = currentScore;
      }
    }

    // Animate question changes
    if (current.battle.currentQuestionIndex != _previousQuestionIndex) {
      _animateQuestionTransition();
      _previousQuestionIndex = current.battle.currentQuestionIndex;
    }
  }

  void _animateScoreChange(String userId, int oldScore, int newScore) {
    _scoreAnimationController.forward(from: 0.0);
    _soundService.playSound('achievement');
    _hapticService.mediumImpact();
  }

  void _animateQuestionTransition() {
    _questionTransitionController.forward(from: 0.0);
    _soundService.playSound('notification');
    _hapticService.lightImpact();
  }

  void _onAnswerSubmitted(Map<String, dynamic> data) {
    _soundService.playButtonTap();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${data['username']} answered!'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.primaryColor,
        ),
      );
    }
  }

  void _onQuestionChanged(Map<String, dynamic> data) {
    _animateQuestionTransition();
  }

  void _onBattleEnded(Map<String, dynamic> data) {
    _soundService.playLevelUp();
    _hapticService.success();

    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Battle Ended!'),
          content: Text('Winner: ${data['winner']}'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // Return to feed
              },
              child: const Text('Back to Feed'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Navigate to battle replay screen
                Navigator.pushNamed(
                  context,
                  AppRouter.battleReplayRoute,
                  arguments: {'battleId': widget.battleId},
                );
                Logger.info(
                    'Navigating to replay for battle ${widget.battleId}');
                FirebaseAnalytics.instance.logEvent(
                  name: 'battle_replay_viewed',
                  parameters: {'battle_id': widget.battleId},
                );
              },
              child: const Text('Watch Replay'),
            ),
          ],
        ),
      );
    }
  }

  void _onSpectatorJoined(Map<String, dynamic> data) {
    // Silent update, just update UI
  }

  @override
  void dispose() {
    _battleSubscription?.cancel();
    _wsSubscription?.cancel();
    _scoreAnimationController.dispose();
    _questionTransitionController.dispose();
    _chatController.dispose();
    _chatScrollController.dispose();

    // Unsubscribe from battle channel
    _wsService.sendMessage(WebSocketMessage(
      type: 'unsubscribe_battle',
      data: {'battleId': widget.battleId},
      timestamp: DateTime.now(),
    ));

    // Leave spectator mode
    _spectatorService.leaveSpectator(widget.battleId);

    super.dispose();
  }

  Future<void> _logAnalytics() async {
    await _analytics.logEvent(
      name: 'spectate_battle',
      parameters: {
        'battle_id': widget.battleId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_error != null) {
      return _buildErrorState();
    }

    if (_battleData == null) {
      return _buildErrorState();
    }

    return Stack(
      children: [
        // 🎨 Onboarding-style gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.15),
                theme.colorScheme.secondary.withValues(alpha: 0.12),
                theme.colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              _buildMainContent(),
              if (_showChat) _buildChatOverlay(),
              _buildTopBar(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // 🎨 Onboarding-style gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.15),
                theme.colorScheme.secondary.withValues(alpha: 0.12),
                theme.colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
                const SizedBox(height: 24),
                Text(
                  'Connecting to battle...',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // 🎨 Onboarding-style gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.15),
                theme.colorScheme.secondary.withValues(alpha: 0.12),
                theme.colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _error ?? 'Failed to load battle',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    ),
                    child: const Text('Back to Feed'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent() {
    final battle = _battleData!.battle;
    final currentQuestion = battle.questions.isNotEmpty &&
            battle.currentQuestionIndex < battle.questions.length
        ? battle.questions[battle.currentQuestionIndex]
        : null;

    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 60), // Space for top bar

          // Live indicator
          _buildLiveIndicator(),

          const SizedBox(height: 16),

          // Participants header
          _buildParticipantsHeader(),

          const SizedBox(height: 24),

          // Current question
          if (currentQuestion != null)
            Expanded(
              child: SlideTransition(
                position: _questionSlideAnimation,
                child: _buildQuestionCard(currentQuestion),
              ),
            ),

          const SizedBox(height: 16),

          // Live stats bar
          _buildLiveStatsBar(),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top,
          left: 8,
          right: 8,
          bottom: 8,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_battleData!.battle.subject} Battle',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${_battleData!.spectatorCount} watching',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                _showChat ? Icons.chat : Icons.chat_bubble_outline,
                color: _showChat ? AppTheme.primaryColor : Colors.white,
              ),
              onPressed: () {
                setState(() => _showChat = !_showChat);
                _soundService.playButtonTap();
              },
            ),
            IconButton(
              icon: const Icon(Icons.share, color: Colors.white),
              onPressed: _shareBattle,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1000),
            builder: (context, value, child) {
              return Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: value),
                  shape: BoxShape.circle,
                ),
              );
            },
            onEnd: () {
              // Loop animation
              setState(() {});
            },
          ),
          const SizedBox(width: 8),
          const Text(
            'LIVE',
            style: TextStyle(
              color: Colors.red,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantsHeader() {
    final battle = _battleData!.battle;
    final participant1 =
        battle.participants.isNotEmpty ? battle.participants[0] : null;
    final participant2 =
        battle.participants.length > 1 ? battle.participants[1] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          if (participant1 != null)
            Expanded(child: _buildParticipantCard(participant1, true)),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.primaryGradient,
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          if (participant2 != null)
            Expanded(child: _buildParticipantCard(participant2, false)),
        ],
      ),
    );
  }

  Widget _buildParticipantCard(BattleParticipant participant, bool isLeft) {
    return ScaleTransition(
      scale: _scoreAnimation,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.1),
              Colors.white.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.primaryGradient,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: Center(
                child: Text(
                  participant.username[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              participant.username,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${participant.score} pts',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCard(BattleQuestion question) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple.withValues(alpha: 0.2),
            Colors.blue.withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.accentColor, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Question ${_battleData!.battle.currentQuestionIndex + 1}/${_battleData!.battle.questions.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  const Icon(Icons.timer, color: Colors.orange, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '${question.timeLimit}s',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            question.question,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),
          ...question.options.asMap().entries.map((entry) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        String.fromCharCode(65 + entry.key), // A, B, C, D
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildLiveStatsBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            Icons.visibility,
            '${_battleData!.spectatorCount}',
            'Watching',
          ),
          _buildStatItem(
            Icons.question_answer,
            '${_battleData!.battle.currentQuestionIndex + 1}',
            'Question',
          ),
          _buildStatItem(
            Icons.timer,
            _getElapsedTime(),
            'Time',
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildChatOverlay() {
    return Positioned(
      right: 0,
      top: 0,
      bottom: 0,
      width: MediaQuery.of(context).size.width * 0.7,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [
              Colors.black.withValues(alpha: 0.95),
              Colors.black.withValues(alpha: 0.9),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(-4, 0),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Chat header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.chat, color: AppTheme.primaryColor),
                    const SizedBox(width: 8),
                    const Text(
                      'Live Chat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => setState(() => _showChat = false),
                    ),
                  ],
                ),
              ),

              // Chat messages
              Expanded(
                child: StreamBuilder<List<SpectatorMessage>>(
                  stream: _spectatorService.watchSpectatorChat(widget.battleId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(
                        child: Text(
                          'No messages yet.\nBe the first to chat!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 14,
                          ),
                        ),
                      );
                    }

                    final messages = snapshot.data!;
                    return ListView.builder(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        return _buildChatMessage(messages[index]);
                      },
                    );
                  },
                ),
              ),

              // Chat input
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.1),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _sendChatMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon:
                          const Icon(Icons.send, color: AppTheme.primaryColor),
                      onPressed: _sendChatMessage,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatMessage(SpectatorMessage message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                message.username[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      message.username,
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatMessageTime(message.timestamp),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message.message,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _sendChatMessage() {
    final message = _chatController.text.trim();
    if (message.isEmpty) return;

    _spectatorService.sendSpectatorMessage(
      battleId: widget.battleId,
      message: message,
    );
    _chatController.clear();
    _soundService.playButtonTap();

    // Auto-scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _getElapsedTime() {
    final startedAt = _battleData?.battle.startedAt;
    if (startedAt == null) return '0:00';

    final elapsed = DateTime.now().difference(startedAt);
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatMessageTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inSeconds < 60) return '${diff.inSeconds}s';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    return '${diff.inHours}h';
  }

  void _shareBattle() async {
    _soundService.playButtonTap();

    try {
      // Create deep link for the battle
      final battleLink =
          'https://flairemm.app/battle/spectate/${widget.battleId}';

      // Get battle info for share message
      final battleData = _battleData;
      if (battleData == null) {
        // Fallback if no battle data
        await Share.share(
          'Watch this epic battle on FLAIREmm! 🎮⚔️\n\n$battleLink',
          subject: 'Check out this battle!',
        );

        Logger.info('Shared battle ${widget.battleId} (basic)');
        FirebaseAnalytics.instance.logEvent(
          name: 'battle_shared',
          parameters: {'battle_id': widget.battleId, 'type': 'basic'},
        );
        return;
      }

      // Create detailed share message
      final battle = battleData.battle;
      final participant1 = battle.participants.isNotEmpty
          ? battle.participants[0].username
          : 'Player 1';
      final participant2 = battle.participants.length > 1
          ? battle.participants[1].username
          : 'Player 2';

      final score1 =
          battle.participants.isNotEmpty ? battle.participants[0].score : 0;
      final score2 =
          battle.participants.length > 1 ? battle.participants[1].score : 0;

      final spectatorCount = battleData.spectatorCount;
      final subject = battle.subject;

      final shareMessage = '''
🎮 Epic Battle on FLAIREmm! ⚔️

$participant1 ($score1) vs $participant2 ($score2)
📚 Subject: $subject
👁️ $spectatorCount spectators watching

Watch now: $battleLink

#FLAIREmm #EducationalBattle #LiveLearning
''';

      // Share with native platform share sheet
      await Share.share(
        shareMessage,
        subject: '⚔️ $participant1 vs $participant2 - Live on FLAIREmm!',
      );

      // Also copy link to clipboard as backup
      await Clipboard.setData(ClipboardData(text: battleLink));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Battle shared! Link also copied to clipboard'),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );

      Logger.info('Shared battle ${widget.battleId} with details');
      FirebaseAnalytics.instance.logEvent(
        name: 'battle_shared',
        parameters: {
          'battle_id': widget.battleId,
          'type': 'detailed',
          'spectator_count': spectatorCount,
        },
      );
    } catch (e) {
      Logger.error('Error sharing battle: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Failed to share battle. Please try again.'),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

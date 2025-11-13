import 'dart:async';
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/enhanced_battle.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/battle_connection_service.dart';
import '../../services/battle_fairness_service.dart';
import '../../services/sound_service.dart';
import '../../providers/auth_provider.dart';
import 'enhanced_battle_results_screen.dart';
import '../../config/responsive_typography.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';

class EnhancedBattleScreen extends StatefulWidget {
  const EnhancedBattleScreen({
    super.key,
    required this.battleId,
  });
  final String battleId;

  @override
  State<EnhancedBattleScreen> createState() => _EnhancedBattleScreenState();
}

class _EnhancedBattleScreenState extends State<EnhancedBattleScreen>
    with TickerProviderStateMixin {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final BattleConnectionService _connectionService = BattleConnectionService();
  final BattleFairnessService _fairnessService = BattleFairnessService();
  Timer? _questionTimer;
  Timer? _countdownTimer;

  late AnimationController _timerAnimationController;
  late AnimationController _scoreAnimationController;
  late Animation<double> _timerAnimation;
  late Animation<double> _scoreAnimation;

  String? _selectedAnswer;
  bool _hasSubmitted = false;
  final int _timeRemaining = 30;
  final List<String> _activityFeed = [];

  // Connection monitoring
  StreamSubscription? _connectionStatusSubscription;
  ConnectionStatus _currentConnectionStatus = ConnectionStatus.online;

  // Latency measurement for fairness
  DateTime? _lastHeartbeatSent;
  DateTime? _lastHeartbeatReceived;
  Timer? _latencyMeasurementTimer;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _playBattleStartSound();
    _initializeConnectionMonitoring();
  }

  void _initializeConnectionMonitoring() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId != null) {
      // Start connection monitoring
      _connectionService.startMonitoring(
        battleId: widget.battleId,
        userId: userId,
      );

      // Start latency measurement timer (every 5 seconds)
      _startLatencyMeasurement(userId);

      // Listen to connection status changes
      _connectionStatusSubscription =
          _connectionService.watchConnectionStatus(userId).listen((status) {
        if (mounted) {
          setState(() {
            _currentConnectionStatus = status;
          });

          // Record connection quality for fairness
          _recordConnectionQuality(userId, status);

          // Handle disconnect
          if (status == ConnectionStatus.offline) {
            _handlePlayerDisconnect();
          }
        }
      });

      // Initialize fairness tracking (will be called when battle data is available)
      _initializeFairnessTracking();
    }
  }

  void _initializeFairnessTracking() async {
    try {
      // Get battle data to extract participant IDs
      final battleSnapshot =
          await _battleService.watchBattle(widget.battleId).first;
      final playerIds =
          battleSnapshot.participants.map((p) => p.userId).toList();
      await _fairnessService.initializeBattle(widget.battleId, playerIds);
    } catch (e) {
      print('Error initializing fairness tracking: $e');
    }
  }

  void _startLatencyMeasurement(String userId) {
    _latencyMeasurementTimer?.cancel();
    _latencyMeasurementTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _measureLatency(userId);
    });
  }

  Future<void> _measureLatency(String userId) async {
    try {
      _lastHeartbeatSent = DateTime.now();
      await _connectionService.sendHeartbeat(
        battleId: widget.battleId,
        userId: userId,
      );
      _lastHeartbeatReceived = DateTime.now();
    } catch (e) {
      print('Error measuring latency: $e');
    }
  }

  Duration? _getCurrentLatency() {
    if (_lastHeartbeatSent == null || _lastHeartbeatReceived == null) {
      return null;
    }
    return _lastHeartbeatReceived!.difference(_lastHeartbeatSent!);
  }

  Future<void> _recordConnectionQuality(
      String userId, ConnectionStatus status) async {
    try {
      final latency = _getCurrentLatency();
      await _fairnessService.recordConnectionQuality(
        battleId: widget.battleId,
        userId: userId,
        status: status,
        latency: latency,
      );
    } catch (e) {
      print('Error recording connection quality: $e');
    }
  }

  void _handlePlayerDisconnect() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId != null) {
      _connectionService.handleDisconnect(
        battleId: widget.battleId,
        userId: userId,
      );
    }
  }

  void _playBattleStartSound() async {
    await SoundService().playBattleStart();
  }

  void _playBattleEndSound() async {
    await SoundService().playBattleEnd();
  }

  void _setupAnimations() {
    _timerAnimationController = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    );

    _scoreAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _timerAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _timerAnimationController,
      curve: Curves.linear,
    ));

    _scoreAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _scoreAnimationController,
      curve: Curves.elasticOut,
    ));
  }

  @override
  void dispose() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    // Stop connection monitoring
    if (userId != null) {
      _connectionService.stopMonitoring(
        battleId: widget.battleId,
        userId: userId,
      );

      // Clean up fairness service data
      _fairnessService.clearPlayerData(userId);
    }

    // Cancel timers
    _connectionStatusSubscription?.cancel();
    _questionTimer?.cancel();
    _countdownTimer?.cancel();
    _latencyMeasurementTimer?.cancel();

    // Dispose animation controllers
    _timerAnimationController.dispose();
    _scoreAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.user;

    return Scaffold(
      backgroundColor: context.surfaceColor,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6B46C1), Color(0xFFEC4899)],
          ),
        ),
        child: StreamBuilder<EnhancedBattle>(
          stream: _battleService.watchBattle(widget.battleId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData) {
              return const Center(child: Text('Battle not found'));
            }

            final battle = snapshot.data!;

            if (battle.status == BattleStatus.completed) {
              // Generate fairness report
              _generateFairnessReport();

              // Play battle end sound
              _playBattleEndSound();

              // Navigate to results screen
              WidgetsBinding.instance.addPostFrameCallback((_) {
                // Navigate to EnhancedBattleResultsScreen
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EnhancedBattleResultsScreen(
                      battleId: battle.id,
                    ),
                  ),
                );
              });
              return const Center(child: Text('Battle completed!'));
            }

            return Column(
              children: [
                // Connection Status Overlay
                if (_currentConnectionStatus != ConnectionStatus.online)
                  _buildConnectionStatusBanner(),

                // Fairness Indicator (time handicap)
                _buildFairnessIndicator(currentUser?.id),

                // Live Leaderboard
                _buildLiveLeaderboard(battle, currentUser?.id),

                // Question Area
                Expanded(
                  flex: 3,
                  child: _buildQuestionArea(battle, currentUser?.id),
                ),

                // Activity Feed
                _buildActivityFeed(),

                // Action Buttons
                _buildActionButtons(battle, currentUser?.id),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLiveLeaderboard(EnhancedBattle battle, String? currentUserId) {
    final sortedParticipants = battle.sortedParticipants;

    return Container(
      height: 120,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: context.dividerColor.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Live Leaderboard',
            style: ResponsiveTypography.title2(context).copyWith(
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
                final isCurrentUser = participant.userId == currentUserId;
                final rank = index + 1;

                return Container(
                  width: 100,
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isCurrentUser
                        ? context.surfaceColor
                        : context.surfaceColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isCurrentUser
                          ? Colors.deepPurple
                          : context.dividerColor,
                      width: isCurrentUser ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      // Rank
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
                            style: TextStyle(
                              color: context.onPrimaryColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Avatar
                      CircleAvatar(
                        radius: 16,
                        backgroundImage: participant.avatarUrl != null
                            ? CachedNetworkImageProvider(participant.avatarUrl!)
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
                          return Transform.scale(
                            scale: _scoreAnimation.value,
                            child: Text(
                              '${participant.score}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple,
                              ),
                            ),
                          );
                        },
                      ),

                      // Progress
                      LinearProgressIndicator(
                        value: battle.questionCount > 0
                            ? participant.answers.length / battle.questionCount
                            : 0.0,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getRankColor(rank),
                        ),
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

  Widget _buildQuestionArea(EnhancedBattle battle, String? currentUserId) {
    final currentQuestion = battle.currentQuestion;
    if (currentQuestion == null) {
      return const Center(
        child: Text('No current question'),
      );
    }

    final currentParticipant = battle.participants.firstWhere(
      (p) => p.userId == currentUserId,
      orElse: () => battle.participants.first,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Turn Indicator (for turn-based mode)
          if (battle.mode == BattleMode.turnBased)
            _buildTurnIndicator(battle, currentUserId),

          if (battle.mode == BattleMode.turnBased) const SizedBox(height: 12),

          // Question Progress
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${battle.currentQuestionIndex + 1} of ${battle.questionCount}',
                style: ResponsiveTypography.title2(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (battle.settings.hasLifelines)
                _buildLifelines(currentParticipant),
            ],
          ),

          const SizedBox(height: 16),

          // Timer
          _buildTimer(battle.timePerQuestion),

          const SizedBox(height: 24),

          // Question Text
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: context.dividerColor.withValues(alpha: 0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              currentQuestion.question,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Answer Options
          Expanded(
            child: ListView.builder(
              itemCount: currentQuestion.options.length,
              itemBuilder: (context, index) {
                final option = currentQuestion.options[index];
                final optionLetter = String.fromCharCode(65 + index);
                final isSelected = _selectedAnswer == option;
                final isSubmitted = _hasSubmitted;

                // Check if it's player's turn (for turn-based mode)
                final isMyTurn = battle.mode == BattleMode.simultaneous ||
                    (battle.turnOrder.isNotEmpty &&
                        battle.turnOrder[battle.currentTurnIndex] ==
                            currentUserId);

                final canSelect = !isSubmitted && isMyTurn;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: canSelect ? () => _selectAnswer(option) : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Opacity(
                        opacity: canSelect ? 1.0 : 0.5,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: canSelect
                                ? _getOptionColor(isSelected, isSubmitted,
                                    option, currentQuestion.correctAnswer)
                                : context.dividerColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: canSelect && isSelected
                                  ? Colors.deepPurple
                                  : context.dividerColor,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Option Letter
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: _getOptionLetterColor(
                                      isSelected,
                                      isSubmitted,
                                      option,
                                      currentQuestion.correctAnswer),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    optionLetter,
                                    style: TextStyle(
                                      color: _getOptionTextColor(
                                          isSelected,
                                          isSubmitted,
                                          option,
                                          currentQuestion.correctAnswer),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Option Text
                              Expanded(
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: _getOptionTextColor(
                                        isSelected,
                                        isSubmitted,
                                        option,
                                        currentQuestion.correctAnswer),
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),

                              // Status Icon
                              if (isSubmitted)
                                Icon(
                                  _getOptionIcon(
                                      option, currentQuestion.correctAnswer),
                                  color: _getOptionTextColor(
                                      isSelected,
                                      isSubmitted,
                                      option,
                                      currentQuestion.correctAnswer),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // ⭐ PHASE 2.3: Answer Explanation Display (after submission)
          if (_hasSubmitted && currentQuestion.explanation.isNotEmpty)
            _buildExplanationSection(currentQuestion),
        ],
      ),
    );
  }

  // ⭐ PHASE 2.3: Explanation section with educational feedback
  Widget _buildExplanationSection(BattleQuestion question) {
    final isCorrect = _selectedAnswer == question.correctAnswer;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              margin: const EdgeInsets.only(top: 24, bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isCorrect
                      ? [
                          Colors.green.shade50,
                          Colors.green.shade100,
                        ]
                      : [
                          Colors.orange.shade50,
                          Colors.orange.shade100,
                        ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCorrect
                      ? Colors.green.shade300
                      : Colors.orange.shade300,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isCorrect ? Colors.green : Colors.orange)
                        .withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with icon
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isCorrect
                              ? Colors.green.shade600
                              : Colors.orange.shade600,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isCorrect ? Icons.check_circle : Icons.lightbulb,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCorrect
                                  ? 'Excellent! 🎉'
                                  : 'Learning Opportunity 📚',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isCorrect
                                    ? Colors.green.shade900
                                    : Colors.orange.shade900,
                              ),
                            ),
                            Text(
                              isCorrect
                                  ? 'You got it right!'
                                  : 'Here\'s what you should know',
                              style: TextStyle(
                                fontSize: 14,
                                color: isCorrect
                                    ? Colors.green.shade700
                                    : Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Correct answer (if user was wrong)
                  if (!isCorrect) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green.shade600,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Correct Answer:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  question.correctAnswer,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Explanation
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: isCorrect
                              ? Colors.green.shade600
                              : Colors.orange.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Explanation:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                question.explanation,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade800,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Next question timer
                  const SizedBox(height: 16),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Next question in 3 seconds...',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTurnIndicator(EnhancedBattle battle, String? currentUserId) {
    if (battle.turnOrder.isEmpty) {
      return const SizedBox.shrink();
    }

    final currentTurnUserId = battle.turnOrder[battle.currentTurnIndex];
    final isMyTurn = currentUserId == currentTurnUserId;

    final currentTurnPlayer = battle.participants.firstWhere(
      (p) => p.userId == currentTurnUserId,
      orElse: () => battle.participants.first,
    );

    // Calculate turn time remaining
    int turnTimeRemaining = battle.turnTimeoutSeconds;
    if (battle.turnStartedAt != null) {
      final elapsed = DateTime.now().difference(battle.turnStartedAt!);
      turnTimeRemaining = battle.turnTimeoutSeconds - elapsed.inSeconds;
      if (turnTimeRemaining < 0) turnTimeRemaining = 0;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isMyTurn
              ? [
                  const Color(0xFF10B981),
                  const Color(0xFF059669)
                ] // Green for your turn
              : [
                  const Color(0xFFF59E0B),
                  const Color(0xFFD97706)
                ], // Orange for waiting
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isMyTurn ? AppTheme.successColor : Colors.orange)
                .withValues(alpha: 0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.overlayIconColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isMyTurn ? Icons.play_arrow : Icons.hourglass_bottom,
              color: context.overlayIconColor,
              size: 24,
            ),
          ),

          const SizedBox(width: 12),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isMyTurn ? '🎯 YOUR TURN!' : '⏳ WAITING',
                  style: TextStyle(
                    color: context.overlayTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isMyTurn
                      ? 'Answer the question below'
                      : 'Waiting for ${currentTurnPlayer.username}...',
                  style: TextStyle(
                    color: context.overlayTextColor.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Turn timer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: context.overlayTextColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer,
                  color: context.overlayIconColor,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  '${turnTimeRemaining}s',
                  style: TextStyle(
                    color: context.overlayTextColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimer(int timePerQuestion) {
    return AnimatedBuilder(
      animation: _timerAnimation,
      builder: (context, child) {
        return SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            children: [
              // Circular Progress
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: _timerAnimation.value,
                  strokeWidth: 6.0,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getTimerColor(_timeRemaining, timePerQuestion),
                  ),
                ),
              ),

              // Time Text
              Center(
                child: Text(
                  '$_timeRemaining',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _getTimerColor(_timeRemaining, timePerQuestion),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLifelines(BattleParticipant participant) {
    return Row(
      children: [
        _buildLifelineButton(
          '50/50',
          LifelineType.fiftyFifty,
          participant.lifelinesUsed[LifelineType.fiftyFifty] ?? false,
        ),
        const SizedBox(width: 8),
        _buildLifelineButton(
          '+15s',
          LifelineType.extraTime,
          participant.lifelinesUsed[LifelineType.extraTime] ?? false,
        ),
        const SizedBox(width: 8),
        _buildLifelineButton(
          'Skip',
          LifelineType.skip,
          participant.lifelinesUsed[LifelineType.skip] ?? false,
        ),
      ],
    );
  }

  Widget _buildLifelineButton(String label, LifelineType type, bool isUsed) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isUsed ? context.dividerColor : Colors.amber,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isUsed ? context.textSecondary : context.onPrimaryColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildActivityFeed() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activity',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _activityFeed.length,
              itemBuilder: (context, index) {
                final activity = _activityFeed[index];
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    activity,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(EnhancedBattle battle, String? currentUserId) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: context.dividerColor.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Leave Button
          Expanded(
            child: OutlinedButton(
              onPressed: () => _leaveBattle(),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: context.dividerColor),
              ),
              child: const Text('Leave'),
            ),
          ),
          const SizedBox(width: 8),
          // Surrender Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _showSurrenderDialog(),
              icon: const Icon(Icons.flag, size: 18),
              label: const Text('Surrender'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Submit Answer Button
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _selectedAnswer != null && !_hasSubmitted
                  ? () => _submitAnswer(battle, currentUserId)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _hasSubmitted
                    ? 'Submitted'
                    : _selectedAnswer != null
                        ? 'Submit Answer'
                        : 'Select an answer',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return context.textSecondary;
      case 3:
        return context.dividerColor;
      default:
        return context.dividerColor;
    }
  }

  Color _getTimerColor(int timeRemaining, int totalTime) {
    final percentage = timeRemaining / totalTime;
    if (percentage > 0.6) return AppTheme.successColor;
    if (percentage > 0.3) return Colors.orange;
    return AppTheme.errorColor;
  }

  Color _getOptionColor(
      bool isSelected, bool isSubmitted, String option, String correctAnswer) {
    if (!isSubmitted) {
      return isSelected ? context.surfaceColor : context.surfaceColor;
    }

    if (option == correctAnswer) return context.surfaceColor;
    if (isSelected && option != correctAnswer) return context.surfaceColor;
    return context.surfaceColor;
  }

  Color _getOptionLetterColor(
      bool isSelected, bool isSubmitted, String option, String correctAnswer) {
    if (!isSubmitted) {
      return isSelected ? Colors.deepPurple : context.textSecondary;
    }

    if (option == correctAnswer) return AppTheme.successColor;
    if (isSelected && option != correctAnswer) return AppTheme.errorColor;
    return context.textSecondary;
  }

  Color _getOptionTextColor(
      bool isSelected, bool isSubmitted, String option, String correctAnswer) {
    if (!isSubmitted) {
      return isSelected ? Colors.deepPurple : context.textPrimary;
    }

    if (option == correctAnswer) return context.textPrimary;
    if (isSelected && option != correctAnswer) return context.textPrimary;
    return context.textSecondary;
  }

  IconData _getOptionIcon(String option, String correctAnswer) {
    if (option == correctAnswer) return Icons.check_circle;
    return Icons.cancel;
  }

  // Action methods
  void _selectAnswer(String answer) {
    setState(() {
      _selectedAnswer = answer;
    });
  }

  void _submitAnswer(EnhancedBattle battle, String? currentUserId) async {
    if (_selectedAnswer == null || _hasSubmitted) return;

    setState(() {
      _hasSubmitted = true;
    });

    // Add to activity feed
    final participant = battle.participants.firstWhere(
      (p) => p.userId == currentUserId,
      orElse: () => battle.participants.first,
    );

    setState(() {
      _activityFeed.insert(0, '${participant.username} ✓');
    });

    // Submit answer to service
    final result = await _battleService.submitAnswer(
      battleId: widget.battleId,
      questionIndex: battle.currentQuestionIndex,
      answer: _selectedAnswer!,
      timeSpent: battle.timePerQuestion - _timeRemaining,
    );

    // Play sound and haptic feedback based on result
    if (result != null) {
      if (result.contains('correct') || result.contains('Correct')) {
        await SoundService().playCorrectAnswer();
      } else {
        await SoundService().playIncorrectAnswer();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result)),
      );
    }

    // Animate score change
    _scoreAnimationController.forward().then((_) {
      _scoreAnimationController.reverse();
    });

    // ⭐ PHASE 2.3: Delay before next question (allow time to read explanation)
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        // Show transition message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Moving to next question...'),
            duration: Duration(milliseconds: 500),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      // The stream will handle the actual advance when battle updates
    });
  }

  Widget _buildConnectionStatusBanner() {
    String message;
    Color backgroundColor;
    IconData icon;

    switch (_currentConnectionStatus) {
      case ConnectionStatus.offline:
        message = 'Disconnected - Attempting to reconnect...';
        backgroundColor = Colors.red.shade700;
        icon = Icons.wifi_off;
        break;
      case ConnectionStatus.slow:
        message = 'Slow connection - Experience may be degraded';
        backgroundColor = Colors.orange.shade700;
        icon = Icons.signal_wifi_statusbar_4_bar;
        break;
      case ConnectionStatus.reconnecting:
        message = 'Reconnecting to battle...';
        backgroundColor = Colors.blue.shade700;
        icon = Icons.sync;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (_currentConnectionStatus == ConnectionStatus.offline)
            TextButton(
              onPressed: _attemptManualReconnection,
              child: const Text(
                'RETRY',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFairnessIndicator(String? userId) {
    if (userId == null) return const SizedBox.shrink();

    // Access fairness adjustment data via service
    // Note: This requires exposing fairness adjustments or using a stream
    // For now, show indicator if connection is poor
    if (_currentConnectionStatus == ConnectionStatus.slow ||
        _currentConnectionStatus == ConnectionStatus.offline) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.15),
          border: Border(
            bottom:
                BorderSide(color: Colors.blue.withValues(alpha: 0.3), width: 1),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.balance, size: 16, color: Colors.blue[700]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Fair Play Active: Connection quality is being monitored. Your score will be fairly adjusted.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue[800],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _generateFairnessReport() async {
    try {
      final report =
          await _fairnessService.generateFairnessReport(widget.battleId);
      debugPrint('Fairness Report Generated');
      debugPrint('Players with Handicap: ${report.totalPlayersWithHandicap}');
      debugPrint(
          'Average Latency: ${report.averageBattleLatency.inMilliseconds}ms');
    } catch (e) {
      debugPrint('Error generating fairness report: $e');
    }
  }

  Future<void> _attemptManualReconnection() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId != null) {
      setState(() {
        _currentConnectionStatus = ConnectionStatus.reconnecting;
      });

      final success = await _connectionService.attemptReconnection(
        battleId: widget.battleId,
        userId: userId,
      );

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Reconnected successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Reconnection failed. Battle may have ended.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );

        // Return to lobby
        Navigator.of(context).pop();
      }
    }
  }

  void _leaveBattle() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Battle'),
        content: const Text(
            'Are you sure you want to leave this battle? Your progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  void _showSurrenderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.flag, color: Colors.orange.shade700),
            const SizedBox(width: 8),
            const Text('Surrender Battle?'),
          ],
        ),
        content: const Text(
          'Surrendering will:\n'
          '• Count as a loss\n'
          '• Award only 25% XP/coins\n'
          '• End your participation\n\n'
          'Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _surrenderBattle();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Surrender'),
          ),
        ],
      ),
    );
  }

  Future<void> _surrenderBattle() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: User not found')),
        );
      }
      return;
    }

    // Show loading
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Call service
    final success =
        await _battleService.surrenderBattle(widget.battleId, userId);

    // Hide loading
    if (mounted) Navigator.pop(context);

    if (success) {
      // Show confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                const Text('Battle surrendered. Participation rewards earned.'),
            backgroundColor: Colors.orange.shade700,
            duration: const Duration(seconds: 2),
          ),
        );

        // Wait a moment then navigate to results
        await Future.delayed(const Duration(seconds: 1));

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => EnhancedBattleResultsScreen(
                battleId: widget.battleId,
              ),
            ),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to surrender. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

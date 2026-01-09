// ignore_for_file: duplicate_import, unused_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../theme/app_theme.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../models/enhanced_battle.dart' as eb;
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/neumorphic_button.dart';
import '../../widgets/ui/micro_interactions.dart';
import '../../config/responsive_typography.dart';
import '../../services/user_presence_service.dart';
import '../../utils/logger.dart';
import 'battle_results_screen.dart';
import '../../services/haptic_feedback_service.dart';
import '../../services/connection_monitor_service.dart';
import 'widgets/connection_status_banner.dart';

class BattleScreen extends StatefulWidget {
  const BattleScreen({
    super.key,
    required this.battleId,
    required this.subject,
    required this.difficulty,
  });
  final String battleId;
  final String subject;
  final String difficulty;

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with TickerProviderStateMixin {
  late AnimationController _timerController;
  late AnimationController _questionController;
  late Animation<double> _timerAnimation;
  late ConnectionMonitorService _connectionService;

  int _currentQuestionIndex = 0;
  String? _selectedAnswer;
  bool _isAnswered = false;
  bool _showResult = false;
  bool _isVerifying = false; // ✅ NEW: Track verification state
  bool _isPausedDueToConnection = false; // ✅ NEW: Track if paused

  @override
  void initState() {
    super.initState();

    // ✅ Set in-battle presence status
    final userId = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      UserPresenceService().setInBattle(userId);
      Logger.info('Set presence to in-battle');
    }

    _connectionService = ConnectionMonitorService();
    _timerController = AnimationController(
      duration: const Duration(seconds: 30), // 30 seconds per question
      vsync: this,
    );
    _questionController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _timerAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _timerController,
      curve: Curves.linear,
    ));

    _timerController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_isAnswered) {
        _handleTimeUp();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().joinBattle(widget.battleId);
      _startQuestion();
    });
  }

  @override
  void dispose() {
    // ✅ Return to online presence status
    final userId = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      UserPresenceService().setOnline(userId);
      Logger.info('Set presence back to online from battle');
    }

    _timerController.dispose();
    _questionController.dispose();
    _connectionService.dispose();
    super.dispose();
  }

  void _startQuestion() {
    _timerController.reset();
    _timerController.forward();
    _questionController.forward();
    setState(() {
      _isAnswered = false;
      _showResult = false;
      _selectedAnswer = null;
      _isVerifying = false; // ✅ NEW: Reset verifying state
    });
    // Haptic feedback for question start
    HapticFeedbackService().mediumImpact();
  }

  void _handleTimeUp() {
    if (!_isAnswered) {
      _submitAnswer(null);
    }
  }

  void _selectAnswer(String answer) {
    if (_isAnswered) return;

    // Haptic feedback on selection
    HapticFeedbackService().selectionClick();

    setState(() {
      _selectedAnswer = answer;
    });
  }

  Future<void> _submitAnswer(String? answer) async {
    if (_isAnswered) return;

    setState(() {
      _isAnswered = true;
      _isVerifying = true; // ✅ NEW: Show loading state
    });

    _timerController.stop();

    // ✅ SECURE: Get verification result from secure server-side storage
    // The provider now uses verifyAnswer() internally
    final error = await context.read<EnhancedBattleProvider>().submitAnswer(
          battleId: widget.battleId,
          questionIndex: _currentQuestionIndex,
          answer: answer ?? _selectedAnswer ?? '',
          timeSpent:
              (30 - (_timerController.lastElapsedDuration?.inSeconds ?? 0)),
        );

    setState(() {
      _isVerifying = false; // ✅ NEW: Hide loading state
      _showResult = true; // ✅ Show result after verification
    });

    if (error != null) {
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    }

    // Show result for 2 seconds, then move to next question
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      _nextQuestion();
    }
  }

  void _nextQuestion() {
    final battleProvider = context.read<EnhancedBattleProvider>();
    final battle = battleProvider.currentBattle;

    if (battle == null) return;

    if (_currentQuestionIndex < battle.questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
      _startQuestion();
    } else {
      // Battle finished
      _finishBattle();
    }
  }

  void _handleConnectionLost() {
    if (!_isPausedDueToConnection && !_isAnswered) {
      setState(() {
        _isPausedDueToConnection = true;
      });
      _timerController.stop();
      HapticFeedbackService().warning();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Battle paused - Connection lost'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleConnectionRestored() {
    if (_isPausedDueToConnection) {
      setState(() {
        _isPausedDueToConnection = false;
      });

      if (!_isAnswered) {
        _timerController.forward();
      }

      HapticFeedbackService().success();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connection restored - Battle resumed'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _finishBattle() {
    context
        .read<EnhancedBattleProvider>()
        .completeBattle(widget.battleId)
        .then((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => BattleResultsScreen(
            battleId: widget.battleId,
            subject: widget.subject,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Connection status banner
              ConnectionStatusBanner(
                connectionService: _connectionService,
                onDisconnected: _handleConnectionLost,
                onReconnected: _handleConnectionRestored,
              ),
              // Custom App Bar with glassmorphism
              _buildGlassAppBar(),
              Expanded(
                child: Consumer<EnhancedBattleProvider>(
                  builder: (context, battleProvider, child) {
                    if (battleProvider.isLoading) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }

                    final battle = battleProvider.currentBattle;
                    if (battle == null) {
                      return _buildErrorState();
                    }

                    if (battle.status == eb.BattleStatus.completed) {
                      return _buildBattleFinished();
                    }

                    return Column(
                      children: [
                        _buildBattleHeader(battle),
                        _buildProgressIndicator(battle),
                        _buildPlayerScores(battle), // 🆕 Show player scores
                        Expanded(
                          child: _buildQuestionContent(battle),
                        ),
                        _buildBattleFooter(battle),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Glassmorphism app bar matching onboarding theme
  Widget _buildGlassAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => _showExitDialog(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${widget.subject} Battle',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
            ),
          ),
          // Timer display
          AnimatedBuilder(
            animation: _timerAnimation,
            builder: (context, child) {
              final seconds = (_timerAnimation.value * 30).round();
              final isLow = seconds <= 10;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isLow
                      ? Colors.red.withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isLow
                        ? Colors.red.withValues(alpha: 0.5)
                        : Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer,
                      color: isLow ? Colors.red : Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${seconds}s',
                      style: TextStyle(
                        color: isLow ? Colors.red : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBattleHeader(eb.EnhancedBattle battle) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.2),
            Colors.white.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Question counter
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1}/${battle.questions.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text(
                battle.difficulty.displayName,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          // Score display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.stars, color: Colors.amber, size: 20),
                const SizedBox(width: 6),
                Text(
                  '${_calculateCurrentScore(battle)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _calculateCurrentScore(eb.EnhancedBattle battle) {
    final userId = context.read<EnhancedBattleProvider>().currentUserId;
    final participant =
        battle.participants.where((p) => p.userId == userId).firstOrNull;
    return participant?.score ?? 0;
  }

  Widget _buildProgressIndicator(eb.EnhancedBattle battle) {
    final progress = (_currentQuestionIndex + 1) / battle.questions.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          backgroundColor: Colors.white.withValues(alpha: 0.2),
          valueColor: AlwaysStoppedAnimation<Color>(
            Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerScores(eb.EnhancedBattle battle) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Player 1
          Expanded(
            child: _buildPlayerInfo(
              (battle.participants.isNotEmpty
                  ? battle.participants.first.username
                  : 'Player 1'),
              (battle.participants.isNotEmpty
                  ? battle.participants.first.score
                  : 0),
              false,
            ),
          ),

          // VS
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),

          // Player 2
          Expanded(
            child: _buildPlayerInfo(
              (battle.participants.length > 1
                  ? battle.participants[1].username
                  : 'Player 2'),
              (battle.participants.length > 1
                  ? battle.participants[1].score
                  : 0),
              false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerInfo(String name, int score, bool isCurrentUser) {
    // Generate unique hero tag for opponent avatar
    final heroTag =
        isCurrentUser ? 'battle_player_current' : 'battle_opponent_$name';

    return Column(
      children: [
        // Hero animation for player avatars
        Hero(
          tag: heroTag,
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isCurrentUser
                            ? AppTheme.accentColor
                            : AppTheme.primaryColor)
                        .withValues(alpha: 0.4),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 25,
                backgroundColor: isCurrentUser
                    ? AppTheme.accentColor
                    : Colors.white.withValues(alpha: 0.3),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: isCurrentUser
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          style: ResponsiveTypography.title3(context).copyWith(
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '$score pts',
          style: ResponsiveTypography.label2(context).copyWith(
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionContent(eb.EnhancedBattle battle) {
    if (_currentQuestionIndex >= battle.questions.length) {
      return _buildBattleFinished();
    }

    final question = battle.questions[_currentQuestionIndex];

    return AnimatedBuilder(
      animation: _questionController,
      builder: (context, child) {
        return Transform.scale(
          scale: _questionController.value,
          child: Opacity(
            opacity: _questionController.value,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Timer
                  _buildTimer(),
                  const SizedBox(height: 24),

                  // Question
                  AnimatedCard(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Question ${_currentQuestionIndex + 1}',
                            style:
                                ResponsiveTypography.label2(context).copyWith(
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            question.question,
                            style:
                                ResponsiveTypography.title1(context).copyWith(),
                          ),
                          if (question.hint != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.infoColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.lightbulb_outline,
                                    color: AppTheme.infoColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      question.hint!,
                                      style: const TextStyle(
                                        color: AppTheme.infoColor,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Answer Options
                  Expanded(
                    child: _isVerifying
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text(
                                  'Verifying answer...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: question.options.length,
                            itemBuilder: (context, index) {
                              final option = question.options[index];
                              final isSelected = _selectedAnswer == option;
                              // ✅ SECURE: Don't show correct answer since it's not in client data
                              // We'll show feedback based on score change instead
                              final isCorrect = false; // Hidden from client
                              final isWrong =
                                  false; // Will show generic feedback

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: MicroInteractions.pressableScale(
                                  onPressed: _isAnswered
                                      ? () {}
                                      : () {
                                          _selectAnswer(option);
                                          if (!_isAnswered) {
                                            MicroInteractions.haptic(
                                                HapticFeedbackType.selection);
                                          }
                                        },
                                  child: NeumorphicCard(
                                    style: isSelected
                                        ? NeumorphicStyle.concave
                                        : NeumorphicStyle.flat,
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _getAnswerBorderColor(
                                              isSelected, isCorrect, isWrong),
                                          width: 2,
                                        ),
                                        color: _getAnswerBackgroundColor(
                                            isSelected, isCorrect, isWrong),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: _getAnswerIconColor(
                                                  isSelected,
                                                  isCorrect,
                                                  isWrong),
                                            ),
                                            child: Center(
                                              child: Text(
                                                String.fromCharCode(
                                                    65 + index), // A, B, C, D,
                                                style:
                                                    ResponsiveTypography.label3(
                                                            context)
                                                        .copyWith(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              option,
                                              style: ResponsiveTypography.body2(
                                                      context)
                                                  .copyWith(
                                                fontWeight: isSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                                color: _getAnswerTextColor(
                                                    isSelected,
                                                    isCorrect,
                                                    isWrong),
                                              ),
                                            ),
                                          ),
                                          // ✅ Icons removed - feedback shown via score change
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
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

  Widget _buildTimer() {
    return AnimatedBuilder(
      animation: _timerAnimation,
      builder: (context, child) {
        return SizedBox(
          width: 60,
          height: 60,
          child: CircularProgressIndicator(
            value: _timerAnimation.value,
            strokeWidth: 4,
            backgroundColor: Colors.grey.withValues(alpha: 0.3),
            valueColor: AlwaysStoppedAnimation<Color>(
              _timerAnimation.value > 0.3
                  ? AppTheme.primaryColor
                  : _timerAnimation.value > 0.1
                      ? AppTheme.warningColor
                      : AppTheme.errorColor,
            ),
          ),
        );
      },
    );
  }

  Widget _buildBattleFooter(eb.EnhancedBattle battle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed:
                  _isAnswered ? null : () => _submitAnswer(_selectedAnswer),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: AppTheme.primaryColor),
              ),
              child: const Text('Submit Answer'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _isAnswered ? _nextQuestion : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(_isAnswered ? 'Next Question' : 'Answer Required'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleFinished() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.emoji_events,
            size: 80,
            color: AppTheme.accentColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Battle Complete!',
            style: ResponsiveTypography.headline1(context),
          ),
          const SizedBox(height: 8),
          Text(
            'Calculating results...',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          const CircularProgressIndicator(),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 64,
            color: AppTheme.errorColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Battle Error',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 8),
          Text(
            'Unable to load battle. Please try again.',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Color _getAnswerBorderColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (_showResult) {
      if (isCorrect) return AppTheme.successColor;
      if (isWrong) return AppTheme.errorColor;
    }
    if (isSelected) return AppTheme.primaryColor;
    return Colors.grey.withValues(alpha: 0.3);
  }

  Color _getAnswerBackgroundColor(
      bool isSelected, bool isCorrect, bool isWrong) {
    if (_showResult) {
      if (isCorrect) return AppTheme.successColor.withValues(alpha: 0.1);
      if (isWrong) return AppTheme.errorColor.withValues(alpha: 0.1);
    }
    if (isSelected) return AppTheme.primaryColor.withValues(alpha: 0.1);
    return Colors.transparent;
  }

  Color _getAnswerIconColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (_showResult) {
      if (isCorrect) return AppTheme.successColor;
      if (isWrong) return AppTheme.errorColor;
    }
    if (isSelected) return AppTheme.primaryColor;
    return Colors.grey;
  }

  Color _getAnswerTextColor(bool isSelected, bool isCorrect, bool isWrong) {
    if (_showResult) {
      if (isCorrect) return AppTheme.successColor;
      if (isWrong) return AppTheme.errorColor;
    }
    if (isSelected) return AppTheme.primaryColor;
    return Colors.grey; // Default color
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Battle'),
        content: const Text(
            'Are you sure you want to exit? Your progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Exit battle
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
            ),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }
}

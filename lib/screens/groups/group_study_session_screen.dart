import 'package:flutter/material.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../theme/app_theme.dart';
import '../../models/group_study_session.dart';
import '../../models/flashcard.dart';
import '../../services/group_study_session_service.dart';

/// Group study session active screen
/// Shows synchronized flashcards and real-time participant answers
class GroupStudySessionScreen extends StatefulWidget {
  final String sessionId;
  final String currentUserId;

  const GroupStudySessionScreen({
    Key? key,
    required this.sessionId,
    required this.currentUserId,
  }) : super(key: key);

  @override
  State<GroupStudySessionScreen> createState() =>
      _GroupStudySessionScreenState();
}

class _GroupStudySessionScreenState extends State<GroupStudySessionScreen>
    with TickerProviderStateMixin {
  final GroupStudySessionService _sessionService = GroupStudySessionService();
  late StreamSubscription<GroupStudySession> _sessionSubscription;
  late AnimationController _flipController;
  late AnimationController _timerController;
  late Animation<double> _flipAnimation;

  GroupStudySession? _currentSession;
  Flashcard? _currentFlashcard;
  bool _isFlipped = false;
  bool _hasAnswered = false;
  bool _isLoadingCard = false;
  int _remainingTime = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();

    // Setup flip animation
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );

    // Setup timer animation
    _timerController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );

    // Listen for session updates
    _sessionSubscription = _sessionService
        .getSessionStream(widget.sessionId)
        .listen(_handleSessionUpdate);
  }

  @override
  void dispose() {
    _flipController.dispose();
    _timerController.dispose();
    _countdownTimer?.cancel();
    _sessionSubscription.cancel();
    super.dispose();
  }

  void _handleSessionUpdate(GroupStudySession session) {
    if (!mounted) return;

    final bool cardChanged =
        _currentSession?.currentCardIndex != session.currentCardIndex;

    setState(() {
      _currentSession = session;

      // Reset state when card changes
      if (cardChanged) {
        _isFlipped = false;
        _hasAnswered = false;
        _flipController.reset();
        _loadCurrentCard();
        _startTimer();
      }

      // Check if session completed
      if (session.status == SessionStatus.completed) {
        _showFinalResults();
      }
    });
  }

  Future<void> _loadCurrentCard() async {
    if (_currentSession == null) return;

    setState(() {
      _isLoadingCard = true;
    });

    try {
      final cardIndex = _currentSession!.currentCardIndex;
      if (cardIndex >= _currentSession!.flashcardIds.length) {
        return;
      }

      final cardId = _currentSession!.flashcardIds[cardIndex];
      final docSnapshot = await FirebaseFirestore.instance
          .collection('flashcards')
          .doc(cardId)
          .get();

      if (docSnapshot.exists && mounted) {
        setState(() {
          _currentFlashcard = Flashcard.fromFirestore(docSnapshot);
          _isLoadingCard = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCard = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load flashcard: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    if (_currentSession == null) return;

    setState(() {
      _remainingTime = _currentSession!.cardTimeLimit;
    });

    if (_remainingTime > 0) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        setState(() {
          _remainingTime--;
        });

        if (_remainingTime <= 0) {
          timer.cancel();
          if (!_hasAnswered) {
            _skipCard();
          }
        }
      });
    }
  }

  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  Future<void> _submitAnswer(bool isCorrect) async {
    if (_hasAnswered || _currentSession == null || _currentFlashcard == null) {
      return;
    }

    setState(() {
      _hasAnswered = true;
    });

    _countdownTimer?.cancel();

    try {
      await _sessionService.submitAnswer(
        sessionId: widget.sessionId,
        userId: widget.currentUserId,
        cardId: _currentFlashcard!.id,
        isCorrect: isCorrect,
      );

      // Show feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isCorrect ? 'Correct! ✓' : 'Incorrect ✗'),
            backgroundColor:
                isCorrect ? AppTheme.successColor : AppTheme.errorColor,
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasAnswered = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit answer: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _skipCard() async {
    if (_hasAnswered || _currentSession == null || _currentFlashcard == null) {
      return;
    }

    setState(() {
      _hasAnswered = true;
    });

    _countdownTimer?.cancel();

    try {
      await _sessionService.skipCard(
        sessionId: widget.sessionId,
        userId: widget.currentUserId,
        cardId: _currentFlashcard!.id,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasAnswered = false;
        });
      }
    }
  }

  void _showFinalResults() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _FinalResultsDialog(
        session: _currentSession!,
        currentUserId: widget.currentUserId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentSession == null || _isLoadingCard) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Study Session'),
          backgroundColor: AppTheme.primaryColor,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final session = _currentSession!;
    final progress = (session.currentCardIndex + 1) / session.totalCards;

    return Scaffold(
      appBar: AppBar(
        title: Text('${session.deckName}'),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        actions: [
          // Card counter
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '${session.currentCardIndex + 1}/${session.totalCards}',
                style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryColor,
              AppTheme.primaryColor.withValues(alpha: 0.7),
              Colors.white,
            ],
            stops: const [0.0, 0.2, 0.4],
          ),
        ),
        child: Column(
          children: [
            // Progress bar
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withValues(alpha: 0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 6,
            ),

            // Timer and participant indicators
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Timer
                  if (session.cardTimeLimit > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _remainingTime <= 5
                            ? AppTheme.errorColor.withValues(alpha: 0.9)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.timer,
                            size: 20,
                            color: _remainingTime <= 5
                                ? Colors.white
                                : AppTheme.primaryColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${_remainingTime}s',
                            style: AppTheme.bodyLarge.copyWith(
                              color: _remainingTime <= 5
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Participant answer indicators
                  _buildParticipantIndicators(),
                ],
              ),
            ),

            // Flashcard
            Expanded(
              child: Center(
                child: _currentFlashcard == null
                    ? const CircularProgressIndicator()
                    : _buildFlashcard(),
              ),
            ),

            // Answer buttons
            if (!_hasAnswered && _currentFlashcard != null)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildAnswerButton(
                        'Incorrect',
                        AppTheme.errorColor,
                        Icons.close,
                        () => _submitAnswer(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildAnswerButton(
                        'Skip',
                        Colors.grey,
                        Icons.arrow_forward,
                        _skipCard,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildAnswerButton(
                        'Correct',
                        AppTheme.successColor,
                        Icons.check,
                        () => _submitAnswer(true),
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Waiting for others...',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcard() {
    return GestureDetector(
      onTap: _flipCard,
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final angle = _flipAnimation.value * 3.14159;
          final isFront = angle < 3.14159 / 2;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              height: MediaQuery.of(context).size.height * 0.5,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Front/Back label
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isFront ? 'QUESTION' : 'ANSWER',
                      style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Card content
                  Expanded(
                    child: Center(
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..rotateY(isFront ? 0 : 3.14159),
                        child: Text(
                          isFront
                              ? _currentFlashcard!.front
                              : _currentFlashcard!.back,
                          style: AppTheme.headline2.copyWith(
                            color: AppTheme.textPrimary,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tap to flip hint
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app,
                        size: 16,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Tap to flip',
                        style: AppTheme.caption.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnswerButton(
    String label,
    Color color,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTheme.labelSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantIndicators() {
    if (_currentSession == null) return const SizedBox.shrink();

    final currentCardId =
        _currentSession!.currentCardIndex < _currentSession!.flashcardIds.length
            ? _currentSession!.flashcardIds[_currentSession!.currentCardIndex]
            : '';

    final participants = _currentSession!.participants.values.toList();

    return Wrap(
      spacing: -8,
      children: participants.take(5).map((participant) {
        final hasAnswered = participant.answeredCardIds.contains(currentCardId);

        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hasAnswered
                ? AppTheme.successColor
                : Colors.grey.withValues(alpha: 0.3),
            border: Border.all(
              color: Colors.white,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: hasAnswered
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : Text(
                    participant.userName[0].toUpperCase(),
                    style: AppTheme.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        );
      }).toList(),
    );
  }
}

/// Final results dialog
class _FinalResultsDialog extends StatelessWidget {
  final GroupStudySession session;
  final String currentUserId;

  const _FinalResultsDialog({
    required this.session,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final sortedParticipants = session.participants.values.toList()
      ..sort((a, b) => b.correctAnswers.compareTo(a.correctAnswers));

    final currentUserStats = session.participants[currentUserId];

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Trophy icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events,
                size: 48,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // Title
            Text(
              'Session Complete!',
              style: AppTheme.headline2.copyWith(
                color: AppTheme.textPrimary,
              ),
            ),

            const SizedBox(height: 8),

            // Current user stats
            if (currentUserStats != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      'Your Score',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatChip(
                          '${currentUserStats.correctAnswers}',
                          'Correct',
                          AppTheme.successColor,
                        ),
                        _buildStatChip(
                          '${currentUserStats.incorrectAnswers}',
                          'Incorrect',
                          AppTheme.errorColor,
                        ),
                        _buildStatChip(
                          '${(currentUserStats.accuracy * 100).round()}%',
                          'Accuracy',
                          AppTheme.primaryColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Leaderboard
            Text(
              'Leaderboard',
              style: AppTheme.headline3.copyWith(
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            ...sortedParticipants.take(3).toList().asMap().entries.map((entry) {
              final index = entry.key;
              final participant = entry.value;
              final medals = ['🥇', '🥈', '🥉'];

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: participant.userId == currentUserId
                      ? AppTheme.primaryColor.withValues(alpha: 0.1)
                      : Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: participant.userId == currentUserId
                        ? AppTheme.primaryColor.withValues(alpha: 0.3)
                        : Colors.grey[200]!,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      medals[index],
                      style: const TextStyle(fontSize: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        participant.userName,
                        style: AppTheme.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${participant.correctAnswers}/${session.totalCards}',
                      style: AppTheme.bodyLarge.copyWith(
                        color: AppTheme.successColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 20),

            // Close button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Return to Group'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.headline3.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTheme.caption.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

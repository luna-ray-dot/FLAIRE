// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/adaptive_learning_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../models/daily_content.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/animated_progress_indicator.dart';

class DailyStudyScreen extends StatefulWidget {
  const DailyStudyScreen({super.key, required this.dailyContent});
  final DailyContent dailyContent;

  @override
  State<DailyStudyScreen> createState() => _DailyStudyScreenState();
}

class _DailyStudyScreenState extends State<DailyStudyScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isAnimating = false;
  final DateTime _sessionStartTime = DateTime.now();
  DateTime? _cardStartTime;
  final List<SessionCard> _sessionCards = [];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    ));

    _startStudySession();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  Future<void> _startStudySession() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final adaptiveProvider =
        Provider.of<AdaptiveLearningProvider>(context, listen: false);

    if (authProvider.user != null) {
      await adaptiveProvider.startStudySession(
        userId: authProvider.user!.id,
        dailyContentId: widget.dailyContent.id,
      );
    }
  }

  void _flipCard() {
    if (_isAnimating) return;

    setState(() {
      _isAnimating = true;
      _isFlipped = !_isFlipped;
    });

    if (_isFlipped) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _isAnimating = false;
        });
      }
    });
  }

  void _rateCard(CardRating rating) async {
    if (_isAnimating) return;

    final currentCard = widget.dailyContent.cards[_currentIndex];
    final timeSpent = _cardStartTime != null
        ? DateTime.now().difference(_cardStartTime!).inSeconds
        : 0;

    final sessionCard = SessionCard(
      cardId: currentCard.cardId,
      rating: rating,
      timeSpentSeconds: timeSpent,
      reviewedAt: DateTime.now(),
      wasCorrect: rating == CardRating.good || rating == CardRating.easy,
      strugglePoint: rating == CardRating.again || rating == CardRating.hard
          ? 'Difficulty with concept'
          : null,
    );

    _sessionCards.add(sessionCard);

    // Update session in provider
    final adaptiveProvider =
        Provider.of<AdaptiveLearningProvider>(context, listen: false);
    await adaptiveProvider.updateStudySession(
      dailyContentId: widget.dailyContent.id,
      cardReview: sessionCard,
    );

    // Move to next card or complete session
    if (_currentIndex < widget.dailyContent.cards.length - 1) {
      _nextCard();
    } else {
      _completeSession();
    }
  }

  void _nextCard() {
    if (_currentIndex < widget.dailyContent.cards.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
        _isAnimating = false;
        _cardStartTime = DateTime.now();
      });
      _flipController.reset();
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _isFlipped = false;
        _isAnimating = false;
        _cardStartTime = DateTime.now();
      });
      _flipController.reset();
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _completeSession() async {
    final adaptiveProvider =
        Provider.of<AdaptiveLearningProvider>(context, listen: false);
    await adaptiveProvider.completeStudySession(
      dailyContentId: widget.dailyContent.id,
    );

    if (mounted) {
      Navigator.of(context).pop();
      _showSessionCompleteDialog();
    }
  }

  void _showSessionCompleteDialog() {
    final sessionDuration = DateTime.now().difference(_sessionStartTime);
    final correctAnswers =
        _sessionCards.where((card) => card.wasCorrect).length;
    final accuracy = _sessionCards.isNotEmpty
        ? (correctAnswers / _sessionCards.length * 100).round()
        : 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SessionCompleteDialog(
        totalCards: widget.dailyContent.cards.length,
        correctAnswers: correctAnswers,
        accuracy: accuracy,
        duration: sessionDuration,
        topicName: widget.dailyContent.topicName,
        onContinue: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dailyContent.cards.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.dailyContent.topicName,
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: const Center(
          child: Text('No cards available'),
        ),
      );
    }

    final currentCard = widget.dailyContent.cards[_currentIndex];
    final progress = (_currentIndex + 1) / widget.dailyContent.cards.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.dailyContent.topicName,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              '${_currentIndex + 1}/${widget.dailyContent.cards.length}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Frosted info banner (uses dart:ui ImageFilter.blur)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: Text(
                  'Track your progress and explore features.',
                  style: glassTextStyle(
                    ResponsiveTypography.body1(context),
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Progress bar
          AnimatedProgressIndicator(
            value: progress,
            height: 6,
            backgroundColor: Theme.of(context).colorScheme.surface,
            animationDuration: const Duration(milliseconds: 800),
          ),

          // Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final isShowingFront = _flipAnimation.value < 0.5;
                  final rotation = _flipAnimation.value * 3.14159;

                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(rotation),
                    child: GestureDetector(
                      onTap: _flipCard,
                      child: Card(
                        elevation: 8,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32.0),
                          child: isShowingFront
                              ? _buildCardFront(currentCard)
                              : _buildCardBack(currentCard),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Rating buttons
          if (_isFlipped) _buildRatingButtons(),

          // Navigation buttons
          _buildNavigationButtons(),
        ],
      ),
    );
  }

  Widget _buildCardFront(DailyCard card) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.help_outline,
          size: 48,
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
        ),
        const SizedBox(height: 24),
        Text(
          'Tap to flip',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
        ),
        const SizedBox(height: 32),
        Text(
          card.front,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
          textAlign: TextAlign.center,
        ),
        if (card.sourcePage.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Page ${card.sourcePage}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getCardTypeIcon(card.type),
              size: 16,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
            const SizedBox(width: 4),
            Text(
              _getCardTypeLabel(card.type),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCardBack(DailyCard card) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lightbulb_outline,
          size: 48,
          color: Theme.of(context).colorScheme.secondary,
        ),
        const SizedBox(height: 24),
        Text(
          'Answer',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
        ),
        const SizedBox(height: 32),
        Text(
          card.back,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            return Icon(
              index < card.difficulty ? Icons.star : Icons.star_border,
              color: Colors.amber,
              size: 16,
            );
          }),
        ),
      ],
    );
  }

  Widget _buildRatingButtons() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Text(
            'How well did you know this?',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildRatingButton(
                'Again',
                CardRating.again,
                Colors.red,
                Icons.refresh,
              ),
              _buildRatingButton(
                'Hard',
                CardRating.hard,
                Colors.orange,
                Icons.trending_down,
              ),
              _buildRatingButton(
                'Good',
                CardRating.good,
                Colors.green,
                Icons.check,
              ),
              _buildRatingButton(
                'Easy',
                CardRating.easy,
                Colors.blue,
                Icons.trending_up,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingButton(
      String label, CardRating rating, Color color, IconData icon) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: () => _rateCard(rating),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(16),
          ),
          child: Icon(icon, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  Widget _buildNavigationButtons() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton.icon(
            onPressed: _currentIndex > 0 ? _previousCard : null,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Previous'),
          ),
          if (!_isFlipped)
            ElevatedButton.icon(
              onPressed: _flipCard,
              icon: const Icon(Icons.flip),
              label: const Text('Flip Card'),
            ),
          OutlinedButton.icon(
            onPressed: _currentIndex < widget.dailyContent.cards.length - 1
                ? _nextCard
                : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }

  IconData _getCardTypeIcon(String type) {
    switch (type) {
      case 'definition':
        return Icons.book;
      case 'concept':
        return Icons.lightbulb;
      case 'example':
        return Icons.code;
      case 'practice':
        return Icons.quiz;
      default:
        return Icons.help;
    }
  }

  String _getCardTypeLabel(String type) {
    switch (type) {
      case 'definition':
        return 'Definition';
      case 'concept':
        return 'Concept';
      case 'example':
        return 'Example';
      case 'practice':
        return 'Practice';
      default:
        return 'Card';
    }
  }
}

class SessionCompleteDialog extends StatelessWidget {
  const SessionCompleteDialog({
    super.key,
    required this.totalCards,
    required this.correctAnswers,
    required this.accuracy,
    required this.duration,
    required this.topicName,
    required this.onContinue,
  });
  final int totalCards;
  final int correctAnswers;
  final int accuracy;
  final Duration duration;
  final String topicName;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Session Complete! 🎉'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Great work on $topicName!',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          _buildStatItem(context, 'Cards Reviewed', totalCards.toString()),
          _buildStatItem(
              context, 'Correct Answers', '$correctAnswers/$totalCards'),
          _buildStatItem(context, 'Accuracy', '$accuracy%'),
          _buildStatItem(context, 'Time Spent', _formatDuration(duration)),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getPerformanceColor(accuracy).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(
                  _getPerformanceIcon(accuracy),
                  color: _getPerformanceColor(accuracy),
                  size: 48,
                ),
                const SizedBox(height: 8),
                Text(
                  _getPerformanceText(accuracy),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: _getPerformanceColor(accuracy),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: onContinue,
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildStatItem(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        ],
      ),
    );
  }

  Color _getPerformanceColor(int accuracy) {
    if (accuracy >= 80) return Colors.green;
    if (accuracy >= 60) return Colors.orange;
    return Colors.red;
  }

  IconData _getPerformanceIcon(int accuracy) {
    if (accuracy >= 80) return Icons.emoji_events;
    if (accuracy >= 60) return Icons.thumb_up;
    return Icons.thumb_down;
  }

  String _getPerformanceText(int accuracy) {
    if (accuracy >= 80) return 'Excellent!';
    if (accuracy >= 60) return 'Good job!';
    return 'Keep practicing!';
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}

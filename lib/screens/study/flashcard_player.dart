import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/flashcard.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glassmorphic_container.dart';
import '../../widgets/ui/neumorphic_button.dart';
import '../../config/responsive_typography.dart';

class FlashcardPlayer extends StatefulWidget {
  const FlashcardPlayer({
    super.key,
    required this.flashcards,
    required this.subjectName,
    this.onComplete,
  });
  final List<Flashcard> flashcards;
  final String subjectName;
  final VoidCallback? onComplete;

  @override
  State<FlashcardPlayer> createState() => _FlashcardPlayerState();
}

class _FlashcardPlayerState extends State<FlashcardPlayer>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isAnimating = false;
  final DateTime _sessionStartTime = DateTime.now();
  int _correctAnswers = 0;
  int _totalAnswers = 0;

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
  }

  @override
  void dispose() {
    _pageController.dispose();
    _flipController.dispose();
    super.dispose();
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

    final currentCard = widget.flashcards[_currentIndex];
    // Update spaced repetition fields locally (no provider persist available)
    currentCard.updateWithRating(rating);

    // Track statistics
    setState(() {
      _totalAnswers++;
      if (rating == CardRating.good || rating == CardRating.easy) {
        _correctAnswers++;
      }
    });

    // Move to next card or complete session
    if (_currentIndex < widget.flashcards.length - 1) {
      _nextCard();
    } else {
      _completeSession();
    }
  }

  void _nextCard() {
    if (_currentIndex < widget.flashcards.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
        _isAnimating = false;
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
      });
      _flipController.reset();
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _completeSession() {
    final sessionDuration = DateTime.now().difference(_sessionStartTime);
    final accuracy =
        _totalAnswers > 0 ? (_correctAnswers / _totalAnswers * 100).round() : 0;

    GlasmorphicDialog.show(
      context: context,
      barrierDismissible: false,
      title: const Text('Session Complete! 🎉'),
      content: SessionCompleteContent(
        totalCards: widget.flashcards.length,
        correctAnswers: _correctAnswers,
        accuracy: accuracy,
        duration: sessionDuration,
      ),
      actions: [
        NeumorphicButton(
          onPressed: () {
            Navigator.of(context).pop();
            widget.onComplete?.call();
          },
          style: NeumorphicStyle.convex,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Continue',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (widget.flashcards.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.subjectName),
        ),
        body: const Center(
          child: Text('No flashcards available'),
        ),
      );
    }

    final currentCard = widget.flashcards[_currentIndex];
    final progress = (_currentIndex + 1) / widget.flashcards.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName),
        actions: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              '${_currentIndex + 1}/${widget.flashcards.length}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.study),
        ),
        child: Column(
          children: [
            // Progress bar
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Theme.of(context).colorScheme.surface,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),

            // Flashcard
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
      ),
    );
  }

  Widget _buildCardFront(Flashcard card) {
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
          style: ResponsiveTypography.body2(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          card.front,
          style: ResponsiveTypography.headline2(context),
          textAlign: TextAlign.center,
        ),
        if (card.topic.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              card.topic,
              style: ResponsiveTypography.label2(context).copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCardBack(Flashcard card) {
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
          style: ResponsiveTypography.body2(context).copyWith(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          card.back,
          style: ResponsiveTypography.headline2(context),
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
            foregroundColor: Colors.white,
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
            onPressed:
                _currentIndex < widget.flashcards.length - 1 ? _nextCard : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }
}

class SessionCompleteContent extends StatelessWidget {
  const SessionCompleteContent({
    super.key,
    required this.totalCards,
    required this.correctAnswers,
    required this.accuracy,
    required this.duration,
  });
  final int totalCards;
  final int correctAnswers;
  final int accuracy;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Great work on your study session!',
          style: ResponsiveTypography.body1(context),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _buildStatItem(context, 'Cards Reviewed', totalCards.toString()),
        _buildStatItem(
            context, 'Correct Answers', '$correctAnswers/$totalCards'),
        _buildStatItem(context, 'Accuracy', '$accuracy%'),
        _buildStatItem(context, 'Time Spent', _formatDuration(duration)),
        const SizedBox(height: 24),
        GlasmorphicCard(
          blur: 15,
          opacity: 0.7,
          borderRadius: 12,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.amber, size: 32),
                const SizedBox(height: 8),
                Text(
                  'Keep up the great work!',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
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
          Text(label, style: ResponsiveTypography.body2(context)),
          Text(
            value,
            style: ResponsiveTypography.title2(context).copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}

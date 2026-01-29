// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/study_provider.dart';
import '../../models/flashcard.dart';
import '../../models/subject.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
// duplicate import removed

class FlashcardPlayerScreen extends StatefulWidget {
  const FlashcardPlayerScreen({
    super.key,
    required this.subject,
    required this.flashcards,
  });
  final Subject subject;
  final List<Flashcard> flashcards;

  @override
  State<FlashcardPlayerScreen> createState() => _FlashcardPlayerScreenState();
}

class _FlashcardPlayerScreenState extends State<FlashcardPlayerScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _showAnswer = false;
  final Map<String, CardRating> _ratings = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(
      begin: 0,
      end: 1,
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
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _isFlipped = !_isFlipped;
      _showAnswer = _isFlipped;
    });
  }

  void _rateCard(CardRating rating) {
    if (_currentIndex >= widget.flashcards.length) return;

    final flashcard = widget.flashcards[_currentIndex];
    _ratings[flashcard.id] = rating;

    // Persist rating via provider API
    context.read<StudyProvider>().submitFlashcardRating(
          flashcardId: flashcard.id,
          rating: rating.toString().split('.').last,
        );

    // Move to next card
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
        _showAnswer = false;
      });
      _flipController.reset();
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _completeSession() {
    final int correctCount = _ratings.values
        .where(
            (rating) => rating == CardRating.good || rating == CardRating.easy)
        .length;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Session Complete! 🎉'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('You reviewed ${widget.flashcards.length} cards'),
            const SizedBox(height: 8),
            Text('Correct: $correctCount/${widget.flashcards.length}'),
            const SizedBox(height: 8),
            Text(
              'Accuracy: ${((correctCount / widget.flashcards.length) * 100).round()}%',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to subject screen
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.subject.name,
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            // Progress bar
            LinearProgressIndicator(
              value: (_currentIndex + 1) / widget.flashcards.length,
              backgroundColor: Theme.of(context).colorScheme.surface,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),

            // Flashcard
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                    _isFlipped = false;
                    _showAnswer = false;
                  });
                  _flipController.reset();
                },
                itemCount: widget.flashcards.length,
                itemBuilder: (context, index) {
                  return _buildFlashcard(widget.flashcards[index]);
                },
              ),
            ),

            // Navigation and rating buttons
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Card counter
                    Text(
                      'Card ${_currentIndex + 1} of ${widget.flashcards.length}',
                      style: ResponsiveTypography.body1(context).copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Rating buttons
                    if (_showAnswer) ...[
                      Text(
                        'How well did you know this?',
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Use Wrap instead of Row to prevent overflow
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceEvenly,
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
                    ] else ...[
                      ElevatedButton.icon(
                        onPressed: _flipCard,
                        icon: const Icon(Icons.flip),
                        label: const Text('Show Answer'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcard(Flashcard flashcard) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final isShowingFront = _flipAnimation.value < 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(_flipAnimation.value * 3.14159),
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: isShowingFront
                      ? _buildCardFront(flashcard)
                      : _buildCardBack(flashcard),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardFront(Flashcard flashcard) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Text(
            flashcard.front,
            style: ResponsiveTypography.headline3(context).copyWith(
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          Text(
            'Tap to reveal answer',
            style: ResponsiveTypography.body2(context).copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardBack(Flashcard flashcard) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Text(
            flashcard.back,
            style: ResponsiveTypography.headline3(context).copyWith(
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // Calculate time estimate for each rating
  String _getTimeEstimate(CardRating rating) {
    if (_currentIndex >= widget.flashcards.length) return '';

    final flashcard = widget.flashcards[_currentIndex];
    final reviewCount = flashcard.reviewCount;
    final easeFactor = flashcard.easeFactor;

    switch (rating) {
      case CardRating.again:
        return '1 min';
      case CardRating.hard:
        return '10 min';
      case CardRating.good:
        if (reviewCount == 0) {
          return '1 day';
        } else if (reviewCount == 1) {
          return '6 days';
        } else {
          final days = (easeFactor * (reviewCount - 1)).round();
          return days == 1 ? '1 day' : '$days days';
        }
      case CardRating.easy:
        if (reviewCount == 0) {
          return '4 days';
        } else if (reviewCount == 1) {
          return '6 days';
        } else {
          final days = (easeFactor * (reviewCount - 1) * 1.3).round();
          return days == 1 ? '1 day' : '$days days';
        }
    }
  }

  Widget _buildRatingButton(
      String label, CardRating rating, Color color, IconData icon) {
    final timeEstimate = _getTimeEstimate(rating);

    return SizedBox(
      width: 80, // Fixed width for each button
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: IconButton(
              onPressed: () => _rateCard(rating),
              icon: Icon(icon, color: color),
              style: IconButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: ResponsiveTypography.body2(context).copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
          if (timeEstimate.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              timeEstimate,
              style: ResponsiveTypography.caption1(context).copyWith(
                color: color.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

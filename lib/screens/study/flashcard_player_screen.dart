// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/study_provider.dart';
import '../../models/flashcard.dart';
import '../../models/subject.dart';
import '../../models/group.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../services/group_chat_service.dart';
import '../../theme/app_theme.dart';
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

  void _previousCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _isFlipped = false;
        _showAnswer = false;
      });
      _flipController.reset();
      _pageController.previousPage(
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

  // Show group selector bottom sheet
  void _showGroupSelector() async {
    final currentFlashcard = widget.flashcards[_currentIndex];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _GroupSelectorSheet(
        flashcard: currentFlashcard,
        subject: widget.subject,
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
        actions: [
          // Share to Group button
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share to Group',
            onPressed: _showGroupSelector,
          ),
          Text('${_currentIndex + 1}/${widget.flashcards.length}'),
          const SizedBox(width: 16),
        ],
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
                    // Navigation buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: _currentIndex > 0 ? _previousCard : null,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Flexible(
                          child: Text(
                            'Card ${_currentIndex + 1} of ${widget.flashcards.length}',
                            style: ResponsiveTypography.body1(context),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          onPressed:
                              _currentIndex < widget.flashcards.length - 1
                                  ? _nextCard
                                  : null,
                          icon: const Icon(Icons.arrow_forward),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Rating buttons
                    if (_showAnswer) ...[
                      AppTheme.gradientText(
                        'How well did you know this?',
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.bold,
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.quiz,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 24),
        Text(
          'Question',
          style: ResponsiveTypography.body1(context).copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          flashcard.front,
          style: ResponsiveTypography.headline3(context).copyWith(
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Text(
          'Tap to reveal answer',
          style: ResponsiveTypography.body2(context).copyWith(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildCardBack(Flashcard flashcard) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lightbulb,
          size: 48,
          color: Theme.of(context).colorScheme.secondary,
        ),
        const SizedBox(height: 24),
        Text(
          'Answer',
          style: ResponsiveTypography.body1(context).copyWith(
            color: Theme.of(context).colorScheme.secondary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          flashcard.back,
          style: ResponsiveTypography.headline3(context).copyWith(
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        if (flashcard.topic.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              flashcard.topic,
              style: ResponsiveTypography.body2(context).copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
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

/// Group Selector Bottom Sheet
class _GroupSelectorSheet extends StatefulWidget {
  final Flashcard flashcard;
  final Subject subject;

  const _GroupSelectorSheet({
    required this.flashcard,
    required this.subject,
  });

  @override
  State<_GroupSelectorSheet> createState() => _GroupSelectorSheetState();
}

class _GroupSelectorSheetState extends State<_GroupSelectorSheet> {
  List<Group> _userGroups = [];
  bool _isLoading = true;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _loadUserGroups();
  }

  Future<void> _loadUserGroups() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final groupChatService = GroupChatService();
      final querySnapshot = await groupChatService.firestore
          .collection('groups')
          .where('members', arrayContains: userId)
          .get();

      final groups =
          querySnapshot.docs.map((doc) => Group.fromFirestore(doc)).toList();

      if (mounted) {
        setState(() {
          _userGroups = groups;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _shareToGroup(Group group) async {
    setState(() {
      _isSharing = true;
    });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      final groupChatService = GroupChatService();

      // Get card count from the deck
      final deckSnapshot = await groupChatService.firestore
          .collection('flashcards')
          .where('deckId', isEqualTo: widget.flashcard.deckId)
          .get();

      final cardCount = deckSnapshot.docs.length;

      await groupChatService.shareFlashcard(
        groupId: group.id,
        senderId: userId,
        flashcardId: widget.flashcard.id,
        deckId: widget.flashcard.deckId,
        deckName: widget.subject.name,
        subject: widget.subject.name,
        question: widget.flashcard.front,
        cardCount: cardCount,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Shared to ${group.name}'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.share, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Share to Group',
                        style: AppTheme.headline2.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select a group to share this flashcard',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Group list
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            )
          else if (_userGroups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  Icon(Icons.groups_outlined,
                      size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No groups yet',
                    style: AppTheme.headline3.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join a group to share flashcards',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _userGroups.length,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemBuilder: (context, index) {
                  final group = _userGroups[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppTheme.primaryColor.withValues(alpha: 0.1),
                      child: Text(
                        group.icon,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    title: Text(
                      group.name,
                      style: AppTheme.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${group.memberCount} members • ${group.subject}',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    trailing: _isSharing
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: AppTheme.textSecondary,
                          ),
                    onTap: _isSharing ? null : () => _shareToGroup(group),
                  );
                },
              ),
            ),

          // Bottom padding
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

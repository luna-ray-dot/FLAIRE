import 'package:flutter/material.dart';
import '../../widgets/ui/glass_card.dart';

/// Universal Review Flashcard Widget
/// Beautiful, interactive flashcard for displaying review content:
/// - Failed exam questions with feedback
/// - Study notes and summaries
/// - Weak spot topics with examples
/// - Practice questions with explanations
class ReviewFlashcard extends StatefulWidget {
  const ReviewFlashcard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.frontContent,
    this.backContent,
    this.tags = const [],
    this.color,
    this.icon,
    this.onTap,
    this.actionButtons = const [],
    this.difficulty,
    this.subject,
  });

  final String title;
  final String subtitle;
  final Widget frontContent;
  final Widget? backContent;
  final List<String> tags;
  final Color? color;
  final IconData? icon;
  final VoidCallback? onTap;
  final List<FlashcardActionButton> actionButtons;
  final String? difficulty;
  final String? subject;

  @override
  State<ReviewFlashcard> createState() => _ReviewFlashcardState();
}

class _ReviewFlashcardState extends State<ReviewFlashcard>
    with SingleTickerProviderStateMixin {
  bool _isFlipped = false;
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    if (widget.backContent == null) return;

    if (_isFlipped) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = widget.color ?? Colors.blue;

    return GestureDetector(
      onTap: widget.backContent != null ? _flip : widget.onTap,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final angle = _animation.value * 3.14159; // 180 degrees in radians
          final isBack = _animation.value > 0.5;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: isBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.14159),
                    child: _buildCard(
                      cardColor,
                      isBack: true,
                    ),
                  )
                : _buildCard(cardColor, isBack: false),
          );
        },
      ),
    );
  }

  Widget _buildCard(Color cardColor, {required bool isBack}) {
    return GlassCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            color: cardColor.withValues(alpha: 0.3),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                if (widget.icon != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cardColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      widget.icon,
                      color: cardColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.backContent != null)
                  Icon(
                    _isFlipped ? Icons.flip_to_front : Icons.flip_to_back,
                    color: Colors.white.withValues(alpha: 0.5),
                    size: 20,
                  ),
              ],
            ),

            // Badges (difficulty, subject)
            if (widget.difficulty != null || widget.subject != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (widget.difficulty != null) ...[
                    _buildBadge(
                      widget.difficulty!,
                      _getDifficultyColor(widget.difficulty!),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (widget.subject != null)
                    _buildBadge(
                      widget.subject!,
                      Colors.purple,
                    ),
                ],
              ),
            ],

            const SizedBox(height: 16),
            const Divider(color: Colors.white24),
            const SizedBox(height: 16),

            // Content
            isBack && widget.backContent != null
                ? widget.backContent!
                : widget.frontContent,

            // Tags
            if (widget.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.tags.map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '#$tag',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // Action Buttons
            if (widget.actionButtons.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(color: Colors.white24),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.actionButtons.map((button) {
                  return ElevatedButton.icon(
                    onPressed: button.onPressed,
                    icon: Icon(button.icon, size: 18),
                    label: Text(button.label),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: button.color ?? cardColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}

/// Action button model for flashcards
class FlashcardActionButton {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  const FlashcardActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color,
  });
}

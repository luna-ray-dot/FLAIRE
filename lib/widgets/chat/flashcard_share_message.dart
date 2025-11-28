import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/groups/group_message.dart';
import '../../models/flashcard.dart';
import '../../theme/app_theme.dart';

/// Widget for displaying shared flashcards in group chat
/// Shows preview with subject, card count, and question snippet
class FlashcardShareMessage extends StatefulWidget {
  final GroupMessage message;
  final bool isCurrentUser;

  const FlashcardShareMessage({
    super.key,
    required this.message,
    required this.isCurrentUser,
  });

  @override
  State<FlashcardShareMessage> createState() => _FlashcardShareMessageState();
}

class _FlashcardShareMessageState extends State<FlashcardShareMessage> {
  Flashcard? _flashcard;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFlashcard();
  }

  Future<void> _loadFlashcard() async {
    try {
      final metadata = widget.message.metadata ?? {};
      final flashcardId = metadata['flashcardId'] as String?;

      if (flashcardId == null) {
        setState(() {
          _error = 'Invalid flashcard';
          _isLoading = false;
        });
        return;
      }

      final docSnapshot = await FirebaseFirestore.instance
          .collection('flashcards')
          .doc(flashcardId)
          .get();

      if (!docSnapshot.exists) {
        if (mounted) {
          setState(() {
            _error = 'Flashcard not found';
            _isLoading = false;
          });
        }
        return;
      }

      final flashcard = Flashcard.fromFirestore(docSnapshot);

      if (mounted) {
        setState(() {
          _flashcard = flashcard;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load flashcard';
          _isLoading = false;
        });
      }
    }
  }

  void _openFlashcard() {
    if (_flashcard == null) return;

    // Show flashcard preview dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Flashcard Preview'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Front:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(_flashcard!.front),
            const SizedBox(height: 16),
            Text(
              'Back:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(_flashcard!.back),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Color _getSubjectColor(String? subject) {
    if (subject == null) return AppTheme.primaryColor;

    final colors = {
      'Mathematics': const Color(0xFFE91E63),
      'Science': const Color(0xFF4CAF50),
      'English': const Color(0xFF2196F3),
      'History': const Color(0xFFFF9800),
      'Geography': const Color(0xFF9C27B0),
      'Physics': const Color(0xFF00BCD4),
      'Chemistry': const Color(0xFFCDDC39),
      'Biology': const Color(0xFF8BC34A),
    };

    return colors[subject] ?? AppTheme.secondaryColor;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingCard();
    }

    if (_error != null || _flashcard == null) {
      return _buildErrorCard();
    }

    return _buildFlashcardCard();
  }

  Widget _buildLoadingCard() {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(
                'Loading flashcard...',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      child: Card(
        elevation: 2,
        color: Colors.red.shade50,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _error ?? 'Flashcard not found',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.red.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlashcardCard() {
    final subject = widget.message.metadata?['subject'] as String? ?? 'Unknown';
    final cardCount = widget.message.metadata?['cardCount'] as int? ?? 0;
    final deckName =
        widget.message.metadata?['deckName'] as String? ?? 'Flashcard Deck';

    final subjectColor = _getSubjectColor(subject);
    final front = _flashcard!.front;
    final preview =
        front.length > 100 ? '${front.substring(0, 100)}...' : front;

    return GestureDetector(
      onTap: _openFlashcard,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              subjectColor.withValues(alpha: 0.1),
              subjectColor.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: subjectColor.withValues(alpha: 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Icon + Subject Badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          subjectColor,
                          subjectColor.withValues(alpha: 0.7)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.style,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: subjectColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            subject.toUpperCase(),
                            style: AppTheme.labelSmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          deckName,
                          style: AppTheme.bodySmall.copyWith(
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Question Preview
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: subjectColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  preview,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(height: 16),

              // Footer: Card Count + View Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Card Count Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: subjectColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: subjectColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.layers,
                          size: 16,
                          color: subjectColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$cardCount ${cardCount == 1 ? 'card' : 'cards'}',
                          style: AppTheme.labelMedium.copyWith(
                            color: subjectColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // View Deck Button
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          subjectColor,
                          subjectColor.withValues(alpha: 0.8)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: subjectColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View Deck',
                          style: AppTheme.labelMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

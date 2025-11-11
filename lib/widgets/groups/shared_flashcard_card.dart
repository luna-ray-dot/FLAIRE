import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/shared_flashcard_deck.dart';
import '../../config/responsive_typography.dart';

/// Card displaying a shared flashcard deck in group chat
class SharedFlashcardCard extends StatefulWidget {
  final SharedFlashcardDeck deck;
  final String currentUserId;
  final VoidCallback? onDeckSaved;

  const SharedFlashcardCard({
    super.key,
    required this.deck,
    required this.currentUserId,
    this.onDeckSaved,
  });

  @override
  State<SharedFlashcardCard> createState() => _SharedFlashcardCardState();
}

class _SharedFlashcardCardState extends State<SharedFlashcardCard> {
  bool _isSaving = false;
  bool _showPreview = false;

  @override
  Widget build(BuildContext context) {
    final canSave = widget.deck.canSave(widget.currentUserId);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.school,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.deck.deckName,
                        style: ResponsiveTypography.title2(context).copyWith(
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (widget.deck.subject != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.deck.subject!,
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Description
                if (widget.deck.description != null &&
                    widget.deck.description!.isNotEmpty) ...[
                  Text(
                    widget.deck.description!,
                    style: ResponsiveTypography.body1(context),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                ],

                // Card count and shared by info
                Row(
                  children: [
                    Icon(
                      Icons.style,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${widget.deck.cardCount} ${widget.deck.cardCount == 1 ? 'card' : 'cards'}',
                      style: ResponsiveTypography.body2(context).copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.person,
                      size: 18,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Shared by ${widget.deck.sharedByName}',
                        style: ResponsiveTypography.body2(context),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                // Preview cards
                if (_showPreview && widget.deck.previewCards.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    'Preview:',
                    style: ResponsiveTypography.label1(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...widget.deck.previewCards
                      .take(3)
                      .map((card) => _buildPreviewCard(card)),
                  if (widget.deck.previewCards.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '+ ${widget.deck.previewCards.length - 3} more cards',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],

                const SizedBox(height: 16),

                // Action buttons
                Row(
                  children: [
                    // Preview button
                    if (widget.deck.previewCards.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _showPreview = !_showPreview;
                          });
                        },
                        icon: Icon(
                          _showPreview
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        label: Text(_showPreview ? 'Hide' : 'Preview'),
                      ),

                    const Spacer(),

                    // Save button
                    if (canSave)
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveDeck,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download),
                        label:
                            Text(_isSaving ? 'Saving...' : 'Save to My Decks'),
                      )
                    else
                      Chip(
                        avatar: const Icon(Icons.check_circle, size: 18),
                        label: const Text('Your Deck'),
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(PreviewCard card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.crop_square,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Front:',
                style: ResponsiveTypography.label2(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            card.front,
            style: ResponsiveTypography.body2(context),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.crop_square,
                size: 16,
                color: Theme.of(context).colorScheme.secondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Back:',
                style: ResponsiveTypography.label2(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            card.back,
            style: ResponsiveTypography.body2(context),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Future<void> _saveDeck() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      // Save deck to user's collection
      final userDecksRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.currentUserId)
          .collection('flashcardDecks');

      // Check if deck already exists
      final existingDeck = await userDecksRef
          .where('originalDeckId', isEqualTo: widget.deck.deckId)
          .limit(1)
          .get();

      if (existingDeck.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You already have this deck saved!'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Create new deck with all cards from original
      final originalDeckDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.deck.sharedBy)
          .collection('flashcardDecks')
          .doc(widget.deck.deckId)
          .get();

      if (!originalDeckDoc.exists) {
        throw Exception('Original deck not found');
      }

      // Get all cards from original deck
      final cardsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.deck.sharedBy)
          .collection('flashcardDecks')
          .doc(widget.deck.deckId)
          .collection('cards')
          .get();

      // Create new deck
      final newDeckRef = await userDecksRef.add({
        'name': widget.deck.deckName,
        'subject': widget.deck.subject,
        'description': widget.deck.description,
        'cardCount': widget.deck.cardCount,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'originalDeckId': widget.deck.deckId,
        'sharedFrom': widget.deck.sharedBy,
        'sharedFromName': widget.deck.sharedByName,
      });

      // Copy all cards to new deck
      final batch = FirebaseFirestore.instance.batch();
      for (final cardDoc in cardsSnapshot.docs) {
        final cardData = cardDoc.data();
        final newCardRef = newDeckRef.collection('cards').doc();
        batch.set(newCardRef, {
          ...cardData,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved "${widget.deck.deckName}" to your decks!'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () {
                // Navigate to flashcards screen
                // This would be implemented based on your navigation structure
              },
            ),
          ),
        );
        widget.onDeckSaved?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving deck: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
}

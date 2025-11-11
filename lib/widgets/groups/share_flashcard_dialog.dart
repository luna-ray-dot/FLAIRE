import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/shared_flashcard_deck.dart';
import '../../config/responsive_typography.dart';

/// Dialog for selecting a flashcard deck to share in a group
class ShareFlashcardDialog extends StatefulWidget {
  final String userId;
  final String userName;
  final String groupId;

  const ShareFlashcardDialog({
    super.key,
    required this.userId,
    required this.userName,
    required this.groupId,
  });

  @override
  State<ShareFlashcardDialog> createState() => _ShareFlashcardDialogState();
}

class _ShareFlashcardDialogState extends State<ShareFlashcardDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedDeckId;
  bool _isSharing = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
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
                    child: Text(
                      'Share Flashcards',
                      style: ResponsiveTypography.title1(context).copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search your decks...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase();
                  });
                },
              ),
            ),

            // Deck list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.userId)
                    .collection('flashcardDecks')
                    .orderBy('updatedAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading decks',
                            style: ResponsiveTypography.body1(context),
                          ),
                        ],
                      ),
                    );
                  }

                  var decks = snapshot.data?.docs ?? [];

                  // Filter by search query
                  if (_searchQuery.isNotEmpty) {
                    decks = decks.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final name =
                          (data['name'] as String?)?.toLowerCase() ?? '';
                      final subject =
                          (data['subject'] as String?)?.toLowerCase() ?? '';
                      return name.contains(_searchQuery) ||
                          subject.contains(_searchQuery);
                    }).toList();
                  }

                  if (decks.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _searchQuery.isEmpty
                                ? Icons.school_outlined
                                : Icons.search_off,
                            size: 64,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isEmpty
                                ? 'No flashcard decks yet'
                                : 'No decks matching "$_searchQuery"',
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (_searchQuery.isEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Create some flashcards first!',
                              style: ResponsiveTypography.caption1(context)
                                  .copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: decks.length,
                    itemBuilder: (context, index) {
                      final deckDoc = decks[index];
                      final deckData = deckDoc.data() as Map<String, dynamic>;
                      final deckId = deckDoc.id;
                      final isSelected = _selectedDeckId == deckId;

                      return _buildDeckTile(
                        deckId: deckId,
                        deckData: deckData,
                        isSelected: isSelected,
                      );
                    },
                  );
                },
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isSharing ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _selectedDeckId == null || _isSharing
                        ? null
                        : _shareDeck,
                    icon: _isSharing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    label: Text(_isSharing ? 'Sharing...' : 'Share'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckTile({
    required String deckId,
    required Map<String, dynamic> deckData,
    required bool isSelected,
  }) {
    final name = deckData['name'] as String? ?? 'Untitled Deck';
    final subject = deckData['subject'] as String?;
    final cardCount = deckData['cardCount'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isSelected
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).cardColor,
      elevation: isSelected ? 3 : 1,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedDeckId = isSelected ? null : deckId;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Selection indicator
              Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
              ),
              const SizedBox(width: 16),

              // Deck icon
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.school,
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 12),

              // Deck info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: ResponsiveTypography.body1(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (subject != null) ...[
                          Text(
                            subject,
                            style: ResponsiveTypography.caption1(context),
                          ),
                          const SizedBox(width: 8),
                          Text('•',
                              style: ResponsiveTypography.caption1(context)),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          '$cardCount ${cardCount == 1 ? 'card' : 'cards'}',
                          style: ResponsiveTypography.caption1(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Arrow indicator for selected
              if (isSelected)
                Icon(
                  Icons.arrow_forward,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareDeck() async {
    if (_selectedDeckId == null || _isSharing) return;

    setState(() {
      _isSharing = true;
    });

    try {
      // Get deck data
      final deckDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('flashcardDecks')
          .doc(_selectedDeckId)
          .get();

      if (!deckDoc.exists) {
        throw Exception('Deck not found');
      }

      final deckData = deckDoc.data()!;

      // Get preview cards (first 3 cards)
      final cardsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('flashcardDecks')
          .doc(_selectedDeckId)
          .collection('cards')
          .limit(3)
          .get();

      final previewCards = cardsSnapshot.docs.map((doc) {
        final data = doc.data();
        return PreviewCard(
          front: data['front'] as String? ?? '',
          back: data['back'] as String? ?? '',
        );
      }).toList();

      // Create shared deck message
      final messageRef = await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .collection('messages')
          .add({
        'type': 'flashcardDeck',
        'senderId': widget.userId,
        'senderName': widget.userName,
        'timestamp': FieldValue.serverTimestamp(),
        'deckId': _selectedDeckId,
        'deckName': deckData['name'] as String,
        'subject': deckData['subject'] as String?,
        'description': deckData['description'] as String?,
        'cardCount': deckData['cardCount'] as int,
        'previewCards': previewCards.map((card) => card.toMap()).toList(),
      });

      if (mounted) {
        Navigator.of(context).pop(messageRef.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing deck: $e'),
            backgroundColor: Colors.red,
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
}

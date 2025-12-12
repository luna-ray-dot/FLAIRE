import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../core/services/service_registry.dart';

/// Flashcard data model - Concept Test Format (LEARN-THEN-TEST)
class Flashcard {
  final String id;
  final String deckId;
  final String front; // Legacy: will be mapped to conceptNotes
  final String back; // Legacy: will be mapped to question
  final Map<String, dynamic>? metadata;

  // Concept-Test Format Fields (LEARN-THEN-TEST model)
  final String? concept; // Concept title/name
  final String? conceptNotes; // Study material (displayed on FRONT)
  final String? example; // Practical application example
  final String? question; // Question text (displayed on BACK)
  final List<String>? options; // MCQ options (A, B, C, D)
  final int? correctAnswerIndex; // Index of correct option (0-3)
  final String? explanation; // Why the answer is correct
  final String type; // 'concept_test' (default) or 'basic'

  // SM-2 Algorithm properties
  double easeFactor;
  int repetitions;
  int interval;
  DateTime? nextReview;
  DateTime? lastReviewed;

  Flashcard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    this.metadata,
    // Concept-test fields
    this.concept,
    this.conceptNotes,
    this.example,
    this.question,
    this.options,
    this.correctAnswerIndex,
    this.explanation,
    this.type = 'concept_test',
    // SM-2 fields
    this.easeFactor = 2.5,
    this.repetitions = 0,
    this.interval = 0,
    this.nextReview,
    this.lastReviewed,
  });

  /// Check if this is a concept-test flashcard
  bool get isConceptTest => type == 'concept_test' || conceptNotes != null;

  /// Get display content for FRONT of card (LEARNING PHASE)
  String get displayContent => conceptNotes ?? front;

  /// Get test content for BACK of card (TESTING PHASE)
  String get testContent => question ?? back;

  /// Get correct answer text
  String? get correctAnswer {
    if (options != null &&
        correctAnswerIndex != null &&
        correctAnswerIndex! >= 0 &&
        correctAnswerIndex! < options!.length) {
      return options![correctAnswerIndex!];
    }
    return null;
  }

  // Serialization for offline storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'deckId': deckId,
        'front': front,
        'back': back,
        'metadata': metadata,
        // Concept-test fields
        'concept': concept,
        'conceptNotes': conceptNotes,
        'example': example,
        'question': question,
        'options': options,
        'correctAnswerIndex': correctAnswerIndex,
        'explanation': explanation,
        'type': type,
        // SM-2 fields
        'easeFactor': easeFactor,
        'repetitions': repetitions,
        'interval': interval,
        'nextReview': nextReview?.toIso8601String(),
        'lastReviewed': lastReviewed?.toIso8601String(),
      };

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
        id: json['id'] as String,
        deckId: json['deckId'] as String,
        front:
            json['front'] as String? ?? json['conceptNotes'] as String? ?? '',
        back: json['back'] as String? ?? json['question'] as String? ?? '',
        metadata: json['metadata'] as Map<String, dynamic>?,
        // Concept-test fields
        concept: json['concept'] as String?,
        conceptNotes:
            json['conceptNotes'] as String? ?? json['front'] as String?,
        example: json['example'] as String?,
        question: json['question'] as String? ?? json['back'] as String?,
        options: (json['options'] as List<dynamic>?)?.cast<String>(),
        correctAnswerIndex: json['correctAnswerIndex'] as int?,
        explanation: json['explanation'] as String?,
        type: json['type'] as String? ?? 'concept_test',
        // SM-2 fields
        easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
        repetitions: json['repetitions'] as int? ?? 0,
        interval: json['interval'] as int? ?? 0,
        nextReview: json['nextReview'] != null
            ? DateTime.parse(json['nextReview'] as String)
            : null,
        lastReviewed: json['lastReviewed'] != null
            ? DateTime.parse(json['lastReviewed'] as String)
            : null,
      );
}

/// Flashcard deck data model
class FlashcardDeck {
  final String id;
  final String title;
  final String? description;
  final List<String>? tags;
  final DateTime created;
  DateTime? lastStudied;

  FlashcardDeck({
    required this.id,
    required this.title,
    this.description,
    this.tags,
    required this.created,
    this.lastStudied,
  });

  // Serialization for offline storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'tags': tags,
        'created': created.toIso8601String(),
        'lastStudied': lastStudied?.toIso8601String(),
      };

  factory FlashcardDeck.fromJson(Map<String, dynamic> json) => FlashcardDeck(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        tags: (json['tags'] as List<dynamic>?)?.cast<String>(),
        created: DateTime.parse(json['created'] as String),
        lastStudied: json['lastStudied'] != null
            ? DateTime.parse(json['lastStudied'] as String)
            : null,
      );
}

/// Flashcards Service - Manages flashcard decks and spaced repetition
class FlashcardsService implements Disposable {
  // In-memory storage
  final Map<String, FlashcardDeck> _decks = {};
  final Map<String, List<Flashcard>> _deckCards = {};

  // Offline storage keys
  static const String _decksOfflineKey = 'offline_flashcard_decks';
  static const String _cardsOfflineKey = 'offline_flashcard_cards';
  static const String _lastSyncKey = 'flashcards_last_sync';

  FlashcardsService() {
    _loadFromLocalCache();
  }

  /// Create a new flashcard deck
  Future<String> createDeck({
    required String title,
    String? description,
    List<String>? tags,
  }) async {
    debugPrint('FlashcardsService: Creating deck: $title');

    final deckId = 'deck_${DateTime.now().millisecondsSinceEpoch}';
    final deck = FlashcardDeck(
      id: deckId,
      title: title,
      description: description,
      tags: tags,
      created: DateTime.now(),
    );

    _decks[deckId] = deck;
    _deckCards[deckId] = [];

    await _saveToLocalCache(); // Save to offline storage

    return deckId;
  }

  /// Add a flashcard to a deck (Concept-Test Format)
  Future<String> addCard({
    required String deckId,
    required String front,
    required String back,
    Map<String, dynamic>? metadata,
    // Concept-test fields (LEARN-THEN-TEST model)
    String? concept,
    String? conceptNotes,
    String? example,
    String? question,
    List<String>? options,
    int? correctAnswerIndex,
    String? explanation,
  }) async {
    debugPrint('FlashcardsService: Adding concept-test card to deck: $deckId');

    if (!_decks.containsKey(deckId)) {
      throw Exception('Deck not found: $deckId');
    }

    final cardId = 'card_${DateTime.now().millisecondsSinceEpoch}';
    final card = Flashcard(
      id: cardId,
      deckId: deckId,
      front: front,
      back: back,
      metadata: metadata,
      // Use provided concept-test fields or derive from front/back
      concept: concept,
      conceptNotes: conceptNotes ?? front, // Map front to conceptNotes
      example: example,
      question: question ?? back, // Map back to question
      options: options,
      correctAnswerIndex: correctAnswerIndex,
      explanation: explanation,
      type: 'concept_test',
      nextReview: DateTime.now(), // Available for immediate review
    );

    _deckCards[deckId]!.add(card);

    await _saveToLocalCache(); // Save to offline storage

    return cardId;
  }

  /// Get next card for review using SM-2 spaced repetition algorithm
  /// Returns card in Concept-Test Format (LEARN-THEN-TEST)
  Future<Map<String, dynamic>?> getNextCard(String deckId) async {
    debugPrint('FlashcardsService: Getting next card from deck: $deckId');

    final cards = _deckCards[deckId];
    if (cards == null || cards.isEmpty) {
      return null;
    }

    final now = DateTime.now();

    // Find cards due for review
    final dueCards = cards.where((card) {
      if (card.nextReview == null) return true;
      return card.nextReview!.isBefore(now) ||
          card.nextReview!.isAtSameMomentAs(now);
    }).toList();

    if (dueCards.isEmpty) {
      // Find next card to be reviewed
      final sortedCards = cards.where((c) => c.nextReview != null).toList()
        ..sort((a, b) => a.nextReview!.compareTo(b.nextReview!));

      if (sortedCards.isEmpty) return null;

      final nextCard = sortedCards.first;
      return _cardToConceptTestMap(nextCard,
          nextReviewIn: nextCard.nextReview!.difference(now).inMinutes);
    }

    // Return the first due card in concept-test format
    final card = dueCards.first;
    return _cardToConceptTestMap(card);
  }

  /// Convert a Flashcard to concept-test map format
  Map<String, dynamic> _cardToConceptTestMap(Flashcard card,
      {int? nextReviewIn}) {
    return {
      'id': card.id,
      // Legacy fields (for backward compatibility)
      'front': card.front,
      'back': card.back,
      'metadata': card.metadata,
      // Concept-Test Format Fields (LEARN-THEN-TEST)
      'isConceptTest': card.isConceptTest,
      'type': card.type,
      'concept': card.concept,
      'conceptNotes': card.displayContent, // FRONT: Study material
      'example': card.example,
      'question': card.testContent, // BACK: Test question
      'options': card.options,
      'correctAnswerIndex': card.correctAnswerIndex,
      'correctAnswer': card.correctAnswer,
      'explanation': card.explanation,
      // SM-2 Algorithm fields
      'repetitions': card.repetitions,
      'easeFactor': card.easeFactor,
      'interval': card.interval,
      if (nextReviewIn != null) 'nextReviewIn': nextReviewIn,
    };
  }

  /// Record card review result using SM-2 algorithm
  Future<void> recordReview({
    required String cardId,
    required int difficulty, // 1-5 scale (1=hard, 5=easy)
    required int timeSpent,
  }) async {
    debugPrint('FlashcardsService: Recording review for card: $cardId');

    // Find the card
    Flashcard? targetCard;
    for (final cards in _deckCards.values) {
      targetCard = cards.cast<Flashcard?>().firstWhere(
            (c) => c?.id == cardId,
            orElse: () => null,
          );
      if (targetCard != null) break;
    }

    if (targetCard == null) {
      throw Exception('Card not found: $cardId');
    }

    // Apply SM-2 algorithm
    _applySM2Algorithm(targetCard, difficulty);

    // Update last reviewed time
    targetCard.lastReviewed = DateTime.now();

    // Update deck's last studied time
    final deck = _decks[targetCard.deckId];
    if (deck != null) {
      deck.lastStudied = DateTime.now();
    }

    await _saveToLocalCache(); // Save to offline storage
  }

  /// Apply SM-2 spaced repetition algorithm
  void _applySM2Algorithm(Flashcard card, int quality) {
    // quality: 1-5 scale
    // 1-2: Incorrect, 3: Difficult, 4: Good, 5: Easy

    if (quality < 3) {
      // Reset card if quality is too low
      card.repetitions = 0;
      card.interval = 0;
      card.nextReview = DateTime.now().add(const Duration(minutes: 10));
    } else {
      if (card.repetitions == 0) {
        card.interval = 1;
      } else if (card.repetitions == 1) {
        card.interval = 6;
      } else {
        card.interval = (card.interval * card.easeFactor).round();
      }

      card.repetitions++;
      card.nextReview = DateTime.now().add(Duration(days: card.interval));
    }

    // Update ease factor
    card.easeFactor += (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));

    // Ensure ease factor doesn't go below 1.3
    if (card.easeFactor < 1.3) {
      card.easeFactor = 1.3;
    }
  }

  /// Get deck statistics
  Future<Map<String, dynamic>> getDeckStats(String deckId) async {
    debugPrint('FlashcardsService: Fetching stats for deck: $deckId');

    final cards = _deckCards[deckId];
    if (cards == null) {
      return {
        'deckId': deckId,
        'totalCards': 0,
        'cardsToReview': 0,
        'masteredCards': 0,
        'averageRetention': 0.0,
      };
    }

    final now = DateTime.now();
    final cardsToReview = cards.where((card) {
      if (card.nextReview == null) return true;
      return card.nextReview!.isBefore(now);
    }).length;

    // Consider mastered if repetitions >= 5 and ease factor >= 2.5
    final masteredCards = cards
        .where((card) => card.repetitions >= 5 && card.easeFactor >= 2.5)
        .length;

    // Calculate average retention (based on ease factors)
    final totalEase =
        cards.fold<double>(0, (sum, card) => sum + card.easeFactor);
    final averageRetention =
        cards.isEmpty ? 0.0 : (totalEase / cards.length) / 2.5 * 100;

    return {
      'deckId': deckId,
      'totalCards': cards.length,
      'cardsToReview': cardsToReview,
      'masteredCards': masteredCards,
      'averageRetention': averageRetention.clamp(0.0, 100.0),
      'newCards': cards.where((c) => c.repetitions == 0).length,
      'learningCards':
          cards.where((c) => c.repetitions > 0 && c.repetitions < 5).length,
    };
  }

  /// Get all decks
  Future<List<Map<String, dynamic>>> getAllDecks() async {
    return _decks.values
        .map((deck) => {
              'id': deck.id,
              'title': deck.title,
              'description': deck.description,
              'tags': deck.tags,
              'created': deck.created.toIso8601String(),
              'lastStudied': deck.lastStudied?.toIso8601String(),
              'cardCount': _deckCards[deck.id]?.length ?? 0,
            })
        .toList();
  }

  /// Get all flashcards across all decks
  List<Flashcard> getAllFlashcards() {
    final allCards = <Flashcard>[];
    for (final cards in _deckCards.values) {
      allCards.addAll(cards);
    }
    return allCards;
  }

  /// Delete a deck
  Future<void> deleteDeck(String deckId) async {
    _decks.remove(deckId);
    _deckCards.remove(deckId);
    await _saveToLocalCache(); // Save after deletion
    debugPrint('FlashcardsService: Deleted deck: $deckId');
  }

  // ============================================================================
  // OFFLINE STORAGE METHODS
  // ============================================================================

  /// Save all flashcards and decks to local cache (SharedPreferences)
  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save decks
      final decksJson = _decks.values.map((deck) => deck.toJson()).toList();
      await prefs.setString(_decksOfflineKey, jsonEncode(decksJson));

      // Save cards (flatten all deck cards into one structure)
      final allCardsJson = <String, dynamic>{};
      _deckCards.forEach((deckId, cards) {
        allCardsJson[deckId] = cards.map((card) => card.toJson()).toList();
      });
      await prefs.setString(_cardsOfflineKey, jsonEncode(allCardsJson));

      // Save last sync time
      await prefs.setString(
        _lastSyncKey,
        DateTime.now().toIso8601String(),
      );

      debugPrint(
          'FlashcardsService: Saved ${_decks.length} decks to offline cache');
    } catch (e) {
      debugPrint('FlashcardsService: Error saving to cache: $e');
    }
  }

  /// Load flashcards and decks from local cache
  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load decks
      final decksJson = prefs.getString(_decksOfflineKey);
      if (decksJson != null) {
        final List<dynamic> decksList = jsonDecode(decksJson);
        _decks.clear();
        for (final deckJson in decksList) {
          final deck = FlashcardDeck.fromJson(deckJson as Map<String, dynamic>);
          _decks[deck.id] = deck;
        }
      }

      // Load cards
      final cardsJson = prefs.getString(_cardsOfflineKey);
      if (cardsJson != null) {
        final Map<String, dynamic> allCards = jsonDecode(cardsJson);
        _deckCards.clear();
        allCards.forEach((deckId, cardsList) {
          final cards = (cardsList as List<dynamic>)
              .map((cardJson) =>
                  Flashcard.fromJson(cardJson as Map<String, dynamic>))
              .toList();
          _deckCards[deckId] = cards;
        });
      }

      final lastSync = prefs.getString(_lastSyncKey);
      debugPrint(
          'FlashcardsService: Loaded ${_decks.length} decks from offline cache (last sync: $lastSync)');
    } catch (e) {
      debugPrint('FlashcardsService: Error loading from cache: $e');
    }
  }

  /// Get last sync time
  Future<DateTime?> getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSyncStr = prefs.getString(_lastSyncKey);
      if (lastSyncStr != null) {
        return DateTime.parse(lastSyncStr);
      }
    } catch (e) {
      debugPrint('FlashcardsService: Error getting last sync time: $e');
    }
    return null;
  }

  /// Check if offline cache exists
  Future<bool> hasOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_decksOfflineKey);
    } catch (e) {
      debugPrint('FlashcardsService: Error checking cache: $e');
      return false;
    }
  }

  /// Clear offline cache
  Future<void> clearOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_decksOfflineKey);
      await prefs.remove(_cardsOfflineKey);
      await prefs.remove(_lastSyncKey);
      debugPrint('FlashcardsService: Cleared offline cache');
    } catch (e) {
      debugPrint('FlashcardsService: Error clearing cache: $e');
    }
  }

  /// Sync flashcards - in a real app, this would sync with Firestore
  /// For now, it just saves to local cache
  Future<void> syncFlashcards() async {
    await _saveToLocalCache();
    debugPrint('FlashcardsService: Synced flashcards to offline storage');
  }

  @override
  void dispose() {
    _decks.clear();
    _deckCards.clear();
    debugPrint('FlashcardsService: Disposed');
  }
}

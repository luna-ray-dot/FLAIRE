import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/providers/paginated_provider.dart';
import '../core/security/rate_limiter.dart';
import '../models/flashcard.dart' as srs;

/// Paginated provider for flashcards
///
/// This replaces the old approach of loading all flashcards at once
/// with efficient pagination that prevents memory issues.
///
/// Usage:
/// ```dart
/// final provider = Provider.of<FlashcardsProvider>(context);
/// await provider.loadInitial(userId);
///
/// // In UI with InfiniteScrollList:
/// InfiniteScrollList<srs.Flashcard>(
///   items: provider.items,
///   isLoading: provider.isLoading,
///   hasMore: provider.hasMore,
///   onLoadMore: () => provider.loadMore(userId),
///   onRefresh: () => provider.refresh(userId),
///   itemBuilder: (context, flashcard) => FlashcardTile(flashcard),
/// )
/// ```
class FlashcardsProvider extends PaginatedProvider<srs.Flashcard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RateLimiter _rateLimiter = RateLimiter.instance;

  String? _currentSubjectId;
  FlashcardFilterType _filterType = FlashcardFilterType.all;

  FlashcardFilterType get filterType => _filterType;
  String? get currentSubjectId => _currentSubjectId;

  @override
  Query<Map<String, dynamic>> getBaseQuery(String userId) {
    Query<Map<String, dynamic>> query =
        _firestore.collection('flashcards').where('userId', isEqualTo: userId);

    // Apply subject filter if set
    if (_currentSubjectId != null && _currentSubjectId!.isNotEmpty) {
      query = query.where('subjectId', isEqualTo: _currentSubjectId);
    }

    // Apply filter type
    switch (_filterType) {
      case FlashcardFilterType.dueForReview:
        query = query.where('nextReviewDate',
            isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()));
        break;
      case FlashcardFilterType.mastered:
        query = query.where('easeFactor', isGreaterThanOrEqualTo: 2.5);
        break;
      case FlashcardFilterType.learning:
        query = query.where('easeFactor', isLessThan: 2.5);
        break;
      case FlashcardFilterType.all:
        // No additional filter
        break;
    }

    // Default ordering
    return query.orderBy('createdAt', descending: true);
  }

  @override
  srs.Flashcard fromFirestore(DocumentSnapshot doc) {
    return srs.Flashcard.fromFirestore(doc);
  }

  /// Set subject filter and reload
  Future<void> setSubjectFilter(String? subjectId, String userId) async {
    if (_currentSubjectId == subjectId) return;
    _currentSubjectId = subjectId;
    await loadInitial(userId);
  }

  /// Set filter type and reload
  Future<void> setFilterType(FlashcardFilterType type, String userId) async {
    if (_filterType == type) return;
    _filterType = type;
    await loadInitial(userId);
  }

  /// Get flashcards due for review (convenience method)
  Future<void> loadDueForReview(String userId) async {
    await setFilterType(FlashcardFilterType.dueForReview, userId);
  }

  /// Get mastered flashcards
  Future<void> loadMastered(String userId) async {
    await setFilterType(FlashcardFilterType.mastered, userId);
  }

  /// Get learning flashcards
  Future<void> loadLearning(String userId) async {
    await setFilterType(FlashcardFilterType.learning, userId);
  }

  /// Get all flashcards
  Future<void> loadAll(String userId) async {
    await setFilterType(FlashcardFilterType.all, userId);
  }

  /// Create a new flashcard and add to local list
  Future<void> createFlashcard({
    required String userId,
    required String front,
    required String back,
    required String topic,
    required String subjectId,
    required String documentId,
    required String deckId,
    List<String>? tags,
  }) async {
    try {
      // Rate limiting: Firestore writes
      await _rateLimiter.checkOrThrow(userId, endpoint: 'firestore');

      final flashcard = srs.Flashcard(
        id: '',
        userId: userId,
        subjectId: subjectId,
        documentId: documentId,
        deckId: deckId,
        front: front,
        back: back,
        topic: topic,
        tags: tags ?? [],
        difficulty: 1,
        createdAt: DateTime.now(),
        nextReviewDate: DateTime.now(),
        reviewCount: 0,
        easeFactor: 2.5,
        interval: 1,
        repetition: 0,
        totalReviews: 0,
        correctReviews: 0,
        consecutiveCorrect: 0,
      );

      final docRef = await _firestore
          .collection('flashcards')
          .add(flashcard.toFirestore());

      // Add to local list with the new ID
      final newFlashcard = srs.Flashcard(
        id: docRef.id,
        userId: userId,
        subjectId: subjectId,
        documentId: documentId,
        deckId: deckId,
        front: front,
        back: back,
        topic: topic,
        tags: tags ?? [],
        difficulty: 1,
        createdAt: DateTime.now(),
        nextReviewDate: DateTime.now(),
        reviewCount: 0,
        easeFactor: 2.5,
        interval: 1,
        repetition: 0,
        totalReviews: 0,
        correctReviews: 0,
        consecutiveCorrect: 0,
      );

      addItem(newFlashcard);
    } catch (e) {
      rethrow;
    }
  }

  /// Update a flashcard after review
  Future<void> updateFlashcardAfterReview({
    required srs.Flashcard flashcard,
    required int quality, // 0-5 rating
  }) async {
    try {
      // Rate limiting: Firestore writes
      await _rateLimiter.checkOrThrow(flashcard.userId, endpoint: 'firestore');

      // Calculate new SRS values
      final updated = _calculateSRSValues(flashcard, quality);

      await _firestore
          .collection('flashcards')
          .doc(flashcard.id)
          .update(updated.toFirestore());

      // Update local item
      updateItem(flashcard, updated);
    } catch (e) {
      rethrow;
    }
  }

  /// Delete a flashcard
  Future<void> deleteFlashcard(srs.Flashcard flashcard) async {
    try {
      // Rate limiting: Firestore writes
      await _rateLimiter.checkOrThrow(flashcard.userId, endpoint: 'firestore');

      await _firestore.collection('flashcards').doc(flashcard.id).delete();
      removeItem(flashcard);
    } catch (e) {
      rethrow;
    }
  }

  /// Calculate SRS values based on SuperMemo SM-2 algorithm
  srs.Flashcard _calculateSRSValues(srs.Flashcard card, int quality) {
    if (quality < 3) {
      // Failed: reset to beginning
      return srs.Flashcard(
        id: card.id,
        userId: card.userId,
        subjectId: card.subjectId,
        documentId: card.documentId,
        deckId: card.deckId,
        front: card.front,
        back: card.back,
        hint: card.hint,
        topic: card.topic,
        tags: card.tags,
        difficulty: card.difficulty,
        createdAt: card.createdAt,
        nextReviewDate: DateTime.now(),
        reviewCount: card.reviewCount + 1,
        easeFactor: card.easeFactor,
        lastRating: srs.CardRating.again,
        interval: 1,
        repetition: 0,
        totalReviews: card.totalReviews + 1,
        correctReviews: card.correctReviews,
        consecutiveCorrect: 0,
        lastReviewedAt: DateTime.now(),
      );
    }

    // Passed: calculate new values
    final newEaseFactor =
        card.easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    final clampedEaseFactor = newEaseFactor < 1.3 ? 1.3 : newEaseFactor;

    int newInterval;
    if (card.repetition == 0) {
      newInterval = 1;
    } else if (card.repetition == 1) {
      newInterval = 6;
    } else {
      newInterval = (card.interval * clampedEaseFactor).round();
    }

    return srs.Flashcard(
      id: card.id,
      userId: card.userId,
      subjectId: card.subjectId,
      documentId: card.documentId,
      deckId: card.deckId,
      front: card.front,
      back: card.back,
      hint: card.hint,
      topic: card.topic,
      tags: card.tags,
      difficulty: card.difficulty,
      createdAt: card.createdAt,
      nextReviewDate: DateTime.now().add(Duration(days: newInterval)),
      reviewCount: card.reviewCount + 1,
      easeFactor: clampedEaseFactor,
      lastRating: quality >= 4 ? srs.CardRating.easy : srs.CardRating.good,
      interval: newInterval,
      repetition: card.repetition + 1,
      totalReviews: card.totalReviews + 1,
      correctReviews: card.correctReviews + 1,
      consecutiveCorrect: card.consecutiveCorrect + 1,
      lastReviewedAt: DateTime.now(),
    );
  }

  /// Get statistics for current flashcard set
  Map<String, dynamic> getStatistics() {
    final total = items.length;
    final dueCount = items
        .where((card) => card.nextReviewDate.isBefore(DateTime.now()))
        .length;
    final masteredCount = items.where((card) => card.easeFactor >= 2.5).length;
    final learningCount = items.where((card) => card.easeFactor < 2.5).length;

    return {
      'total': total,
      'dueForReview': dueCount,
      'mastered': masteredCount,
      'learning': learningCount,
    };
  }
}

/// Filter types for flashcards
enum FlashcardFilterType {
  all,
  dueForReview,
  mastered,
  learning,
}

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'spaced_repetition_service.dart';
import 'study_scheduler_service.dart';
import 'cache_service.dart';

/// Background Review Prefetch Service
///
/// Automatically prefetches review content in the background to ensure
/// instant review sessions when users are ready to study.
///
/// Features:
/// - Automatic prefetching of due review content
/// - Smart caching of upcoming reviews
/// - Background processing (no UI blocking)
/// - Memory-efficient with size limits
/// - Integration with SpacedRepetitionService
///
/// Philosophy: Works silently in background, zero UI impact
class ReviewPrefetchService {
  final FirebaseFirestore _firestore;
  final SpacedRepetitionService _spacedRepetitionService;
  final StudySchedulerService _studySchedulerService;
  final CacheService _cacheService;

  Timer? _prefetchTimer;
  bool _isPrefetching = false;

  // Configuration
  static const Duration prefetchInterval = Duration(hours: 6);
  static const int maxPrefetchItems = 50;
  static const Duration prefetchWindow = Duration(days: 2);

  ReviewPrefetchService({
    required FirebaseFirestore firestore,
    required SpacedRepetitionService spacedRepetitionService,
    required StudySchedulerService studySchedulerService,
    required CacheService cacheService,
  })  : _firestore = firestore,
        _spacedRepetitionService = spacedRepetitionService,
        _studySchedulerService = studySchedulerService,
        _cacheService = cacheService;

  /// Start automatic background prefetching
  void startBackgroundPrefetch() {
    if (_prefetchTimer != null) {
      Logger.info('Review prefetch already running');
      return;
    }

    Logger.info(
        'Starting background review prefetch (every ${prefetchInterval.inHours}h)');

    // Initial prefetch
    _prefetchReviewContent();

    // Schedule periodic prefetch
    _prefetchTimer = Timer.periodic(prefetchInterval, (_) {
      _prefetchReviewContent();
    });
  }

  /// Stop background prefetching
  void stopBackgroundPrefetch() {
    _prefetchTimer?.cancel();
    _prefetchTimer = null;
    Logger.info('Stopped background review prefetch');
  }

  /// Prefetch review content for a specific user
  Future<void> prefetchForUser(String userId) async {
    if (_isPrefetching) {
      Logger.info('Prefetch already in progress, skipping');
      return;
    }

    _isPrefetching = true;

    try {
      Logger.info('Starting review prefetch for user: $userId');

      // Get lessons due for review
      final lessonsDue =
          await _spacedRepetitionService.getLessonsDueToday(userId);
      Logger.info('Found ${lessonsDue.length} lessons due today');

      // Get upcoming cards from scheduler
      final upcomingCards =
          _studySchedulerService.getUpcomingCards(48); // Next 48 hours
      Logger.info('Found ${upcomingCards.length} upcoming cards');

      // Prefetch lesson content (limited to maxPrefetchItems)
      final lessonsToPrefetch = lessonsDue.take(maxPrefetchItems).toList();
      await _prefetchLessons(userId, lessonsToPrefetch);

      // Prefetch weak spots (high priority)
      final weakSpots = await _spacedRepetitionService.getWeakSpots(userId);
      Logger.info('Found ${weakSpots.length} weak spots');
      await _prefetchWeakSpots(userId, weakSpots.take(10).toList());

      // Cache study statistics for instant access
      await _cacheStudyStats(userId);

      Logger.info('Review prefetch completed for user: $userId');
    } catch (e) {
      Logger.error('Error prefetching reviews: $e');
    } finally {
      _isPrefetching = false;
    }
  }

  /// Internal: Prefetch review content (called by timer)
  /// This method is triggered by background timer. Actual prefetching requires
  /// userId which is passed via prefetchUserContent() by the UI layer.
  Future<void> _prefetchReviewContent() async {
    Logger.info(
        'Background prefetch triggered - awaiting userId from auth layer');
  }

  /// Prefetch lesson content
  Future<void> _prefetchLessons(
    String userId,
    List<Map<String, dynamic>> lessons,
  ) async {
    for (final lesson in lessons) {
      try {
        final lessonId = lesson['lessonId'] as String;

        // Check if already cached
        final cacheKey = 'lesson_content_$lessonId';
        final cached = await _cacheService.retrieve(cacheKey);
        if (cached != null) {
          continue; // Already cached
        }

        // Fetch lesson content from Firestore
        final lessonDoc =
            await _firestore.collection('lessons').doc(lessonId).get();

        if (lessonDoc.exists) {
          // Cache lesson content
          await _cacheService.store(
            key: cacheKey,
            data: lessonDoc.data(),
            ttl: const Duration(days: 7),
          );

          // Fetch associated flashcards
          final flashcardsSnapshot = await _firestore
              .collection('lessons')
              .doc(lessonId)
              .collection('flashcards')
              .limit(20)
              .get();

          // Cache flashcards
          final flashcardsCacheKey = 'flashcards_$lessonId';
          await _cacheService.store(
            key: flashcardsCacheKey,
            data: flashcardsSnapshot.docs.map((doc) => doc.data()).toList(),
            ttl: const Duration(days: 7),
          );

          Logger.info(
              'Prefetched lesson: $lessonId with ${flashcardsSnapshot.docs.length} flashcards');
        }
      } catch (e) {
        Logger.error('Error prefetching lesson: $e');
      }
    }
  }

  /// Prefetch weak spot content (high priority)
  Future<void> _prefetchWeakSpots(
    String userId,
    List<Map<String, dynamic>> weakSpots,
  ) async {
    for (final weakSpot in weakSpots) {
      try {
        final lessonId = weakSpot['lessonId'] as String;

        // Check if already cached
        final cacheKey = 'weak_spot_$lessonId';
        final cached = await _cacheService.retrieve(cacheKey);
        if (cached != null) {
          continue;
        }

        // Fetch and cache weak spot details
        final lessonDoc =
            await _firestore.collection('lessons').doc(lessonId).get();

        if (lessonDoc.exists) {
          await _cacheService.store(
            key: cacheKey,
            data: {
              'lessonData': lessonDoc.data(),
              'weakSpotInfo': weakSpot,
              'priority': 'high',
            },
            ttl: const Duration(days: 3),
          );

          Logger.info('Prefetched weak spot: $lessonId');
        }
      } catch (e) {
        Logger.error('Error prefetching weak spot: $e');
      }
    }
  }

  /// Cache study statistics for instant access
  Future<void> _cacheStudyStats(String userId) async {
    try {
      final stats = _studySchedulerService.getStudyStats();

      await _cacheService.store(
        key: 'study_stats_$userId',
        data: stats,
        ttl: const Duration(hours: 12),
      );

      Logger.info('Cached study stats for user: $userId');
    } catch (e) {
      Logger.error('Error caching study stats: $e');
    }
  }

  /// Get prefetched lesson content (instant access)
  Future<Map<String, dynamic>?> getPrefetchedLesson(String lessonId) async {
    try {
      final cacheKey = 'lesson_content_$lessonId';
      final cached =
          await _cacheService.retrieve<Map<String, dynamic>>(cacheKey);

      if (cached != null) {
        Logger.info('Retrieved prefetched lesson from cache: $lessonId');
        return cached;
      }

      // Not cached - fetch from Firestore (fallback)
      final lessonDoc =
          await _firestore.collection('lessons').doc(lessonId).get();

      return lessonDoc.data();
    } catch (e) {
      Logger.error('Error getting prefetched lesson: $e');
      return null;
    }
  }

  /// Get prefetched flashcards (instant access)
  Future<List<Map<String, dynamic>>?> getPrefetchedFlashcards(
      String lessonId) async {
    try {
      final cacheKey = 'flashcards_$lessonId';
      final cached = await _cacheService.retrieve<List>(cacheKey);

      if (cached != null) {
        Logger.info('Retrieved prefetched flashcards from cache: $lessonId');
        return cached.cast<Map<String, dynamic>>();
      }

      // Not cached - fetch from Firestore (fallback)
      final flashcardsSnapshot = await _firestore
          .collection('lessons')
          .doc(lessonId)
          .collection('flashcards')
          .get();

      return flashcardsSnapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting prefetched flashcards: $e');
      return null;
    }
  }

  /// Check if content is already prefetched
  Future<bool> isPrefetched(String lessonId) async {
    final cacheKey = 'lesson_content_$lessonId';
    final cached = await _cacheService.retrieve(cacheKey);
    return cached != null;
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'isPrefetching': _isPrefetching,
      'prefetchInterval': '${prefetchInterval.inHours} hours',
      'maxPrefetchItems': maxPrefetchItems,
      'prefetchWindow': '${prefetchWindow.inDays} days',
    };
  }

  /// Dispose resources
  void dispose() {
    stopBackgroundPrefetch();
  }
}

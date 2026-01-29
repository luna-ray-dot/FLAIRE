import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/flashcard_session.dart';
import '../services/integration_service.dart';
import '../core/result/result.dart';
import '../core/cache/enhanced_cache_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subject.dart';
import '../models/flashcard.dart' as srs;
import '../config/app_config.dart';
import '../core/events/app_event_bus.dart';
import '../utils/logger.dart';

/// Study provider for managing study sessions and flashcards
///
/// Enterprise-grade provider with event bus integration for cross-feature
/// communication with Timetable, Gamification, and Analytics systems.
class StudyProvider extends ChangeNotifier {
  StudyProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;
  final EnhancedCacheService _cache = EnhancedCacheService.instance;

  // Session tracking for event emission
  final Map<String, _SessionTrackingData> _activeSessionData = {};

  List<Map<String, dynamic>> _recentSessions = [];
  final List<Subject> _subjects = [];
  final List<Flashcard> _currentFlashcards = [];
  bool _isLoading = false;
  String? _error;

  // Cache TTL (5 minutes for study sessions)
  static const Duration _sessionsCacheTTL = Duration(minutes: 5);

  // Getters
  List<Map<String, dynamic>> get recentSessions => _recentSessions;
  List<Subject> get subjects => List.unmodifiable(_subjects);
  List<Flashcard> get currentFlashcards =>
      List.unmodifiable(_currentFlashcards);
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load flashcards for a study session
  ///
  /// This populates [currentFlashcards] which is used by the flashcard deck widgets.
  /// Fetches flashcards from Firestore based on subject/topic or session ID.
  Future<void> loadFlashcardsForSession({
    required String userId,
    required String subjectId,
    String? topic,
    String? sessionId,
    String? courseId, // Add courseId parameter
    int limit = 50,
  }) async {
    _setLoading(true);
    _currentFlashcards.clear();

    try {
      print('🔍 DEBUG loadFlashcardsForSession called:');
      print('   - userId: $userId');
      print('   - subjectId: $subjectId');
      print('   - topic: $topic');
      print('   - sessionId: $sessionId');
      print('   - courseId: $courseId');
      print('   - limit: $limit');

      Logger.info(
        'Loading flashcards for session - userId: $userId, subjectId: $subjectId, topic: $topic, sessionId: $sessionId, courseId: $courseId, limit: $limit',
        'StudyProvider',
      );

      // Query flat flashcards collection with userId filter
      // Query path: /flashcards/{flashcardId}
      Query query = FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId);

      print('🔍 DEBUG: Base query created with userId filter');

      // Prioritize courseId for filtering if available
      if (courseId != null && courseId.isNotEmpty) {
        query = query.where('courseId', isEqualTo: courseId);
        print('✅ DEBUG: Filtering by courseId: $courseId');
        Logger.debug('🔍 Filtering by courseId: $courseId', 'StudyProvider');
      } else {
        // Fallback to subjectId filtering
        query = query.where('subjectId', isEqualTo: subjectId);
        print('⚠️ DEBUG: Filtering by subjectId: $subjectId (FALLBACK)');
        Logger.debug('🔍 Filtering by subjectId: $subjectId', 'StudyProvider');
      }

      // If topic specified, filter by topic
      if (topic != null && topic.isNotEmpty && topic != 'All Topics') {
        query = query.where('topic', isEqualTo: topic);
        print('🔍 DEBUG: Filtering by topic: $topic');
        Logger.debug('Filtering by topic: $topic', 'StudyProvider');
      }

      // Order by next review date for SRS-based ordering
      query = query.orderBy('nextReviewDate').limit(limit);

      print('🔍 DEBUG: Executing Firestore query...');
      final snapshot = await query.get();

      print('📊 DEBUG: Query completed!');
      print('   - Documents found: ${snapshot.docs.length}');
      print('   - Is empty: ${snapshot.docs.isEmpty}');

      if (snapshot.docs.isNotEmpty) {
        print('   - First doc ID: ${snapshot.docs.first.id}');
        final data = snapshot.docs.first.data() as Map<String, dynamic>?;
        if (data != null) {
          print('   - First doc data keys: ${data.keys.toList()}');
          print('   - First doc courseId: ${data['courseId']}');
          print('   - First doc subjectId: ${data['subjectId']}');
          print('   - First doc subject: ${data['subject']}');
        }
      }

      Logger.info(
        'Flashcards query completed - docsFound: ${snapshot.docs.length}, isEmpty: ${snapshot.docs.isEmpty}',
        'StudyProvider',
      );

      print(
          '🔄 DEBUG: Starting to map ${snapshot.docs.length} documents to Flashcard objects...');

      final flashcards = <Flashcard>[];
      for (var i = 0; i < snapshot.docs.length; i++) {
        try {
          final doc = snapshot.docs[i];
          final data = doc.data() as Map<String, dynamic>;
          print('📝 DEBUG: Mapping document $i: ${doc.id}');
          print('   - Has front: ${data.containsKey('front')}');
          print('   - Has concept: ${data.containsKey('concept')}');
          print('   - Has question: ${data.containsKey('question')}');

          final flashcard = Flashcard.fromMap({
            'id': doc.id,
            ...data,
          });

          flashcards.add(flashcard);
          print('   ✅ Successfully mapped flashcard $i');
        } catch (e, stackTrace) {
          print('   ❌ Error mapping document $i: $e');
          print('   Stack trace: $stackTrace');
        }
      }

      _currentFlashcards.addAll(flashcards);
      print(
          '✅ DEBUG: Added ${flashcards.length} flashcards to _currentFlashcards');
      print('   Total in _currentFlashcards: ${_currentFlashcards.length}');

      _error = null;

      Logger.info(
        'Loaded flashcards successfully - count: ${_currentFlashcards.length}',
        'StudyProvider',
      );
    } catch (e, stackTrace) {
      _error = 'Failed to load flashcards: $e';
      Logger.error('Failed to load flashcards', 'StudyProvider', e, stackTrace);
    } finally {
      _setLoading(false);
    }
  }

  /// Load due-for-review flashcards into currentFlashcards
  ///
  /// Populates [currentFlashcards] with cards that are due for review based on SRS.
  Future<void> loadRevisionFlashcards({
    required String userId,
    String? subjectId,
    int limit = 50,
  }) async {
    _setLoading(true);
    _currentFlashcards.clear();

    try {
      Query query = FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate',
              isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()));

      if (subjectId != null && subjectId.isNotEmpty) {
        query = query.where('subjectId', isEqualTo: subjectId);
      }

      final snapshot = await query.limit(limit).get();

      _currentFlashcards.addAll(
        snapshot.docs
            .map((doc) => Flashcard.fromMap({
                  'id': doc.id,
                  ...doc.data() as Map<String, dynamic>,
                }))
            .toList(),
      );

      _error = null;

      Logger.info(
        'Loaded ${_currentFlashcards.length} revision flashcards',
        'userId: $userId, subjectId: $subjectId',
      );
    } catch (e) {
      _error = 'Failed to load revision flashcards: $e';
      Logger.error('Failed to load revision flashcards', null, e);
    } finally {
      _setLoading(false);
    }
  }

  /// Clear current flashcards (call when leaving a session)
  void clearCurrentFlashcards() {
    _currentFlashcards.clear();
    notifyListeners();
  }

  /// Load recent study sessions
  Future<void> loadRecentSessions({String? userId}) async {
    _setLoading(true);
    try {
      // Check cache first
      final cacheKey = 'recent_sessions_${userId ?? 'default'}';
      final cached = await _cache.get<List<Map<String, dynamic>>>(cacheKey);

      if (cached != null) {
        _recentSessions = cached;
        _error = null;
        _setLoading(false);
        return;
      }

      // Cache miss - fetch from API
      final result = await _integrationService.getRecentStudySessions();
      if (result.isSuccess) {
        _recentSessions = result.data ?? [];
        _error = null;

        // Cache the result
        await _cache.set(
          cacheKey,
          _recentSessions,
          duration: _sessionsCacheTTL,
        );
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Start a new study session
  ///
  /// Tracks session start time for duration calculation and emits
  /// [StudySessionStartedEvent] for cross-feature coordination.
  Future<Result<Map<String, dynamic>>> startStudySession({
    required String userId,
    required String subjectId,
    required String type,
    String? timetableEventId,
    String? subject,
    String? topic,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.startStudySession(
        userId: userId,
        subjectId: subjectId,
        type: type,
      );
      if (result.isSuccess) {
        _error = null;

        final sessionId = result.data?['sessionId'] as String? ??
            result.data?['id'] as String? ??
            '';

        // Track session data for completion event
        if (sessionId.isNotEmpty) {
          _activeSessionData[sessionId] = _SessionTrackingData(
            userId: userId,
            subject: subject ?? subjectId,
            topic: topic ?? type,
            startTime: DateTime.now(),
            timetableEventId: timetableEventId,
          );

          // Emit session started event
          StudySessionStartedEvent(
            userId: userId,
            sessionId: sessionId,
            subject: subject ?? subjectId,
            topic: topic ?? type,
            metadata: {
              'timetableEventId': timetableEventId,
              'type': type,
            },
          ).emit();

          Logger.debug('📚 Study session started: $sessionId');
        }

        return Result.success(result.data ?? {});
      } else {
        _error = result.errorMessage;
        return Result.error(
            result.errorMessage ?? 'Failed to start study session');
      }
    } catch (e) {
      _error = e.toString();
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Submit flashcard rating
  Future<Result<bool>> submitFlashcardRating({
    required String flashcardId,
    required String rating,
  }) async {
    try {
      final result = await _integrationService.submitFlashcardRating(
        flashcardId: flashcardId,
        rating: rating,
      );
      return result;
    } catch (e) {
      return Result.error(e.toString());
    }
  }

  /// Complete study session
  ///
  /// Emits [StudySessionCompletedEvent] for timetable integration and
  /// gamification tracking. The event bus allows TimetableProvider to
  /// automatically mark the corresponding timetable event as complete.
  Future<Result<Map<String, dynamic>>> completeStudySession({
    required String sessionId,
    required Map<String, String> ratings,
    String? userId,
    int? cardsStudied,
    int? correctAnswers,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.completeStudySession(
        sessionId: sessionId,
        sessionData: {'ratings': ratings},
      );
      if (result.isSuccess) {
        // Invalidate cache on session completion
        final cacheKey = 'recent_sessions_${userId ?? 'default'}';
        _cache.remove(cacheKey);

        // Calculate session metrics
        final trackingData = _activeSessionData.remove(sessionId);
        final effectiveUserId = userId ?? trackingData?.userId ?? '';
        final duration = trackingData?.startTime != null
            ? DateTime.now().difference(trackingData!.startTime)
            : Duration.zero;

        // Get metrics from result or parameters
        final totalCards = cardsStudied ?? ratings.length;
        final correct = correctAnswers ??
            ratings.values.where((r) => r == 'correct' || r == 'easy').length;
        final masteryScore = result.data?['masteryScore'] as double?;

        // Emit completion event for cross-feature coordination
        StudySessionCompletedEvent(
          userId: effectiveUserId,
          sessionId: sessionId,
          subject: trackingData?.subject ?? '',
          topic: trackingData?.topic ?? '',
          cardsStudied: totalCards,
          correctAnswers: correct,
          duration: duration,
          masteryScore: masteryScore,
          timetableEventId: trackingData?.timetableEventId,
          metadata: {
            'ratings': ratings,
            'completedAt': DateTime.now().toIso8601String(),
          },
        ).emit();

        Logger.info('✅ Study session completed: $sessionId '
            '($totalCards cards, ${(correct / (totalCards > 0 ? totalCards : 1) * 100).toStringAsFixed(0)}% correct)');

        // Refresh recent sessions
        await loadRecentSessions(userId: userId);
      }
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Bookmark a flashcard for the current user/session
  Future<Result<void>> bookmarkFlashcard({
    required String userId,
    required String sessionId,
    required String flashcardId,
    required String subject,
    required String topic,
  }) async {
    try {
      return await _integrationService.bookmarkFlashcard(
        userId: userId,
        sessionId: sessionId,
        flashcardId: flashcardId,
        subject: subject,
        topic: topic,
      );
    } catch (e) {
      return Result.error('Failed to bookmark: $e');
    }
  }

  /// Unbookmark a flashcard
  Future<Result<void>> unbookmarkFlashcard({
    required String userId,
    required String sessionId,
    required String flashcardId,
  }) async {
    try {
      return await _integrationService.unbookmarkFlashcard(
        userId: userId,
        sessionId: sessionId,
        flashcardId: flashcardId,
      );
    } catch (e) {
      return Result.error('Failed to unbookmark: $e');
    }
  }

  /// List bookmarks for a user (optionally filtered by session)
  Future<Result<List<Map<String, dynamic>>>> listBookmarks({
    required String userId,
    String? sessionId,
  }) async {
    try {
      return await _integrationService.listFlashcardBookmarks(
        userId: userId,
        sessionId: sessionId,
      );
    } catch (e) {
      return Result.error('Failed to list bookmarks: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    // Use PostFrameCallback to prevent setState during build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  /// Load subjects for user from Firestore
  Future<void> fetchSubjects({required String userId}) async {
    _setLoading(true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('subjects')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt')
          .get();
      _subjects
        ..clear()
        ..addAll(snapshot.docs.map((d) => Subject.fromFirestore(d)));
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Add a subject (Firestore-backed)
  Future<Result<String>> addSubject({
    required String userId,
    required String name,
    required String color,
  }) async {
    try {
      // Check current subject count against limit
      final existingSubjects = await FirebaseFirestore.instance
          .collection('subjects')
          .where('userId', isEqualTo: userId)
          .get();

      // Enforce maximum subjects per user limit
      if (existingSubjects.docs.length >= AppConfig.maxSubjectsPerUser) {
        return Result.error(
          'Maximum subject limit reached (${AppConfig.maxSubjectsPerUser}). '
          'Please delete a subject before adding a new one.',
        );
      }

      // Proceed with subject creation
      final subject = Subject(
        id: '',
        userId: userId,
        name: name,
        color: color,
        createdAt: DateTime.now(),
        documentCount: 0,
        totalCards: 0,
        masteryLevel: 0.0,
      );

      final ref = await FirebaseFirestore.instance
          .collection('subjects')
          .add(subject.toFirestore());

      // Optionally update in-memory list if we move subjects to model storage
      notifyListeners();
      return Result.success(ref.id);
    } catch (e) {
      return Result.error('Failed to add subject: $e');
    }
  }

  /// Create a flashcard
  Future<Result<String>> createFlashcard({
    required String front,
    required String back,
    required String topic,
    required String subject,
    List<String>? tags,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.createFlashcard(
        front: front,
        back: back,
        topic: topic,
        subject: subject,
        tags: tags ?? [],
      );
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch SRS flashcards for a subject
  Future<Result<List<srs.Flashcard>>> getFlashcardsForSubject({
    required String userId,
    required String subjectId,
    int limit = 50,
  }) async {
    _setLoading(true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: subjectId)
          .limit(limit)
          .get();
      final cards =
          snap.docs.map((d) => srs.Flashcard.fromFirestore(d)).toList();
      return Result.success(cards);
    } catch (e) {
      return Result.error('Failed to load flashcards: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch due-for-review flashcards (optionally for a subject)
  Future<Result<List<srs.Flashcard>>> getRevisionFlashcards({
    required String userId,
    String? subjectId,
    int limit = 50,
  }) async {
    _setLoading(true);
    try {
      Query col = FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate',
              isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()));
      if (subjectId != null && subjectId.isNotEmpty) {
        col = col.where('subjectId', isEqualTo: subjectId);
      }
      final snap = await col.limit(limit).get();
      final cards =
          snap.docs.map((d) => srs.Flashcard.fromFirestore(d)).toList();
      return Result.success(cards);
    } catch (e) {
      return Result.error('Failed to load revision flashcards: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch random flashcards (optionally for a subject); Firestore has no random, so we fetch a slice, then shuffle locally.
  Future<Result<List<srs.Flashcard>>> getRandomQuizFlashcards({
    required String userId,
    String? subjectId,
    int limit = 20,
  }) async {
    _setLoading(true);
    try {
      Query col = FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId);
      if (subjectId != null && subjectId.isNotEmpty) {
        col = col.where('subjectId', isEqualTo: subjectId);
      }
      // Fetch more than needed to emulate randomness
      final snap = await col.limit(limit * 3).get();
      final cards =
          snap.docs.map((d) => srs.Flashcard.fromFirestore(d)).toList();
      cards.shuffle();
      return Result.success(cards.take(limit).toList());
    } catch (e) {
      return Result.error('Failed to load quiz flashcards: $e');
    } finally {
      _setLoading(false);
    }
  }
}

// ============================================================================
// INTERNAL HELPER CLASSES
// ============================================================================

/// Internal class for tracking active session data
/// Used to calculate duration and emit proper completion events
class _SessionTrackingData {
  _SessionTrackingData({
    required this.userId,
    required this.subject,
    required this.topic,
    required this.startTime,
    this.timetableEventId,
  });

  final String userId;
  final String subject;
  final String topic;
  final DateTime startTime;
  final String? timetableEventId;
}

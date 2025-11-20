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

/// Study provider for managing study sessions and flashcards
class StudyProvider extends ChangeNotifier {
  StudyProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;
  final EnhancedCacheService _cache = EnhancedCacheService.instance;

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
  List<Flashcard> get currentFlashcards => _currentFlashcards;
  bool get isLoading => _isLoading;
  String? get error => _error;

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
  Future<Result<Map<String, dynamic>>> startStudySession({
    required String userId,
    required String subjectId,
    required String type,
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
  Future<Result<Map<String, dynamic>>> completeStudySession({
    required String sessionId,
    required Map<String, String> ratings,
    String? userId,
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

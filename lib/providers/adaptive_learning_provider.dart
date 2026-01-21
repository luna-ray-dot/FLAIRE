import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course.dart';
import '../models/daily_content.dart';
import '../models/study_session.dart' as study_session;
import '../services/adaptive_learning_service.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';

class AdaptiveLearningProvider with ChangeNotifier {
  AdaptiveLearningProvider({AdaptiveLearningService? adaptiveLearningService})
      : _adaptiveLearningService = adaptiveLearningService ??
            AdaptiveLearningService(apiKey: EnvironmentConfig.openAIApiKey);
  final AdaptiveLearningService _adaptiveLearningService;

  List<Course> _courses = [];
  List<DailyContent> _dailyContent = [];
  final Map<String, study_session.StudySession> _activeSessions = {};
  bool _isLoading = false;
  String? _error;

  // Pagination support
  static const int _pageSize = 10;
  DocumentSnapshot? _lastCourseDoc;
  bool _hasMoreCourses = true;

  // Getters
  List<Course> get courses => _courses;
  List<DailyContent> get dailyContent => _dailyContent;
  Map<String, study_session.StudySession> get activeSessions => _activeSessions;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMoreCourses => _hasMoreCourses;

  // Course Management
  Future<void> loadCourses(String userId, {bool refresh = false}) async {
    try {
      _setLoading(true);
      _clearError();

      // Reset pagination on refresh
      if (refresh) {
        _courses = [];
        _lastCourseDoc = null;
        _hasMoreCourses = true;
      }

      Logger.adaptive(
          'Loading courses for user: $userId (page size: $_pageSize)');

      // Build query with pagination
      Query query = FirebaseFirestore.instance
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(_pageSize);

      // Add pagination cursor if exists
      if (_lastCourseDoc != null && !refresh) {
        query = query.startAfterDocument(_lastCourseDoc!);
      }

      // Execute query
      final coursesQuery = await query.get();

      // Check if there are more pages
      _hasMoreCourses = coursesQuery.docs.length == _pageSize;

      // Update last document for next page
      if (coursesQuery.docs.isNotEmpty) {
        _lastCourseDoc = coursesQuery.docs.last;
      }

      // Map documents to Course objects
      final newCourses = coursesQuery.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Course(
          id: doc.id,
          userId: userId,
          title: data['title'] ?? 'Untitled Course',
          description: data['description'] ?? '',
          estimatedHours: data['estimatedHours'] ?? 0,
          difficulty: data['difficulty'] ?? 'beginner',
          chapters: (data['chapters'] as List<dynamic>?)
                  ?.map((c) => Chapter.fromMap(c as Map<String, dynamic>))
                  .toList() ??
              [],
          learningObjectives:
              List<String>.from(data['learningObjectives'] ?? []),
          prerequisites: List<String>.from(data['prerequisites'] ?? []),
          sourceFile: data['sourceFile'],
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          updatedAt:
              (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();

      _courses.addAll(newCourses);

      Logger.adaptive(
          'Loaded ${newCourses.length} courses, total: ${_courses.length}, hasMore: $_hasMoreCourses');

      notifyListeners();
    } catch (e) {
      _setError('Failed to load courses: $e');
      Logger.error('Error loading courses: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadMoreCourses(String userId) async {
    // Don't load if already loading or no more data
    if (_isLoading || !_hasMoreCourses) {
      Logger.adaptive(
          'Skipping loadMore: isLoading=$_isLoading, hasMore=$_hasMoreCourses');
      return;
    }

    Logger.adaptive('Loading more courses...');
    await loadCourses(userId);
  }

  Future<Course> createCourseFromDocuments({
    required String userId,
    required List<Map<String, dynamic>> documents,
    required String subjectName,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      Logger.adaptive('Creating course from documents: $subjectName');

      final course =
          await _adaptiveLearningService.analyzeDocumentsAndCreateCourse(
        userId: userId,
        documents: documents,
        subjectName: subjectName,
      );

      _courses.add(course);
      notifyListeners();

      Logger.adaptive('Course created successfully: ${course.id}');
      return course;
    } catch (e) {
      _setError('Failed to create course: $e');
      Logger.error('Error creating course: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteCourse(String courseId) async {
    try {
      _setLoading(true);
      _clearError();

      Logger.adaptive('🗑️ Deleting course with full cascade: $courseId');

      // CRITICAL: Call the service's comprehensive cascade delete
      // This deletes ALL related data: flashcards, documents, sessions, progress, etc.
      await _adaptiveLearningService.deleteCourse(courseId);

      // Remove from local list
      _courses.removeWhere((course) => course.id == courseId);

      // Remove from daily content
      _dailyContent.removeWhere((content) => content.subjectId == courseId);

      Logger.adaptive('✅ Course and all related data deleted: $courseId');
      notifyListeners();
    } catch (e) {
      _setError('Failed to delete course: $e');
      Logger.error('❌ Error deleting course: $e');
      rethrow; // Propagate error so UI can show appropriate message
    } finally {
      _setLoading(false);
    }
  }

  // Public refresh method to safely notify listeners from UI
  void refresh() => notifyListeners();

  // Daily Content Management
  Future<void> loadDailyContent(String userId, DateTime date) async {
    try {
      _setLoading(true);
      _clearError();

      Logger.adaptive('Loading daily content for user: $userId, date: $date');

      // Load daily content from Firestore
      final dateStr = date.toIso8601String().split('T')[0];
      final dailyContentQuery = await FirebaseFirestore.instance
          .collection('daily_content')
          .where('userId', isEqualTo: userId)
          .where('date', isEqualTo: dateStr)
          .orderBy('createdAt', descending: true)
          .get();

      _dailyContent = dailyContentQuery.docs.map((doc) {
        final data = doc.data();
        return DailyContent(
          id: doc.id,
          userId: userId,
          date: DateTime.parse(data['date'] ?? dateStr),
          subjectId: data['subjectId'] ?? 'adaptive_learning',
          subjectName: data['subjectName'] ?? 'Adaptive Learning',
          topicId: data['topicId'] ?? 'daily_content',
          topicName: data['topicName'] ?? 'Daily Study',
          cards: (data['cards'] as List<dynamic>?)
                  ?.map(
                      (card) => DailyCard.fromMap(card as Map<String, dynamic>))
                  .toList() ??
              [],
          estimatedTimeMinutes: data['estimatedTimeMinutes'] ?? 30,
          difficulty: data['difficulty'] ?? 1,
          completed: data['completed'] ?? false,
          completedAt: data['completedAt'] != null
              ? (data['completedAt'] as Timestamp).toDate()
              : null,
          type: DailyContentType.values.firstWhere(
            (e) => e.name == (data['type'] ?? 'newContent'),
            orElse: () => DailyContentType.newContent,
          ),
          metadata: data['metadata'] ?? {},
        );
      }).toList();

      notifyListeners();
    } catch (e) {
      _setError('Failed to load daily content: $e');
      Logger.error('Error loading daily content: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<DailyContent> generateDailyContent({
    required String userId,
    required String courseId,
    required DateTime date,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      Logger.adaptive('Generating daily content for course: $courseId');

      final dailyContent = await _adaptiveLearningService.generateDailyContent(
        userId: userId,
        courseId: courseId,
        date: date,
      );

      _dailyContent.add(dailyContent);
      notifyListeners();

      Logger.adaptive('Daily content generated: ${dailyContent.id}');
      return dailyContent;
    } catch (e) {
      _setError('Failed to generate daily content: $e');
      Logger.error('Error generating daily content: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<DailyContent> generateWeeklyExam({
    required String userId,
    required String courseId,
    required DateTime date,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      Logger.adaptive('Generating weekly exam for course: $courseId');

      final exam = await _adaptiveLearningService.generateWeeklyExam(
        userId: userId,
        courseId: courseId,
        date: date,
      );

      _dailyContent.add(exam);
      notifyListeners();

      Logger.adaptive('Weekly exam generated: ${exam.id}');
      return exam;
    } catch (e) {
      _setError('Failed to generate weekly exam: $e');
      Logger.error('Error generating weekly exam: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Study Session Management
  Future<void> startStudySession({
    required String userId,
    required String dailyContentId,
  }) async {
    try {
      Logger.adaptive('Starting study session for content: $dailyContentId');

      final session = study_session.StudySession(
        id: 'session_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        subjectId: 'adaptive_learning',
        type: study_session.StudySessionType.flashcards,
        topicIds: [dailyContentId],
        startTime: DateTime.now(),
        duration: 0,
        targetDuration: 30,
        status: study_session.StudySessionStatus.active,
        cardsStudied: 0,
        cardsCorrect: 0,
        cardsIncorrect: 0,
        xpEarned: 0,
        streakBonus: 0,
        focusScore: 0.0,
        difficulty: study_session.StudyDifficulty.medium,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _activeSessions[dailyContentId] = session;

      // Save session to Firestore
      await FirebaseFirestore.instance
          .collection('study_sessions')
          .doc(session.id)
          .set(session.toFirestore());

      notifyListeners();
    } catch (e) {
      _setError('Failed to start study session: $e');
      Logger.error('Error starting study session: $e');
    }
  }

  Future<void> updateStudySession({
    required String dailyContentId,
    required SessionCard cardReview,
  }) async {
    try {
      final session = _activeSessions[dailyContentId];
      if (session == null) return;

      // Update session with new card review
      // Note: StudySession model doesn't have cardsReviewed field
      // This would need to be tracked separately or the model updated

      final updatedSession = study_session.StudySession(
        id: session.id,
        userId: session.userId,
        subjectId: session.subjectId,
        type: session.type,
        topicIds: session.topicIds,
        startTime: session.startTime,
        endTime: session.endTime,
        duration: session.duration,
        targetDuration: session.targetDuration,
        customGoal: session.customGoal,
        status: session.status,
        cardsStudied: session.cardsStudied + 1,
        cardsCorrect: session.cardsCorrect +
            (cardReview.rating == CardRating.good ||
                    cardReview.rating == CardRating.easy
                ? 1
                : 0),
        cardsIncorrect: session.cardsIncorrect +
            (cardReview.rating == CardRating.again ||
                    cardReview.rating == CardRating.hard
                ? 1
                : 0),
        xpEarned: session.xpEarned,
        streakBonus: session.streakBonus,
        focusScore: session.focusScore,
        difficulty: session.difficulty,
        createdAt: session.createdAt,
        updatedAt: DateTime.now(),
      );

      _activeSessions[dailyContentId] = updatedSession;
      notifyListeners();
    } catch (e) {
      _setError('Failed to update study session: $e');
      Logger.error('Error updating study session: $e');
    }
  }

  Future<void> completeStudySession({
    required String dailyContentId,
  }) async {
    try {
      final session = _activeSessions[dailyContentId];
      if (session == null) return;

      Logger.adaptive('Completing study session: ${session.id}');

      // Mark session as completed (not persisted here to keep flow simple)
      // If persistence is needed, write the updated session to Firestore.

      // Analyze performance
      // Note: The service expects StudySession from daily_content.dart
      // This would need to be converted or the service updated
      // await _adaptiveLearningService.analyzeSessionPerformance(
      //   userId: session.userId,
      //   sessionId: session.id,
      //   session: completedSession,
      // );

      // Update daily content as completed
      final contentIndex =
          _dailyContent.indexWhere((content) => content.id == dailyContentId);
      if (contentIndex != -1) {
        _dailyContent[contentIndex] = DailyContent(
          id: _dailyContent[contentIndex].id,
          userId: _dailyContent[contentIndex].userId,
          date: _dailyContent[contentIndex].date,
          subjectId: _dailyContent[contentIndex].subjectId,
          subjectName: _dailyContent[contentIndex].subjectName,
          topicId: _dailyContent[contentIndex].topicId,
          topicName: _dailyContent[contentIndex].topicName,
          cards: _dailyContent[contentIndex].cards,
          estimatedTimeMinutes:
              _dailyContent[contentIndex].estimatedTimeMinutes,
          difficulty: _dailyContent[contentIndex].difficulty,
          completed: true,
          completedAt: DateTime.now(),
          type: _dailyContent[contentIndex].type,
          metadata: _dailyContent[contentIndex].metadata,
        );
      }

      // Remove from active sessions
      _activeSessions.remove(dailyContentId);
      notifyListeners();
    } catch (e) {
      _setError('Failed to complete study session: $e');
      Logger.error('Error completing study session: $e');
    }
  }

  // Helper Methods

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  // Utility Methods
  Course? getCourseById(String courseId) {
    try {
      return _courses.firstWhere((course) => course.id == courseId);
    } catch (e) {
      return null;
    }
  }

  DailyContent? getDailyContentById(String contentId) {
    try {
      return _dailyContent.firstWhere((content) => content.id == contentId);
    } catch (e) {
      return null;
    }
  }

  List<DailyContent> getDailyContentForDate(DateTime date) {
    return _dailyContent
        .where((content) =>
            content.date.year == date.year &&
            content.date.month == date.month &&
            content.date.day == date.day)
        .toList();
  }

  List<DailyContent> getPendingContent() {
    return _dailyContent.where((content) => !content.completed).toList();
  }

  List<DailyContent> getCompletedContent() {
    return _dailyContent.where((content) => content.completed).toList();
  }

  study_session.StudySession? getActiveSession(String dailyContentId) {
    return _activeSessions[dailyContentId];
  }

  bool hasActiveSession(String dailyContentId) {
    return _activeSessions.containsKey(dailyContentId);
  }

  // Progress Tracking
  double getOverallProgress() {
    if (_courses.isEmpty) return 0.0;

    // Calculate progress based on completed daily content
    final completedContent =
        _dailyContent.where((content) => content.completed).length;
    final totalContent = _dailyContent.length;
    return totalContent > 0 ? completedContent / totalContent : 0.0;
  }

  int getTotalTopicsCompleted() {
    return _dailyContent.where((content) => content.completed).length;
  }

  int getTotalStudyTime() {
    return _dailyContent.fold(
        0,
        (total, content) =>
            content.completed ? total + content.estimatedTimeMinutes : total);
  }

  Map<String, int> getSubjectProgress() {
    final Map<String, int> progress = {};

    for (final content in _dailyContent) {
      final subjectName = content.subjectName;
      if (progress.containsKey(subjectName)) {
        progress[subjectName] =
            progress[subjectName]! + (content.completed ? 1 : 0);
      } else {
        progress[subjectName] = content.completed ? 1 : 0;
      }
    }

    return progress;
  }
}

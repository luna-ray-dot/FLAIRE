/// Enhanced Lesson Progress Tracking Service
///
/// Builds on top of TimetableStudyService to provide comprehensive progress tracking
/// with flashcard integration, time-based insights, and actionable recommendations.
///
/// Features:
/// - Lesson completion with flashcard-derived comprehension scores
/// - Enhanced progress dashboard with study streaks and time trends
/// - Weak topic detection with actionable suggestions
/// - Completion history with detailed metrics
/// - Auto-review scheduling for struggling areas
/// - Integration with Phase 2 Improvements #1 & #2
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'timetable_study_service.dart';

/// Result of lesson completion tracking
class LessonCompletionResult {
  final bool success;
  final String lessonId;
  final double comprehensionScore; // 0.0 to 5.0
  final int studyTimeMinutes;
  final DateTime completedAt;
  final int flashcardsCompleted;
  final int flashcardsCorrect;
  final double flashcardAccuracy; // 0.0 to 1.0
  final bool
      reviewScheduled; // True if performance was poor and review was scheduled
  final String? reviewReason;

  LessonCompletionResult({
    required this.success,
    required this.lessonId,
    required this.comprehensionScore,
    required this.studyTimeMinutes,
    required this.completedAt,
    required this.flashcardsCompleted,
    required this.flashcardsCorrect,
    required this.flashcardAccuracy,
    this.reviewScheduled = false,
    this.reviewReason,
  });

  Map<String, dynamic> toMap() {
    return {
      'success': success,
      'lessonId': lessonId,
      'comprehensionScore': comprehensionScore,
      'studyTimeMinutes': studyTimeMinutes,
      'completedAt': Timestamp.fromDate(completedAt),
      'flashcardsCompleted': flashcardsCompleted,
      'flashcardsCorrect': flashcardsCorrect,
      'flashcardAccuracy': flashcardAccuracy,
      'reviewScheduled': reviewScheduled,
      'reviewReason': reviewReason,
    };
  }
}

/// Enhanced progress dashboard with rich insights
class ProgressDashboard {
  // Basic progress
  final int totalLessons;
  final int completedLessons;
  final double progressPercentage; // 0.0 to 100.0

  // Schedule adherence
  final bool onSchedule;
  final int lessonsAhead; // If ahead of schedule
  final int lessonsBehind; // If behind schedule
  final int shouldBeCompleted; // Lessons that should be done by today

  // Performance metrics
  final double avgComprehension; // 0.0 to 5.0
  final double avgFlashcardAccuracy; // 0.0 to 1.0
  final int totalFlashcardsCompleted;
  final int totalFlashcardsCorrect;

  // Time metrics
  final int totalStudyTimeMinutes;
  final double avgTimePerLesson; // minutes
  final int studyStreak; // consecutive days with lessons completed
  final DateTime? lastStudyDate;

  // Weak topics
  final List<WeakTopic> weakTopics; // Top 5 weak topics with suggestions

  // Predictions
  final DateTime? estimatedCompletionDate;
  final int daysUntilCompletion;
  final String recommendedFocus; // e.g., "Catch up on Cell Biology"

  ProgressDashboard({
    required this.totalLessons,
    required this.completedLessons,
    required this.progressPercentage,
    required this.onSchedule,
    required this.lessonsAhead,
    required this.lessonsBehind,
    required this.shouldBeCompleted,
    required this.avgComprehension,
    required this.avgFlashcardAccuracy,
    required this.totalFlashcardsCompleted,
    required this.totalFlashcardsCorrect,
    required this.totalStudyTimeMinutes,
    required this.avgTimePerLesson,
    required this.studyStreak,
    this.lastStudyDate,
    required this.weakTopics,
    this.estimatedCompletionDate,
    required this.daysUntilCompletion,
    required this.recommendedFocus,
  });

  Map<String, dynamic> toMap() {
    return {
      'totalLessons': totalLessons,
      'completedLessons': completedLessons,
      'progressPercentage': progressPercentage,
      'onSchedule': onSchedule,
      'lessonsAhead': lessonsAhead,
      'lessonsBehind': lessonsBehind,
      'shouldBeCompleted': shouldBeCompleted,
      'avgComprehension': avgComprehension,
      'avgFlashcardAccuracy': avgFlashcardAccuracy,
      'totalFlashcardsCompleted': totalFlashcardsCompleted,
      'totalFlashcardsCorrect': totalFlashcardsCorrect,
      'totalStudyTimeMinutes': totalStudyTimeMinutes,
      'avgTimePerLesson': avgTimePerLesson,
      'studyStreak': studyStreak,
      'lastStudyDate':
          lastStudyDate != null ? Timestamp.fromDate(lastStudyDate!) : null,
      'weakTopics': weakTopics.map((wt) => wt.toMap()).toList(),
      'estimatedCompletionDate': estimatedCompletionDate != null
          ? Timestamp.fromDate(estimatedCompletionDate!)
          : null,
      'daysUntilCompletion': daysUntilCompletion,
      'recommendedFocus': recommendedFocus,
    };
  }
}

/// Weak topic with actionable suggestions
class WeakTopic {
  final String lessonId;
  final String topic;
  final String subject;
  final double comprehensionScore; // 0.0 to 5.0
  final double flashcardAccuracy; // 0.0 to 1.0
  final DateTime? completedAt;
  final int attemptsCount;
  final int correctCount;
  final List<String> suggestions; // Actionable recommendations

  WeakTopic({
    required this.lessonId,
    required this.topic,
    required this.subject,
    required this.comprehensionScore,
    required this.flashcardAccuracy,
    this.completedAt,
    required this.attemptsCount,
    required this.correctCount,
    required this.suggestions,
  });

  Map<String, dynamic> toMap() {
    return {
      'lessonId': lessonId,
      'topic': topic,
      'subject': subject,
      'comprehensionScore': comprehensionScore,
      'flashcardAccuracy': flashcardAccuracy,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'attemptsCount': attemptsCount,
      'correctCount': correctCount,
      'suggestions': suggestions,
    };
  }
}

/// Lesson completion history entry
class LessonHistoryEntry {
  final String lessonId;
  final String topic;
  final String subject;
  final DateTime completedAt;
  final double comprehensionScore;
  final int studyTimeMinutes;
  final int flashcardsCompleted;
  final int flashcardsCorrect;
  final double accuracy;
  final bool isReview; // True if this is a review lesson

  LessonHistoryEntry({
    required this.lessonId,
    required this.topic,
    required this.subject,
    required this.completedAt,
    required this.comprehensionScore,
    required this.studyTimeMinutes,
    required this.flashcardsCompleted,
    required this.flashcardsCorrect,
    required this.accuracy,
    this.isReview = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'lessonId': lessonId,
      'topic': topic,
      'subject': subject,
      'completedAt': Timestamp.fromDate(completedAt),
      'comprehensionScore': comprehensionScore,
      'studyTimeMinutes': studyTimeMinutes,
      'flashcardsCompleted': flashcardsCompleted,
      'flashcardsCorrect': flashcardsCorrect,
      'accuracy': accuracy,
      'isReview': isReview,
    };
  }
}

/// Main service class
class LessonProgressService {
  final FirebaseFirestore _firestore;
  final TimetableStudyService _timetableStudyService;

  LessonProgressService({
    FirebaseFirestore? firestore,
    required TimetableStudyService timetableStudyService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _timetableStudyService = timetableStudyService;

  /// Complete a lesson with enhanced comprehension calculation from flashcard performance
  ///
  /// This method:
  /// 1. Queries flashcard queue for lesson's flashcard results
  /// 2. Calculates weighted comprehension score
  /// 3. Marks lesson as complete in timetable
  /// 4. Auto-schedules review if performance < 70%
  /// 5. Updates overall course progress
  Future<LessonCompletionResult> completeLesson({
    required String userId,
    required String lessonId,
    required String timetableId,
    required int studyTimeMinutes,
  }) async {
    try {
      print('Completing lesson $lessonId for user $userId');

      // Step 1: Get flashcard performance for this lesson
      final flashcardStats =
          await _calculateComprehensionFromFlashcards(userId, lessonId);

      final flashcardsCompleted = flashcardStats['completed'] as int;
      final flashcardsCorrect = flashcardStats['correct'] as int;
      final flashcardAccuracy = flashcardStats['accuracy'] as double;

      // Step 2: Calculate comprehension score (0-5 scale)
      // Formula: Base score from flashcard accuracy + time bonus/penalty
      double comprehensionScore =
          flashcardAccuracy * 5.0; // Convert to 5.0 scale

      // Time bonus: If studied efficiently (< 15 min), slight boost
      if (studyTimeMinutes > 0 && studyTimeMinutes < 15) {
        comprehensionScore = (comprehensionScore * 1.1).clamp(0.0, 5.0);
      }

      print(
          'Comprehension score: $comprehensionScore (from ${flashcardsCompleted} flashcards, ${flashcardsCorrect} correct, ${flashcardAccuracy * 100}% accuracy)');

      // Step 3: Mark lesson as complete using underlying timetable service
      await _timetableStudyService.completeLesson(
        userId: userId,
        lessonId: lessonId,
        timetableId: timetableId,
        studyTimeMinutes: studyTimeMinutes,
        comprehensionScore: comprehensionScore,
      );

      // Step 4: Check if review was auto-scheduled (happens in TimetableStudyService if accuracy < 70%)
      final reviewScheduled = flashcardAccuracy < 0.70;
      final reviewReason = reviewScheduled
          ? 'Low flashcard accuracy: ${(flashcardAccuracy * 100).toStringAsFixed(1)}%'
          : null;

      print('Lesson $lessonId completed successfully');
      if (reviewScheduled) {
        print('Review lesson auto-scheduled due to low performance');
      }

      return LessonCompletionResult(
        success: true,
        lessonId: lessonId,
        comprehensionScore: comprehensionScore,
        studyTimeMinutes: studyTimeMinutes,
        completedAt: DateTime.now(),
        flashcardsCompleted: flashcardsCompleted,
        flashcardsCorrect: flashcardsCorrect,
        flashcardAccuracy: flashcardAccuracy,
        reviewScheduled: reviewScheduled,
        reviewReason: reviewReason,
      );
    } catch (e, stackTrace) {
      print('Error completing lesson $lessonId: $e');
      print(stackTrace);
      rethrow;
    }
  }

  /// Calculate comprehension score from flashcard performance
  ///
  /// Queries flashcards linked to this lesson and calculates:
  /// - Total attempts
  /// - Correct attempts
  /// - Accuracy percentage
  Future<Map<String, dynamic>> _calculateComprehensionFromFlashcards(
    String userId,
    String lessonId,
  ) async {
    try {
      // Query flashcards for this lesson
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lessonId', isEqualTo: lessonId)
          .get();

      if (flashcardsSnapshot.docs.isEmpty) {
        print('No flashcards found for lesson $lessonId, using default score');
        return {
          'completed': 0,
          'correct': 0,
          'accuracy': 0.0,
        };
      }

      int totalAttempts = 0;
      int correctAttempts = 0;
      int flashcardsWithAttempts = 0;

      for (final doc in flashcardsSnapshot.docs) {
        final data = doc.data();
        final attempts = (data['attempts'] as num?)?.toInt() ?? 0;
        final correct = (data['correctAttempts'] as num?)?.toInt() ?? 0;

        if (attempts > 0) {
          totalAttempts += attempts;
          correctAttempts += correct;
          flashcardsWithAttempts++;
        }
      }

      // Calculate accuracy
      final accuracy =
          totalAttempts > 0 ? (correctAttempts / totalAttempts) : 0.0;

      print(
          'Flashcard stats for lesson $lessonId: $flashcardsWithAttempts flashcards, $totalAttempts attempts, $correctAttempts correct, ${(accuracy * 100).toStringAsFixed(1)}% accuracy');

      return {
        'completed': flashcardsWithAttempts,
        'correct': correctAttempts,
        'accuracy': accuracy,
      };
    } catch (e) {
      print('Error calculating flashcard comprehension: $e');
      return {
        'completed': 0,
        'correct': 0,
        'accuracy': 0.0,
      };
    }
  }

  /// Get enhanced progress dashboard with rich insights
  ///
  /// Returns comprehensive progress metrics including:
  /// - Basic progress (total/completed lessons, percentage)
  /// - Schedule adherence (ahead/behind, on schedule)
  /// - Performance (avg comprehension, flashcard accuracy)
  /// - Time metrics (study streak, avg time per lesson, total time)
  /// - Weak topics with actionable suggestions
  /// - Predictions (estimated completion date, recommended focus)
  Future<ProgressDashboard> getEnhancedProgressDashboard(String userId) async {
    try {
      print('Generating enhanced progress dashboard for user $userId');

      // Step 1: Get basic progress from TimetableStudyService
      final basicProgress =
          await _timetableStudyService.getProgressDashboard(userId);

      // Step 2: Get all timetables with completed lessons
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        print('No active timetables found, returning empty dashboard');
        return _emptyDashboard();
      }

      // Step 3: Calculate enhanced metrics
      int totalStudyTimeMinutes = 0;
      int totalFlashcardsCompleted = 0;
      int totalFlashcardsCorrect = 0;
      final completedLessonDates = <DateTime>[];
      final weakTopicsList = <WeakTopic>[];

      for (final timetableDoc in timetableSnapshot.docs) {
        final timetableData = timetableDoc.data();
        final weeklySchedule =
            timetableData['weeklySchedule'] as List<dynamic>? ?? [];

        for (final week in weeklySchedule) {
          final weekMap = week as Map<String, dynamic>;
          final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

          for (final lesson in lessons) {
            final lessonMap = lesson as Map<String, dynamic>;

            if (lessonMap['completed'] == true) {
              // Time tracking
              final studyTime =
                  (lessonMap['studyTimeMinutes'] as num?)?.toInt() ?? 0;
              totalStudyTimeMinutes += studyTime;

              // Completion date tracking
              final completedAtTimestamp =
                  lessonMap['completedAt'] as Timestamp?;
              if (completedAtTimestamp != null) {
                completedLessonDates.add(completedAtTimestamp.toDate());
              }

              // Flashcard stats
              final lessonId = lessonMap['lessonId'] as String?;
              if (lessonId != null) {
                final flashcardStats =
                    await _calculateComprehensionFromFlashcards(
                        userId, lessonId);
                totalFlashcardsCompleted += flashcardStats['completed'] as int;
                totalFlashcardsCorrect += flashcardStats['correct'] as int;

                // Check if weak topic
                final comprehension =
                    (lessonMap['comprehensionScore'] as num?)?.toDouble() ??
                        0.0;
                final flashcardAccuracy = flashcardStats['accuracy'] as double;

                if (comprehension < 3.5 || flashcardAccuracy < 0.70) {
                  weakTopicsList.add(
                    await _createWeakTopic(lessonMap, flashcardStats),
                  );
                }
              }
            }
          }
        }
      }

      // Step 4: Calculate time-based metrics
      final avgTimePerLesson = (basicProgress['completedLessons'] as int) > 0
          ? totalStudyTimeMinutes / (basicProgress['completedLessons'] as int)
          : 0.0;

      final studyStreak = _calculateStudyStreak(completedLessonDates);
      final lastStudyDate =
          completedLessonDates.isNotEmpty ? completedLessonDates.last : null;

      // Step 5: Calculate flashcard accuracy
      final avgFlashcardAccuracy = totalFlashcardsCompleted > 0
          ? (totalFlashcardsCorrect / totalFlashcardsCompleted)
          : 0.0;

      // Step 6: Sort and limit weak topics
      weakTopicsList
          .sort((a, b) => a.comprehensionScore.compareTo(b.comprehensionScore));
      final topWeakTopics = weakTopicsList.take(5).toList();

      // Step 7: Calculate predictions
      final today = DateTime.now();
      final remainingLessons = (basicProgress['totalLessons'] as int) -
          (basicProgress['completedLessons'] as int);
      final daysUntilCompletion = avgTimePerLesson > 0 && studyStreak > 0
          ? (remainingLessons * avgTimePerLesson / 60 / 2)
              .ceil() // Assume 2 hours/day
          : 0;
      final estimatedCompletionDate = daysUntilCompletion > 0
          ? today.add(Duration(days: daysUntilCompletion))
          : null;

      // Step 8: Determine recommended focus
      final recommendedFocus = _determineRecommendedFocus(
        basicProgress: basicProgress,
        weakTopics: topWeakTopics,
        onSchedule: basicProgress['onSchedule'] as bool,
      );

      print(
          'Dashboard generated: ${basicProgress['completedLessons']}/${basicProgress['totalLessons']} lessons, ${studyStreak} day streak');

      return ProgressDashboard(
        totalLessons: basicProgress['totalLessons'] as int,
        completedLessons: basicProgress['completedLessons'] as int,
        progressPercentage: basicProgress['progressPercentage'] as double,
        onSchedule: basicProgress['onSchedule'] as bool,
        lessonsAhead: basicProgress['lessonsAhead'] as int,
        lessonsBehind: basicProgress['lessonsBehind'] as int,
        shouldBeCompleted:
            basicProgress['completedLessons'] as int, // Simplified
        avgComprehension: basicProgress['avgComprehension'] as double,
        avgFlashcardAccuracy: avgFlashcardAccuracy,
        totalFlashcardsCompleted: totalFlashcardsCompleted,
        totalFlashcardsCorrect: totalFlashcardsCorrect,
        totalStudyTimeMinutes: totalStudyTimeMinutes,
        avgTimePerLesson: avgTimePerLesson,
        studyStreak: studyStreak,
        lastStudyDate: lastStudyDate,
        weakTopics: topWeakTopics,
        estimatedCompletionDate: estimatedCompletionDate,
        daysUntilCompletion: daysUntilCompletion,
        recommendedFocus: recommendedFocus,
      );
    } catch (e, stackTrace) {
      print('Error generating enhanced progress dashboard: $e');
      print(stackTrace);
      return _emptyDashboard();
    }
  }

  /// Create a WeakTopic with actionable suggestions
  Future<WeakTopic> _createWeakTopic(
    Map<String, dynamic> lessonMap,
    Map<String, dynamic> flashcardStats,
  ) async {
    final lessonId = lessonMap['lessonId'] as String? ?? '';
    final topic = lessonMap['topicTitle'] as String? ?? 'Unknown Topic';
    final subject = lessonMap['subject'] as String? ?? 'Unknown Subject';
    final comprehension =
        (lessonMap['comprehensionScore'] as num?)?.toDouble() ?? 0.0;
    final flashcardAccuracy = flashcardStats['accuracy'] as double;
    final attemptsCount = flashcardStats['completed'] as int;
    final correctCount = flashcardStats['correct'] as int;
    final completedAtTimestamp = lessonMap['completedAt'] as Timestamp?;
    final completedAt = completedAtTimestamp?.toDate();

    // Generate actionable suggestions
    final suggestions = <String>[];

    if (flashcardAccuracy < 0.50) {
      suggestions.add('Review all "$topic" flashcards again');
      suggestions.add('Re-read the source material for $topic');
    } else if (flashcardAccuracy < 0.70) {
      suggestions.add('Practice "$topic" flashcards until 80% accuracy');
      suggestions.add('Focus on incorrect answers');
    }

    if (comprehension < 3.0) {
      suggestions.add('Schedule extra 30 minutes for $topic');
    }

    if (suggestions.isEmpty) {
      suggestions.add('Continue reviewing "$topic" regularly');
    }

    return WeakTopic(
      lessonId: lessonId,
      topic: topic,
      subject: subject,
      comprehensionScore: comprehension,
      flashcardAccuracy: flashcardAccuracy,
      completedAt: completedAt,
      attemptsCount: attemptsCount,
      correctCount: correctCount,
      suggestions: suggestions,
    );
  }

  /// Calculate study streak (consecutive days with completed lessons)
  int _calculateStudyStreak(List<DateTime> completedDates) {
    if (completedDates.isEmpty) return 0;

    // Sort dates in descending order (most recent first)
    final sortedDates = List<DateTime>.from(completedDates);
    sortedDates.sort((a, b) => b.compareTo(a));

    // Normalize to date-only (remove time)
    final normalizedDates = sortedDates
        .map((date) {
          return DateTime(date.year, date.month, date.day);
        })
        .toSet()
        .toList();

    normalizedDates.sort((a, b) => b.compareTo(a));

    // Check if today or yesterday is included (streak must be recent)
    final today = DateTime.now();
    final todayNormalized = DateTime(today.year, today.month, today.day);
    final yesterday = todayNormalized.subtract(const Duration(days: 1));

    if (!normalizedDates.contains(todayNormalized) &&
        !normalizedDates.contains(yesterday)) {
      return 0; // Streak broken
    }

    // Count consecutive days
    int streak = 1;
    DateTime currentDate = normalizedDates[0];

    for (int i = 1; i < normalizedDates.length; i++) {
      final previousDay = currentDate.subtract(const Duration(days: 1));
      if (normalizedDates[i].isAtSameMomentAs(previousDay)) {
        streak++;
        currentDate = normalizedDates[i];
      } else {
        break; // Streak broken
      }
    }

    return streak;
  }

  /// Determine recommended focus based on progress
  String _determineRecommendedFocus({
    required Map<String, dynamic> basicProgress,
    required List<WeakTopic> weakTopics,
    required bool onSchedule,
  }) {
    // Priority 1: Behind schedule
    if (!onSchedule) {
      final lessonsBehind = basicProgress['lessonsBehind'] as int;
      return 'Catch up on $lessonsBehind lessons to get back on schedule';
    }

    // Priority 2: Weak topics
    if (weakTopics.isNotEmpty) {
      final weakestTopic = weakTopics.first;
      return 'Focus on improving "${weakestTopic.topic}" (current: ${(weakestTopic.comprehensionScore * 20).toStringAsFixed(0)}%)';
    }

    // Priority 3: Maintain momentum
    final lessonsAhead = basicProgress['lessonsAhead'] as int;
    if (lessonsAhead > 0) {
      return 'Great work! You\'re $lessonsAhead lessons ahead of schedule';
    }

    // Default
    return 'Continue with today\'s scheduled lessons';
  }

  /// Get empty dashboard (fallback when no data)
  ProgressDashboard _emptyDashboard() {
    return ProgressDashboard(
      totalLessons: 0,
      completedLessons: 0,
      progressPercentage: 0.0,
      onSchedule: true,
      lessonsAhead: 0,
      lessonsBehind: 0,
      shouldBeCompleted: 0,
      avgComprehension: 0.0,
      avgFlashcardAccuracy: 0.0,
      totalFlashcardsCompleted: 0,
      totalFlashcardsCorrect: 0,
      totalStudyTimeMinutes: 0,
      avgTimePerLesson: 0.0,
      studyStreak: 0,
      lastStudyDate: null,
      weakTopics: [],
      estimatedCompletionDate: null,
      daysUntilCompletion: 0,
      recommendedFocus: 'Start your first lesson to begin tracking progress',
    );
  }

  /// Get lesson completion history
  ///
  /// Returns all completed lessons with detailed metrics, sorted by completion date
  Future<List<LessonHistoryEntry>> getLessonCompletionHistory(
    String userId, {
    int? limit,
  }) async {
    try {
      print('Fetching lesson completion history for user $userId');

      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        return [];
      }

      final history = <LessonHistoryEntry>[];

      for (final timetableDoc in timetableSnapshot.docs) {
        final timetableData = timetableDoc.data();
        final weeklySchedule =
            timetableData['weeklySchedule'] as List<dynamic>? ?? [];

        for (final week in weeklySchedule) {
          final weekMap = week as Map<String, dynamic>;
          final lessons = weekMap['lessons'] as List<dynamic>? ?? [];

          for (final lesson in lessons) {
            final lessonMap = lesson as Map<String, dynamic>;

            if (lessonMap['completed'] == true) {
              final lessonId = lessonMap['lessonId'] as String? ?? '';
              final topic = lessonMap['topicTitle'] as String? ?? 'Unknown';
              final subject = lessonMap['subject'] as String? ?? 'Unknown';
              final completedAtTimestamp =
                  lessonMap['completedAt'] as Timestamp?;
              final completedAt =
                  completedAtTimestamp?.toDate() ?? DateTime.now();
              final comprehension =
                  (lessonMap['comprehensionScore'] as num?)?.toDouble() ?? 0.0;
              final studyTime =
                  (lessonMap['studyTimeMinutes'] as num?)?.toInt() ?? 0;
              final isReview = lessonMap['isReview'] as bool? ?? false;

              // Get flashcard stats
              final flashcardStats =
                  await _calculateComprehensionFromFlashcards(userId, lessonId);
              final flashcardsCompleted = flashcardStats['completed'] as int;
              final flashcardsCorrect = flashcardStats['correct'] as int;
              final accuracy = flashcardStats['accuracy'] as double;

              history.add(LessonHistoryEntry(
                lessonId: lessonId,
                topic: topic,
                subject: subject,
                completedAt: completedAt,
                comprehensionScore: comprehension,
                studyTimeMinutes: studyTime,
                flashcardsCompleted: flashcardsCompleted,
                flashcardsCorrect: flashcardsCorrect,
                accuracy: accuracy,
                isReview: isReview,
              ));
            }
          }
        }
      }

      // Sort by completion date (most recent first)
      history.sort((a, b) => b.completedAt.compareTo(a.completedAt));

      // Apply limit if specified
      if (limit != null && limit > 0) {
        return history.take(limit).toList();
      }

      print('Found ${history.length} completed lessons');
      return history;
    } catch (e) {
      print('Error fetching lesson completion history: $e');
      return [];
    }
  }

  /// Get weak topics with detailed suggestions
  ///
  /// Returns weak topics sorted by priority (lowest comprehension first)
  /// with actionable recommendations for each
  Future<List<WeakTopic>> getWeakTopicsWithSuggestions(
    String userId, {
    int limit = 5,
  }) async {
    try {
      print('Fetching weak topics for user $userId');

      final dashboard = await getEnhancedProgressDashboard(userId);
      final weakTopics = dashboard.weakTopics;

      print('Found ${weakTopics.length} weak topics');
      return weakTopics.take(limit).toList();
    } catch (e) {
      print('Error fetching weak topics: $e');
      return [];
    }
  }
}

/// Unified Progress Calculation Service
///
/// Single source of truth for all progress calculations across the app.
/// Eliminates inconsistencies between dashboard, timetable, and flashcard progress displays.
///
/// **Problem Solved:**
/// Previously, 3 different services calculated progress independently:
/// - TimetableStudyService: Lessons completed / total lessons
/// - FlashcardQueueService: Flashcards answered / total flashcards
/// - LessonProgressService: Flashcard accuracy-based comprehension
///
/// This caused users to see different progress percentages for the same course:
/// - Dashboard: 75%
/// - Flashcard screen: 60%
/// - Timetable: 85%
///
/// **Solution:**
/// Weighted progress calculation combining 3 components:
/// - Lesson completion (40% weight)
/// - Flashcard mastery (40% weight)
/// - Review consistency (20% weight)
///
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Course progress data model
class CourseProgress {
  final String courseId;
  final String userId;
  final double overallPercentage; // 0-100 (weighted average)
  final double lessonPercentage; // 0-100 (lessons completed)
  final double flashcardPercentage; // 0-100 (flashcard mastery)
  final double reviewPercentage; // 0-100 (review consistency)
  final DateTime calculatedAt;

  // Additional metrics
  final int completedLessons;
  final int totalLessons;
  final int masteredFlashcards;
  final int totalFlashcards;
  final int reviewStreak;

  CourseProgress({
    required this.courseId,
    required this.userId,
    required this.overallPercentage,
    required this.lessonPercentage,
    required this.flashcardPercentage,
    required this.reviewPercentage,
    required this.calculatedAt,
    required this.completedLessons,
    required this.totalLessons,
    required this.masteredFlashcards,
    required this.totalFlashcards,
    required this.reviewStreak,
  });

  Map<String, dynamic> toJson() => {
        'courseId': courseId,
        'userId': userId,
        'overallPercentage': overallPercentage,
        'lessonPercentage': lessonPercentage,
        'flashcardPercentage': flashcardPercentage,
        'reviewPercentage': reviewPercentage,
        'calculatedAt': Timestamp.fromDate(calculatedAt),
        'completedLessons': completedLessons,
        'totalLessons': totalLessons,
        'masteredFlashcards': masteredFlashcards,
        'totalFlashcards': totalFlashcards,
        'reviewStreak': reviewStreak,
      };

  factory CourseProgress.fromJson(Map<String, dynamic> json) => CourseProgress(
        courseId: json['courseId'],
        userId: json['userId'],
        overallPercentage: (json['overallPercentage'] as num).toDouble(),
        lessonPercentage: (json['lessonPercentage'] as num).toDouble(),
        flashcardPercentage: (json['flashcardPercentage'] as num).toDouble(),
        reviewPercentage: (json['reviewPercentage'] as num).toDouble(),
        calculatedAt: (json['calculatedAt'] as Timestamp).toDate(),
        completedLessons: json['completedLessons'] as int,
        totalLessons: json['totalLessons'] as int,
        masteredFlashcards: json['masteredFlashcards'] as int,
        totalFlashcards: json['totalFlashcards'] as int,
        reviewStreak: json['reviewStreak'] as int,
      );
}

/// Progress Calculation Service
class ProgressCalculationService {
  final FirebaseFirestore _firestore;

  // Cache duration: 5 minutes
  static const _cacheDuration = Duration(minutes: 5);

  ProgressCalculationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Calculate course progress with weighted components
  ///
  /// This is the single source of truth for ALL progress calculations.
  /// All UI components should call this method instead of calculating their own progress.
  ///
  /// **Weights:**
  /// - Lesson completion: 40%
  /// - Flashcard mastery: 40%
  /// - Review consistency: 20%
  Future<CourseProgress> calculateCourseProgress({
    required String userId,
    required String courseId,
    bool forceRecalculate = false,
  }) async {
    try {
      // Check cache first (unless forcing recalculation)
      if (!forceRecalculate) {
        final cached = await _getFromCache(userId, courseId);
        if (cached != null) {
          Logger.info('Using cached progress for course $courseId');
          return cached;
        }
      }

      // Component 1: Lesson completion (40% weight)
      final lessonProgress = await _calculateLessonProgress(userId, courseId);

      // Component 2: Flashcard mastery (40% weight)
      final flashcardProgress =
          await _calculateFlashcardProgress(userId, courseId);

      // Component 3: Review consistency (20% weight)
      final reviewProgress = await _calculateReviewProgress(userId, courseId);

      // Weighted average
      final overallProgress = (lessonProgress.percentage * 0.4 +
              flashcardProgress.percentage * 0.4 +
              reviewProgress.percentage * 0.2)
          .clamp(0.0, 100.0);

      final progress = CourseProgress(
        courseId: courseId,
        userId: userId,
        overallPercentage: overallProgress,
        lessonPercentage: lessonProgress.percentage,
        flashcardPercentage: flashcardProgress.percentage,
        reviewPercentage: reviewProgress.percentage,
        calculatedAt: DateTime.now(),
        completedLessons: lessonProgress.completed,
        totalLessons: lessonProgress.total,
        masteredFlashcards: flashcardProgress.mastered,
        totalFlashcards: flashcardProgress.total,
        reviewStreak: reviewProgress.streak,
      );

      // Cache result for 5 minutes
      await _cacheProgress(progress);

      Logger.info(
          'Calculated progress for course $courseId: ${overallProgress.toStringAsFixed(1)}%');

      return progress;
    } catch (e, stackTrace) {
      Logger.error('Failed to calculate course progress', null, e, stackTrace);
      // Return default progress on error
      return CourseProgress(
        courseId: courseId,
        userId: userId,
        overallPercentage: 0.0,
        lessonPercentage: 0.0,
        flashcardPercentage: 0.0,
        reviewPercentage: 0.0,
        calculatedAt: DateTime.now(),
        completedLessons: 0,
        totalLessons: 0,
        masteredFlashcards: 0,
        totalFlashcards: 0,
        reviewStreak: 0,
      );
    }
  }

  /// Calculate lesson completion progress
  Future<_LessonProgressData> _calculateLessonProgress(
    String userId,
    String courseId,
  ) async {
    try {
      // Get all lessons for this course from timetable
      final lessonsQuery = await _firestore
          .collectionGroup('dailyLessons')
          .where('courseId', isEqualTo: courseId)
          .where('userId', isEqualTo: userId)
          .get();

      if (lessonsQuery.docs.isEmpty) {
        return _LessonProgressData(percentage: 0.0, completed: 0, total: 0);
      }

      final totalLessons = lessonsQuery.docs.length;
      final completedLessons = lessonsQuery.docs
          .where((doc) => doc.data()['completed'] == true)
          .length;

      final percentage =
          (completedLessons / totalLessons * 100).clamp(0.0, 100.0);

      return _LessonProgressData(
        percentage: percentage,
        completed: completedLessons,
        total: totalLessons,
      );
    } catch (e) {
      Logger.warning('Failed to calculate lesson progress: $e');
      return _LessonProgressData(percentage: 0.0, completed: 0, total: 0);
    }
  }

  /// Calculate flashcard mastery progress
  Future<_FlashcardProgressData> _calculateFlashcardProgress(
    String userId,
    String courseId,
  ) async {
    try {
      // Get all flashcards for this course
      final flashcardsQuery = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('courseId', isEqualTo: courseId)
          .get();

      if (flashcardsQuery.docs.isEmpty) {
        return _FlashcardProgressData(percentage: 0.0, mastered: 0, total: 0);
      }

      final totalFlashcards = flashcardsQuery.docs.length;

      // Mastered = easeFactor >= 2.5 OR reviewCount >= 3 with avgQuality >= 4
      final masteredFlashcards = flashcardsQuery.docs.where((doc) {
        final data = doc.data();
        final easeFactor = (data['easeFactor'] as num?)?.toDouble() ?? 1.3;
        final reviewCount = (data['reviewCount'] as num?)?.toInt() ?? 0;
        final correctAttempts = (data['correctAttempts'] as num?)?.toInt() ?? 0;
        final totalAttempts = (data['attempts'] as num?)?.toInt() ?? 0;

        // Mastered if:
        // 1. High ease factor (easy to remember)
        // 2. OR multiple reviews with high accuracy
        return easeFactor >= 2.5 ||
            (reviewCount >= 3 &&
                totalAttempts > 0 &&
                correctAttempts / totalAttempts >= 0.8);
      }).length;

      final percentage =
          (masteredFlashcards / totalFlashcards * 100).clamp(0.0, 100.0);

      return _FlashcardProgressData(
        percentage: percentage,
        mastered: masteredFlashcards,
        total: totalFlashcards,
      );
    } catch (e) {
      Logger.warning('Failed to calculate flashcard progress: $e');
      return _FlashcardProgressData(percentage: 0.0, mastered: 0, total: 0);
    }
  }

  /// Calculate review consistency progress
  Future<_ReviewProgressData> _calculateReviewProgress(
    String userId,
    String courseId,
  ) async {
    try {
      // Check spaced repetition adherence (did user review when scheduled?)
      final spacedRepQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('courseId', isEqualTo: courseId)
          .get();

      if (spacedRepQuery.docs.isEmpty) {
        return _ReviewProgressData(percentage: 100.0, streak: 0);
      }

      final now = DateTime.now();
      int onTimeReviews = 0;
      int overdue = 0;
      int currentStreak = 0;

      for (final doc in spacedRepQuery.docs) {
        final data = doc.data();
        final nextReview = (data['nextReview'] as Timestamp?)?.toDate();
        final lastReview = (data['lastReview'] as Timestamp?)?.toDate();

        if (nextReview == null) continue;

        if (lastReview != null && lastReview.isAfter(nextReview)) {
          // Reviewed after due date but still reviewed
          onTimeReviews++;
        } else if (now.isBefore(nextReview)) {
          // Not yet due, count as on-time
          onTimeReviews++;
          currentStreak++;
        } else {
          // Overdue
          overdue++;
        }
      }

      final totalScheduled = onTimeReviews + overdue;
      final percentage = totalScheduled > 0
          ? (onTimeReviews / totalScheduled * 100).clamp(0.0, 100.0)
          : 100.0; // Default to 100% if no reviews yet

      return _ReviewProgressData(
        percentage: percentage,
        streak: currentStreak,
      );
    } catch (e) {
      Logger.warning('Failed to calculate review progress: $e');
      return _ReviewProgressData(percentage: 100.0, streak: 0);
    }
  }

  /// Cache progress for 5 minutes
  Future<void> _cacheProgress(CourseProgress progress) async {
    try {
      await _firestore
          .collection('progress_cache')
          .doc('${progress.userId}_${progress.courseId}')
          .set(progress.toJson());
    } catch (e) {
      Logger.warning('Failed to cache progress: $e');
    }
  }

  /// Get progress from cache
  Future<CourseProgress?> _getFromCache(String userId, String courseId) async {
    try {
      final doc = await _firestore
          .collection('progress_cache')
          .doc('${userId}_$courseId')
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final calculatedAt = (data['calculatedAt'] as Timestamp).toDate();

      // Check if cache is still valid (< 5 minutes old)
      if (DateTime.now().difference(calculatedAt) > _cacheDuration) {
        return null;
      }

      return CourseProgress.fromJson(data);
    } catch (e) {
      Logger.warning('Failed to get cached progress: $e');
      return null;
    }
  }

  /// Invalidate cache for a course (call this after lesson completion or flashcard answer)
  Future<void> invalidateCache(String userId, String courseId) async {
    try {
      await _firestore
          .collection('progress_cache')
          .doc('${userId}_$courseId')
          .delete();
      Logger.info('Invalidated progress cache for course $courseId');
    } catch (e) {
      Logger.warning('Failed to invalidate cache: $e');
    }
  }

  /// Get progress for multiple courses (batch operation)
  Future<List<CourseProgress>> calculateProgressForCourses({
    required String userId,
    required List<String> courseIds,
  }) async {
    final results = await Future.wait(
      courseIds.map((courseId) => calculateCourseProgress(
            userId: userId,
            courseId: courseId,
          )),
    );
    return results;
  }
}

// Internal data classes
class _LessonProgressData {
  final double percentage;
  final int completed;
  final int total;

  _LessonProgressData({
    required this.percentage,
    required this.completed,
    required this.total,
  });
}

class _FlashcardProgressData {
  final double percentage;
  final int mastered;
  final int total;

  _FlashcardProgressData({
    required this.percentage,
    required this.mastered,
    required this.total,
  });
}

class _ReviewProgressData {
  final double percentage;
  final int streak;

  _ReviewProgressData({
    required this.percentage,
    required this.streak,
  });
}

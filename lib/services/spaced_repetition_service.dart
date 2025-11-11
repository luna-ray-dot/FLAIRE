import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Spaced Repetition Service using SM-2 Algorithm
///
/// Tracks student performance and schedules review sessions
/// based on the SuperMemo SM-2 algorithm
class SpacedRepetitionService {
  final FirebaseFirestore _firestore;

  SpacedRepetitionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Update spaced repetition data after a study session
  ///
  /// [userId] - Student's user ID
  /// [lessonId] - Lesson/flashcard set ID
  /// [quality] - Quality score (0-5) from AI evaluation
  ///
  /// Returns next review date
  Future<DateTime> updateRepetitionData({
    required String userId,
    required String lessonId,
    required int quality,
  }) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .doc(lessonId);

      final doc = await docRef.get();
      final now = DateTime.now();

      Map<String, dynamic> data;

      if (!doc.exists) {
        // First review
        data = _calculateFirstReview(quality, now);
      } else {
        // Subsequent review
        final existingData = doc.data()!;
        data = _calculateNextReview(
          quality: quality,
          easeFactor: (existingData['easeFactor'] as num?)?.toDouble() ?? 2.5,
          interval: (existingData['interval'] as num?)?.toInt() ?? 1,
          repetitions: (existingData['repetitions'] as num?)?.toInt() ?? 0,
          now: now,
        );
      }

      // Save updated data
      await docRef.set(data, SetOptions(merge: true));

      Logger.info(
          'Updated spaced repetition for lesson $lessonId, next review: ${data['nextReview']}');

      return (data['nextReview'] as Timestamp).toDate();
    } catch (e) {
      Logger.error('Error updating spaced repetition: $e');
      // Fallback: schedule review in 1 day
      return DateTime.now().add(const Duration(days: 1));
    }
  }

  /// Calculate first review data
  Map<String, dynamic> _calculateFirstReview(int quality, DateTime now) {
    final interval = quality >= 3 ? 1 : 0; // 1 day if quality >= 3
    final nextReview = now.add(Duration(days: interval));

    return {
      'lessonId': '',
      'easeFactor': 2.5,
      'interval': interval,
      'repetitions': quality >= 3 ? 1 : 0,
      'quality': quality,
      'lastReview': Timestamp.fromDate(now),
      'nextReview': Timestamp.fromDate(nextReview),
      'totalReviews': 1,
      'weakSpot': quality < 3,
    };
  }

  /// Calculate next review using SM-2 algorithm
  Map<String, dynamic> _calculateNextReview({
    required int quality,
    required double easeFactor,
    required int interval,
    required int repetitions,
    required DateTime now,
  }) {
    // SM-2 Algorithm
    double newEaseFactor = easeFactor;
    int newInterval;
    int newRepetitions;

    if (quality >= 3) {
      // Correct answer
      if (repetitions == 0) {
        newInterval = 1;
      } else if (repetitions == 1) {
        newInterval = 6;
      } else {
        newInterval = (interval * easeFactor).round();
      }
      newRepetitions = repetitions + 1;
    } else {
      // Incorrect answer - reset
      newInterval = 1;
      newRepetitions = 0;
    }

    // Update ease factor based on quality
    newEaseFactor =
        easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));

    // Ensure ease factor is at least 1.3
    if (newEaseFactor < 1.3) {
      newEaseFactor = 1.3;
    }

    final nextReview = now.add(Duration(days: newInterval));

    return {
      'easeFactor': newEaseFactor,
      'interval': newInterval,
      'repetitions': newRepetitions,
      'quality': quality,
      'lastReview': Timestamp.fromDate(now),
      'nextReview': Timestamp.fromDate(nextReview),
      'weakSpot': quality < 3,
    };
  }

  /// Get lessons due for review today
  Future<List<Map<String, dynamic>>> getLessonsDueToday(String userId) async {
    try {
      final today = DateTime.now();
      final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('nextReview', isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('nextReview')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'lessonId': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting lessons due today: $e');
      return [];
    }
  }

  /// Get weak spots (lessons with quality < 3)
  Future<List<Map<String, dynamic>>> getWeakSpots(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('weakSpot', isEqualTo: true)
          .orderBy('lastReview', descending: true)
          .limit(20)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'lessonId': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting weak spots: $e');
      return [];
    }
  }

  /// Calculate mastery level for a lesson (0.0 - 1.0)
  double calculateMastery({
    required int repetitions,
    required double easeFactor,
    required int quality,
  }) {
    // Mastery based on repetitions, ease factor, and recent quality
    final repetitionScore = (repetitions / 10).clamp(0.0, 0.4);
    final easeScore = ((easeFactor - 1.3) / 1.2).clamp(0.0, 0.3);
    final qualityScore = (quality / 5.0) * 0.3;

    return (repetitionScore + easeScore + qualityScore).clamp(0.0, 1.0);
  }

  /// Remove lesson from weak spots if mastered (mastery >= 0.9)
  Future<void> updateWeakSpotStatus({
    required String userId,
    required String lessonId,
    required double mastery,
  }) async {
    try {
      if (mastery >= 0.9) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('spaced_repetition')
            .doc(lessonId)
            .update({'weakSpot': false});

        Logger.info('Removed lesson $lessonId from weak spots (mastered)');
      }
    } catch (e) {
      Logger.error('Error updating weak spot status: $e');
    }
  }
}

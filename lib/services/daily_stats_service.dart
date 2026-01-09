import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Service for tracking daily study statistics
/// Tracks flashcards completed today, study time, goals, etc.
class DailyStatsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get flashcards completed today
  Future<int> getCardsCompletedToday(String userId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Query flashcard sessions completed today
      final snapshot = await _firestore
          .collection('flashcard_sessions')
          .where('userId', isEqualTo: userId)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('completedAt', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      // Count total cards from all sessions today
      int totalCards = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalCards += (data['cardsReviewed'] as int? ?? 0);
      }

      Logger.info('User $userId completed $totalCards cards today');
      return totalCards;
    } catch (e) {
      Logger.error('Error getting daily card count: $e');
      return 0;
    }
  }

  /// Listen to daily card count (real-time)
  Stream<int> listenToDailyCardCount(String userId) {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    return _firestore
        .collection('flashcard_sessions')
        .where('userId', isEqualTo: userId)
        .where('completedAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .snapshots()
        .map((snapshot) {
      int totalCards = 0;
      for (final doc in snapshot.docs) {
        totalCards += (doc.data()['cardsReviewed'] as int? ?? 0);
      }
      return totalCards;
    });
  }

  /// Get user's daily goal
  Future<int> getDailyGoal(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return userDoc.data()?['dailyCardGoal'] as int? ?? 50;
    } catch (e) {
      Logger.error('Error getting daily goal: $e');
      return 50; // Default
    }
  }

  /// Update user's daily goal
  Future<void> updateDailyGoal(String userId, int newGoal) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'dailyCardGoal': newGoal,
        'dailyGoalUpdatedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Updated daily goal for $userId: $newGoal');
    } catch (e) {
      Logger.error('Error updating daily goal: $e');
    }
  }

  /// Get study time today (in minutes)
  Future<int> getStudyTimeToday(String userId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('endTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('endTime', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      int totalMinutes = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalMinutes += (data['durationMinutes'] as int? ?? 0);
      }

      return totalMinutes;
    } catch (e) {
      Logger.error('Error getting study time today: $e');
      return 0;
    }
  }

  /// Get weekly stats
  Future<Map<String, dynamic>> getWeeklyStats(String userId) async {
    try {
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final startDate =
          DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

      final sessionsSnapshot = await _firestore
          .collection('flashcard_sessions')
          .where('userId', isEqualTo: userId)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .get();

      int totalCards = 0;
      int totalSessions = sessionsSnapshot.docs.length;
      final Map<int, int> cardsByDay = {}; // weekday -> card count

      for (final doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final cards = data['cardsReviewed'] as int? ?? 0;
        totalCards += cards;

        final completedAt = (data['completedAt'] as Timestamp?)?.toDate();
        if (completedAt != null) {
          final weekday = completedAt.weekday;
          cardsByDay[weekday] = (cardsByDay[weekday] ?? 0) + cards;
        }
      }

      return {
        'totalCards': totalCards,
        'totalSessions': totalSessions,
        'cardsByDay': cardsByDay,
        'averagePerDay': totalCards / 7,
      };
    } catch (e) {
      Logger.error('Error getting weekly stats: $e');
      return {
        'totalCards': 0,
        'totalSessions': 0,
        'cardsByDay': {},
        'averagePerDay': 0.0,
      };
    }
  }

  /// Check if daily goal is reached
  Future<bool> isDailyGoalReached(String userId) async {
    try {
      final cardsCompleted = await getCardsCompletedToday(userId);
      final goal = await getDailyGoal(userId);
      return cardsCompleted >= goal;
    } catch (e) {
      Logger.error('Error checking daily goal: $e');
      return false;
    }
  }

  /// Get current streak (consecutive days with goal reached)
  Future<int> getCurrentStreak(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return userDoc.data()?['currentStreak'] as int? ?? 0;
    } catch (e) {
      Logger.error('Error getting current streak: $e');
      return 0;
    }
  }

  /// Update streak (call this when daily goal is reached)
  Future<void> updateStreak(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};

      final currentStreak = userData['currentStreak'] as int? ?? 0;
      final lastStreakDate =
          (userData['lastStreakDate'] as Timestamp?)?.toDate();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));

      int newStreak = currentStreak;

      if (lastStreakDate == null) {
        // First time
        newStreak = 1;
      } else {
        final lastStreakDay = DateTime(
          lastStreakDate.year,
          lastStreakDate.month,
          lastStreakDate.day,
        );

        if (lastStreakDay.isAtSameMomentAs(yesterday)) {
          // Consecutive day
          newStreak = currentStreak + 1;
        } else if (lastStreakDay.isAtSameMomentAs(today)) {
          // Already updated today
          newStreak = currentStreak;
        } else {
          // Streak broken
          newStreak = 1;
        }
      }

      await _firestore.collection('users').doc(userId).update({
        'currentStreak': newStreak,
        'lastStreakDate': FieldValue.serverTimestamp(),
        'longestStreak': newStreak > (userData['longestStreak'] as int? ?? 0)
            ? newStreak
            : userData['longestStreak'],
      });

      Logger.info('Updated streak for $userId: $newStreak days');
    } catch (e) {
      Logger.error('Error updating streak: $e');
    }
  }

  /// Get progress toward daily goal (0.0 to 1.0)
  Future<double> getDailyGoalProgress(String userId) async {
    try {
      final cardsCompleted = await getCardsCompletedToday(userId);
      final goal = await getDailyGoal(userId);

      if (goal == 0) return 0.0;

      final progress = cardsCompleted / goal;
      return progress > 1.0 ? 1.0 : progress;
    } catch (e) {
      Logger.error('Error getting goal progress: $e');
      return 0.0;
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Motivation Service - Provides motivational messages, streak tracking, and encouragement
///
/// Features:
/// - Time-based motivational quotes (morning/afternoon/evening)
/// - Celebration messages for achievements
/// - Context-aware encouragement
/// - Streak calculation and management
/// - Milestone detection
/// - Performance-based motivation
/// - Mood-based support
class MotivationService {
  static final MotivationService _instance = MotivationService._internal();
  factory MotivationService() => _instance;
  MotivationService._internal();

  final _firestore = FirebaseFirestore.instance;

  // Quote categories
  static const List<String> _morningQuotes = [
    'Every morning is a new opportunity to excel! ☀️',
    'Rise and shine! Today is your day to learn and grow! 🌅',
    'Start your day with purpose. You\'ve got this! 💪',
    'Good morning, champion! Ready to conquer today\'s goals? 🎯',
    'A fresh start awaits. Let\'s make today amazing! ✨',
  ];

  static const List<String> _afternoonQuotes = [
    'Keep the momentum going! You\'re doing great! 💪',
    'Afternoon study sessions are where magic happens! ✨',
    'Stay focused. You\'re halfway to your daily goals! 🎯',
    'Power through the afternoon. Success is near! 🚀',
    'Keep pushing forward. Your effort matters! 🌟',
  ];

  static const List<String> _eveningQuotes = [
    'Evening study time = focused learning time! 🌙',
    'End your day on a high note with productive learning! ⭐',
    'Night owls achieve great things. Keep going! 🦉',
    'Quiet evening hours are perfect for deep learning! 🌃',
    'Finish strong today. Tomorrow awaits your brilliance! 💫',
  ];

  static const List<String> _streakQuotes = [
    'Your consistency is building unstoppable momentum! 🔥',
    'Every day you show up, you\'re investing in your future! 📈',
    'Streaks like yours separate dreamers from achievers! ⚡',
    'Your dedication is truly inspiring! Keep it up! 🌟',
    'Consistency beats intensity every time. You prove it! 💪',
  ];

  static const List<String> _strugglingQuotes = [
    'Struggling is part of learning. You\'re doing great! 💪',
    'Every challenge makes you stronger. Keep pushing! 🌟',
    'Tough topics today = mastery tomorrow! 🎯',
    'You\'re not struggling, you\'re growing! 🌱',
    'The harder the battle, the sweeter the victory! ⚔️',
  ];

  static const List<String> _achievementQuotes = [
    'Outstanding achievement! You\'re on fire! 🔥',
    'Excellence recognized! Keep raising the bar! 🏆',
    'Your hard work is paying off brilliantly! ✨',
    'Success looks good on you! Keep shining! 🌟',
    'You\'re crushing your goals! Unstoppable! 💪',
  ];

  static const List<String> _comebackQuotes = [
    'Welcome back! Your journey continues strong! 🚀',
    'Glad to see you! Let\'s pick up where we left off! 💪',
    'Back in action! Time to make progress! 🎯',
    'Your return marks a fresh opportunity! Let\'s go! ✨',
    'Comeback time! Ready to achieve greatness? 🌟',
  ];

  /// Get daily motivation based on time of day and context
  String getDailyMotivation({String? context}) {
    final hour = DateTime.now().hour;
    List<String> quotes;

    // Check context override first
    if (context != null) {
      switch (context) {
        case 'streak':
          quotes = _streakQuotes;
          break;
        case 'struggling':
          quotes = _strugglingQuotes;
          break;
        case 'achievement':
          quotes = _achievementQuotes;
          break;
        case 'comeback':
          quotes = _comebackQuotes;
          break;
        default:
          quotes = _getTimeBasedQuotes(hour);
      }
    } else {
      quotes = _getTimeBasedQuotes(hour);
    }

    return quotes[DateTime.now().millisecond % quotes.length];
  }

  List<String> _getTimeBasedQuotes(int hour) {
    if (hour < 12) {
      return _morningQuotes;
    } else if (hour < 18) {
      return _afternoonQuotes;
    } else {
      return _eveningQuotes;
    }
  }

  /// Get celebration message for achievements
  String getCelebrationMessage({
    required String achievementType,
    required dynamic value,
  }) {
    switch (achievementType) {
      case 'exam_ace':
        return '🎉 Incredible! You aced that exam with ${value}%! Outstanding performance!';
      case 'streak_milestone':
        return '🔥 Amazing! ${value} day study streak! Your consistency is legendary!';
      case 'mastery_achieved':
        return '🏆 Mastery unlocked in $value! You\'re a true expert now!';
      case 'study_hours':
        return '⏰ Wow! ${value} hours of focused study! Your dedication inspires!';
      case 'weak_spot_overcome':
        return '💪 Victory! You conquered $value! From weakness to strength!';
      case 'first_perfect':
        return '⭐ Perfect score! Your first 100%! This is just the beginning!';
      case 'improvement':
        return '📈 Impressive! ${value}% improvement! Your growth is remarkable!';
      default:
        return '🎊 Congratulations on your achievement! Keep up the excellent work!';
    }
  }

  /// Get context-aware encouragement
  String getEncouragementMessage({
    required String context,
    String? subject,
  }) {
    switch (context) {
      case 'before_exam':
        return '🎯 You\'re prepared! Trust your knowledge and give it your best!';
      case 'after_low_score':
        return '💪 Every score is feedback, not failure. Learn and grow stronger!';
      case 'starting_difficult_topic':
        return '🧗 Challenging topics unlock your greatest potential! Let\'s do this!';
      case 'study_session_start':
        final subjectMsg = subject != null ? ' in $subject' : '';
        return '📚 Time to focus$subjectMsg! You\'ve got this covered!';
      case 'break_time':
        return '☕ Well-deserved break! Rest up, you\'re doing amazing work!';
      case 'late_night':
        return '🌙 Late night dedication! Remember to rest soon - you need energy!';
      case 'early_morning':
        return '🌅 Early bird gets the mastery! Your discipline is impressive!';
      default:
        return '💫 Keep up the great work! Every step forward counts!';
    }
  }

  /// Calculate current streak from Firestore study sessions
  Future<int> getCurrentStreak(String userId) async {
    try {
      // Get study sessions ordered by date
      final sessions = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .orderBy('startTime', descending: true)
          .limit(100)
          .get();

      if (sessions.docs.isEmpty) return 0;

      int streak = 0;
      DateTime? lastDate;
      final today = DateTime.now();
      final todayNormalized = DateTime(today.year, today.month, today.day);

      for (var doc in sessions.docs) {
        final sessionData = doc.data();
        final startTime = (sessionData['startTime'] as Timestamp).toDate();
        final sessionDate =
            DateTime(startTime.year, startTime.month, startTime.day);

        if (lastDate == null) {
          // First session - check if it's today or yesterday
          final daysDiff = todayNormalized.difference(sessionDate).inDays;
          if (daysDiff > 1) {
            // Streak broken
            return 0;
          }
          lastDate = sessionDate;
          streak = 1;
        } else {
          // Check if consecutive day
          final daysDiff = lastDate.difference(sessionDate).inDays;
          if (daysDiff == 0) {
            // Same day, don't increment streak
            continue;
          } else if (daysDiff == 1) {
            // Consecutive day
            streak++;
            lastDate = sessionDate;
          } else {
            // Gap found, streak ends
            break;
          }
        }
      }

      return streak;
    } catch (e) {
      Logger.error('Error calculating streak', null, e);
      return 0;
    }
  }

  /// Get streak message based on days
  String getStreakMessage(int days) {
    if (days == 0) {
      return '🌟 Start your learning streak today! Every journey begins with one step!';
    } else if (days == 1) {
      return '🎯 Great start! Come back tomorrow to build your streak!';
    } else if (days < 7) {
      return '🔥 $days days strong! Keep building that momentum!';
    } else if (days < 14) {
      return '⚡ $days day streak! You\'re on fire! Keep it going!';
    } else if (days < 30) {
      return '💪 $days days! Phenomenal consistency! You\'re unstoppable!';
    } else if (days < 100) {
      return '🏆 $days DAYS! This is legendary! Your dedication is inspiring!';
    } else {
      return '👑 $days DAYS! You\'re a MASTER of consistency! Absolutely incredible!';
    }
  }

  /// Check for milestones and return celebration message
  Future<String?> checkMilestones(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return null;

      final userData = userDoc.data()!;
      final totalExams = userData['totalExamsCompleted'] as int? ?? 0;
      final totalMinutes = userData['totalStudyMinutes'] as int? ?? 0;
      final avgScore = userData['averageScore'] as double? ?? 0.0;

      // Check exam milestones
      if (totalExams == 10) {
        return '🎉 Milestone! 10 exams completed! You\'re building momentum!';
      } else if (totalExams == 50) {
        return '🏆 Milestone! 50 exams completed! You\'re a testing champion!';
      } else if (totalExams == 100) {
        return '👑 LEGENDARY! 100 exams completed! You\'re a master achiever!';
      }

      // Check study hours milestones
      final totalHours = totalMinutes ~/ 60;
      if (totalHours == 10) {
        return '⏰ Milestone! 10 hours of focused study! Dedication recognized!';
      } else if (totalHours == 50) {
        return '⏰ Milestone! 50 hours of study! Your commitment is remarkable!';
      } else if (totalHours == 100) {
        return '⏰ INCREDIBLE! 100 hours of study! You\'re a learning machine!';
      }

      // Check performance milestone
      if (avgScore >= 90 && totalExams >= 5) {
        return '🌟 Excellence Milestone! 90%+ average over $totalExams exams! Outstanding!';
      }

      return null;
    } catch (e) {
      Logger.error('Error checking milestones', null, e);
      return null;
    }
  }

  /// Get performance-based motivation
  Future<String> getPerformanceBasedMotivation(String userId) async {
    try {
      final recentScores = await _firestore
          .collection('users')
          .doc(userId)
          .collection('exam_scores')
          .orderBy('completedAt', descending: true)
          .limit(5)
          .get();

      if (recentScores.docs.isEmpty) {
        return '🚀 Ready to start your learning journey? Your first exam awaits!';
      }

      final scores = recentScores.docs
          .map((doc) => (doc.data()['score'] as num).toDouble())
          .toList();
      final avgScore = scores.reduce((a, b) => a + b) / scores.length;

      if (avgScore >= 90) {
        return '🌟 You\'re consistently scoring 90%+! Excellence is your standard!';
      } else if (avgScore >= 80) {
        return '💪 Strong performance! 80%+ average shows real mastery!';
      } else if (avgScore >= 70) {
        return '📈 Good progress! Keep pushing - you\'re building solid foundations!';
      } else {
        return '🎯 Every score is a learning opportunity! Your growth journey is valuable!';
      }
    } catch (e) {
      Logger.error('Error getting performance motivation', null, e);
      return '💫 Keep learning and growing! Every effort counts!';
    }
  }

  /// Get motivation based on mood
  String getMotivationForMood(String mood) {
    switch (mood.toLowerCase()) {
      case 'excited':
        return '🎉 Harness that excitement! Channel it into focused learning!';
      case 'confident':
        return '💪 Your confidence will carry you far! Let\'s achieve greatness!';
      case 'focused':
        return '🎯 Perfect mindset! Your focus is your superpower!';
      case 'tired':
        return '☕ Take it easy today. Small progress is still progress!';
      case 'stressed':
        return '🌊 Breathe deeply. Break tasks into small, manageable pieces!';
      case 'overwhelmed':
        return '🧘 One step at a time. You don\'t have to do everything at once!';
      case 'frustrated':
        return '💪 Frustration means you\'re growing! Push through - breakthrough awaits!';
      case 'motivated':
        return '🚀 Ride that motivation wave! You\'re unstoppable right now!';
      default:
        return '✨ Whatever you\'re feeling, you\'re capable of amazing things!';
    }
  }

  /// Update streak after study session
  Future<void> updateStreak(String userId) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);
      final userDoc = await userRef.get();

      if (!userDoc.exists) return;

      final userData = userDoc.data()!;
      final lastStudyDate = userData['lastStudyDate'] as Timestamp?;
      final currentStreak = userData['currentStreak'] as int? ?? 0;
      final longestStreak = userData['longestStreak'] as int? ?? 0;

      final today = DateTime.now();
      final todayNormalized = DateTime(today.year, today.month, today.day);

      int newStreak;

      if (lastStudyDate == null) {
        // First session ever
        newStreak = 1;
      } else {
        final lastDate = lastStudyDate.toDate();
        final lastDateNormalized =
            DateTime(lastDate.year, lastDate.month, lastDate.day);
        final daysDiff = todayNormalized.difference(lastDateNormalized).inDays;

        if (daysDiff == 0) {
          // Same day, no change
          return;
        } else if (daysDiff == 1) {
          // Next day, increment
          newStreak = currentStreak + 1;
        } else {
          // Gap, reset to 1
          newStreak = 1;
        }
      }

      // Update Firestore
      await userRef.update({
        'lastStudyDate': Timestamp.fromDate(todayNormalized),
        'currentStreak': newStreak,
        'longestStreak': newStreak > longestStreak ? newStreak : longestStreak,
      });

      Logger.info('Streak updated for user $userId: $newStreak days');
    } catch (e) {
      Logger.error('Error updating streak', null, e);
    }
  }

  /// Get personalized motivation combining multiple factors
  Future<String> getPersonalizedMotivation(String userId) async {
    try {
      // Check milestones first (highest priority)
      final milestone = await checkMilestones(userId);
      if (milestone != null) return milestone;

      // Check streak (high priority)
      final streak = await getCurrentStreak(userId);
      if (streak >= 7) {
        return getStreakMessage(streak);
      }

      // Fall back to performance-based
      return await getPerformanceBasedMotivation(userId);
    } catch (e) {
      Logger.error('Error getting personalized motivation', null, e);
      return getDailyMotivation();
    }
  }
}

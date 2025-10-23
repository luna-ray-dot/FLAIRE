import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/achievement.dart';
import '../utils/logger.dart';
import 'service_notifications.dart';

class AchievementService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Achievement categories
  static const List<String> categories = [
    'study',
    'battle',
    'streak',
    'performance',
    'social',
    'exploration',
    'mastery',
    'special',
  ];

  // Get all available achievements
  Future<List<Achievement>> getAllAchievements() async {
    try {
      final snapshot = await _firestore
          .collection('achievements')
          .orderBy('category')
          .orderBy('difficulty')
          .get();

      return snapshot.docs
          .map((doc) => Achievement.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting achievements: $e');
      return _getDefaultAchievements();
    }
  }

  // Get user's earned achievements
  Future<List<Achievement>> getUserAchievements(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('achievements')
          .where('isEarned', isEqualTo: true)
          .orderBy('earnedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Achievement.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting user achievements: $e');
      return [];
    }
  }

  // Check and update user achievements
  Future<List<Achievement>> checkAndUpdateAchievements(String userId) async {
    try {
      final userData = await _getUserData(userId);
      final allAchievements = await getAllAchievements();
      final userAchievements = await getUserAchievements(userId);

      final earnedAchievementIds = userAchievements.map((a) => a.id).toSet();
      final newAchievements = <Achievement>[];

      for (final achievement in allAchievements) {
        if (earnedAchievementIds.contains(achievement.id)) continue;

        final isEarned =
            await _checkAchievementCondition(achievement, userData);

        if (isEarned) {
          final earnedAchievement = achievement.copyWith(
            isEarned: true,
            earnedAt: DateTime.now(),
            progress: achievement.targetValue,
          );

          // Save to user's achievements
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('achievements')
              .doc(achievement.id)
              .set(earnedAchievement.toFirestore());

          // Update user's total achievements count
          await _firestore.collection('users').doc(userId).update({
            'achievementsEarned': FieldValue.increment(1),
            'lastAchievementEarned': FieldValue.serverTimestamp(),
          });

          newAchievements.add(earnedAchievement);

          // Send achievement notification
          await AchievementServiceNotifications.notifyUnlock(
            userId: userId,
            achievementId: achievement.id,
            achievementName: achievement.title,
            description: achievement.description,
          );

          Logger.info('User $userId earned achievement: ${achievement.title}');
        }
      }

      return newAchievements;
    } catch (e) {
      Logger.error('Error checking achievements: $e');
      return [];
    }
  }

  // Get achievement progress for user
  Future<Map<String, int>> getAchievementProgress(String userId) async {
    try {
      final userData = await _getUserData(userId);
      final allAchievements = await getAllAchievements();
      final progress = <String, int>{};

      for (final achievement in allAchievements) {
        final currentProgress =
            await _calculateAchievementProgress(achievement, userData);
        progress[achievement.id] = currentProgress;
      }

      return progress;
    } catch (e) {
      Logger.error('Error getting achievement progress: $e');
      return {};
    }
  }

  // Get user data for achievement calculations
  Future<Map<String, dynamic>> _getUserData(String userId) async {
    try {
      // Get user document
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};

      // Get study sessions
      final studySessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .get();

      // Get battle results
      final battleResults = await _firestore
          .collection('battle_results')
          .where('userId', isEqualTo: userId)
          .get();

      // Get flashcards
      final flashcards = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      // Get AI tutor conversations
      final aiTutorConversations = await _firestore
          .collection('ai_tutor_conversations')
          .where('userId', isEqualTo: userId)
          .get();

      // Get group messages
      final groupMessages = await _firestore
          .collection('group_messages')
          .where('senderId', isEqualTo: userId)
          .get();

      return {
        'user': userData,
        'studySessions': studySessions.docs,
        'battleResults': battleResults.docs,
        'flashcards': flashcards.docs,
        'aiTutorConversations': aiTutorConversations.docs,
        'groupMessages': groupMessages.docs,
      };
    } catch (e) {
      Logger.error('Error getting user data: $e');
      return {};
    }
  }

  // Check if achievement condition is met
  Future<bool> _checkAchievementCondition(
      Achievement achievement, Map<String, dynamic> userData) async {
    try {
      final currentProgress =
          await _calculateAchievementProgress(achievement, userData);
      return currentProgress >= achievement.targetValue;
    } catch (e) {
      Logger.error('Error checking achievement condition: $e');
      return false;
    }
  }

  // Calculate current progress for an achievement
  Future<int> _calculateAchievementProgress(
      Achievement achievement, Map<String, dynamic> userData) async {
    final studySessions =
        userData['studySessions'] as List<QueryDocumentSnapshot>;
    final battleResults =
        userData['battleResults'] as List<QueryDocumentSnapshot>;
    final flashcards = userData['flashcards'] as List<QueryDocumentSnapshot>;
    final aiTutorConversations =
        userData['aiTutorConversations'] as List<QueryDocumentSnapshot>;
    final groupMessages =
        userData['groupMessages'] as List<QueryDocumentSnapshot>;

    switch (achievement.id) {
      // Study achievements
      case 'first_study':
        return studySessions.isNotEmpty ? 1 : 0;

      case 'study_sessions_10':
        return studySessions.length;

      case 'study_sessions_50':
        return studySessions.length;

      case 'study_sessions_100':
        return studySessions.length;

      case 'study_hours_1':
        return _calculateTotalStudyHours(studySessions);

      case 'study_hours_10':
        return _calculateTotalStudyHours(studySessions);

      case 'study_hours_50':
        return _calculateTotalStudyHours(studySessions);

      case 'study_hours_100':
        return _calculateTotalStudyHours(studySessions);

      case 'study_hours_500':
        return _calculateTotalStudyHours(studySessions);

      // Streak achievements
      case 'study_streak_3':
        return _calculateStudyStreak(studySessions);

      case 'study_streak_7':
        return _calculateStudyStreak(studySessions);

      case 'study_streak_14':
        return _calculateStudyStreak(studySessions);

      case 'study_streak_30':
        return _calculateStudyStreak(studySessions);

      case 'study_streak_100':
        return _calculateStudyStreak(studySessions);

      // Battle achievements
      case 'first_battle':
        return battleResults.isNotEmpty ? 1 : 0;

      case 'battles_5':
        return battleResults.length;

      case 'battles_25':
        return battleResults.length;

      case 'battles_50':
        return battleResults.length;

      case 'battles_100':
        return battleResults.length;

      case 'battle_wins_1':
        return _calculateBattleWins(battleResults);

      case 'battle_wins_10':
        return _calculateBattleWins(battleResults);

      case 'battle_wins_25':
        return _calculateBattleWins(battleResults);

      case 'battle_wins_50':
        return _calculateBattleWins(battleResults);

      case 'battle_wins_100':
        return _calculateBattleWins(battleResults);

      case 'perfect_score':
        return _calculatePerfectScores(battleResults);

      case 'high_score_90':
        return _calculateHighScores(battleResults, 90);

      case 'high_score_95':
        return _calculateHighScores(battleResults, 95);

      // Flashcard achievements
      case 'flashcards_created_10':
        return flashcards.length;

      case 'flashcards_created_50':
        return flashcards.length;

      case 'flashcards_created_100':
        return flashcards.length;

      case 'flashcards_reviewed_100':
        return _calculateFlashcardsReviewed(flashcards);

      case 'flashcards_reviewed_500':
        return _calculateFlashcardsReviewed(flashcards);

      case 'flashcards_reviewed_1000':
        return _calculateFlashcardsReviewed(flashcards);

      // AI Tutor achievements
      case 'ai_tutor_chats_10':
        return aiTutorConversations.length;

      case 'ai_tutor_chats_50':
        return aiTutorConversations.length;

      case 'ai_tutor_chats_100':
        return aiTutorConversations.length;

      // Social achievements
      case 'group_messages_10':
        return groupMessages.length;

      case 'group_messages_50':
        return groupMessages.length;

      case 'group_messages_100':
        return groupMessages.length;

      // Performance achievements
      case 'accuracy_80':
        return _calculateAverageAccuracy(battleResults);

      case 'accuracy_90':
        return _calculateAverageAccuracy(battleResults);

      case 'accuracy_95':
        return _calculateAverageAccuracy(battleResults);

      // Time-based achievements
      case 'early_bird':
        return _calculateEarlyBirdSessions(studySessions);

      case 'night_owl':
        return _calculateNightOwlSessions(studySessions);

      case 'weekend_warrior':
        return _calculateWeekendSessions(studySessions);

      // Subject mastery achievements
      case 'subject_master_math':
        return _calculateSubjectMastery(studySessions, 'Mathematics');

      case 'subject_master_science':
        return _calculateSubjectMastery(studySessions, 'Science');

      case 'subject_master_language':
        return _calculateSubjectMastery(studySessions, 'Language');

      // Special achievements
      case 'dedication':
        return _calculateDedicationScore(userData);

      case 'versatility':
        return _calculateVersatilityScore(userData);

      case 'consistency':
        return _calculateConsistencyScore(userData);

      default:
        return 0;
    }
  }

  // Helper methods for calculations
  int _calculateTotalStudyHours(List<QueryDocumentSnapshot> studySessions) {
    final totalMinutes = studySessions.fold<int>(0, (acc, doc) {
      return acc +
          ((doc.data() as Map<String, dynamic>)['duration'] as int? ?? 0);
    });
    return (totalMinutes / 60).round();
  }

  int _calculateStudyStreak(List<QueryDocumentSnapshot> studySessions) {
    if (studySessions.isEmpty) return 0;

    final dates = studySessions
        .map((doc) {
          final timestamp =
              (doc.data() as Map<String, dynamic>)['createdAt'] as Timestamp;
          return DateTime(timestamp.toDate().year, timestamp.toDate().month,
              timestamp.toDate().day);
        })
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    if (dates.isEmpty) return 0;

    int streak = 0;
    DateTime currentDate = DateTime.now();
    currentDate =
        DateTime(currentDate.year, currentDate.month, currentDate.day);

    for (final date in dates) {
      if (date == currentDate) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else if (date == currentDate.subtract(const Duration(days: 1))) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return streak;
  }

  int _calculateBattleWins(List<QueryDocumentSnapshot> battleResults) {
    return battleResults.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final score = (data['score'] as num?)?.toInt() ?? 0;
      return score >= 70; // Consider 70%+ as winning
    }).length;
  }

  int _calculatePerfectScores(List<QueryDocumentSnapshot> battleResults) {
    return battleResults.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final score = (data['score'] as num?)?.toInt() ?? 0;
      return score == 100;
    }).length;
  }

  int _calculateHighScores(
      List<QueryDocumentSnapshot> battleResults, int threshold) {
    return battleResults.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final score = (data['score'] as num?)?.toInt() ?? 0;
      return score >= threshold;
    }).length;
  }

  int _calculateFlashcardsReviewed(List<QueryDocumentSnapshot> flashcards) {
    return flashcards.fold<int>(0, (acc, doc) {
      final data = doc.data() as Map<String, dynamic>;
      return acc + ((data['reviewCount'] as int?) ?? 0);
    });
  }

  int _calculateAverageAccuracy(List<QueryDocumentSnapshot> battleResults) {
    if (battleResults.isEmpty) return 0;

    final totalAccuracy = battleResults.fold<double>(0, (acc, doc) {
      final data = doc.data() as Map<String, dynamic>;
      return acc + ((data['score'] as num?)?.toDouble() ?? 0);
    });

    return (totalAccuracy / battleResults.length).round();
  }

  int _calculateEarlyBirdSessions(List<QueryDocumentSnapshot> studySessions) {
    return studySessions.where((doc) {
      final timestamp =
          (doc.data() as Map<String, dynamic>)['createdAt'] as Timestamp;
      final hour = timestamp.toDate().hour;
      return hour >= 5 && hour < 7; // 5 AM to 7 AM
    }).length;
  }

  int _calculateNightOwlSessions(List<QueryDocumentSnapshot> studySessions) {
    return studySessions.where((doc) {
      final timestamp =
          (doc.data() as Map<String, dynamic>)['createdAt'] as Timestamp;
      final hour = timestamp.toDate().hour;
      return hour >= 22 || hour < 2; // 10 PM to 2 AM
    }).length;
  }

  int _calculateWeekendSessions(List<QueryDocumentSnapshot> studySessions) {
    return studySessions.where((doc) {
      final timestamp =
          (doc.data() as Map<String, dynamic>)['createdAt'] as Timestamp;
      final weekday = timestamp.toDate().weekday;
      return weekday == DateTime.saturday || weekday == DateTime.sunday;
    }).length;
  }

  int _calculateSubjectMastery(
      List<QueryDocumentSnapshot> studySessions, String subject) {
    final subjectSessions = studySessions.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return (data['subject'] as String?) == subject;
    });

    final totalMinutes = subjectSessions.fold<int>(0, (acc, doc) {
      return acc +
          ((doc.data() as Map<String, dynamic>)['duration'] as int? ?? 0);
    });

    return (totalMinutes / 60).round(); // Return hours
  }

  int _calculateDedicationScore(Map<String, dynamic> userData) {
    final studySessions =
        userData['studySessions'] as List<QueryDocumentSnapshot>;
    final battleResults =
        userData['battleResults'] as List<QueryDocumentSnapshot>;
    final flashcards = userData['flashcards'] as List<QueryDocumentSnapshot>;

    // Calculate dedication score based on various activities
    final studyScore = studySessions.length * 2;
    final battleScore = battleResults.length * 3;
    final flashcardScore = flashcards.length;

    return studyScore + battleScore + flashcardScore;
  }

  int _calculateVersatilityScore(Map<String, dynamic> userData) {
    final studySessions =
        userData['studySessions'] as List<QueryDocumentSnapshot>;
    final subjects = studySessions
        .map((doc) {
          return (doc.data() as Map<String, dynamic>)['subject'] as String?;
        })
        .where((subject) => subject != null)
        .toSet();

    return subjects.length;
  }

  int _calculateConsistencyScore(Map<String, dynamic> userData) {
    final studySessions =
        userData['studySessions'] as List<QueryDocumentSnapshot>;
    if (studySessions.isEmpty) return 0;

    final dates = studySessions.map((doc) {
      final timestamp =
          (doc.data() as Map<String, dynamic>)['createdAt'] as Timestamp;
      return DateTime(timestamp.toDate().year, timestamp.toDate().month,
          timestamp.toDate().day);
    }).toSet();

    return dates.length;
  }

  // Get default achievements if database is empty
  List<Achievement> _getDefaultAchievements() {
    return [
      // Study achievements
      Achievement(
        id: 'first_study',
        title: 'First Study Session',
        description: 'Complete your first study session',
        category: 'study',
        difficulty: 1,
        targetValue: 1,
        icon: 'play_lesson',
        xpReward: 10,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Achievement(
        id: 'study_sessions_10',
        title: 'Study Enthusiast',
        description: 'Complete 10 study sessions',
        category: 'study',
        difficulty: 2,
        targetValue: 10,
        icon: 'school',
        xpReward: 50,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Achievement(
        id: 'study_hours_10',
        title: 'Dedicated Learner',
        description: 'Study for a total of 10 hours',
        category: 'study',
        difficulty: 3,
        targetValue: 10,
        icon: 'schedule',
        xpReward: 100,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),

      // Battle achievements
      Achievement(
        id: 'first_battle',
        title: 'First Battle',
        description: 'Participate in your first battle',
        category: 'battle',
        difficulty: 1,
        targetValue: 1,
        icon: 'sports_esports',
        xpReward: 20,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Achievement(
        id: 'battle_wins_10',
        title: 'Battle Warrior',
        description: 'Win 10 battles',
        category: 'battle',
        difficulty: 3,
        targetValue: 10,
        icon: 'emoji_events',
        xpReward: 150,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),

      // Streak achievements
      Achievement(
        id: 'study_streak_7',
        title: '7-Day Streak',
        description: 'Study for 7 consecutive days',
        category: 'streak',
        difficulty: 2,
        targetValue: 7,
        icon: 'local_fire_department',
        xpReward: 75,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),

      // Performance achievements
      Achievement(
        id: 'perfect_score',
        title: 'Perfect Score',
        description: 'Get a perfect score in a quiz',
        category: 'performance',
        difficulty: 4,
        targetValue: 1,
        icon: 'star',
        xpReward: 200,
        isEarned: false,
        progress: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ];
  }
}

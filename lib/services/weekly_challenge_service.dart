import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/gamification.dart';
import '../utils/notification_integration.dart';

/// Weekly Challenge Service
///
/// Manages weekly challenges for gamification:
/// - Assigns new challenges each week
/// - Tracks challenge progress
/// - Awards rewards on completion
/// - Sends notifications for new challenges and completions
class WeeklyChallengeService {
  factory WeeklyChallengeService() => _instance;
  WeeklyChallengeService._internal();
  static final WeeklyChallengeService _instance =
      WeeklyChallengeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get active challenges for current user
  Future<List<WeeklyChallenge>> getActiveChallenges() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('weekly_challenges')
          .where('endDate', isGreaterThan: Timestamp.fromDate(now))
          .where('completed', isEqualTo: false)
          .get();

      return snapshot.docs
          .map((doc) => WeeklyChallenge.fromMap({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get all challenges for current week
  Future<List<WeeklyChallenge>> getCurrentWeekChallenges() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    try {
      final now = DateTime.now();
      final weekStart = _getWeekStart(now);
      final weekEnd = weekStart.add(const Duration(days: 7));

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('weekly_challenges')
          .where('startDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
          .where('startDate', isLessThan: Timestamp.fromDate(weekEnd))
          .get();

      return snapshot.docs
          .map((doc) => WeeklyChallenge.fromMap({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Assign new weekly challenges to user
  /// Called automatically at week start or manually by admin
  Future<void> assignWeeklyChallenges(String userId) async {
    try {
      final now = DateTime.now();
      final weekStart = _getWeekStart(now);
      final weekEnd = weekStart.add(const Duration(days: 7));

      // Check if user already has challenges for this week
      final existingSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('weekly_challenges')
          .where('startDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
          .limit(1)
          .get();

      if (existingSnapshot.docs.isNotEmpty) {
        return; // Already has challenges
      }

      // Get user's level and preferences for personalized challenges
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};
      final userLevel = userData['level'] as int? ?? 1;

      // Generate personalized challenges
      final challenges = _generatePersonalizedChallenges(
        userId: userId,
        userLevel: userLevel,
        weekStart: weekStart,
        weekEnd: weekEnd,
      );

      // Save challenges to Firestore
      final batch = _firestore.batch();
      for (final challenge in challenges) {
        final docRef = _firestore
            .collection('users')
            .doc(userId)
            .collection('weekly_challenges')
            .doc();
        batch.set(docRef, {
          'id': docRef.id,
          'type': challenge['type'],
          'title': challenge['title'],
          'description': challenge['description'],
          'target': challenge['target'],
          'progress': 0,
          'completed': false,
          'xpReward': challenge['xpReward'],
          'coinReward': challenge['coinReward'],
          'startDate': Timestamp.fromDate(weekStart),
          'endDate': Timestamp.fromDate(weekEnd),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      // Send notification about new challenges
      final firstChallenge = challenges.first;
      final daysRemaining = weekEnd.difference(now).inDays;
      final totalXpReward =
          challenges.fold(0, (total, c) => total + (c['xpReward'] as int));

      await NotificationIntegration.weeklyChallenge(
        userId: userId,
        challengeName: firstChallenge['title'] as String,
        challengeId: 'weekly_${weekStart.millisecondsSinceEpoch}',
        reward: '$totalXpReward XP + coins',
        daysRemaining: daysRemaining,
      );
    } catch (e) {
      // Silently fail - challenges will be assigned on next check
    }
  }

  /// Update challenge progress
  Future<void> updateProgress({
    required String challengeType,
    required int progressDelta,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final now = DateTime.now();

      // Find active challenges of this type
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('weekly_challenges')
          .where('type', isEqualTo: challengeType)
          .where('completed', isEqualTo: false)
          .where('endDate', isGreaterThan: Timestamp.fromDate(now))
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final currentProgress = data['progress'] as int? ?? 0;
        final target = data['target'] as int? ?? 1;
        final newProgress = currentProgress + progressDelta;

        // Check if completed
        if (newProgress >= target) {
          await _completeChallenge(user.uid, doc.id, data);
        } else {
          await doc.reference.update({'progress': newProgress});
        }
      }
    } catch (e) {
      // Silently fail
    }
  }

  /// Complete a challenge and award rewards
  Future<void> _completeChallenge(
    String userId,
    String challengeId,
    Map<String, dynamic> challengeData,
  ) async {
    final xpReward = challengeData['xpReward'] as int? ?? 0;
    final coinReward = challengeData['coinReward'] as int? ?? 0;
    final title = challengeData['title'] as String? ?? 'Challenge';

    // Mark as completed
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('weekly_challenges')
        .doc(challengeId)
        .update({
      'completed': true,
      'progress': challengeData['target'],
      'completedAt': FieldValue.serverTimestamp(),
    });

    // Award XP and coins
    await _firestore.collection('users').doc(userId).update({
      'totalXP': FieldValue.increment(xpReward),
      'coins': FieldValue.increment(coinReward),
    });

    // Send completion notification
    await NotificationIntegration.weeklyChallengeComplete(
      userId: userId,
      challengeName: title,
      challengeId: challengeId,
      xpEarned: xpReward,
      lpEarned: coinReward, // Using coins as LP
    );
  }

  /// Generate personalized challenges based on user level
  List<Map<String, dynamic>> _generatePersonalizedChallenges({
    required String userId,
    required int userLevel,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) {
    // Difficulty scaling based on level
    final baseMultiplier = 1.0 + (userLevel - 1) * 0.1;

    return [
      // Study Session Challenge
      {
        'type': 'study_sessions',
        'title': 'Dedicated Learner',
        'description':
            'Complete ${(5 * baseMultiplier).round()} study sessions',
        'target': (5 * baseMultiplier).round(),
        'xpReward': (100 * baseMultiplier).round(),
        'coinReward': (50 * baseMultiplier).round(),
      },
      // Flashcard Challenge
      {
        'type': 'flashcard_reviews',
        'title': 'Memory Master',
        'description': 'Review ${(50 * baseMultiplier).round()} flashcards',
        'target': (50 * baseMultiplier).round(),
        'xpReward': (150 * baseMultiplier).round(),
        'coinReward': (75 * baseMultiplier).round(),
      },
      // Battle Challenge
      {
        'type': 'battles_won',
        'title': 'Battle Champion',
        'description': 'Win ${(3 * baseMultiplier).round()} battles',
        'target': (3 * baseMultiplier).round(),
        'xpReward': (200 * baseMultiplier).round(),
        'coinReward': (100 * baseMultiplier).round(),
      },
      // Streak Challenge
      {
        'type': 'streak_days',
        'title': 'Consistency King',
        'description': 'Maintain a ${(5 * baseMultiplier).round()}-day streak',
        'target': (5 * baseMultiplier).round(),
        'xpReward': (250 * baseMultiplier).round(),
        'coinReward': (125 * baseMultiplier).round(),
      },
    ];
  }

  /// Get Monday of the current week
  DateTime _getWeekStart(DateTime date) {
    final weekday = date.weekday;
    final monday = date.subtract(Duration(days: weekday - 1));
    return DateTime(monday.year, monday.month, monday.day);
  }

  /// Check and assign challenges for all users (called by Cloud Function)
  static Future<void> assignChallengesForAllUsers() async {
    final firestore = FirebaseFirestore.instance;
    final usersSnapshot = await firestore.collection('users').get();

    final service = WeeklyChallengeService();
    for (final userDoc in usersSnapshot.docs) {
      await service.assignWeeklyChallenges(userDoc.id);
    }
  }
}

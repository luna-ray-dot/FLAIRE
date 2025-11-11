import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'dart:math' as math;

/// AI-powered battle recommendation service
/// Uses machine learning-inspired algorithms to recommend battles based on:
/// - User's study history and subjects
/// - Skill level compatibility
/// - Recent performance trends
/// - Friend activity patterns
/// - Time-of-day preferences
class BattleRecommendationService {
  factory BattleRecommendationService() => _instance;
  BattleRecommendationService._internal();
  static final BattleRecommendationService _instance =
      BattleRecommendationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get personalized battle recommendations for user
  Future<List<BattleRecommendation>> getRecommendations({
    required String userId,
    int limit = 10,
  }) async {
    try {
      Logger.info('Generating AI recommendations for user: $userId');

      // 1. Get user profile and learning patterns
      final userProfile = await _buildUserProfile(userId);

      // 2. Get all available battles
      final availableBattles = await _getAvailableBattles();

      // 3. Score each battle using AI algorithm
      final scoredBattles = <BattleRecommendation>[];
      for (final battle in availableBattles) {
        final score = await _calculateRecommendationScore(
          userId: userId,
          battle: battle,
          userProfile: userProfile,
        );

        if (score > 0.3) {
          // Only recommend battles with score > 30%
          scoredBattles.add(BattleRecommendation(
            battle: battle,
            score: score,
            reasons: _generateReasons(score, battle, userProfile),
          ));
        }
      }

      // 4. Sort by score (highest first) and limit
      scoredBattles.sort((a, b) => b.score.compareTo(a.score));
      return scoredBattles.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting recommendations: $e');
      return [];
    }
  }

  /// Get "Popular Now" battles based on real-time activity
  Future<List<Map<String, dynamic>>> getPopularBattles({
    int limit = 5,
  }) async {
    try {
      Logger.info('Fetching popular battles');

      // Get battles with most recent activity
      final recentBattles = await _firestore
          .collection('battles')
          .where('status', whereIn: ['waiting', 'active'])
          .orderBy('lastActivityAt', descending: true)
          .limit(50)
          .get();

      // Calculate popularity score for each battle
      final popularBattles = <Map<String, dynamic>>[];
      for (final doc in recentBattles.docs) {
        final data = doc.data();
        final popularityScore = await _calculatePopularityScore(doc.id, data);

        if (popularityScore > 0.5) {
          popularBattles.add({
            'battleId': doc.id,
            'battle': data,
            'popularityScore': popularityScore,
            'participantCount': (data['participants'] as List?)?.length ?? 0,
            'viewCount': data['viewCount'] ?? 0,
            'joinRate': data['joinRate'] ?? 0.0,
          });
        }
      }

      // Sort by popularity score
      popularBattles.sort((a, b) =>
          (b['popularityScore'] as double).compareTo(a['popularityScore']));

      return popularBattles.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting popular battles: $e');
      return [];
    }
  }

  /// Get friend activity feed
  Future<List<Map<String, dynamic>>> getFriendActivity({
    required String userId,
    int limit = 10,
  }) async {
    try {
      Logger.info('Fetching friend activity for user: $userId');

      // Get user's friends
      final friendsDoc =
          await _firestore.collection('user_relationships').doc(userId).get();

      if (!friendsDoc.exists) return [];

      final friends =
          (friendsDoc.data()?['friends'] as List?)?.cast<String>() ?? [];
      if (friends.isEmpty) return [];

      // Get recent battles from friends
      final friendBattles = await _firestore
          .collection('battles')
          .where('participants', arrayContainsAny: friends.take(10).toList())
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final activities = <Map<String, dynamic>>[];
      for (final doc in friendBattles.docs) {
        final data = doc.data();
        final participants =
            (data['participants'] as List?)?.cast<String>() ?? [];

        // Find which friend(s) are in this battle
        final friendsInBattle = participants.where(friends.contains).toList();

        for (final friendId in friendsInBattle) {
          // Get friend name
          final friendDoc =
              await _firestore.collection('users').doc(friendId).get();
          final friendName = friendDoc.data()?['displayName'] ?? 'Friend';

          activities.add({
            'battleId': doc.id,
            'friendId': friendId,
            'friendName': friendName,
            'battle': data,
            'timestamp': data['createdAt'],
            'status': data['status'],
          });
        }
      }

      return activities;
    } catch (e) {
      Logger.error('Error getting friend activity: $e');
      return [];
    }
  }

  /// Build comprehensive user profile for AI recommendations
  Future<Map<String, dynamic>> _buildUserProfile(String userId) async {
    try {
      // Get user document
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};

      // Get battle history
      final battleHistory = await _firestore
          .collection('battles')
          .where('participants', arrayContains: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      // Analyze subjects
      final subjectFrequency = <String, int>{};
      final subjectPerformance = <String, double>{};
      final difficultyPreference = <String, int>{};
      int totalBattles = 0;
      int wins = 0;
      double totalAccuracy = 0.0;
      final preferredTimes = <int>[];

      for (final doc in battleHistory.docs) {
        final data = doc.data();
        totalBattles++;

        // Subject tracking
        final subject = data['subject'] as String? ?? 'Unknown';
        subjectFrequency[subject] = (subjectFrequency[subject] ?? 0) + 1;

        // Performance tracking
        final results = data['results'] as Map<String, dynamic>?;
        if (results != null && results[userId] != null) {
          final userResult = results[userId] as Map<String, dynamic>;
          final accuracy = userResult['accuracy'] as double? ?? 0.0;
          totalAccuracy += accuracy;

          if (userResult['rank'] == 1) wins++;

          // Subject-specific performance
          subjectPerformance[subject] =
              ((subjectPerformance[subject] ?? 0.0) + accuracy) / 2;
        }

        // Difficulty preference
        final difficulty = data['difficulty'] as String? ?? 'medium';
        difficultyPreference[difficulty] =
            (difficultyPreference[difficulty] ?? 0) + 1;

        // Time preference
        final timestamp = (data['createdAt'] as Timestamp?)?.toDate();
        if (timestamp != null) {
          preferredTimes.add(timestamp.hour);
        }
      }

      // Calculate derived metrics
      final winRate = totalBattles > 0 ? wins / totalBattles : 0.0;
      final avgAccuracy = totalBattles > 0 ? totalAccuracy / totalBattles : 0.0;
      final skillLevel = _calculateSkillLevel(winRate, avgAccuracy);

      // Find most preferred time (mode)
      final timeCounts = <int, int>{};
      for (final hour in preferredTimes) {
        timeCounts[hour] = (timeCounts[hour] ?? 0) + 1;
      }
      final preferredHour = timeCounts.entries
          .fold<MapEntry<int, int>?>(
              null,
              (prev, curr) =>
                  prev == null || curr.value > prev.value ? curr : prev)
          ?.key;

      return {
        'userId': userId,
        'totalBattles': totalBattles,
        'wins': wins,
        'winRate': winRate,
        'avgAccuracy': avgAccuracy,
        'skillLevel': skillLevel,
        'subjectFrequency': subjectFrequency,
        'subjectPerformance': subjectPerformance,
        'difficultyPreference': difficultyPreference,
        'preferredHour': preferredHour,
        'currentStreak': userData['currentStreak'] ?? 0,
        'lastActive': userData['lastActive'],
      };
    } catch (e) {
      Logger.error('Error building user profile: $e');
      return {};
    }
  }

  /// Calculate skill level (0-100) from metrics
  double _calculateSkillLevel(double winRate, double accuracy) {
    return ((winRate * 0.6) + (accuracy * 0.4)) * 100;
  }

  /// Get available battles
  Future<List<Map<String, dynamic>>> _getAvailableBattles() async {
    try {
      final battles = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'waiting')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .get();

      return battles.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      Logger.error('Error getting available battles: $e');
      return [];
    }
  }

  /// AI scoring algorithm for battle recommendation
  /// Uses weighted factors to calculate match quality (0.0 - 1.0)
  Future<double> _calculateRecommendationScore({
    required String userId,
    required Map<String, dynamic> battle,
    required Map<String, dynamic> userProfile,
  }) async {
    try {
      double totalScore = 0.0;
      double totalWeight = 0.0;

      // Factor 1: Subject Interest (Weight: 0.30)
      final subjectScore = _calculateSubjectScore(battle, userProfile);
      totalScore += subjectScore * 0.30;
      totalWeight += 0.30;

      // Factor 2: Skill Level Match (Weight: 0.25)
      final skillScore = await _calculateSkillCompatibility(
        userId,
        battle,
        userProfile,
      );
      totalScore += skillScore * 0.25;
      totalWeight += 0.25;

      // Factor 3: Difficulty Preference (Weight: 0.15)
      final difficultyScore = _calculateDifficultyScore(battle, userProfile);
      totalScore += difficultyScore * 0.15;
      totalWeight += 0.15;

      // Factor 4: Recent Activity (Weight: 0.10)
      final recencyScore = _calculateRecencyScore(battle);
      totalScore += recencyScore * 0.10;
      totalWeight += 0.10;

      // Factor 5: Success Prediction (Weight: 0.10)
      final successScore = _calculateSuccessPrediction(battle, userProfile);
      totalScore += successScore * 0.10;
      totalWeight += 0.10;

      // Factor 6: Time Preference (Weight: 0.05)
      final timeScore = _calculateTimeScore(userProfile);
      totalScore += timeScore * 0.05;
      totalWeight += 0.05;

      // Factor 7: Friend Participation (Weight: 0.05)
      final friendScore = await _calculateFriendScore(userId, battle);
      totalScore += friendScore * 0.05;
      totalWeight += 0.05;

      // Normalize score to 0.0 - 1.0 range
      return totalWeight > 0 ? totalScore / totalWeight : 0.0;
    } catch (e) {
      Logger.error('Error calculating recommendation score: $e');
      return 0.0;
    }
  }

  /// Calculate subject interest score (0.0 - 1.0)
  double _calculateSubjectScore(
    Map<String, dynamic> battle,
    Map<String, dynamic> userProfile,
  ) {
    final battleSubject = battle['subject'] as String? ?? '';
    final subjectFreq =
        userProfile['subjectFrequency'] as Map<String, int>? ?? {};
    final subjectPerf =
        userProfile['subjectPerformance'] as Map<String, double>? ?? {};

    if (subjectFreq.isEmpty) return 0.5; // Neutral for new users

    // Find max frequency for normalization
    final maxFreq = subjectFreq.values.fold<int>(0, math.max);
    if (maxFreq == 0) return 0.5;

    // Calculate interest score
    final frequency = subjectFreq[battleSubject] ?? 0;
    final frequencyScore = frequency / maxFreq;

    // Calculate performance score
    final performance = subjectPerf[battleSubject] ?? 0.5;

    // Combine: 70% frequency, 30% performance
    return (frequencyScore * 0.7) + (performance * 0.3);
  }

  /// Calculate skill level compatibility (0.0 - 1.0)
  Future<double> _calculateSkillCompatibility(
    String userId,
    Map<String, dynamic> battle,
    Map<String, dynamic> userProfile,
  ) async {
    try {
      final userSkill = userProfile['skillLevel'] as double? ?? 50.0;
      final creatorId = battle['creatorId'] as String?;

      if (creatorId == null || creatorId == userId) return 0.5;

      // Get creator's skill level
      final creatorProfile = await _buildUserProfile(creatorId);
      final creatorSkill = creatorProfile['skillLevel'] as double? ?? 50.0;

      // Calculate skill difference
      final skillDiff = (userSkill - creatorSkill).abs();

      // Perfect match (0 diff) = 1.0
      // 50 point diff = 0.0
      return (1.0 - (skillDiff / 50.0)).clamp(0.0, 1.0);
    } catch (e) {
      Logger.error('Error calculating skill compatibility: $e');
      return 0.5;
    }
  }

  /// Calculate difficulty preference score (0.0 - 1.0)
  double _calculateDifficultyScore(
    Map<String, dynamic> battle,
    Map<String, dynamic> userProfile,
  ) {
    final battleDifficulty = battle['difficulty'] as String? ?? 'medium';
    final difficultyPref =
        userProfile['difficultyPreference'] as Map<String, int>? ?? {};

    if (difficultyPref.isEmpty) return 0.5;

    final maxCount = difficultyPref.values.fold<int>(0, math.max);
    if (maxCount == 0) return 0.5;

    final count = difficultyPref[battleDifficulty] ?? 0;
    return count / maxCount;
  }

  /// Calculate recency score (0.0 - 1.0)
  double _calculateRecencyScore(Map<String, dynamic> battle) {
    final createdAt = (battle['createdAt'] as Timestamp?)?.toDate();
    if (createdAt == null) return 0.5;

    final age = DateTime.now().difference(createdAt);
    final ageInHours = age.inHours;

    // Fresh battles (< 1 hour) = 1.0
    // Old battles (> 24 hours) = 0.0
    if (ageInHours <= 1) return 1.0;
    if (ageInHours >= 24) return 0.0;

    return 1.0 - (ageInHours / 24.0);
  }

  /// Calculate success prediction score (0.0 - 1.0)
  double _calculateSuccessPrediction(
    Map<String, dynamic> battle,
    Map<String, dynamic> userProfile,
  ) {
    final battleSubject = battle['subject'] as String? ?? '';
    final subjectPerf =
        userProfile['subjectPerformance'] as Map<String, double>? ?? {};

    // Predict success based on past performance in this subject
    return subjectPerf[battleSubject] ?? 0.5;
  }

  /// Calculate time preference score (0.0 - 1.0)
  double _calculateTimeScore(Map<String, dynamic> userProfile) {
    final preferredHour = userProfile['preferredHour'] as int?;
    if (preferredHour == null) return 0.5;

    final currentHour = DateTime.now().hour;
    final hourDiff = (currentHour - preferredHour).abs();

    // Same hour = 1.0
    // 12 hours apart = 0.0
    return (1.0 - (hourDiff / 12.0)).clamp(0.0, 1.0);
  }

  /// Calculate friend participation score (0.0 - 1.0)
  Future<double> _calculateFriendScore(
    String userId,
    Map<String, dynamic> battle,
  ) async {
    try {
      final participants =
          (battle['participants'] as List?)?.cast<String>() ?? [];
      if (participants.isEmpty) return 0.5;

      // Get user's friends
      final friendsDoc =
          await _firestore.collection('user_relationships').doc(userId).get();

      if (!friendsDoc.exists) return 0.5;

      final friends =
          (friendsDoc.data()?['friends'] as List?)?.cast<String>() ?? [];
      if (friends.isEmpty) return 0.5;

      // Check if any friends are participating
      final friendsInBattle = participants.where(friends.contains).length;

      return friendsInBattle > 0 ? 1.0 : 0.0;
    } catch (e) {
      Logger.error('Error calculating friend score: $e');
      return 0.5;
    }
  }

  /// Calculate popularity score for battles
  Future<double> _calculatePopularityScore(
    String battleId,
    Map<String, dynamic> battleData,
  ) async {
    try {
      double score = 0.0;

      // Factor 1: Participant count (0-0.3)
      final participants = (battleData['participants'] as List?)?.length ?? 0;
      score += (participants / 10).clamp(0.0, 0.3);

      // Factor 2: View count (0-0.2)
      final views = battleData['viewCount'] as int? ?? 0;
      score += (views / 50).clamp(0.0, 0.2);

      // Factor 3: Join rate (0-0.2)
      final joinRate = battleData['joinRate'] as double? ?? 0.0;
      score += joinRate * 0.2;

      // Factor 4: Recent activity (0-0.3)
      final lastActivity =
          (battleData['lastActivityAt'] as Timestamp?)?.toDate();
      if (lastActivity != null) {
        final age = DateTime.now().difference(lastActivity);
        if (age.inMinutes <= 15) {
          score += 0.3;
        } else if (age.inHours <= 1) {
          score += 0.2;
        } else if (age.inHours <= 6) {
          score += 0.1;
        }
      }

      return score.clamp(0.0, 1.0);
    } catch (e) {
      Logger.error('Error calculating popularity score: $e');
      return 0.0;
    }
  }

  /// Generate human-readable reasons for recommendation
  List<String> _generateReasons(
    double score,
    Map<String, dynamic> battle,
    Map<String, dynamic> userProfile,
  ) {
    final reasons = <String>[];
    final subject = battle['subject'] as String? ?? 'this subject';
    final difficulty = battle['difficulty'] as String? ?? 'medium';

    // Subject match
    final subjectFreq =
        userProfile['subjectFrequency'] as Map<String, int>? ?? {};
    if (subjectFreq[subject] != null && subjectFreq[subject]! > 3) {
      reasons.add('You frequently study $subject');
    }

    // Performance match
    final subjectPerf =
        userProfile['subjectPerformance'] as Map<String, double>? ?? {};
    if (subjectPerf[subject] != null && subjectPerf[subject]! > 0.7) {
      reasons.add('Strong performance in $subject');
    }

    // Difficulty match
    final difficultyPref =
        userProfile['difficultyPreference'] as Map<String, int>? ?? {};
    if (difficultyPref[difficulty] != null && difficultyPref[difficulty]! > 2) {
      reasons.add('Matches your preferred difficulty');
    }

    // High score
    if (score > 0.8) {
      reasons.add('Perfect match for your skill level');
    } else if (score > 0.6) {
      reasons.add('Great match for you');
    }

    // Default reason
    if (reasons.isEmpty) {
      reasons.add('Recommended based on your profile');
    }

    return reasons;
  }
}

/// Battle recommendation model
class BattleRecommendation {
  final Map<String, dynamic> battle;
  final double score;
  final List<String> reasons;

  BattleRecommendation({
    required this.battle,
    required this.score,
    required this.reasons,
  });

  String get battleId => battle['id'] as String? ?? '';
  String get subject => battle['subject'] as String? ?? 'Unknown';
  String get difficulty => battle['difficulty'] as String? ?? 'medium';
  int get participantCount => (battle['participants'] as List?)?.length ?? 0;

  @override
  String toString() =>
      'BattleRecommendation(id: $battleId, score: ${(score * 100).toStringAsFixed(1)}%)';
}

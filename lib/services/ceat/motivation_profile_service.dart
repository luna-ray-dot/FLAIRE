import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ceat/motivation_profile.dart';
import '../../models/ceat/emotional_state.dart';

/// Service for analyzing and building learner motivation profiles
class MotivationProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Build or update motivation profile from behavioral data
  Future<MotivationProfile> analyzeMotivationProfile(String userId) async {
    try {
      // Check if profile exists and is recent
      final existingProfile = await _getExistingProfile(userId);
      if (existingProfile != null && !existingProfile.needsUpdate) {
        return existingProfile;
      }

      // Gather behavioral data
      final behaviorData = await _gatherBehavioralData(userId);

      // Analyze preferences
      final preferences = _analyzePreferences(behaviorData);

      // Determine primary motivation type
      final motivationType = _determineMotivationType(preferences);

      // Map to encouragement style
      final encouragementStyle = _mapEncouragementStyle(motivationType);

      // Identify reward preferences
      final rewardPreferences = _identifyRewardPreferences(behaviorData);

      // Calculate behavioral metrics
      final avgSessionDuration = behaviorData.sessionsData.isEmpty
          ? 0.0
          : behaviorData.sessionsData
                  .map((s) => (s['duration'] as num?)?.toDouble() ?? 0)
                  .reduce((a, b) => a + b) /
              behaviorData.sessionsData.length /
              60; // Convert to minutes

      // Build profile
      final profile = MotivationProfile(
        userId: userId,
        primaryMotivation: motivationType,
        preferences: preferences,
        encouragementStyle: encouragementStyle,
        rewardPreferences: rewardPreferences,
        lastUpdated: DateTime.now(),
        totalSessions: behaviorData.totalSessions,
        totalAchievements: behaviorData.totalAchievements,
        totalBattles: behaviorData.totalBattles,
        averageSessionDuration: avgSessionDuration,
      );

      // Save to Firestore
      await _saveProfile(profile);

      return profile;
    } catch (e) {
      print('Error analyzing motivation profile: $e');
      return MotivationProfile.defaultProfile(userId);
    }
  }

  /// Gather behavioral data from Firestore
  Future<BehavioralData> _gatherBehavioralData(String userId) async {
    try {
      // Study sessions
      final sessionsQuery = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('startTime', descending: true)
          .limit(50)
          .get();

      final sessionsData = sessionsQuery.docs.map((d) => d.data()).toList();

      // Achievements/badges
      final achievementsQuery = await _firestore
          .collection('achievements')
          .where('userId', isEqualTo: userId)
          .get();

      final achievementsData =
          achievementsQuery.docs.map((d) => d.data()).toList();

      // Battles (competitive)
      final battlesQuery = await _firestore
          .collection('battles')
          .where('participants', arrayContains: userId)
          .get();

      final battlesData = battlesQuery.docs.map((d) => d.data()).toList();

      return BehavioralData(
        sessionsData: sessionsData,
        achievementsData: achievementsData,
        battlesData: battlesData,
        totalSessions: sessionsQuery.size,
        totalAchievements: achievementsQuery.size,
        totalBattles: battlesQuery.size,
      );
    } catch (e) {
      print('Error gathering behavioral data: $e');
      return const BehavioralData(
        sessionsData: [],
        achievementsData: [],
        battlesData: [],
        totalSessions: 0,
        totalAchievements: 0,
        totalBattles: 0,
      );
    }
  }

  /// Analyze preferences from behavioral data
  Map<String, double> _analyzePreferences(BehavioralData data) {
    final preferences = <String, double>{};

    // Achievement orientation (badges, streaks)
    final achievementScore = min(data.totalAchievements * 0.1, 1.0);
    preferences['achievement'] = achievementScore;

    // Competition orientation (battles, leaderboards)
    final competitionScore = min(data.totalBattles * 0.15, 1.0);
    preferences['competition'] = competitionScore;

    // Mastery orientation (long focused sessions)
    final longSessions = data.sessionsData.where((s) {
      final duration = (s['duration'] as num?)?.toDouble() ?? 0;
      return duration > 1800; // > 30 minutes
    }).length;
    final masteryScore = min(longSessions * 0.12, 1.0);
    preferences['mastery'] = masteryScore;

    // Social orientation (group study, battles)
    final socialScore = competitionScore; // Battles are social
    preferences['social'] = socialScore;

    // Progress tracking orientation
    final completedSessions = data.sessionsData.where((s) {
      return s['completed'] == true || s['completedCheckpoints'] != null;
    }).length;
    final progressScore =
        data.totalSessions > 0 ? completedSessions / data.totalSessions : 0.0;
    preferences['progress'] = progressScore;

    return preferences;
  }

  /// Determine primary motivation type
  MotivationType _determineMotivationType(Map<String, double> preferences) {
    if (preferences.isEmpty) return MotivationType.balanced;

    // Find dominant preference
    final sorted = preferences.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final dominant = sorted.first.key;
    final dominantScore = sorted.first.value;

    // If no clear preference (all low or similar), return balanced
    if (dominantScore < 0.3) {
      return MotivationType.balanced;
    }

    // Map to motivation type
    switch (dominant) {
      case 'achievement':
        return MotivationType.achiever;
      case 'competition':
        return MotivationType.competitor;
      case 'mastery':
        return MotivationType.mastery;
      case 'social':
        return MotivationType.social;
      case 'progress':
        return MotivationType.progressDriven;
      default:
        return MotivationType.balanced;
    }
  }

  /// Map motivation type to encouragement style
  EncouragementStyle _mapEncouragementStyle(MotivationType type) {
    switch (type) {
      case MotivationType.achiever:
        return const EncouragementStyle(
          phrases: [
            'Great job! You\'ve unlocked a new level of understanding! 🏆',
            'You\'re crushing it! Keep collecting those knowledge wins!',
            'Another concept mastered! Your achievement streak is impressive!',
            'Badge earned! You\'re building an amazing knowledge collection! 🎯',
            'Level up! You\'ve reached a new milestone in your learning journey!',
          ],
          rewardMentions: true,
          comparisons: false,
          focusOnGrowth: false,
          socialElements: false,
        );

      case MotivationType.competitor:
        return const EncouragementStyle(
          phrases: [
            'You\'re in the top 10% for this topic! Keep pushing! 🚀',
            'You just outperformed 85% of learners on this concept!',
            'Challenge accepted and conquered! You\'re on fire! 🔥',
            'You\'re climbing the leaderboard! Top performance today!',
            'Personal best! You\'re setting new records!',
          ],
          rewardMentions: false,
          comparisons: true,
          focusOnGrowth: false,
          socialElements: true,
        );

      case MotivationType.mastery:
        return const EncouragementStyle(
          phrases: [
            'Your understanding is deepening beautifully. 🌱',
            'You\'re building solid foundations. This is true learning.',
            'Excellent progress! You\'re connecting concepts like a pro.',
            'The depth of your understanding is growing. Keep exploring!',
            'You\'re not just learning—you\'re mastering. Beautiful work!',
          ],
          rewardMentions: false,
          comparisons: false,
          focusOnGrowth: true,
          socialElements: false,
        );

      case MotivationType.social:
        return const EncouragementStyle(
          phrases: [
            'Your study group will be impressed with this! 👥',
            'Share this insight with your peers—they\'ll love it!',
            'You\'re becoming the go-to person for this topic!',
            'Imagine explaining this to your classmates. You\'ve got this!',
            'Your peers would benefit from your understanding here!',
          ],
          rewardMentions: false,
          comparisons: false,
          focusOnGrowth: false,
          socialElements: true,
        );

      case MotivationType.progressDriven:
        return const EncouragementStyle(
          phrases: [
            'You\'ve completed 75% of this chapter! Almost there! 📊',
            'Checkpoint reached! You\'re right on track with your goals.',
            'You\'ve mastered 12 out of 15 concepts. Great progress!',
            '80% complete! You can see the finish line from here!',
            'Next milestone in sight! You\'re making steady progress!',
          ],
          rewardMentions: false,
          comparisons: false,
          focusOnGrowth: false,
          socialElements: false,
        );

      case MotivationType.balanced:
        return const EncouragementStyle(
          phrases: [
            'You\'re doing great! Keep up the excellent work! ⭐',
            'Nice progress! You\'re really getting the hang of this.',
            'Well done! Your effort is paying off.',
            'Keep going! You\'re on the right path to success.',
            'Excellent work! You should be proud of this progress.',
          ],
          rewardMentions: true,
          comparisons: false,
          focusOnGrowth: true,
          socialElements: false,
        );
    }
  }

  /// Identify reward preferences
  List<RewardType> _identifyRewardPreferences(BehavioralData data) {
    final preferences = <RewardType>[];

    // Badges (if engaging with achievements)
    if (data.totalAchievements > 3) {
      preferences.add(RewardType.badges);
    }

    // Leaderboard (if competitive)
    if (data.totalBattles > 5) {
      preferences.add(RewardType.leaderboard);
    }

    // Progress bar (everyone likes visual progress)
    preferences.add(RewardType.progressBar);

    // Points (if achievement-oriented)
    if (data.totalAchievements > 5) {
      preferences.add(RewardType.points);
    }

    // Social recognition (if social or competitive)
    if (data.totalBattles > 3) {
      preferences.add(RewardType.socialRecognition);
    }

    return preferences.isEmpty ? [RewardType.progressBar] : preferences;
  }

  /// Generate personalized encouragement
  Future<String> generateEncouragement({
    required String userId,
    required EmotionalState emotion,
    required double recentPerformance, // 0.0-1.0
    String? context, // Optional context about what student did
  }) async {
    try {
      final profile = await getMotivationProfile(userId);

      // Start with base message based on emotion
      String message = _getEmotionalBaseMessage(emotion, recentPerformance);

      // Add motivation-specific encouragement
      final motivationalPhrase = profile.getRandomPhrase();

      // Combine intelligently
      if (emotion.emotion == EmotionType.frustrated ||
          emotion.emotion == EmotionType.confused) {
        // For negative emotions, lead with support
        message = '$message $motivationalPhrase';
      } else {
        // For positive/neutral, lead with motivation
        message = '$motivationalPhrase $message';
      }

      // Add performance-specific feedback
      if (recentPerformance > 0.9) {
        message += ' Outstanding mastery!';
      } else if (recentPerformance > 0.8) {
        message += ' You\'re excelling!';
      } else if (recentPerformance > 0.7) {
        message += ' Solid work!';
      }

      // Add motivation-specific elements
      if (profile.encouragementStyle.rewardMentions &&
          recentPerformance > 0.7) {
        message += ' Unlock the next achievement by completing 2 more lessons!';
      }

      if (profile.encouragementStyle.comparisons && recentPerformance > 0.75) {
        message += ' You\'re performing better than 80% of learners!';
      }

      if (profile.encouragementStyle.focusOnGrowth) {
        message += ' You\'ve improved significantly since you started!';
      }

      return message;
    } catch (e) {
      print('Error generating encouragement: $e');
      return 'Keep up the great work! 💪';
    }
  }

  /// Get emotional base message
  String _getEmotionalBaseMessage(EmotionalState emotion, double performance) {
    switch (emotion.emotion) {
      case EmotionType.frustrated:
        return 'It\'s okay! Every expert was once a beginner. Take a breath.';
      case EmotionType.confused:
        return 'Confusion is part of learning! Let\'s break this down together.';
      case EmotionType.tired:
        return 'You\'ve done great today. It\'s okay to take a break.';
      case EmotionType.overwhelmed:
        return 'One step at a time. You can do this!';
      case EmotionType.bored:
        return 'Ready for a bigger challenge? Let\'s level up!';
      case EmotionType.anxious:
        return 'You\'re more prepared than you think. Breathe and trust yourself.';
      case EmotionType.confident:
        return 'Your confidence is well-earned! Keep soaring!';
      case EmotionType.excited:
        return 'Love your energy! Let\'s channel it into learning!';
      case EmotionType.engaged:
        return performance > 0.7
            ? 'You\'re in the zone! This is excellent work!'
            : 'You\'re making good progress. Keep going!';
    }
  }

  /// Get or create motivation profile
  Future<MotivationProfile> getMotivationProfile(String userId) async {
    final existing = await _getExistingProfile(userId);
    if (existing != null) {
      return existing;
    }

    // Create new profile
    return await analyzeMotivationProfile(userId);
  }

  /// Get existing profile from Firestore
  Future<MotivationProfile?> _getExistingProfile(String userId) async {
    try {
      final doc =
          await _firestore.collection('motivation_profiles').doc(userId).get();

      if (!doc.exists) return null;

      return MotivationProfile.fromMap(doc.data()!);
    } catch (e) {
      print('Error getting existing profile: $e');
      return null;
    }
  }

  /// Save profile to Firestore
  Future<void> _saveProfile(MotivationProfile profile) async {
    try {
      await _firestore
          .collection('motivation_profiles')
          .doc(profile.userId)
          .set(profile.toMap());
    } catch (e) {
      print('Error saving motivation profile: $e');
    }
  }

  /// Detect if learner needs motivation boost
  Future<bool> needsMotivationBoost(String userId) async {
    try {
      // Check recent emotional states
      final recentEmotions = await _firestore
          .collection('emotion_history')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(5)
          .get();

      if (recentEmotions.docs.isEmpty) return false;

      // Count negative emotions
      final negativeCount = recentEmotions.docs.where((doc) {
        final emotion = doc.data()['emotion'] as String?;
        return emotion == 'frustrated' ||
            emotion == 'confused' ||
            emotion == 'overwhelmed' ||
            emotion == 'bored';
      }).length;

      // If 3+ out of last 5 are negative, needs boost
      return negativeCount >= 3;
    } catch (e) {
      print('Error checking motivation needs: $e');
      return false;
    }
  }

  /// Get motivation insights for dashboard
  Future<MotivationInsights> getMotivationInsights(String userId) async {
    try {
      final profile = await getMotivationProfile(userId);
      final needsBoost = await needsMotivationBoost(userId);

      // Calculate engagement score (0-100)
      final engagementScore = _calculateEngagementScore(profile);

      // Get recommended actions
      final recommendations = _getRecommendations(profile, needsBoost);

      return MotivationInsights(
        profile: profile,
        needsBoost: needsBoost,
        engagementScore: engagementScore,
        recommendations: recommendations,
      );
    } catch (e) {
      print('Error getting motivation insights: $e');
      return MotivationInsights(
        profile: MotivationProfile.defaultProfile(userId),
        needsBoost: false,
        engagementScore: 50,
        recommendations: const ['Keep up the great work!'],
      );
    }
  }

  /// Calculate engagement score
  double _calculateEngagementScore(MotivationProfile profile) {
    // Factors: session count, achievements, consistency
    double score = 0;

    // Sessions (max 40 points)
    score += min(profile.totalSessions * 2, 40);

    // Achievements (max 30 points)
    score += min(profile.totalAchievements * 3, 30);

    // Session duration quality (max 30 points)
    if (profile.averageSessionDuration >= 25 &&
        profile.averageSessionDuration <= 45) {
      score += 30; // Optimal range
    } else if (profile.averageSessionDuration >= 15) {
      score += 20;
    } else if (profile.averageSessionDuration >= 10) {
      score += 10;
    }

    return score.clamp(0, 100);
  }

  /// Get personalized recommendations
  List<String> _getRecommendations(MotivationProfile profile, bool needsBoost) {
    final recommendations = <String>[];

    if (needsBoost) {
      recommendations.add('Take a short break and come back refreshed!');
      recommendations.add('Try a different subject to regain momentum.');
    }

    // Based on motivation type
    switch (profile.primaryMotivation) {
      case MotivationType.achiever:
        recommendations.add('Complete 3 more lessons to unlock a new badge!');
        break;
      case MotivationType.competitor:
        recommendations.add('Join a battle to climb the leaderboard!');
        break;
      case MotivationType.mastery:
        recommendations.add('Dive deeper into your strongest subject.');
        break;
      case MotivationType.social:
        recommendations.add('Invite a friend to study together!');
        break;
      case MotivationType.progressDriven:
        recommendations.add('You\'re 75% through this chapter. Finish strong!');
        break;
      case MotivationType.balanced:
        recommendations.add('Mix up your study routine for variety!');
        break;
    }

    // Session duration recommendations
    if (profile.averageSessionDuration < 15) {
      recommendations
          .add('Try extending sessions to 20-25 minutes for better focus.');
    } else if (profile.averageSessionDuration > 60) {
      recommendations
          .add('Consider shorter sessions with breaks for better retention.');
    }

    return recommendations;
  }
}

/// Motivation insights for dashboard
class MotivationInsights {
  final MotivationProfile profile;
  final bool needsBoost;
  final double engagementScore; // 0-100
  final List<String> recommendations;

  const MotivationInsights({
    required this.profile,
    required this.needsBoost,
    required this.engagementScore,
    required this.recommendations,
  });

  /// Get engagement level description
  String get engagementLevel {
    if (engagementScore >= 80) return 'Excellent';
    if (engagementScore >= 60) return 'Good';
    if (engagementScore >= 40) return 'Moderate';
    return 'Needs Improvement';
  }

  @override
  String toString() {
    return 'MotivationInsights(type: ${profile.primaryMotivation.name}, engagement: $engagementLevel, needsBoost: $needsBoost)';
  }
}

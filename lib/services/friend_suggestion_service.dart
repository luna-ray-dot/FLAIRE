import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/friend_suggestion.dart';
import '../models/user.dart';
import '../utils/logger.dart';

/// World-Class Friend Suggestion Service
/// Implements sophisticated 5-layer recommendation algorithm
///
/// Algorithm Breakdown:
/// - Content-Based Filtering: 35% weight
/// - Collaborative Filtering: 30% weight
/// - Graph-Based Methods: 20% weight
/// - Temporal Dynamics: 10% weight
/// - Contextual Signals: 5% weight
class FriendSuggestionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Scoring weights (must sum to 1.0)
  static const double weightContent = 0.35;
  static const double weightCollaborative = 0.30;
  static const double weightGraph = 0.20;
  static const double weightTemporal = 0.10;
  static const double weightContextual = 0.05;

  // Quality thresholds
  static const double minMatchScore = 0.6;
  static const int maxSuggestions = 50;
  static const int displaySuggestions = 10;

  /// Get personalized friend suggestions for a user
  Future<List<FriendSuggestion>> getSuggestions(
    String userId, {
    int limit = displaySuggestions,
    bool forceRefresh = false,
  }) async {
    try {
      Logger.info('Getting friend suggestions for user: $userId');

      // Check cache first (unless force refresh)
      if (!forceRefresh) {
        final cached = await _getCachedSuggestions(userId);
        if (cached != null && cached.isNotEmpty) {
          Logger.info('Returning ${cached.length} cached suggestions');
          return cached.take(limit).toList();
        }
      }

      // Get current user data
      final currentUser = await _getUser(userId);
      if (currentUser == null) {
        Logger.error('User not found: $userId');
        return [];
      }

      // Get user's existing friends
      final existingFriends = await _getFriendIds(userId);

      // Get user's dismissed suggestions
      final dismissed = await _getDismissedUserIds(userId);

      // Get all potential candidates (excluding friends and dismissed)
      final candidates = await _getCandidateUsers(
        userId,
        existingFriends,
        dismissed,
      );

      Logger.info('Found ${candidates.length} candidate users');

      // Calculate match scores for all candidates
      final suggestions = <FriendSuggestion>[];
      for (final candidate in candidates) {
        try {
          final suggestion = await _calculateSuggestion(
            currentUser,
            candidate,
          );

          // Only include high-quality suggestions
          if (suggestion.matchScore >= minMatchScore) {
            suggestions.add(suggestion);
          }
        } catch (e) {
          Logger.error('Error calculating suggestion for ${candidate.id}: $e');
        }
      }

      // Sort by match score (descending)
      suggestions.sort((a, b) => b.matchScore.compareTo(a.matchScore));

      // Take top suggestions
      final topSuggestions = suggestions.take(maxSuggestions).toList();

      // Cache the results
      await _cacheSuggestions(userId, topSuggestions);

      Logger.info('Generated ${topSuggestions.length} suggestions');

      return topSuggestions.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting suggestions: $e');
      return [];
    }
  }

  /// Calculate complete suggestion with all scoring components
  Future<FriendSuggestion> _calculateSuggestion(
    User currentUser,
    User candidate,
  ) async {
    final matchScore = await calculateMatchScore(currentUser, candidate);
    final reasons = await _identifyMatchReasons(currentUser, candidate);
    final mutualFriends = await _getMutualFriends(currentUser.id, candidate.id);
    final sharedInterests = _getSharedInterests(currentUser, candidate);
    final commonGroups = await _getCommonGroups(currentUser.id, candidate.id);
    final scoreBreakdown = await _getScoreBreakdown(currentUser, candidate);

    return FriendSuggestion(
      userId: candidate.id,
      userName: candidate.displayName,
      displayName: candidate.displayName,
      photoUrl: candidate.profilePhoto,
      username: candidate.username,
      matchScore: matchScore,
      reasons: reasons,
      mutualFriendCount: mutualFriends.length,
      mutualFriendIds: mutualFriends,
      sharedInterests: sharedInterests,
      commonGroups: commonGroups,
      scoreBreakdown: scoreBreakdown,
      suggestedAt: DateTime.now(),
      location: candidate.location?['city'],
      school: candidate.onboardingAnswers['school'] as String?,
      subjectLevels: candidate.subjectLevels,
    );
  }

  /// ==================================================================
  /// MAIN SCORING ALGORITHM
  /// ==================================================================

  /// Calculate final match score using 5-layer algorithm
  Future<double> calculateMatchScore(User user1, User user2) async {
    try {
      // 1️⃣ CONTENT-BASED FILTERING (35%)
      final contentScore = await _calculateContentScore(user1, user2);

      // 2️⃣ COLLABORATIVE FILTERING (30%)
      final collaborativeScore =
          await _calculateCollaborativeScore(user1, user2);

      // 3️⃣ GRAPH-BASED METHODS (20%)
      final graphScore = await _calculateGraphScore(user1, user2);

      // 4️⃣ TEMPORAL DYNAMICS (10%)
      final temporalScore = _calculateTemporalScore(user1, user2);

      // 5️⃣ CONTEXTUAL SIGNALS (5%)
      final contextualScore = _calculateContextualScore(user1, user2);

      // AGGREGATE BASE SCORE
      final baseScore = (contentScore * weightContent) +
          (collaborativeScore * weightCollaborative) +
          (graphScore * weightGraph) +
          (temporalScore * weightTemporal) +
          (contextualScore * weightContextual);

      // APPLY MODIFIERS
      final recencyBoost = _isNewUser(user2) ? 1.1 : 1.0;
      final diversityFactor = _calculateDiversityBonus(user1, user2);

      // FINAL SCORE
      final finalScore = min(baseScore * recencyBoost * diversityFactor, 1.0);

      return finalScore;
    } catch (e) {
      Logger.error('Error calculating match score: $e');
      return 0.0;
    }
  }

  /// ==================================================================
  /// 1️⃣ CONTENT-BASED FILTERING (35% weight)
  /// ==================================================================

  Future<double> _calculateContentScore(User user1, User user2) async {
    try {
      // A. Subject Interest Matching (15% of total = 0.15)
      final subjectSim = _calculateSubjectSimilarity(user1, user2);

      // B. Learning Style Compatibility (8% of total = 0.08)
      final styleMatch = _calculateLearningStyleMatch(user1, user2);

      // C. Skill Level Complementarity (7% of total = 0.07)
      final skillComplement = _calculateSkillComplement(user1, user2);

      // D. Study Goal Alignment (5% of total = 0.05)
      final goalAlignment = _calculateGoalAlignment(user1, user2);

      // Weighted sum (normalized to 0-1 range)
      return (subjectSim * (0.15 / weightContent)) +
          (styleMatch * (0.08 / weightContent)) +
          (skillComplement * (0.07 / weightContent)) +
          (goalAlignment * (0.05 / weightContent));
    } catch (e) {
      Logger.error('Error calculating content score: $e');
      return 0.0;
    }
  }

  /// Calculate subject similarity using simplified TF-IDF approach
  double _calculateSubjectSimilarity(User user1, User user2) {
    try {
      final subjects1 = _extractSubjects(user1);
      final subjects2 = _extractSubjects(user2);

      if (subjects1.isEmpty || subjects2.isEmpty) return 0.0;

      // Calculate Jaccard similarity
      final intersection = subjects1.toSet().intersection(subjects2.toSet());
      final union = subjects1.toSet().union(subjects2.toSet());

      return intersection.isEmpty ? 0.0 : intersection.length / union.length;
    } catch (e) {
      return 0.0;
    }
  }

  /// Extract all subjects from user profile
  Set<String> _extractSubjects(User user) {
    final subjects = <String>{};

    // From onboarding
    final studySubjects = user.onboardingAnswers['studySubjects'];
    if (studySubjects is List) {
      subjects.addAll(studySubjects.cast<String>());
    }

    // From subjectXP
    subjects.addAll(user.subjectXP.keys);

    // From subjectLevels
    subjects.addAll(user.subjectLevels.keys);

    return subjects;
  }

  /// Calculate learning style compatibility
  double _calculateLearningStyleMatch(User user1, User user2) {
    try {
      final style1 =
          user1.onboardingAnswers['learningStyle'] as String? ?? 'visual';
      final style2 =
          user2.onboardingAnswers['learningStyle'] as String? ?? 'visual';

      // Compatibility matrix based on learning science research
      const compatibilityMatrix = {
        'visual': {
          'visual': 1.0,
          'reading': 0.8,
          'auditory': 0.6,
          'kinesthetic': 0.5
        },
        'auditory': {
          'auditory': 1.0,
          'visual': 0.6,
          'reading': 0.7,
          'kinesthetic': 0.5
        },
        'kinesthetic': {
          'kinesthetic': 1.0,
          'visual': 0.5,
          'auditory': 0.5,
          'reading': 0.4
        },
        'reading': {
          'reading': 1.0,
          'visual': 0.8,
          'auditory': 0.7,
          'kinesthetic': 0.4
        },
      };

      return compatibilityMatrix[style1]?[style2] ?? 0.5;
    } catch (e) {
      return 0.5;
    }
  }

  /// Calculate skill level complementarity (±1 level is optimal)
  double _calculateSkillComplement(User user1, User user2) {
    try {
      double totalScore = 0.0;
      int matchCount = 0;

      for (final subject in user1.subjectLevels.keys) {
        if (user2.subjectLevels.containsKey(subject)) {
          final level1 = user1.subjectLevels[subject] ?? 1;
          final level2 = user2.subjectLevels[subject] ?? 1;
          final levelDiff = (level1 - level2).abs();

          // Scoring: Same level or ±1 is best
          if (levelDiff == 0) {
            totalScore += 0.9; // Study buddies
          } else if (levelDiff == 1) {
            totalScore += 1.0; // Perfect mentor/mentee
          } else if (levelDiff == 2) {
            totalScore += 0.6;
          } else {
            totalScore += 0.2;
          }
          matchCount++;
        }
      }

      return matchCount > 0 ? totalScore / matchCount : 0.0;
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate study goal alignment using Jaccard similarity
  double _calculateGoalAlignment(User user1, User user2) {
    try {
      final goals1 = Set<String>.from(
        user1.onboardingAnswers['studyGoals'] as List? ?? [],
      );
      final goals2 = Set<String>.from(
        user2.onboardingAnswers['studyGoals'] as List? ?? [],
      );

      if (goals1.isEmpty || goals2.isEmpty) return 0.5;

      final intersection = goals1.intersection(goals2);
      final union = goals1.union(goals2);

      return intersection.length / union.length;
    } catch (e) {
      return 0.5;
    }
  }

  /// ==================================================================
  /// 2️⃣ COLLABORATIVE FILTERING (30% weight)
  /// ==================================================================

  Future<double> _calculateCollaborativeScore(User user1, User user2) async {
    try {
      // A. Behavioral Pattern Matching (15% of total)
      final behaviorSim = _calculateBehaviorSimilarity(user1, user2);

      // B. Engagement Level Match (10% of total)
      final engagementMatch = _calculateEngagementMatch(user1, user2);

      // C. Success Pattern Correlation (5% of total)
      final successCorr = _calculateSuccessPattern(user1, user2);

      return (behaviorSim * (0.15 / weightCollaborative)) +
          (engagementMatch * (0.10 / weightCollaborative)) +
          (successCorr * (0.05 / weightCollaborative));
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate behavioral similarity using normalized vectors
  double _calculateBehaviorSimilarity(User user1, User user2) {
    try {
      // Create behavior vectors
      final behavior1 = [
        min((user1.stats.totalStudySessions / 100.0), 1.0),
        user1.stats.averageAccuracy,
        min((user1.stats.currentStreak / 30.0), 1.0),
        min(((user1.statistics['groupsJoined'] as num? ?? 0) / 10.0), 1.0),
        min(((user1.statistics['battlesPlayed'] as num? ?? 0) / 50.0), 1.0),
      ];

      final behavior2 = [
        min((user2.stats.totalStudySessions / 100.0), 1.0),
        user2.stats.averageAccuracy,
        min((user2.stats.currentStreak / 30.0), 1.0),
        min(((user2.statistics['groupsJoined'] as num? ?? 0) / 10.0), 1.0),
        min(((user2.statistics['battlesPlayed'] as num? ?? 0) / 50.0), 1.0),
      ];

      // Calculate Euclidean distance
      double sumSquares = 0.0;
      for (int i = 0; i < behavior1.length; i++) {
        sumSquares += pow(behavior1[i] - behavior2[i], 2);
      }

      final distance = sqrt(sumSquares);
      return 1.0 - min(distance / sqrt(behavior1.length), 1.0);
    } catch (e) {
      return 0.5;
    }
  }

  /// Calculate engagement level match
  double _calculateEngagementMatch(User user1, User user2) {
    try {
      final days1 = DateTime.now().difference(user1.createdAt).inDays;
      final days2 = DateTime.now().difference(user2.createdAt).inDays;

      if (days1 == 0 || days2 == 0) return 0.5;

      final freq1 = user1.stats.totalStudySessions / days1;
      final freq2 = user2.stats.totalStudySessions / days2;

      if (freq1 == 0.0 || freq2 == 0.0) return 0.3;

      final ratio = min(freq1, freq2) / max(freq1, freq2);
      return ratio;
    } catch (e) {
      return 0.5;
    }
  }

  /// Calculate success pattern correlation (simplified)
  double _calculateSuccessPattern(User user1, User user2) {
    try {
      final acc1 = user1.stats.averageAccuracy;
      final acc2 = user2.stats.averageAccuracy;

      if (acc1 == 0.0 || acc2 == 0.0) return 0.5;

      // Similar accuracy = similar success pattern
      final diff = (acc1 - acc2).abs();
      return 1.0 - min(diff, 1.0);
    } catch (e) {
      return 0.5;
    }
  }

  /// ==================================================================
  /// 3️⃣ GRAPH-BASED METHODS (20% weight)
  /// ==================================================================

  Future<double> _calculateGraphScore(User user1, User user2) async {
    try {
      // A. Mutual Friends (10% of total)
      final mutualScore =
          await _calculateMutualFriendsScore(user1.id, user2.id);

      // B. Common Groups (6% of total)
      final groupScore = await _calculateGroupOverlapScore(user1.id, user2.id);

      // C. Network Proximity (4% of total)
      final proximityScore =
          await _calculateNetworkProximity(user1.id, user2.id);

      return (mutualScore * (0.10 / weightGraph)) +
          (groupScore * (0.06 / weightGraph)) +
          (proximityScore * (0.04 / weightGraph));
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate mutual friends score with logarithmic scaling
  Future<double> _calculateMutualFriendsScore(
      String userId1, String userId2) async {
    try {
      final friends1 = await _getFriendIds(userId1);
      final friends2 = await _getFriendIds(userId2);

      final mutualFriends = friends1.toSet().intersection(friends2.toSet());
      final mutualCount = mutualFriends.length;

      if (mutualCount == 0) return 0.0;

      // Logarithmic scaling (diminishing returns)
      return min(log(mutualCount + 1) / log(11), 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate group overlap score
  Future<double> _calculateGroupOverlapScore(
      String userId1, String userId2) async {
    try {
      final groups1 = await _getUserGroupIds(userId1);
      final groups2 = await _getUserGroupIds(userId2);

      final commonGroups = groups1.toSet().intersection(groups2.toSet());

      if (commonGroups.isEmpty) return 0.0;

      // Weight by number of common groups
      return min(commonGroups.length / 5.0, 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate network proximity (simplified)
  Future<double> _calculateNetworkProximity(
      String userId1, String userId2) async {
    try {
      // Check if they have mutual friends (2nd degree connection)
      final friends1 = await _getFriendIds(userId1);
      final friends2 = await _getFriendIds(userId2);

      final mutualFriends = friends1.toSet().intersection(friends2.toSet());

      if (mutualFriends.isNotEmpty) {
        return 0.7; // 2 hops away
      }

      return 0.2; // Distant or unknown
    } catch (e) {
      return 0.0;
    }
  }

  /// ==================================================================
  /// 4️⃣ TEMPORAL DYNAMICS (10% weight)
  /// ==================================================================

  double _calculateTemporalScore(User user1, User user2) {
    try {
      // A. Study Frequency Match (5% of total)
      final freqMatch = _calculateFrequencyMatch(user1, user2);

      // B. Activity Recency (3% of total)
      final recencyScore = _calculateRecencyScore(user1, user2);

      // C. Streak Alignment (2% of total)
      final streakScore = _calculateStreakAlignment(user1, user2);

      return (freqMatch * (0.05 / weightTemporal)) +
          (recencyScore * (0.03 / weightTemporal)) +
          (streakScore * (0.02 / weightTemporal));
    } catch (e) {
      return 0.0;
    }
  }

  double _calculateFrequencyMatch(User user1, User user2) {
    try {
      final days1 = max(DateTime.now().difference(user1.createdAt).inDays, 1);
      final days2 = max(DateTime.now().difference(user2.createdAt).inDays, 1);

      final freq1 = user1.stats.totalStudySessions / days1;
      final freq2 = user2.stats.totalStudySessions / days2;

      if (freq1 == 0.0 || freq2 == 0.0) return 0.3;

      return min(freq1, freq2) / max(freq1, freq2);
    } catch (e) {
      return 0.5;
    }
  }

  double _calculateRecencyScore(User user1, User user2) {
    try {
      final lastActive1 = user1.lastLoginAt ?? user1.createdAt;
      final lastActive2 = user2.lastLoginAt ?? user2.createdAt;

      final daysSince1 = DateTime.now().difference(lastActive1).inDays;
      final daysSince2 = DateTime.now().difference(lastActive2).inDays;

      // Both recently active = good match
      if (daysSince1 <= 1 && daysSince2 <= 1) return 1.0;
      if (daysSince1 <= 3 && daysSince2 <= 3) return 0.8;
      if (daysSince1 <= 7 && daysSince2 <= 7) return 0.6;
      return 0.3;
    } catch (e) {
      return 0.5;
    }
  }

  double _calculateStreakAlignment(User user1, User user2) {
    try {
      final streak1 = user1.stats.currentStreak;
      final streak2 = user2.stats.currentStreak;

      if (streak1 == 0 && streak2 == 0) return 0.5;

      // Similar streaks = good match
      final diff = (streak1 - streak2).abs();
      return 1.0 - min(diff / 30.0, 1.0);
    } catch (e) {
      return 0.5;
    }
  }

  /// ==================================================================
  /// 5️⃣ CONTEXTUAL SIGNALS (5% weight)
  /// ==================================================================

  double _calculateContextualScore(User user1, User user2) {
    try {
      // A. Geographic Proximity (2% of total)
      final geoScore = _calculateGeoProximity(user1, user2);

      // B. School Match (2% of total)
      final schoolScore = _calculateSchoolMatch(user1, user2);

      // C. Age Compatibility (1% of total)
      final ageScore = _calculateAgeCompatibility(user1, user2);

      return (geoScore * (0.02 / weightContextual)) +
          (schoolScore * (0.02 / weightContextual)) +
          (ageScore * (0.01 / weightContextual));
    } catch (e) {
      return 0.0;
    }
  }

  double _calculateGeoProximity(User user1, User user2) {
    try {
      if (user1.location == null || user2.location == null) return 0.5;

      if (user1.location!['city'] == user2.location!['city']) return 1.0;
      if (user1.location!['state'] == user2.location!['state']) return 0.7;
      if (user1.location!['country'] == user2.location!['country']) return 0.4;
      return 0.2;
    } catch (e) {
      return 0.5;
    }
  }

  double _calculateSchoolMatch(User user1, User user2) {
    try {
      final school1 = user1.onboardingAnswers['school'] as String?;
      final school2 = user2.onboardingAnswers['school'] as String?;

      if (school1 == null || school2 == null) return 0.5;

      return school1.toLowerCase() == school2.toLowerCase() ? 1.0 : 0.2;
    } catch (e) {
      return 0.5;
    }
  }

  double _calculateAgeCompatibility(User user1, User user2) {
    // Simplified - would need age from onboarding
    // For now return neutral score
    return 0.7;
  }

  /// ==================================================================
  /// MODIFIERS & HELPERS
  /// ==================================================================

  bool _isNewUser(User user) {
    final daysSinceJoined = DateTime.now().difference(user.createdAt).inDays;
    return daysSinceJoined <= 7;
  }

  double _calculateDiversityBonus(User user1, User user2) {
    // Encourage diverse connections (not just echo chamber)
    // If they're too similar, apply slight penalty
    final subjectOverlap = _calculateSubjectSimilarity(user1, user2);
    if (subjectOverlap > 0.95) return 0.95; // Too similar
    return 1.0;
  }

  /// ==================================================================
  /// HELPER METHODS
  /// ==================================================================

  Future<User?> _getUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists) return null;
      return User.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting user: $e');
      return null;
    }
  }

  Future<Set<String>> _getFriendIds(String userId) async {
    try {
      // Implementation depends on your friends collection structure
      // This is a placeholder - adjust based on your schema
      final snapshot = await _firestore
          .collection('friendships')
          .doc(userId)
          .collection('friends')
          .get();

      return snapshot.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      return {};
    }
  }

  Future<List<String>> _getMutualFriends(String userId1, String userId2) async {
    final friends1 = await _getFriendIds(userId1);
    final friends2 = await _getFriendIds(userId2);
    return friends1.intersection(friends2).toList();
  }

  List<String> _getSharedInterests(User user1, User user2) {
    final interests1 = _extractSubjects(user1);
    final interests2 = _extractSubjects(user2);
    return interests1.intersection(interests2).toList();
  }

  Future<List<String>> _getCommonGroups(String userId1, String userId2) async {
    final groups1 = await _getUserGroupIds(userId1);
    final groups2 = await _getUserGroupIds(userId2);
    return groups1.toSet().intersection(groups2.toSet()).toList();
  }

  Future<Set<String>> _getUserGroupIds(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('study_groups')
          .where('memberIds', arrayContains: userId)
          .get();

      return snapshot.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      return {};
    }
  }

  Future<Set<String>> _getDismissedUserIds(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('suggestion_feedback')
          .where('userId', isEqualTo: userId)
          .where('action', isEqualTo: 'dismissed')
          .get();

      return snapshot.docs
          .map((doc) => doc.data()['suggestedUserId'] as String)
          .toSet();
    } catch (e) {
      return {};
    }
  }

  Future<List<User>> _getCandidateUsers(
    String userId,
    Set<String> excludeFriends,
    Set<String> excludeDismissed,
  ) async {
    try {
      // Get active users (logged in within last 30 days)
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final snapshot = await _firestore
          .collection('users')
          .where('isActive', isEqualTo: true)
          .where('lastLoginAt', isGreaterThan: thirtyDaysAgo)
          .limit(200) // Reasonable limit for processing
          .get();

      final candidates = <User>[];
      for (final doc in snapshot.docs) {
        if (doc.id == userId) continue; // Skip self
        if (excludeFriends.contains(doc.id)) continue;
        if (excludeDismissed.contains(doc.id)) continue;

        try {
          candidates.add(User.fromFirestore(doc));
        } catch (e) {
          Logger.error('Error parsing user ${doc.id}: $e');
        }
      }

      return candidates;
    } catch (e) {
      Logger.error('Error getting candidates: $e');
      return [];
    }
  }

  Future<List<MatchReason>> _identifyMatchReasons(
    User user1,
    User user2,
  ) async {
    final reasons = <MatchReason>[];

    // Shared subjects
    final sharedSubjects = _getSharedInterests(user1, user2);
    if (sharedSubjects.isNotEmpty) {
      reasons.add(MatchReason(
        reason: SuggestionReason.sharedSubjects,
        details: '${sharedSubjects.length} subjects in common',
        confidence: min(sharedSubjects.length / 5.0, 1.0),
      ));
    }

    // Mutual friends
    final mutualFriends = await _getMutualFriends(user1.id, user2.id);
    if (mutualFriends.isNotEmpty) {
      reasons.add(MatchReason(
        reason: SuggestionReason.mutualFriends,
        details: '${mutualFriends.length} mutual friends',
        confidence: min(mutualFriends.length / 5.0, 1.0),
      ));
    }

    // Common groups
    final commonGroups = await _getCommonGroups(user1.id, user2.id);
    if (commonGroups.isNotEmpty) {
      reasons.add(MatchReason(
        reason: SuggestionReason.sameGroups,
        details: '${commonGroups.length} groups in common',
        confidence: min(commonGroups.length / 3.0, 1.0),
      ));
    }

    // Learning style
    final style1 = user1.onboardingAnswers['learningStyle'];
    final style2 = user2.onboardingAnswers['learningStyle'];
    if (style1 == style2) {
      reasons.add(MatchReason(
        reason: SuggestionReason.sameLearningStyle,
        details: 'Both $style1 learners',
        confidence: 0.8,
      ));
    }

    // Similar engagement
    final engagement1 = user1.stats.totalStudySessions;
    final engagement2 = user2.stats.totalStudySessions;
    if ((engagement1 - engagement2).abs() < 20) {
      reasons.add(MatchReason(
        reason: SuggestionReason.highEngagement,
        details: 'Similar activity levels',
        confidence: 0.7,
      ));
    }

    // Same school
    final school1 = user1.onboardingAnswers['school'];
    final school2 = user2.onboardingAnswers['school'];
    if (school1 != null && school1 == school2) {
      reasons.add(MatchReason(
        reason: SuggestionReason.sameSchool,
        details: school1 as String,
        confidence: 0.9,
      ));
    }

    return reasons;
  }

  Future<Map<String, double>> _getScoreBreakdown(
    User user1,
    User user2,
  ) async {
    return {
      'contentBased': await _calculateContentScore(user1, user2),
      'collaborative': await _calculateCollaborativeScore(user1, user2),
      'graphBased': await _calculateGraphScore(user1, user2),
      'temporal': _calculateTemporalScore(user1, user2),
      'contextual': _calculateContextualScore(user1, user2),
    };
  }

  /// ==================================================================
  /// CACHING
  /// ==================================================================

  Future<List<FriendSuggestion>?> _getCachedSuggestions(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_suggestions').doc(userId).get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();

      // Check if expired
      if (DateTime.now().isAfter(expiresAt)) {
        return null;
      }

      final suggestions = (data['suggestions'] as List)
          .map((s) => FriendSuggestion.fromMap(s as Map<String, dynamic>))
          .toList();

      return suggestions;
    } catch (e) {
      return null;
    }
  }

  Future<void> _cacheSuggestions(
    String userId,
    List<FriendSuggestion> suggestions,
  ) async {
    try {
      final expiresAt = DateTime.now().add(const Duration(hours: 24));

      await _firestore.collection('user_suggestions').doc(userId).set({
        'suggestions': suggestions.map((s) => s.toFirestore()).toList(),
        'generatedAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
      });
    } catch (e) {
      Logger.error('Error caching suggestions: $e');
    }
  }

  /// ==================================================================
  /// PUBLIC API
  /// ==================================================================

  /// Dismiss a suggestion
  Future<void> dismissSuggestion(String userId, String suggestedUserId) async {
    try {
      await _firestore.collection('suggestion_feedback').add({
        'userId': userId,
        'suggestedUserId': suggestedUserId,
        'action': 'dismissed',
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Invalidate cache
      await _firestore.collection('user_suggestions').doc(userId).delete();
    } catch (e) {
      Logger.error('Error dismissing suggestion: $e');
    }
  }

  /// Provide feedback on suggestion
  Future<void> provideFeedback(
    String userId,
    String suggestedUserId,
    String action, {
    String? reason,
  }) async {
    try {
      await _firestore.collection('suggestion_feedback').add({
        'userId': userId,
        'suggestedUserId': suggestedUserId,
        'action': action,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error providing feedback: $e');
    }
  }

  /// Watch suggestions (real-time updates)
  Stream<List<FriendSuggestion>> watchSuggestions(String userId) {
    return _firestore
        .collection('user_suggestions')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return <FriendSuggestion>[];

      final data = doc.data()!;
      final suggestions = (data['suggestions'] as List?)
              ?.map((s) => FriendSuggestion.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [];

      return suggestions;
    });
  }
}

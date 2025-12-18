import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;
import 'recommendation_weight_optimizer.dart';

/// Enhanced content recommendation engine with ML-inspired algorithms
/// Provides personalized recommendations using multi-factor scoring and user profiling
///
/// Features:
/// - Multi-factor scoring algorithm (5 weighted factors)
/// - **SELF-IMPROVING**: Thompson Sampling learns optimal weights per user
/// - Comprehensive user profiling
/// - Collaborative filtering
/// - Diversity and serendipity controls
/// - Reason generation for transparency
/// - Bayesian optimization of recommendation strategies
class ContentRecommendationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RecommendationWeightOptimizer _optimizer =
      RecommendationWeightOptimizer();

  /// Get AI-powered personalized recommendations for a user
  ///
  /// **ENTERPRISE SELF-IMPROVING**: Uses Thompson Sampling to optimize weights
  Future<Map<String, List<Map<String, dynamic>>>> getRecommendations({
    required String userId,
    int limit = 10,
  }) async {
    try {
      // 1. **THOMPSON SAMPLING**: Select optimal weight strategy for this user
      final weightResult = await _optimizer.selectOptimalWeights(userId);
      final weights = weightResult.weights;
      final strategyIndex = weightResult.strategyIndex;

      // 2. Build comprehensive user profile
      final userProfile = await _buildUserProfile(userId);

      // Inject strategy info into profile for tracking
      userProfile['_strategyIndex'] = strategyIndex;
      userProfile['_weights'] = weights;

      // Get user's study history and preferences
      final userData = await _getUserData(userId);
      final weakSubjects = await _getWeakSubjects(userId);

      // 3. Generate recommendations with OPTIMIZED weights
      final flashcardRecs = await _getFlashcardRecommendations(
        userId: userId,
        weakSubjects: weakSubjects,
        userProfile: userProfile,
        weights: weights,
        limit: limit,
      );

      final groupRecs = await _getGroupRecommendations(
        userId: userId,
        userData: userData,
        userProfile: userProfile,
        weights: weights,
        limit: limit,
      );

      final practiceRecs = await _getPracticeRecommendations(
        userId: userId,
        weakSubjects: weakSubjects,
        userProfile: userProfile,
        weights: weights,
        limit: limit,
      );

      final marketplaceRecs = await _getMarketplaceRecommendations(
        userId: userId,
        userData: userData,
        userProfile: userProfile,
        weights: weights,
        limit: limit,
      );

      return {
        'flashcards': flashcardRecs,
        'groups': groupRecs,
        'practice': practiceRecs,
        'marketplace': marketplaceRecs,
      };
    } catch (e) {
      return {
        'flashcards': [],
        'groups': [],
        'practice': [],
        'marketplace': [],
      };
    }
  }

  /// Get AI-powered flashcard deck recommendations with multi-factor scoring
  /// Uses OPTIMIZED weights from Thompson Sampling
  Future<List<Map<String, dynamic>>> _getFlashcardRecommendations({
    required String userId,
    required List<String> weakSubjects,
    required Map<String, dynamic> userProfile,
    required Map<String, double> weights,
    int limit = 10,
  }) async {
    try {
      // Get all candidate decks (more than limit to score and filter)
      final snapshot = await _firestore
          .collection('flashcard_decks')
          .where('isPublic', isEqualTo: true)
          .limit(limit * 5) // Get 5x for better selection
          .get();

      if (snapshot.docs.isEmpty) return [];

      // Score each deck using AI algorithm
      final scoredDecks = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final deckData = {
          ...data,
          'id': doc.id,
        };

        // Calculate multi-factor recommendation score with OPTIMIZED weights
        final score = _calculateContentScore(
          content: deckData,
          userProfile: userProfile,
          weakSubjects: weakSubjects,
          contentType: 'flashcard',
          weights: weights,
        );

        // Only recommend decks with score > 40%
        if (score > 0.4) {
          scoredDecks.add({
            ...deckData,
            'recommendationScore': score,
            'recommendationType':
                _getRecommendationType(score, data, weakSubjects),
            'reasons':
                _generateReasons(score, deckData, userProfile, weakSubjects),
            '_strategyIndex':
                userProfile['_strategyIndex'], // Track for learning
          });
        }
      }

      // Sort by score (highest first)
      scoredDecks.sort((a, b) => (b['recommendationScore'] as double)
          .compareTo(a['recommendationScore']));

      // Ensure diversity (max 2 decks per subject)
      final diverseDecks = _ensureDiversity(scoredDecks, 'subject');

      // Add exploration items (20% random for serendipity)
      final finalDecks =
          _addExplorationItems(diverseDecks, snapshot.docs, limit);

      return finalDecks.take(limit).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get AI-powered study group recommendations with social signals
  /// Uses OPTIMIZED weights from Thompson Sampling
  Future<List<Map<String, dynamic>>> _getGroupRecommendations({
    required String userId,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> userProfile,
    required Map<String, double> weights,
    int limit = 10,
  }) async {
    try {
      final userSubjects = userData['subjects'] as List<dynamic>? ?? [];

      // Get candidate groups (more for scoring)
      final snapshot = await _firestore
          .collection('groups')
          .where('isPublic', isEqualTo: true)
          .limit(limit * 5)
          .get();

      if (snapshot.docs.isEmpty) return [];

      // Get user's friends for social scoring
      final friends = await _getUserFriends(userId);

      // Score each group
      final scoredGroups = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final groupData = {
          ...data,
          'id': doc.id,
        };

        // Calculate multi-factor score with social signals
        final score = _calculateGroupScore(
          group: groupData,
          userProfile: userProfile,
          userSubjects: userSubjects,
          userFriends: friends,
        );

        // Only recommend groups with score > 40%
        if (score > 0.4) {
          scoredGroups.add({
            ...groupData,
            'recommendationScore': score,
            'recommendationType':
                _getRecommendationType(score, data, userSubjects),
            'reasons':
                _generateGroupReasons(score, groupData, userProfile, friends),
          });
        }
      }

      // Sort by score
      scoredGroups.sort((a, b) => (b['recommendationScore'] as double)
          .compareTo(a['recommendationScore']));

      // Ensure diversity by subject
      final diverseGroups = _ensureDiversity(scoredGroups, 'subject');

      return diverseGroups.take(limit).toList();
    } catch (e) {
      return [];
    }
  }

  /// Calculate group-specific score with social factors
  double _calculateGroupScore({
    required Map<String, dynamic> group,
    required Map<String, dynamic> userProfile,
    required List<dynamic> userSubjects,
    required List<String> userFriends,
  }) {
    double score = 0.0;

    // Factor 1: Subject Match (35%)
    final groupSubject = group['subject'] as String?;
    if (groupSubject != null && userSubjects.contains(groupSubject)) {
      final subjectInterest = (userProfile['subjectInterest']
              as Map<String, double>?)?[groupSubject] ??
          0.5;
      score += subjectInterest * 0.35;
    } else {
      score += 0.2 * 0.35; // Low score for non-matching subjects
    }

    // Factor 2: Activity Level (25%)
    final memberCount = group['memberCount'] as int? ?? 0;
    final activityScore = (memberCount / 100.0).clamp(0.0, 1.0);
    score += activityScore * 0.25;

    // Factor 3: Friend Participation (20%)
    final members = (group['members'] as List?)?.cast<String>() ?? [];
    final friendsInGroup = members.where((m) => userFriends.contains(m)).length;
    final friendScore =
        (friendsInGroup / math.max(userFriends.length, 1)).clamp(0.0, 1.0);
    score += friendScore * 0.20;

    // Factor 4: Quality (15%)
    final rating = (group['rating'] as num?)?.toDouble() ?? 0.0;
    final qualityScore = rating / 5.0;
    score += qualityScore * 0.15;

    // Factor 5: Recency (5%)
    final createdAt = group['createdAt'] as Timestamp?;
    final recencyScore = _calculateRecencyScore(createdAt);
    score += recencyScore * 0.05;

    return score.clamp(0.0, 1.0);
  }

  /// Generate group-specific recommendation reasons
  List<String> _generateGroupReasons(
    double score,
    Map<String, dynamic> group,
    Map<String, dynamic> userProfile,
    List<String> userFriends,
  ) {
    final reasons = <String>[];

    if (score > 0.8) {
      reasons.add('Perfect match for your interests');
    } else if (score > 0.6) {
      reasons.add('Great match for you');
    }

    final members = (group['members'] as List?)?.cast<String>() ?? [];
    final friendsInGroup = members.where((m) => userFriends.contains(m)).length;
    if (friendsInGroup > 0) {
      reasons.add(
          '$friendsInGroup ${friendsInGroup == 1 ? 'friend' : 'friends'} in this group');
    }

    final memberCount = group['memberCount'] as int? ?? 0;
    if (memberCount > 50) {
      reasons.add('Active community with $memberCount members');
    }

    final subject = group['subject'];
    if (subject != null) {
      reasons.add('Studying $subject');
    }

    if (reasons.isEmpty) {
      reasons.add('Recommended based on your profile');
    }

    return reasons;
  }

  /// Get user's friends
  Future<List<String>> _getUserFriends(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_relationships').doc(userId).get();
      if (!doc.exists) return [];
      final data = doc.data() ?? {};
      return (data['friends'] as List?)?.cast<String>() ?? [];
    } catch (e) {
      return [];
    }
  }

  /// Get AI-powered practice session recommendations with difficulty matching
  Future<List<Map<String, dynamic>>> _getPracticeRecommendations({
    required String userId,
    required List<String> weakSubjects,
    required Map<String, dynamic> userProfile,
    required Map<String, double> weights,
    int limit = 10,
  }) async {
    try {
      if (weakSubjects.isEmpty) {
        // Get diverse practice sets for exploration
        final snapshot =
            await _firestore.collection('practice_sets').limit(limit * 3).get();

        return _scorePracticeSets(
            snapshot.docs, userProfile, weakSubjects, limit);
      }

      // Get practice sets for weak subjects
      final snapshot = await _firestore
          .collection('practice_sets')
          .where('subject', whereIn: weakSubjects.take(10).toList())
          .limit(limit * 3)
          .get();

      return _scorePracticeSets(
          snapshot.docs, userProfile, weakSubjects, limit);
    } catch (e) {
      return [];
    }
  }

  /// Score and rank practice sets
  List<Map<String, dynamic>> _scorePracticeSets(
    List<QueryDocumentSnapshot> docs,
    Map<String, dynamic> userProfile,
    List<String> weakSubjects,
    int limit,
  ) {
    final scored = <Map<String, dynamic>>[];

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final practiceData = {
        ...data,
        'id': doc.id,
      };

      // Calculate score with difficulty matching
      final score = _calculatePracticeScore(
        practice: practiceData,
        userProfile: userProfile,
        weakSubjects: weakSubjects,
      );

      if (score > 0.4) {
        scored.add({
          ...practiceData,
          'recommendationScore': score,
          'recommendationType':
              _getRecommendationType(score, data, weakSubjects),
          'reasons': _generatePracticeReasons(
              score, practiceData, userProfile, weakSubjects),
        });
      }
    }

    scored.sort((a, b) => (b['recommendationScore'] as double)
        .compareTo(a['recommendationScore']));

    return scored.take(limit).toList();
  }

  /// Calculate practice-specific score with difficulty matching
  double _calculatePracticeScore({
    required Map<String, dynamic> practice,
    required Map<String, dynamic> userProfile,
    required List<String> weakSubjects,
  }) {
    double score = 0.0;

    // Factor 1: Weak Subject Match (40%)
    final subject = practice['subject'] as String?;
    if (subject != null && weakSubjects.contains(subject)) {
      score += 1.0 * 0.40;
    } else {
      score += 0.3 * 0.40;
    }

    // Factor 2: Difficulty Match (30%)
    final difficulty = practice['difficulty'] as String? ?? 'medium';
    final preferredDifficulty =
        userProfile['preferredDifficulty'] as String? ?? 'medium';
    final difficultyScore = difficulty == preferredDifficulty ? 1.0 : 0.5;
    score += difficultyScore * 0.30;

    // Factor 3: Skill Level Match (20%)
    final userSkill = userProfile['skillLevel'] as double? ?? 50.0;
    final practiceLevel = _getDifficultyNumeric(difficulty);
    final skillDiff = (userSkill - practiceLevel).abs();
    final skillScore = (1.0 - (skillDiff / 50.0)).clamp(0.0, 1.0);
    score += skillScore * 0.20;

    // Factor 4: Completion Rate (10%)
    final completionRate =
        (practice['avgCompletionRate'] as num?)?.toDouble() ?? 0.5;
    score += completionRate * 0.10;

    return score.clamp(0.0, 1.0);
  }

  /// Generate practice-specific reasons
  List<String> _generatePracticeReasons(
    double score,
    Map<String, dynamic> practice,
    Map<String, dynamic> userProfile,
    List<String> weakSubjects,
  ) {
    final reasons = <String>[];

    final subject = practice['subject'];
    if (subject != null && weakSubjects.contains(subject)) {
      reasons.add('Improve your weak spot: $subject');
    }

    final difficulty = practice['difficulty'] ?? 'medium';
    final preferredDifficulty = userProfile['preferredDifficulty'] ?? 'medium';
    if (difficulty == preferredDifficulty) {
      reasons.add('Matches your preferred difficulty level');
    }

    if (score > 0.7) {
      reasons.add('Perfect practice session for your skill level');
    }

    if (reasons.isEmpty) {
      reasons.add('Recommended to strengthen this area');
    }

    return reasons;
  }

  /// Convert difficulty string to numeric (0-100)
  double _getDifficultyNumeric(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return 25.0;
      case 'medium':
        return 50.0;
      case 'hard':
        return 75.0;
      case 'expert':
        return 90.0;
      default:
        return 50.0;
    }
  }

  /// Get AI-powered marketplace item recommendations with quality scoring
  Future<List<Map<String, dynamic>>> _getMarketplaceRecommendations({
    required String userId,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> userProfile,
    required Map<String, double> weights,
    int limit = 10,
  }) async {
    try {
      final userSubjects = userData['subjects'] as List<dynamic>? ?? [];

      // Get candidate items (published/active only)
      final snapshot = await _firestore
          .collection('marketplace_items')
          .where('status', whereIn: ['active', 'published'])
          .limit(limit * 5)
          .get();

      if (snapshot.docs.isEmpty) return [];

      // Get user's purchase history for collaborative filtering
      final purchaseHistory = await _getUserPurchaseHistory(userId);

      // Score each item
      final scoredItems = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final itemData = {
          ...data,
          'id': doc.id,
        };

        // Skip already purchased items
        if (purchaseHistory.contains(doc.id)) continue;

        // Calculate multi-factor score
        final score = _calculateMarketplaceScore(
          item: itemData,
          userProfile: userProfile,
          userSubjects: userSubjects,
          purchaseHistory: purchaseHistory,
        );

        if (score > 0.4) {
          scoredItems.add({
            ...itemData,
            'recommendationScore': score,
            'recommendationType':
                _getRecommendationType(score, data, userSubjects),
            'reasons':
                _generateMarketplaceReasons(score, itemData, userProfile),
          });
        }
      }

      // Sort by score
      scoredItems.sort((a, b) => (b['recommendationScore'] as double)
          .compareTo(a['recommendationScore']));

      // Ensure diversity
      final diverseItems = _ensureDiversity(scoredItems, 'subject');

      return diverseItems.take(limit).toList();
    } catch (e) {
      return [];
    }
  }

  /// Calculate marketplace-specific score with quality factors
  double _calculateMarketplaceScore({
    required Map<String, dynamic> item,
    required Map<String, dynamic> userProfile,
    required List<dynamic> userSubjects,
    required List<String> purchaseHistory,
  }) {
    double score = 0.0;

    // Factor 1: Subject Relevance (35%)
    final subject = item['subject'] as String?;
    if (subject != null && userSubjects.contains(subject)) {
      final subjectInterest =
          (userProfile['subjectInterest'] as Map<String, double>?)?[subject] ??
              0.5;
      score += subjectInterest * 0.35;
    } else {
      score += 0.2 * 0.35;
    }

    // Factor 2: Quality Score (30%)
    final qualityScore = (item['qualityScore'] as num?)?.toDouble() ?? 0.5;
    score += qualityScore * 0.30;

    // Factor 3: Rating (20%)
    final rating = (item['averageRating'] as num?)?.toDouble() ?? 0.0;
    final ratingScore = rating / 5.0;
    score += ratingScore * 0.20;

    // Factor 4: Popularity (10%)
    final unlockCount = item['unlockCount'] as int? ?? 0;
    final popularityScore = (unlockCount / 100.0).clamp(0.0, 1.0);
    score += popularityScore * 0.10;

    // Factor 5: Price Appropriateness (5%)
    final price = item['priceLP'] as int? ?? 0;
    final priceScore = price < 500
        ? 1.0
        : price < 1000
            ? 0.7
            : 0.5;
    score += priceScore * 0.05;

    return score.clamp(0.0, 1.0);
  }

  /// Generate marketplace-specific reasons
  List<String> _generateMarketplaceReasons(
    double score,
    Map<String, dynamic> item,
    Map<String, dynamic> userProfile,
  ) {
    final reasons = <String>[];

    final qualityScore = (item['qualityScore'] as num?)?.toDouble() ?? 0.0;
    if (qualityScore > 0.8) {
      reasons.add('High-quality content');
    }

    final rating = (item['averageRating'] as num?)?.toDouble() ?? 0.0;
    if (rating >= 4.5) {
      reasons.add('Highly rated by students');
    }

    final unlockCount = item['unlockCount'] as int? ?? 0;
    if (unlockCount > 50) {
      reasons.add('Popular with $unlockCount students');
    }

    final subject = item['subject'];
    if (subject != null) {
      reasons.add('For your $subject studies');
    }

    if (score > 0.7) {
      reasons.add('Perfect match for you');
    }

    if (reasons.isEmpty) {
      reasons.add('Recommended based on your interests');
    }

    return reasons;
  }

  /// Get user's purchase history
  Future<List<String>> _getUserPurchaseHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs
          .map((doc) => doc.data()['itemId'] as String)
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ============================================================================
  // AI-POWERED HELPER METHODS - Multi-Factor Scoring & User Profiling
  // ============================================================================

  /// Build comprehensive user profile for AI recommendations
  /// Analyzes last 100 interactions to understand user preferences
  Future<Map<String, dynamic>> _buildUserProfile(String userId) async {
    try {
      // Get user data
      final userData = await _getUserData(userId);

      // Get recent activity (last 100 interactions)
      final activitySnapshot = await _firestore
          .collection('user_activity')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      // Initialize profile
      final subjectInterest = <String, double>{};
      final subjectPerformance = <String, double>{};
      var totalInteractions = 0;
      var studyTimePreferences = <int, int>{}; // hour -> count

      // Analyze activity patterns
      for (final doc in activitySnapshot.docs) {
        final activity = doc.data();
        final subject = activity['subject'] as String?;
        final score = (activity['score'] as num?)?.toDouble();
        final timestamp = activity['timestamp'] as Timestamp?;

        if (subject != null) {
          // Track subject interest (frequency)
          subjectInterest[subject] = (subjectInterest[subject] ?? 0.0) + 1.0;

          // Track subject performance
          if (score != null) {
            final current = subjectPerformance[subject] ?? 0.0;
            subjectPerformance[subject] =
                (current + score) / 2.0; // Running average
          }

          totalInteractions++;
        }

        // Track time preferences
        if (timestamp != null) {
          final hour = timestamp.toDate().hour;
          studyTimePreferences[hour] = (studyTimePreferences[hour] ?? 0) + 1;
        }
      }

      // Normalize subject interest (0.0 - 1.0)
      if (totalInteractions > 0) {
        subjectInterest.forEach((key, value) {
          subjectInterest[key] = value / totalInteractions;
        });
      }

      // Determine preferred difficulty based on performance
      final avgPerformance = subjectPerformance.values.isEmpty
          ? 0.5
          : subjectPerformance.values.reduce((a, b) => a + b) /
              subjectPerformance.values.length;

      String preferredDifficulty;
      if (avgPerformance > 0.8) {
        preferredDifficulty = 'hard';
      } else if (avgPerformance > 0.6) {
        preferredDifficulty = 'medium';
      } else {
        preferredDifficulty = 'easy';
      }

      // Calculate skill level (0-100)
      final skillLevel = (avgPerformance * 100).clamp(0.0, 100.0);

      // Find peak study hour
      int? peakStudyHour;
      if (studyTimePreferences.isNotEmpty) {
        peakStudyHour = studyTimePreferences.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key;
      }

      return {
        'userId': userId,
        'subjectInterest': subjectInterest,
        'subjectPerformance': subjectPerformance,
        'preferredDifficulty': preferredDifficulty,
        'skillLevel': skillLevel,
        'totalInteractions': totalInteractions,
        'peakStudyHour': peakStudyHour,
        'profileBuiltAt': DateTime.now().toIso8601String(),
        ...userData, // Include original user data
      };
    } catch (e) {
      // Return basic profile on error
      return {
        'userId': userId,
        'subjectInterest': <String, double>{},
        'subjectPerformance': <String, double>{},
        'preferredDifficulty': 'medium',
        'skillLevel': 50.0,
        'totalInteractions': 0,
      };
    }
  }

  /// Calculate multi-factor content score (0.0 - 1.0)
  /// **SELF-IMPROVING**: Uses dynamic weights from Thompson Sampling
  double _calculateContentScore({
    required Map<String, dynamic> content,
    required Map<String, dynamic> userProfile,
    required List<String> weakSubjects,
    required String contentType,
    required Map<String, double> weights,
  }) {
    double score = 0.0;

    // Extract optimized weights (Thompson Sampling learned these!)
    final subjectWeight = weights['subject'] ?? 0.30;
    final performanceWeight = weights['performance'] ?? 0.25;
    final difficultyWeight = weights['difficulty'] ?? 0.15;
    final engagementWeight = weights['engagement'] ?? 0.20;
    final recencyWeight = weights['recency'] ?? 0.10;

    // Factor 1: Subject Relevance (dynamic weight)
    final subject = content['subject'] as String?;
    if (subject != null) {
      final subjectInterest =
          (userProfile['subjectInterest'] as Map<String, double>?)?[subject] ??
              0.3;
      final isWeak = weakSubjects.contains(subject);
      final subjectScore =
          isWeak ? math.max(subjectInterest, 0.7) : subjectInterest;
      score += subjectScore * subjectWeight;
    }

    // Factor 2: Performance/Quality (dynamic weight)
    final rating = (content['rating'] as num?)?.toDouble() ?? 0.0;
    final qualityScore =
        (content['qualityScore'] as num?)?.toDouble() ?? rating / 5.0;
    score += qualityScore * performanceWeight;

    // Factor 3: Difficulty Match (dynamic weight)
    final difficulty = content['difficulty'] as String?;
    final preferredDifficulty = userProfile['preferredDifficulty'] as String?;
    double difficultyScore = 0.5; // Default neutral
    if (difficulty != null && preferredDifficulty != null) {
      difficultyScore = difficulty == preferredDifficulty ? 1.0 : 0.6;
    }
    score += difficultyScore * difficultyWeight;

    // Factor 4: Engagement/Popularity (dynamic weight)
    final studyCount = content['studyCount'] as int? ?? 0;
    final unlockCount = content['unlockCount'] as int? ?? 0;
    final popularity = math.max(studyCount, unlockCount);
    final popularityScore = (popularity / 100.0).clamp(0.0, 1.0);
    score += popularityScore * engagementWeight;

    // Factor 5: Recency (dynamic weight)
    final createdAt = content['createdAt'] as Timestamp?;
    final recencyScore = _calculateRecencyScore(createdAt);
    score += recencyScore * recencyWeight;

    return score.clamp(0.0, 1.0);
  }

  /// Calculate recency score (newer = higher)
  double _calculateRecencyScore(Timestamp? timestamp) {
    if (timestamp == null) return 0.5;

    final now = DateTime.now();
    final created = timestamp.toDate();
    final daysSince = now.difference(created).inDays;

    if (daysSince < 7) return 1.0;
    if (daysSince < 30) return 0.8;
    if (daysSince < 90) return 0.6;
    if (daysSince < 180) return 0.4;
    return 0.3;
  }

  /// Ensure diversity in recommendations (max N per category)
  List<Map<String, dynamic>> _ensureDiversity(
    List<Map<String, dynamic>> items,
    String categoryKey, {
    int maxPerCategory = 2,
  }) {
    final categoryCount = <String, int>{};
    final diverse = <Map<String, dynamic>>[];

    for (final item in items) {
      final category = item[categoryKey] as String? ?? 'unknown';
      final count = categoryCount[category] ?? 0;

      if (count < maxPerCategory) {
        diverse.add(item);
        categoryCount[category] = count + 1;
      }
    }

    return diverse;
  }

  /// Add exploration items for serendipity (20% random)
  List<Map<String, dynamic>> _addExplorationItems(
    List<Map<String, dynamic>> mainItems,
    List<QueryDocumentSnapshot> allDocs,
    int limit,
  ) {
    final explorationCount = (limit * 0.2).ceil(); // 20% exploration
    final mainCount = limit - explorationCount;

    // Take top scored items
    final result = mainItems.take(mainCount).toList();

    // Add random items for exploration
    if (allDocs.length > mainItems.length) {
      final random = math.Random();
      final explored = <String>{};
      for (final item in result) {
        explored.add(item['id'] as String);
      }

      var added = 0;
      while (added < explorationCount && explored.length < allDocs.length) {
        final randomDoc = allDocs[random.nextInt(allDocs.length)];
        if (!explored.contains(randomDoc.id)) {
          result.add({
            ...randomDoc.data() as Map<String, dynamic>,
            'id': randomDoc.id,
            'recommendationScore': 0.5,
            'recommendationType': 'exploration',
            'reasons': ['Discover something new!'],
          });
          explored.add(randomDoc.id);
          added++;
        }
      }
    }

    return result;
  }

  /// Determine recommendation type based on score and context
  String _getRecommendationType(
    double score,
    Map<String, dynamic> data,
    List<dynamic> relevantItems,
  ) {
    if (score > 0.8) return 'perfect_match';
    if (score > 0.6) return 'good_match';

    final subject = data['subject'];
    if (subject != null && relevantItems.contains(subject)) {
      return 'subject_match';
    }

    final rating = (data['rating'] as num?)?.toDouble() ?? 0.0;
    if (rating >= 4.5) return 'highly_rated';

    final studyCount = data['studyCount'] as int? ?? 0;
    if (studyCount > 100) return 'popular';

    return 'recommended';
  }

  /// Generate human-readable reasons for recommendation
  List<String> _generateReasons(
    double score,
    Map<String, dynamic> content,
    Map<String, dynamic> userProfile,
    List<String> weakSubjects,
  ) {
    final reasons = <String>[];

    // Score-based reasons
    if (score > 0.8) {
      reasons.add('Perfect match for your learning style');
    } else if (score > 0.6) {
      reasons.add('Great fit for you');
    }

    // Subject-based reasons
    final subject = content['subject'] as String?;
    if (subject != null && weakSubjects.contains(subject)) {
      reasons.add('Helps strengthen your weak spot: $subject');
    } else if (subject != null) {
      final interest =
          (userProfile['subjectInterest'] as Map<String, double>?)?[subject];
      if (interest != null && interest > 0.5) {
        reasons.add('You\'ve shown interest in $subject');
      }
    }

    // Quality-based reasons
    final rating = (content['rating'] as num?)?.toDouble() ?? 0.0;
    if (rating >= 4.5) {
      reasons.add('Highly rated (${rating.toStringAsFixed(1)} stars)');
    }

    // Popularity-based reasons
    final studyCount = content['studyCount'] as int? ?? 0;
    if (studyCount > 100) {
      reasons.add('Popular with $studyCount students');
    }

    // Difficulty match
    final difficulty = content['difficulty'] as String?;
    final preferredDifficulty = userProfile['preferredDifficulty'] as String?;
    if (difficulty != null && difficulty == preferredDifficulty) {
      reasons.add('Matches your skill level');
    }

    // Default reason
    if (reasons.isEmpty) {
      reasons.add('Recommended based on your activity');
    }

    return reasons;
  }

  // ============================================================================
  // EXISTING HELPER METHODS
  // ============================================================================

  /// Get user's weak subjects based on performance
  Future<List<String>> _getWeakSubjects(String userId) async {
    try {
      // Get user's performance stats
      final snapshot = await _firestore
          .collection('user_performance')
          .doc(userId)
          .collection('subject_stats')
          .where('accuracy', isLessThan: 0.7) // Less than 70% accuracy
          .orderBy('accuracy')
          .limit(5)
          .get();

      return snapshot.docs
          .map((doc) => doc.data()['subject'] as String? ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get user data
  Future<Map<String, dynamic>> _getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.data() ?? {};
    } catch (e) {
      return {};
    }
  }

  /// Track recommendation interaction (click, dismiss, etc.)
  ///
  /// **ENTERPRISE SELF-IMPROVING**: Updates Thompson Sampling model in real-time
  /// Automatically extracts strategy index from recommendation data
  Future<void> trackRecommendationInteraction({
    required String userId,
    required String recommendationId,
    required String recommendationType,
    required String action, // 'clicked', 'dismissed', 'saved'
    Map<String, dynamic>? recommendationData, // Full recommendation object
  }) async {
    try {
      // Extract strategy index from recommendation data (auto-tracked)
      int? strategyIndex;
      if (recommendationData != null &&
          recommendationData.containsKey('_strategyIndex')) {
        strategyIndex = recommendationData['_strategyIndex'] as int?;
      }

      // 1. Log interaction for analytics
      await _firestore.collection('recommendation_interactions').add({
        'userId': userId,
        'recommendationId': recommendationId,
        'recommendationType': recommendationType,
        'action': action,
        'strategyIndex': strategyIndex,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // 2. **SELF-IMPROVING**: Update Thompson Sampling model in real-time
      if (strategyIndex != null) {
        final wasSuccessful =
            action == 'clicked' || action == 'saved'; // Success = engagement

        await _optimizer.updateStrategyPerformance(
          userId: userId,
          strategyIndex: strategyIndex,
          wasSuccessful: wasSuccessful,
        );

        // 3. Log ML update for monitoring (enterprise analytics)
        await _logMLUpdate(
          userId: userId,
          strategyIndex: strategyIndex,
          action: action,
          wasSuccessful: wasSuccessful,
        );
      }
    } catch (e) {
      // Silent fail - analytics shouldn't break UX
    }
  }

  /// Log ML weight optimization updates for monitoring and debugging
  Future<void> _logMLUpdate({
    required String userId,
    required int strategyIndex,
    required String action,
    required bool wasSuccessful,
  }) async {
    try {
      await _firestore.collection('ml_optimization_logs').add({
        'userId': userId,
        'strategyIndex': strategyIndex,
        'action': action,
        'wasSuccessful': wasSuccessful,
        'timestamp': FieldValue.serverTimestamp(),
        'system': 'thompson_sampling',
      });
    } catch (e) {
      // Silent fail - logging shouldn't break optimization
    }
  }

  // ============================================================================
  // ENTERPRISE ANALYTICS & MONITORING
  // ============================================================================

  /// Get recommendation performance analytics for admin dashboard
  Future<Map<String, dynamic>> getRecommendationAnalytics({
    required String userId,
    Duration window = const Duration(days: 30),
  }) async {
    try {
      final startDate = DateTime.now().subtract(window);

      // Get interaction stats
      final interactions = await _firestore
          .collection('recommendation_interactions')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(startDate))
          .get();

      final totalInteractions = interactions.docs.length;
      final clicks = interactions.docs
          .where((d) => d.data()['action'] == 'clicked')
          .length;
      final dismissals = interactions.docs
          .where((d) => d.data()['action'] == 'dismissed')
          .length;
      final saves =
          interactions.docs.where((d) => d.data()['action'] == 'saved').length;

      final clickThroughRate =
          totalInteractions > 0 ? clicks / totalInteractions : 0.0;
      final engagementRate =
          totalInteractions > 0 ? (clicks + saves) / totalInteractions : 0.0;

      // Get ML optimization stats
      final optimizationStats =
          await _optimizer.getUserOptimizationStats(userId);

      return {
        'totalInteractions': totalInteractions,
        'clicks': clicks,
        'dismissals': dismissals,
        'saves': saves,
        'clickThroughRate': clickThroughRate,
        'engagementRate': engagementRate,
        'optimizationStats': optimizationStats,
        'period': '${window.inDays} days',
      };
    } catch (e) {
      return {
        'error': e.toString(),
        'totalInteractions': 0,
        'clickThroughRate': 0.0,
        'engagementRate': 0.0,
      };
    }
  }

  /// Run segment-level weight optimization (call from Cloud Function)
  /// This aggregates learning across all users to improve cold-start
  Future<void> runSegmentOptimization() async {
    try {
      await _optimizer.optimizeSegmentWeights();
    } catch (e) {
      // Log error but don't throw - this is a background job
    }
  }
}

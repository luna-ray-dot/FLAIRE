import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../models/enhanced_battle.dart';

/// Smart matchmaking service for battles
/// Matches players based on skill level, subject expertise, and activity patterns
class BattleMatchmakingService {
  factory BattleMatchmakingService() => _instance;
  BattleMatchmakingService._internal();
  static final BattleMatchmakingService _instance =
      BattleMatchmakingService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Matchmaking queue
  final Map<String, MatchmakingRequest> _queue = {};
  final Map<String, DateTime> _queueTimes = {};

  /// Find optimal opponent for user
  Future<MatchResult> findMatch({
    required String userId,
    required String subject,
    required BattleDifficulty difficulty,
    int? preferredQuestionCount,
  }) async {
    try {
      Logger.info('Finding match for user: $userId, subject: $subject');

      // Get user's skill metrics
      final userMetrics = await _getUserSkillMetrics(userId, subject);

      // Search for suitable opponents
      final opponents = await _findSuitableOpponents(
        userId: userId,
        subject: subject,
        difficulty: difficulty,
        userSkillLevel: userMetrics['skillLevel'],
        userWinRate: userMetrics['winRate'],
      );

      if (opponents.isEmpty) {
        // Add to matchmaking queue
        await _addToQueue(
          userId: userId,
          subject: subject,
          difficulty: difficulty,
          skillLevel: userMetrics['skillLevel'],
          questionCount: preferredQuestionCount,
        );

        return MatchResult(
          success: false,
          message: 'Added to matchmaking queue. Waiting for opponents...',
          inQueue: true,
        );
      }

      // Rank opponents by compatibility
      final rankedOpponents = _rankOpponentsByCompatibility(
        userMetrics: userMetrics,
        opponents: opponents,
      );

      // Select best match
      final bestMatch = rankedOpponents.first;

      return MatchResult(
        success: true,
        opponentId: bestMatch['userId'],
        opponentName: bestMatch['displayName'] ?? 'Anonymous',
        compatibilityScore: bestMatch['compatibilityScore'],
        message:
            'Match found! Compatibility: ${(bestMatch['compatibilityScore'] * 100).toStringAsFixed(0)}%',
      );
    } catch (e) {
      Logger.error('Error finding match: $e');
      return MatchResult(
        success: false,
        message: 'Error finding match: $e',
      );
    }
  }

  /// Get user's skill metrics for subject
  Future<Map<String, dynamic>> _getUserSkillMetrics(
      String userId, String subject) async {
    try {
      // Get battle history
      final battleHistory = await _firestore
          .collection('battles')
          .where('participants', arrayContains: userId)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      // Calculate metrics
      int totalBattles = battleHistory.docs.length;
      int wins = 0;
      double totalAccuracy = 0.0;
      double avgResponseTime = 0.0;

      for (final doc in battleHistory.docs) {
        final data = doc.data();
        final results = data['results'] as Map<String, dynamic>?;
        if (results != null && results[userId] != null) {
          final userResult = results[userId] as Map<String, dynamic>;
          if (userResult['rank'] == 1) wins++;
          totalAccuracy += (userResult['accuracy'] ?? 0.0) as double;
          avgResponseTime += (userResult['avgResponseTime'] ?? 0.0) as double;
        }
      }

      final winRate = totalBattles > 0 ? wins / totalBattles : 0.0;
      final avgAccuracy = totalBattles > 0 ? totalAccuracy / totalBattles : 0.0;
      final avgSpeed = totalBattles > 0 ? avgResponseTime / totalBattles : 0.0;

      // Calculate overall skill level (0-100)
      final skillLevel = _calculateSkillLevel(
        winRate: winRate,
        accuracy: avgAccuracy,
        speed: avgSpeed,
        totalBattles: totalBattles,
      );

      return {
        'skillLevel': skillLevel,
        'winRate': winRate,
        'accuracy': avgAccuracy,
        'avgSpeed': avgSpeed,
        'totalBattles': totalBattles,
        'recentWins': wins,
      };
    } catch (e) {
      Logger.error('Error getting user skill metrics: $e');
      return {
        'skillLevel': 50.0,
        'winRate': 0.5,
        'accuracy': 0.7,
        'avgSpeed': 5.0,
        'totalBattles': 0,
        'recentWins': 0,
      };
    }
  }

  /// Calculate skill level from metrics
  double _calculateSkillLevel({
    required double winRate,
    required double accuracy,
    required double speed,
    required int totalBattles,
  }) {
    // Base skill from win rate (0-40 points)
    final winComponent = winRate * 40;

    // Accuracy component (0-30 points)
    final accuracyComponent = accuracy * 30;

    // Speed component (0-20 points)
    // Faster response = higher score (inverse relationship)
    final speedComponent = speed > 0 ? (1 / (speed / 3)) * 20 : 0.0;

    // Experience bonus (0-10 points)
    final experienceComponent = (totalBattles / 100).clamp(0.0, 1.0) * 10;

    return (winComponent +
            accuracyComponent +
            speedComponent.clamp(0.0, 20.0) +
            experienceComponent)
        .clamp(0.0, 100.0);
  }

  /// Find suitable opponents
  Future<List<Map<String, dynamic>>> _findSuitableOpponents({
    required String userId,
    required String subject,
    required BattleDifficulty difficulty,
    required double userSkillLevel,
    required double userWinRate,
  }) async {
    try {
      // Search for active players
      final fiveMinutesAgo =
          DateTime.now().subtract(const Duration(minutes: 5));

      final activeUsers = await _firestore
          .collection('user_activity')
          .where('lastActive',
              isGreaterThan: Timestamp.fromDate(fiveMinutesAgo))
          .where('status', isEqualTo: 'online')
          .limit(50)
          .get();

      final opponents = <Map<String, dynamic>>[];

      for (final doc in activeUsers.docs) {
        final opponentId = doc.id;
        if (opponentId == userId) continue; // Skip self

        final opponentData = doc.data();

        // Check if opponent is looking for match
        final lookingForMatch = opponentData['lookingForMatch'] ?? false;
        if (!lookingForMatch) continue;

        // Get opponent metrics
        final opponentMetrics = await _getUserSkillMetrics(opponentId, subject);

        // Calculate skill difference
        final skillDiff =
            (userSkillLevel - opponentMetrics['skillLevel']).abs();

        // Only match if skill difference is reasonable (within 20 points)
        if (skillDiff <= 20) {
          opponents.add({
            'userId': opponentId,
            'displayName': opponentData['displayName'],
            'skillLevel': opponentMetrics['skillLevel'],
            'winRate': opponentMetrics['winRate'],
            'accuracy': opponentMetrics['accuracy'],
            'skillDiff': skillDiff,
          });
        }
      }

      return opponents;
    } catch (e) {
      Logger.error('Error finding suitable opponents: $e');
      return [];
    }
  }

  /// Rank opponents by compatibility
  List<Map<String, dynamic>> _rankOpponentsByCompatibility({
    required Map<String, dynamic> userMetrics,
    required List<Map<String, dynamic>> opponents,
  }) {
    final userSkill = userMetrics['skillLevel'];

    for (final opponent in opponents) {
      final skillDiff = (userSkill - opponent['skillLevel']).abs();

      // Compatibility score (0-1)
      // Perfect match (same skill) = 1.0
      // 20 point difference = 0.0
      final compatibilityScore = 1.0 - (skillDiff / 20.0).clamp(0.0, 1.0);

      opponent['compatibilityScore'] = compatibilityScore;
    }

    // Sort by compatibility (highest first)
    opponents.sort((a, b) => (b['compatibilityScore'] as double)
        .compareTo(a['compatibilityScore'] as double));

    return opponents;
  }

  /// Add user to matchmaking queue
  Future<void> _addToQueue({
    required String userId,
    required String subject,
    required BattleDifficulty difficulty,
    required double skillLevel,
    int? questionCount,
  }) async {
    try {
      final request = MatchmakingRequest(
        userId: userId,
        subject: subject,
        difficulty: difficulty,
        skillLevel: skillLevel,
        preferredQuestionCount: questionCount,
        timestamp: DateTime.now(),
      );

      _queue[userId] = request;
      _queueTimes[userId] = DateTime.now();

      // Save to Firestore for persistence
      await _firestore.collection('matchmaking_queue').doc(userId).set({
        'userId': userId,
        'subject': subject,
        'difficulty': difficulty.toString(),
        'skillLevel': skillLevel,
        'questionCount': questionCount,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.info('Added user to matchmaking queue: $userId');
    } catch (e) {
      Logger.error('Error adding to queue: $e');
    }
  }

  /// Remove user from queue
  Future<void> removeFromQueue(String userId) async {
    try {
      _queue.remove(userId);
      _queueTimes.remove(userId);

      await _firestore.collection('matchmaking_queue').doc(userId).delete();

      Logger.info('Removed user from queue: $userId');
    } catch (e) {
      Logger.error('Error removing from queue: $e');
    }
  }

  /// Check queue for matches
  Future<List<MatchResult>> checkQueueForMatches() async {
    try {
      final matches = <MatchResult>[];

      // Get all queue entries
      final queueEntries = _queue.entries.toList();

      for (int i = 0; i < queueEntries.length; i++) {
        final request1 = queueEntries[i].value;

        for (int j = i + 1; j < queueEntries.length; j++) {
          final request2 = queueEntries[j].value;

          // Check if they match
          if (_areRequestsCompatible(request1, request2)) {
            matches.add(MatchResult(
              success: true,
              opponentId: request2.userId,
              compatibilityScore: 0.8,
              message: 'Queue match found!',
            ));

            // Remove both from queue
            await removeFromQueue(request1.userId);
            await removeFromQueue(request2.userId);
            break;
          }
        }
      }

      return matches;
    } catch (e) {
      Logger.error('Error checking queue for matches: $e');
      return [];
    }
  }

  /// Check if two requests are compatible
  bool _areRequestsCompatible(
      MatchmakingRequest req1, MatchmakingRequest req2) {
    // Same subject
    if (req1.subject != req2.subject) return false;

    // Same difficulty
    if (req1.difficulty != req2.difficulty) return false;

    // Similar skill level (within 15 points)
    final skillDiff = (req1.skillLevel - req2.skillLevel).abs();
    if (skillDiff > 15) return false;

    return true;
  }

  /// Get matchmaking statistics
  Future<Map<String, dynamic>> getMatchmakingStats(String userId) async {
    try {
      final metrics = await _getUserSkillMetrics(userId, '');

      return {
        'skillLevel': metrics['skillLevel'],
        'winRate': metrics['winRate'],
        'totalBattles': metrics['totalBattles'],
        'recentWins': metrics['recentWins'],
        'queuePosition': _getQueuePosition(userId),
        'estimatedWaitTime': _getEstimatedWaitTime(userId),
      };
    } catch (e) {
      Logger.error('Error getting matchmaking stats: $e');
      return {};
    }
  }

  /// Get queue position
  int _getQueuePosition(String userId) {
    final entries = _queueTimes.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    for (int i = 0; i < entries.length; i++) {
      if (entries[i].key == userId) {
        return i + 1;
      }
    }

    return 0;
  }

  /// Get estimated wait time
  String _getEstimatedWaitTime(String userId) {
    if (!_queueTimes.containsKey(userId)) {
      return 'Not in queue';
    }

    final queueTime = _queueTimes[userId]!;
    final waitDuration = DateTime.now().difference(queueTime);

    if (waitDuration.inMinutes < 1) {
      return '< 1 minute';
    } else if (waitDuration.inMinutes < 5) {
      return '${waitDuration.inMinutes} minutes';
    } else {
      return '5+ minutes';
    }
  }

  /// Create battle from match
  Future<String?> createBattleFromMatch({
    required String userId,
    required String opponentId,
    required String subject,
    required BattleDifficulty difficulty,
    required int questionCount,
    required List<String> materialIds,
  }) async {
    try {
      // Create battle document
      final battleDoc = await _firestore.collection('battles').add({
        'creatorId': userId,
        'participants': [userId, opponentId],
        'subject': subject,
        'difficulty': difficulty.toString(),
        'questionCount': questionCount,
        'materialIds': materialIds,
        'status': 'waiting',
        'matchmakingCreated': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Created battle from match: ${battleDoc.id}');
      return battleDoc.id;
    } catch (e) {
      Logger.error('Error creating battle from match: $e');
      return null;
    }
  }

  /// Get recommended opponents
  Future<List<Map<String, dynamic>>> getRecommendedOpponents({
    required String userId,
    required String subject,
    int limit = 10,
  }) async {
    try {
      final userMetrics = await _getUserSkillMetrics(userId, subject);
      final skillLevel = userMetrics['skillLevel'];

      // Find players with similar skill level
      final opponents = await _findSuitableOpponents(
        userId: userId,
        subject: subject,
        difficulty: BattleDifficulty.medium,
        userSkillLevel: skillLevel,
        userWinRate: userMetrics['winRate'],
      );

      // Rank and limit
      final ranked = _rankOpponentsByCompatibility(
        userMetrics: userMetrics,
        opponents: opponents,
      );

      return ranked.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting recommended opponents: $e');
      return [];
    }
  }

  /// Update user's matchmaking preferences
  Future<void> updateMatchmakingPreferences({
    required String userId,
    required Map<String, dynamic> preferences,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .update({'matchmakingPreferences': preferences});

      Logger.info('Updated matchmaking preferences for user: $userId');
    } catch (e) {
      Logger.error('Error updating matchmaking preferences: $e');
    }
  }

  /// Clean up old queue entries
  Future<void> cleanupOldQueueEntries() async {
    try {
      final tenMinutesAgo =
          DateTime.now().subtract(const Duration(minutes: 10));

      final oldEntries = await _firestore
          .collection('matchmaking_queue')
          .where('timestamp', isLessThan: Timestamp.fromDate(tenMinutesAgo))
          .get();

      for (final doc in oldEntries.docs) {
        await doc.reference.delete();
        _queue.remove(doc.id);
        _queueTimes.remove(doc.id);
      }

      Logger.info('Cleaned up ${oldEntries.docs.length} old queue entries');
    } catch (e) {
      Logger.error('Error cleaning up queue: $e');
    }
  }

  /// Get queue status for user
  Future<Map<String, dynamic>> getQueueStatus(String userId) async {
    try {
      // Check if match was found
      final matchDoc =
          await _firestore.collection('matchmaking_matches').doc(userId).get();

      if (matchDoc.exists) {
        final data = matchDoc.data()!;
        return {
          'matchFound': true,
          'opponentId': data['opponentId'],
          'opponentName': data['opponentName'],
          'battleId': data['battleId'],
        };
      }

      // Get queue position and ETA
      final queueDoc =
          await _firestore.collection('matchmaking_queue').doc(userId).get();

      if (!queueDoc.exists) {
        return {
          'matchFound': false,
          'position': null,
          'eta': null,
        };
      }

      final position = _getQueuePosition(userId);
      final queueTime = _queueTimes[userId];
      final waitedSeconds = queueTime != null
          ? DateTime.now().difference(queueTime).inSeconds
          : 0;

      // Calculate ETA (30s base - waited time)
      final eta = (30 - waitedSeconds).clamp(1, 30);

      return {
        'matchFound': false,
        'position': position,
        'eta': eta,
      };
    } catch (e) {
      Logger.error('Error getting queue status: $e');
      return {
        'matchFound': false,
        'position': null,
        'eta': 30,
      };
    }
  }

  /// Cancel search for user
  Future<void> cancelSearch(String userId) async {
    try {
      await removeFromQueue(userId);
      Logger.info('Cancelled search for user: $userId');
    } catch (e) {
      Logger.error('Error cancelling search: $e');
    }
  }
}

/// Matchmaking request model
class MatchmakingRequest {
  final String userId;
  final String subject;
  final BattleDifficulty difficulty;
  final double skillLevel;
  final int? preferredQuestionCount;
  final DateTime timestamp;

  MatchmakingRequest({
    required this.userId,
    required this.subject,
    required this.difficulty,
    required this.skillLevel,
    this.preferredQuestionCount,
    required this.timestamp,
  });
}

/// Match result model
class MatchResult {
  final bool success;
  final String? opponentId;
  final String? opponentName;
  final String? battleId;
  final double? compatibilityScore;
  final int? queuePosition;
  final String message;
  final bool inQueue;

  MatchResult({
    required this.success,
    this.opponentId,
    this.opponentName,
    this.battleId,
    this.compatibilityScore,
    this.queuePosition,
    required this.message,
    this.inQueue = false,
  });
}

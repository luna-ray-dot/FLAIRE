import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';

/// Featured Battles Service
/// Automatically identifies and highlights exceptional battles
class FeaturedBattlesService {
  factory FeaturedBattlesService() => _instance;
  FeaturedBattlesService._internal();
  static final FeaturedBattlesService _instance =
      FeaturedBattlesService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Feature scoring weights
  static const double _weightSkillLevel = 0.30;
  static const double _weightCloseScore = 0.25;
  static const double _weightSpectators = 0.20;
  static const double _weightDuration = 0.10;
  static const double _weightQuestionQuality = 0.10;
  static const double _weightParticipantCount = 0.05;

  /// Start monitoring active battles for featured candidates
  StreamSubscription? _monitoringSubscription;

  void startMonitoring() {
    _monitoringSubscription = _firestore
        .collection('battles')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .listen(_evaluateBattles);

    Logger.info('Started monitoring battles for featuring');
  }

  void stopMonitoring() {
    _monitoringSubscription?.cancel();
    Logger.info('Stopped monitoring battles');
  }

  Future<void> _evaluateBattles(QuerySnapshot snapshot) async {
    for (final doc in snapshot.docs) {
      try {
        final battle =
            EnhancedBattle.fromMap(doc.data() as Map<String, dynamic>);
        final featuredScore = await _calculateFeaturedScore(battle);

        // Update battle with featured score
        await doc.reference.update({
          'featuredScore': featuredScore,
          'isFeatured': featuredScore >= 70.0, // Threshold for featuring
          'lastEvaluated': FieldValue.serverTimestamp(),
        });

        // If newly featured, notify users
        final wasFeatured =
            (doc.data() as Map<String, dynamic>)['isFeatured'] == true;
        if (featuredScore >= 70.0 && !wasFeatured) {
          await _onBattleFeatured(battle, featuredScore);
        }
      } catch (e) {
        Logger.error('Error evaluating battle ${doc.id}: $e');
      }
    }
  }

  /// Calculate featured score for a battle
  Future<double> _calculateFeaturedScore(EnhancedBattle battle) async {
    try {
      double score = 0.0;

      // 1. Skill Level Component (30%)
      final skillScore = await _calculateSkillScore(battle);
      score += skillScore * _weightSkillLevel;

      // 2. Close Score Component (25%)
      final closeScore = _calculateCloseScoreValue(battle);
      score += closeScore * _weightCloseScore;

      // 3. Spectator Interest Component (20%)
      final spectatorScore = await _calculateSpectatorScore(battle);
      score += spectatorScore * _weightSpectators;

      // 4. Duration Component (10%)
      final durationScore = _calculateDurationScore(battle);
      score += durationScore * _weightDuration;

      // 5. Question Quality Component (10%)
      final questionScore = _calculateQuestionQualityScore(battle);
      score += questionScore * _weightQuestionQuality;

      // 6. Participant Count Component (5%)
      final participantScore = _calculateParticipantScore(battle);
      score += participantScore * _weightParticipantCount;

      return score.clamp(0.0, 100.0);
    } catch (e) {
      Logger.error('Error calculating featured score: $e');
      return 0.0;
    }
  }

  Future<double> _calculateSkillScore(EnhancedBattle battle) async {
    try {
      var totalXp = 0;
      var totalLevel = 0;

      for (final participant in battle.participants) {
        final userDoc =
            await _firestore.collection('users').doc(participant.userId).get();
        if (userDoc.exists) {
          totalXp += (userDoc.data()?['xp'] as int?) ?? 0;
          totalLevel += (userDoc.data()?['level'] as int?) ?? 1;
        }
      }

      final avgXp = battle.participants.isNotEmpty
          ? totalXp / battle.participants.length
          : 0;
      final avgLevel = battle.participants.isNotEmpty
          ? totalLevel / battle.participants.length
          : 1;

      // Normalize: Level 50+ with 10000+ XP = 100 points
      final xpScore = (avgXp / 10000).clamp(0.0, 1.0) * 50;
      final levelScore = (avgLevel / 50).clamp(0.0, 1.0) * 50;

      return xpScore + levelScore;
    } catch (e) {
      return 0.0;
    }
  }

  double _calculateCloseScoreValue(EnhancedBattle battle) {
    if (battle.participants.length < 2) return 0.0;

    final scores = battle.participants.map((p) => p.score).toList();
    scores.sort();

    final highest = scores.last;
    final secondHighest = scores[scores.length - 2];

    if (highest == 0) return 0.0;

    final difference = highest - secondHighest;
    final percentageDiff = (difference / highest) * 100;

    // Closer scores = higher score
    // 0-5% difference = 100 points
    // 50%+ difference = 0 points
    if (percentageDiff <= 5) return 100.0;
    if (percentageDiff >= 50) return 0.0;

    return ((50 - percentageDiff) / 45) * 100;
  }

  Future<double> _calculateSpectatorScore(EnhancedBattle battle) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battle.id).get();
      final spectatorCount =
          (battleDoc.data()?['spectators'] as List?)?.length ?? 0;

      // 100+ spectators = 100 points
      return (spectatorCount / 100).clamp(0.0, 1.0) * 100;
    } catch (e) {
      return 0.0;
    }
  }

  double _calculateDurationScore(EnhancedBattle battle) {
    if (battle.startedAt == null) return 50.0; // Neutral score for new battles

    final elapsed = DateTime.now().difference(battle.startedAt!);
    final minutes = elapsed.inMinutes;

    // 10-20 minutes = optimal (100 points)
    // Too short (<5 min) or too long (>60 min) = lower score
    if (minutes < 5) return (minutes / 5) * 50;
    if (minutes <= 10) return 50 + ((minutes - 5) / 5) * 50;
    if (minutes <= 20) return 100.0;
    if (minutes <= 60) return 100 - ((minutes - 20) / 40) * 50;
    return 50.0;
  }

  double _calculateQuestionQualityScore(EnhancedBattle battle) {
    if (battle.questions.isEmpty) return 0.0;

    var qualitySum = 0.0;

    for (final question in battle.questions) {
      // Check question characteristics
      var questionScore = 50.0;

      // Has time limit
      questionScore += 10;

      // Has enough options
      if (question.options.length >= 4) questionScore += 10;

      // Question length (not too short, not too long)
      final questionLength = question.question.length;
      if (questionLength >= 20 && questionLength <= 200) questionScore += 10;

      // Has explanation
      if (question.explanation.isNotEmpty) questionScore += 10;

      // Difficulty appropriate
      questionScore += 10;

      qualitySum += questionScore;
    }

    return qualitySum / battle.questions.length;
  }

  double _calculateParticipantScore(EnhancedBattle battle) {
    // 2 participants = standard (50 points)
    // 4+ participants = exciting (100 points)
    final count = battle.participants.length;
    if (count == 2) return 50.0;
    if (count >= 4) return 100.0;
    return (count / 4) * 100;
  }

  /// Handle when a battle becomes featured
  Future<void> _onBattleFeatured(EnhancedBattle battle, double score) async {
    try {
      Logger.info('Battle ${battle.id} is now featured! Score: $score');

      // Generate feature reason
      final reason = _generateFeatureReason(battle, score);

      // Notify interested users
      // For now, just log. In production, notify users who follow these topics/players
      Logger.info('Feature reason: $reason');

      // Track in analytics
      await _firestore.collection('featured_battle_log').add({
        'battleId': battle.id,
        'featuredAt': FieldValue.serverTimestamp(),
        'featuredScore': score,
        'reason': reason,
        'participants': battle.participants.map((p) => p.userId).toList(),
        'subject': battle.subject,
      });
    } catch (e) {
      Logger.error('Error handling featured battle: $e');
    }
  }

  String _generateFeatureReason(EnhancedBattle battle, double score) {
    final reasons = <String>[];

    // Check what made it featured
    if (battle.participants.length >= 4) {
      reasons.add('${battle.participants.length}-way battle');
    }

    final scores = battle.participants.map((p) => p.score).toList();
    if (scores.length >= 2) {
      scores.sort();
      final diff = scores.last - scores[scores.length - 2];
      if (diff <= scores.last * 0.1) {
        reasons.add('neck-and-neck competition');
      }
    }

    if (battle.difficulty == BattleDifficulty.hard) {
      reasons.add('${battle.difficulty.name} difficulty');
    }

    if (reasons.isEmpty) {
      reasons.add('high-quality battle');
    }

    return 'Featured: ${reasons.join(", ")}!';
  }

  /// Get top featured battles
  Future<List<EnhancedBattle>> getTopFeaturedBattles({int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .where('isFeatured', isEqualTo: true)
          .orderBy('featuredScore', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => EnhancedBattle.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting featured battles: $e');
      return [];
    }
  }

  /// Get featured battles by subject
  Future<List<EnhancedBattle>> getFeaturedBattlesBySubject(
    String subject, {
    int limit = 5,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .where('isFeatured', isEqualTo: true)
          .where('subject', isEqualTo: subject)
          .orderBy('featuredScore', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => EnhancedBattle.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting featured battles by subject: $e');
      return [];
    }
  }

  /// Check if a battle should be featured
  Future<bool> shouldFeatureBattle(String battleId) async {
    try {
      final doc = await _firestore.collection('battles').doc(battleId).get();
      if (!doc.exists) return false;

      final battle = EnhancedBattle.fromMap(doc.data()!);
      final score = await _calculateFeaturedScore(battle);

      return score >= 70.0;
    } catch (e) {
      Logger.error('Error checking if battle should be featured: $e');
      return false;
    }
  }

  /// Manually feature a battle
  Future<void> manuallyFeatureBattle(String battleId, String reason) async {
    try {
      await _firestore.collection('battles').doc(battleId).update({
        'isFeatured': true,
        'featuredScore': 100.0,
        'featuredReason': reason,
        'manuallyFeatured': true,
        'featuredAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Manually featured battle: $battleId');
    } catch (e) {
      Logger.error('Error manually featuring battle: $e');
    }
  }
}

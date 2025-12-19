import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';

/// Live Battle Feed Service
/// Provides real-time access to active battles with filtering and discovery features
class LiveBattleFeedService {
  factory LiveBattleFeedService() => _instance;
  LiveBattleFeedService._internal();
  static final LiveBattleFeedService _instance =
      LiveBattleFeedService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get all active battles with optional filters
  /// 🔒 Private battles are automatically excluded from public feed
  Stream<List<BattleFeedItem>> getActiveBattles({
    BattleFeedFilter filter = BattleFeedFilter.all,
    String? subject,
    String? difficulty,
    int limit = 50,
  }) {
    try {
      Query query = _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .orderBy('startedAt', descending: true)
          .limit(limit);

      // Apply subject filter
      if (subject != null && subject.isNotEmpty) {
        query = query.where('subject', isEqualTo: subject);
      }

      // Apply difficulty filter
      if (difficulty != null && difficulty.isNotEmpty) {
        query = query.where('difficulty', isEqualTo: difficulty);
      }

      return query.snapshots().asyncMap((snapshot) async {
        final battles = <BattleFeedItem>[];

        for (final doc in snapshot.docs) {
          try {
            final data = doc.data() as Map<String, dynamic>;
            final battle = EnhancedBattle.fromMap(data);

            // 🔒 PRIVACY: Block private battles from spectator feed (unless whitelisted)
            if (battle.access == BattleAccess.private) {
              // Check if current user is whitelisted
              final userId = _auth.currentUser?.uid;
              final allowedSpectators =
                  List<String>.from(data['allowedSpectators'] ?? []);

              if (userId == null || !allowedSpectators.contains(userId)) {
                Logger.info(
                    'Blocking private battle ${battle.id} from spectator feed');
                continue;
              }
              // User is whitelisted, show the battle
              Logger.info(
                  '✅ Showing whitelisted private battle ${battle.id} to user $userId');
            }

            // Apply friend filter if needed
            if (filter == BattleFeedFilter.friendsOnly) {
              final hasFriend = await _containsFriend(battle);
              if (!hasFriend) continue;
            }

            final feedItem = BattleFeedItem(
              battle: battle,
              spectatorCount: _getSpectatorCount(data),
              isFeatured: await _isFeatured(battle),
              isFollowing: await _isFollowing(battle),
            );

            battles.add(feedItem);
          } catch (e) {
            Logger.error('Error parsing battle feed item: $e');
          }
        }

        // Sort by priority (featured first, then by spectators, then by start time)
        battles.sort((a, b) {
          if (a.isFeatured != b.isFeatured) {
            return a.isFeatured ? -1 : 1;
          }
          if (a.spectatorCount != b.spectatorCount) {
            return b.spectatorCount.compareTo(a.spectatorCount);
          }
          return b.battle.startedAt
                  ?.compareTo(a.battle.startedAt ?? DateTime.now()) ??
              0;
        });

        return battles;
      });
    } catch (e) {
      Logger.error('Error getting active battles: $e');
      return Stream.value([]);
    }
  }

  /// Get featured battles (high-quality, exciting battles)
  /// 🔒 Private battles are automatically excluded
  Stream<List<BattleFeedItem>> getFeaturedBattles({int limit = 10}) {
    try {
      return _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .where('isFeatured', isEqualTo: true)
          .orderBy('featuredScore', descending: true)
          .limit(limit)
          .snapshots()
          .asyncMap((snapshot) async {
        final battles = <BattleFeedItem>[];

        for (final doc in snapshot.docs) {
          try {
            final data = doc.data();
            final battle = EnhancedBattle.fromMap(data);

            // 🔒 PRIVACY: Block private battles from featured feed (unless whitelisted)
            if (battle.access == BattleAccess.private) {
              final userId = _auth.currentUser?.uid;
              final allowedSpectators =
                  List<String>.from(data['allowedSpectators'] ?? []);

              if (userId == null || !allowedSpectators.contains(userId)) {
                Logger.info(
                    'Blocking private battle ${battle.id} from featured feed');
                continue;
              }
            }

            final feedItem = BattleFeedItem(
              battle: battle,
              spectatorCount: _getSpectatorCount(data),
              isFeatured: true,
              isFollowing: await _isFollowing(battle),
            );

            battles.add(feedItem);
          } catch (e) {
            Logger.error('Error parsing featured battle: $e');
          }
        }

        return battles;
      });
    } catch (e) {
      Logger.error('Error getting featured battles: $e');
      return Stream.value([]);
    }
  }

  /// Get battles involving friends
  Stream<List<BattleFeedItem>> getFriendBattles({int limit = 20}) async* {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        yield [];
        return;
      }

      // Get user's friends
      final friendsDoc =
          await _firestore.collection('friendships').doc(userId).get();
      final friendIds =
          List<String>.from(friendsDoc.data()?['friendIds'] ?? []);

      if (friendIds.isEmpty) {
        yield [];
        return;
      }

      // Query battles with friends as participants
      // Note: Firestore limits 'array-contains-any' to 10 items
      final batchSize = 10;
      final allBattles = <BattleFeedItem>[];

      for (var i = 0; i < friendIds.length; i += batchSize) {
        final batch = friendIds.skip(i).take(batchSize).toList();

        final snapshot = await _firestore
            .collection('battles')
            .where('status', isEqualTo: 'active')
            .where('participantIds', arrayContainsAny: batch)
            .orderBy('startedAt', descending: true)
            .limit(limit)
            .get();

        for (final doc in snapshot.docs) {
          try {
            final data = doc.data();
            final battle = EnhancedBattle.fromMap(data);

            // 🔒 PRIVACY: Block private battles from friend feed (unless whitelisted)
            // (Friends can still see friendsOnly battles)
            if (battle.access == BattleAccess.private) {
              final allowedSpectators =
                  List<String>.from(data['allowedSpectators'] ?? []);

              if (!allowedSpectators.contains(userId)) {
                Logger.info(
                    'Blocking private battle ${battle.id} from friend feed');
                continue;
              }
            }

            final feedItem = BattleFeedItem(
              battle: battle,
              spectatorCount: _getSpectatorCount(data),
              isFeatured: await _isFeatured(battle),
              isFollowing: true, // Always true for friend battles
            );

            allBattles.add(feedItem);
          } catch (e) {
            Logger.error('Error parsing friend battle: $e');
          }
        }
      }

      // Sort by start time
      allBattles.sort((a, b) =>
          b.battle.startedAt?.compareTo(a.battle.startedAt ?? DateTime.now()) ??
          0);

      yield allBattles.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting friend battles: $e');
      yield [];
    }
  }

  /// Get trending battles (most spectators, most active chat)
  /// 🔒 Private battles are automatically excluded
  Stream<List<BattleFeedItem>> getTrendingBattles({int limit = 10}) {
    try {
      return _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .orderBy('spectatorCount', descending: true)
          .limit(limit)
          .snapshots()
          .asyncMap((snapshot) async {
        final battles = <BattleFeedItem>[];

        for (final doc in snapshot.docs) {
          try {
            final data = doc.data();
            final battle = EnhancedBattle.fromMap(data);

            // 🔒 PRIVACY: Block private battles from trending feed (unless whitelisted)
            if (battle.access == BattleAccess.private) {
              final userId = _auth.currentUser?.uid;
              final allowedSpectators =
                  List<String>.from(data['allowedSpectators'] ?? []);

              if (userId == null || !allowedSpectators.contains(userId)) {
                Logger.info(
                    'Blocking private battle ${battle.id} from trending feed');
                continue;
              }
            }

            final feedItem = BattleFeedItem(
              battle: battle,
              spectatorCount: _getSpectatorCount(data),
              isFeatured: await _isFeatured(battle),
              isFollowing: await _isFollowing(battle),
            );

            battles.add(feedItem);
          } catch (e) {
            Logger.error('Error parsing trending battle: $e');
          }
        }

        return battles;
      });
    } catch (e) {
      Logger.error('Error getting trending battles: $e');
      return Stream.value([]);
    }
  }

  /// Get battles by subject
  Stream<List<BattleFeedItem>> getBattlesBySubject(String subject,
      {int limit = 20}) {
    return getActiveBattles(subject: subject, limit: limit);
  }

  /// Get battles by difficulty
  Stream<List<BattleFeedItem>> getBattlesByDifficulty(String difficulty,
      {int limit = 20}) {
    return getActiveBattles(difficulty: difficulty, limit: limit);
  }

  /// Search battles by participant name
  Future<List<BattleFeedItem>> searchBattlesByParticipant(
      String participantName) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .where('participantNames',
              arrayContains: participantName.toLowerCase())
          .limit(20)
          .get();

      final battles = <BattleFeedItem>[];

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final battle = EnhancedBattle.fromMap(data);

          final feedItem = BattleFeedItem(
            battle: battle,
            spectatorCount: _getSpectatorCount(data),
            isFeatured: await _isFeatured(battle),
            isFollowing: await _isFollowing(battle),
          );

          battles.add(feedItem);
        } catch (e) {
          Logger.error('Error parsing searched battle: $e');
        }
      }

      return battles;
    } catch (e) {
      Logger.error('Error searching battles: $e');
      return [];
    }
  }

  /// Get battle statistics for the feed
  Future<BattleFeedStats> getBattleFeedStats() async {
    try {
      final activeBattlesSnap = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .get();

      final totalSpectators = activeBattlesSnap.docs.fold<int>(
        0,
        (total, doc) => total + _getSpectatorCount(doc.data()),
      );

      return BattleFeedStats(
        activeBattles: activeBattlesSnap.docs.length,
        totalSpectators: totalSpectators,
        featuredBattles: activeBattlesSnap.docs
            .where((doc) => doc.data()['isFeatured'] == true)
            .length,
      );
    } catch (e) {
      Logger.error('Error getting battle feed stats: $e');
      return BattleFeedStats(
          activeBattles: 0, totalSpectators: 0, featuredBattles: 0);
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  int _getSpectatorCount(Map<String, dynamic> data) {
    final spectators = data['spectators'] as List?;
    return spectators?.length ?? 0;
  }

  Future<bool> _containsFriend(EnhancedBattle battle) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final friendsDoc =
          await _firestore.collection('friendships').doc(userId).get();
      final friendIds =
          List<String>.from(friendsDoc.data()?['friendIds'] ?? []);

      return battle.participants.any((p) => friendIds.contains(p.userId));
    } catch (e) {
      return false;
    }
  }

  Future<bool> _isFeatured(EnhancedBattle battle) async {
    try {
      final doc = await _firestore.collection('battles').doc(battle.id).get();
      return doc.data()?['isFeatured'] == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _isFollowing(EnhancedBattle battle) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      return await _containsFriend(battle);
    } catch (e) {
      return false;
    }
  }
}

/// Battle Feed Item model
class BattleFeedItem {
  final EnhancedBattle battle;
  final int spectatorCount;
  final bool isFeatured;
  final bool isFollowing;

  BattleFeedItem({
    required this.battle,
    required this.spectatorCount,
    required this.isFeatured,
    required this.isFollowing,
  });

  String get battleId => battle.id;
  String get subject => battle.subject;
  String get difficulty => battle.difficulty.name;
  DateTime? get startedAt => battle.startedAt;
  int get currentQuestionIndex => battle.currentQuestionIndex;
  int get totalQuestions => battle.questions.length;

  List<BattleParticipant> get participants => battle.participants;

  String get displayTitle {
    if (participants.length == 2) {
      return '${participants[0].username} vs ${participants[1].username}';
    }
    return participants.map((p) => p.username).join(', ');
  }

  String get progressText =>
      '$currentQuestionIndex / $totalQuestions questions';

  double get progress {
    if (totalQuestions == 0) return 0.0;
    return currentQuestionIndex / totalQuestions;
  }
}

/// Battle Feed Filter enum
enum BattleFeedFilter {
  all,
  friendsOnly,
  featured,
  trending,
}

/// Battle Feed Statistics
class BattleFeedStats {
  final int activeBattles;
  final int totalSpectators;
  final int featuredBattles;

  BattleFeedStats({
    required this.activeBattles,
    required this.totalSpectators,
    required this.featuredBattles,
  });
}

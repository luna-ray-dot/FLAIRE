import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Battle Replay Service
///
/// Records and plays back battle sessions
/// Stores complete battle state for analysis and learning
class BattleReplayService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Record battle state at each turn
  Future<void> recordBattleState({
    required String battleId,
    required int turn,
    required Map<String, dynamic> gameState,
  }) async {
    try {
      await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .collection('states')
          .doc('turn_$turn')
          .set({
        'turn': turn,
        'timestamp': FieldValue.serverTimestamp(),
        'gameState': gameState,
      });
    } catch (e) {
      Logger.error('Error recording battle state: $e');
    }
  }

  /// Save complete battle replay
  Future<void> saveBattleReplay({
    required String battleId,
    required String player1Id,
    required String player2Id,
    required String winnerId,
    required int totalTurns,
    required Duration duration,
    required List<Map<String, dynamic>> questions,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore.collection('battle_replays').doc(battleId).set({
        'battleId': battleId,
        'player1Id': player1Id,
        'player2Id': player2Id,
        'winnerId': winnerId,
        'totalTurns': totalTurns,
        'duration': duration.inSeconds,
        'questions': questions,
        'createdAt': FieldValue.serverTimestamp(),
        'viewCount': 0,
        'isPublic': false,
      });

      Logger.info('Battle replay saved: $battleId');
    } catch (e) {
      Logger.error('Error saving battle replay: $e');
      rethrow;
    }
  }

  /// Get battle replay data
  Future<Map<String, dynamic>?> getBattleReplay(String battleId) async {
    try {
      final doc =
          await _firestore.collection('battle_replays').doc(battleId).get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      data['id'] = doc.id;

      // Increment view count
      await doc.reference.update({'viewCount': FieldValue.increment(1)});

      return data;
    } catch (e) {
      Logger.error('Error getting battle replay: $e');
      return null;
    }
  }

  /// Get all states for a battle replay
  Future<List<Map<String, dynamic>>> getBattleStates(String battleId) async {
    try {
      final snapshot = await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .collection('states')
          .orderBy('turn')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      Logger.error('Error getting battle states: $e');
      return [];
    }
  }

  /// Get user's battle replays
  Stream<List<Map<String, dynamic>>> watchUserReplays() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      return _firestore
          .collection('battle_replays')
          .where('player1Id', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .asyncMap((snapshot) async {
        final replays = <Map<String, dynamic>>[];

        for (final doc in snapshot.docs) {
          final data = doc.data();
          data['id'] = doc.id;

          // Get player names
          final player1Doc =
              await _firestore.collection('users').doc(data['player1Id']).get();
          final player2Doc =
              await _firestore.collection('users').doc(data['player2Id']).get();

          data['player1Name'] = player1Doc.data()?['displayName'] ?? 'Player 1';
          data['player2Name'] = player2Doc.data()?['displayName'] ?? 'Player 2';

          replays.add(data);
        }

        return replays;
      });
    } catch (e) {
      Logger.error('Error watching user replays: $e');
      return Stream.value([]);
    }
  }

  /// Make replay public/private
  Future<void> setReplayVisibility({
    required String battleId,
    required bool isPublic,
  }) async {
    try {
      await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .update({'isPublic': isPublic});

      Logger.info('Replay visibility updated: $battleId -> $isPublic');
    } catch (e) {
      Logger.error('Error setting replay visibility: $e');
    }
  }

  /// Get public replays (for learning/watching others)
  Future<List<Map<String, dynamic>>> getPublicReplays({int limit = 20}) async {
    try {
      final snapshot = await _firestore
          .collection('battle_replays')
          .where('isPublic', isEqualTo: true)
          .orderBy('viewCount', descending: true)
          .limit(limit)
          .get();

      final replays = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;

        // Get player names
        final player1Doc =
            await _firestore.collection('users').doc(data['player1Id']).get();
        final player2Doc =
            await _firestore.collection('users').doc(data['player2Id']).get();

        data['player1Name'] = player1Doc.data()?['displayName'] ?? 'Player 1';
        data['player2Name'] = player2Doc.data()?['displayName'] ?? 'Player 2';

        replays.add(data);
      }

      return replays;
    } catch (e) {
      Logger.error('Error getting public replays: $e');
      return [];
    }
  }

  /// Delete battle replay
  Future<void> deleteBattleReplay(String battleId) async {
    try {
      // Delete all states
      final statesSnapshot = await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .collection('states')
          .get();

      for (final doc in statesSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete main replay document
      await _firestore.collection('battle_replays').doc(battleId).delete();

      Logger.info('Battle replay deleted: $battleId');
    } catch (e) {
      Logger.error('Error deleting battle replay: $e');
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

/// Replaces Node.js battle system Cloud Functions
/// Handles battle creation, joining, and management with real-time updates
class BattleSystemService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _uuid = const Uuid();

  /// Create battle (replaces createBattle Cloud Function)
  Future<String> createBattle({
    required String title,
    required String description,
    required String subject,
    required String difficulty,
    int maxParticipants = 2,
    int timeLimit = 300,
    bool isPublic = false,
    List<Map<String, dynamic>> questions = const [],
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final battleId = _uuid.v4();
      final battle = {
        'id': battleId,
        'creatorId': userId,
        'title': title,
        'description': description,
        'subject': subject,
        'difficulty': difficulty,
        'maxParticipants': maxParticipants,
        'timeLimit': timeLimit,
        'isPublic': isPublic,
        'status': 'waiting',
        'participants': [
          {
            'userId': userId,
            'joinedAt': FieldValue.serverTimestamp(),
            'score': 0,
            'isReady': false,
          }
        ],
        'questions': questions,
        'createdAt': FieldValue.serverTimestamp(),
        'startedAt': null,
        'endedAt': null,
      };

      await _firestore.collection('battles').doc(battleId).set(battle);
      return battleId;
    } catch (error) {
      print('Error creating battle: $error');
      rethrow;
    }
  }

  /// Join battle (replaces joinBattle Cloud Function)
  Future<void> joinBattle(String battleId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final battleRef = _firestore.collection('battles').doc(battleId);
      final battleDoc = await battleRef.get();

      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final battle = battleDoc.data()!;

      if (battle['status'] != 'waiting') {
        throw Exception('Battle is not accepting participants');
      }

      final participants =
          List<Map<String, dynamic>>.from(battle['participants'] ?? []);
      if (participants.length >= battle['maxParticipants']) {
        throw Exception('Battle is full');
      }

      // Check if user is already in the battle
      final existingParticipant =
          participants.any((p) => p['userId'] == userId);
      if (existingParticipant) {
        return; // Already in battle
      }

      // Add user to battle
      await battleRef.update({
        'participants': FieldValue.arrayUnion([
          {
            'userId': userId,
            'joinedAt': FieldValue.serverTimestamp(),
            'score': 0,
            'isReady': false,
          }
        ])
      });
    } catch (error) {
      print('Error joining battle: $error');
      rethrow;
    }
  }

  /// Leave battle
  Future<void> leaveBattle(String battleId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final battleRef = _firestore.collection('battles').doc(battleId);
      final battleDoc = await battleRef.get();

      if (!battleDoc.exists) return;

      final battle = battleDoc.data()!;
      final participants =
          List<Map<String, dynamic>>.from(battle['participants'] ?? []);

      participants.removeWhere((p) => p['userId'] == userId);

      if (participants.isEmpty) {
        // Delete battle if no participants left
        await battleRef.delete();
      } else {
        await battleRef.update({'participants': participants});
      }
    } catch (error) {
      print('Error leaving battle: $error');
    }
  }

  /// Update battle status
  Future<void> updateBattleStatus(String battleId, String status) async {
    try {
      await _firestore.collection('battles').doc(battleId).update({
        'status': status,
        if (status == 'active') 'startedAt': FieldValue.serverTimestamp(),
        if (status == 'completed') 'endedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      print('Error updating battle status: $error');
      rethrow;
    }
  }

  /// Update participant score
  Future<void> updateParticipantScore(String battleId, int score) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final battleRef = _firestore.collection('battles').doc(battleId);
      final battleDoc = await battleRef.get();

      if (!battleDoc.exists) return;

      final battle = battleDoc.data()!;
      final participants =
          List<Map<String, dynamic>>.from(battle['participants'] ?? []);

      final index = participants.indexWhere((p) => p['userId'] == userId);
      if (index != -1) {
        participants[index]['score'] = score;
        await battleRef.update({'participants': participants});
      }
    } catch (error) {
      print('Error updating participant score: $error');
    }
  }

  /// Set participant ready status
  Future<void> setParticipantReady(String battleId, bool isReady) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final battleRef = _firestore.collection('battles').doc(battleId);
      final battleDoc = await battleRef.get();

      if (!battleDoc.exists) return;

      final battle = battleDoc.data()!;
      final participants =
          List<Map<String, dynamic>>.from(battle['participants'] ?? []);

      final index = participants.indexWhere((p) => p['userId'] == userId);
      if (index != -1) {
        participants[index]['isReady'] = isReady;
        await battleRef.update({'participants': participants});
      }
    } catch (error) {
      print('Error setting participant ready: $error');
    }
  }

  /// Get battle
  Future<Map<String, dynamic>?> getBattle(String battleId) async {
    try {
      final doc = await _firestore.collection('battles').doc(battleId).get();
      return doc.data();
    } catch (error) {
      print('Error getting battle: $error');
      return null;
    }
  }

  /// Listen to battle updates
  Stream<Map<String, dynamic>?> battleStream(String battleId) {
    return _firestore
        .collection('battles')
        .doc(battleId)
        .snapshots()
        .map((doc) => doc.data());
  }

  /// Get public battles
  Stream<List<Map<String, dynamic>>> publicBattlesStream() {
    return _firestore
        .collection('battles')
        .where('isPublic', isEqualTo: true)
        .where('status', isEqualTo: 'waiting')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}

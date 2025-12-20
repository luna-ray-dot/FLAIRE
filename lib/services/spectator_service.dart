import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';
import '../utils/input_validator.dart';

class SpectatorService {
  factory SpectatorService() => _instance;
  SpectatorService._internal();
  static final SpectatorService _instance = SpectatorService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Real-time listeners for spectators
  final Map<String, StreamSubscription> _spectatorListeners = {};

  Future<String?> joinAsSpectator(String battleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      // Check if battle exists and is active
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);
      if (battle.status != BattleStatus.active) {
        return 'Battle is not active';
      }

      // 🔒 PRIVACY: Block spectators from private battles (unless whitelisted)
      if (battle.access == BattleAccess.private) {
        // Check if user is in the allowed spectators whitelist
        final battleData = battleDoc.data()!;
        final allowedSpectators =
            List<String>.from(battleData['allowedSpectators'] ?? []);

        if (!allowedSpectators.contains(user.uid)) {
          return '🔒 This battle is private and does not allow spectators';
        }
        // User is whitelisted, allow them to spectate
        Logger.info(
            '✅ Whitelisted user ${user.uid} joining private battle $battleId');
      }

      // Check if user is already a participant
      if (battle.participants.any((p) => p.userId == user.uid)) {
        return 'You are already a participant in this battle';
      }

      // Add spectator
      final spectator = Spectator(
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        avatarUrl: user.photoURL,
        joinedAt: DateTime.now(),
        isActive: true,
      );

      await _firestore.collection('battles').doc(battleId).update({
        'spectators': FieldValue.arrayUnion([spectator.toMap()])
      });

      return null; // Success
    } catch (e) {
      return 'Failed to join as spectator: $e';
    }
  }

  Future<String?> leaveSpectator(String battleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      // Remove spectator
      await _firestore.collection('battles').doc(battleId).update({
        'spectators': FieldValue.arrayRemove([
          {'userId': user.uid}
        ])
      });

      // Cancel listener if exists
      _spectatorListeners[battleId]?.cancel();
      _spectatorListeners.remove(battleId);

      return null; // Success
    } catch (e) {
      return 'Failed to leave spectator mode: $e';
    }
  }

  Stream<BattleSpectatorData> watchBattleAsSpectator(String battleId) {
    return _firestore
        .collection('battles')
        .doc(battleId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return BattleSpectatorData.empty();

      final battle = EnhancedBattle.fromMap(doc.data()!);
      final spectators = (doc.data()?['spectators'] as List<dynamic>?)
              ?.map((s) => Spectator.fromMap(s))
              .toList() ??
          [];

      return BattleSpectatorData(
        battle: battle,
        spectators: spectators,
        spectatorCount: spectators.length,
      );
    });
  }

  Stream<List<SpectatorMessage>> watchSpectatorChat(String battleId) {
    return _firestore
        .collection('battles')
        .doc(battleId)
        .collection('spectator_chat')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SpectatorMessage.fromMap(doc.data()))
            .toList());
  }

  Future<String?> sendSpectatorMessage({
    required String battleId,
    required String message,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      // ✅ Sanitize message for XSS protection
      final sanitizedMessage =
          InputValidator.sanitizeMessage(message, maxLength: 500);

      // Validate sanitized message
      if (sanitizedMessage.isEmpty) {
        return 'Message contains invalid content';
      }

      // Check for XSS patterns
      if (InputValidator.containsXss(message)) {
        return 'Message contains potentially dangerous content';
      }

      final spectatorMessage = SpectatorMessage(
        id: '',
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        message: sanitizedMessage, // ✅ Using sanitized message
        timestamp: DateTime.now(),
        type: SpectatorMessageType.text,
      );

      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('spectator_chat')
          .add(spectatorMessage.toMap());

      return null; // Success
    } catch (e) {
      return 'Failed to send message: $e';
    }
  }

  Future<String?> sendSpectatorReaction({
    required String battleId,
    required String participantId,
    required String reaction,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final reactionMessage = SpectatorMessage(
        id: '',
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        message: reaction,
        timestamp: DateTime.now(),
        type: SpectatorMessageType.reaction,
        targetUserId: participantId,
      );

      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('spectator_chat')
          .add(reactionMessage.toMap());

      return null; // Success
    } catch (e) {
      return 'Failed to send reaction: $e';
    }
  }

  Future<List<EnhancedBattle>> getSpectatableBattles({int limit = 20}) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .where('access', isEqualTo: BattleAccess.public.name)
          .where('status', isEqualTo: BattleStatus.active.name)
          .orderBy('startedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => EnhancedBattle.fromMap(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getSpectatorStats(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return {};

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);
      final spectators = (battleDoc.data()?['spectators'] as List<dynamic>?)
              ?.map((s) => Spectator.fromMap(s))
              .toList() ??
          [];

      // Get chat message count
      final chatSnapshot = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('spectator_chat')
          .get();

      return {
        'battleId': battleId,
        'battleName': battle.name,
        'spectatorCount': spectators.length,
        'participantCount': battle.participants.length,
        'chatMessageCount': chatSnapshot.docs.length,
        'battleDuration': battle.duration?.inMinutes ?? 0,
        'currentQuestion': battle.currentQuestionIndex + 1,
        'totalQuestions': battle.questionCount,
      };
    } catch (e) {
      return {};
    }
  }

  Future<List<SpectatorActivity>> getSpectatorActivities(
      String battleId) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('spectator_activities')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) => SpectatorActivity.fromMap(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> recordSpectatorActivity({
    required String battleId,
    required String activityType,
    required String description,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final activity = SpectatorActivity(
        id: '',
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        activityType: activityType,
        description: description,
        timestamp: DateTime.now(),
        metadata: metadata,
      );

      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('spectator_activities')
          .add(activity.toMap());
    } catch (e) {
      // Handle error silently
    }
  }

  void dispose() {
    for (final listener in _spectatorListeners.values) {
      listener.cancel();
    }
    _spectatorListeners.clear();
  }
}

class Spectator {
  const Spectator({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.joinedAt,
    required this.isActive,
  });

  factory Spectator.fromMap(Map<String, dynamic> map) {
    return Spectator(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      avatarUrl: map['avatarUrl'],
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: map['isActive'] ?? true,
    );
  }
  final String userId;
  final String username;
  final String? avatarUrl;
  final DateTime joinedAt;
  final bool isActive;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'avatarUrl': avatarUrl,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'isActive': isActive,
    };
  }
}

class BattleSpectatorData {
  const BattleSpectatorData({
    required this.battle,
    required this.spectators,
    required this.spectatorCount,
  });

  factory BattleSpectatorData.empty() {
    return BattleSpectatorData(
      battle: EnhancedBattle(
        id: '',
        name: '',
        type: BattleType.quick,
        creatorId: '',
        subject: '',
        questionCount: 0,
        difficulty: BattleDifficulty.medium,
        timePerQuestion: 30,
        maxPlayers: 2,
        access: BattleAccess.public,
        status: BattleStatus.waiting,
        questions: [],
        participants: [],
        settings: const BattleSettings(
          enableGrading: false,
          modifiers: [],
          allowLateJoins: false,
          enableHandicap: false,
        ),
        createdAt: DateTime.now(),
      ),
      spectators: [],
      spectatorCount: 0,
    );
  }
  final EnhancedBattle battle;
  final List<Spectator> spectators;
  final int spectatorCount;
}

class SpectatorMessage {
  const SpectatorMessage({
    required this.id,
    required this.userId,
    required this.username,
    required this.message,
    required this.timestamp,
    required this.type,
    this.targetUserId,
    this.metadata,
  });

  factory SpectatorMessage.fromMap(Map<String, dynamic> map) {
    return SpectatorMessage(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      message: map['message'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: SpectatorMessageType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => SpectatorMessageType.text,
      ),
      targetUserId: map['targetUserId'],
      metadata: map['metadata'],
    );
  }
  final String id;
  final String userId;
  final String username;
  final String message;
  final DateTime timestamp;
  final SpectatorMessageType type;
  final String? targetUserId;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'username': username,
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
      'type': type.name,
      'targetUserId': targetUserId,
      'metadata': metadata,
    };
  }
}

enum SpectatorMessageType { text, reaction, system }

class SpectatorActivity {
  const SpectatorActivity({
    required this.id,
    required this.userId,
    required this.username,
    required this.activityType,
    required this.description,
    required this.timestamp,
    this.metadata,
  });

  factory SpectatorActivity.fromMap(Map<String, dynamic> map) {
    return SpectatorActivity(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      activityType: map['activityType'] ?? '',
      description: map['description'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: map['metadata'],
    );
  }
  final String id;
  final String userId;
  final String username;
  final String activityType;
  final String description;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'username': username,
      'activityType': activityType,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'metadata': metadata,
    };
  }
}

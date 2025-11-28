import 'dart:async';
// import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/result/result.dart';
import '../utils/error_handler.dart';
import '../models/battle.dart';
import '../models/study_room.dart';
import '../models/groups/group_message.dart';

/// Service for handling real-time features like battles and study rooms
class RealtimeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // final FirebaseDatabase _database = FirebaseDatabase.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  // Stream controllers for real-time updates
  final Map<String, StreamController<Map<String, dynamic>>> _battleControllers =
      {};
  final Map<String, StreamController<Map<String, dynamic>>> _roomControllers =
      {};
  final Map<String, StreamController<Map<String, dynamic>>> _chatControllers =
      {};

  /// Create a new battle
  Future<Result<Battle>> createBattle({
    required String hostId,
    required String subjectId,
    required String difficulty,
    required int questionCount,
    required int timePerQuestion,
  }) async {
    try {
      final battleId = _generateBattleId();
      final battle = Battle(
        id: battleId,
        hostId: hostId,
        subjectId: subjectId,
        difficulty: difficulty,
        questionCount: questionCount,
        timePerQuestion: timePerQuestion,
        status: 'waiting',
        participants: [hostId],
        currentQuestion: 0,
        questions: [],
        results: {},
        createdAt: DateTime.now(),
        startedAt: null,
        endedAt: null,
        settings: {
          'allowSpectators': true,
          'showCorrectAnswers': true,
          'allowLateJoin': false,
        },
      );

      // Save to Firestore
      await _firestore
          .collection('battles')
          .doc(battleId)
          .set(battle.toFirestore());

      // Set up real-time listeners
      _setupBattleListeners(battleId);

      _errorHandler.logInfo('Battle created: $battleId');
      return Result.success(battle);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Create battle');
      return Result.error('Failed to create battle: $e', e);
    }
  }

  /// Join a battle
  Future<Result<void>> joinBattle(String battleId, String userId) async {
    try {
      final battleRef = _firestore.collection('battles').doc(battleId);

      // Use transaction to ensure atomicity
      await _firestore.runTransaction((transaction) async {
        final battleDoc = await transaction.get(battleRef);
        if (!battleDoc.exists) {
          throw Exception('Battle not found');
        }

        final battle = Battle.fromFirestore(battleDoc);
        if (battle.status != 'waiting') {
          throw Exception('Battle is no longer accepting participants');
        }

        if (battle.participants.contains(userId)) {
          throw Exception('User already in battle');
        }

        if (battle.participants.length >= 10) {
          // Max 10 participants
          throw Exception('Battle is full');
        }

        // Add user to participants
        final updatedParticipants = List<String>.from(battle.participants)
          ..add(userId);
        transaction.update(battleRef, {
          'participants': updatedParticipants,
          'updatedAt': DateTime.now(),
        });
      });

      _errorHandler.logInfo('User $userId joined battle $battleId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Join battle');
      return Result.error('Failed to join battle: $e', e);
    }
  }

  /// Leave a battle
  Future<Result<void>> leaveBattle(String battleId, String userId) async {
    try {
      final battleRef = _firestore.collection('battles').doc(battleId);

      await _firestore.runTransaction((transaction) async {
        final battleDoc = await transaction.get(battleRef);
        if (!battleDoc.exists) {
          throw Exception('Battle not found');
        }

        final battle = Battle.fromFirestore(battleDoc);
        if (!battle.participants.contains(userId)) {
          throw Exception('User not in battle');
        }

        // Remove user from participants
        final updatedParticipants = List<String>.from(battle.participants)
          ..remove(userId);

        if (updatedParticipants.isEmpty) {
          // If no participants left, delete the battle
          transaction.delete(battleRef);
        } else {
          // Update participants list
          transaction.update(battleRef, {
            'participants': updatedParticipants,
            'updatedAt': DateTime.now(),
          });
        }
      });

      _errorHandler.logInfo('User $userId left battle $battleId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Leave battle');
      return Result.error('Failed to leave battle: $e', e);
    }
  }

  /// Start a battle
  Future<Result<void>> startBattle(String battleId, String hostId) async {
    try {
      final battleRef = _firestore.collection('battles').doc(battleId);

      await _firestore.runTransaction((transaction) async {
        final battleDoc = await transaction.get(battleRef);
        if (!battleDoc.exists) {
          throw Exception('Battle not found');
        }

        final battle = Battle.fromFirestore(battleDoc);
        if (battle.hostId != hostId) {
          throw Exception('Only the host can start the battle');
        }

        if (battle.status != 'waiting') {
          throw Exception('Battle cannot be started');
        }

        if (battle.participants.length < 2) {
          throw Exception('Need at least 2 participants to start');
        }

        // Update battle status
        transaction.update(battleRef, {
          'status': 'active',
          'startedAt': DateTime.now(),
          'updatedAt': DateTime.now(),
        });
      });

      _errorHandler.logInfo('Battle $battleId started');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Start battle');
      return Result.error('Failed to start battle: $e', e);
    }
  }

  /// Submit answer for a battle question
  Future<Result<void>> submitBattleAnswer({
    required String battleId,
    required String userId,
    required int questionIndex,
    required String answer,
    required bool isCorrect,
    required int timeSpent,
  }) async {
    try {
      final battleRef = _firestore.collection('battles').doc(battleId);

      await _firestore.runTransaction((transaction) async {
        final battleDoc = await transaction.get(battleRef);
        if (!battleDoc.exists) {
          throw Exception('Battle not found');
        }

        final battle = Battle.fromFirestore(battleDoc);
        if (battle.status != 'active') {
          throw Exception('Battle is not active');
        }

        if (!battle.participants.contains(userId)) {
          throw Exception('User not in battle');
        }

        // Update results
        final updatedResults = Map<String, dynamic>.from(battle.results);
        if (!updatedResults.containsKey(userId)) {
          updatedResults[userId] = {
            'answers': {},
            'score': 0,
            'totalTime': 0,
          };
        }

        final userResults = Map<String, dynamic>.from(updatedResults[userId]);
        userResults['answers'][questionIndex.toString()] = {
          'answer': answer,
          'isCorrect': isCorrect,
          'timeSpent': timeSpent,
          'submittedAt': DateTime.now(),
        };

        if (isCorrect) {
          userResults['score'] = (userResults['score'] as int) + 1;
        }
        userResults['totalTime'] =
            (userResults['totalTime'] as int) + timeSpent;

        updatedResults[userId] = userResults;

        transaction.update(battleRef, {
          'results': updatedResults,
          'updatedAt': DateTime.now(),
        });
      });

      _errorHandler
          .logInfo('Answer submitted for battle $battleId by user $userId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Submit battle answer');
      return Result.error('Failed to submit answer: $e', e);
    }
  }

  /// End a battle
  Future<Result<void>> endBattle(String battleId, String hostId) async {
    try {
      final battleRef = _firestore.collection('battles').doc(battleId);

      await _firestore.runTransaction((transaction) async {
        final battleDoc = await transaction.get(battleRef);
        if (!battleDoc.exists) {
          throw Exception('Battle not found');
        }

        final battle = Battle.fromFirestore(battleDoc);
        if (battle.hostId != hostId) {
          throw Exception('Only the host can end the battle');
        }

        if (battle.status != 'active') {
          throw Exception('Battle is not active');
        }

        // Update battle status
        transaction.update(battleRef, {
          'status': 'completed',
          'endedAt': DateTime.now(),
          'updatedAt': DateTime.now(),
        });
      });

      _errorHandler.logInfo('Battle $battleId ended');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'End battle');
      return Result.error('Failed to end battle: $e', e);
    }
  }

  /// Get real-time battle updates
  Stream<Map<String, dynamic>> getBattleUpdates(String battleId) {
    if (!_battleControllers.containsKey(battleId)) {
      _battleControllers[battleId] =
          StreamController<Map<String, dynamic>>.broadcast();
    }
    return _battleControllers[battleId]!.stream;
  }

  /// Create a study room (aligned with StudyRoom model)
  Future<Result<StudyRoom>> createStudyRoom({
    required String hostId,
    required String hostName,
    String? hostProfilePhotoUrl,
    required String title,
    String? description,
    required String subjectId,
    required String subjectName,
    required StudyRoomType type,
    required int maxParticipants,
    required int durationMinutes,
    List<String> tags = const [],
    Map<String, dynamic> settings = const {},
  }) async {
    try {
      final roomId = _generateRoomId();
      final room = StudyRoom(
        id: roomId,
        hostId: hostId,
        hostName: hostName,
        hostProfilePhotoUrl: hostProfilePhotoUrl,
        title: title,
        description: description,
        subjectId: subjectId,
        subjectName: subjectName,
        type: type,
        status: StudyRoomStatus.inactive,
        maxParticipants: maxParticipants,
        durationMinutes: durationMinutes,
        roomCode: _generateRoomCode(),
        participantIds: [hostId],
        participantNames: [hostName],
        tags: tags,
        settings: {
          'allowScreenShare': true,
          'allowChat': true,
          'allowFileShare': true,
          'muteOnJoin': false,
          ...settings,
        },
        createdAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestore
          .collection('study_rooms')
          .doc(roomId)
          .set(room.toFirestore());

      // Set up real-time listeners
      _setupRoomListeners(roomId);

      _errorHandler.logInfo('Study room created: $roomId');
      return Result.success(room);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Create study room');
      return Result.error('Failed to create study room: $e', e);
    }
  }

  /// Join a study room
  Future<Result<void>> joinStudyRoom({
    required String roomId,
    required String userId,
    required String userName,
  }) async {
    try {
      final roomRef = _firestore.collection('study_rooms').doc(roomId);

      await _firestore.runTransaction((transaction) async {
        final roomDoc = await transaction.get(roomRef);
        if (!roomDoc.exists) {
          throw Exception('Study room not found');
        }

        final room = StudyRoom.fromFirestore(roomDoc);
        if (room.status != StudyRoomStatus.active &&
            room.status != StudyRoomStatus.inactive) {
          throw Exception('Study room is not active');
        }

        if (room.participantIds.contains(userId)) {
          throw Exception('User already in room');
        }

        if (room.participantIds.length >= room.maxParticipants) {
          throw Exception('Room is full');
        }

        // Add user to participants
        final updatedIds = List<String>.from(room.participantIds)..add(userId);
        final updatedNames = List<String>.from(room.participantNames)
          ..add(userName);
        transaction.update(roomRef, {
          'participantIds': updatedIds,
          'participantNames': updatedNames,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      _errorHandler.logInfo('User $userId joined study room $roomId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Join study room');
      return Result.error('Failed to join study room: $e', e);
    }
  }

  /// Leave a study room
  Future<Result<void>> leaveStudyRoom(String roomId, String userId) async {
    try {
      final roomRef = _firestore.collection('study_rooms').doc(roomId);

      await _firestore.runTransaction((transaction) async {
        final roomDoc = await transaction.get(roomRef);
        if (!roomDoc.exists) {
          throw Exception('Study room not found');
        }

        final room = StudyRoom.fromFirestore(roomDoc);
        if (!room.participantIds.contains(userId)) {
          throw Exception('User not in room');
        }

        // Remove user from participants
        final updatedIds = List<String>.from(room.participantIds)
          ..remove(userId);
        int nameIndex = room.participantIds.indexOf(userId);
        final String? nameToRemove =
            nameIndex >= 0 ? room.participantNames[nameIndex] : null;

        if (updatedIds.isEmpty) {
          // If no participants left, delete the room
          transaction.delete(roomRef);
        } else {
          // Update participants list
          transaction.update(roomRef, {
            'participantIds': updatedIds,
            if (nameToRemove != null)
              'participantNames': FieldValue.arrayRemove([nameToRemove]),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      _errorHandler.logInfo('User $userId left study room $roomId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Leave study room');
      return Result.error('Failed to leave study room: $e', e);
    }
  }

  /// Send message to study room
  Future<Result<void>> sendRoomMessage({
    required String roomId,
    required String userId,
    required String content,
    String? messageType,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final message = GroupMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        groupId: roomId,
        senderId: userId,
        content: content,
        type: messageType != null
            ? MessageType.values.firstWhere(
                (e) => e.toString().split('.').last == messageType,
                orElse: () => MessageType.text,
              )
            : MessageType.text,
        timestamp: DateTime.now(),
        metadata: metadata,
      );

      // Save to Firestore
      await _firestore
          .collection('study_rooms')
          .doc(roomId)
          .collection('messages')
          .doc(message.id)
          .set(message.toFirestore());

      _errorHandler.logInfo('Message sent to room $roomId by user $userId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Send room message');
      return Result.error('Failed to send message: $e', e);
    }
  }

  /// Get real-time room updates
  Stream<Map<String, dynamic>> getRoomUpdates(String roomId) {
    if (!_roomControllers.containsKey(roomId)) {
      _roomControllers[roomId] =
          StreamController<Map<String, dynamic>>.broadcast();
    }
    return _roomControllers[roomId]!.stream;
  }

  /// Get real-time chat messages
  Stream<List<GroupMessage>> getRoomMessages(String roomId) {
    return _firestore
        .collection('study_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupMessage.fromFirestore(doc))
            .toList());
  }

  /// Set up battle listeners
  void _setupBattleListeners(String battleId) {
    _firestore
        .collection('battles')
        .doc(battleId)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        _battleControllers[battleId]?.add(data);
      }
    });
  }

  /// Set up room listeners
  void _setupRoomListeners(String roomId) {
    _firestore
        .collection('study_rooms')
        .doc(roomId)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        _roomControllers[roomId]?.add(data);
      }
    });
  }

  /// Generate unique battle ID
  String _generateBattleId() {
    return 'battle_${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000).toString().padLeft(3, '0')}';
  }

  /// Generate unique room ID
  String _generateRoomId() {
    return 'room_${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000).toString().padLeft(3, '0')}';
  }

  /// Generate room code
  String _generateRoomCode() {
    final random = DateTime.now().millisecondsSinceEpoch % 1000000;
    return random.toString().padLeft(6, '0');
  }

  /// Dispose of resources
  void dispose() {
    for (final controller in _battleControllers.values) {
      controller.close();
    }
    for (final controller in _roomControllers.values) {
      controller.close();
    }
    for (final controller in _chatControllers.values) {
      controller.close();
    }
    _battleControllers.clear();
    _roomControllers.clear();
    _chatControllers.clear();
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/study_room.dart';
import '../utils/logger.dart';
import 'dart:math';

class StudyRoomsProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<StudyRoom> _studyRooms = [];
  bool _isLoading = false;
  String? _error;

  List<StudyRoom> get studyRooms => _studyRooms;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load all study rooms
  Future<void> loadStudyRooms() async {
    try {
      _setLoading(true);
      _clearError();

      final snapshot = await _firestore
          .collection('study_rooms')
          .orderBy('createdAt', descending: true)
          .get();

      _studyRooms =
          snapshot.docs.map((doc) => StudyRoom.fromFirestore(doc)).toList();

      Logger.info('Loaded ${_studyRooms.length} study rooms');
    } catch (e) {
      Logger.error('Error loading study rooms: $e');
      _setError('Failed to load study rooms');
    } finally {
      _setLoading(false);
    }
  }

  // Create a new study room
  Future<void> createStudyRoom({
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
      _setLoading(true);
      _clearError();

      final roomCode = _generateRoomCode();

      final studyRoom = StudyRoom(
        id: '',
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
        roomCode: roomCode,
        tags: tags,
        settings: settings,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('study_rooms').add(studyRoom.toFirestore());

      Logger.info('Study room created: $title with code: $roomCode');
    } catch (e) {
      Logger.error('Error creating study room: $e');
      _setError('Failed to create study room');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Join a study room
  Future<void> joinStudyRoom({
    required String roomId,
    required String userId,
    required String userName,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final roomRef = _firestore.collection('study_rooms').doc(roomId);
      final roomDoc = await roomRef.get();

      if (!roomDoc.exists) {
        throw Exception('Room not found');
      }

      final room = StudyRoom.fromFirestore(roomDoc);

      if (room.participantIds.length >= room.maxParticipants) {
        throw Exception('Room is full');
      }

      if (room.participantIds.contains(userId)) {
        throw Exception('Already in room');
      }

      await roomRef.update({
        'participantIds': FieldValue.arrayUnion([userId]),
        'participantNames': FieldValue.arrayUnion([userName]),
        'videoEnabled.$userId': true,
        'audioEnabled.$userId': true,
        'screenSharing.$userId': false,
      });

      Logger.info('User $userId joined room $roomId');
    } catch (e) {
      Logger.error('Error joining study room: $e');
      _setError('Failed to join study room');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Leave a study room
  Future<void> leaveStudyRoom({
    required String roomId,
    required String userId,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final roomRef = _firestore.collection('study_rooms').doc(roomId);
      final roomDoc = await roomRef.get();

      if (!roomDoc.exists) {
        throw Exception('Room not found');
      }

      final room = StudyRoom.fromFirestore(roomDoc);
      final participantIndex = room.participantIds.indexOf(userId);

      if (participantIndex == -1) {
        throw Exception('Not in room');
      }

      final participantName = room.participantNames[participantIndex];

      await roomRef.update({
        'participantIds': FieldValue.arrayRemove([userId]),
        'participantNames': FieldValue.arrayRemove([participantName]),
        'videoEnabled.$userId': FieldValue.delete(),
        'audioEnabled.$userId': FieldValue.delete(),
        'screenSharing.$userId': FieldValue.delete(),
      });

      // If host left, end the room
      if (room.hostId == userId) {
        await roomRef.update({
          'status': StudyRoomStatus.ended.toString().split('.').last,
          'endedAt': FieldValue.serverTimestamp(),
        });
      }

      Logger.info('User $userId left room $roomId');
    } catch (e) {
      Logger.error('Error leaving study room: $e');
      _setError('Failed to leave study room');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Start a study room
  Future<void> startStudyRoom(String roomId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('study_rooms').doc(roomId).update({
        'status': StudyRoomStatus.active.toString().split('.').last,
        'startedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Study room started: $roomId');
    } catch (e) {
      Logger.error('Error starting study room: $e');
      _setError('Failed to start study room');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // End a study room
  Future<void> endStudyRoom(String roomId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('study_rooms').doc(roomId).update({
        'status': StudyRoomStatus.ended.toString().split('.').last,
        'endedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Study room ended: $roomId');
    } catch (e) {
      Logger.error('Error ending study room: $e');
      _setError('Failed to end study room');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Toggle video for a participant
  Future<void> toggleVideo({
    required String roomId,
    required String userId,
    required bool enabled,
  }) async {
    try {
      await _firestore.collection('study_rooms').doc(roomId).update({
        'videoEnabled.$userId': enabled,
      });

      Logger.info('Video toggled for user $userId: $enabled');
    } catch (e) {
      Logger.error('Error toggling video: $e');
    }
  }

  // Toggle audio for a participant
  Future<void> toggleAudio({
    required String roomId,
    required String userId,
    required bool enabled,
  }) async {
    try {
      await _firestore.collection('study_rooms').doc(roomId).update({
        'audioEnabled.$userId': enabled,
      });

      Logger.info('Audio toggled for user $userId: $enabled');
    } catch (e) {
      Logger.error('Error toggling audio: $e');
    }
  }

  // Toggle screen sharing for a participant
  Future<void> toggleScreenSharing({
    required String roomId,
    required String userId,
    required bool enabled,
  }) async {
    try {
      await _firestore.collection('study_rooms').doc(roomId).update({
        'screenSharing.$userId': enabled,
      });

      Logger.info('Screen sharing toggled for user $userId: $enabled');
    } catch (e) {
      Logger.error('Error toggling screen sharing: $e');
    }
  }

  // Find room by code
  Future<StudyRoom?> findRoomByCode(String roomCode) async {
    try {
      final snapshot = await _firestore
          .collection('study_rooms')
          .where('roomCode', isEqualTo: roomCode)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return StudyRoom.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      Logger.error('Error finding room by code: $e');
      return null;
    }
  }

  // Get rooms by subject
  List<StudyRoom> getRoomsBySubject(String subjectId) {
    return _studyRooms.where((room) => room.subjectId == subjectId).toList();
  }

  // Get public rooms
  List<StudyRoom> getPublicRooms() {
    return _studyRooms
        .where((room) => room.type == StudyRoomType.public)
        .toList();
  }

  // Get active rooms
  List<StudyRoom> getActiveRooms() {
    return _studyRooms
        .where((room) => room.status == StudyRoomStatus.active)
        .toList();
  }

  // Get user's rooms
  List<StudyRoom> getUserRooms(String userId) {
    return _studyRooms
        .where((room) =>
            room.hostId == userId || room.participantIds.contains(userId))
        .toList();
  }

  // Get rooms hosted by user
  List<StudyRoom> getHostedRooms(String userId) {
    return _studyRooms.where((room) => room.hostId == userId).toList();
  }

  // Get rooms user is participating in
  List<StudyRoom> getParticipatingRooms(String userId) {
    return _studyRooms
        .where((room) => room.participantIds.contains(userId))
        .toList();
  }

  // Search rooms
  List<StudyRoom> searchRooms(String query) {
    if (query.isEmpty) return _studyRooms;

    final lowercaseQuery = query.toLowerCase();
    return _studyRooms.where((room) {
      return room.title.toLowerCase().contains(lowercaseQuery) ||
          room.subjectName.toLowerCase().contains(lowercaseQuery) ||
          (room.description?.toLowerCase().contains(lowercaseQuery) ?? false) ||
          room.tags.any((tag) => tag.toLowerCase().contains(lowercaseQuery));
    }).toList();
  }

  // Get room statistics
  Map<String, dynamic> getRoomStats() {
    final totalRooms = _studyRooms.length;
    final activeRooms = _studyRooms
        .where((room) => room.status == StudyRoomStatus.active)
        .length;
    final totalParticipants = _studyRooms.fold(
        0, (total, room) => total + room.participantIds.length);
    final averageParticipants =
        totalRooms > 0 ? (totalParticipants / totalRooms).round() : 0;

    final typeStats = <String, int>{};
    for (final room in _studyRooms) {
      final typeName = room.type.toString().split('.').last;
      typeStats[typeName] = (typeStats[typeName] ?? 0) + 1;
    }

    return {
      'totalRooms': totalRooms,
      'activeRooms': activeRooms,
      'totalParticipants': totalParticipants,
      'averageParticipants': averageParticipants,
      'typeStats': typeStats,
    };
  }

  // Generate unique room code
  String _generateRoomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
          6, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  // Update room settings
  Future<void> updateRoomSettings(
      String roomId, Map<String, dynamic> settings) async {
    try {
      await _firestore.collection('study_rooms').doc(roomId).update({
        'settings': settings,
      });

      Logger.info('Room settings updated: $roomId');
    } catch (e) {
      Logger.error('Error updating room settings: $e');
      _setError('Failed to update room settings');
      rethrow;
    }
  }

  // Delete a study room
  Future<void> deleteStudyRoom(String roomId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('study_rooms').doc(roomId).delete();

      // Remove from local list
      _studyRooms.removeWhere((room) => room.id == roomId);
      notifyListeners();

      Logger.info('Study room deleted: $roomId');
    } catch (e) {
      Logger.error('Error deleting study room: $e');
      _setError('Failed to delete study room');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}

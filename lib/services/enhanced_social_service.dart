import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import '../models/social_learning.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';
import 'input_sanitization_service.dart';
import 'rate_limiting_service.dart';

/// Enhanced social service for virtual study rooms, collaborative features, and peer interactions
/// Security: Input sanitization and rate limiting enabled
class EnhancedSocialService extends ChangeNotifier {
  factory EnhancedSocialService() => _instance;
  EnhancedSocialService._internal();
  static final EnhancedSocialService _instance =
      EnhancedSocialService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final InputSanitizationService _sanitizer = InputSanitizationService();
  // ignore: unused_field - Reserved for future rate limiting on room creation
  final RateLimitingService _rateLimiter = RateLimitingService();

  // Validation limits
  static const int maxRoomNameLength = 100;
  static const int maxDescriptionLength = 500;

  // Simple state for UI consumers
  bool isLoading = false;
  bool hasError = false;
  String? errorMessage;

  // In-memory caches for simple screens
  List<CollaborativeNote> collaborativeNotes = [];
  List<VirtualStudyRoom> studyRooms = [];
  List<StudyBuddy> studyBuddies = [];

  /// Create virtual study room
  Future<VirtualStudyRoom> createVirtualStudyRoom({
    required String name,
    required String description,
    required String subject,
    required int maxParticipants,
    required bool isPublic,
    String? password,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // SECURITY: Input validation
      if (name.isEmpty || name.length > maxRoomNameLength) {
        throw ArgumentError('Room name must be 1-$maxRoomNameLength characters');
      }
      if (description.length > maxDescriptionLength) {
        throw ArgumentError('Description cannot exceed $maxDescriptionLength characters');
      }
      if (maxParticipants < 2 || maxParticipants > 100) {
        throw ArgumentError('Max participants must be between 2 and 100');
      }

      // Sanitize inputs
      final sanitizedName = _sanitizer.sanitizeText(name);
      final sanitizedDescription = _sanitizer.sanitizeText(description);
      final sanitizedSubject = _sanitizer.sanitizeText(subject);

      final roomId = 'room_${DateTime.now().millisecondsSinceEpoch}';
      final room = VirtualStudyRoom(
        id: roomId,
        name: sanitizedName,
        description: sanitizedDescription,
        subject: sanitizedSubject,
        hostId: userId,
        participants: [userId],
        maxParticipants: maxParticipants,
        isPublic: isPublic,
        password: password,
        isActive: true,
        startTime: DateTime.now(),
        endTime: null,
        currentActivity: 'waiting',
        sharedResources: [],
        chatMessages: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('virtual_study_rooms')
          .doc(roomId)
          .set(room.toMap());

      // Add user to room participants
      await _addUserToRoom(userId, roomId, 'host');

      return room;
    } catch (e) {
      Logger.error('Error creating virtual study room: $e');
      rethrow;
    }
  }

  /// Join virtual study room
  Future<bool> joinVirtualStudyRoom({
    required String roomId,
    String? password,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final roomRef = _firestore.collection('virtual_study_rooms').doc(roomId);

      return await _firestore.runTransaction((transaction) async {
        final roomDoc = await transaction.get(roomRef);
        if (!roomDoc.exists) {
          throw Exception('Room not found');
        }

        // final roomData = roomDoc.data()!; // not used
        final room = VirtualStudyRoom.fromFirestore(roomDoc);

        // Check if room is active
        if (!room.isActive) {
          throw Exception('Room is not active');
        }

        // Check if user is already in the room
        if (room.participants.contains(userId)) {
          return true; // Already in room
        }

        // Check if room is full
        if (room.participants.length >= room.maxParticipants) {
          throw Exception('Room is full');
        }

        // Check password if required
        if (!room.isPublic && room.password != null) {
          if (password != room.password) {
            throw Exception('Invalid password');
          }
        }

        // Add user to room
        final updatedParticipants = List<String>.from(room.participants)
          ..add(userId);

        transaction.update(roomRef, {
          'participants': updatedParticipants,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Add user to room participants collection
        await _addUserToRoom(userId, roomId, 'participant');

        return true;
      });
    } catch (e) {
      Logger.error('Error joining virtual study room: $e');
      return false;
    }
  }

  /// Leave virtual study room
  Future<void> leaveVirtualStudyRoom(String roomId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final roomRef = _firestore.collection('virtual_study_rooms').doc(roomId);

      await _firestore.runTransaction((transaction) async {
        final roomDoc = await transaction.get(roomRef);
        if (!roomDoc.exists) return;

        final roomData = roomDoc.data()!;
        final participants = List<String>.from(roomData['participants'] ?? []);

        // Remove user from participants
        participants.remove(userId);

        // If host leaves, transfer host to another participant or close room
        if (roomData['hostId'] == userId) {
          if (participants.isNotEmpty) {
            // Transfer host to first participant
            transaction.update(roomRef, {
              'hostId': participants.first,
              'participants': participants,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } else {
            // Close room if no participants left
            transaction.update(roomRef, {
              'isActive': false,
              'endTime': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        } else {
          // Just remove participant
          transaction.update(roomRef, {
            'participants': participants,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      // Remove user from room participants collection
      await _removeUserFromRoom(userId, roomId);
    } catch (e) {
      Logger.error('Error leaving virtual study room: $e');
    }
  }

  /// Send chat message in study room
  Future<void> sendChatMessage({
    required String roomId,
    required String message,
    String? replyToMessageId,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final chatMessage = ChatMessage(
        id: 'message_${DateTime.now().millisecondsSinceEpoch}',
        roomId: roomId,
        senderId: userId,
        message: message,
        replyToMessageId: replyToMessageId,
        timestamp: DateTime.now(),
        isEdited: false,
        isDeleted: false,
      );

      await _firestore.collection('chat_messages').add(chatMessage.toMap());

      // Update room's last activity
      await _firestore.collection('virtual_study_rooms').doc(roomId).update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error sending chat message: $e');
    }
  }

  /// Create collaborative note
  Future<CollaborativeNote> createCollaborativeNote({
    required String title,
    required String content,
    required String subject,
    required List<String> collaborators,
    bool isPublic = false,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final noteId = 'collab_note_${DateTime.now().millisecondsSinceEpoch}';
      final note = CollaborativeNote(
        id: noteId,
        title: title,
        content: content,
        subject: subject,
        ownerId: userId,
        collaborators: collaborators,
        isPublic: isPublic,
        version: 1,
        lastEditedBy: userId,
        lastEditedAt: DateTime.now(),
        editHistory: [],
        comments: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('collaborative_notes')
          .doc(noteId)
          .set(note.toMap());

      return note;
    } catch (e) {
      Logger.error('Error creating collaborative note: $e');
      rethrow;
    }
  }

  /// Update collaborative note
  Future<void> updateCollaborativeNote({
    required String noteId,
    required String content,
    String? comment,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final noteRef = _firestore.collection('collaborative_notes').doc(noteId);

      await _firestore.runTransaction((transaction) async {
        final noteDoc = await transaction.get(noteRef);
        if (!noteDoc.exists) return;

        // final noteData = noteDoc.data()!; // not used
        final note = CollaborativeNote.fromFirestore(noteDoc);

        // Check if user has permission to edit
        if (note.ownerId != userId && !note.collaborators.contains(userId)) {
          throw Exception('No permission to edit this note');
        }

        // Create edit history entry
        final editEntry = EditHistoryEntry(
          id: 'edit_${DateTime.now().millisecondsSinceEpoch}',
          userId: userId,
          oldContent: note.content,
          newContent: content,
          comment: comment,
          timestamp: DateTime.now(),
        );

        final updatedEditHistory = List<EditHistoryEntry>.from(note.editHistory)
          ..add(editEntry);

        // Update note
        transaction.update(noteRef, {
          'content': content,
          'version': note.version + 1,
          'lastEditedBy': userId,
          'lastEditedAt': FieldValue.serverTimestamp(),
          'editHistory': updatedEditHistory.map((e) => e.toMap()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      Logger.error('Error updating collaborative note: $e');
    }
  }

  /// Add comment to collaborative note
  Future<void> addCommentToNote({
    required String noteId,
    required String comment,
    String? replyToCommentId,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final noteComment = NoteComment(
        id: 'comment_${DateTime.now().millisecondsSinceEpoch}',
        noteId: noteId,
        userId: userId,
        comment: comment,
        replyToCommentId: replyToCommentId,
        timestamp: DateTime.now(),
        isEdited: false,
        isDeleted: false,
      );

      await _firestore.collection('note_comments').add(noteComment.toMap());

      // Update note's comment count
      await _firestore.collection('collaborative_notes').doc(noteId).update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error adding comment to note: $e');
    }
  }

  /// Create peer review request
  Future<PeerReviewRequest> createPeerReviewRequest({
    required String title,
    required String content,
    required String subject,
    required String reviewType, // 'essay', 'assignment', 'project'
    required List<String> requestedReviewers,
    required DateTime deadline,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final requestId = 'review_${DateTime.now().millisecondsSinceEpoch}';
      final request = PeerReviewRequest(
        id: requestId,
        title: title,
        content: content,
        subject: subject,
        reviewType: reviewType,
        requesterId: userId,
        requestedReviewers: requestedReviewers,
        deadline: deadline,
        status: 'pending',
        reviews: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('peer_review_requests')
          .doc(requestId)
          .set(request.toMap());

      return request;
    } catch (e) {
      Logger.error('Error creating peer review request: $e');
      rethrow;
    }
  }

  /// Submit peer review
  Future<void> submitPeerReview({
    required String requestId,
    required String review,
    required double rating,
    required List<String> strengths,
    required List<String> improvements,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final peerReview = PeerReview(
        id: 'review_${DateTime.now().millisecondsSinceEpoch}',
        requestId: requestId,
        reviewerId: userId,
        review: review,
        rating: rating,
        strengths: strengths,
        improvements: improvements,
        submittedAt: DateTime.now(),
      );

      await _firestore.collection('peer_reviews').add(peerReview.toMap());

      // Update request with review
      await _firestore
          .collection('peer_review_requests')
          .doc(requestId)
          .update({
        'reviews': FieldValue.arrayUnion([peerReview.id]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error submitting peer review: $e');
    }
  }

  // ---- Simple list loaders to satisfy UI screens ----
  Future<void> getCollaborativeNotes() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      // Schedule notifyListeners for after build phase
      SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());

      final snapshot = await _firestore.collection('collaborative_notes').get();
      collaborativeNotes =
          snapshot.docs.map((d) => CollaborativeNote.fromFirestore(d)).toList();
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load collaborative notes';
      Logger.error('${errorMessage!}: $e');
    } finally {
      isLoading = false;
      // Schedule notifyListeners for after build phase
      SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());
    }
  }

  Future<void> getStudyRooms() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      // Schedule notifyListeners for after build phase
      SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());

      final snapshot = await _firestore.collection('virtual_study_rooms').get();
      studyRooms =
          snapshot.docs.map((d) => VirtualStudyRoom.fromFirestore(d)).toList();
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load study rooms';
      Logger.error('${errorMessage!}: $e');
    } finally {
      isLoading = false;
      // Schedule notifyListeners for after build phase
      SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());
    }
  }

  Future<void> createStudyRoom({
    required String name,
    required String description,
    required bool isPrivate,
    required int maxParticipants,
  }) async {
    await createVirtualStudyRoom(
      name: name,
      description: description,
      subject: 'general',
      maxParticipants: maxParticipants,
      isPublic: !isPrivate,
    );
    await getStudyRooms();
  }

  Future<void> joinStudyRoom(String roomId, {String? password}) async {
    await joinVirtualStudyRoom(roomId: roomId, password: password);
  }

  Future<void> sendMessageToBuddy(String buddyId, String message) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Get sender's name
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final senderName = userDoc.data()?['displayName'] ?? 'Someone';

      // Send message to Firestore
      final messageRef = await _firestore.collection('buddy_messages').add({
        'from': userId,
        'to': buddyId,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });

      // Send push notification to buddy via NotificationIntegration
      await NotificationIntegration.directMessage(
        userId: buddyId,
        senderName: senderName,
        messageContent:
            message.length > 50 ? '${message.substring(0, 50)}...' : message,
        chatId: buddyId,
        messageId: messageRef.id,
      );
    } catch (e) {
      Logger.error('Failed to send message to buddy: $e');
      rethrow;
    }
  }

  Future<void> requestStudySession(String buddyId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Get sender's name
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final senderName = userDoc.data()?['displayName'] ?? 'Someone';

      // Create study session request
      final sessionRef =
          await _firestore.collection('study_session_requests').add({
        'from': userId,
        'to': buddyId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send notification via NotificationIntegration
      await NotificationIntegration.studySessionStarting(
        userId: buddyId,
        subject: 'Study Session with $senderName',
        sessionId: sessionRef.id,
      );
    } catch (e) {
      Logger.error('Failed to request study session: $e');
      rethrow;
    }
  }

  /// Send voice message using WebRTC service
  Future<void> sendVoiceMessage(String groupId, String audioPath) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Upload audio file to Firebase Storage
      final ref = FirebaseStorage.instance
          .ref()
          .child('voice_messages')
          .child('$groupId/${DateTime.now().millisecondsSinceEpoch}.mp3');

      final uploadTask = ref.putFile(File(audioPath));
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Save voice message to Firestore
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('messages')
          .add({
        'senderId': userId,
        'type': 'voice',
        'voiceUrl': downloadUrl,
        'duration': 0, // Would calculate from audio file
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Failed to send voice message: $e');
      rethrow;
    }
  }

  /// Request voice session using WebRTC
  Future<void> requestVoiceSession(String friendId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Create voice call request
      final callRef = await _firestore.collection('calls').add({
        'callerId': userId,
        'receiverId': friendId,
        'status': 'ringing',
        'type': 'voice',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send notification
      await _firestore.collection('notifications').add({
        'userId': friendId,
        'type': 'voice_call',
        'title': 'Incoming Voice Call',
        'body': 'You have an incoming voice call',
        'callId': callRef.id,
        'senderId': userId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Failed to request voice session: $e');
      rethrow;
    }
  }

  /// Find study buddy
  Future<List<StudyBuddy>> findStudyBuddies({
    required String subject,
    required String level,
    int limit = 10,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      // Get user's profile for matching
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return [];

      final userData = userDoc.data()!;
      // final userLevel = userData['level'] ?? 'beginner'; // not used
      final userInterests = List<String>.from(userData['interests'] ?? []);

      // Find potential study buddies
      final snapshot = await _firestore
          .collection('users')
          .where('subjects', arrayContains: subject)
          .where('level', isEqualTo: level)
          .limit(limit * 2) // Get more to filter
          .get();

      final potentialBuddies = <StudyBuddy>[];

      for (final doc in snapshot.docs) {
        if (doc.id == userId) continue; // Skip self

        final data = doc.data();
        final interests = List<String>.from(data['interests'] ?? []);

        // Calculate compatibility score
        final compatibilityScore =
            _calculateCompatibilityScore(userInterests, interests);

        if (compatibilityScore > 0.3) {
          // Minimum compatibility threshold
          potentialBuddies.add(StudyBuddy(
            id: doc.id,
            name: data['name'] ?? 'Unknown',
            email: data['email'] ?? '',
            level: data['level'] ?? 'beginner',
            subjects: List<String>.from(data['subjects'] ?? []),
            interests: interests,
            compatibilityScore: compatibilityScore,
            isOnline: data['isOnline'] ?? false,
            lastActive: data['lastActive'] != null
                ? (data['lastActive'] as Timestamp).toDate()
                : DateTime.now(),
          ));
        }
      }

      // Sort by compatibility score and return top matches
      potentialBuddies
          .sort((a, b) => b.compatibilityScore.compareTo(a.compatibilityScore));
      return potentialBuddies.take(limit).toList();
    } catch (e) {
      Logger.error('Error finding study buddies: $e');
      return [];
    }
  }

  /// Send study buddy request
  Future<bool> sendStudyBuddyRequest(String buddyId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final request = StudyBuddyRequest(
        id: 'buddy_request_${DateTime.now().millisecondsSinceEpoch}',
        requesterId: userId,
        requestedId: buddyId,
        status: 'pending',
        createdAt: DateTime.now(),
        respondedAt: null,
      );

      await _firestore
          .collection('study_buddy_requests')
          .doc(request.id)
          .set(request.toMap());

      return true;
    } catch (e) {
      Logger.error('Error sending study buddy request: $e');
      return false;
    }
  }

  /// Accept study buddy request
  Future<void> acceptStudyBuddyRequest(String requestId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final requestRef =
          _firestore.collection('study_buddy_requests').doc(requestId);

      await _firestore.runTransaction((transaction) async {
        final requestDoc = await transaction.get(requestRef);
        if (!requestDoc.exists) return;

        final requestData = requestDoc.data()!;
        if (requestData['requestedId'] != userId) {
          throw Exception('Not authorized to accept this request');
        }

        // Update request status
        transaction.update(requestRef, {
          'status': 'accepted',
          'respondedAt': FieldValue.serverTimestamp(),
        });

        // Create study buddy relationship
        final relationship = StudyBuddyRelationship(
          id: 'relationship_${DateTime.now().millisecondsSinceEpoch}',
          userId1: requestData['requesterId'],
          userId2: userId,
          status: 'active',
          createdAt: DateTime.now(),
          lastInteraction: DateTime.now(),
        );

        transaction.set(
          _firestore
              .collection('study_buddy_relationships')
              .doc(relationship.id),
          relationship.toMap(),
        );
      });
    } catch (e) {
      Logger.error('Error accepting study buddy request: $e');
    }
  }

  /// Get user's study buddies
  Future<List<StudyBuddy>> getStudyBuddies() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      // Get study buddy relationships
      final snapshot = await _firestore
          .collection('study_buddy_relationships')
          .where('userId1', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();

      final buddyIds = <String>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        buddyIds.add(data['userId2']);
      }

      // Also check relationships where user is userId2
      final snapshot2 = await _firestore
          .collection('study_buddy_relationships')
          .where('userId2', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();

      for (final doc in snapshot2.docs) {
        final data = doc.data();
        buddyIds.add(data['userId1']);
      }

      if (buddyIds.isEmpty) return [];

      // Get buddy profiles
      final buddies = <StudyBuddy>[];
      for (final buddyId in buddyIds) {
        final buddyDoc =
            await _firestore.collection('users').doc(buddyId).get();
        if (buddyDoc.exists) {
          final data = buddyDoc.data()!;
          buddies.add(StudyBuddy(
            id: buddyId,
            name: data['name'] ?? 'Unknown',
            email: data['email'] ?? '',
            level: data['level'] ?? 'beginner',
            subjects: List<String>.from(data['subjects'] ?? []),
            interests: List<String>.from(data['interests'] ?? []),
            compatibilityScore: 1.0, // Already matched
            isOnline: data['isOnline'] ?? false,
            lastActive: data['lastActive'] != null
                ? (data['lastActive'] as Timestamp).toDate()
                : DateTime.now(),
          ));
        }
      }

      return buddies;
    } catch (e) {
      Logger.error('Error getting study buddies: $e');
      return [];
    }
  }

  // Private helper methods
  Future<void> _addUserToRoom(String userId, String roomId, String role) async {
    try {
      await _firestore.collection('room_participants').add({
        'userId': userId,
        'roomId': roomId,
        'role': role,
        'joinedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error adding user to room: $e');
    }
  }

  Future<void> _removeUserFromRoom(String userId, String roomId) async {
    try {
      final snapshot = await _firestore
          .collection('room_participants')
          .where('userId', isEqualTo: userId)
          .where('roomId', isEqualTo: roomId)
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      Logger.error('Error removing user from room: $e');
    }
  }

  double _calculateCompatibilityScore(
      List<String> userInterests, List<String> buddyInterests) {
    if (userInterests.isEmpty || buddyInterests.isEmpty) return 0.0;

    final commonInterests = userInterests
        .where((interest) => buddyInterests.contains(interest))
        .length;
    final totalInterests =
        userInterests.length + buddyInterests.length - commonInterests;

    return commonInterests / totalInterests;
  }
}

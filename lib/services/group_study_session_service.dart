import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/group_study_session.dart';
import '../models/groups/group_message.dart';
import '../utils/logger.dart';
import 'group_chat_service.dart';

/// Service for managing group study sessions
class GroupStudySessionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GroupChatService _groupChatService = GroupChatService();

  /// Create a new study session
  Future<GroupStudySession> createSession({
    required String groupId,
    required String hostId,
    required String hostName,
    required String deckId,
    required String deckName,
    required String subject,
    required List<String> flashcardIds,
    int maxParticipants = 10,
    int cardTimeLimit = 30,
    bool autoAdvance = true,
  }) async {
    try {
      final session = GroupStudySession(
        id: '',
        groupId: groupId,
        hostId: hostId,
        deckId: deckId,
        deckName: deckName,
        subject: subject,
        flashcardIds: flashcardIds,
        createdAt: DateTime.now(),
        maxParticipants: maxParticipants,
        cardTimeLimit: cardTimeLimit,
        autoAdvance: autoAdvance,
        participants: {
          hostId: SessionParticipant(
            userId: hostId,
            userName: hostName,
            joinedAt: DateTime.now(),
            isReady: true, // Host is auto-ready
          ),
        },
      );

      final docRef = await _firestore
          .collection('groupStudySessions')
          .add(session.toFirestore());

      final createdSession = session.copyWith(id: docRef.id);

      // Send invitation message to group chat
      await _groupChatService.sendMessage(
        groupId: groupId,
        senderId: hostId,
        content: '$hostName started a study session: $deckName',
        type: MessageType.system,
        metadata: {
          'sessionId': docRef.id,
          'action': 'session_created',
          'deckName': deckName,
          'cardCount': flashcardIds.length,
        },
      );

      Logger.info('Study session created: ${docRef.id}');
      return createdSession;
    } catch (e) {
      Logger.error('Error creating study session: $e');
      rethrow;
    }
  }

  /// Join an existing session
  Future<void> joinSession({
    required String sessionId,
    required String userId,
    required String userName,
    String? userAvatar,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final session = GroupStudySession.fromFirestore(sessionDoc);

      if (session.status != SessionStatus.waiting) {
        throw Exception('Session already started');
      }

      if (session.isFull) {
        throw Exception('Session is full');
      }

      if (session.participants.containsKey(userId)) {
        throw Exception('Already in session');
      }

      final participant = SessionParticipant(
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
        joinedAt: DateTime.now(),
      );

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'participants.$userId': participant.toFirestore(),
      });

      // Send join notification
      await _groupChatService.sendMessage(
        groupId: session.groupId,
        senderId: 'system',
        content: '$userName joined the study session',
        type: MessageType.system,
        metadata: {'sessionId': sessionId, 'action': 'user_joined'},
      );

      Logger.info('User $userId joined session $sessionId');
    } catch (e) {
      Logger.error('Error joining session: $e');
      rethrow;
    }
  }

  /// Leave a session
  Future<void> leaveSession({
    required String sessionId,
    required String userId,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) return;

      final session = GroupStudySession.fromFirestore(sessionDoc);

      // If host leaves, cancel session
      if (session.isHost(userId)) {
        await cancelSession(sessionId: sessionId, hostId: userId);
        return;
      }

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'participants.$userId': FieldValue.delete(),
      });

      Logger.info('User $userId left session $sessionId');
    } catch (e) {
      Logger.error('Error leaving session: $e');
      rethrow;
    }
  }

  /// Start the session (host only)
  Future<void> startSession({
    required String sessionId,
    required String hostId,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final session = GroupStudySession.fromFirestore(sessionDoc);

      if (!session.isHost(hostId)) {
        throw Exception('Only host can start session');
      }

      if (session.status != SessionStatus.waiting) {
        throw Exception('Session already started');
      }

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'status': SessionStatus.active.name,
        'startedAt': FieldValue.serverTimestamp(),
      });

      // Send start notification
      await _groupChatService.sendMessage(
        groupId: session.groupId,
        senderId: 'system',
        content: 'Study session started! 📚',
        type: MessageType.system,
        metadata: {'sessionId': sessionId, 'action': 'session_started'},
      );

      Logger.info('Session $sessionId started');
    } catch (e) {
      Logger.error('Error starting session: $e');
      rethrow;
    }
  }

  /// Submit answer for current card
  Future<void> submitAnswer({
    required String sessionId,
    required String userId,
    required String cardId,
    required bool isCorrect,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final session = GroupStudySession.fromFirestore(sessionDoc);
      final participant = session.participants[userId];

      if (participant == null) {
        throw Exception('Not a participant');
      }

      // Update participant stats
      final updatedParticipant = participant.copyWith(
        correctAnswers: isCorrect
            ? participant.correctAnswers + 1
            : participant.correctAnswers,
        incorrectAnswers: !isCorrect
            ? participant.incorrectAnswers + 1
            : participant.incorrectAnswers,
        answeredCardIds: [...participant.answeredCardIds, cardId],
      );

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'participants.$userId': updatedParticipant.toFirestore(),
      });

      // Check if all participants answered and auto-advance is enabled
      final updatedSession = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();
      final currentSession = GroupStudySession.fromFirestore(updatedSession);

      if (currentSession.autoAdvance &&
          currentSession.allParticipantsAnswered) {
        // Small delay before auto-advancing
        await Future.delayed(const Duration(seconds: 2));
        await advanceCard(sessionId: sessionId);
      }

      Logger.info('User $userId submitted answer for card $cardId');
    } catch (e) {
      Logger.error('Error submitting answer: $e');
      rethrow;
    }
  }

  /// Skip current card (no answer)
  Future<void> skipCard({
    required String sessionId,
    required String userId,
    required String cardId,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final session = GroupStudySession.fromFirestore(sessionDoc);
      final participant = session.participants[userId];

      if (participant == null) {
        throw Exception('Not a participant');
      }

      final updatedParticipant = participant.copyWith(
        skippedAnswers: participant.skippedAnswers + 1,
        answeredCardIds: [...participant.answeredCardIds, cardId],
      );

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'participants.$userId': updatedParticipant.toFirestore(),
      });

      Logger.info('User $userId skipped card $cardId');
    } catch (e) {
      Logger.error('Error skipping card: $e');
      rethrow;
    }
  }

  /// Advance to next card (host only or auto-advance)
  Future<void> advanceCard({required String sessionId}) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }

      final session = GroupStudySession.fromFirestore(sessionDoc);

      if (session.isLastCard) {
        await completeSession(sessionId: sessionId);
        return;
      }

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'currentCardIndex': session.currentCardIndex + 1,
      });

      Logger.info(
          'Session $sessionId advanced to card ${session.currentCardIndex + 1}');
    } catch (e) {
      Logger.error('Error advancing card: $e');
      rethrow;
    }
  }

  /// Complete the session
  Future<void> completeSession({required String sessionId}) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) return;

      final session = GroupStudySession.fromFirestore(sessionDoc);

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'status': SessionStatus.completed.name,
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Send completion notification with stats
      final topPerformer = session.participants.values
          .reduce((a, b) => a.correctAnswers > b.correctAnswers ? a : b);

      await _groupChatService.sendMessage(
        groupId: session.groupId,
        senderId: 'system',
        content:
            'Study session completed! 🎉\nTop performer: ${topPerformer.userName} (${topPerformer.correctAnswers}/${session.totalCards} correct)',
        type: MessageType.system,
        metadata: {
          'sessionId': sessionId,
          'action': 'session_completed',
          'topPerformer': topPerformer.userId,
        },
      );

      Logger.info('Session $sessionId completed');
    } catch (e) {
      Logger.error('Error completing session: $e');
      rethrow;
    }
  }

  /// Cancel the session (host only)
  Future<void> cancelSession({
    required String sessionId,
    required String hostId,
  }) async {
    try {
      final sessionDoc = await _firestore
          .collection('groupStudySessions')
          .doc(sessionId)
          .get();

      if (!sessionDoc.exists) return;

      final session = GroupStudySession.fromFirestore(sessionDoc);

      if (!session.isHost(hostId)) {
        throw Exception('Only host can cancel session');
      }

      await _firestore.collection('groupStudySessions').doc(sessionId).update({
        'status': SessionStatus.cancelled.name,
      });

      // Send cancellation notification
      await _groupChatService.sendMessage(
        groupId: session.groupId,
        senderId: 'system',
        content: 'Study session was cancelled',
        type: MessageType.system,
        metadata: {'sessionId': sessionId, 'action': 'session_cancelled'},
      );

      Logger.info('Session $sessionId cancelled');
    } catch (e) {
      Logger.error('Error cancelling session: $e');
      rethrow;
    }
  }

  /// Get session stream for real-time updates
  Stream<GroupStudySession> getSessionStream(String sessionId) {
    return _firestore
        .collection('groupStudySessions')
        .doc(sessionId)
        .snapshots()
        .map((doc) => GroupStudySession.fromFirestore(doc));
  }

  /// Get active sessions for a group
  Stream<List<GroupStudySession>> getGroupActiveSessions(String groupId) {
    return _firestore
        .collection('groupStudySessions')
        .where('groupId', isEqualTo: groupId)
        .where('status',
            whereIn: [SessionStatus.waiting.name, SessionStatus.active.name])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupStudySession.fromFirestore(doc))
            .toList());
  }

  /// Delete old completed/cancelled sessions (cleanup)
  Future<void> cleanupOldSessions({int daysOld = 7}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));
      final oldSessions = await _firestore
          .collection('groupStudySessions')
          .where('status', whereIn: [
            SessionStatus.completed.name,
            SessionStatus.cancelled.name
          ])
          .where('createdAt', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      final batch = _firestore.batch();
      for (final doc in oldSessions.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      Logger.info('Cleaned up ${oldSessions.docs.length} old sessions');
    } catch (e) {
      Logger.error('Error cleaning up sessions: $e');
    }
  }
}

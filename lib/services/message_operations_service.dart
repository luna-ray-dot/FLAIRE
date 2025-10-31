import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../utils/logger.dart';

/// Service for ChatGPT-style message operations
/// Handles: share, feedback, pin, regeneration tracking
class MessageOperationsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Uuid _uuid = const Uuid();

  /// Generate shareable link for a message
  /// Returns a unique token that can be used to access the message publicly
  Future<String> generateShareLink(String messageId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final shareToken = _uuid.v4();
      final messageRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId);

      // Update message with share token
      await messageRef.update({
        'share_token': shareToken,
        'shared_at': FieldValue.serverTimestamp(),
      });

      // Create public share record
      await _firestore.collection('shared_messages').doc(shareToken).set({
        'message_id': messageId,
        'user_id': userId,
        'created_at': FieldValue.serverTimestamp(),
        'views': 0,
      });

      Logger.info('Generated share link: $shareToken');
      return shareToken;
    } catch (e) {
      Logger.error('Failed to generate share link: $e');
      rethrow;
    }
  }

  /// Submit feedback for a message (thumbs up/down)
  Future<void> submitFeedback(String messageId, String feedbackType) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final messageRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId);

      // Update message feedback
      await messageRef.update({
        'feedback': feedbackType,
        'feedback_at': FieldValue.serverTimestamp(),
      });

      // Log feedback for analytics
      await _firestore.collection('message_feedback').add({
        'message_id': messageId,
        'user_id': userId,
        'feedback_type': feedbackType,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.info('Feedback submitted: $feedbackType for message $messageId');
    } catch (e) {
      Logger.error('Failed to submit feedback: $e');
      rethrow;
    }
  }

  /// Toggle pin status for a message
  Future<void> togglePin(String messageId, bool isPinned) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final messageRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId);

      await messageRef.update({
        'is_pinned': isPinned,
        'pinned_at': isPinned ? FieldValue.serverTimestamp() : null,
      });

      Logger.info('Message ${isPinned ? 'pinned' : 'unpinned'}: $messageId');
    } catch (e) {
      Logger.error('Failed to toggle pin: $e');
      rethrow;
    }
  }

  /// Track message regeneration
  Future<void> trackRegeneration(String messageId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final messageRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId);

      await messageRef.update({
        'regeneration_count': FieldValue.increment(1),
        'last_regenerated_at': FieldValue.serverTimestamp(),
      });

      Logger.info('Tracked regeneration for message: $messageId');
    } catch (e) {
      Logger.error('Failed to track regeneration: $e');
      rethrow;
    }
  }

  /// Report a message for inappropriate content
  Future<void> reportMessage(String messageId, String reason) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore.collection('message_reports').add({
        'message_id': messageId,
        'user_id': userId,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      Logger.info('Message reported: $messageId - Reason: $reason');
    } catch (e) {
      Logger.error('Failed to report message: $e');
      rethrow;
    }
  }

  /// Delete a message
  Future<void> deleteMessage(String messageId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final messageRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId);

      await messageRef.delete();

      Logger.info('Message deleted: $messageId');
    } catch (e) {
      Logger.error('Failed to delete message: $e');
      rethrow;
    }
  }

  /// Edit a message
  Future<void> editMessage(
      String messageId, String newContent, String originalContent) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final messageRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId);

      await messageRef.update({
        'content': newContent,
        'original_content': originalContent,
        'is_edited': true,
        'edited_at': FieldValue.serverTimestamp(),
      });

      Logger.info('Message edited: $messageId');
    } catch (e) {
      Logger.error('Failed to edit message: $e');
      rethrow;
    }
  }

  /// Get shared message by token (public access)
  Future<Map<String, dynamic>?> getSharedMessage(String shareToken) async {
    try {
      final shareDoc =
          await _firestore.collection('shared_messages').doc(shareToken).get();

      if (!shareDoc.exists) return null;

      // Increment view count
      await shareDoc.reference.update({
        'views': FieldValue.increment(1),
      });

      final messageId = shareDoc.data()?['message_id'];
      final userId = shareDoc.data()?['user_id'];

      final messageDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) return null;

      return {
        ...messageDoc.data()!,
        'views': shareDoc.data()?['views'] ?? 0,
      };
    } catch (e) {
      Logger.error('Failed to get shared message: $e');
      return null;
    }
  }

  /// Get all pinned messages
  Future<List<Map<String, dynamic>>> getPinnedMessages() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('ai_messages')
          .where('is_pinned', isEqualTo: true)
          .orderBy('pinned_at', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Failed to get pinned messages: $e');
      return [];
    }
  }
}

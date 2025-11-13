import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Replaces Node.js analytics and study session Cloud Functions
/// Handles event tracking, study sessions, and user progress updates
class AnalyticsStudyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Track event (replaces trackEvent Cloud Function)
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? properties,
    String? userId,
  }) async {
    try {
      final uid = userId ?? _auth.currentUser?.uid;
      if (uid == null) return;

      await _firestore.collection('analytics').add({
        'userId': uid,
        'eventName': eventName,
        'properties': properties ?? {},
        'timestamp': FieldValue.serverTimestamp(),
        'platform': 'mobile',
      });
    } catch (error) {
      print('Error tracking event: $error');
    }
  }

  /// Complete study session (replaces completeStudySession Cloud Function)
  Future<void> completeStudySession(
    String sessionId, {
    required int totalTimeMinutes,
    required double accuracy,
    required int cardsReviewed,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Update study session
      await _firestore.collection('study_sessions').doc(sessionId).update({
        'status': 'completed',
        'performance': {
          'totalTimeMinutes': totalTimeMinutes,
          'accuracy': accuracy,
          'cardsReviewed': cardsReviewed,
        },
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Update user stats
      await _firestore.collection('users').doc(userId).update({
        'stats.totalStudyTime': FieldValue.increment(totalTimeMinutes),
        'stats.totalStudySessions': FieldValue.increment(1),
      });

      // Update user progress
      await _firestore.collection('user_progress').doc(userId).update({
        'totalStudySessions': FieldValue.increment(1),
        'averageAccuracy': FieldValue.increment(accuracy / 100),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Track completion event
      await trackEvent('study_session_completed', properties: {
        'sessionId': sessionId,
        'totalTimeMinutes': totalTimeMinutes,
        'accuracy': accuracy,
        'cardsReviewed': cardsReviewed,
      });
    } catch (error) {
      print('Error completing study session: $error');
      rethrow;
    }
  }

  /// Create study session
  Future<String> createStudySession({
    required String documentId,
    required String subject,
    required List<String> flashcardIds,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final sessionRef = _firestore.collection('study_sessions').doc();
      await sessionRef.set({
        'id': sessionRef.id,
        'userId': userId,
        'documentId': documentId,
        'subject': subject,
        'flashcardIds': flashcardIds,
        'status': 'active',
        'startedAt': FieldValue.serverTimestamp(),
        'completedAt': null,
        'performance': null,
      });

      return sessionRef.id;
    } catch (error) {
      print('Error creating study session: $error');
      rethrow;
    }
  }

  /// Update adaptive learning (replaces updateAdaptiveLearning Cloud Function)
  Future<void> updateAdaptiveLearning({
    required String subject,
    required Map<String, dynamic> performance,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final adaptiveRef =
          _firestore.collection('adaptive_learning').doc(userId);

      // Get current data
      final doc = await adaptiveRef.get();
      if (!doc.exists) {
        await adaptiveRef.set({
          'userId': userId,
          'learningPatterns': {
            subject: [performance]
          },
          'difficultyAdjustments': {},
          'recommendations': [],
          'lastAnalyzed': FieldValue.serverTimestamp(),
        });
      } else {
        await adaptiveRef.update({
          'learningPatterns.$subject': FieldValue.arrayUnion([performance]),
          'lastAnalyzed': FieldValue.serverTimestamp(),
        });
      }
    } catch (error) {
      print('Error updating adaptive learning: $error');
    }
  }

  /// Get user analytics
  Future<List<Map<String, dynamic>>> getUserAnalytics(
    String userId, {
    int limit = 100,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('analytics')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (error) {
      print('Error getting user analytics: $error');
      return [];
    }
  }

  /// Get user study sessions
  Stream<List<Map<String, dynamic>>> userStudySessionsStream(String userId) {
    return _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .orderBy('startedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  /// Get adaptive learning profile
  Future<Map<String, dynamic>?> getAdaptiveLearningProfile(
      String userId) async {
    try {
      final doc =
          await _firestore.collection('adaptive_learning').doc(userId).get();
      return doc.data();
    } catch (error) {
      print('Error getting adaptive learning profile: $error');
      return null;
    }
  }
}

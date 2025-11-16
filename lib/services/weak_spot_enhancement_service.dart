import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/note_snippet.dart';
import '../models/weak_spot_progress.dart';

/// Weak Spot Enhancement Service
/// Provides additional features for the Review section:
/// 1. Note snippets related to weak spots
/// 2. Progress timeline for mastery improvement visualization
/// 3. Question bank for saved practice questions
class WeakSpotEnhancementService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==================== NOTE SNIPPETS ====================

  /// Get note snippets related to a topic
  /// Returns top 3 most relevant notes for the weak spot
  Future<List<NoteSnippet>> getRelatedNotes({
    required String userId,
    required String subject,
    required String topic,
  }) async {
    try {
      // First try exact topic match
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_notes')
          .where('topic', isEqualTo: topic)
          .where('subject', isEqualTo: subject)
          .orderBy('relevanceScore', descending: true)
          .limit(3)
          .get();

      // If no exact matches, try broader subject search
      if (snapshot.docs.isEmpty) {
        snapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('study_notes')
            .where('subject', isEqualTo: subject)
            .orderBy('relevanceScore', descending: true)
            .limit(3)
            .get();
      }

      return snapshot.docs
          .map((doc) => NoteSnippet.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint(
          '[WeakSpotEnhancementService] Error getting related notes: $e');
      return [];
    }
  }

  /// Save a note snippet
  Future<void> saveNoteSnippet({
    required String subject,
    required String topic,
    required String content,
    required String noteType,
    List<String> tags = const [],
    String? source,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_notes')
          .add({
        'userId': user.uid,
        'subject': subject,
        'topic': topic,
        'content': content,
        'noteType': noteType,
        'tags': tags,
        'source': source ?? 'manual',
        'relevanceScore': 75, // Default relevance
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[WeakSpotEnhancementService] Error saving note snippet: $e');
    }
  }

  /// Auto-generate note snippet from weak spot
  /// Creates AI-generated summary when weak spot is first detected
  Future<void> generateAutoNoteForWeakSpot({
    required String subject,
    required String topic,
    required List<String> commonMistakes,
    required List<String> recommendations,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Create summary note
      final summaryContent = '''
📌 Key Focus Areas:
${recommendations.take(3).map((r) => '• $r').join('\n')}

⚠️ Common Mistakes:
${commonMistakes.take(3).map((m) => '• $m').join('\n')}

💡 Remember: Practice consistently to improve mastery!
''';

      await saveNoteSnippet(
        subject: subject,
        topic: topic,
        content: summaryContent,
        noteType: 'summary',
        tags: ['auto_generated', 'weak_spot'],
        source: 'ai_generated',
      );
    } catch (e) {
      debugPrint('[WeakSpotEnhancementService] Error generating auto note: $e');
    }
  }

  // ==================== PROGRESS TIMELINE ====================

  /// Get progress timeline for a weak spot
  /// Returns mastery history for the last 30 days
  Future<List<WeakSpotProgress>> getProgressTimeline({
    required String userId,
    required String subject,
    required String topic,
  }) async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('weak_spot_progress')
          .where('subject', isEqualTo: subject)
          .where('topic', isEqualTo: topic)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .orderBy('timestamp', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => WeakSpotProgress.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint(
          '[WeakSpotEnhancementService] Error getting progress timeline: $e');
      return [];
    }
  }

  /// Record progress entry
  /// Called after each practice session, exam, or study activity
  Future<void> recordProgress({
    required String subject,
    required String topic,
    required double masteryLevel,
    required String activityType,
    int questionsAttempted = 0,
    int questionsCorrect = 0,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final accuracy =
          questionsAttempted > 0 ? questionsCorrect / questionsAttempted : 0.0;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('weak_spot_progress')
          .add({
        'userId': user.uid,
        'subject': subject,
        'topic': topic,
        'masteryLevel': masteryLevel,
        'timestamp': FieldValue.serverTimestamp(),
        'activityType': activityType,
        'questionsAttempted': questionsAttempted,
        'questionsCorrect': questionsCorrect,
        'accuracy': accuracy,
      });
    } catch (e) {
      debugPrint('[WeakSpotEnhancementService] Error recording progress: $e');
    }
  }

  // ==================== QUESTION BANK ====================

  /// Save a practice question for later review
  Future<void> savePracticeQuestion({
    required String subject,
    required String topic,
    required String question,
    required List<String> options,
    required String correctAnswer,
    required String explanation,
    required String userAnswer,
    required bool isCorrect,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('weak_spot_questions')
          .add({
        'userId': user.uid,
        'subject': subject,
        'topic': topic,
        'question': question,
        'options': options,
        'correctAnswer': correctAnswer,
        'explanation': explanation,
        'userAnswer': userAnswer,
        'isCorrect': isCorrect,
        'attemptedAt': FieldValue.serverTimestamp(),
        'reviewCount': 0,
        'lastReviewed': null,
      });
    } catch (e) {
      debugPrint(
          '[WeakSpotEnhancementService] Error saving practice question: $e');
    }
  }

  /// Get saved questions for a topic
  Future<List<Map<String, dynamic>>> getSavedQuestions({
    required String userId,
    required String subject,
    required String topic,
    bool incorrectOnly = false,
  }) async {
    try {
      Query query = _firestore
          .collection('users')
          .doc(userId)
          .collection('weak_spot_questions')
          .where('subject', isEqualTo: subject)
          .where('topic', isEqualTo: topic);

      if (incorrectOnly) {
        query = query.where('isCorrect', isEqualTo: false);
      }

      final snapshot =
          await query.orderBy('attemptedAt', descending: true).limit(20).get();

      return snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList();
    } catch (e) {
      debugPrint(
          '[WeakSpotEnhancementService] Error getting saved questions: $e');
      return [];
    }
  }

  /// Update question review count
  Future<void> markQuestionReviewed(String questionId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('weak_spot_questions')
          .doc(questionId)
          .update({
        'reviewCount': FieldValue.increment(1),
        'lastReviewed': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint(
          '[WeakSpotEnhancementService] Error marking question reviewed: $e');
    }
  }

  // ==================== STATISTICS ====================

  /// Get weak spot statistics
  Future<Map<String, dynamic>> getWeakSpotStatistics({
    required String userId,
    required String subject,
    required String topic,
  }) async {
    try {
      // Get progress data
      final progressList = await getProgressTimeline(
        userId: userId,
        subject: subject,
        topic: topic,
      );

      if (progressList.isEmpty) {
        return {
          'totalPracticeSessions': 0,
          'totalQuestionsAttempted': 0,
          'averageAccuracy': 0.0,
          'improvementRate': 0.0,
          'lastPracticeDate': null,
        };
      }

      // Calculate statistics
      final totalSessions = progressList.length;
      final totalQuestions =
          progressList.fold<int>(0, (total, p) => total + p.questionsAttempted);
      final totalCorrect =
          progressList.fold<int>(0, (total, p) => total + p.questionsCorrect);
      final avgAccuracy =
          totalQuestions > 0 ? totalCorrect / totalQuestions : 0.0;

      // Calculate improvement rate (first vs last mastery)
      final firstMastery = progressList.first.masteryLevel;
      final lastMastery = progressList.last.masteryLevel;
      final improvementRate = lastMastery - firstMastery;

      return {
        'totalPracticeSessions': totalSessions,
        'totalQuestionsAttempted': totalQuestions,
        'averageAccuracy': (avgAccuracy * 100).round(),
        'improvementRate': (improvementRate * 100).round(),
        'lastPracticeDate': progressList.last.timestamp,
        'firstMastery': (firstMastery * 100).round(),
        'currentMastery': (lastMastery * 100).round(),
      };
    } catch (e) {
      debugPrint(
          '[WeakSpotEnhancementService] Error getting weak spot statistics: $e');
      return {};
    }
  }
}

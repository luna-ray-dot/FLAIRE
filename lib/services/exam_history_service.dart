import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Exam History & Analytics Service
///
/// Provides complete exam tracking with history, analysis, and insights
/// No mock data - all data from Firestore
class ExamHistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Save completed exam to history
  Future<void> saveExamToHistory({
    required String examId,
    required int score,
    required int totalQuestions,
    required int correctAnswers,
    required Duration timeTaken,
    required Map<String, dynamic> answers,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore.collection('exam_history').add({
        'userId': userId,
        'examId': examId,
        'score': score,
        'totalQuestions': totalQuestions,
        'correctAnswers': correctAnswers,
        'accuracy': (correctAnswers / totalQuestions) * 100,
        'timeTaken': timeTaken.inSeconds,
        'answers': answers,
        'completedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Exam saved to history: $examId');
    } catch (e) {
      Logger.error('Error saving exam to history: $e');
      rethrow;
    }
  }

  /// Get user's exam history
  Stream<List<Map<String, dynamic>>> watchExamHistory() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      return _firestore
          .collection('exam_history')
          .where('userId', isEqualTo: userId)
          .orderBy('completedAt', descending: true)
          .limit(50)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
      });
    } catch (e) {
      Logger.error('Error watching exam history: $e');
      return Stream.value([]);
    }
  }

  /// Get exam history for specific exam
  Future<List<Map<String, dynamic>>> getExamHistory(String examId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('exam_history')
          .where('userId', isEqualTo: userId)
          .where('examId', isEqualTo: examId)
          .orderBy('completedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      Logger.error('Error getting exam history: $e');
      return [];
    }
  }

  /// Get exam performance analytics
  Future<Map<String, dynamic>> getExamAnalytics(String examId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final history = await getExamHistory(examId);

      if (history.isEmpty) {
        return {
          'attempts': 0,
          'averageScore': 0.0,
          'averageAccuracy': 0.0,
          'bestScore': 0,
          'latestScore': 0,
          'averageTime': 0,
          'improvement': 0.0,
          'trend': 'stable',
        };
      }

      // Calculate statistics
      final attempts = history.length;
      final scores = history.map((h) => h['score'] as int).toList();
      final accuracies = history.map((h) => h['accuracy'] as double).toList();
      final times = history.map((h) => h['timeTaken'] as int).toList();

      final averageScore = scores.reduce((a, b) => a + b) / attempts;
      final averageAccuracy = accuracies.reduce((a, b) => a + b) / attempts;
      final bestScore = scores.reduce((a, b) => a > b ? a : b);
      final latestScore = scores.first;
      final averageTime = times.reduce((a, b) => a + b) ~/ attempts;

      // Calculate improvement (compare last 3 to first 3)
      double improvement = 0.0;
      String trend = 'stable';

      if (attempts >= 3) {
        final recentAvg = scores.take(3).reduce((a, b) => a + b) / 3;
        final earliestAvg = scores.reversed.take(3).reduce((a, b) => a + b) / 3;
        improvement = recentAvg - earliestAvg;

        if (improvement > 5) {
          trend = 'improving';
        } else if (improvement < -5) {
          trend = 'declining';
        }
      }

      return {
        'attempts': attempts,
        'averageScore': double.parse(averageScore.toStringAsFixed(1)),
        'averageAccuracy': double.parse(averageAccuracy.toStringAsFixed(1)),
        'bestScore': bestScore,
        'latestScore': latestScore,
        'averageTime': averageTime,
        'improvement': double.parse(improvement.toStringAsFixed(1)),
        'trend': trend,
      };
    } catch (e) {
      Logger.error('Error getting exam analytics: $e');
      return {
        'attempts': 0,
        'averageScore': 0.0,
        'averageAccuracy': 0.0,
        'bestScore': 0,
        'latestScore': 0,
        'averageTime': 0,
        'improvement': 0.0,
        'trend': 'stable',
      };
    }
  }

  /// Get overall exam statistics
  Future<Map<String, dynamic>> getOverallStats() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('exam_history')
          .where('userId', isEqualTo: userId)
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'totalExams': 0,
          'totalAttempts': 0,
          'averageScore': 0.0,
          'averageAccuracy': 0.0,
          'totalTimeSpent': 0,
          'uniqueExams': 0,
        };
      }

      final docs = snapshot.docs.map((d) => d.data()).toList();
      final totalAttempts = docs.length;
      final scores = docs.map((d) => d['score'] as int).toList();
      final accuracies = docs.map((d) => d['accuracy'] as double).toList();
      final times = docs.map((d) => d['timeTaken'] as int).toList();
      final uniqueExams = docs.map((d) => d['examId'] as String).toSet().length;

      final averageScore = scores.reduce((a, b) => a + b) / totalAttempts;
      final averageAccuracy =
          accuracies.reduce((a, b) => a + b) / totalAttempts;
      final totalTime = times.reduce((a, b) => a + b);

      return {
        'totalExams': uniqueExams,
        'totalAttempts': totalAttempts,
        'averageScore': double.parse(averageScore.toStringAsFixed(1)),
        'averageAccuracy': double.parse(averageAccuracy.toStringAsFixed(1)),
        'totalTimeSpent': totalTime,
        'uniqueExams': uniqueExams,
      };
    } catch (e) {
      Logger.error('Error getting overall stats: $e');
      return {
        'totalExams': 0,
        'totalAttempts': 0,
        'averageScore': 0.0,
        'averageAccuracy': 0.0,
        'totalTimeSpent': 0,
        'uniqueExams': 0,
      };
    }
  }

  /// Get weak topics from exam history
  Future<List<Map<String, dynamic>>> getWeakTopics() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('exam_history')
          .where('userId', isEqualTo: userId)
          .orderBy('completedAt', descending: true)
          .limit(20)
          .get();

      // Analyze answers to find weak topics
      final Map<String, Map<String, int>> topicStats = {};

      for (final doc in snapshot.docs) {
        final answers = doc.data()['answers'] as Map<String, dynamic>?;
        if (answers == null) continue;

        for (final entry in answers.entries) {
          final questionData = entry.value as Map<String, dynamic>?;
          if (questionData == null) continue;

          final topic = questionData['topic'] as String? ?? 'Unknown';
          final correct = questionData['correct'] as bool? ?? false;

          if (!topicStats.containsKey(topic)) {
            topicStats[topic] = {'correct': 0, 'total': 0};
          }

          topicStats[topic]!['total'] = topicStats[topic]!['total']! + 1;
          if (correct) {
            topicStats[topic]!['correct'] = topicStats[topic]!['correct']! + 1;
          }
        }
      }

      // Convert to list and calculate accuracy
      final weakTopics = topicStats.entries.map((entry) {
        final correct = entry.value['correct']!;
        final total = entry.value['total']!;
        final accuracy = (correct / total) * 100;

        return {
          'topic': entry.key,
          'accuracy': double.parse(accuracy.toStringAsFixed(1)),
          'total': total,
          'correct': correct,
        };
      }).toList();

      // Sort by accuracy (lowest first)
      weakTopics.sort((a, b) =>
          (a['accuracy'] as double).compareTo(b['accuracy'] as double));

      // Return top 5 weakest topics with at least 3 attempts
      return weakTopics.where((t) => (t['total'] as int) >= 3).take(5).toList();
    } catch (e) {
      Logger.error('Error getting weak topics: $e');
      return [];
    }
  }
}

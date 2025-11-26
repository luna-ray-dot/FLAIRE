import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Manages adaptive difficulty adjustment based on user performance
class AdaptiveDifficultyService {
  factory AdaptiveDifficultyService() => _instance;
  AdaptiveDifficultyService._internal();
  static final AdaptiveDifficultyService _instance =
      AdaptiveDifficultyService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Rolling window size for tracking recent performance
  static const int _windowSize = 10;

  // Accuracy thresholds for difficulty adjustment
  static const double _increaseThreshold = 0.80; // 80%+
  static const double _decreaseThreshold = 0.50; // <50%

  /// Get current adaptive difficulty level for a user and topic
  Future<String> getAdaptiveDifficulty({
    required String userId,
    required String topic,
    String defaultDifficulty = 'medium',
  }) async {
    try {
      final doc = await _firestore
          .collection('adaptive_difficulty')
          .doc('${userId}_$topic')
          .get();

      if (!doc.exists) {
        return defaultDifficulty;
      }

      final data = doc.data()!;
      return data['currentDifficulty'] ?? defaultDifficulty;
    } catch (e) {
      Logger.error('Error getting adaptive difficulty: $e');
      return defaultDifficulty;
    }
  }

  /// Update difficulty based on recent performance
  Future<String> updateAdaptiveDifficulty({
    required String userId,
    required String topic,
    required bool wasCorrect,
  }) async {
    try {
      final docRef =
          _firestore.collection('adaptive_difficulty').doc('${userId}_$topic');

      final doc = await docRef.get();

      // Initialize if doesn't exist
      if (!doc.exists) {
        await docRef.set({
          'userId': userId,
          'topic': topic,
          'currentDifficulty': 'medium',
          'recentAnswers': [wasCorrect],
          'totalAttempts': 1,
          'totalCorrect': wasCorrect ? 1 : 0,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        return 'medium';
      }

      // Get current data
      final data = doc.data()!;
      final currentDifficulty = data['currentDifficulty'] ?? 'medium';
      final recentAnswers = List<bool>.from(data['recentAnswers'] ?? []);
      final totalAttempts = (data['totalAttempts'] ?? 0) as int;
      final totalCorrect = (data['totalCorrect'] ?? 0) as int;

      // Add new answer to rolling window
      recentAnswers.add(wasCorrect);
      if (recentAnswers.length > _windowSize) {
        recentAnswers.removeAt(0); // Keep only last 10
      }

      // Calculate accuracy for rolling window
      final windowCorrect = recentAnswers.where((answer) => answer).length;
      final windowAccuracy =
          recentAnswers.isEmpty ? 0.0 : windowCorrect / recentAnswers.length;

      // Determine new difficulty
      final newDifficulty = _calculateNewDifficulty(
        currentDifficulty: currentDifficulty,
        windowAccuracy: windowAccuracy,
        totalAttempts: totalAttempts + 1,
      );

      // Log difficulty change
      if (newDifficulty != currentDifficulty) {
        Logger.info(
            'Difficulty adjusted for $userId/$topic: $currentDifficulty → $newDifficulty (accuracy: ${(windowAccuracy * 100).toStringAsFixed(1)}%)');
      }

      // Update Firestore
      await docRef.update({
        'currentDifficulty': newDifficulty,
        'recentAnswers': recentAnswers,
        'totalAttempts': totalAttempts + 1,
        'totalCorrect': totalCorrect + (wasCorrect ? 1 : 0),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      return newDifficulty;
    } catch (e) {
      Logger.error('Error updating adaptive difficulty: $e');
      return 'medium'; // Fallback to medium
    }
  }

  /// Calculate new difficulty level based on performance
  String _calculateNewDifficulty({
    required String currentDifficulty,
    required double windowAccuracy,
    required int totalAttempts,
  }) {
    // Need at least 5 attempts before adjusting
    if (totalAttempts < 5) {
      return currentDifficulty;
    }

    // Get difficulty levels in order
    const difficulties = ['easy', 'medium', 'hard', 'expert'];
    final currentIndex = difficulties.indexOf(currentDifficulty);

    // If not found, default to medium
    if (currentIndex == -1) {
      return 'medium';
    }

    // Check if should increase difficulty
    if (windowAccuracy >= _increaseThreshold) {
      // Don't go beyond expert
      if (currentIndex < difficulties.length - 1) {
        return difficulties[currentIndex + 1];
      }
    }

    // Check if should decrease difficulty
    if (windowAccuracy < _decreaseThreshold) {
      // Don't go below easy
      if (currentIndex > 0) {
        return difficulties[currentIndex - 1];
      }
    }

    // No change needed
    return currentDifficulty;
  }

  /// Get all adaptive difficulty levels for a user
  Future<Map<String, String>> getAllAdaptiveDifficulties(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('adaptive_difficulty')
          .where('userId', isEqualTo: userId)
          .get();

      final difficulties = <String, String>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final topic = data['topic'] ?? '';
        final difficulty = data['currentDifficulty'] ?? 'medium';
        if (topic.isNotEmpty) {
          difficulties[topic] = difficulty;
        }
      }

      return difficulties;
    } catch (e) {
      Logger.error('Error getting all adaptive difficulties: $e');
      return {};
    }
  }

  /// Get performance stats for a topic
  Future<Map<String, dynamic>> getTopicPerformanceStats({
    required String userId,
    required String topic,
  }) async {
    try {
      final doc = await _firestore
          .collection('adaptive_difficulty')
          .doc('${userId}_$topic')
          .get();

      if (!doc.exists) {
        return {
          'currentDifficulty': 'medium',
          'totalAttempts': 0,
          'totalCorrect': 0,
          'accuracy': 0.0,
          'recentAccuracy': 0.0,
        };
      }

      final data = doc.data()!;
      final totalAttempts = (data['totalAttempts'] ?? 0) as int;
      final totalCorrect = (data['totalCorrect'] ?? 0) as int;
      final recentAnswers = List<bool>.from(data['recentAnswers'] ?? []);

      final overallAccuracy =
          totalAttempts > 0 ? totalCorrect / totalAttempts : 0.0;

      final recentCorrect = recentAnswers.where((answer) => answer).length;
      final recentAccuracy =
          recentAnswers.isEmpty ? 0.0 : recentCorrect / recentAnswers.length;

      return {
        'currentDifficulty': data['currentDifficulty'] ?? 'medium',
        'totalAttempts': totalAttempts,
        'totalCorrect': totalCorrect,
        'accuracy': overallAccuracy,
        'recentAccuracy': recentAccuracy,
        'recentAnswers': recentAnswers.length,
      };
    } catch (e) {
      Logger.error('Error getting topic performance stats: $e');
      return {
        'currentDifficulty': 'medium',
        'totalAttempts': 0,
        'totalCorrect': 0,
        'accuracy': 0.0,
        'recentAccuracy': 0.0,
      };
    }
  }

  /// Reset adaptive difficulty for a topic (useful for testing or user request)
  Future<void> resetTopicDifficulty({
    required String userId,
    required String topic,
    String newDifficulty = 'medium',
  }) async {
    try {
      final docRef =
          _firestore.collection('adaptive_difficulty').doc('${userId}_$topic');

      await docRef.set({
        'userId': userId,
        'topic': topic,
        'currentDifficulty': newDifficulty,
        'recentAnswers': [],
        'totalAttempts': 0,
        'totalCorrect': 0,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info(
          'Reset adaptive difficulty for $userId/$topic to $newDifficulty');
    } catch (e) {
      Logger.error('Error resetting topic difficulty: $e');
    }
  }

  /// Alias for resetTopicDifficulty (for consistency)
  Future<void> resetDifficulty({
    required String userId,
    required String topic,
  }) async {
    return resetTopicDifficulty(userId: userId, topic: topic);
  }

  /// Set manual difficulty override for a topic
  Future<void> setManualDifficulty({
    required String userId,
    required String topic,
    required String difficulty,
  }) async {
    try {
      final docRef =
          _firestore.collection('adaptive_difficulty').doc('${userId}_$topic');

      final doc = await docRef.get();

      if (doc.exists) {
        await docRef.update({
          'currentDifficulty': difficulty,
          'manualOverride': true,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        await docRef.set({
          'userId': userId,
          'topic': topic,
          'currentDifficulty': difficulty,
          'manualOverride': true,
          'recentAnswers': [],
          'totalAttempts': 0,
          'totalCorrect': 0,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }

      Logger.info('Set manual difficulty for $userId/$topic to $difficulty');
    } catch (e) {
      Logger.error('Error setting manual difficulty: $e');
      rethrow;
    }
  }

  /// Get difficulty recommendation for next question
  /// This method can be used by flashcard or battle systems
  Future<String> getNextQuestionDifficulty({
    required String userId,
    required String topic,
  }) async {
    // Get current adaptive difficulty
    final difficulty = await getAdaptiveDifficulty(
      userId: userId,
      topic: topic,
    );

    // Could add more sophisticated logic here
    // For example, occasionally include easier/harder questions for variety
    return difficulty;
  }

  /// Record answer and get updated difficulty (convenience method)
  Future<Map<String, dynamic>> recordAnswerAndGetDifficulty({
    required String userId,
    required String topic,
    required bool wasCorrect,
  }) async {
    try {
      // Update difficulty
      final newDifficulty = await updateAdaptiveDifficulty(
        userId: userId,
        topic: topic,
        wasCorrect: wasCorrect,
      );

      // Get stats
      final stats = await getTopicPerformanceStats(
        userId: userId,
        topic: topic,
      );

      return {
        'newDifficulty': newDifficulty,
        'stats': stats,
        'difficultyChanged': stats['currentDifficulty'] != newDifficulty,
      };
    } catch (e) {
      Logger.error('Error recording answer and getting difficulty: $e');
      return {
        'newDifficulty': 'medium',
        'stats': {},
        'difficultyChanged': false,
      };
    }
  }
}

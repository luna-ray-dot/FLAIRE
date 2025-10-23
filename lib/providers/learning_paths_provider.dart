import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

class LearningPathsProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _myPaths = [];
  List<Map<String, dynamic>> _featuredPaths = [];
  List<Map<String, dynamic>> _popularPaths = [];
  List<Map<String, dynamic>> _recommendedPaths = [];
  Map<String, dynamic> _userProgress = {};
  List<Map<String, dynamic>> _achievements = [];
  List<Map<String, dynamic>> _subjectPaths = [];
  List<Map<String, dynamic>> _skillPaths = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get myPaths => _myPaths;
  List<Map<String, dynamic>> get featuredPaths => _featuredPaths;
  List<Map<String, dynamic>> get popularPaths => _popularPaths;
  List<Map<String, dynamic>> get recommendedPaths => _recommendedPaths;
  Map<String, dynamic> get userProgress => _userProgress;
  List<Map<String, dynamic>> get achievements => _achievements;
  List<Map<String, dynamic>> get subjectPaths => _subjectPaths;
  List<Map<String, dynamic>> get skillPaths => _skillPaths;

  // Convenience accessors for UI code
  List<Map<String, dynamic>> getFeaturedPaths() => _featuredPaths;
  List<Map<String, dynamic>> getPopularPaths() => _popularPaths;
  List<Map<String, dynamic>> getRecommendedPaths() => _recommendedPaths;
  List<Map<String, dynamic>> getSubjectPaths() => _subjectPaths;
  List<Map<String, dynamic>> getSkillPaths() => _skillPaths;

  // Load learning paths for a user
  Future<void> loadLearningPaths(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      // Load user's learning paths
      await _loadMyPaths(userId);

      // Load featured paths
      await _loadFeaturedPaths();

      // Load popular paths
      await _loadPopularPaths();

      // Load recommended paths
      await _loadRecommendedPaths(userId);

      // Load user progress
      await _loadUserProgress(userId);

      // Load achievements
      await _loadAchievements(userId);

      // Load subject paths
      await _loadSubjectPaths();

      // Load skill paths
      await _loadSkillPaths();

      Logger.info('Learning paths loaded for user: $userId');
    } catch (e) {
      Logger.error('Error loading learning paths: $e');
      _setError('Failed to load learning paths');
    } finally {
      _setLoading(false);
    }
  }

  // Load user's learning paths
  Future<void> _loadMyPaths(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('learning_paths')
          .where('userId', isEqualTo: userId)
          .get();

      _myPaths = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Path',
          'description': data['description'] ?? '',
          'subject': data['subject'] ?? 'Unknown',
          'progress': data['progress'] ?? 0,
          'duration': data['duration'] ?? 0,
          'enrolled': data['enrolled'] ?? 0,
          'level': data['level'] ?? 'Beginner',
          'createdAt': data['createdAt'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading my paths: $e');
      _myPaths = [];
    }
  }

  // Load featured paths
  Future<void> _loadFeaturedPaths() async {
    try {
      final snapshot = await _firestore
          .collection('learning_paths')
          .where('isFeatured', isEqualTo: true)
          .limit(5)
          .get();

      _featuredPaths = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Path',
          'description': data['description'] ?? '',
          'subject': data['subject'] ?? 'Unknown',
          'duration': data['duration'] ?? 0,
          'enrolled': data['enrolled'] ?? 0,
          'level': data['level'] ?? 'Beginner',
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading featured paths: $e');
      _featuredPaths = [];
    }
  }

  // Load popular paths
  Future<void> _loadPopularPaths() async {
    try {
      final snapshot = await _firestore
          .collection('learning_paths')
          .orderBy('enrolled', descending: true)
          .limit(10)
          .get();

      _popularPaths = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Path',
          'description': data['description'] ?? '',
          'subject': data['subject'] ?? 'Unknown',
          'duration': data['duration'] ?? 0,
          'enrolled': data['enrolled'] ?? 0,
          'level': data['level'] ?? 'Beginner',
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading popular paths: $e');
      _popularPaths = [];
    }
  }

  // Load recommended paths
  Future<void> _loadRecommendedPaths(String userId) async {
    try {
      // Get user's interests and learning history
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};
      final interests = List<String>.from(userData['interests'] ?? []);

      if (interests.isEmpty) {
        _recommendedPaths = [];
        return;
      }

      // Find paths matching user interests
      final snapshot = await _firestore
          .collection('learning_paths')
          .where('subject', whereIn: interests)
          .limit(5)
          .get();

      _recommendedPaths = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Path',
          'description': data['description'] ?? '',
          'subject': data['subject'] ?? 'Unknown',
          'duration': data['duration'] ?? 0,
          'enrolled': data['enrolled'] ?? 0,
          'level': data['level'] ?? 'Beginner',
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading recommended paths: $e');
      _recommendedPaths = [];
    }
  }

  // Load user progress
  Future<void> _loadUserProgress(String userId) async {
    try {
      final snapshot =
          await _firestore.collection('user_progress').doc(userId).get();

      if (snapshot.exists) {
        final data = snapshot.data()!;
        _userProgress = {
          'level': data['level'] ?? 1,
          'totalXP': data['totalXP'] ?? 0,
          'currentXP': data['currentXP'] ?? 0,
          'nextLevelXP': data['nextLevelXP'] ?? 1000,
          'title': data['title'] ?? 'Beginner',
          'username': data['username'] ?? 'User',
          'streak': data['streak'] ?? 0,
          'rank': data['rank'] ?? 999,
          'stats': {
            'studySessions': data['studySessions'] ?? 0,
            'flashcardsReviewed': data['flashcardsReviewed'] ?? 0,
            'examsTaken': data['examsTaken'] ?? 0,
            'battlesWon': data['battlesWon'] ?? 0,
            'achievementsUnlocked': data['achievementsUnlocked'] ?? 0,
          },
        };
      } else {
        _userProgress = {
          'level': 1,
          'totalXP': 0,
          'currentXP': 0,
          'nextLevelXP': 1000,
          'title': 'Beginner',
          'username': 'User',
          'streak': 0,
          'rank': 999,
          'stats': {
            'studySessions': 0,
            'flashcardsReviewed': 0,
            'examsTaken': 0,
            'battlesWon': 0,
            'achievementsUnlocked': 0,
          },
        };
      }
    } catch (e) {
      Logger.error('Error loading user progress: $e');
      _userProgress = {};
    }
  }

  // Load achievements
  Future<void> _loadAchievements(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId)
          .get();

      _achievements = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Unknown Achievement',
          'description': data['description'] ?? '',
          'isUnlocked': data['isUnlocked'] ?? false,
          'xpReward': data['xpReward'] ?? 0,
          'unlockedAt': data['unlockedAt'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading achievements: $e');
      _achievements = [];
    }
  }

  // Load subject paths
  Future<void> _loadSubjectPaths() async {
    try {
      final subjects = [
        'Mathematics',
        'Physics',
        'Chemistry',
        'Biology',
        'Computer Science'
      ];
      _subjectPaths = subjects
          .map((subject) => {
                'name': subject,
                'paths': _getRandomInt(5, 15),
              })
          .toList();
    } catch (e) {
      Logger.error('Error loading subject paths: $e');
      _subjectPaths = [];
    }
  }

  // Load skill paths
  Future<void> _loadSkillPaths() async {
    try {
      _skillPaths = [
        {
          'name': 'Problem Solving',
          'description': 'Develop critical thinking and analytical skills',
        },
        {
          'name': 'Time Management',
          'description': 'Learn to manage study time effectively',
        },
        {
          'name': 'Memory Techniques',
          'description': 'Master memory techniques for better retention',
        },
        {
          'name': 'Note Taking',
          'description': 'Improve note-taking skills for better learning',
        },
      ];
    } catch (e) {
      Logger.error('Error loading skill paths: $e');
      _skillPaths = [];
    }
  }

  // Get progress overview
  Map<String, dynamic> getProgressOverview() {
    return {
      'pathsStarted': _myPaths.length,
      'pathsCompleted':
          _myPaths.where((path) => path['progress'] == 100).length,
      'hoursLearned': _myPaths.fold(
          0, (total, path) => total + ((path['duration'] ?? 0) as int)),
      'skillsGained': _achievements.length,
    };
  }

  // Get recent achievements
  List<Map<String, dynamic>> getRecentAchievements() {
    return _achievements
        .where((achievement) => achievement['isUnlocked'])
        .take(3)
        .toList();
  }

  // Get next steps
  List<String> getNextSteps() {
    final nextSteps = <String>[];

    if (_myPaths.isEmpty) {
      nextSteps.add('Create your first learning path');
    } else {
      final incompletePaths = _myPaths.where((path) => path['progress'] < 100);
      if (incompletePaths.isNotEmpty) {
        nextSteps.add('Continue your current learning path');
      }
    }

    nextSteps.addAll([
      'Explore new subjects',
      'Join a study group',
      'Take a practice exam',
    ]);

    return nextSteps;
  }

  // Create a new learning path
  Future<void> createLearningPath({
    required String userId,
    required String title,
    required String description,
    required String subject,
    required int duration,
    required String level,
    List<String> tags = const [],
  }) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('learning_paths').add({
        'userId': userId,
        'title': title,
        'description': description,
        'subject': subject,
        'duration': duration,
        'level': level,
        'tags': tags,
        'progress': 0,
        'enrolled': 1,
        'isFeatured': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Reload paths
      await loadLearningPaths(userId);

      Logger.info('Learning path created: $title');
    } catch (e) {
      Logger.error('Error creating learning path: $e');
      _setError('Failed to create learning path');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Join a learning path
  Future<void> joinLearningPath(String pathId, String userId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('learning_paths').doc(pathId).update({
        'enrolled': FieldValue.increment(1),
      });

      // Add user to path participants
      await _firestore.collection('path_participants').add({
        'pathId': pathId,
        'userId': userId,
        'joinedAt': FieldValue.serverTimestamp(),
        'progress': 0,
      });

      // Reload paths
      await loadLearningPaths(userId);

      Logger.info('Joined learning path: $pathId');
    } catch (e) {
      Logger.error('Error joining learning path: $e');
      _setError('Failed to join learning path');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Update path progress
  Future<void> updatePathProgress(
      String pathId, String userId, int progress) async {
    try {
      await _firestore
          .collection('path_participants')
          .where('pathId', isEqualTo: pathId)
          .where('userId', isEqualTo: userId)
          .get()
          .then((snapshot) {
        if (snapshot.docs.isNotEmpty) {
          snapshot.docs.first.reference.update({
            'progress': progress,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
      });

      Logger.info('Path progress updated: $progress%');
    } catch (e) {
      Logger.error('Error updating path progress: $e');
    }
  }

  // Helper method to generate random integer
  int _getRandomInt(int min, int max) {
    return min + (DateTime.now().millisecondsSinceEpoch % (max - min + 1));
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

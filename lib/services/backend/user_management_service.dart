import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Replaces Node.js user management Cloud Functions
/// Handles user profile creation, updates, and management
class UserManagementService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Create user profile (replaces createUserProfile Cloud Function)
  /// Called after user signs up
  Future<void> createUserProfile(User user) async {
    try {
      final userProfile = {
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName ?? 'User',
        'photoURL': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
        'onboardingCompleted': false,
        'role': 'user',
        'isActive': true,
        'preferences': {
          'theme': 'system',
          'language': 'en',
          'notifications': {
            'email': true,
            'push': true,
            'studyReminders': true,
            'battleInvites': true,
            'groupMessages': true,
          },
        },
        'stats': {
          'totalStudyTime': 0,
          'totalBattles': 0,
          'battlesWon': 0,
          'currentStreak': 0,
          'longestStreak': 0,
          'level': 1,
          'xp': 0,
          'badges': [],
        },
        'learningProfile': {
          'learningStyle': 'visual',
          'difficulty': 'medium',
          'subjects': [],
          'goals': [],
          'timezone': 'UTC',
        },
      };

      // Create user profile
      await _firestore.collection('users').doc(user.uid).set(userProfile);

      // Create initial user progress
      await _firestore.collection('user_progress').doc(user.uid).set({
        'userId': user.uid,
        'totalDocuments': 0,
        'totalFlashcards': 0,
        'totalStudySessions': 0,
        'averageAccuracy': 0,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Create adaptive learning profile
      await _firestore.collection('adaptive_learning').doc(user.uid).set({
        'userId': user.uid,
        'learningPatterns': {},
        'difficultyAdjustments': {},
        'recommendations': [],
        'lastAnalyzed': FieldValue.serverTimestamp(),
      });

      print('User profile created for ${user.uid}');
    } catch (error) {
      print('Error creating user profile: $error');
      rethrow;
    }
  }

  /// Update user last login (replaces updateUserLastLogin Cloud Function)
  Future<void> updateUserLastLogin() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _firestore.collection('users').doc(userId).update({
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      print('Error updating last login: $error');
    }
  }

  /// Update user profile
  Future<void> updateUserProfile(
      String userId, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(userId).update(data);
    } catch (error) {
      print('Error updating user profile: $error');
      rethrow;
    }
  }

  /// Get user profile
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.data();
    } catch (error) {
      print('Error getting user profile: $error');
      return null;
    }
  }

  /// Listen to user profile changes
  Stream<Map<String, dynamic>?> userProfileStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.data());
  }
}

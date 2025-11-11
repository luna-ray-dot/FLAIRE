import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage user session and onboarding state
/// Handles first-time login detection and session persistence
class UserSessionService {
  static final UserSessionService _instance = UserSessionService._internal();
  factory UserSessionService() => _instance;
  UserSessionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _keyOnboardingCompleted = 'onboarding_completed_';
  static const String _keyLastUserId = 'last_user_id';

  /// Check if current user has completed onboarding
  Future<bool> hasCompletedOnboarding() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      // First check SharedPreferences for fast local check
      final prefs = await SharedPreferences.getInstance();
      final localCompleted =
          prefs.getBool('$_keyOnboardingCompleted${user.uid}') ?? false;

      if (localCompleted) {
        return true;
      }

      // Check Firestore for learning profile existence
      final profileDoc = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('profile')
          .doc('learning_profile')
          .get();

      final completed = profileDoc.exists;

      // Cache result locally
      if (completed) {
        await prefs.setBool('$_keyOnboardingCompleted${user.uid}', true);
      }

      return completed;
    } catch (e) {
      print('Error checking onboarding status: $e');
      return false;
    }
  }

  /// Mark onboarding as completed for current user
  Future<void> markOnboardingCompleted() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_keyOnboardingCompleted${user.uid}', true);
      await prefs.setString(_keyLastUserId, user.uid);
    } catch (e) {
      print('Error marking onboarding completed: $e');
    }
  }

  /// Check if this is the first time app is opened after signup
  /// Returns true only on the very first login after signup
  Future<bool> isFirstTimeLogin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUserId = prefs.getString(_keyLastUserId);

      // If this is a different user than last time, check if they completed onboarding
      if (lastUserId != user.uid) {
        final completed = await hasCompletedOnboarding();
        if (!completed) {
          // New user who hasn't completed onboarding
          await prefs.setString(_keyLastUserId, user.uid);
          return true;
        }
      }

      // Check if onboarding is completed
      return !await hasCompletedOnboarding();
    } catch (e) {
      print('Error checking first time login: $e');
      return false;
    }
  }

  /// Clear onboarding status (for testing purposes)
  Future<void> clearOnboardingStatus() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_keyOnboardingCompleted${user.uid}');
    } catch (e) {
      print('Error clearing onboarding status: $e');
    }
  }

  /// Get last used user ID
  Future<String?> getLastUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyLastUserId);
    } catch (e) {
      print('Error getting last user ID: $e');
      return null;
    }
  }

  /// Save user's last viewed screen for session restoration
  Future<void> saveLastScreen(String screenName) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_screen_${user.uid}', screenName);
      await prefs.setInt('last_screen_time_${user.uid}',
          DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      print('Error saving last screen: $e');
    }
  }

  /// Get user's last viewed screen
  Future<String?> getLastScreen() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final prefs = await SharedPreferences.getInstance();
      final screenName = prefs.getString('last_screen_${user.uid}');
      final timestamp = prefs.getInt('last_screen_time_${user.uid}');

      // Only restore if session was within last 24 hours
      if (screenName != null && timestamp != null) {
        final lastTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        final now = DateTime.now();
        final difference = now.difference(lastTime);

        if (difference.inHours < 24) {
          return screenName;
        }
      }

      return null;
    } catch (e) {
      print('Error getting last screen: $e');
      return null;
    }
  }

  /// Check if user session is still active (logged in)
  bool isUserLoggedIn() {
    return _auth.currentUser != null;
  }

  /// Get current user ID
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }
}

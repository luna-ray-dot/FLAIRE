import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../core/cache/enhanced_cache_service.dart';
import '../utils/logger.dart';
import 'social_provider.dart';

/// Authentication provider for managing user authentication state
///
/// Enterprise-grade provider with proper resource management.
/// Stream subscriptions are tracked and properly disposed.
class AuthProvider extends ChangeNotifier {
  AuthProvider({SocialProvider? socialProvider}) : _socialProvider = socialProvider {
    _init();
  }
  final AuthService _authService = AuthService();
  final SocialProvider? _socialProvider;

  // Stream subscription tracking for proper cleanup
  StreamSubscription<fb_auth.User?>? _authStateSubscription;

  User? _user;
  bool _isLoading = true;
  bool _isEmailVerified = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _isEmailVerified;

  /// Initialize the auth provider
  Future<void> initialize() async {
    await _init();
  }

  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check current user first (synchronously)
      final currentFirebaseUser = _authService.currentUser;
      if (currentFirebaseUser != null) {
        await currentFirebaseUser.reload();
        _isEmailVerified = currentFirebaseUser.emailVerified;

        // Try to get user data with timeout to prevent infinite loops
        try {
          final result = await _authService
              .getUserData(currentFirebaseUser.uid)
              .timeout(const Duration(seconds: 10));
          _user = result.isSuccess ? result.data : null;
        } catch (e) {
          Logger.error(
              'Failed to load user data, creating fallback user', 'AUTH', e);
          // If Firestore is unavailable, we can't proceed with full login
          // Log out the user and clear state
          _user = null;
          _isEmailVerified = false;
          await _authService.signOut();
        }
      } else {
        _user = null;
        _isEmailVerified = false;
      }

      // Set loading to false immediately after initial check
      _isLoading = false;
      notifyListeners();

      // Cancel existing subscription before creating new one
      await _authStateSubscription?.cancel();

      // Listen to auth state changes for future updates
      _authStateSubscription = _authService.authStateChanges.listen(
        (firebaseUser) async {
          if (firebaseUser != null) {
            // Check email verification status
            await firebaseUser.reload(); // Refresh user data
            _isEmailVerified = firebaseUser.emailVerified;

            // Try to get user data with timeout
            try {
              final result = await _authService
                  .getUserData(firebaseUser.uid)
                  .timeout(const Duration(seconds: 10));
              _user = result.isSuccess ? result.data : null;
            } catch (e) {
              Logger.error(
                  'Failed to load user data in stream, signing out', 'AUTH', e);
              // If Firestore is unavailable, sign out to break the loop
              _user = null;
              _isEmailVerified = false;
              await _authService.signOut();
            }
          } else {
            _user = null;
            _isEmailVerified = false;
          }
          notifyListeners();
        },
        onError: (error) {
          // Handle stream errors gracefully
          Logger.error('Auth state stream error', 'AUTH', error);
          _isLoading = false;
          notifyListeners();
        },
      );
    } catch (e) {
      Logger.error('Auth initialization error', 'AUTH', e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final result = await _authService.signUpWithEmailAndPassword(
        email: email,
        password: password,
        displayName: displayName,
      );

      if (result.isSuccess && result.data != null) {
        final userDataResult = await _authService.getUserData(result.data!.uid);
        _user = userDataResult.isSuccess ? userDataResult.data : null;
        notifyListeners();
        return null; // Success
      }
      return result.errorMessage ?? 'Failed to create account';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.isSuccess && result.data != null) {
        final userDataResult = await _authService.getUserData(result.data!.uid);
        _user = userDataResult.isSuccess ? userDataResult.data : null;

        // Check if account is pending parental consent
        if (_user?.accountStatus == 'pending_parental_consent') {
          notifyListeners();
          return 'PENDING_PARENTAL_CONSENT'; // Special status to redirect
        }

        // ✅ FIX: Initialize presence tracking after successful login
        if (_user != null && _socialProvider != null) {
          try {
            await _socialProvider!.initializePresence(_user!.id);
            Logger.info('Presence tracking initialized for user ${_user!.id}');
          } catch (e) {
            Logger.error('Failed to initialize presence tracking', 'AUTH', e);
            // Don't fail login if presence fails
          }
        }

        notifyListeners();
        return null; // Success
      }
      return result.errorMessage ?? 'Failed to sign in';
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    try {
      // Clear all cached user data before signing out to prevent data leakage
      await _clearUserCache();
      
      await _authService.signOut();
      _user = null;
      notifyListeners();
      
      Logger.info('User signed out and cache cleared');
    } catch (e) {
      Logger.error('Error during sign out: $e');
      // Still clear local state even if sign out fails
      _user = null;
      notifyListeners();
    }
  }
  
  /// Clear all user-specific cached data on logout
  /// This prevents stale data from appearing for the next user
  Future<void> _clearUserCache() async {
    try {
      // Clear enhanced in-memory cache
      EnhancedCacheService.instance.clear();
      
      // Clear user-specific SharedPreferences data
      final prefs = await SharedPreferences.getInstance();
      final keysToRemove = <String>[];
      
      // Identify user-specific keys to remove
      for (final key in prefs.getKeys()) {
        if (key.startsWith('recent_sessions_') ||
            key.startsWith('offline_') ||
            key.startsWith('user_') ||
            key.startsWith('study_') ||
            key.startsWith('exams_') ||
            key.startsWith('flashcard_') ||
            key.startsWith('timetable_') ||
            key.startsWith('gamification_') ||
            key.startsWith('analytics_')) {
          keysToRemove.add(key);
        }
      }
      
      // Remove identified keys
      for (final key in keysToRemove) {
        await prefs.remove(key);
      }
      
      Logger.debug('Cleared ${keysToRemove.length} cached user data keys');
    } catch (e) {
      Logger.warning('Error clearing user cache: $e');
      // Don't fail the sign out if cache clearing fails
    }
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
      return null; // Success
    } catch (e) {
      return e.toString();
    }
  }

  /// Change password for authenticated user
  /// Requires re-authentication with current password first
  /// Returns null on success, error message on failure
  Future<PasswordChangeResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final firebaseUser = fb_auth.FirebaseAuth.instance.currentUser;
      if (firebaseUser == null || firebaseUser.email == null) {
        return PasswordChangeResult.failure('No authenticated user found');
      }

      // Re-authenticate user with current password
      final credential = fb_auth.EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: currentPassword,
      );

      try {
        await firebaseUser.reauthenticateWithCredential(credential);
      } on fb_auth.FirebaseAuthException catch (e) {
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          return PasswordChangeResult.failure('Current password is incorrect');
        }
        return PasswordChangeResult.failure(
            'Authentication failed: ${e.message}');
      }

      // Update to new password
      await firebaseUser.updatePassword(newPassword);

      return PasswordChangeResult.success();
    } on fb_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'weak-password':
          return PasswordChangeResult.failure('Password is too weak');
        case 'requires-recent-login':
          return PasswordChangeResult.failure(
              'Please log out and log in again before changing password');
        default:
          return PasswordChangeResult.failure(
              e.message ?? 'Failed to change password');
      }
    } catch (e) {
      return PasswordChangeResult.failure('An error occurred: $e');
    }
  }

  Future<void> updateUserData(Map<String, dynamic> data) async {
    if (_user == null) return;

    try {
      await _authService.updateUserData(_user!.id, data);
      final result = await _authService.getUserData(_user!.id);
      _user = result.isSuccess ? result.data : _user;
      notifyListeners();
    } catch (e) {
      // Handle error if needed
    }
  }

  // Update appearance preferences safely (used by settings screen)
  Future<void> updateAppearancePreferences({
    required String theme,
    required String colorScheme,
    required String fontSize,
    required bool enableAnimations,
    required bool enableHapticFeedback,
    required bool enableHighContrast,
    required bool enableReducedMotion,
    required bool enableBoldText,
    required double opacity,
    required String accentColor,
    required String cardStyle,
    required String buttonStyle,
  }) async {
    if (_user == null) return;
    try {
      final updatedPrefs = Map<String, dynamic>.from(_user!.preferences);
      updatedPrefs.addAll({
        'theme': theme,
        'colorScheme': colorScheme,
        'fontSize': fontSize,
        'enableAnimations': enableAnimations,
        'enableHapticFeedback': enableHapticFeedback,
        'enableHighContrast': enableHighContrast,
        'enableReducedMotion': enableReducedMotion,
        'enableBoldText': enableBoldText,
        'opacity': opacity,
        'accentColor': accentColor,
        'cardStyle': cardStyle,
        'buttonStyle': buttonStyle,
      });
      await _authService.updateUserData(_user!.id, {
        'preferences': updatedPrefs,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // refresh local copy
      final result = await _authService.getUserData(_user!.id);
      _user = result.isSuccess ? result.data : _user;
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> refreshUser() async {
    try {
      // First check if there's a Firebase user (handles phone auth case)
      final firebaseUser = _authService.currentUser;

      if (firebaseUser != null) {
        // Reload to get latest user data
        await firebaseUser.reload();
        _isEmailVerified = firebaseUser.emailVerified;

        final result = await _authService.getUserData(firebaseUser.uid);
        if (result.isSuccess && result.data != null) {
          _user = result.data;
          notifyListeners();
          return;
        }
      }

      // Fallback: if we already have a user, refresh their data
      if (_user != null) {
        final result = await _authService.getUserData(_user!.id);
        _user = result.isSuccess ? result.data : _user;
        notifyListeners();
      }
    } catch (e) {
      // Handle error gracefully
    }
  }

  // Google Sign-In
  Future<String?> signInWithGoogle() async {
    try {
      final firebaseUser = await _authService.signInWithGoogle();

      if (firebaseUser != null) {
        final result = await _authService.getUserData(firebaseUser.uid);
        _user = result.isSuccess ? result.data : null;
        notifyListeners();
        return null; // Success
      }
      return 'Google Sign-In cancelled';
    } catch (e) {
      // Extract the error message from Exception
      final errorString = e.toString();
      if (errorString.startsWith('Exception: ')) {
        return errorString.substring('Exception: '.length);
      }
      return errorString;
    }
  }

  // Sign out from Google
  Future<void> signOutFromGoogle() async {
    await _authService.signOutFromGoogle();
  }

  // Check if signed in with Google
  Future<bool> isSignedInWithGoogle() async {
    return await _authService.isSignedInWithGoogle();
  }

  // Link Google account
  Future<String?> linkGoogleAccount() async {
    try {
      await _authService.linkGoogleAccount();
      if (_user != null) {
        final result = await _authService.getUserData(_user!.id);
        _user = result.isSuccess ? result.data : _user;
        notifyListeners();
      }
      return null; // Success
    } catch (e) {
      return e.toString();
    }
  }

  // Unlink Google account
  Future<String?> unlinkGoogleAccount() async {
    try {
      await _authService.unlinkGoogleAccount();
      if (_user != null) {
        final result = await _authService.getUserData(_user!.id);
        _user = result.isSuccess ? result.data : _user;
        notifyListeners();
      }
      return null; // Success
    } catch (e) {
      return e.toString();
    }
  }

  // Check if linked to Google
  bool isLinkedToGoogle() {
    return _authService.isLinkedToGoogle();
  }

  // Get linked providers
  List<String> getLinkedProviders() {
    return _authService.getLinkedProviders();
  }

  // ============================================
  // APPLE SIGN-IN METHODS
  // ============================================

  /// Sign in with Apple
  Future<String?> signInWithApple() async {
    try {
      final user = await _authService.signInWithApple();

      if (user != null) {
        final userDataResult = await _authService.getUserData(user.uid);
        _user = userDataResult.isSuccess ? userDataResult.data : null;
        notifyListeners();
        return null; // Success
      }
      return 'Failed to sign in with Apple';
    } catch (e) {
      return e.toString();
    }
  }

  /// Check if Apple Sign-In is available on this platform
  Future<bool> isAppleSignInAvailable() async {
    return await _authService.isAppleSignInAvailable();
  }

  /// Link Apple account to existing account
  Future<String?> linkAppleAccount() async {
    try {
      await _authService.linkAppleAccount();
      if (_user != null) {
        final result = await _authService.getUserData(_user!.id);
        _user = result.isSuccess ? result.data : _user;
        notifyListeners();
      }
      return null; // Success
    } catch (e) {
      return e.toString();
    }
  }

  /// Unlink Apple account
  Future<String?> unlinkAppleAccount() async {
    try {
      await _authService.unlinkAppleAccount();
      if (_user != null) {
        final result = await _authService.getUserData(_user!.id);
        _user = result.isSuccess ? result.data : _user;
        notifyListeners();
      }
      return null; // Success
    } catch (e) {
      return e.toString();
    }
  }

  /// Check if current user is linked to Apple
  bool isLinkedToApple() {
    return _authService.isLinkedToApple();
  }

  // Check authentication status
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final firebaseUser = _authService.currentUser;
      if (firebaseUser != null) {
        final result = await _authService.getUserData(firebaseUser.uid);
        _user = result.isSuccess ? result.data : null;
      } else {
        _user = null;
      }
    } catch (e) {
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update user profile
  Future<void> updateProfile({
    required String displayName,
    String? profileImageUrl,
  }) async {
    if (_user == null) return;

    try {
      await _authService.updateUserProfile(
        userId: _user!.id,
        displayName: displayName,
        profileImageUrl: profileImageUrl,
      );

      // Refresh user data
      final result = await _authService.getUserData(_user!.id);
      _user = result.isSuccess ? result.data : _user;
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  // Update learning profile
  Future<void> updateLearningProfile({
    required String learningStyle,
    required String difficulty,
    required List<String> subjects,
    required List<String> goals,
  }) async {
    if (_user == null) return;

    try {
      await _authService.updateLearningProfile(
        userId: _user!.id,
        learningStyle: learningStyle,
        difficulty: difficulty,
        subjects: subjects,
        goals: goals,
      );

      // Refresh user data
      final result = await _authService.getUserData(_user!.id);
      _user = result.isSuccess ? result.data : _user;
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  // Note: Public methods removed as they were causing type conflicts
  // Use signUp() and signIn() methods instead which return String? for error handling

  // ============================================
  // EMAIL VERIFICATION METHODS
  // ============================================

  /// Send verification email to current user
  Future<String?> sendEmailVerificationToUser() async {
    try {
      final result = await _authService.sendEmailVerification();
      if (result.isSuccess) {
        return null; // Success
      }
      return result.errorMessage ?? 'Failed to send verification email';
    } catch (e) {
      return e.toString();
    }
  }

  /// Check if current user's email is verified (refreshes from server)
  Future<bool> checkEmailVerified() async {
    try {
      final isVerified = await _authService.isEmailVerified();
      _isEmailVerified = isVerified;

      // If email is now verified, refresh user data
      if (isVerified && _user != null) {
        final result = await _authService.getUserData(_user!.id);
        _user = result.isSuccess ? result.data : _user;
      }

      notifyListeners();
      return isVerified;
    } catch (e) {
      return false;
    }
  }

  /// Resend verification email with cooldown
  Future<String?> resendEmailVerification() async {
    try {
      final result = await _authService.resendEmailVerification();
      if (result.isSuccess) {
        return null; // Success
      }
      return result.errorMessage ?? 'Failed to resend verification email';
    } catch (e) {
      return e.toString();
    }
  }

  // Send verification email to current Firebase user (deprecated - use sendEmailVerificationToUser)
  @Deprecated('Use sendEmailVerificationToUser() instead')
  Future<void> sendEmailVerification() async {
    final current = fb_auth.FirebaseAuth.instance.currentUser;
    if (current == null) return;
    await current.sendEmailVerification();
  }

  // Soft-deactivate account by setting isActive=false in Firestore and sign out
  Future<void> deactivateAccount() async {
    if (_user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.id)
          .update(
              {'isActive': false, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (_) {
      // ignore and proceed to sign out
    }
    await signOut();
  }

  // Permanently delete account: delete Firestore doc then Firebase Auth user
  Future<void> deleteAccount() async {
    final current = fb_auth.FirebaseAuth.instance.currentUser;
    if (current == null || _user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.id)
          .delete();
    } catch (e) {
      Logger.warning('Failed to delete user Firestore document: $e');
    }
    try {
      await current.delete();
    } catch (_) {
      // Deletion may require recent login; surface via rethrow in UI if needed
      rethrow;
    } finally {
      await signOut();
    }
  }

  /// Dispose of all resources
  ///
  /// IMPORTANT: This method MUST be called when the provider is no longer
  /// needed to prevent memory leaks from active stream subscriptions.
  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _authStateSubscription = null;
    super.dispose();
  }
}

/// Result class for password change operation
class PasswordChangeResult {
  PasswordChangeResult._({
    required this.isSuccess,
    this.error,
  });

  factory PasswordChangeResult.success() {
    return PasswordChangeResult._(isSuccess: true);
  }

  factory PasswordChangeResult.failure(String error) {
    return PasswordChangeResult._(isSuccess: false, error: error);
  }

  final bool isSuccess;
  final String? error;
}

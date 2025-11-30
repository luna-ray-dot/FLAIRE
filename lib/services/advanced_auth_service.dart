import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import '../models/user.dart';
import '../models/user_session.dart';
import '../models/security_event.dart';
import '../utils/logger.dart';

class AdvancedAuthService {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  // Security settings
  static const int _maxLoginAttempts = 5;
  static const Duration _lockoutDuration = Duration(minutes: 15);
  static const Duration _sessionTimeout = Duration(hours: 24);

  // Track login attempts
  final Map<String, List<DateTime>> _loginAttempts = {};
  final Map<String, DateTime> _lockedAccounts = {};
  final Map<String, UserSession> _activeSessions = {};

  // Get current user
  firebase_auth.User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<firebase_auth.User?> get authStateChanges => _auth.authStateChanges();

  // Sign up with email and password (Enhanced)
  Future<AuthResult> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
    String? phoneNumber,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Validate email format
      if (!_isValidEmail(email)) {
        return AuthResult.error('Invalid email format');
      }

      // Validate password strength
      final passwordValidation = _validatePasswordStrength(password);
      if (!passwordValidation.isValid) {
        return AuthResult.error(passwordValidation.errorMessage);
      }

      // Check if email already exists
      final existingUser = await _getUserByEmail(email);
      if (existingUser != null) {
        return AuthResult.error('Email already registered');
      }

      // Create user with Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update display name
      await userCredential.user?.updateDisplayName(displayName);

      // Send email verification
      await userCredential.user?.sendEmailVerification();

      // Create user document with enhanced data
      final user = User(
        id: userCredential.user!.uid,
        email: email,
        displayName: displayName,
        phoneNumber: phoneNumber,
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
        isEmailVerified: false,
        provider: 'email',
        onboardingCompleted: false,
        onboardingAnswers: {},
        preferences: _getDefaultPreferences(),
        statistics: _getDefaultStatistics(),
        securitySettings: _getDefaultSecuritySettings(),
        additionalData: additionalData ?? {},
        isActive: true,
        role: UserRole.student,
        permissions: _getDefaultPermissions(UserRole.student),
      );

      await _createUserDocument(user);

      // Log security event
      await _logSecurityEvent(
        userId: user.id,
        event: SecurityEventType.accountCreated,
        details: 'Account created with email: $email',
      );

      // Create user session
      final session = await _createUserSession(user.id);

      return AuthResult.success(user, session);
    } catch (e) {
      Logger.error('Error in signUpWithEmailAndPassword: $e');
      return AuthResult.error(_handleAuthException(e));
    }
  }

  // Sign in with email and password (Enhanced)
  Future<AuthResult> signInWithEmailAndPassword({
    required String email,
    required String password,
    String? deviceId,
    String? deviceInfo,
  }) async {
    try {
      // Check if account is locked
      if (_isAccountLocked(email)) {
        return AuthResult.error(
            'Account temporarily locked due to too many failed attempts');
      }

      // Validate email format
      if (!_isValidEmail(email)) {
        return AuthResult.error('Invalid email format');
      }

      // Attempt sign in
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Clear failed attempts on successful login
      _clearFailedAttempts(email);

      // Get user data
      final user = await getUserData(userCredential.user!.uid);
      if (user == null) {
        return AuthResult.error('User data not found');
      }

      // Check if account is active
      if (!user.isActive) {
        return AuthResult.error('Account is deactivated');
      }

      // Update last login
      await _updateLastLogin(user.id);

      // Create user session
      final session = await _createUserSession(user.id, deviceId, deviceInfo);

      // Log security event
      await _logSecurityEvent(
        userId: user.id,
        event: SecurityEventType.loginSuccess,
        details: 'Successful login from device: ${deviceInfo ?? 'Unknown'}',
      );

      return AuthResult.success(user, session);
    } catch (e) {
      // Record failed attempt
      _recordFailedAttempt(email);

      Logger.error('Error in signInWithEmailAndPassword: $e');

      // Log security event
      await _logSecurityEvent(
        userId: email,
        event: SecurityEventType.loginFailed,
        details: 'Failed login attempt: ${_handleAuthException(e)}',
      );

      return AuthResult.error(_handleAuthException(e));
    }
  }

  // Google Sign-In (Enhanced) with v7.2.0 API
  Future<AuthResult> signInWithGoogle({
    String? deviceId,
    String? deviceInfo,
  }) async {
    try {
      // Authenticate with Google (shows sign-in UI)
      final googleUser = await _googleSignIn.authenticate(
        scopeHint: [
          'email',
          'https://www.googleapis.com/auth/userinfo.profile'
        ],
      );

      // Get ID token from authentication
      final GoogleSignInAuthentication authentication =
          googleUser.authentication;

      // Get access token from authorization
      final GoogleSignInClientAuthorization? authorization =
          await googleUser.authorizationClient.authorizationForScopes([
        'email',
        'https://www.googleapis.com/auth/userinfo.profile',
      ]);

      if (authorization == null) {
        return AuthResult.error('Failed to get authorization');
      }

      // Create Firebase credential with both tokens
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
        idToken: authentication.idToken,
      );

      // Sign in to Firebase with the Google credential
      final userCredential = await _auth.signInWithCredential(credential);

      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        return AuthResult.error('Google Sign-In failed');
      }

      // Check if user exists in Firestore
      User? user = await getUserData(firebaseUser.uid);

      if (user == null) {
        // Create new user
        user = User(
          id: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          displayName: firebaseUser.displayName ?? '',
          profilePhoto: firebaseUser.photoURL,
          phoneNumber: null,
          createdAt: DateTime.now(),
          lastLoginAt: DateTime.now(),
          isEmailVerified: firebaseUser.emailVerified,
          provider: 'google',
          onboardingCompleted: false,
          onboardingAnswers: const {},
          preferences: _getDefaultPreferences(),
          statistics: _getDefaultStatistics(),
          securitySettings: _getDefaultSecuritySettings(),
          additionalData: const {},
          isActive: true,
          role: UserRole.student,
          permissions: _getDefaultPermissions(UserRole.student),
          updatedAt: DateTime.now(),
        );

        await _createUserDocument(user);
      } else {
        // Update last login
        await _updateLastLogin(user.id);
      }

      // Create user session
      final session = await _createUserSession(user.id, deviceId, deviceInfo);

      // Log security event
      await _logSecurityEvent(
        userId: user.id,
        event: SecurityEventType.loginSuccess,
        details:
            'Successful Google login from device: ${deviceInfo ?? 'Unknown'}',
      );

      return AuthResult.success(user, session);
    } on GoogleSignInException catch (e) {
      Logger.error('Google Sign-In error: ${e.code}');
      return AuthResult.error('Google Sign-In failed: ${e.code}');
    } catch (e) {
      Logger.error('Error in signInWithGoogle: $e');
      return AuthResult.error('Google Sign-In failed: $e');
    }
  }

  // ============================================
  // APPLE SIGN-IN (ENHANCED)
  // ============================================

  /// Generates a cryptographically secure random nonce for Apple Sign-In
  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)])
        .join();
  }

  /// Returns the sha256 hash of [input] in hex notation
  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Apple Sign-In (Enhanced) with session management and security logging
  Future<AuthResult> signInWithApple({
    String? deviceId,
    String? deviceInfo,
  }) async {
    try {
      // Generate nonce for security
      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);

      // Request Apple ID credential
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      // Create OAuth provider credential
      final oauthCredential =
          firebase_auth.OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        rawNonce: rawNonce,
      );

      // Sign in to Firebase with the Apple credential
      final userCredential = await _auth.signInWithCredential(oauthCredential);

      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        return AuthResult.error('Apple Sign-In failed');
      }

      // Check if user exists in Firestore
      User? user = await getUserData(firebaseUser.uid);

      if (user == null) {
        // Apple provides name only on first sign-in
        String displayName = firebaseUser.displayName ?? '';
        if (displayName.isEmpty && appleCredential.givenName != null) {
          displayName =
              '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'
                  .trim();
          // Update Firebase Auth display name
          await firebaseUser.updateDisplayName(displayName);
        }

        // Create new user
        user = User(
          id: firebaseUser.uid,
          email: firebaseUser.email ?? appleCredential.email ?? '',
          displayName: displayName.isNotEmpty ? displayName : 'Apple User',
          profilePhoto: firebaseUser.photoURL,
          phoneNumber: null,
          createdAt: DateTime.now(),
          lastLoginAt: DateTime.now(),
          isEmailVerified: firebaseUser.emailVerified,
          provider: 'apple',
          onboardingCompleted: false,
          onboardingAnswers: const {},
          preferences: _getDefaultPreferences(),
          statistics: _getDefaultStatistics(),
          securitySettings: _getDefaultSecuritySettings(),
          additionalData: {
            'appleUserId': appleCredential.userIdentifier,
          },
          isActive: true,
          role: UserRole.student,
          permissions: _getDefaultPermissions(UserRole.student),
          updatedAt: DateTime.now(),
        );

        await _createUserDocument(user);

        // Log account creation
        await _logSecurityEvent(
          userId: user.id,
          event: SecurityEventType.accountCreated,
          details: 'Account created via Apple Sign-In',
        );
      } else {
        // Update last login
        await _updateLastLogin(user.id);
      }

      // Create user session
      final session = await _createUserSession(user.id, deviceId, deviceInfo);

      // Log security event
      await _logSecurityEvent(
        userId: user.id,
        event: SecurityEventType.loginSuccess,
        details:
            'Successful Apple login from device: ${deviceInfo ?? 'Unknown'}',
      );

      return AuthResult.success(user, session);
    } on SignInWithAppleAuthorizationException catch (e) {
      Logger.error('Apple Sign-In error: ${e.code}');

      String errorMessage;
      switch (e.code) {
        case AuthorizationErrorCode.canceled:
          errorMessage = 'Apple Sign-In was cancelled';
          break;
        case AuthorizationErrorCode.failed:
          errorMessage = 'Apple Sign-In failed: ${e.message}';
          break;
        case AuthorizationErrorCode.invalidResponse:
          errorMessage = 'Invalid response from Apple Sign-In';
          break;
        case AuthorizationErrorCode.notHandled:
          errorMessage = 'Apple Sign-In request not handled';
          break;
        case AuthorizationErrorCode.unknown:
          errorMessage = 'Unknown error during Apple Sign-In';
          break;
        default:
          errorMessage = 'Apple Sign-In error: ${e.code}';
      }

      return AuthResult.error(errorMessage);
    } catch (e) {
      Logger.error('Error in signInWithApple: $e');
      return AuthResult.error('Apple Sign-In failed: $e');
    }
  }

  /// Check if Apple Sign-In is available on this platform
  Future<bool> isAppleSignInAvailable() async {
    try {
      return await SignInWithApple.isAvailable();
    } catch (e) {
      return false;
    }
  }

  // Send password reset email (Enhanced)
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    try {
      if (!_isValidEmail(email)) {
        return AuthResult.error('Invalid email format');
      }

      // Check if user exists
      final user = await _getUserByEmail(email);
      if (user == null) {
        return AuthResult.error('No account found with this email');
      }

      // Send password reset email
      await _auth.sendPasswordResetEmail(email: email);

      // Log security event
      await _logSecurityEvent(
        userId: user.id,
        event: SecurityEventType.passwordResetRequested,
        details: 'Password reset requested for email: $email',
      );

      return AuthResult.success();
    } catch (e) {
      Logger.error('Error sending password reset email: $e');
      return AuthResult.error(_handleAuthException(e));
    }
  }

  // Verify email (Enhanced)
  Future<AuthResult> verifyEmail() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return AuthResult.error('No user logged in');
      }

      await user.sendEmailVerification();

      // Log security event
      await _logSecurityEvent(
        userId: user.uid,
        event: SecurityEventType.emailVerificationSent,
        details: 'Email verification sent',
      );

      return AuthResult.success();
    } catch (e) {
      Logger.error('Error sending email verification: $e');
      return AuthResult.error(_handleAuthException(e));
    }
  }

  // Check email verification status
  Future<bool> isEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    await user.reload();
    return user.emailVerified;
  }

  // Sign out (Enhanced)
  Future<void> signOut() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Log security event
        await _logSecurityEvent(
          userId: user.uid,
          event: SecurityEventType.logout,
          details: 'User logged out',
        );

        // End user session
        await _endUserSession(user.uid);
      }

      await _auth.signOut();
      await _googleSignIn.signOut();
    } catch (e) {
      Logger.error('Error signing out: $e');
    }
  }

  // Get user data with enhanced security
  Future<User?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return User.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting user data: $e');
      return null;
    }
  }

  // Update user data with validation
  Future<AuthResult> updateUserData(
      String uid, Map<String, dynamic> data) async {
    try {
      // Validate data
      final validationResult = _validateUserData(data);
      if (!validationResult.isValid) {
        return AuthResult.error(validationResult.errorMessage);
      }

      // Update user document
      await _firestore.collection('users').doc(uid).update({
        ...data,
        'updatedAt': DateTime.now(),
      });

      // Log security event
      await _logSecurityEvent(
        userId: uid,
        event: SecurityEventType.profileUpdated,
        details: 'User profile updated',
      );

      return AuthResult.success();
    } catch (e) {
      Logger.error('Error updating user data: $e');
      return AuthResult.error('Failed to update user data');
    }
  }

  // Helper methods
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  PasswordValidationResult _validatePasswordStrength(String password) {
    if (password.length < 8) {
      return PasswordValidationResult(
          false, 'Password must be at least 8 characters long');
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return PasswordValidationResult(
          false, 'Password must contain at least one uppercase letter');
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return PasswordValidationResult(
          false, 'Password must contain at least one lowercase letter');
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return PasswordValidationResult(
          false, 'Password must contain at least one number');
    }

    if (!RegExp(r'[!@#\$&*~]').hasMatch(password)) {
      return PasswordValidationResult(
          false, 'Password must contain at least one special character');
    }

    return PasswordValidationResult(true, '');
  }

  bool _isAccountLocked(String email) {
    final lockTime = _lockedAccounts[email];
    if (lockTime == null) return false;

    if (DateTime.now().difference(lockTime) > _lockoutDuration) {
      _lockedAccounts.remove(email);
      _loginAttempts.remove(email);
      return false;
    }

    return true;
  }

  void _recordFailedAttempt(String email) {
    _loginAttempts[email] ??= [];
    _loginAttempts[email]!.add(DateTime.now());

    // Remove attempts older than 1 hour
    _loginAttempts[email]!.removeWhere((attempt) =>
        DateTime.now().difference(attempt) > const Duration(hours: 1));

    // Check if account should be locked
    if (_loginAttempts[email]!.length >= _maxLoginAttempts) {
      _lockedAccounts[email] = DateTime.now();
    }
  }

  void _clearFailedAttempts(String email) {
    _loginAttempts.remove(email);
    _lockedAccounts.remove(email);
  }

  Future<User?> _getUserByEmail(String email) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return User.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting user by email: $e');
      return null;
    }
  }

  Future<void> _createUserDocument(User user) async {
    await _firestore.collection('users').doc(user.id).set(user.toFirestore());
  }

  Future<void> _updateLastLogin(String userId) async {
    await _firestore.collection('users').doc(userId).update({
      'lastLoginAt': DateTime.now(),
    });
  }

  Future<UserSession> _createUserSession(String userId,
      [String? deviceId, String? deviceInfo]) async {
    final sessionId = _generateSessionId();
    final session = UserSession(
      id: sessionId,
      userId: userId,
      deviceId: deviceId,
      deviceInfo: deviceInfo,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(_sessionTimeout),
      isActive: true,
    );

    await _firestore
        .collection('user_sessions')
        .doc(sessionId)
        .set(session.toFirestore());
    _activeSessions[userId] = session;

    return session;
  }

  Future<void> _endUserSession(String userId) async {
    final session = _activeSessions[userId];
    if (session != null) {
      await _firestore.collection('user_sessions').doc(session.id).update({
        'isActive': false,
        'endedAt': DateTime.now(),
      });
      _activeSessions.remove(userId);
    }
  }

  String _generateSessionId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecond;
    final data = '$timestamp$random';
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 32);
  }

  Future<void> _logSecurityEvent({
    required String userId,
    required SecurityEventType event,
    required String details,
  }) async {
    try {
      final securityEvent = SecurityEvent(
        id: _generateSessionId(),
        userId: userId,
        eventType: event,
        details: details,
        timestamp: DateTime.now(),
        ipAddress: 'unknown', // Would be passed from client
        userAgent: 'unknown', // Would be passed from client
      );

      await _firestore
          .collection('security_events')
          .add(securityEvent.toFirestore());
    } catch (e) {
      Logger.error('Error logging security event: $e');
    }
  }

  Map<String, dynamic> _getDefaultPreferences() {
    return {
      'language': 'en',
      'notifications': true,
      'soundEffects': true,
      'darkMode': false,
      'emailNotifications': true,
      'pushNotifications': true,
      'studyReminders': true,
    };
  }

  Map<String, dynamic> _getDefaultStatistics() {
    return {
      'totalXP': 0,
      'currentLevel': 1,
      'dailyStreak': 0,
      'lastStudyDate': null,
      'totalStudyTime': 0,
      'cardsReviewed': 0,
      'quizzesCompleted': 0,
      'battlesWon': 0,
    };
  }

  Map<String, dynamic> _getDefaultSecuritySettings() {
    return {
      'twoFactorEnabled': false,
      'loginNotifications': true,
      'sessionTimeout': 24, // hours
      'allowMultipleSessions': true,
      'requirePasswordChange': false,
    };
  }

  List<String> _getDefaultPermissions(UserRole role) {
    switch (role) {
      case UserRole.student:
        return ['read_profile', 'update_profile', 'create_study_sessions'];
      case UserRole.teacher:
        return [
          'read_profile',
          'update_profile',
          'create_study_sessions',
          'manage_groups',
          'view_analytics'
        ];
      case UserRole.admin:
        return ['*']; // All permissions
      case UserRole.superAdmin:
        return ['*']; // All permissions (super admin has full access)
    }
  }

  DataValidationResult _validateUserData(Map<String, dynamic> data) {
    // Implement data validation logic
    return DataValidationResult(true, '');
  }

  String _handleAuthException(dynamic e) {
    if (e is firebase_auth.FirebaseAuthException) {
      switch (e.code) {
        case 'weak-password':
          return 'The password provided is too weak.';
        case 'email-already-in-use':
          return 'An account already exists for this email.';
        case 'user-not-found':
          return 'No user found for this email.';
        case 'wrong-password':
          return 'Wrong password provided.';
        case 'invalid-email':
          return 'The email address is not valid.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'operation-not-allowed':
          return 'Email/password accounts are not enabled.';
        default:
          return 'An error occurred: ${e.message}';
      }
    }
    return 'An unexpected error occurred. Please try again.';
  }
}

// Supporting classes
class AuthResult {
  AuthResult._({
    required this.isSuccess,
    this.errorMessage,
    this.user,
    this.session,
  });

  factory AuthResult.success([User? user, UserSession? session]) {
    return AuthResult._(
      isSuccess: true,
      user: user,
      session: session,
    );
  }

  factory AuthResult.error(String message) {
    return AuthResult._(
      isSuccess: false,
      errorMessage: message,
    );
  }
  final bool isSuccess;
  final String? errorMessage;
  final User? user;
  final UserSession? session;
}

class PasswordValidationResult {
  PasswordValidationResult(this.isValid, this.errorMessage);
  final bool isValid;
  final String errorMessage;
}

class DataValidationResult {
  DataValidationResult(this.isValid, this.errorMessage);
  final bool isValid;
  final String errorMessage;
}

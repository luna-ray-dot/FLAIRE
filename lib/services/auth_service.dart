import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:crypto/crypto.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../models/user.dart';
import '../core/result/result.dart';
import '../utils/error_handler.dart';
import '../utils/logger.dart';
import '../core/validation/validators.dart';
import '../utils/network_helper.dart';
import '../utils/retry_helper.dart';

class AuthService {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();
  final NetworkHelper _networkHelper = NetworkHelper();
  final RetryHelper _retryHelper = RetryHelper();

  // Initialize Google Sign-In (call this before using Google Sign-In)
  Future<void> _initializeGoogleSignIn() async {
    await _googleSignIn.initialize(
      serverClientId:
          '875756370813-21s1n5biqr59120uh5qjjkt4331s610o.apps.googleusercontent.com',
    );
  }

  // Security settings
  static const int _maxLoginAttempts = 5;
  static const Duration _lockoutDuration = Duration(minutes: 15);

  // Track login attempts for security
  final Map<String, List<DateTime>> _loginAttempts = {};
  final Map<String, DateTime> _lockedAccounts = {};

  // Get current user
  firebase_auth.User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<firebase_auth.User?> get authStateChanges => _auth.authStateChanges();

  // Check internet connectivity
  Future<bool> _hasInternetConnection() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      return connectivityResult.isNotEmpty &&
          !connectivityResult.contains(ConnectivityResult.none);
    } catch (e) {
      // If connectivity check fails, assume no connection
      return false;
    }
  }

  // Sign up with email and password - ENHANCED with email verification
  Future<Result<firebase_auth.User>> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      // Check internet connectivity first
      final hasInternet = await _hasInternetConnection();
      if (!hasInternet) {
        return Result.error(
          'Poor internet connection. Please check your network and try again.',
        );
      }

      // Validate inputs
      final emailError = Validators.email(email);
      if (emailError != null) {
        return Result.error(emailError);
      }

      // Enhanced password validation
      final passwordError = _validatePasswordStrength(password);
      if (passwordError != null) {
        return Result.error(passwordError);
      }

      final displayNameError = Validators.displayName(displayName);
      if (displayNameError != null) {
        return Result.error(displayNameError);
      }

      // Sanitize inputs
      final sanitizedEmail = Validators.sanitize(email.toLowerCase().trim());
      final sanitizedDisplayName = Validators.sanitize(displayName.trim());

      // Check if user already exists
      final existingUser = await _checkUserExists(sanitizedEmail);
      if (existingUser) {
        return Result.error('An account with this email already exists');
      }

      // Create user with Firebase Auth
      final firebase_auth.UserCredential result =
          await _auth.createUserWithEmailAndPassword(
        email: sanitizedEmail,
        password: password,
      );

      final firebase_auth.User? user = result.user;
      if (user == null) {
        return Result.error('Failed to create user account');
      }

      // Update display name
      await user.updateDisplayName(sanitizedDisplayName);

      // 🔐 SECURITY: Send email verification (prevents fake emails)
      try {
        await user.sendEmailVerification();
        print('✅ Email verification sent to: $sanitizedEmail');
      } catch (e) {
        print('⚠️ Failed to send verification email: $e');
        // Continue anyway - user can resend later
      }

      // Create user document in Firestore
      final createUserResult = await _createUserDocument(
          user.uid, sanitizedEmail, sanitizedDisplayName);

      if (createUserResult.isError) {
        // If Firestore creation fails, delete the Firebase Auth user
        await user.delete();
        return Result.error(
            'Failed to create user profile: ${createUserResult.errorMessage}');
      }

      // Log security event
      await _logSecurityEvent(
        userId: user.uid,
        eventType: 'account_created',
        details: 'Account created with email: $sanitizedEmail',
      );

      // Set user context for error reporting
      _errorHandler.setUserContext(
          userId: user.uid,
          email: sanitizedEmail,
          userData: {'displayName': sanitizedDisplayName});

      // Update last login via callable function
      try {
        await FirebaseFunctions.instance
            .httpsCallable('updateUserLastLogin')
            .call();
      } catch (e) {
        Logger.warning('Failed to update last login timestamp: $e');
        // Non-critical - continue with login
      }

      return Result.success(user);
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'email_signup');
      return Result.error(_handleAuthException(e).toString(), e);
    }
  }

  // Sign in with email and password - ENHANCED with email verification check
  Future<Result<firebase_auth.User>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      // Check internet connectivity first
      final hasInternet = await _hasInternetConnection();
      if (!hasInternet) {
        return Result.error(
          'Poor internet connection. Please check your network and try again.',
        );
      }

      // 🔐 SECURITY: Check if account is locked due to failed attempts
      if (_isAccountLocked(email)) {
        final lockTime = _lockedAccounts[email];
        final remainingTime =
            _lockoutDuration - DateTime.now().difference(lockTime!);
        final minutes = remainingTime.inMinutes;
        return Result.error(
            'Account temporarily locked due to too many failed attempts. Try again in $minutes minutes.');
      }

      // Validate inputs
      final emailError = Validators.email(email);
      if (emailError != null) {
        return Result.error(emailError);
      }

      if (password.isEmpty) {
        return Result.error('Password is required');
      }

      // Sanitize email
      final sanitizedEmail = Validators.sanitize(email.toLowerCase().trim());

      // Sign in with Firebase Auth
      final firebase_auth.UserCredential result =
          await _auth.signInWithEmailAndPassword(
        email: sanitizedEmail,
        password: password,
      );

      final firebase_auth.User? user = result.user;
      if (user == null) {
        return Result.error('Failed to sign in');
      }

      // 🔐 SECURITY: Check email verification status
      await user.reload(); // Refresh user data
      if (!user.emailVerified) {
        // Log failed login attempt due to unverified email
        await _logSecurityEvent(
          userId: user.uid,
          eventType: 'login_blocked_unverified',
          details: 'Login attempt blocked - email not verified',
        );

        return Result.error(
            'Please verify your email before signing in. Check your inbox for the verification link.');
      }

      // 🔐 SECURITY: Clear failed login attempts on successful login
      _clearFailedAttempts(sanitizedEmail);

      // Log successful login
      await _logSecurityEvent(
        userId: user.uid,
        eventType: 'login_success',
        details: 'Successful login from email: $sanitizedEmail',
      );

      // Set user context for error reporting
      _errorHandler.setUserContext(
          userId: user.uid,
          email: sanitizedEmail,
          userData: {'displayName': user.displayName});

      // Update last login via callable function
      try {
        await FirebaseFunctions.instance
            .httpsCallable('updateUserLastLogin')
            .call();
      } catch (e) {
        Logger.warning('Failed to update last login timestamp: $e');
        // Non-critical - continue with login
      }

      return Result.success(user);
    } catch (e) {
      // 🔐 SECURITY: Record failed login attempt
      _recordFailedAttempt(email);

      // Log failed login
      await _logSecurityEvent(
        userId: email,
        eventType: 'login_failed',
        details: 'Failed login attempt: ${_handleAuthException(e)}',
      );

      _errorHandler.handleAuthError(e, authMethod: 'email_signin');
      return Result.error(_handleAuthException(e).toString(), e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Send password reset email - ENHANCED with security logging
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      final sanitizedEmail = Validators.sanitize(email.toLowerCase().trim());

      await _auth.sendPasswordResetEmail(email: sanitizedEmail);

      // Log security event
      await _logSecurityEvent(
        userId: sanitizedEmail,
        eventType: 'password_reset_requested',
        details: 'Password reset requested for: $sanitizedEmail',
      );
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Get user data from Firestore
  Future<Result<User>> getUserData(String uid, {int maxRetries = 3}) async {
    // Check network connectivity before attempting
    if (!await _networkHelper.isConnected()) {
      Logger.warning('⚠️ getUserData: No network connection');
      return Result.error(
        'No internet connection. Please check your network and try again.',
      );
    }

    try {
      // Use RetryHelper with aggressive config for better resilience
      final user = await _retryHelper.execute<User>(
        operationName: 'getUserData',
        operation: () async {
          final DocumentSnapshot doc = await _firestore
              .collection('users')
              .doc(uid)
              .get()
              .timeout(const Duration(seconds: 10)); // Increased from 5s to 10s

          if (doc.exists) {
            return User.fromFirestore(doc);
          }
          throw Exception('User not found');
        },
        config: RetryConfig.aggressive,
        shouldRetry: (error) {
          // Don't retry on permission denied or user-not-found
          if (error is FirebaseException) {
            if (error.code == 'permission-denied' ||
                error.code == 'not-found' ||
                error.message?.contains('billing') == true) {
              return false;
            }
          }
          // Retry on network errors, timeouts, and transient failures
          return RetryHelper.isRetryableException(error);
        },
      );

      return Result.success(user);
    } catch (error) {
      _errorHandler.handleError(error, context: 'Get user data');

      // Provide user-friendly error message
      if (error is FirebaseException) {
        if (error.code == 'permission-denied') {
          return Result.error(
            'Access denied. Please check your permissions.',
            error,
          );
        } else if (error.code == 'unavailable') {
          return Result.error(
            'Service temporarily unavailable. Please try again.',
            error,
          );
        }
      }

      return Result.error(
        'Failed to load user data. Please check your connection and try again.',
        error,
      );
    }
  }

  // Check if user exists by email
  Future<bool> _checkUserExists(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Check user exists');
      return false;
    }
  }

  // Create user document in Firestore aligned with models/user.dart
  Future<Result<void>> _createUserDocument(
      String uid, String email, String displayName) async {
    try {
      final user = User(
        id: uid,
        email: email,
        displayName: displayName,
        profilePhoto: null,
        phoneNumber: null,
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
        isEmailVerified: false,
        provider: 'email',
        onboardingCompleted: false,
        onboardingAnswers: const {},
        preferences: const {
          'language': 'en',
          'notifications': true,
          'soundEffects': true,
          'darkMode': false,
        },
        statistics: const {
          'totalXP': 0,
          'currentLevel': 1,
          'dailyStreak': 0,
          'lastStudyDate': null,
          'totalStudyTime': 0,
          'cardsReviewed': 0,
          'quizzesCompleted': 0,
          'battlesWon': 0,
        },
        securitySettings: const {
          'twoFactorAuth': {'enabled': false},
          'failedLoginAttempts': 0,
          'lockoutUntil': null,
        },
        additionalData: const {},
        isActive: true,
        role: UserRole.student,
        permissions: const [],
        updatedAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(uid).set(user.toFirestore());
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Create user document');
      return Result.error('Failed to create user document: $e', e);
    }
  }

  // Update user data
  Future<void> updateUserData(String uid, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(uid).update(data);
    } catch (e) {
      throw Exception('Failed to update user data: $e');
    }
  }

  // Handle authentication exceptions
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

  // Google Sign-In with v7.2.0 API
  Future<firebase_auth.User?> signInWithGoogle() async {
    try {
      // Initialize Google Sign-In first
      await _initializeGoogleSignIn();

      // First, disconnect any existing cached account (more aggressive than signOut)
      try {
        await _googleSignIn.disconnect();
      } catch (_) {
        // Ignore disconnect errors, try signOut as fallback
        try {
          await _googleSignIn.signOut();
        } catch (_) {
          // Ignore sign-out errors too
        }
      }

      // Define scopes needed for authentication
      const List<String> scopes = [
        'email',
        'https://www.googleapis.com/auth/userinfo.profile'
      ];

      // Authenticate with Google (shows sign-in UI)
      final googleUser = await _googleSignIn.authenticate(
        scopeHint: scopes,
      );

      // Get ID token from authentication
      final GoogleSignInAuthentication authentication =
          googleUser.authentication;

      // Try to get access token from authorization (may fail if scopes not granted)
      String? accessToken;
      try {
        // First try to get authorization silently
        final GoogleSignInClientAuthorization? authorization =
            await googleUser.authorizationClient.authorizationForScopes(scopes);

        if (authorization != null) {
          accessToken = authorization.accessToken;
        } else {
          // If silent authorization fails, request with user interaction
          final GoogleSignInClientAuthorization authorizationWithPrompt =
              await googleUser.authorizationClient.authorizeScopes(scopes);
          accessToken = authorizationWithPrompt.accessToken;
        }
      } catch (authError) {
        // Authorization failed - continue with ID token only if available
        // Firebase can still authenticate with just the ID token
        debugPrint(
            'Authorization error (continuing with ID token): $authError');
      }

      // Create Firebase credential - accessToken is optional, idToken is required
      if (authentication.idToken == null) {
        throw Exception(
            'Failed to get ID token from Google. Please check your Firebase and Google Cloud Console configuration.');
      }

      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: authentication.idToken,
      );

      // Sign in to Firebase with the Google credential
      final firebase_auth.UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      final firebase_auth.User? user = userCredential.user;

      if (user != null) {
        // Check if user exists in Firestore, if not create them
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        if (!userDoc.exists) {
          // Create new user document
          final newUser = User(
            id: user.uid,
            email: user.email ?? '',
            displayName: user.displayName ?? '',
            profilePhoto: user.photoURL,
            phoneNumber: null,
            createdAt: DateTime.now(),
            lastLoginAt: DateTime.now(),
            isEmailVerified: user.emailVerified,
            provider: 'google',
            onboardingCompleted: false,
            onboardingAnswers: const {},
            preferences: const {
              'language': 'en',
              'notifications': true,
              'soundEffects': true,
              'darkMode': false,
            },
            statistics: const {
              'totalXP': 0,
              'currentLevel': 1,
              'dailyStreak': 0,
              'lastStudyDate': null,
              'totalStudyTime': 0,
              'cardsReviewed': 0,
              'quizzesCompleted': 0,
              'battlesWon': 0,
            },
            securitySettings: const {
              'twoFactorAuth': {'enabled': false},
              'failedLoginAttempts': 0,
              'lockoutUntil': null,
            },
            additionalData: const {},
            isActive: true,
            role: UserRole.student,
            permissions: const [],
            updatedAt: DateTime.now(),
          );

          await _firestore
              .collection('users')
              .doc(user.uid)
              .set(newUser.toFirestore());
        } else {
          // Update last login time
          try {
            await FirebaseFunctions.instance
                .httpsCallable('updateUserLastLogin')
                .call();
          } catch (e) {
            Logger.warning(
                'Failed to update last login for Google sign-in: $e');
            // Non-critical - continue with login
          }
        }

        // Set user context for error reporting
        _errorHandler.setUserContext(
            userId: user.uid,
            email: user.email,
            userData: {'displayName': user.displayName});
      }

      return user;
    } on GoogleSignInException catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_signin');

      // Provide user-friendly error messages based on error code
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw Exception('Google Sign-In was canceled. Please try again.');
      } else if (e.code == GoogleSignInExceptionCode.interrupted) {
        throw Exception('Google Sign-In was interrupted. Please try again.');
      } else if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw Exception(
            'Google Sign-In configuration error. Please contact support.');
      } else if (e.code == GoogleSignInExceptionCode.uiUnavailable) {
        throw Exception('Unable to show Google Sign-In. Please try again.');
      } else if (e.code == GoogleSignInExceptionCode.userMismatch) {
        // Clear cached credentials and retry
        try {
          await _googleSignIn.disconnect();
        } catch (disconnectError) {
          Logger.warning(
              'Failed to disconnect Google account: $disconnectError');
        }
        throw Exception('User mismatch. Please try signing in again.');
      } else if (e.toString().contains('Account reauth failed') ||
          e.toString().contains('[16]') ||
          e.toString().contains('DEVELOPER_ERROR') ||
          e.toString().contains('10:')) {
        // DEVELOPER_ERROR (code 10) - SHA-1 or OAuth configuration issue
        try {
          await _googleSignIn.disconnect();
        } catch (disconnectError) {
          Logger.warning(
              'Failed to disconnect on developer error: $disconnectError');
        }
        throw Exception(
            'Google Sign-In configuration error. Please contact support if this persists.');
      } else if (e.toString().contains('12500') ||
          e.toString().contains('sign_in_required')) {
        throw Exception('Please sign in to your Google account first.');
      } else if (e.toString().contains('12501')) {
        throw Exception('Google Sign-In was canceled.');
      } else if (e.toString().contains('12502')) {
        throw Exception('Google Sign-In is already in progress. Please wait.');
      } else if (e.toString().contains('network') ||
          e.toString().contains('connection')) {
        throw Exception(
            'Network error. Please check your internet connection and try again.');
      }

      throw Exception('Google Sign-In failed. Please try again. (${e.code})');
    } on firebase_auth.FirebaseAuthException catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_signin_firebase');

      // Handle Firebase-specific auth errors
      if (e.code == 'account-exists-with-different-credential') {
        throw Exception(
            'An account already exists with this email using a different sign-in method.');
      } else if (e.code == 'invalid-credential') {
        throw Exception('Invalid credentials. Please try again.');
      } else if (e.code == 'user-disabled') {
        throw Exception('This account has been disabled.');
      }

      throw Exception('Authentication failed: ${e.message}');
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_signin');

      // Provide more context for generic errors
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('network') || errorStr.contains('connection')) {
        throw Exception(
            'Network error. Please check your internet connection.');
      } else if (errorStr.contains('timeout')) {
        throw Exception('Request timed out. Please try again.');
      }

      throw Exception('Google Sign-In failed. Please try again.');
    }
  }

  // Sign out from Google
  Future<void> signOutFromGoogle() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      _errorHandler.handleError(e, context: 'Google Sign-Out');
      throw Exception('Failed to sign out from Google: $e');
    }
  }

  // Check if user is signed in with Google (checks authentication stream)
  Future<bool> isSignedInWithGoogle() async {
    try {
      // Attempt lightweight authentication to check if user is signed in
      final account = await _googleSignIn.attemptLightweightAuthentication();
      return account != null;
    } catch (e) {
      return false;
    }
  }

  // Get Google user info
  Future<GoogleSignInAccount?> getGoogleUser() async {
    try {
      return await _googleSignIn.attemptLightweightAuthentication();
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get Google User');
      return null;
    }
  }

  // Link Google account to existing email/password account
  Future<void> linkGoogleAccount() async {
    try {
      final firebase_auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('No user logged in');

      // Initialize Google Sign-In first
      await _initializeGoogleSignIn();

      // Authenticate with Google
      final googleUser = await _googleSignIn.authenticate(
        scopeHint: [
          'email',
          'https://www.googleapis.com/auth/userinfo.profile'
        ],
      );

      // Get tokens
      final GoogleSignInAuthentication authentication =
          googleUser.authentication;
      final GoogleSignInClientAuthorization? authorization =
          await googleUser.authorizationClient.authorizationForScopes([
        'email',
        'https://www.googleapis.com/auth/userinfo.profile',
      ]);

      if (authorization == null) {
        throw Exception('Failed to get authorization');
      }

      // Create credential
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
        idToken: authentication.idToken,
      );

      // Link credential to current user
      await currentUser.linkWithCredential(credential);
    } on GoogleSignInException catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_link');
      throw Exception('Failed to link Google account: ${e.code}');
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_link');
      throw Exception('Failed to link Google account: $e');
    }
  }

  // Unlink Google account
  Future<void> unlinkGoogleAccount() async {
    try {
      final firebase_auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('No user logged in');

      // Unlink from Firebase
      await currentUser.unlink(firebase_auth.GoogleAuthProvider.PROVIDER_ID);

      // Sign out from Google
      await _googleSignIn.signOut();
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_unlink');
      throw Exception('Failed to unlink Google account: $e');
    }
  }

  // Check if account is linked to Google
  bool isLinkedToGoogle() {
    final firebase_auth.User? currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    return currentUser.providerData.any((provider) =>
        provider.providerId == firebase_auth.GoogleAuthProvider.PROVIDER_ID);
  }

  // Get all linked providers
  List<String> getLinkedProviders() {
    final firebase_auth.User? currentUser = _auth.currentUser;
    if (currentUser == null) return [];

    return currentUser.providerData
        .map((provider) => provider.providerId)
        .toList();
  }

  // ============================================
  // APPLE SIGN-IN METHODS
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

  /// Sign in with Apple ID
  Future<firebase_auth.User?> signInWithApple() async {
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
      final firebase_auth.UserCredential userCredential =
          await _auth.signInWithCredential(oauthCredential);

      final firebase_auth.User? user = userCredential.user;

      if (user != null) {
        // Check if user exists in Firestore, if not create them
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        if (!userDoc.exists) {
          // Apple provides name only on first sign-in
          String displayName = user.displayName ?? '';
          if (displayName.isEmpty && appleCredential.givenName != null) {
            displayName =
                '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'
                    .trim();
            // Update Firebase Auth display name
            await user.updateDisplayName(displayName);
          }

          // Create new user document
          final newUser = User(
            id: user.uid,
            email: user.email ?? appleCredential.email ?? '',
            displayName: displayName.isNotEmpty ? displayName : 'Apple User',
            profilePhoto: user.photoURL,
            phoneNumber: null,
            createdAt: DateTime.now(),
            lastLoginAt: DateTime.now(),
            isEmailVerified: user.emailVerified,
            provider: 'apple',
            onboardingCompleted: false,
            onboardingAnswers: const {},
            preferences: const {
              'language': 'en',
              'notifications': true,
              'soundEffects': true,
              'darkMode': false,
            },
            statistics: const {
              'totalXP': 0,
              'currentLevel': 1,
              'dailyStreak': 0,
              'lastStudyDate': null,
              'totalStudyTime': 0,
              'cardsReviewed': 0,
              'quizzesCompleted': 0,
              'battlesWon': 0,
            },
            securitySettings: const {
              'twoFactorAuth': {'enabled': false},
              'failedLoginAttempts': 0,
              'lockoutUntil': null,
            },
            additionalData: {
              'appleUserId': appleCredential.userIdentifier,
            },
            isActive: true,
            role: UserRole.student,
            permissions: const [],
            updatedAt: DateTime.now(),
          );

          await _firestore
              .collection('users')
              .doc(user.uid)
              .set(newUser.toFirestore());
        } else {
          // Update last login time
          try {
            await FirebaseFunctions.instance
                .httpsCallable('updateUserLastLogin')
                .call();
          } catch (e) {
            Logger.warning('Failed to update last login for Apple sign-in: $e');
            // Non-critical - continue with login
          }
        }

        // Set user context for error reporting
        _errorHandler.setUserContext(
            userId: user.uid,
            email: user.email,
            userData: {'displayName': user.displayName});
      }

      return user;
    } on SignInWithAppleAuthorizationException catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'apple_signin');
      switch (e.code) {
        case AuthorizationErrorCode.canceled:
          throw Exception('Apple Sign-In was cancelled');
        case AuthorizationErrorCode.failed:
          throw Exception('Apple Sign-In failed: ${e.message}');
        case AuthorizationErrorCode.invalidResponse:
          throw Exception('Invalid response from Apple Sign-In');
        case AuthorizationErrorCode.notHandled:
          throw Exception('Apple Sign-In request not handled');
        case AuthorizationErrorCode.unknown:
          throw Exception('Unknown error during Apple Sign-In');
        default:
          throw Exception('Apple Sign-In error: ${e.code}');
      }
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'apple_signin');
      throw Exception('Apple Sign-In failed: $e');
    }
  }

  /// Link Apple account to existing email/password account
  Future<void> linkAppleAccount() async {
    try {
      final firebase_auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('No user logged in');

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

      // Link credential to current user
      await currentUser.linkWithCredential(oauthCredential);

      // Update user document with Apple user ID
      await _firestore.collection('users').doc(currentUser.uid).update({
        'additionalData.appleUserId': appleCredential.userIdentifier,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on SignInWithAppleAuthorizationException catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'apple_link');
      throw Exception('Failed to link Apple account: ${e.code}');
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'apple_link');
      throw Exception('Failed to link Apple account: $e');
    }
  }

  /// Unlink Apple account
  Future<void> unlinkAppleAccount() async {
    try {
      final firebase_auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('No user logged in');

      // Unlink from Firebase
      await currentUser.unlink('apple.com');

      // Remove Apple user ID from Firestore
      await _firestore.collection('users').doc(currentUser.uid).update({
        'additionalData.appleUserId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'apple_unlink');
      throw Exception('Failed to unlink Apple account: $e');
    }
  }

  /// Check if account is linked to Apple
  bool isLinkedToApple() {
    final firebase_auth.User? currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    return currentUser.providerData
        .any((provider) => provider.providerId == 'apple.com');
  }

  /// Check if Apple Sign-In is available on this platform
  Future<bool> isAppleSignInAvailable() async {
    try {
      return await SignInWithApple.isAvailable();
    } catch (e) {
      return false;
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String userId,
    required String displayName,
    String? profileImageUrl,
  }) async {
    try {
      final Map<String, dynamic> updateData = {
        'displayName': displayName,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (profileImageUrl != null) {
        updateData['profileImageUrl'] = profileImageUrl;
      }

      await _firestore.collection('users').doc(userId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update profile: ${e.toString()}');
    }
  }

  // Update learning profile
  Future<void> updateLearningProfile({
    required String userId,
    required String learningStyle,
    required String difficulty,
    required List<String> subjects,
    required List<String> goals,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'learningProfile': {
          'learningStyle': learningStyle,
          'difficulty': difficulty,
          'subjects': subjects,
          'goals': goals.map((goal) => {'name': goal}).toList(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update learning profile: ${e.toString()}');
    }
  }

  // ============================================
  // EMAIL VERIFICATION METHODS
  // ============================================

  /// Send email verification to current user
  Future<Result<void>> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('No user logged in');
      }

      if (user.emailVerified) {
        return Result.error('Email is already verified');
      }

      await user.sendEmailVerification();

      await _logSecurityEvent(
        userId: user.uid,
        eventType: 'email_verification_sent',
        details: 'Email verification sent to: ${user.email}',
      );

      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Send email verification');
      return Result.error(
          'Failed to send verification email: ${_handleAuthException(e)}', e);
    }
  }

  /// Check if current user's email is verified (refreshes user data)
  Future<bool> isEmailVerified() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      await user.reload(); // Refresh user data from server
      return user.emailVerified;
    } catch (e) {
      _errorHandler.handleError(e, context: 'Check email verification');
      return false;
    }
  }

  /// Resend email verification with cooldown check
  Future<Result<void>> resendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('No user logged in');
      }

      if (user.emailVerified) {
        return Result.error('Email is already verified');
      }

      // Send verification email
      await user.sendEmailVerification();

      await _logSecurityEvent(
        userId: user.uid,
        eventType: 'email_verification_resent',
        details: 'Email verification resent to: ${user.email}',
      );

      return Result.success(null);
    } catch (e) {
      if (e is firebase_auth.FirebaseAuthException &&
          e.code == 'too-many-requests') {
        return Result.error(
            'Too many requests. Please wait a few minutes before trying again.');
      }
      _errorHandler.handleError(e, context: 'Resend email verification');
      return Result.error(
          'Failed to resend verification email: ${_handleAuthException(e)}', e);
    }
  }

  // ============================================
  // SECURITY HELPER METHODS
  // ============================================

  /// Validate password strength (enhanced from basic validation)
  String? _validatePasswordStrength(String password) {
    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Password must contain at least one uppercase letter';
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Password must contain at least one lowercase letter';
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Password must contain at least one number';
    }

    if (!RegExp(r'[!@#\$&*~\-_=+\[\]{}|;:,.<>?/]').hasMatch(password)) {
      return 'Password must contain at least one special character (!@#\$&*~-_=+[]{}|;:,.<>?/)';
    }

    return null; // Password is strong
  }

  /// Check if account is locked due to failed login attempts
  bool _isAccountLocked(String email) {
    final lockTime = _lockedAccounts[email];
    if (lockTime == null) return false;

    // Check if lockout period has expired
    if (DateTime.now().difference(lockTime) > _lockoutDuration) {
      _lockedAccounts.remove(email);
      _loginAttempts.remove(email);
      return false;
    }

    return true;
  }

  /// Record a failed login attempt
  void _recordFailedAttempt(String email) {
    _loginAttempts[email] ??= [];
    _loginAttempts[email]!.add(DateTime.now());

    // Remove attempts older than 1 hour
    _loginAttempts[email]!.removeWhere((attempt) =>
        DateTime.now().difference(attempt) > const Duration(hours: 1));

    // Lock account if too many failed attempts
    if (_loginAttempts[email]!.length >= _maxLoginAttempts) {
      _lockedAccounts[email] = DateTime.now();
      print(
          '🔒 Account locked for $email due to ${_loginAttempts[email]!.length} failed attempts');
    }
  }

  /// Clear failed login attempts (called on successful login)
  void _clearFailedAttempts(String email) {
    _loginAttempts.remove(email);
    _lockedAccounts.remove(email);
  }

  /// Log security events to Firestore
  Future<void> _logSecurityEvent({
    required String userId,
    required String eventType,
    required String details,
  }) async {
    try {
      // Get device info for user agent
      String userAgent = 'unknown';
      try {
        final deviceInfo = DeviceInfoPlugin();
        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          userAgent =
              'Android/${androidInfo.version.release} (${androidInfo.brand} ${androidInfo.model})';
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          userAgent = 'iOS/${iosInfo.systemVersion} (${iosInfo.model})';
        }
      } catch (_) {
        // Silently ignore device info errors
      }

      await _firestore.collection('security_events').add({
        'userId': userId,
        'eventType': eventType,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
        'platform': Platform.operatingSystem,
        'userAgent': userAgent,
      });
    } catch (e) {
      // Don't throw - logging failure shouldn't break auth flow
      print('⚠️ Failed to log security event: $e');
    }
  }
}

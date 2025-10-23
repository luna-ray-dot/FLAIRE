import 'dart:convert';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import '../models/user.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../core/validation/validators.dart';

class AuthService {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  // Get current user
  firebase_auth.User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<firebase_auth.User?> get authStateChanges => _auth.authStateChanges();

  // Sign up with email and password
  Future<Result<firebase_auth.User>> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      // Validate inputs
      final emailError = Validators.email(email);
      if (emailError != null) {
        return Result.error(emailError);
      }

      final passwordError = Validators.password(password);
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

      // Create user document in Firestore
      final createUserResult = await _createUserDocument(
          user.uid, sanitizedEmail, sanitizedDisplayName);

      if (createUserResult.isError) {
        // If Firestore creation fails, delete the Firebase Auth user
        await user.delete();
        return Result.error(
            'Failed to create user profile: ${createUserResult.errorMessage}');
      }

      // Set user context for error reporting
      _errorHandler.setUserContext(user.uid,
          email: sanitizedEmail, displayName: sanitizedDisplayName);
      // Update last login via callable function
      try {
        await FirebaseFunctions.instance
            .httpsCallable('updateUserLastLogin')
            .call();
      } catch (_) {}

      return Result.success(user);
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'email_signup');
      return Result.error(_handleAuthException(e).toString(), e);
    }
  }

  // Sign in with email and password
  Future<Result<firebase_auth.User>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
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

      // Set user context for error reporting
      _errorHandler.setUserContext(user.uid,
          email: sanitizedEmail, displayName: user.displayName);
      // Update last login via callable function
      try {
        await FirebaseFunctions.instance
            .httpsCallable('updateUserLastLogin')
            .call();
      } catch (_) {}

      return Result.success(user);
    } catch (e) {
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

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Get user data from Firestore
  Future<Result<User>> getUserData(String uid) async {
    try {
      final DocumentSnapshot doc =
          await _firestore.collection('users').doc(uid).get();

      if (doc.exists) {
        final user = User.fromFirestore(doc);
        return Result.success(user);
      }
      return Result.error('User not found');
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get user data');
      return Result.error('Failed to get user data: $e', e);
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
        throw Exception('Failed to get authorization');
      }

      // Create Firebase credential with both tokens
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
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
          } catch (_) {}
        }

        // Set user context for error reporting
        _errorHandler.setUserContext(user.uid,
            email: user.email, displayName: user.displayName);
      }

      return user;
    } on GoogleSignInException catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_signin');
      throw Exception('Google Sign-In failed: ${e.code}');
    } catch (e) {
      _errorHandler.handleAuthError(e, authMethod: 'google_signin');
      throw Exception('Google Sign-In failed: $e');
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
          } catch (_) {}
        }

        // Set user context for error reporting
        _errorHandler.setUserContext(user.uid,
            email: user.email, displayName: user.displayName);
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
}

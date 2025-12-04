import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_phone_auth_handler/firebase_phone_auth_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Phone Authentication Service
///
/// Provides SMS OTP verification using Firebase Phone Auth
/// Supports multi-factor authentication
class PhoneAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send OTP to phone number
  Future<bool> sendOTP({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification (Android only)
          await _auth.signInWithCredential(credential);
          Logger.info('Phone number auto-verified');
        },
        verificationFailed: (FirebaseAuthException e) {
          Logger.error('Phone verification failed: ${e.message}');
          onError(e.message ?? 'Verification failed');
        },
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId);
          Logger.info('OTP sent to $phoneNumber');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Timeout handling
        },
        timeout: const Duration(seconds: 60),
      );

      return true;
    } catch (e) {
      Logger.error('Error sending OTP: $e');
      onError(e.toString());
      return false;
    }
  }

  /// Verify OTP code and create/update user profile
  Future<UserCredential?> verifyOTP({
    required String verificationId,
    required String otpCode,
    bool isSignUp = false,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpCode,
      );

      final userCredential = await _auth.signInWithCredential(credential);

      if (userCredential.user != null) {
        final user = userCredential.user!;
        final userDoc = _firestore.collection('users').doc(user.uid);

        // Check if user document exists
        final docSnapshot = await userDoc.get();

        if (!docSnapshot.exists || isSignUp) {
          // CREATE new user profile for phone sign-up
          await userDoc.set({
            'id': user.uid,
            'email': user.email ?? '',
            'displayName': user.displayName ?? 'User',
            'phoneNumber': user.phoneNumber,
            'phoneVerified': true,
            'phoneVerifiedAt': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'onboardingCompleted': false,
            'emailVerified': user.emailVerified,
            'photoUrl': user.photoURL ?? '',
            'authProvider': 'phone',
            'isActive': true,
            'role': 'user',
            // Study settings defaults
            'studyStreak': 0,
            'totalStudyTime': 0,
            'totalCardsStudied': 0,
            'level': 1,
            'xp': 0,
            // Notification preferences
            'notificationSettings': {
              'pushEnabled': true,
              'emailEnabled': true,
              'studyReminders': true,
              'achievementAlerts': true,
            },
          }, SetOptions(merge: true));

          Logger.info(
              'New user profile created for phone sign-up: ${user.uid}');
        } else {
          // UPDATE existing user with phone verification
          await userDoc.update({
            'phoneNumber': user.phoneNumber,
            'phoneVerified': true,
            'phoneVerifiedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          Logger.info('Existing user phone verified: ${user.uid}');
        }
      }

      Logger.info('OTP verified successfully');
      return userCredential;
    } catch (e) {
      Logger.error('Error verifying OTP: $e');
      return null;
    }
  }

  /// Link phone number to existing account
  Future<bool> linkPhoneNumber({
    required String phoneNumber,
    required String otpCode,
    required String verificationId,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpCode,
      );

      await user.linkWithCredential(credential);

      // Update Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'phoneNumber': phoneNumber,
        'phoneVerified': true,
        'phoneLinkedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Phone number linked successfully');
      return true;
    } catch (e) {
      Logger.error('Error linking phone number: $e');
      return false;
    }
  }

  /// Enable multi-factor authentication with phone
  Future<bool> enableMFA(String phoneNumber) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      final session = await user.multiFactor.getSession();

      // Send verification code
      await FirebaseAuth.instance.verifyPhoneNumber(
        multiFactorSession: session,
        phoneNumber: phoneNumber,
        verificationCompleted: (_) {},
        verificationFailed: (e) {
          Logger.error('MFA verification failed: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          // Verification ID will be passed to completeMFAEnrollment
          Logger.info('MFA verification code sent');
        },
        codeAutoRetrievalTimeout: (_) {},
      );

      return true;
    } catch (e) {
      Logger.error('Error enabling MFA: $e');
      return false;
    }
  }

  /// Complete MFA enrollment
  Future<bool> completeMFAEnrollment({
    required String verificationId,
    required String otpCode,
    String displayName = 'Phone',
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpCode,
      );

      await user.multiFactor.enroll(
        PhoneMultiFactorGenerator.getAssertion(credential),
        displayName: displayName,
      );

      // Update Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'mfaEnabled': true,
        'mfaEnabledAt': FieldValue.serverTimestamp(),
      });

      Logger.info('MFA enrollment completed');
      return true;
    } catch (e) {
      Logger.error('Error completing MFA enrollment: $e');
      return false;
    }
  }

  /// Check if phone number is verified
  Future<bool> isPhoneVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      return doc.data()?['phoneVerified'] == true;
    } catch (e) {
      return false;
    }
  }

  /// Resend OTP
  Future<bool> resendOTP(String phoneNumber) async {
    return sendOTP(
      phoneNumber: phoneNumber,
      onCodeSent: (verificationId) {},
      onError: (error) {},
    );
  }
}

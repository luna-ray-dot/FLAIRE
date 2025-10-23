import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// Email service for sending emails via Firebase Cloud Functions
///
/// Uses Firebase Cloud Functions with SendGrid for reliable email delivery.
/// Requires:
/// - cloud_functions package in pubspec.yaml
/// - Firebase Cloud Functions deployed (see functions/ directory)
/// - SendGrid API key configured in Firebase Functions
class EmailService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Send parental consent email
  ///
  /// Sends an email to the parent with a consent link.
  /// The parent must click the link to approve their child's account.
  ///
  /// Throws [FirebaseFunctionsException] if email sending fails.
  Future<void> sendParentalConsentEmail({
    required String parentEmail,
    required String childName,
    required String consentToken,
    required String userId,
  }) async {
    try {
      debugPrint('Sending parental consent email to: $parentEmail');

      final result = await _functions
          .httpsCallable('sendParentalConsentEmail')
          .call<Map<String, dynamic>>({
        'parentEmail': parentEmail,
        'childName': childName,
        'consentToken': consentToken,
        'userId': userId,
      });

      if (result.data['success'] == true) {
        debugPrint('Parental consent email sent successfully');
      } else {
        throw Exception('Email sending failed: ${result.data['error']}');
      }
    } on FirebaseFunctionsException catch (e) {
      debugPrint('Firebase Functions error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Error sending parental consent email: $e');
      rethrow;
    }
  }

  /// Send account verification email
  ///
  /// Sends a verification email to the user's email address.
  Future<void> sendVerificationEmail({
    required String email,
    required String userName,
    required String verificationToken,
  }) async {
    try {
      debugPrint('Sending verification email to: $email');

      await _functions.httpsCallable('sendVerificationEmail').call({
        'email': email,
        'userName': userName,
        'verificationToken': verificationToken,
      });

      debugPrint('Verification email sent successfully');
    } catch (e) {
      debugPrint('Error sending verification email: $e');
      rethrow;
    }
  }

  /// Send password reset email
  ///
  /// Sends a password reset link to the user's email address.
  Future<void> sendPasswordResetEmail({
    required String email,
    required String resetToken,
  }) async {
    try {
      debugPrint('Sending password reset email to: $email');

      await _functions.httpsCallable('sendPasswordResetEmail').call({
        'email': email,
        'resetToken': resetToken,
      });

      debugPrint('Password reset email sent successfully');
    } catch (e) {
      debugPrint('Error sending password reset email: $e');
      rethrow;
    }
  }

  /// Send welcome email to new users
  ///
  /// Sends a welcome email after successful registration.
  Future<void> sendWelcomeEmail({
    required String email,
    required String userName,
  }) async {
    try {
      debugPrint('Sending welcome email to: $email');

      await _functions.httpsCallable('sendWelcomeEmail').call({
        'email': email,
        'userName': userName,
      });

      debugPrint('Welcome email sent successfully');
    } catch (e) {
      debugPrint('Error sending welcome email: $e');
      // Don't rethrow - welcome email is not critical
      debugPrint('Continuing despite welcome email failure');
    }
  }
}

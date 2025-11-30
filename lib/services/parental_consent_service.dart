import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/logger.dart';

/// Service to handle parental consent for COPPA compliance
///
/// This service manages:
/// - Creating and storing consent requests
/// - Sending consent emails via mailto: links (no backend required)
/// - Checking and updating consent status
/// - Handling consent approval/denial
class ParentalConsentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Singleton pattern
  static final ParentalConsentService _instance =
      ParentalConsentService._internal();
  factory ParentalConsentService() => _instance;
  ParentalConsentService._internal();

  /// Create a new parental consent request
  ///
  /// Returns the consent token that will be used for verification
  Future<String> createConsentRequest({
    required String userId,
    required String parentEmail,
    required String childName,
    required String childEmail,
    required DateTime birthdate,
  }) async {
    try {
      // Generate a unique consent token
      final consentToken = _generateConsentToken(userId);

      // Calculate age
      final age = _calculateAge(birthdate);

      // Create consent request document
      await _firestore.collection('parental_consent_requests').doc(userId).set({
        'userId': userId,
        'parentEmail': parentEmail,
        'childName': childName,
        'childEmail': childEmail,
        'birthdate': Timestamp.fromDate(birthdate),
        'age': age,
        'consentToken': consentToken,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 7)),
        ),
        'lastReminderSent': null,
        'reminderCount': 0,
      });

      // Update user document to reflect pending consent
      await _firestore.collection('users').doc(userId).update({
        'requiresParentalConsent': true,
        'parentalConsentGiven': false,
        'parentEmail': parentEmail,
        'accountStatus': 'pending_parental_consent',
        'isChild': true,
        'childSafeMode': true,
      });

      Logger.info(
          'Created parental consent request for user: $userId, parent: $parentEmail');

      return consentToken;
    } catch (e) {
      Logger.error('Error creating consent request: $e');
      rethrow;
    }
  }

  /// Send consent email to parent using mailto: link
  ///
  /// This opens the default email client with a pre-filled email
  Future<void> sendConsentEmailViaMailto({
    required BuildContext context,
    required String parentEmail,
    required String childName,
    required String consentToken,
    required String userId,
  }) async {
    try {
      // Create approval URL (this would typically be your app's deep link)
      // For now, we'll use a simple approach where parent replies to email
      final approvalUrl =
          'https://flaire.app/approve-consent?token=$consentToken&user=$userId';

      final subject = 'FLAIRE - Parental Consent Request for $childName';
      final body = '''
Dear Parent/Guardian,

Your child, $childName, has requested to create an account on FLAIRE, an AI-powered educational study platform.

As required by child protection laws (COPPA), we need your permission before activating their account.

ABOUT FLAIRE:
• FLAIRE is an educational app that helps students study more effectively
• We use AI to create personalized flashcards and study materials
• Your child's data is protected and used only for educational purposes
• Child safety mode is enabled by default for accounts under 13

TO APPROVE THIS REQUEST:
Please click the link below or copy it to your browser:
$approvalUrl

Alternatively, you can approve by replying to this email with "APPROVED" in the subject line.

This request will expire in 7 days. If you did not expect this request or have concerns, please contact us at support@flaire.app.

Best regards,
The FLAIRE Team

---
Note: If you believe this email was sent in error or you do not have a child named $childName, please ignore this email.
''';

      final mailtoUri = Uri(
        scheme: 'mailto',
        path: parentEmail,
        query: _encodeQueryParameters({
          'subject': subject,
          'body': body,
        }),
      );

      if (await canLaunchUrl(mailtoUri)) {
        await launchUrl(mailtoUri);
        Logger.info('Opened email client for parental consent');
      } else {
        // Fallback: show dialog with email content to copy
        if (context.mounted) {
          await _showEmailFallbackDialog(
            context,
            parentEmail,
            subject,
            body,
          );
        }
      }
    } catch (e) {
      Logger.error('Error sending consent email: $e');
      rethrow;
    }
  }

  /// Resend consent email
  Future<void> resendConsentEmail(String userId) async {
    try {
      final consentDoc = await _firestore
          .collection('parental_consent_requests')
          .doc(userId)
          .get();

      if (!consentDoc.exists) {
        throw Exception('No consent request found for this user');
      }

      final data = consentDoc.data()!;

      // Update reminder count and last sent time
      await consentDoc.reference.update({
        'lastReminderSent': FieldValue.serverTimestamp(),
        'reminderCount': (data['reminderCount'] ?? 0) + 1,
      });

      Logger.info('Consent email resent for user: $userId');
    } catch (e) {
      Logger.error('Error resending consent email: $e');
      rethrow;
    }
  }

  /// Check if consent has been approved
  Future<bool> checkConsentApproved(String userId) async {
    try {
      final consentDoc = await _firestore
          .collection('parental_consent_requests')
          .doc(userId)
          .get();

      if (!consentDoc.exists) return false;

      final status = consentDoc.data()?['status'] as String?;
      return status == 'approved';
    } catch (e) {
      Logger.error('Error checking consent status: $e');
      return false;
    }
  }

  /// Approve parental consent (called when parent approves)
  Future<void> approveConsent({
    required String userId,
    required String consentToken,
  }) async {
    try {
      // Verify consent token
      final consentDoc = await _firestore
          .collection('parental_consent_requests')
          .doc(userId)
          .get();

      if (!consentDoc.exists) {
        throw Exception('Consent request not found');
      }

      final data = consentDoc.data()!;
      if (data['consentToken'] != consentToken) {
        throw Exception('Invalid consent token');
      }

      // Check if expired
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();
      if (DateTime.now().isAfter(expiresAt)) {
        throw Exception('Consent request has expired');
      }

      // Update consent status
      await consentDoc.reference.update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
      });

      // Update user account status
      await _firestore.collection('users').doc(userId).update({
        'parentalConsentGiven': true,
        'accountStatus': 'active',
        'consentApprovedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Parental consent approved for user: $userId');
    } catch (e) {
      Logger.error('Error approving consent: $e');
      rethrow;
    }
  }

  /// Deny parental consent
  Future<void> denyConsent({
    required String userId,
    required String consentToken,
    String? reason,
  }) async {
    try {
      // Verify consent token
      final consentDoc = await _firestore
          .collection('parental_consent_requests')
          .doc(userId)
          .get();

      if (!consentDoc.exists) {
        throw Exception('Consent request not found');
      }

      final data = consentDoc.data()!;
      if (data['consentToken'] != consentToken) {
        throw Exception('Invalid consent token');
      }

      // Update consent status
      await consentDoc.reference.update({
        'status': 'denied',
        'deniedAt': FieldValue.serverTimestamp(),
        'denialReason': reason,
      });

      // Update user account status
      await _firestore.collection('users').doc(userId).update({
        'parentalConsentGiven': false,
        'accountStatus': 'consent_denied',
      });

      Logger.info('Parental consent denied for user: $userId');
    } catch (e) {
      Logger.error('Error denying consent: $e');
      rethrow;
    }
  }

  /// Check if a user requires parental consent
  Future<bool> requiresParentalConsent(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) return false;

      final data = userDoc.data()!;
      return data['requiresParentalConsent'] == true &&
          data['parentalConsentGiven'] != true;
    } catch (e) {
      Logger.error('Error checking if user requires consent: $e');
      return false;
    }
  }

  /// Get full consent status data
  Future<Map<String, dynamic>?> getConsentStatus(String userId) async {
    try {
      final doc = await _firestore
          .collection('parental_consent_requests')
          .doc(userId)
          .get();

      if (!doc.exists) return null;

      return doc.data();
    } catch (e) {
      Logger.error('Error getting consent status: $e');
      return null;
    }
  }

  /// Get user's account status
  Future<String?> getAccountStatus(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists) return null;

      return userDoc.data()?['accountStatus'] as String?;
    } catch (e) {
      Logger.error('Error getting account status: $e');
      return null;
    }
  }

  /// Listen to consent status changes
  Stream<String?> watchConsentStatus(String userId) {
    return _firestore
        .collection('parental_consent_requests')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.data()?['status'] as String?);
  }

  // Helper methods

  String _generateConsentToken(String userId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecondsSinceEpoch;
    return '${userId.substring(0, 8)}-$timestamp-$random';
  }

  int _calculateAge(DateTime birthdate) {
    final now = DateTime.now();
    int age = now.year - birthdate.year;
    if (now.month < birthdate.month ||
        (now.month == birthdate.month && now.day < birthdate.day)) {
      age--;
    }
    return age;
  }

  String _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  Future<void> _showEmailFallbackDialog(
    BuildContext context,
    String parentEmail,
    String subject,
    String body,
  ) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.email_outlined),
            SizedBox(width: 8),
            Text('Send Email'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Could not open email client. Please send the following email manually:',
              ),
              const SizedBox(height: 16),
              Text('To: $parentEmail',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Subject: $subject',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  body,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

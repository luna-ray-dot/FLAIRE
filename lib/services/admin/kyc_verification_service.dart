import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../../models/admin/verification_request.dart';
import '../app_sound_notification_service.dart';

/// 🔐 KYC Verification Service
/// Handles verification applications, document uploads, and ban appeals
class KYCVerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Collection references
  CollectionReference get _verificationRequests =>
      _firestore.collection('verification_requests');
  CollectionReference get _banAppeals => _firestore.collection('ban_appeals');
  CollectionReference get _users => _firestore.collection('users');

  // ============================================================================
  // VERIFICATION REQUESTS
  // ============================================================================

  /// Check if user has a pending verification request
  Future<VerificationRequest?> getPendingVerificationRequest(
      String oderId) async {
    try {
      final snapshot = await _verificationRequests
          .where('userId', isEqualTo: oderId)
          .where('status', whereIn: ['pending', 'underReview'])
          .orderBy('submittedAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return VerificationRequest.fromFirestore(snapshot.docs.first);
    } catch (e) {
      debugPrint('Error getting pending verification: $e');
      return null;
    }
  }

  /// Get user's verification history
  Future<List<VerificationRequest>> getVerificationHistory(
      String oderId) async {
    try {
      final snapshot = await _verificationRequests
          .where('userId', isEqualTo: oderId)
          .orderBy('submittedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => VerificationRequest.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Error getting verification history: $e');
      return [];
    }
  }

  /// Get latest verification request for user
  Future<VerificationRequest?> getLatestVerificationRequest(
      String oderId) async {
    try {
      final snapshot = await _verificationRequests
          .where('userId', isEqualTo: oderId)
          .orderBy('submittedAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return VerificationRequest.fromFirestore(snapshot.docs.first);
    } catch (e) {
      debugPrint('Error getting latest verification: $e');
      return null;
    }
  }

  /// Upload verification document to Firebase Storage
  Future<String?> uploadVerificationDocument({
    required String oderId,
    required File file,
    required String
        documentType, // 'id_front', 'id_back', 'selfie', 'additional'
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = file.path.split('.').last;
      final path =
          'verification_documents/$oderId/${documentType}_$timestamp.$extension';

      final ref = _storage.ref().child(path);
      final uploadTask = await ref.putFile(
        file,
        SettableMetadata(
          contentType: 'image/$extension',
          customMetadata: {
            'userId': oderId,
            'documentType': documentType,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Error uploading verification document: $e');
      return null;
    }
  }

  /// Submit verification request
  Future<({bool success, String? error, String? requestId})>
      submitVerificationRequest({
    required String oderId,
    required String userEmail,
    required String userName,
    required String legalFirstName,
    required String legalLastName,
    required DateTime dateOfBirth,
    required String country,
    String? phoneNumber,
    required DocumentType documentType,
    required String documentNumber,
    required String idFrontUrl,
    required String idBackUrl,
    required String selfieUrl,
    String? additionalDocUrl,
    required String creatorCategory,
    required String reasonForVerification,
    required int followerCount,
    required int contentCount,
    String? websiteUrl,
    String? socialMediaLinks,
    String? ipAddress,
    String? deviceInfo,
  }) async {
    try {
      // Check if user already has pending request
      final pending = await getPendingVerificationRequest(oderId);
      if (pending != null) {
        return (
          success: false,
          error: 'You already have a pending verification request',
          requestId: null
        );
      }

      // Check if user is already verified
      final userDoc = await _users.doc(oderId).get();
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        if (userData['isVerifiedCreator'] == true) {
          return (
            success: false,
            error: 'You are already verified',
            requestId: null
          );
        }
      }

      // Get attempt number
      final history = await getVerificationHistory(oderId);
      final attemptNumber = history.length + 1;

      // Check if user has been rejected too many times (max 3 attempts)
      final rejectedCount =
          history.where((r) => r.status == VerificationStatus.rejected).length;
      if (rejectedCount >= 3) {
        return (
          success: false,
          error:
              'You have reached the maximum number of verification attempts. Please contact support.',
          requestId: null
        );
      }

      // Create verification request
      final docRef = _verificationRequests.doc();
      final request = VerificationRequest(
        id: docRef.id,
        userId: oderId,
        userEmail: userEmail,
        userName: userName,
        legalFirstName: legalFirstName,
        legalLastName: legalLastName,
        dateOfBirth: dateOfBirth,
        country: country,
        phoneNumber: phoneNumber,
        documentType: documentType,
        documentNumber: documentNumber,
        idFrontUrl: idFrontUrl,
        idBackUrl: idBackUrl,
        selfieUrl: selfieUrl,
        additionalDocUrl: additionalDocUrl,
        creatorCategory: creatorCategory,
        reasonForVerification: reasonForVerification,
        followerCount: followerCount,
        contentCount: contentCount,
        websiteUrl: websiteUrl,
        socialMediaLinks: socialMediaLinks,
        status: VerificationStatus.pending,
        submittedAt: DateTime.now(),
        attemptNumber: attemptNumber,
        ipAddress: ipAddress,
        deviceInfo: deviceInfo,
      );

      await docRef.set(request.toFirestore());

      // Update user's verification status to pending
      await _users.doc(oderId).update({
        'verificationStatus': 'pending',
        'verificationRequestId': docRef.id,
      });

      return (success: true, error: null, requestId: docRef.id);
    } catch (e) {
      debugPrint('Error submitting verification request: $e');
      return (
        success: false,
        error: 'Failed to submit verification request',
        requestId: null
      );
    }
  }

  /// Check if user can change username (verified users cannot)
  Future<bool> canChangeUsername(String oderId) async {
    try {
      final userDoc = await _users.doc(oderId).get();
      if (!userDoc.exists) return true;

      final userData = userDoc.data() as Map<String, dynamic>;
      final isVerified = userData['isVerifiedCreator'] ?? false;

      // Verified users cannot change their username
      return !isVerified;
    } catch (e) {
      debugPrint('Error checking username change permission: $e');
      return true; // Default to allowing if there's an error
    }
  }

  // ============================================================================
  // BAN APPEALS
  // ============================================================================

  /// Check if user has a pending ban appeal
  Future<BanAppeal?> getPendingBanAppeal(String oderId) async {
    try {
      final snapshot = await _banAppeals
          .where('userId', isEqualTo: oderId)
          .where('status', whereIn: ['pending', 'underReview'])
          .orderBy('submittedAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return BanAppeal.fromFirestore(snapshot.docs.first);
    } catch (e) {
      debugPrint('Error getting pending ban appeal: $e');
      return null;
    }
  }

  /// Get user's ban appeal history
  Future<List<BanAppeal>> getBanAppealHistory(String oderId) async {
    try {
      final snapshot = await _banAppeals
          .where('userId', isEqualTo: oderId)
          .orderBy('submittedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => BanAppeal.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint('Error getting ban appeal history: $e');
      return [];
    }
  }

  /// Upload evidence for ban appeal
  Future<String?> uploadAppealEvidence({
    required String oderId,
    required File file,
    required int evidenceIndex,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = file.path.split('.').last;
      final path =
          'ban_appeals/$oderId/evidence_${evidenceIndex}_$timestamp.$extension';

      final ref = _storage.ref().child(path);
      final uploadTask = await ref.putFile(file);

      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Error uploading appeal evidence: $e');
      return null;
    }
  }

  /// Submit ban appeal
  Future<({bool success, String? error, String? appealId})> submitBanAppeal({
    required String oderId,
    required String userEmail,
    required String userName,
    required String appealReason,
    required String additionalContext,
    List<String> evidenceUrls = const [],
  }) async {
    try {
      // Check if user is actually banned
      final userDoc = await _users.doc(oderId).get();
      if (!userDoc.exists) {
        return (success: false, error: 'User not found', appealId: null);
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      if (userData['isBlocked'] != true) {
        return (
          success: false,
          error: 'You are not currently banned',
          appealId: null
        );
      }

      // Check if user already has pending appeal
      final pending = await getPendingBanAppeal(oderId);
      if (pending != null) {
        return (
          success: false,
          error: 'You already have a pending ban appeal',
          appealId: null
        );
      }

      // Get attempt number
      final history = await getBanAppealHistory(oderId);
      final attemptNumber = history.length + 1;

      // Check if user has appealed too many times (max 3 attempts per ban)
      if (attemptNumber > 3) {
        return (
          success: false,
          error:
              'You have reached the maximum number of appeal attempts for this ban',
          appealId: null
        );
      }

      // Create ban appeal
      final docRef = _banAppeals.doc();
      final appeal = BanAppeal(
        id: docRef.id,
        oderId: oderId,
        userEmail: userEmail,
        userName: userName,
        appealReason: appealReason,
        additionalContext: additionalContext,
        evidenceUrls: evidenceUrls,
        status: BanAppealStatus.pending,
        submittedAt: DateTime.now(),
        attemptNumber: attemptNumber,
      );

      await docRef.set(appeal.toFirestore());

      return (success: true, error: null, appealId: docRef.id);
    } catch (e) {
      debugPrint('Error submitting ban appeal: $e');
      return (
        success: false,
        error: 'Failed to submit ban appeal',
        appealId: null
      );
    }
  }

  // ============================================================================
  // ADMIN FUNCTIONS
  // ============================================================================

  /// Get all pending verification requests (for admin)
  Future<List<VerificationRequest>> getPendingVerificationRequests(
      {int limit = 50}) async {
    try {
      final snapshot = await _verificationRequests
          .where('status', isEqualTo: 'pending')
          .orderBy('submittedAt', descending: false)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => VerificationRequest.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Error getting pending verifications: $e');
      return [];
    }
  }

  /// Get all pending ban appeals (for admin)
  Future<List<BanAppeal>> getPendingBanAppeals({int limit = 50}) async {
    try {
      final snapshot = await _banAppeals
          .where('status', isEqualTo: 'pending')
          .orderBy('submittedAt', descending: false)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => BanAppeal.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint('Error getting pending ban appeals: $e');
      return [];
    }
  }

  /// Approve verification request (admin)
  Future<bool> approveVerificationRequest({
    required String requestId,
    required String adminId,
    String? adminNotes,
  }) async {
    try {
      final requestDoc = await _verificationRequests.doc(requestId).get();
      if (!requestDoc.exists) return false;

      final request = VerificationRequest.fromFirestore(requestDoc);

      // Update verification request
      await _verificationRequests.doc(requestId).update({
        'status': VerificationStatus.approved.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
        'adminNotes': adminNotes,
      });

      // Update user as verified
      await _users.doc(request.userId).update({
        'isVerifiedCreator': true,
        'verifiedCreatorAt': FieldValue.serverTimestamp(),
        'verifiedCreatorBy': adminId,
        'verificationStatus': 'approved',
        'verificationRequestId': requestId,
        // Lock username for verified users
        'usernameLockedAt': FieldValue.serverTimestamp(),
      });

      // Log admin action
      await _firestore.collection('admin_audit_logs').add({
        'action': 'approve_verification',
        'adminId': adminId,
        'targetUserId': request.userId,
        'requestId': requestId,
        'timestamp': FieldValue.serverTimestamp(),
        'notes': adminNotes,
      });

      // 🔊 Send verification approved sound/notification to user
      await AppSoundNotificationService.instance.onVerificationApproved(
        userId: request.userId,
      );

      return true;
    } catch (e) {
      debugPrint('Error approving verification: $e');
      return false;
    }
  }

  /// Reject verification request (admin)
  Future<bool> rejectVerificationRequest({
    required String requestId,
    required String adminId,
    required String rejectionReason,
    String? adminNotes,
  }) async {
    try {
      final requestDoc = await _verificationRequests.doc(requestId).get();
      if (!requestDoc.exists) return false;

      final request = VerificationRequest.fromFirestore(requestDoc);

      // Update verification request
      await _verificationRequests.doc(requestId).update({
        'status': VerificationStatus.rejected.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
        'rejectionReason': rejectionReason,
        'adminNotes': adminNotes,
      });

      // Update user's verification status
      await _users.doc(request.userId).update({
        'verificationStatus': 'rejected',
      });

      // Log admin action
      await _firestore.collection('admin_audit_logs').add({
        'action': 'reject_verification',
        'adminId': adminId,
        'targetUserId': request.userId,
        'requestId': requestId,
        'reason': rejectionReason,
        'timestamp': FieldValue.serverTimestamp(),
        'notes': adminNotes,
      });

      // 🔊 Send verification rejected sound/notification to user
      await AppSoundNotificationService.instance.onVerificationRejected(
        userId: request.userId,
        reason: rejectionReason,
      );

      return true;
    } catch (e) {
      debugPrint('Error rejecting verification: $e');
      return false;
    }
  }

  /// Approve ban appeal (admin)
  Future<bool> approveBanAppeal({
    required String appealId,
    required String adminId,
    required String response,
  }) async {
    try {
      final appealDoc = await _banAppeals.doc(appealId).get();
      if (!appealDoc.exists) return false;

      final appeal = BanAppeal.fromFirestore(appealDoc);

      // Update ban appeal
      await _banAppeals.doc(appealId).update({
        'status': BanAppealStatus.approved.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
        'reviewerResponse': response,
        'wasUnbanned': true,
      });

      // Unban user
      await _users.doc(appeal.oderId).update({
        'isBlocked': false,
        'blockedAt': null,
        'blockedBy': null,
        'blockedReason': null,
        'unbannedAt': FieldValue.serverTimestamp(),
        'unbannedBy': adminId,
        'unbannedReason': 'Ban appeal approved: $response',
      });

      // Log admin action
      await _firestore.collection('admin_audit_logs').add({
        'action': 'approve_ban_appeal',
        'adminId': adminId,
        'targetUserId': appeal.oderId,
        'appealId': appealId,
        'timestamp': FieldValue.serverTimestamp(),
        'response': response,
      });

      return true;
    } catch (e) {
      debugPrint('Error approving ban appeal: $e');
      return false;
    }
  }

  /// Reject ban appeal (admin)
  Future<bool> rejectBanAppeal({
    required String appealId,
    required String adminId,
    required String response,
  }) async {
    try {
      final appealDoc = await _banAppeals.doc(appealId).get();
      if (!appealDoc.exists) return false;

      final appeal = BanAppeal.fromFirestore(appealDoc);

      // Update ban appeal
      await _banAppeals.doc(appealId).update({
        'status': BanAppealStatus.rejected.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
        'reviewerResponse': response,
        'wasUnbanned': false,
      });

      // Log admin action
      await _firestore.collection('admin_audit_logs').add({
        'action': 'reject_ban_appeal',
        'adminId': adminId,
        'targetUserId': appeal.oderId,
        'appealId': appealId,
        'timestamp': FieldValue.serverTimestamp(),
        'response': response,
      });

      return true;
    } catch (e) {
      debugPrint('Error rejecting ban appeal: $e');
      return false;
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

/// Report type enum
enum ReportType {
  user,
  post,
  message,
  marketplaceItem,
  groupContent,
  other,
}

/// Report status enum
enum ReportStatus {
  pending,
  underReview,
  resolved,
  dismissed,
}

/// Report action taken enum
enum ReportAction {
  noAction,
  warning,
  contentRemoved,
  userSuspended,
  userBanned,
}

/// Report reason enum
enum ReportReason {
  spam,
  harassment,
  hateSpeech,
  violence,
  sexualContent,
  scam,
  plagiarism,
  falseInformation,
  other,
}

/// User report data model
class UserReport {
  final String id;
  final String reporterId;
  final String reportedUserId;
  final ReportReason reason;
  final String? description;
  final String? evidence; // URL to screenshot or proof
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy; // Admin user ID
  final ReportAction? action;
  final String? adminNotes;

  UserReport({
    required this.id,
    required this.reporterId,
    required this.reportedUserId,
    required this.reason,
    this.description,
    this.evidence,
    this.status = ReportStatus.pending,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
    this.action,
    this.adminNotes,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'reason': reason.name,
      'description': description,
      'evidence': evidence,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewedBy': reviewedBy,
      'action': action?.name,
      'adminNotes': adminNotes,
    };
  }

  factory UserReport.fromFirestore(String id, Map<String, dynamic> data) {
    return UserReport(
      id: id,
      reporterId: data['reporterId'] as String,
      reportedUserId: data['reportedUserId'] as String,
      reason: ReportReason.values.firstWhere(
        (e) => e.name == data['reason'],
        orElse: () => ReportReason.other,
      ),
      description: data['description'] as String?,
      evidence: data['evidence'] as String?,
      status: ReportStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => ReportStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      reviewedAt: data['reviewedAt'] != null
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
      reviewedBy: data['reviewedBy'] as String?,
      action: data['action'] != null
          ? ReportAction.values.firstWhere(
              (e) => e.name == data['action'],
              orElse: () => ReportAction.noAction,
            )
          : null,
      adminNotes: data['adminNotes'] as String?,
    );
  }
}

/// Content report data model
class ContentReport {
  final String id;
  final String reporterId;
  final ReportType contentType;
  final String contentId;
  final String? contentOwnerId;
  final ReportReason reason;
  final String? description;
  final String? evidence;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final ReportAction? action;
  final String? adminNotes;

  ContentReport({
    required this.id,
    required this.reporterId,
    required this.contentType,
    required this.contentId,
    this.contentOwnerId,
    required this.reason,
    this.description,
    this.evidence,
    this.status = ReportStatus.pending,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
    this.action,
    this.adminNotes,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'reporterId': reporterId,
      'contentType': contentType.name,
      'contentId': contentId,
      'contentOwnerId': contentOwnerId,
      'reason': reason.name,
      'description': description,
      'evidence': evidence,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewedBy': reviewedBy,
      'action': action?.name,
      'adminNotes': adminNotes,
    };
  }

  factory ContentReport.fromFirestore(String id, Map<String, dynamic> data) {
    return ContentReport(
      id: id,
      reporterId: data['reporterId'] as String,
      contentType: ReportType.values.firstWhere(
        (e) => e.name == data['contentType'],
        orElse: () => ReportType.other,
      ),
      contentId: data['contentId'] as String,
      contentOwnerId: data['contentOwnerId'] as String?,
      reason: ReportReason.values.firstWhere(
        (e) => e.name == data['reason'],
        orElse: () => ReportReason.other,
      ),
      description: data['description'] as String?,
      evidence: data['evidence'] as String?,
      status: ReportStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => ReportStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      reviewedAt: data['reviewedAt'] != null
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
      reviewedBy: data['reviewedBy'] as String?,
      action: data['action'] != null
          ? ReportAction.values.firstWhere(
              (e) => e.name == data['action'],
              orElse: () => ReportAction.noAction,
            )
          : null,
      adminNotes: data['adminNotes'] as String?,
    );
  }
}

/// Moderation Service - Handles user and content reporting
class ModerationService implements Disposable {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Rate limiting: max 10 reports per user per day
  static const int maxReportsPerDay = 10;

  /// Report a user for inappropriate behavior
  Future<String> reportUser({
    required String reporterId,
    required String reportedUserId,
    required ReportReason reason,
    String? description,
    String? evidence,
  }) async {
    try {
      // Validate inputs
      if (reporterId == reportedUserId) {
        throw Exception('Cannot report yourself');
      }

      // Check rate limit
      final canReport = await _checkReportRateLimit(reporterId);
      if (!canReport) {
        throw Exception(
            'Report limit reached. Maximum $maxReportsPerDay reports per day.');
      }

      // Check for duplicate reports
      final hasDuplicate = await _checkDuplicateUserReport(
        reporterId,
        reportedUserId,
      );
      if (hasDuplicate) {
        throw Exception('You have already reported this user');
      }

      // Create report
      final report = UserReport(
        id: '', // Will be set by Firestore
        reporterId: reporterId,
        reportedUserId: reportedUserId,
        reason: reason,
        description: description,
        evidence: evidence,
        createdAt: DateTime.now(),
      );

      // Save to Firestore
      final docRef =
          await _firestore.collection('user_reports').add(report.toFirestore());

      // Increment reported user's report count
      await _incrementReportCount(reportedUserId);

      // Notify admins (if critical)
      if (_isCriticalReason(reason)) {
        await _notifyAdminsOfCriticalReport(docRef.id, reportedUserId, reason);
      }

      debugPrint('✅ User reported: $reportedUserId by $reporterId');
      return docRef.id;
    } catch (e) {
      debugPrint('❌ Error reporting user: $e');
      rethrow;
    }
  }

  /// Report content (post, message, marketplace item, etc.)
  Future<String> reportContent({
    required String reporterId,
    required ReportType contentType,
    required String contentId,
    String? contentOwnerId,
    required ReportReason reason,
    String? description,
    String? evidence,
  }) async {
    try {
      // Check rate limit
      final canReport = await _checkReportRateLimit(reporterId);
      if (!canReport) {
        throw Exception(
            'Report limit reached. Maximum $maxReportsPerDay reports per day.');
      }

      // Check for duplicate reports
      final hasDuplicate = await _checkDuplicateContentReport(
        reporterId,
        contentId,
      );
      if (hasDuplicate) {
        throw Exception('You have already reported this content');
      }

      // Create report
      final report = ContentReport(
        id: '',
        reporterId: reporterId,
        contentType: contentType,
        contentId: contentId,
        contentOwnerId: contentOwnerId,
        reason: reason,
        description: description,
        evidence: evidence,
        createdAt: DateTime.now(),
      );

      // Save to Firestore
      final docRef = await _firestore
          .collection('content_reports')
          .add(report.toFirestore());

      // Flag content for review
      await _flagContentForReview(contentType, contentId);

      // Notify admins if critical
      if (_isCriticalReason(reason)) {
        await _notifyAdminsOfCriticalReport(docRef.id, contentId, reason);
      }

      debugPrint('✅ Content reported: $contentId by $reporterId');
      return docRef.id;
    } catch (e) {
      debugPrint('❌ Error reporting content: $e');
      rethrow;
    }
  }

  /// Get all pending user reports (admin only)
  Stream<List<UserReport>> getPendingUserReports() {
    return _firestore
        .collection('user_reports')
        .where('status', isEqualTo: ReportStatus.pending.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserReport.fromFirestore(doc.id, doc.data()))
            .toList());
  }

  /// Get all pending content reports (admin only)
  Stream<List<ContentReport>> getPendingContentReports() {
    return _firestore
        .collection('content_reports')
        .where('status', isEqualTo: ReportStatus.pending.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ContentReport.fromFirestore(doc.id, doc.data()))
            .toList());
  }

  /// Get reports for a specific user (admin only)
  Future<List<UserReport>> getReportsForUser(String userId) async {
    final snapshot = await _firestore
        .collection('user_reports')
        .where('reportedUserId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();

    return snapshot.docs
        .map((doc) => UserReport.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Review a user report (admin only)
  Future<void> reviewUserReport({
    required String reportId,
    required String adminId,
    required ReportAction action,
    String? adminNotes,
  }) async {
    try {
      await _firestore.collection('user_reports').doc(reportId).update({
        'status': ReportStatus.resolved.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
        'action': action.name,
        'adminNotes': adminNotes,
      });

      // Apply action if needed
      if (action != ReportAction.noAction) {
        final report = await _getUserReport(reportId);
        await _applyUserAction(report.reportedUserId, action, adminNotes);
      }

      debugPrint('✅ Report reviewed: $reportId');
    } catch (e) {
      debugPrint('❌ Error reviewing report: $e');
      rethrow;
    }
  }

  /// Review a content report (admin only)
  Future<void> reviewContentReport({
    required String reportId,
    required String adminId,
    required ReportAction action,
    String? adminNotes,
  }) async {
    try {
      await _firestore.collection('content_reports').doc(reportId).update({
        'status': ReportStatus.resolved.name,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
        'action': action.name,
        'adminNotes': adminNotes,
      });

      // Apply action if needed
      if (action == ReportAction.contentRemoved) {
        final report = await _getContentReport(reportId);
        await _removeContent(report.contentType, report.contentId);
      }

      debugPrint('✅ Content report reviewed: $reportId');
    } catch (e) {
      debugPrint('❌ Error reviewing content report: $e');
      rethrow;
    }
  }

  /// Dismiss a report (admin only)
  Future<void> dismissReport(String reportId, String collection) async {
    await _firestore.collection(collection).doc(reportId).update({
      'status': ReportStatus.dismissed.name,
    });
  }

  // Private helper methods

  Future<bool> _checkReportRateLimit(String userId) async {
    final twentyFourHoursAgo = DateTime.now().subtract(Duration(hours: 24));

    final userReports = await _firestore
        .collection('user_reports')
        .where('reporterId', isEqualTo: userId)
        .where('createdAt',
            isGreaterThan: Timestamp.fromDate(twentyFourHoursAgo))
        .get();

    final contentReports = await _firestore
        .collection('content_reports')
        .where('reporterId', isEqualTo: userId)
        .where('createdAt',
            isGreaterThan: Timestamp.fromDate(twentyFourHoursAgo))
        .get();

    final totalReports = userReports.docs.length + contentReports.docs.length;
    return totalReports < maxReportsPerDay;
  }

  Future<bool> _checkDuplicateUserReport(
      String reporterId, String reportedUserId) async {
    final existing = await _firestore
        .collection('user_reports')
        .where('reporterId', isEqualTo: reporterId)
        .where('reportedUserId', isEqualTo: reportedUserId)
        .where('status', isEqualTo: ReportStatus.pending.name)
        .limit(1)
        .get();

    return existing.docs.isNotEmpty;
  }

  Future<bool> _checkDuplicateContentReport(
      String reporterId, String contentId) async {
    final existing = await _firestore
        .collection('content_reports')
        .where('reporterId', isEqualTo: reporterId)
        .where('contentId', isEqualTo: contentId)
        .where('status', isEqualTo: ReportStatus.pending.name)
        .limit(1)
        .get();

    return existing.docs.isNotEmpty;
  }

  Future<void> _incrementReportCount(String userId) async {
    await _firestore.collection('users').doc(userId).update({
      'reportCount': FieldValue.increment(1),
    });
  }

  bool _isCriticalReason(ReportReason reason) {
    return reason == ReportReason.violence ||
        reason == ReportReason.hateSpeech ||
        reason == ReportReason.sexualContent;
  }

  Future<void> _notifyAdminsOfCriticalReport(
    String reportId,
    String targetId,
    ReportReason reason,
  ) async {
    // Get all admin users
    final admins = await _firestore
        .collection('users')
        .where('isSuperAdmin', isEqualTo: true)
        .get();

    // Send notification to each admin
    for (final admin in admins.docs) {
      await _firestore.collection('notifications').add({
        'userId': admin.id,
        'type': 'critical_report',
        'title': '🚨 Critical Report',
        'body': 'A ${reason.name} report requires immediate attention',
        'data': {
          'reportId': reportId,
          'targetId': targetId,
          'reason': reason.name,
        },
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _flagContentForReview(
      ReportType contentType, String contentId) async {
    String collection;
    switch (contentType) {
      case ReportType.post:
        collection = 'activity_feed';
        break;
      case ReportType.message:
        collection = 'group_messages';
        break;
      case ReportType.marketplaceItem:
        collection = 'marketplace_items';
        break;
      default:
        return; // Unknown content type
    }

    await _firestore.collection(collection).doc(contentId).update({
      'flaggedForReview': true,
      'flaggedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<UserReport> _getUserReport(String reportId) async {
    final doc = await _firestore.collection('user_reports').doc(reportId).get();
    return UserReport.fromFirestore(doc.id, doc.data()!);
  }

  Future<ContentReport> _getContentReport(String reportId) async {
    final doc =
        await _firestore.collection('content_reports').doc(reportId).get();
    return ContentReport.fromFirestore(doc.id, doc.data()!);
  }

  Future<void> _applyUserAction(
    String userId,
    ReportAction action,
    String? reason,
  ) async {
    switch (action) {
      case ReportAction.warning:
        await _firestore.collection('user_warnings').add({
          'userId': userId,
          'reason': reason,
          'issuedAt': FieldValue.serverTimestamp(),
        });
        break;
      case ReportAction.userSuspended:
        await _firestore.collection('users').doc(userId).update({
          'suspended': true,
          'suspendedAt': FieldValue.serverTimestamp(),
          'suspensionReason': reason,
        });
        break;
      case ReportAction.userBanned:
        await _firestore.collection('users').doc(userId).update({
          'banned': true,
          'bannedAt': FieldValue.serverTimestamp(),
          'banReason': reason,
        });
        break;
      default:
        break;
    }
  }

  Future<void> _removeContent(ReportType contentType, String contentId) async {
    String collection;
    switch (contentType) {
      case ReportType.post:
        collection = 'activity_feed';
        break;
      case ReportType.message:
        collection = 'group_messages';
        break;
      case ReportType.marketplaceItem:
        collection = 'marketplace_items';
        break;
      default:
        return;
    }

    await _firestore.collection(collection).doc(contentId).update({
      'deleted': true,
      'deletedAt': FieldValue.serverTimestamp(),
      'deletionReason': 'Removed by moderation',
    });
  }

  @override
  void dispose() {
    // Cleanup if needed
  }
}

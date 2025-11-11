import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/member_report.dart';
import '../utils/logger.dart';

/// 🚀 ENTERPRISE P0: Member Report Service
/// Firestore service for managing abuse reports
///
/// Features:
/// - Submit reports with evidence
/// - Admin review workflow
/// - Report status tracking
/// - Report history and statistics
/// - Bulk report handling

class MemberReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Collection path for reports
  /// Structure: groups/{groupId}/reports/{reportId}
  CollectionReference _reportsCollection(String groupId) {
    return _firestore.collection('groups').doc(groupId).collection('reports');
  }

  // ============ SUBMIT & FETCH ============

  /// Submit a new member report
  Future<String> submitReport({
    required String groupId,
    required String reportedUserId,
    required String reportedUserName,
    required String reporterUserId,
    required String reporterUserName,
    required ReportReason reason,
    required String details,
    bool isAnonymous = false,
    List<String> evidenceMessageIds = const [],
  }) async {
    try {
      Logger.info(
          'Submitting report for user $reportedUserId in group $groupId');

      final report = MemberReport(
        id: '', // Will be set by Firestore
        groupId: groupId,
        reportedUserId: reportedUserId,
        reportedUserName: reportedUserName,
        reporterUserId: reporterUserId,
        reporterUserName: reporterUserName,
        isAnonymous: isAnonymous,
        reason: reason,
        details: details,
        evidenceMessageIds: evidenceMessageIds,
        status: ReportStatus.pending,
        action: ReportAction.none,
        createdAt: DateTime.now(),
      );

      final docRef =
          await _reportsCollection(groupId).add(report.toFirestore());

      Logger.info('Report submitted successfully: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      Logger.error('Error submitting report: $e');
      rethrow;
    }
  }

  /// Get a specific report by ID
  Future<MemberReport?> getReport({
    required String groupId,
    required String reportId,
  }) async {
    try {
      final doc = await _reportsCollection(groupId).doc(reportId).get();

      if (doc.exists) {
        return MemberReport.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching report: $e');
      return null;
    }
  }

  /// Get all reports for a group (admin only)
  Future<List<MemberReport>> getGroupReports({
    required String groupId,
    ReportStatus? status,
    int limit = 50,
  }) async {
    try {
      Query query = _reportsCollection(groupId)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (status != null) {
        query =
            query.where('status', isEqualTo: status.toString().split('.').last);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => MemberReport.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error fetching group reports: $e');
      return [];
    }
  }

  /// Get all reports about a specific user
  Future<List<MemberReport>> getUserReports({
    required String groupId,
    required String userId,
  }) async {
    try {
      final snapshot = await _reportsCollection(groupId)
          .where('reportedUserId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => MemberReport.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error fetching user reports: $e');
      return [];
    }
  }

  /// Get pending reports count for a group
  Future<int> getPendingReportsCount({required String groupId}) async {
    try {
      final snapshot = await _reportsCollection(groupId)
          .where('status',
              isEqualTo: ReportStatus.pending.toString().split('.').last)
          .get();

      return snapshot.size;
    } catch (e) {
      Logger.error('Error fetching pending reports count: $e');
      return 0;
    }
  }

  // ============ ADMIN REVIEW ============

  /// Update report status (admin only)
  Future<void> updateReportStatus({
    required String groupId,
    required String reportId,
    required ReportStatus newStatus,
  }) async {
    try {
      await _reportsCollection(groupId).doc(reportId).update({
        'status': newStatus.toString().split('.').last,
      });

      Logger.info(
          'Updated report $reportId status to ${newStatus.displayName}');
    } catch (e) {
      Logger.error('Error updating report status: $e');
      rethrow;
    }
  }

  /// Review and resolve a report (admin only)
  Future<void> reviewReport({
    required String groupId,
    required String reportId,
    required String reviewerUserId,
    required String reviewerUserName,
    required ReportStatus newStatus,
    required ReportAction action,
    String? reviewNotes,
  }) async {
    try {
      await _reportsCollection(groupId).doc(reportId).update({
        'status': newStatus.toString().split('.').last,
        'action': action.toString().split('.').last,
        'reviewedBy': reviewerUserId,
        'reviewedByName': reviewerUserName,
        'reviewNotes': reviewNotes,
        'reviewedAt': Timestamp.now(),
      });

      Logger.info(
          'Report $reportId reviewed by $reviewerUserName: ${action.displayName}');
    } catch (e) {
      Logger.error('Error reviewing report: $e');
      rethrow;
    }
  }

  /// Dismiss a report (admin only)
  Future<void> dismissReport({
    required String groupId,
    required String reportId,
    required String reviewerUserId,
    required String reviewerUserName,
    String? reason,
  }) async {
    try {
      await reviewReport(
        groupId: groupId,
        reportId: reportId,
        reviewerUserId: reviewerUserId,
        reviewerUserName: reviewerUserName,
        newStatus: ReportStatus.dismissed,
        action: ReportAction.none,
        reviewNotes: reason,
      );

      Logger.info('Report $reportId dismissed');
    } catch (e) {
      Logger.error('Error dismissing report: $e');
      rethrow;
    }
  }

  // ============ STREAMS ============

  /// Stream all reports for a group (admin only)
  Stream<List<MemberReport>> streamGroupReports({
    required String groupId,
    ReportStatus? status,
  }) {
    try {
      Query query =
          _reportsCollection(groupId).orderBy('createdAt', descending: true);

      if (status != null) {
        query =
            query.where('status', isEqualTo: status.toString().split('.').last);
      }

      return query.snapshots().map((snapshot) {
        return snapshot.docs
            .map((doc) => MemberReport.fromFirestore(doc))
            .toList();
      });
    } catch (e) {
      Logger.error('Error streaming group reports: $e');
      return Stream.value([]);
    }
  }

  /// Stream pending reports count
  Stream<int> streamPendingReportsCount({required String groupId}) {
    try {
      return _reportsCollection(groupId)
          .where('status',
              isEqualTo: ReportStatus.pending.toString().split('.').last)
          .snapshots()
          .map((snapshot) => snapshot.size);
    } catch (e) {
      Logger.error('Error streaming pending reports count: $e');
      return Stream.value(0);
    }
  }

  // ============ STATISTICS ============

  /// Get report statistics for a group
  Future<Map<String, int>> getReportStatistics({
    required String groupId,
  }) async {
    try {
      final snapshot = await _reportsCollection(groupId).get();
      final reports =
          snapshot.docs.map((doc) => MemberReport.fromFirestore(doc)).toList();

      return {
        'total': reports.length,
        'pending': reports.where((r) => r.isPending).length,
        'underReview': reports.where((r) => r.isUnderReview).length,
        'resolved': reports.where((r) => r.isResolved).length,
        'dismissed': reports.where((r) => r.isDismissed).length,
      };
    } catch (e) {
      Logger.error('Error fetching report statistics: $e');
      return {
        'total': 0,
        'pending': 0,
        'underReview': 0,
        'resolved': 0,
        'dismissed': 0,
      };
    }
  }

  /// Get most reported users in a group
  Future<Map<String, int>> getMostReportedUsers({
    required String groupId,
    int limit = 10,
  }) async {
    try {
      final snapshot = await _reportsCollection(groupId).get();
      final reports =
          snapshot.docs.map((doc) => MemberReport.fromFirestore(doc)).toList();

      final reportCounts = <String, int>{};

      for (final report in reports) {
        final userId = report.reportedUserId;
        reportCounts[userId] = (reportCounts[userId] ?? 0) + 1;
      }

      // Sort by count and take top N
      final sortedEntries = reportCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return Map.fromEntries(sortedEntries.take(limit));
    } catch (e) {
      Logger.error('Error fetching most reported users: $e');
      return {};
    }
  }

  // ============ CLEANUP ============

  /// Delete old resolved/dismissed reports (admin cleanup)
  Future<void> deleteOldReports({
    required String groupId,
    int daysOld = 90,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));

      final snapshot = await _reportsCollection(groupId)
          .where('reviewedAt', isLessThan: Timestamp.fromDate(cutoffDate))
          .where('status', whereIn: [
        ReportStatus.resolved.toString().split('.').last,
        ReportStatus.dismissed.toString().split('.').last,
      ]).get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      Logger.info('Deleted ${snapshot.size} old reports from group $groupId');
    } catch (e) {
      Logger.error('Error deleting old reports: $e');
      rethrow;
    }
  }

  /// Delete a specific report
  Future<void> deleteReport({
    required String groupId,
    required String reportId,
  }) async {
    try {
      await _reportsCollection(groupId).doc(reportId).delete();
      Logger.info('Deleted report $reportId');
    } catch (e) {
      Logger.error('Error deleting report: $e');
      rethrow;
    }
  }
}

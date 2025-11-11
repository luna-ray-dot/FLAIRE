import 'package:cloud_firestore/cloud_firestore.dart';

/// 🚀 ENTERPRISE P0: Member Report Model
/// Comprehensive abuse reporting system for group members
///
/// Features:
/// - Multiple report reasons (harassment, spam, inappropriate content, etc.)
/// - Evidence attachment support (message IDs)
/// - Status tracking (pending, reviewed, resolved, dismissed)
/// - Admin review workflow
/// - Reporter anonymity option

enum ReportReason {
  harassment,
  spam,
  inappropriateContent,
  offensive,
  impersonation,
  scam,
  violence,
  other,
}

enum ReportStatus {
  pending,
  underReview,
  resolved,
  dismissed,
}

enum ReportAction {
  none,
  warning,
  muted,
  removed,
  banned,
}

extension ReportReasonExtension on ReportReason {
  String get displayName {
    switch (this) {
      case ReportReason.harassment:
        return 'Harassment or Bullying';
      case ReportReason.spam:
        return 'Spam or Unwanted Messages';
      case ReportReason.inappropriateContent:
        return 'Inappropriate Content';
      case ReportReason.offensive:
        return 'Offensive or Hateful';
      case ReportReason.impersonation:
        return 'Impersonation';
      case ReportReason.scam:
        return 'Scam or Fraud';
      case ReportReason.violence:
        return 'Violence or Threats';
      case ReportReason.other:
        return 'Other';
    }
  }

  String get description {
    switch (this) {
      case ReportReason.harassment:
        return 'Member is harassing or bullying others';
      case ReportReason.spam:
        return 'Member is sending spam or unwanted messages';
      case ReportReason.inappropriateContent:
        return 'Member is sharing inappropriate content';
      case ReportReason.offensive:
        return 'Member is being offensive or hateful';
      case ReportReason.impersonation:
        return 'Member is impersonating someone else';
      case ReportReason.scam:
        return 'Member is involved in scams or fraud';
      case ReportReason.violence:
        return 'Member is making violent threats';
      case ReportReason.other:
        return 'Other reason (please provide details)';
    }
  }

  String get icon {
    switch (this) {
      case ReportReason.harassment:
        return '😢';
      case ReportReason.spam:
        return '📧';
      case ReportReason.inappropriateContent:
        return '🚫';
      case ReportReason.offensive:
        return '😡';
      case ReportReason.impersonation:
        return '🎭';
      case ReportReason.scam:
        return '💰';
      case ReportReason.violence:
        return '⚠️';
      case ReportReason.other:
        return '❓';
    }
  }
}

extension ReportStatusExtension on ReportStatus {
  String get displayName {
    switch (this) {
      case ReportStatus.pending:
        return 'Pending Review';
      case ReportStatus.underReview:
        return 'Under Review';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.dismissed:
        return 'Dismissed';
    }
  }

  String get icon {
    switch (this) {
      case ReportStatus.pending:
        return '⏳';
      case ReportStatus.underReview:
        return '🔍';
      case ReportStatus.resolved:
        return '✅';
      case ReportStatus.dismissed:
        return '❌';
    }
  }
}

extension ReportActionExtension on ReportAction {
  String get displayName {
    switch (this) {
      case ReportAction.none:
        return 'No Action';
      case ReportAction.warning:
        return 'Warning Issued';
      case ReportAction.muted:
        return 'Member Muted';
      case ReportAction.removed:
        return 'Member Removed';
      case ReportAction.banned:
        return 'Member Banned';
    }
  }
}

class MemberReport {
  final String id;
  final String groupId;
  final String reportedUserId;
  final String reportedUserName;
  final String reporterUserId;
  final String reporterUserName;
  final bool isAnonymous;
  final ReportReason reason;
  final String details;
  final List<String> evidenceMessageIds;
  final ReportStatus status;
  final ReportAction action;
  final String? reviewedBy;
  final String? reviewedByName;
  final String? reviewNotes;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  MemberReport({
    required this.id,
    required this.groupId,
    required this.reportedUserId,
    required this.reportedUserName,
    required this.reporterUserId,
    required this.reporterUserName,
    this.isAnonymous = false,
    required this.reason,
    required this.details,
    this.evidenceMessageIds = const [],
    this.status = ReportStatus.pending,
    this.action = ReportAction.none,
    this.reviewedBy,
    this.reviewedByName,
    this.reviewNotes,
    required this.createdAt,
    this.reviewedAt,
  });

  MemberReport copyWith({
    String? id,
    String? groupId,
    String? reportedUserId,
    String? reportedUserName,
    String? reporterUserId,
    String? reporterUserName,
    bool? isAnonymous,
    ReportReason? reason,
    String? details,
    List<String>? evidenceMessageIds,
    ReportStatus? status,
    ReportAction? action,
    String? reviewedBy,
    String? reviewedByName,
    String? reviewNotes,
    DateTime? createdAt,
    DateTime? reviewedAt,
  }) {
    return MemberReport(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      reportedUserId: reportedUserId ?? this.reportedUserId,
      reportedUserName: reportedUserName ?? this.reportedUserName,
      reporterUserId: reporterUserId ?? this.reporterUserId,
      reporterUserName: reporterUserName ?? this.reporterUserName,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      reason: reason ?? this.reason,
      details: details ?? this.details,
      evidenceMessageIds: evidenceMessageIds ?? this.evidenceMessageIds,
      status: status ?? this.status,
      action: action ?? this.action,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedByName: reviewedByName ?? this.reviewedByName,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }

  factory MemberReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return MemberReport(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      reportedUserId: data['reportedUserId'] ?? '',
      reportedUserName: data['reportedUserName'] ?? 'Unknown',
      reporterUserId: data['reporterUserId'] ?? '',
      reporterUserName: data['reporterUserName'] ?? 'Unknown',
      isAnonymous: data['isAnonymous'] ?? false,
      reason: ReportReason.values.firstWhere(
        (e) => e.toString() == 'ReportReason.${data['reason']}',
        orElse: () => ReportReason.other,
      ),
      details: data['details'] ?? '',
      evidenceMessageIds: List<String>.from(data['evidenceMessageIds'] ?? []),
      status: ReportStatus.values.firstWhere(
        (e) => e.toString() == 'ReportStatus.${data['status']}',
        orElse: () => ReportStatus.pending,
      ),
      action: ReportAction.values.firstWhere(
        (e) => e.toString() == 'ReportAction.${data['action']}',
        orElse: () => ReportAction.none,
      ),
      reviewedBy: data['reviewedBy'],
      reviewedByName: data['reviewedByName'],
      reviewNotes: data['reviewNotes'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'reportedUserId': reportedUserId,
      'reportedUserName': reportedUserName,
      'reporterUserId': reporterUserId,
      'reporterUserName': reporterUserName,
      'isAnonymous': isAnonymous,
      'reason': reason.toString().split('.').last,
      'details': details,
      'evidenceMessageIds': evidenceMessageIds,
      'status': status.toString().split('.').last,
      'action': action.toString().split('.').last,
      'reviewedBy': reviewedBy,
      'reviewedByName': reviewedByName,
      'reviewNotes': reviewNotes,
      'createdAt': Timestamp.fromDate(createdAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    };
  }

  bool get isPending => status == ReportStatus.pending;
  bool get isUnderReview => status == ReportStatus.underReview;
  bool get isResolved => status == ReportStatus.resolved;
  bool get isDismissed => status == ReportStatus.dismissed;

  String get statusIcon => status.icon;
  String get reasonIcon => reason.icon;

  String get displayReporterName =>
      isAnonymous ? 'Anonymous' : reporterUserName;

  @override
  String toString() {
    return 'MemberReport(id: $id, reported: $reportedUserName, reason: ${reason.displayName}, status: ${status.displayName})';
  }
}

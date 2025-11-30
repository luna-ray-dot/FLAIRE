import 'package:cloud_firestore/cloud_firestore.dart';

/// 🔐 KYC Verification Request Model
/// Stores verification application data including ID documents

enum VerificationStatus {
  pending,
  underReview,
  approved,
  rejected,
  additionalInfoRequired,
}

enum DocumentType {
  nationalId,
  passport,
  driversLicense,
  studentId,
  other,
}

class VerificationRequest {
  final String id;
  final String userId;
  final String userEmail;
  final String userName;

  // Personal Information
  final String legalFirstName;
  final String legalLastName;
  final DateTime dateOfBirth;
  final String country;
  final String? phoneNumber;

  // Document Information
  final DocumentType documentType;
  final String documentNumber;
  final String idFrontUrl; // Front of ID card
  final String idBackUrl; // Back of ID card
  final String selfieUrl; // Selfie holding ID
  final String? additionalDocUrl; // Optional additional document

  // Creator Information
  final String creatorCategory; // e.g., "Education", "Entertainment"
  final String reasonForVerification;
  final int followerCount;
  final int contentCount;
  final String? websiteUrl;
  final String? socialMediaLinks;

  // Status
  final VerificationStatus status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? rejectionReason;
  final String? adminNotes;
  final int attemptNumber;

  // Metadata
  final String? ipAddress;
  final String? deviceInfo;

  VerificationRequest({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.userName,
    required this.legalFirstName,
    required this.legalLastName,
    required this.dateOfBirth,
    required this.country,
    this.phoneNumber,
    required this.documentType,
    required this.documentNumber,
    required this.idFrontUrl,
    required this.idBackUrl,
    required this.selfieUrl,
    this.additionalDocUrl,
    required this.creatorCategory,
    required this.reasonForVerification,
    required this.followerCount,
    required this.contentCount,
    this.websiteUrl,
    this.socialMediaLinks,
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
    this.adminNotes,
    this.attemptNumber = 1,
    this.ipAddress,
    this.deviceInfo,
  });

  factory VerificationRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VerificationRequest(
      id: doc.id,
      userId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? '',
      userName: data['userName'] ?? '',
      legalFirstName: data['legalFirstName'] ?? '',
      legalLastName: data['legalLastName'] ?? '',
      dateOfBirth: (data['dateOfBirth'] as Timestamp).toDate(),
      country: data['country'] ?? '',
      phoneNumber: data['phoneNumber'],
      documentType:
          DocumentType.values.byName(data['documentType'] ?? 'nationalId'),
      documentNumber: data['documentNumber'] ?? '',
      idFrontUrl: data['idFrontUrl'] ?? '',
      idBackUrl: data['idBackUrl'] ?? '',
      selfieUrl: data['selfieUrl'] ?? '',
      additionalDocUrl: data['additionalDocUrl'],
      creatorCategory: data['creatorCategory'] ?? '',
      reasonForVerification: data['reasonForVerification'] ?? '',
      followerCount: data['followerCount'] ?? 0,
      contentCount: data['contentCount'] ?? 0,
      websiteUrl: data['websiteUrl'],
      socialMediaLinks: data['socialMediaLinks'],
      status: VerificationStatus.values.byName(data['status'] ?? 'pending'),
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      reviewedAt: data['reviewedAt'] != null
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
      reviewedBy: data['reviewedBy'],
      rejectionReason: data['rejectionReason'],
      adminNotes: data['adminNotes'],
      attemptNumber: data['attemptNumber'] ?? 1,
      ipAddress: data['ipAddress'],
      deviceInfo: data['deviceInfo'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'legalFirstName': legalFirstName,
      'legalLastName': legalLastName,
      'dateOfBirth': Timestamp.fromDate(dateOfBirth),
      'country': country,
      'phoneNumber': phoneNumber,
      'documentType': documentType.name,
      'documentNumber': documentNumber,
      'idFrontUrl': idFrontUrl,
      'idBackUrl': idBackUrl,
      'selfieUrl': selfieUrl,
      'additionalDocUrl': additionalDocUrl,
      'creatorCategory': creatorCategory,
      'reasonForVerification': reasonForVerification,
      'followerCount': followerCount,
      'contentCount': contentCount,
      'websiteUrl': websiteUrl,
      'socialMediaLinks': socialMediaLinks,
      'status': status.name,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewedBy': reviewedBy,
      'rejectionReason': rejectionReason,
      'adminNotes': adminNotes,
      'attemptNumber': attemptNumber,
      'ipAddress': ipAddress,
      'deviceInfo': deviceInfo,
    };
  }

  VerificationRequest copyWith({
    String? id,
    String? userId,
    String? userEmail,
    String? userName,
    String? legalFirstName,
    String? legalLastName,
    DateTime? dateOfBirth,
    String? country,
    String? phoneNumber,
    DocumentType? documentType,
    String? documentNumber,
    String? idFrontUrl,
    String? idBackUrl,
    String? selfieUrl,
    String? additionalDocUrl,
    String? creatorCategory,
    String? reasonForVerification,
    int? followerCount,
    int? contentCount,
    String? websiteUrl,
    String? socialMediaLinks,
    VerificationStatus? status,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? rejectionReason,
    String? adminNotes,
    int? attemptNumber,
    String? ipAddress,
    String? deviceInfo,
  }) {
    return VerificationRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      legalFirstName: legalFirstName ?? this.legalFirstName,
      legalLastName: legalLastName ?? this.legalLastName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      country: country ?? this.country,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      documentType: documentType ?? this.documentType,
      documentNumber: documentNumber ?? this.documentNumber,
      idFrontUrl: idFrontUrl ?? this.idFrontUrl,
      idBackUrl: idBackUrl ?? this.idBackUrl,
      selfieUrl: selfieUrl ?? this.selfieUrl,
      additionalDocUrl: additionalDocUrl ?? this.additionalDocUrl,
      creatorCategory: creatorCategory ?? this.creatorCategory,
      reasonForVerification:
          reasonForVerification ?? this.reasonForVerification,
      followerCount: followerCount ?? this.followerCount,
      contentCount: contentCount ?? this.contentCount,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      socialMediaLinks: socialMediaLinks ?? this.socialMediaLinks,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      adminNotes: adminNotes ?? this.adminNotes,
      attemptNumber: attemptNumber ?? this.attemptNumber,
      ipAddress: ipAddress ?? this.ipAddress,
      deviceInfo: deviceInfo ?? this.deviceInfo,
    );
  }

  String get statusDisplayText {
    switch (status) {
      case VerificationStatus.pending:
        return 'Pending Review';
      case VerificationStatus.underReview:
        return 'Under Review';
      case VerificationStatus.approved:
        return 'Approved';
      case VerificationStatus.rejected:
        return 'Rejected';
      case VerificationStatus.additionalInfoRequired:
        return 'Additional Info Required';
    }
  }

  String get documentTypeDisplayText {
    switch (documentType) {
      case DocumentType.nationalId:
        return 'National ID Card';
      case DocumentType.passport:
        return 'Passport';
      case DocumentType.driversLicense:
        return "Driver's License";
      case DocumentType.studentId:
        return 'Student ID';
      case DocumentType.other:
        return 'Other Government ID';
    }
  }
}

/// 🚫 Ban Appeal Model
class BanAppeal {
  final String id;
  final String oderId;
  final String userEmail;
  final String userName;
  final String appealReason;
  final String additionalContext;
  final List<String> evidenceUrls;
  final BanAppealStatus status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? reviewerResponse;
  final bool wasUnbanned;
  final int attemptNumber;

  BanAppeal({
    required this.id,
    required this.oderId,
    required this.userEmail,
    required this.userName,
    required this.appealReason,
    required this.additionalContext,
    this.evidenceUrls = const [],
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewerResponse,
    this.wasUnbanned = false,
    this.attemptNumber = 1,
  });

  factory BanAppeal.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BanAppeal(
      id: doc.id,
      oderId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? '',
      userName: data['userName'] ?? '',
      appealReason: data['appealReason'] ?? '',
      additionalContext: data['additionalContext'] ?? '',
      evidenceUrls: List<String>.from(data['evidenceUrls'] ?? []),
      status: BanAppealStatus.values.byName(data['status'] ?? 'pending'),
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      reviewedAt: data['reviewedAt'] != null
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
      reviewedBy: data['reviewedBy'],
      reviewerResponse: data['reviewerResponse'],
      wasUnbanned: data['wasUnbanned'] ?? false,
      attemptNumber: data['attemptNumber'] ?? 1,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': oderId,
      'userEmail': userEmail,
      'userName': userName,
      'appealReason': appealReason,
      'additionalContext': additionalContext,
      'evidenceUrls': evidenceUrls,
      'status': status.name,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewedBy': reviewedBy,
      'reviewerResponse': reviewerResponse,
      'wasUnbanned': wasUnbanned,
      'attemptNumber': attemptNumber,
    };
  }

  String get statusDisplayText {
    switch (status) {
      case BanAppealStatus.pending:
        return 'Pending Review';
      case BanAppealStatus.underReview:
        return 'Under Review';
      case BanAppealStatus.approved:
        return 'Appeal Approved';
      case BanAppealStatus.rejected:
        return 'Appeal Denied';
    }
  }
}

enum BanAppealStatus {
  pending,
  underReview,
  approved,
  rejected,
}

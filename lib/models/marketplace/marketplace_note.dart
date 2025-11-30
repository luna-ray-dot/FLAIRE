import 'package:cloud_firestore/cloud_firestore.dart';

/// Marketplace Note Model
/// Represents a note that can be bought/sold in the marketplace
class MarketplaceNote {
  final String id;
  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;
  final bool isCreatorVerified; // Whether the creator has a verified badge

  // Content
  final String title;
  final String description;
  final String subject;
  final List<String> tags;
  final String fileUrl; // Firebase Storage URL
  final String? previewUrl; // Preview image/first page
  final int fileSize; // In bytes
  final int pageCount;

  // Pricing
  final int priceLP;
  final int suggestedPriceLP; // AI-suggested price

  // Quality metrics
  final double qualityScore; // 0-1 (AI-generated)
  final double avgRating; // 0-5 (user ratings)
  final int ratingCount;

  // Stats
  final int viewCount;
  final int unlockCount;
  final int totalRevenue; // Total LP earned

  // Status
  final MarketplaceNoteStatus status;
  final DateTime publishedAt;
  final DateTime? removedAt;
  final String? removalReason;

  // Metadata
  final Map<String, dynamic> aiAnalysis; // AI-generated insights
  final List<String> similarNoteIds; // For recommendations

  // Safety
  final double plagiarismScore; // 0-1 (0 = original)
  final bool isModerated;
  final DateTime? lastModeratedAt;

  MarketplaceNote({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    this.creatorAvatarUrl,
    this.isCreatorVerified = false,
    required this.title,
    required this.description,
    required this.subject,
    this.tags = const [],
    required this.fileUrl,
    this.previewUrl,
    required this.fileSize,
    this.pageCount = 1,
    required this.priceLP,
    required this.suggestedPriceLP,
    this.qualityScore = 0.0,
    this.avgRating = 0.0,
    this.ratingCount = 0,
    this.viewCount = 0,
    this.unlockCount = 0,
    this.totalRevenue = 0,
    this.status = MarketplaceNoteStatus.pending,
    required this.publishedAt,
    this.removedAt,
    this.removalReason,
    this.aiAnalysis = const {},
    this.similarNoteIds = const [],
    this.plagiarismScore = 0.0,
    this.isModerated = false,
    this.lastModeratedAt,
  });

  // Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorAvatarUrl': creatorAvatarUrl,
      'isCreatorVerified': isCreatorVerified,
      'title': title,
      'description': description,
      'subject': subject,
      'tags': tags,
      'fileUrl': fileUrl,
      'previewUrl': previewUrl,
      'fileSize': fileSize,
      'pageCount': pageCount,
      'priceLP': priceLP,
      'suggestedPriceLP': suggestedPriceLP,
      'qualityScore': qualityScore,
      'avgRating': avgRating,
      'ratingCount': ratingCount,
      'viewCount': viewCount,
      'unlockCount': unlockCount,
      'totalRevenue': totalRevenue,
      'status': status.toString().split('.').last,
      'publishedAt': Timestamp.fromDate(publishedAt),
      'removedAt': removedAt != null ? Timestamp.fromDate(removedAt!) : null,
      'removalReason': removalReason,
      'aiAnalysis': aiAnalysis,
      'similarNoteIds': similarNoteIds,
      'plagiarismScore': plagiarismScore,
      'isModerated': isModerated,
      'lastModeratedAt':
          lastModeratedAt != null ? Timestamp.fromDate(lastModeratedAt!) : null,
    };
  }

  // Create from Firestore
  factory MarketplaceNote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MarketplaceNote(
      id: doc.id,
      creatorId: data['creatorId'] ?? '',
      creatorName: data['creatorName'] ?? 'Unknown',
      creatorAvatarUrl: data['creatorAvatarUrl'],
      isCreatorVerified: data['isCreatorVerified'] ?? false,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      subject: data['subject'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      fileUrl: data['fileUrl'] ?? '',
      previewUrl: data['previewUrl'],
      fileSize: data['fileSize'] ?? 0,
      pageCount: data['pageCount'] ?? 1,
      priceLP: data['priceLP'] ?? 0,
      suggestedPriceLP: data['suggestedPriceLP'] ?? 0,
      qualityScore: (data['qualityScore'] ?? 0.0).toDouble(),
      avgRating: (data['avgRating'] ?? 0.0).toDouble(),
      ratingCount: data['ratingCount'] ?? 0,
      viewCount: data['viewCount'] ?? 0,
      unlockCount: data['unlockCount'] ?? 0,
      totalRevenue: data['totalRevenue'] ?? 0,
      status: MarketplaceNoteStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => MarketplaceNoteStatus.pending,
      ),
      publishedAt:
          (data['publishedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      removedAt: (data['removedAt'] as Timestamp?)?.toDate(),
      removalReason: data['removalReason'],
      aiAnalysis: Map<String, dynamic>.from(data['aiAnalysis'] ?? {}),
      similarNoteIds: List<String>.from(data['similarNoteIds'] ?? []),
      plagiarismScore: (data['plagiarismScore'] ?? 0.0).toDouble(),
      isModerated: data['isModerated'] ?? false,
      lastModeratedAt: (data['lastModeratedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Copy with modifications
  MarketplaceNote copyWith({
    String? id,
    String? creatorId,
    String? creatorName,
    String? creatorAvatarUrl,
    bool? isCreatorVerified,
    String? title,
    String? description,
    String? subject,
    List<String>? tags,
    String? fileUrl,
    String? previewUrl,
    int? fileSize,
    int? pageCount,
    int? priceLP,
    int? suggestedPriceLP,
    double? qualityScore,
    double? avgRating,
    int? ratingCount,
    int? viewCount,
    int? unlockCount,
    int? totalRevenue,
    MarketplaceNoteStatus? status,
    DateTime? publishedAt,
    DateTime? removedAt,
    String? removalReason,
    Map<String, dynamic>? aiAnalysis,
    List<String>? similarNoteIds,
    double? plagiarismScore,
    bool? isModerated,
    DateTime? lastModeratedAt,
  }) {
    return MarketplaceNote(
      id: id ?? this.id,
      creatorId: creatorId ?? this.creatorId,
      creatorName: creatorName ?? this.creatorName,
      creatorAvatarUrl: creatorAvatarUrl ?? this.creatorAvatarUrl,
      isCreatorVerified: isCreatorVerified ?? this.isCreatorVerified,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      tags: tags ?? this.tags,
      fileUrl: fileUrl ?? this.fileUrl,
      previewUrl: previewUrl ?? this.previewUrl,
      fileSize: fileSize ?? this.fileSize,
      pageCount: pageCount ?? this.pageCount,
      priceLP: priceLP ?? this.priceLP,
      suggestedPriceLP: suggestedPriceLP ?? this.suggestedPriceLP,
      qualityScore: qualityScore ?? this.qualityScore,
      avgRating: avgRating ?? this.avgRating,
      ratingCount: ratingCount ?? this.ratingCount,
      viewCount: viewCount ?? this.viewCount,
      unlockCount: unlockCount ?? this.unlockCount,
      totalRevenue: totalRevenue ?? this.totalRevenue,
      status: status ?? this.status,
      publishedAt: publishedAt ?? this.publishedAt,
      removedAt: removedAt ?? this.removedAt,
      removalReason: removalReason ?? this.removalReason,
      aiAnalysis: aiAnalysis ?? this.aiAnalysis,
      similarNoteIds: similarNoteIds ?? this.similarNoteIds,
      plagiarismScore: plagiarismScore ?? this.plagiarismScore,
      isModerated: isModerated ?? this.isModerated,
      lastModeratedAt: lastModeratedAt ?? this.lastModeratedAt,
    );
  }

  // Get quality badge
  String get qualityBadge {
    if (qualityScore >= 0.9) return 'Gold';
    if (qualityScore >= 0.7) return 'Silver';
    if (qualityScore >= 0.5) return 'Bronze';
    return 'Standard';
  }

  // Get file size in readable format
  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // Check if note is published and visible
  bool get isPublished => status == MarketplaceNoteStatus.published;

  // Check if note is removed
  bool get isRemoved => status == MarketplaceNoteStatus.removed;

  // Calculate creator earnings (70% of revenue)
  int get creatorEarnings => (totalRevenue * 0.7).round();

  @override
  String toString() {
    return 'MarketplaceNote(id: $id, title: $title, priceLP: $priceLP, status: $status)';
  }
}

/// Marketplace note status
enum MarketplaceNoteStatus {
  pending, // Awaiting moderation
  published, // Live in marketplace
  removed, // Removed for policy violation
  suspended, // Temporarily suspended
}

/// Note rating/review
class NoteRating {
  final String id;
  final String noteId;
  final String userId;
  final String userName;
  final int rating; // 1-5 stars
  final String? review;
  final DateTime createdAt;
  final bool verified; // User actually purchased the note

  NoteRating({
    required this.id,
    required this.noteId,
    required this.userId,
    required this.userName,
    required this.rating,
    this.review,
    required this.createdAt,
    this.verified = false,
  });

  // Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'noteId': noteId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'review': review,
      'createdAt': Timestamp.fromDate(createdAt),
      'verified': verified,
    };
  }

  // Create from Firestore
  factory NoteRating.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NoteRating(
      id: doc.id,
      noteId: data['noteId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      rating: data['rating'] ?? 5,
      review: data['review'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      verified: data['verified'] ?? false,
    );
  }
}

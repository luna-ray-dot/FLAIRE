import 'package:cloud_firestore/cloud_firestore.dart';

/// Marketplace Item Type
/// Determines if the item is a PDF note or a flashcard deck
enum MarketplaceItemType {
  note, // PDF study note
  deck, // Flashcard deck
}

/// Marketplace Item Model
/// Unified model for both notes and flashcard decks in the marketplace
class MarketplaceItem {
  final String id;
  final MarketplaceItemType type; // 🔑 KEY FIELD - determines note vs deck
  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;

  // Common fields (both notes & decks)
  final String title;
  final String description;
  final String subject;
  final List<String> tags;
  final int priceLP;
  final int suggestedPriceLP; // AI-suggested price
  final double qualityScore; // 0-1 (AI-generated)
  final double avgRating; // 0-5 (user ratings)
  final int ratingCount;
  final int viewCount;
  final int unlockCount;
  final int totalRevenue; // Total LP earned
  final MarketplaceItemStatus status;
  final DateTime publishedAt;
  final DateTime? removedAt;
  final String? removalReason;
  final Map<String, dynamic> aiAnalysis; // AI-generated insights
  final List<String> similarItemIds; // For recommendations
  final double plagiarismScore; // 0-1 (0 = original)
  final bool isModerated;
  final DateTime? lastModeratedAt;
  final bool isAIGenerated; // true if auto-created by FLAIRE AI

  // Note-specific fields (null for decks)
  final String? fileUrl; // Firebase Storage URL for PDF
  final String? previewUrl; // Preview image/first page
  final int? fileSize; // In bytes
  final int? pageCount;

  // Deck-specific fields (null for notes)
  final int? cardCount;
  final List<FlashcardPreview>? previewCards; // First 5 cards for preview
  final String? fullDeckRef; // Firestore subcollection path for all cards
  final String? sourceDocumentId; // If AI-generated from document
  final String? sourceTimetableId; // If AI-generated from timetable
  final double? avgMasteryScore; // Average mastery achieved by users
  final int? studySessionCount; // How many times studied

  MarketplaceItem({
    required this.id,
    required this.type,
    required this.creatorId,
    required this.creatorName,
    this.creatorAvatarUrl,
    required this.title,
    required this.description,
    required this.subject,
    this.tags = const [],
    required this.priceLP,
    required this.suggestedPriceLP,
    this.qualityScore = 0.0,
    this.avgRating = 0.0,
    this.ratingCount = 0,
    this.viewCount = 0,
    this.unlockCount = 0,
    this.totalRevenue = 0,
    this.status = MarketplaceItemStatus.pending,
    required this.publishedAt,
    this.removedAt,
    this.removalReason,
    this.aiAnalysis = const {},
    this.similarItemIds = const [],
    this.plagiarismScore = 0.0,
    this.isModerated = false,
    this.lastModeratedAt,
    this.isAIGenerated = false,
    // Note-specific
    this.fileUrl,
    this.previewUrl,
    this.fileSize,
    this.pageCount,
    // Deck-specific
    this.cardCount,
    this.previewCards,
    this.fullDeckRef,
    this.sourceDocumentId,
    this.sourceTimetableId,
    this.avgMasteryScore,
    this.studySessionCount,
  });

  // Convert to Firestore
  Map<String, dynamic> toFirestore() {
    final data = {
      'type': type.toString().split('.').last,
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorAvatarUrl': creatorAvatarUrl,
      'title': title,
      'description': description,
      'subject': subject,
      'tags': tags,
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
      'similarItemIds': similarItemIds,
      'plagiarismScore': plagiarismScore,
      'isModerated': isModerated,
      'lastModeratedAt':
          lastModeratedAt != null ? Timestamp.fromDate(lastModeratedAt!) : null,
      'isAIGenerated': isAIGenerated,
    };

    // Add note-specific fields
    if (type == MarketplaceItemType.note) {
      data['fileUrl'] = fileUrl;
      data['previewUrl'] = previewUrl;
      data['fileSize'] = fileSize;
      data['pageCount'] = pageCount;
    }

    // Add deck-specific fields
    if (type == MarketplaceItemType.deck) {
      data['cardCount'] = cardCount;
      data['previewCards'] =
          previewCards?.map((card) => card.toMap()).toList() ?? [];
      data['fullDeckRef'] = fullDeckRef;
      data['sourceDocumentId'] = sourceDocumentId;
      data['sourceTimetableId'] = sourceTimetableId;
      data['avgMasteryScore'] = avgMasteryScore;
      data['studySessionCount'] = studySessionCount;
    }

    return data;
  }

  // Create from Firestore
  factory MarketplaceItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final typeStr = data['type'] ?? 'note';
    final type = MarketplaceItemType.values.firstWhere(
      (e) => e.toString().split('.').last == typeStr,
      orElse: () => MarketplaceItemType.note,
    );

    return MarketplaceItem(
      id: doc.id,
      type: type,
      creatorId: data['creatorId'] ?? '',
      creatorName: data['creatorName'] ?? 'Unknown',
      creatorAvatarUrl: data['creatorAvatarUrl'],
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      subject: data['subject'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      priceLP: data['priceLP'] ?? 0,
      suggestedPriceLP: data['suggestedPriceLP'] ?? 0,
      qualityScore: (data['qualityScore'] ?? 0.0).toDouble(),
      avgRating: (data['avgRating'] ?? 0.0).toDouble(),
      ratingCount: data['ratingCount'] ?? 0,
      viewCount: data['viewCount'] ?? 0,
      unlockCount: data['unlockCount'] ?? 0,
      totalRevenue: data['totalRevenue'] ?? 0,
      status: MarketplaceItemStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => MarketplaceItemStatus.pending,
      ),
      publishedAt:
          (data['publishedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      removedAt: (data['removedAt'] as Timestamp?)?.toDate(),
      removalReason: data['removalReason'],
      aiAnalysis: Map<String, dynamic>.from(data['aiAnalysis'] ?? {}),
      similarItemIds: List<String>.from(data['similarItemIds'] ?? []),
      plagiarismScore: (data['plagiarismScore'] ?? 0.0).toDouble(),
      isModerated: data['isModerated'] ?? false,
      lastModeratedAt: (data['lastModeratedAt'] as Timestamp?)?.toDate(),
      isAIGenerated: data['isAIGenerated'] ?? false,
      // Note-specific
      fileUrl: data['fileUrl'],
      previewUrl: data['previewUrl'],
      fileSize: data['fileSize'],
      pageCount: data['pageCount'],
      // Deck-specific
      cardCount: data['cardCount'],
      previewCards: data['previewCards'] != null
          ? (data['previewCards'] as List)
              .map((card) => FlashcardPreview.fromMap(card))
              .toList()
          : null,
      fullDeckRef: data['fullDeckRef'],
      sourceDocumentId: data['sourceDocumentId'],
      sourceTimetableId: data['sourceTimetableId'],
      avgMasteryScore: data['avgMasteryScore']?.toDouble(),
      studySessionCount: data['studySessionCount'],
    );
  }

  // Copy with modifications
  MarketplaceItem copyWith({
    String? id,
    MarketplaceItemType? type,
    String? creatorId,
    String? creatorName,
    String? creatorAvatarUrl,
    String? title,
    String? description,
    String? subject,
    List<String>? tags,
    int? priceLP,
    int? suggestedPriceLP,
    double? qualityScore,
    double? avgRating,
    int? ratingCount,
    int? viewCount,
    int? unlockCount,
    int? totalRevenue,
    MarketplaceItemStatus? status,
    DateTime? publishedAt,
    DateTime? removedAt,
    String? removalReason,
    Map<String, dynamic>? aiAnalysis,
    List<String>? similarItemIds,
    double? plagiarismScore,
    bool? isModerated,
    DateTime? lastModeratedAt,
    bool? isAIGenerated,
    String? fileUrl,
    String? previewUrl,
    int? fileSize,
    int? pageCount,
    int? cardCount,
    List<FlashcardPreview>? previewCards,
    String? fullDeckRef,
    String? sourceDocumentId,
    String? sourceTimetableId,
    double? avgMasteryScore,
    int? studySessionCount,
  }) {
    return MarketplaceItem(
      id: id ?? this.id,
      type: type ?? this.type,
      creatorId: creatorId ?? this.creatorId,
      creatorName: creatorName ?? this.creatorName,
      creatorAvatarUrl: creatorAvatarUrl ?? this.creatorAvatarUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      tags: tags ?? this.tags,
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
      similarItemIds: similarItemIds ?? this.similarItemIds,
      plagiarismScore: plagiarismScore ?? this.plagiarismScore,
      isModerated: isModerated ?? this.isModerated,
      lastModeratedAt: lastModeratedAt ?? this.lastModeratedAt,
      isAIGenerated: isAIGenerated ?? this.isAIGenerated,
      fileUrl: fileUrl ?? this.fileUrl,
      previewUrl: previewUrl ?? this.previewUrl,
      fileSize: fileSize ?? this.fileSize,
      pageCount: pageCount ?? this.pageCount,
      cardCount: cardCount ?? this.cardCount,
      previewCards: previewCards ?? this.previewCards,
      fullDeckRef: fullDeckRef ?? this.fullDeckRef,
      sourceDocumentId: sourceDocumentId ?? this.sourceDocumentId,
      sourceTimetableId: sourceTimetableId ?? this.sourceTimetableId,
      avgMasteryScore: avgMasteryScore ?? this.avgMasteryScore,
      studySessionCount: studySessionCount ?? this.studySessionCount,
    );
  }

  // Helper getters
  bool get isNote => type == MarketplaceItemType.note;
  bool get isDeck => type == MarketplaceItemType.deck;
  bool get isPublished => status == MarketplaceItemStatus.published;
  bool get isRemoved => status == MarketplaceItemStatus.removed;

  // Get quality badge
  String get qualityBadge {
    if (qualityScore >= 0.9) return 'Gold';
    if (qualityScore >= 0.7) return 'Silver';
    if (qualityScore >= 0.5) return 'Bronze';
    return 'Standard';
  }

  // Get file size in readable format (for notes)
  String? get fileSizeFormatted {
    if (fileSize == null) return null;
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) {
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // Calculate creator earnings (70% of revenue)
  int get creatorEarnings => (totalRevenue * 0.7).round();

  // Get type display name
  String get typeDisplayName {
    return type == MarketplaceItemType.note ? 'Note' : 'Deck';
  }

  // Get type icon name
  String get typeIconName {
    return type == MarketplaceItemType.note ? 'description' : 'style';
  }

  @override
  String toString() {
    return 'MarketplaceItem(id: $id, type: $type, title: $title, priceLP: $priceLP, status: $status)';
  }
}

/// Marketplace item status
enum MarketplaceItemStatus {
  pending, // Awaiting moderation
  published, // Live in marketplace
  removed, // Removed for policy violation
  suspended, // Temporarily suspended
}

/// Flashcard preview for deck items
/// Shows first few cards to give buyers an idea of the deck quality
class FlashcardPreview {
  final String front;
  final String back;
  final String? hint;
  final String? imageUrl;

  FlashcardPreview({
    required this.front,
    required this.back,
    this.hint,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'front': front,
      'back': back,
      'hint': hint,
      'imageUrl': imageUrl,
    };
  }

  factory FlashcardPreview.fromMap(Map<String, dynamic> map) {
    return FlashcardPreview(
      front: map['front'] ?? '',
      back: map['back'] ?? '',
      hint: map['hint'],
      imageUrl: map['imageUrl'],
    );
  }
}

/// Item rating/review (works for both notes and decks)
class ItemRating {
  final String id;
  final String itemId;
  final String userId;
  final String userName;
  final int rating; // 1-5 stars
  final String? review;
  final DateTime createdAt;
  final bool verified; // User actually purchased the item
  final bool masteryAchieved; // For decks: did user master it?

  ItemRating({
    required this.id,
    required this.itemId,
    required this.userId,
    required this.userName,
    required this.rating,
    this.review,
    required this.createdAt,
    this.verified = false,
    this.masteryAchieved = false,
  });

  // Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'review': review,
      'createdAt': Timestamp.fromDate(createdAt),
      'verified': verified,
      'masteryAchieved': masteryAchieved,
    };
  }

  // Create from Firestore
  factory ItemRating.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ItemRating(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      rating: data['rating'] ?? 5,
      review: data['review'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      verified: data['verified'] ?? false,
      masteryAchieved: data['masteryAchieved'] ?? false,
    );
  }
}

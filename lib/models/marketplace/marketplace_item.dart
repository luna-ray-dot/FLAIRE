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

  // Version Control fields
  final int currentVersion; // Current version number (starts at 1)
  final DateTime? lastUpdated; // Last update timestamp
  final String? changelog; // Latest version changelog
  final bool hasUpdates; // Flag for buyers to know update is available

  // Social Features fields
  final int followerCount; // Users following this item for updates
  final int commentCount; // Number of comments/questions
  final int shareCount; // Times shared
  final bool allowComments; // Creator can disable comments

  // Discovery & Collections
  final List<String> collectionIds; // Collections this item belongs to
  final bool isEditorsPick; // Featured by platform
  final bool isTrending; // Currently trending
  final bool isNewRelease; // Published within last 7 days
  final int wishlistCount; // Times added to wishlist

  // Advanced Analytics
  final Map<String, int> clicksBySource; // Where traffic came from
  final double conversionRate; // Views to unlocks ratio
  final int refundCount; // Number of refunds requested
  final double satisfactionScore; // Calculated from ratings & engagement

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
    // Version Control
    this.currentVersion = 1,
    this.lastUpdated,
    this.changelog,
    this.hasUpdates = false,
    // Social Features
    this.followerCount = 0,
    this.commentCount = 0,
    this.shareCount = 0,
    this.allowComments = true,
    // Discovery & Collections
    this.collectionIds = const [],
    this.isEditorsPick = false,
    this.isTrending = false,
    this.isNewRelease = false,
    this.wishlistCount = 0,
    // Advanced Analytics
    this.clicksBySource = const {},
    this.conversionRate = 0.0,
    this.refundCount = 0,
    this.satisfactionScore = 0.0,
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
      // Version Control
      'currentVersion': currentVersion,
      'lastUpdated':
          lastUpdated != null ? Timestamp.fromDate(lastUpdated!) : null,
      'changelog': changelog,
      'hasUpdates': hasUpdates,
      // Social Features
      'followerCount': followerCount,
      'commentCount': commentCount,
      'shareCount': shareCount,
      'allowComments': allowComments,
      // Discovery & Collections
      'collectionIds': collectionIds,
      'isEditorsPick': isEditorsPick,
      'isTrending': isTrending,
      'isNewRelease': isNewRelease,
      'wishlistCount': wishlistCount,
      // Advanced Analytics
      'clicksBySource': clicksBySource,
      'conversionRate': conversionRate,
      'refundCount': refundCount,
      'satisfactionScore': satisfactionScore,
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
      // Version Control
      currentVersion: data['currentVersion'] ?? 1,
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate(),
      changelog: data['changelog'],
      hasUpdates: data['hasUpdates'] ?? false,
      // Social Features
      followerCount: data['followerCount'] ?? 0,
      commentCount: data['commentCount'] ?? 0,
      shareCount: data['shareCount'] ?? 0,
      allowComments: data['allowComments'] ?? true,
      // Discovery & Collections
      collectionIds: List<String>.from(data['collectionIds'] ?? []),
      isEditorsPick: data['isEditorsPick'] ?? false,
      isTrending: data['isTrending'] ?? false,
      isNewRelease: data['isNewRelease'] ?? false,
      wishlistCount: data['wishlistCount'] ?? 0,
      // Advanced Analytics
      clicksBySource: Map<String, int>.from(data['clicksBySource'] ?? {}),
      conversionRate: (data['conversionRate'] ?? 0.0).toDouble(),
      refundCount: data['refundCount'] ?? 0,
      satisfactionScore: (data['satisfactionScore'] ?? 0.0).toDouble(),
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
    int? currentVersion,
    DateTime? lastUpdated,
    String? changelog,
    bool? hasUpdates,
    int? followerCount,
    int? commentCount,
    int? shareCount,
    bool? allowComments,
    List<String>? collectionIds,
    bool? isEditorsPick,
    bool? isTrending,
    bool? isNewRelease,
    int? wishlistCount,
    Map<String, int>? clicksBySource,
    double? conversionRate,
    int? refundCount,
    double? satisfactionScore,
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
      currentVersion: currentVersion ?? this.currentVersion,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      changelog: changelog ?? this.changelog,
      hasUpdates: hasUpdates ?? this.hasUpdates,
      followerCount: followerCount ?? this.followerCount,
      commentCount: commentCount ?? this.commentCount,
      shareCount: shareCount ?? this.shareCount,
      allowComments: allowComments ?? this.allowComments,
      collectionIds: collectionIds ?? this.collectionIds,
      isEditorsPick: isEditorsPick ?? this.isEditorsPick,
      isTrending: isTrending ?? this.isTrending,
      isNewRelease: isNewRelease ?? this.isNewRelease,
      wishlistCount: wishlistCount ?? this.wishlistCount,
      clicksBySource: clicksBySource ?? this.clicksBySource,
      conversionRate: conversionRate ?? this.conversionRate,
      refundCount: refundCount ?? this.refundCount,
      satisfactionScore: satisfactionScore ?? this.satisfactionScore,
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

// ============================================================================
// NEW MODELS FOR ENTERPRISE FEATURES
// ============================================================================

/// Item Version History
/// Tracks all updates/versions of an item for version control
class ItemVersion {
  final String id;
  final String itemId;
  final int version;
  final String changelog;
  final DateTime publishedAt;
  final String? fileUrl; // For notes
  final List<FlashcardPreview>? updatedCards; // For decks
  final bool isBreakingChange;
  final int? requiredMinVersion;

  ItemVersion({
    required this.id,
    required this.itemId,
    required this.version,
    required this.changelog,
    required this.publishedAt,
    this.fileUrl,
    this.updatedCards,
    this.isBreakingChange = false,
    this.requiredMinVersion,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'version': version,
      'changelog': changelog,
      'publishedAt': Timestamp.fromDate(publishedAt),
      'fileUrl': fileUrl,
      'updatedCards': updatedCards?.map((c) => c.toMap()).toList(),
      'isBreakingChange': isBreakingChange,
      'requiredMinVersion': requiredMinVersion,
    };
  }

  factory ItemVersion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ItemVersion(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      version: data['version'] ?? 1,
      changelog: data['changelog'] ?? '',
      publishedAt:
          (data['publishedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fileUrl: data['fileUrl'],
      updatedCards: data['updatedCards'] != null
          ? (data['updatedCards'] as List)
              .map((c) => FlashcardPreview.fromMap(c))
              .toList()
          : null,
      isBreakingChange: data['isBreakingChange'] ?? false,
      requiredMinVersion: data['requiredMinVersion'],
    );
  }
}

/// Item Comment/Question
/// Social feature for Q&A and discussions
class ItemComment {
  final String id;
  final String itemId;
  final String userId;
  final String userName;
  final String? userAvatarUrl;
  final String comment;
  final DateTime createdAt;
  final int likesCount;
  final bool isCreatorResponse;
  final bool isPinned;
  final String? replyToId;
  final bool isQuestion;
  final bool isAnswered;
  final bool isEdited;
  final DateTime? editedAt;

  ItemComment({
    required this.id,
    required this.itemId,
    required this.userId,
    required this.userName,
    this.userAvatarUrl,
    required this.comment,
    required this.createdAt,
    this.likesCount = 0,
    this.isCreatorResponse = false,
    this.isPinned = false,
    this.replyToId,
    this.isQuestion = false,
    this.isAnswered = false,
    this.isEdited = false,
    this.editedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'userId': userId,
      'userName': userName,
      'userAvatarUrl': userAvatarUrl,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
      'likesCount': likesCount,
      'isCreatorResponse': isCreatorResponse,
      'isPinned': isPinned,
      'replyToId': replyToId,
      'isQuestion': isQuestion,
      'isAnswered': isAnswered,
      'isEdited': isEdited,
      'editedAt': editedAt != null ? Timestamp.fromDate(editedAt!) : null,
    };
  }

  factory ItemComment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ItemComment(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      userAvatarUrl: data['userAvatarUrl'],
      comment: data['comment'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likesCount: data['likesCount'] ?? 0,
      isCreatorResponse: data['isCreatorResponse'] ?? false,
      isPinned: data['isPinned'] ?? false,
      replyToId: data['replyToId'],
      isQuestion: data['isQuestion'] ?? false,
      isAnswered: data['isAnswered'] ?? false,
      isEdited: data['isEdited'] ?? false,
      editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Marketplace Collection
/// Curated bundles/collections of items
class MarketplaceCollection {
  final String id;
  final String title;
  final String description;
  final String? curatorId;
  final String? curatorName;
  final List<String> itemIds;
  final CollectionType type;
  final int followerCount;
  final String? imageUrl;
  final DateTime createdAt;
  final bool isActive;
  final int totalLP;
  final double? discountPercent;

  MarketplaceCollection({
    required this.id,
    required this.title,
    required this.description,
    this.curatorId,
    this.curatorName,
    this.itemIds = const [],
    this.type = CollectionType.userGenerated,
    this.followerCount = 0,
    this.imageUrl,
    required this.createdAt,
    this.isActive = true,
    this.totalLP = 0,
    this.discountPercent,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'curatorId': curatorId,
      'curatorName': curatorName,
      'itemIds': itemIds,
      'type': type.toString().split('.').last,
      'followerCount': followerCount,
      'imageUrl': imageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
      'totalLP': totalLP,
      'discountPercent': discountPercent,
    };
  }

  factory MarketplaceCollection.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MarketplaceCollection(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      curatorId: data['curatorId'],
      curatorName: data['curatorName'],
      itemIds: List<String>.from(data['itemIds'] ?? []),
      type: CollectionType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => CollectionType.userGenerated,
      ),
      followerCount: data['followerCount'] ?? 0,
      imageUrl: data['imageUrl'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
      totalLP: data['totalLP'] ?? 0,
      discountPercent: data['discountPercent']?.toDouble(),
    );
  }

  int get discountedPrice {
    if (discountPercent == null) return totalLP;
    return (totalLP * (1 - discountPercent! / 100)).round();
  }
}

enum CollectionType {
  editorsPick, // Curated by platform
  userGenerated, // Created by users
  algorithmic, // Auto-generated by ML
  trending, // Based on current trends
  seasonal, // Back-to-school, finals, etc.
}

/// Wishlist Entry
/// User's saved items for later
class WishlistEntry {
  final String id;
  final String userId;
  final String itemId;
  final DateTime addedAt;
  final bool priceAlertEnabled;
  final int? targetPriceLP;

  WishlistEntry({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.addedAt,
    this.priceAlertEnabled = true,
    this.targetPriceLP,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'itemId': itemId,
      'addedAt': Timestamp.fromDate(addedAt),
      'priceAlertEnabled': priceAlertEnabled,
      'targetPriceLP': targetPriceLP,
    };
  }

  factory WishlistEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WishlistEntry(
      id: doc.id,
      userId: data['userId'] ?? '',
      itemId: data['itemId'] ?? '',
      addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      priceAlertEnabled: data['priceAlertEnabled'] ?? true,
      targetPriceLP: data['targetPriceLP'],
    );
  }
}

/// Creator Follow
/// Users following creators for updates
class CreatorFollow {
  final String id;
  final String followerId;
  final String creatorId;
  final DateTime followedAt;
  final bool notificationsEnabled;

  CreatorFollow({
    required this.id,
    required this.followerId,
    required this.creatorId,
    required this.followedAt,
    this.notificationsEnabled = true,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'followerId': followerId,
      'creatorId': creatorId,
      'followedAt': Timestamp.fromDate(followedAt),
      'notificationsEnabled': notificationsEnabled,
    };
  }

  factory CreatorFollow.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CreatorFollow(
      id: doc.id,
      followerId: data['followerId'] ?? '',
      creatorId: data['creatorId'] ?? '',
      followedAt:
          (data['followedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notificationsEnabled: data['notificationsEnabled'] ?? true,
    );
  }
}

/// Creator Profile
/// Enhanced creator information
class CreatorProfile {
  final String userId;
  final String displayName;
  final String bio;
  final String avatarUrl;
  final String? bannerUrl;
  final CreatorTier tier;
  final List<String> specializations;
  final List<CreatorBadge> badges;
  final int followerCount;
  final int followingCount;
  final bool isVerified;
  final bool isTopRated;
  final bool isBestSeller;
  final String? websiteUrl;
  final String? twitterHandle;
  final String? linkedinUrl;
  final DateTime memberSince;
  final DateTime? lastActive;
  final CreatorStats stats;

  CreatorProfile({
    required this.userId,
    required this.displayName,
    this.bio = '',
    required this.avatarUrl,
    this.bannerUrl,
    this.tier = CreatorTier.rookie,
    this.specializations = const [],
    this.badges = const [],
    this.followerCount = 0,
    this.followingCount = 0,
    this.isVerified = false,
    this.isTopRated = false,
    this.isBestSeller = false,
    this.websiteUrl,
    this.twitterHandle,
    this.linkedinUrl,
    required this.memberSince,
    this.lastActive,
    required this.stats,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'displayName': displayName,
      'bio': bio,
      'avatarUrl': avatarUrl,
      'bannerUrl': bannerUrl,
      'tier': tier.toString().split('.').last,
      'specializations': specializations,
      'badges': badges.map((b) => b.toMap()).toList(),
      'followerCount': followerCount,
      'followingCount': followingCount,
      'isVerified': isVerified,
      'isTopRated': isTopRated,
      'isBestSeller': isBestSeller,
      'websiteUrl': websiteUrl,
      'twitterHandle': twitterHandle,
      'linkedinUrl': linkedinUrl,
      'memberSince': Timestamp.fromDate(memberSince),
      'lastActive': lastActive != null ? Timestamp.fromDate(lastActive!) : null,
      'stats': stats.toMap(),
    };
  }

  factory CreatorProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CreatorProfile(
      userId: doc.id,
      displayName: data['displayName'] ?? '',
      bio: data['bio'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
      bannerUrl: data['bannerUrl'],
      tier: CreatorTier.values.firstWhere(
        (e) => e.toString().split('.').last == data['tier'],
        orElse: () => CreatorTier.rookie,
      ),
      specializations: List<String>.from(data['specializations'] ?? []),
      badges: (data['badges'] as List?)
              ?.map((b) => CreatorBadge.fromMap(b))
              .toList() ??
          [],
      followerCount: data['followerCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      isVerified: data['isVerified'] ?? false,
      isTopRated: data['isTopRated'] ?? false,
      isBestSeller: data['isBestSeller'] ?? false,
      websiteUrl: data['websiteUrl'],
      twitterHandle: data['twitterHandle'],
      linkedinUrl: data['linkedinUrl'],
      memberSince:
          (data['memberSince'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastActive: (data['lastActive'] as Timestamp?)?.toDate(),
      stats: CreatorStats.fromMap(data['stats'] ?? {}),
    );
  }
}

enum CreatorTier {
  rookie, // 0-10 sales
  bronze, // 10-50 sales
  silver, // 50-200 sales
  gold, // 200-1000 sales
  platinum, // 1000+ sales
  verified, // Manually verified
}

class CreatorBadge {
  final String id;
  final String name;
  final String iconUrl;
  final String description;
  final DateTime earnedAt;

  CreatorBadge({
    required this.id,
    required this.name,
    required this.iconUrl,
    required this.description,
    required this.earnedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'iconUrl': iconUrl,
      'description': description,
      'earnedAt': Timestamp.fromDate(earnedAt),
    };
  }

  factory CreatorBadge.fromMap(Map<String, dynamic> map) {
    return CreatorBadge(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      iconUrl: map['iconUrl'] ?? '',
      description: map['description'] ?? '',
      earnedAt: (map['earnedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class CreatorStats {
  final int totalItems;
  final int totalSales;
  final int totalRevenue;
  final double avgRating;
  final int totalReviews;
  final double responseRate;
  final Duration avgResponseTime;

  CreatorStats({
    this.totalItems = 0,
    this.totalSales = 0,
    this.totalRevenue = 0,
    this.avgRating = 0.0,
    this.totalReviews = 0,
    this.responseRate = 0.0,
    this.avgResponseTime = Duration.zero,
  });

  Map<String, dynamic> toMap() {
    return {
      'totalItems': totalItems,
      'totalSales': totalSales,
      'totalRevenue': totalRevenue,
      'avgRating': avgRating,
      'totalReviews': totalReviews,
      'responseRate': responseRate,
      'avgResponseTimeSeconds': avgResponseTime.inSeconds,
    };
  }

  factory CreatorStats.fromMap(Map<String, dynamic> map) {
    return CreatorStats(
      totalItems: map['totalItems'] ?? 0,
      totalSales: map['totalSales'] ?? 0,
      totalRevenue: map['totalRevenue'] ?? 0,
      avgRating: (map['avgRating'] ?? 0.0).toDouble(),
      totalReviews: map['totalReviews'] ?? 0,
      responseRate: (map['responseRate'] ?? 0.0).toDouble(),
      avgResponseTime: Duration(seconds: map['avgResponseTimeSeconds'] ?? 0),
    );
  }
}

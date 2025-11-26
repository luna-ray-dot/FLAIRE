import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/notification_integration.dart';
import 'dart:async';

/// Verification status enum
enum VerificationStatus {
  unverified,
  pending,
  verified,
  rejected,
  suspended,
}

/// Verification tier levels
enum VerificationTier {
  none, // Unverified
  bronze, // Basic verified (10+ sales, 3.5+ rating)
  silver, // Active seller (50+ sales, 4.0+ rating)
  gold, // Top seller (200+ sales, 4.5+ rating)
  diamond, // Elite seller (500+ sales, 4.8+ rating)
}

/// Model for verification request
class VerificationRequest {
  final String id;
  final String userId;
  final String displayName;
  final String email;
  final String? profileImageUrl;
  final String reason;
  final String? portfolioUrl;
  final String? socialLinks;
  final int salesCount;
  final double averageRating;
  final int totalReviews;
  final VerificationStatus status;
  final DateTime requestDate;
  final DateTime? reviewDate;
  final String? reviewerId;
  final String? rejectionReason;
  final VerificationTier requestedTier;
  final VerificationTier? approvedTier;

  VerificationRequest({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    this.profileImageUrl,
    required this.reason,
    this.portfolioUrl,
    this.socialLinks,
    required this.salesCount,
    required this.averageRating,
    required this.totalReviews,
    required this.status,
    required this.requestDate,
    this.reviewDate,
    this.reviewerId,
    this.rejectionReason,
    required this.requestedTier,
    this.approvedTier,
  });

  /// Create from Firestore document
  factory VerificationRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VerificationRequest(
      id: doc.id,
      userId: data['userId'] ?? '',
      displayName: data['displayName'] ?? '',
      email: data['email'] ?? '',
      profileImageUrl: data['profileImageUrl'],
      reason: data['reason'] ?? '',
      portfolioUrl: data['portfolioUrl'],
      socialLinks: data['socialLinks'],
      salesCount: data['salesCount'] ?? 0,
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
      totalReviews: data['totalReviews'] ?? 0,
      status: VerificationStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => VerificationStatus.pending,
      ),
      requestDate: (data['requestDate'] as Timestamp).toDate(),
      reviewDate: data['reviewDate'] != null
          ? (data['reviewDate'] as Timestamp).toDate()
          : null,
      reviewerId: data['reviewerId'],
      rejectionReason: data['rejectionReason'],
      requestedTier: VerificationTier.values.firstWhere(
        (t) => t.name == data['requestedTier'],
        orElse: () => VerificationTier.bronze,
      ),
      approvedTier: data['approvedTier'] != null
          ? VerificationTier.values.firstWhere(
              (t) => t.name == data['approvedTier'],
              orElse: () => VerificationTier.none,
            )
          : null,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'displayName': displayName,
      'email': email,
      'profileImageUrl': profileImageUrl,
      'reason': reason,
      'portfolioUrl': portfolioUrl,
      'socialLinks': socialLinks,
      'salesCount': salesCount,
      'averageRating': averageRating,
      'totalReviews': totalReviews,
      'status': status.name,
      'requestDate': Timestamp.fromDate(requestDate),
      'reviewDate': reviewDate != null ? Timestamp.fromDate(reviewDate!) : null,
      'reviewerId': reviewerId,
      'rejectionReason': rejectionReason,
      'requestedTier': requestedTier.name,
      'approvedTier': approvedTier?.name,
    };
  }
}

/// Model for verified creator profile
class VerifiedCreator {
  final String userId;
  final String displayName;
  final String? profileImageUrl;
  final VerificationTier tier;
  final DateTime verifiedAt;
  final DateTime? tierUpgradedAt;
  final int totalSales;
  final double averageRating;
  final int totalReviews;
  final int totalItems;
  final int totalEarnings;
  final bool isActive;
  final List<String> specialties; // Tags like "Notes Expert", "Flashcard Pro"
  final String? bio;

  VerifiedCreator({
    required this.userId,
    required this.displayName,
    this.profileImageUrl,
    required this.tier,
    required this.verifiedAt,
    this.tierUpgradedAt,
    required this.totalSales,
    required this.averageRating,
    required this.totalReviews,
    required this.totalItems,
    required this.totalEarnings,
    required this.isActive,
    this.specialties = const [],
    this.bio,
  });

  /// Get tier badge emoji
  String get tierBadge {
    switch (tier) {
      case VerificationTier.none:
        return '';
      case VerificationTier.bronze:
        return '🥉';
      case VerificationTier.silver:
        return '🥈';
      case VerificationTier.gold:
        return '🥇';
      case VerificationTier.diamond:
        return '💎';
    }
  }

  /// Get tier name
  String get tierName {
    switch (tier) {
      case VerificationTier.none:
        return 'Unverified';
      case VerificationTier.bronze:
        return 'Verified Seller';
      case VerificationTier.silver:
        return 'Active Seller';
      case VerificationTier.gold:
        return 'Top Seller';
      case VerificationTier.diamond:
        return 'Elite Seller';
    }
  }

  /// Create from Firestore document
  factory VerifiedCreator.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VerifiedCreator(
      userId: doc.id,
      displayName: data['displayName'] ?? '',
      profileImageUrl: data['profileImageUrl'],
      tier: VerificationTier.values.firstWhere(
        (t) => t.name == data['tier'],
        orElse: () => VerificationTier.none,
      ),
      verifiedAt: (data['verifiedAt'] as Timestamp).toDate(),
      tierUpgradedAt: data['tierUpgradedAt'] != null
          ? (data['tierUpgradedAt'] as Timestamp).toDate()
          : null,
      totalSales: data['totalSales'] ?? 0,
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
      totalReviews: data['totalReviews'] ?? 0,
      totalItems: data['totalItems'] ?? 0,
      totalEarnings: data['totalEarnings'] ?? 0,
      isActive: data['isActive'] ?? true,
      specialties: List<String>.from(data['specialties'] ?? []),
      bio: data['bio'],
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'profileImageUrl': profileImageUrl,
      'tier': tier.name,
      'verifiedAt': Timestamp.fromDate(verifiedAt),
      'tierUpgradedAt':
          tierUpgradedAt != null ? Timestamp.fromDate(tierUpgradedAt!) : null,
      'totalSales': totalSales,
      'averageRating': averageRating,
      'totalReviews': totalReviews,
      'totalItems': totalItems,
      'totalEarnings': totalEarnings,
      'isActive': isActive,
      'specialties': specialties,
      'bio': bio,
    };
  }

  /// Create a copy with modified fields
  VerifiedCreator copyWith({
    String? userId,
    String? displayName,
    String? profileImageUrl,
    VerificationTier? tier,
    DateTime? verifiedAt,
    DateTime? tierUpgradedAt,
    int? totalSales,
    double? averageRating,
    int? totalReviews,
    int? totalItems,
    int? totalEarnings,
    bool? isActive,
    List<String>? specialties,
    String? bio,
  }) {
    return VerifiedCreator(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      tier: tier ?? this.tier,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      tierUpgradedAt: tierUpgradedAt ?? this.tierUpgradedAt,
      totalSales: totalSales ?? this.totalSales,
      averageRating: averageRating ?? this.averageRating,
      totalReviews: totalReviews ?? this.totalReviews,
      totalItems: totalItems ?? this.totalItems,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      isActive: isActive ?? this.isActive,
      specialties: specialties ?? this.specialties,
      bio: bio ?? this.bio,
    );
  }
}

/// Eligibility check result
class VerificationEligibility {
  final bool isEligible;
  final VerificationTier eligibleTier;
  final String? reason;
  final Map<String, dynamic> stats;
  final Map<String, bool> requirements;

  VerificationEligibility({
    required this.isEligible,
    required this.eligibleTier,
    this.reason,
    required this.stats,
    required this.requirements,
  });
}

/// Service for managing creator verification
///
/// Features:
/// - Verification request submission
/// - Tier-based verification (Bronze, Silver, Gold, Diamond)
/// - Automatic tier upgrades based on performance
/// - Verification badge display
/// - Trust indicators for buyers
class CreatorVerificationService {
  final FirebaseFirestore _firestore;

  // Firestore collection references
  CollectionReference get _verificationRequestsRef =>
      _firestore.collection('verification_requests');
  CollectionReference get _verifiedCreatorsRef =>
      _firestore.collection('verified_creators');
  CollectionReference get _usersRef => _firestore.collection('users');
  CollectionReference get _marketplaceItemsRef =>
      _firestore.collection('marketplace_items');
  CollectionReference get _purchasesRef =>
      _firestore.collection('marketplace_purchases');
  CollectionReference get _reviewsRef =>
      _firestore.collection('marketplace_reviews');

  // Tier requirements
  static const Map<VerificationTier, Map<String, dynamic>> tierRequirements = {
    VerificationTier.bronze: {
      'minSales': 10,
      'minRating': 3.5,
      'minReviews': 5,
    },
    VerificationTier.silver: {
      'minSales': 50,
      'minRating': 4.0,
      'minReviews': 20,
    },
    VerificationTier.gold: {
      'minSales': 200,
      'minRating': 4.5,
      'minReviews': 50,
    },
    VerificationTier.diamond: {
      'minSales': 500,
      'minRating': 4.8,
      'minReviews': 100,
    },
  };

  CreatorVerificationService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // ========================================
  // Eligibility Checking
  // ========================================

  /// Check if user is eligible for verification
  Future<VerificationEligibility> checkVerificationEligibility(
      String userId) async {
    try {
      // Get user's marketplace stats
      final stats = await _getCreatorStats(userId);

      final salesCount = stats['salesCount'] as int;
      final averageRating = stats['averageRating'] as double;
      final reviewCount = stats['reviewCount'] as int;

      // Determine eligible tier
      VerificationTier eligibleTier = VerificationTier.none;
      Map<String, bool> requirements = {};

      // Check each tier from highest to lowest
      for (var tier in [
        VerificationTier.diamond,
        VerificationTier.gold,
        VerificationTier.silver,
        VerificationTier.bronze,
      ]) {
        final reqs = tierRequirements[tier]!;
        final meetsRequirements = salesCount >= reqs['minSales'] &&
            averageRating >= reqs['minRating'] &&
            reviewCount >= reqs['minReviews'];

        if (meetsRequirements) {
          eligibleTier = tier;
          break;
        }
      }

      // Build requirements map for bronze (minimum tier)
      final bronzeReqs = tierRequirements[VerificationTier.bronze]!;
      requirements = {
        'minSales': salesCount >= bronzeReqs['minSales'],
        'minRating': averageRating >= bronzeReqs['minRating'],
        'minReviews': reviewCount >= bronzeReqs['minReviews'],
      };

      String? reason;
      if (eligibleTier == VerificationTier.none) {
        final missing = <String>[];
        if (salesCount < bronzeReqs['minSales']) {
          missing.add('${bronzeReqs['minSales'] - salesCount} more sales');
        }
        if (averageRating < bronzeReqs['minRating']) {
          missing.add('rating of ${bronzeReqs['minRating']}+');
        }
        if (reviewCount < bronzeReqs['minReviews']) {
          missing.add('${bronzeReqs['minReviews'] - reviewCount} more reviews');
        }
        reason = 'Need: ${missing.join(', ')}';
      }

      return VerificationEligibility(
        isEligible: eligibleTier != VerificationTier.none,
        eligibleTier: eligibleTier,
        reason: reason,
        stats: stats,
        requirements: requirements,
      );
    } catch (e) {
      return VerificationEligibility(
        isEligible: false,
        eligibleTier: VerificationTier.none,
        reason: 'Error checking eligibility: $e',
        stats: {},
        requirements: {},
      );
    }
  }

  /// Get creator's marketplace statistics
  Future<Map<String, dynamic>> _getCreatorStats(String userId) async {
    try {
      // Get sales count
      final salesQuery = await _purchasesRef
          .where('sellerId', isEqualTo: userId)
          .count()
          .get();
      final salesCount = salesQuery.count ?? 0;

      // Get reviews and calculate average rating
      final reviewsQuery =
          await _reviewsRef.where('sellerId', isEqualTo: userId).get();

      int reviewCount = reviewsQuery.docs.length;
      double totalRating = 0;
      for (var doc in reviewsQuery.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalRating += (data['rating'] ?? 0).toDouble();
      }
      final averageRating = reviewCount > 0 ? totalRating / reviewCount : 0.0;

      // Get items count
      final itemsQuery = await _marketplaceItemsRef
          .where('sellerId', isEqualTo: userId)
          .count()
          .get();
      final itemsCount = itemsQuery.count ?? 0;

      return {
        'salesCount': salesCount,
        'averageRating': averageRating,
        'reviewCount': reviewCount,
        'itemsCount': itemsCount,
      };
    } catch (e) {
      return {
        'salesCount': 0,
        'averageRating': 0.0,
        'reviewCount': 0,
        'itemsCount': 0,
      };
    }
  }

  // ========================================
  // Verification Request Management
  // ========================================

  /// Submit verification request
  Future<VerificationRequest?> submitVerificationRequest({
    required String userId,
    required String reason,
    String? portfolioUrl,
    String? socialLinks,
  }) async {
    try {
      // Check if already verified
      final existingVerification = await getVerifiedCreator(userId);
      if (existingVerification != null) {
        return null; // Already verified
      }

      // Check for pending request
      final pendingQuery = await _verificationRequestsRef
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: VerificationStatus.pending.name)
          .get();

      if (pendingQuery.docs.isNotEmpty) {
        return VerificationRequest.fromFirestore(pendingQuery.docs.first);
      }

      // Check eligibility
      final eligibility = await checkVerificationEligibility(userId);
      if (!eligibility.isEligible) {
        return null; // Not eligible
      }

      // Get user info
      final userDoc = await _usersRef.doc(userId).get();
      if (!userDoc.exists) return null;

      final userData = userDoc.data() as Map<String, dynamic>;

      final requestRef = _verificationRequestsRef.doc();
      final request = VerificationRequest(
        id: requestRef.id,
        userId: userId,
        displayName: userData['displayName'] ?? userData['name'] ?? 'Unknown',
        email: userData['email'] ?? '',
        profileImageUrl: userData['profileImageUrl'] ?? userData['photoUrl'],
        reason: reason,
        portfolioUrl: portfolioUrl,
        socialLinks: socialLinks,
        salesCount: eligibility.stats['salesCount'] ?? 0,
        averageRating: eligibility.stats['averageRating'] ?? 0.0,
        totalReviews: eligibility.stats['reviewCount'] ?? 0,
        status: VerificationStatus.pending,
        requestDate: DateTime.now(),
        requestedTier: eligibility.eligibleTier,
      );

      await requestRef.set(request.toFirestore());

      return request;
    } catch (e) {
      return null;
    }
  }

  /// Approve verification request (admin action)
  Future<bool> approveVerificationRequest({
    required String requestId,
    required String reviewerId,
    VerificationTier? approvedTier,
  }) async {
    try {
      final requestDoc = await _verificationRequestsRef.doc(requestId).get();
      if (!requestDoc.exists) return false;

      final request = VerificationRequest.fromFirestore(requestDoc);

      if (request.status != VerificationStatus.pending) {
        return false; // Only pending requests can be approved
      }

      final tier = approvedTier ?? request.requestedTier;

      // Create verified creator profile
      final verifiedCreator = VerifiedCreator(
        userId: request.userId,
        displayName: request.displayName,
        profileImageUrl: request.profileImageUrl,
        tier: tier,
        verifiedAt: DateTime.now(),
        totalSales: request.salesCount,
        averageRating: request.averageRating,
        totalReviews: request.totalReviews,
        totalItems: 0,
        totalEarnings: 0,
        isActive: true,
      );

      // Start batch write
      final batch = _firestore.batch();

      // Update request status
      batch.update(_verificationRequestsRef.doc(requestId), {
        'status': VerificationStatus.verified.name,
        'reviewDate': FieldValue.serverTimestamp(),
        'reviewerId': reviewerId,
        'approvedTier': tier.name,
      });

      // Create verified creator document
      batch.set(
        _verifiedCreatorsRef.doc(request.userId),
        verifiedCreator.toFirestore(),
      );

      // Update user profile with verification badge
      batch.update(_usersRef.doc(request.userId), {
        'isVerifiedSeller': true,
        'verificationTier': tier.name,
        'verifiedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      // Send notification using achievement system
      await NotificationIntegration.achievementUnlocked(
        userId: request.userId,
        achievementName: '✓ Verified Creator (${tier.name})',
        achievementId: 'verified_creator_${tier.name}',
        description: 'Your creator verification was approved!',
      );

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Reject verification request (admin action)
  Future<bool> rejectVerificationRequest({
    required String requestId,
    required String reviewerId,
    required String rejectionReason,
  }) async {
    try {
      final requestDoc = await _verificationRequestsRef.doc(requestId).get();
      if (!requestDoc.exists) return false;

      final request = VerificationRequest.fromFirestore(requestDoc);

      if (request.status != VerificationStatus.pending) {
        return false;
      }

      await _verificationRequestsRef.doc(requestId).update({
        'status': VerificationStatus.rejected.name,
        'reviewDate': FieldValue.serverTimestamp(),
        'reviewerId': reviewerId,
        'rejectionReason': rejectionReason,
      });

      // Send notification using generic comment notification
      await NotificationIntegration.itemComment(
        creatorId: request.userId,
        commenterName: 'System',
        itemTitle: 'Verification Request',
        commentText: 'Your verification was not approved: $rejectionReason',
        itemId: requestId,
      );

      return true;
    } catch (e) {
      return false;
    }
  }

  // ========================================
  // Verified Creator Management
  // ========================================

  /// Get verified creator profile
  Future<VerifiedCreator?> getVerifiedCreator(String userId) async {
    try {
      final doc = await _verifiedCreatorsRef.doc(userId).get();
      if (!doc.exists) return null;
      return VerifiedCreator.fromFirestore(doc);
    } catch (e) {
      return null;
    }
  }

  /// Check if user is verified
  Future<bool> isVerified(String userId) async {
    try {
      final doc = await _verifiedCreatorsRef.doc(userId).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  /// Get user's verification tier
  Future<VerificationTier> getVerificationTier(String userId) async {
    try {
      final creator = await getVerifiedCreator(userId);
      return creator?.tier ?? VerificationTier.none;
    } catch (e) {
      return VerificationTier.none;
    }
  }

  /// Stream verified creator profile
  Stream<VerifiedCreator?> streamVerifiedCreator(String userId) {
    return _verifiedCreatorsRef.doc(userId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return VerifiedCreator.fromFirestore(doc);
    });
  }

  /// Update verified creator stats
  Future<void> updateCreatorStats(String userId) async {
    try {
      final creator = await getVerifiedCreator(userId);
      if (creator == null) return;

      final stats = await _getCreatorStats(userId);

      await _verifiedCreatorsRef.doc(userId).update({
        'totalSales': stats['salesCount'],
        'averageRating': stats['averageRating'],
        'totalReviews': stats['reviewCount'],
        'totalItems': stats['itemsCount'],
      });

      // Check for tier upgrade
      await _checkTierUpgrade(userId, stats);
    } catch (e) {
      // Silent fail
    }
  }

  /// Check and apply tier upgrade if eligible
  Future<void> _checkTierUpgrade(
      String userId, Map<String, dynamic> stats) async {
    try {
      final creator = await getVerifiedCreator(userId);
      if (creator == null) return;

      final salesCount = stats['salesCount'] as int;
      final averageRating = stats['averageRating'] as double;
      final reviewCount = stats['reviewCount'] as int;

      VerificationTier newTier = creator.tier;

      // Check each tier from highest to lowest
      for (var tier in [
        VerificationTier.diamond,
        VerificationTier.gold,
        VerificationTier.silver,
        VerificationTier.bronze,
      ]) {
        if (tier.index <= creator.tier.index) continue;

        final reqs = tierRequirements[tier]!;
        final meetsRequirements = salesCount >= reqs['minSales'] &&
            averageRating >= reqs['minRating'] &&
            reviewCount >= reqs['minReviews'];

        if (meetsRequirements) {
          newTier = tier;
          break;
        }
      }

      // Apply upgrade if new tier is higher
      if (newTier.index > creator.tier.index) {
        await _verifiedCreatorsRef.doc(userId).update({
          'tier': newTier.name,
          'tierUpgradedAt': FieldValue.serverTimestamp(),
        });

        await _usersRef.doc(userId).update({
          'verificationTier': newTier.name,
        });

        // Send tier upgrade notification using rank up notification
        await NotificationIntegration.rankUp(
          userId: userId,
          newRank: newTier.name,
          previousRank: creator.tier.name,
          newRankTier: newTier.index,
          perks: 'Increased visibility and trust badges',
        );
      }
    } catch (e) {
      // Silent fail
    }
  }

  /// Suspend verified creator (admin action)
  Future<bool> suspendVerifiedCreator({
    required String userId,
    required String reason,
  }) async {
    try {
      final creator = await getVerifiedCreator(userId);
      if (creator == null) return false;

      await _verifiedCreatorsRef.doc(userId).update({
        'isActive': false,
        'suspendedAt': FieldValue.serverTimestamp(),
        'suspensionReason': reason,
      });

      await _usersRef.doc(userId).update({
        'isVerifiedSeller': false,
      });

      // Send suspension notification using generic method
      await NotificationIntegration.itemComment(
        creatorId: userId,
        commenterName: 'System',
        itemTitle: 'Creator Verification',
        commentText: 'Your verification has been suspended: $reason',
        itemId: userId,
      );

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Reinstate suspended creator (admin action)
  Future<bool> reinstateVerifiedCreator(String userId) async {
    try {
      final creatorDoc = await _verifiedCreatorsRef.doc(userId).get();
      if (!creatorDoc.exists) return false;

      await _verifiedCreatorsRef.doc(userId).update({
        'isActive': true,
        'suspendedAt': null,
        'suspensionReason': null,
      });

      final creatorData = creatorDoc.data() as Map<String, dynamic>;
      await _usersRef.doc(userId).update({
        'isVerifiedSeller': true,
        'verificationTier': creatorData['tier'],
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  // ========================================
  // Query Methods
  // ========================================

  /// Get all verified creators
  Future<List<VerifiedCreator>> getAllVerifiedCreators({
    VerificationTier? minTier,
    int limit = 50,
  }) async {
    try {
      Query query = _verifiedCreatorsRef
          .where('isActive', isEqualTo: true)
          .orderBy('totalSales', descending: true);

      if (minTier != null && minTier != VerificationTier.none) {
        // Filter by tier level
        final tierNames = VerificationTier.values
            .where((t) => t.index >= minTier.index)
            .map((t) => t.name)
            .toList();
        query = query.where('tier', whereIn: tierNames);
      }

      final snapshot = await query.limit(limit).get();
      return snapshot.docs
          .map((doc) => VerifiedCreator.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get top verified creators by tier
  Future<List<VerifiedCreator>> getTopCreatorsByTier(
      VerificationTier tier) async {
    try {
      final snapshot = await _verifiedCreatorsRef
          .where('tier', isEqualTo: tier.name)
          .where('isActive', isEqualTo: true)
          .orderBy('totalSales', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => VerifiedCreator.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get pending verification requests (admin)
  Future<List<VerificationRequest>> getPendingRequests() async {
    try {
      final snapshot = await _verificationRequestsRef
          .where('status', isEqualTo: VerificationStatus.pending.name)
          .orderBy('requestDate', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => VerificationRequest.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get user's verification request
  Future<VerificationRequest?> getUserVerificationRequest(String userId) async {
    try {
      final snapshot = await _verificationRequestsRef
          .where('userId', isEqualTo: userId)
          .orderBy('requestDate', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return VerificationRequest.fromFirestore(snapshot.docs.first);
    } catch (e) {
      return null;
    }
  }

  // ========================================
  // Statistics
  // ========================================

  /// Get verification statistics (admin)
  Future<Map<String, dynamic>> getVerificationStats() async {
    try {
      // Count by tier
      final tierCounts = <String, int>{};
      for (var tier in VerificationTier.values) {
        if (tier == VerificationTier.none) continue;
        final count = await _verifiedCreatorsRef
            .where('tier', isEqualTo: tier.name)
            .where('isActive', isEqualTo: true)
            .count()
            .get();
        tierCounts[tier.name] = count.count ?? 0;
      }

      // Pending requests count
      final pendingCount = await _verificationRequestsRef
          .where('status', isEqualTo: VerificationStatus.pending.name)
          .count()
          .get();

      // Total verified
      final totalVerified = await _verifiedCreatorsRef
          .where('isActive', isEqualTo: true)
          .count()
          .get();

      return {
        'tierCounts': tierCounts,
        'pendingRequests': pendingCount.count ?? 0,
        'totalVerified': totalVerified.count ?? 0,
      };
    } catch (e) {
      return {
        'tierCounts': {},
        'pendingRequests': 0,
        'totalVerified': 0,
      };
    }
  }

  // ========================================
  // Helper Methods
  // ========================================

  /// Get tier badge emoji
  String getTierBadge(VerificationTier tier) {
    switch (tier) {
      case VerificationTier.none:
        return '';
      case VerificationTier.bronze:
        return '🥉';
      case VerificationTier.silver:
        return '🥈';
      case VerificationTier.gold:
        return '🥇';
      case VerificationTier.diamond:
        return '💎';
    }
  }

  /// Get tier display name
  String getTierName(VerificationTier tier) {
    switch (tier) {
      case VerificationTier.none:
        return 'Unverified';
      case VerificationTier.bronze:
        return 'Verified Seller';
      case VerificationTier.silver:
        return 'Active Seller';
      case VerificationTier.gold:
        return 'Top Seller';
      case VerificationTier.diamond:
        return 'Elite Seller';
    }
  }

  /// Get tier color for UI
  String getTierColor(VerificationTier tier) {
    switch (tier) {
      case VerificationTier.none:
        return 'grey';
      case VerificationTier.bronze:
        return 'brown';
      case VerificationTier.silver:
        return 'silver';
      case VerificationTier.gold:
        return 'gold';
      case VerificationTier.diamond:
        return 'blue';
    }
  }

  /// Get requirements for next tier
  Map<String, dynamic>? getNextTierRequirements(VerificationTier currentTier) {
    switch (currentTier) {
      case VerificationTier.none:
        return tierRequirements[VerificationTier.bronze];
      case VerificationTier.bronze:
        return tierRequirements[VerificationTier.silver];
      case VerificationTier.silver:
        return tierRequirements[VerificationTier.gold];
      case VerificationTier.gold:
        return tierRequirements[VerificationTier.diamond];
      case VerificationTier.diamond:
        return null; // Already at max tier
    }
  }
}

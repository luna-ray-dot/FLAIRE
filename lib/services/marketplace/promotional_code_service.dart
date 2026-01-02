import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Promotional Code Service
/// 
/// Manages discount codes for marketplace purchases.
/// Features:
/// - Create and manage promo codes
/// - Validate and apply codes
/// - Track usage and analytics
/// - Support various discount types
class PromotionalCodeService {
  factory PromotionalCodeService() => _instance;
  PromotionalCodeService._internal();
  static final PromotionalCodeService _instance = PromotionalCodeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _codesRef => _firestore.collection('promotional_codes');
  CollectionReference get _usageRef => _firestore.collection('promo_code_usage');

  // ============================================================================
  // CODE CREATION
  // ============================================================================

  /// Create a new promotional code
  Future<PromoCode?> createCode({
    required String creatorId,
    required PromoCodeType type,
    required int value, // Percentage (0-100) or fixed LP amount
    String? customCode,
    int? maxUses,
    int? maxUsesPerUser,
    DateTime? expiresAt,
    List<String>? applicableItems, // Empty = all items
    List<String>? applicableCategories,
    int? minPurchaseAmount,
    String? description,
  }) async {
    try {
      // Generate or validate code
      final code = customCode?.toUpperCase() ?? _generateCode();
      
      // Check if code already exists
      final existing = await _codesRef.where('code', isEqualTo: code).get();
      if (existing.docs.isNotEmpty) {
        Logger.error('Promo code already exists: $code');
        return null;
      }

      final promoCode = PromoCode(
        id: '',
        code: code,
        creatorId: creatorId,
        type: type,
        value: value,
        maxUses: maxUses,
        maxUsesPerUser: maxUsesPerUser ?? 1,
        usedCount: 0,
        expiresAt: expiresAt,
        applicableItems: applicableItems ?? [],
        applicableCategories: applicableCategories ?? [],
        minPurchaseAmount: minPurchaseAmount,
        description: description,
        isActive: true,
        createdAt: DateTime.now(),
      );

      final docRef = await _codesRef.add(promoCode.toFirestore());
      Logger.info('Created promo code: $code');
      
      return promoCode.copyWith(id: docRef.id);
    } catch (e) {
      Logger.error('Error creating promo code: $e');
      return null;
    }
  }

  /// Generate a random promo code
  String _generateCode({int length = 8}) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Excluded confusing chars
    final random = Random.secure();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// Create a creator-specific referral code
  Future<PromoCode?> createCreatorReferralCode({
    required String creatorId,
    required String creatorName,
    int discountPercent = 10,
    int creatorCommissionPercent = 5,
  }) async {
    // Generate creator-branded code
    final cleanName = creatorName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final code = '${cleanName.substring(0, min(5, cleanName.length))}${Random().nextInt(999).toString().padLeft(3, '0')}';

    return createCode(
      creatorId: creatorId,
      type: PromoCodeType.percentage,
      value: discountPercent,
      customCode: code,
      description: 'Referral code by $creatorName',
    );
  }

  // ============================================================================
  // CODE VALIDATION
  // ============================================================================

  /// Validate a promo code for a specific purchase
  Future<PromoCodeValidationResult> validateCode({
    required String code,
    required String userId,
    required int purchaseAmount,
    String? itemId,
    String? category,
  }) async {
    try {
      // Find the code
      final snapshot = await _codesRef
          .where('code', isEqualTo: code.toUpperCase())
          .where('isActive', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return PromoCodeValidationResult.invalid('Code not found or inactive');
      }

      final doc = snapshot.docs.first;
      final promoCode = PromoCode.fromFirestore(doc);

      // Check expiration
      if (promoCode.expiresAt != null && DateTime.now().isAfter(promoCode.expiresAt!)) {
        return PromoCodeValidationResult.invalid('Code has expired');
      }

      // Check max uses
      if (promoCode.maxUses != null && promoCode.usedCount >= promoCode.maxUses!) {
        return PromoCodeValidationResult.invalid('Code has reached maximum uses');
      }

      // Check user's usage
      final userUsage = await _usageRef
          .where('codeId', isEqualTo: promoCode.id)
          .where('userId', isEqualTo: userId)
          .get();

      if (userUsage.docs.length >= promoCode.maxUsesPerUser) {
        return PromoCodeValidationResult.invalid(
          'You have already used this code ${promoCode.maxUsesPerUser} time(s)',
        );
      }

      // Check minimum purchase amount
      if (promoCode.minPurchaseAmount != null && purchaseAmount < promoCode.minPurchaseAmount!) {
        return PromoCodeValidationResult.invalid(
          'Minimum purchase of ${promoCode.minPurchaseAmount} LP required',
        );
      }

      // Check applicable items
      if (promoCode.applicableItems.isNotEmpty && itemId != null) {
        if (!promoCode.applicableItems.contains(itemId)) {
          return PromoCodeValidationResult.invalid('Code not valid for this item');
        }
      }

      // Check applicable categories
      if (promoCode.applicableCategories.isNotEmpty && category != null) {
        if (!promoCode.applicableCategories.contains(category)) {
          return PromoCodeValidationResult.invalid('Code not valid for this category');
        }
      }

      // Calculate discount
      int discount;
      if (promoCode.type == PromoCodeType.percentage) {
        discount = (purchaseAmount * promoCode.value / 100).round();
      } else {
        discount = promoCode.value;
      }

      // Cap discount at purchase amount
      discount = min(discount, purchaseAmount);

      return PromoCodeValidationResult.valid(
        promoCode: promoCode,
        discountAmount: discount,
        finalAmount: purchaseAmount - discount,
      );
    } catch (e) {
      Logger.error('Error validating promo code: $e');
      return PromoCodeValidationResult.invalid('Error validating code');
    }
  }

  /// Apply a validated code to a purchase
  Future<bool> applyCode({
    required String codeId,
    required String userId,
    required String purchaseId,
    required int discountAmount,
  }) async {
    try {
      // Record usage
      await _usageRef.add({
        'codeId': codeId,
        'userId': userId,
        'purchaseId': purchaseId,
        'discountAmount': discountAmount,
        'usedAt': FieldValue.serverTimestamp(),
      });

      // Increment usage count
      await _codesRef.doc(codeId).update({
        'usedCount': FieldValue.increment(1),
        'lastUsedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Applied promo code $codeId to purchase $purchaseId');
      return true;
    } catch (e) {
      Logger.error('Error applying promo code: $e');
      return false;
    }
  }

  // ============================================================================
  // CODE MANAGEMENT
  // ============================================================================

  /// Get codes created by a user
  Future<List<PromoCode>> getCreatorCodes(String creatorId) async {
    try {
      final snapshot = await _codesRef
          .where('creatorId', isEqualTo: creatorId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => PromoCode.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting creator codes: $e');
      return [];
    }
  }

  /// Deactivate a code
  Future<bool> deactivateCode(String codeId) async {
    try {
      await _codesRef.doc(codeId).update({'isActive': false});
      Logger.info('Deactivated promo code: $codeId');
      return true;
    } catch (e) {
      Logger.error('Error deactivating code: $e');
      return false;
    }
  }

  /// Reactivate a code
  Future<bool> reactivateCode(String codeId) async {
    try {
      await _codesRef.doc(codeId).update({'isActive': true});
      Logger.info('Reactivated promo code: $codeId');
      return true;
    } catch (e) {
      Logger.error('Error reactivating code: $e');
      return false;
    }
  }

  /// Delete a code
  Future<bool> deleteCode(String codeId) async {
    try {
      await _codesRef.doc(codeId).delete();
      Logger.info('Deleted promo code: $codeId');
      return true;
    } catch (e) {
      Logger.error('Error deleting code: $e');
      return false;
    }
  }

  // ============================================================================
  // ANALYTICS
  // ============================================================================

  /// Get usage statistics for a code
  Future<PromoCodeStats> getCodeStats(String codeId) async {
    try {
      final usageSnapshot = await _usageRef
          .where('codeId', isEqualTo: codeId)
          .get();

      int totalDiscount = 0;
      final uniqueUsers = <String>{};

      for (final doc in usageSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalDiscount += (data['discountAmount'] as int?) ?? 0;
        uniqueUsers.add(data['userId'] as String? ?? '');
      }

      return PromoCodeStats(
        totalUses: usageSnapshot.docs.length,
        uniqueUsers: uniqueUsers.length,
        totalDiscountGiven: totalDiscount,
      );
    } catch (e) {
      Logger.error('Error getting code stats: $e');
      return PromoCodeStats(totalUses: 0, uniqueUsers: 0, totalDiscountGiven: 0);
    }
  }

  /// Get all active public codes (for discovery)
  Future<List<PromoCode>> getActivePublicCodes() async {
    try {
      final snapshot = await _codesRef
          .where('isActive', isEqualTo: true)
          .where('isPublic', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => PromoCode.fromFirestore(doc))
          .where((code) => code.expiresAt == null || code.expiresAt!.isAfter(DateTime.now()))
          .toList();
    } catch (e) {
      Logger.error('Error getting public codes: $e');
      return [];
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Promo code types
enum PromoCodeType {
  percentage, // Discount by percentage
  fixed, // Fixed LP discount
}

/// Promotional code model
class PromoCode {
  final String id;
  final String code;
  final String creatorId;
  final PromoCodeType type;
  final int value;
  final int? maxUses;
  final int maxUsesPerUser;
  final int usedCount;
  final DateTime? expiresAt;
  final List<String> applicableItems;
  final List<String> applicableCategories;
  final int? minPurchaseAmount;
  final String? description;
  final bool isActive;
  final bool isPublic;
  final DateTime createdAt;

  PromoCode({
    required this.id,
    required this.code,
    required this.creatorId,
    required this.type,
    required this.value,
    this.maxUses,
    required this.maxUsesPerUser,
    required this.usedCount,
    this.expiresAt,
    required this.applicableItems,
    required this.applicableCategories,
    this.minPurchaseAmount,
    this.description,
    required this.isActive,
    this.isPublic = false,
    required this.createdAt,
  });

  PromoCode copyWith({String? id}) {
    return PromoCode(
      id: id ?? this.id,
      code: code,
      creatorId: creatorId,
      type: type,
      value: value,
      maxUses: maxUses,
      maxUsesPerUser: maxUsesPerUser,
      usedCount: usedCount,
      expiresAt: expiresAt,
      applicableItems: applicableItems,
      applicableCategories: applicableCategories,
      minPurchaseAmount: minPurchaseAmount,
      description: description,
      isActive: isActive,
      isPublic: isPublic,
      createdAt: createdAt,
    );
  }

  factory PromoCode.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PromoCode(
      id: doc.id,
      code: data['code'] ?? '',
      creatorId: data['creatorId'] ?? '',
      type: PromoCodeType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => PromoCodeType.percentage,
      ),
      value: data['value'] ?? 0,
      maxUses: data['maxUses'],
      maxUsesPerUser: data['maxUsesPerUser'] ?? 1,
      usedCount: data['usedCount'] ?? 0,
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      applicableItems: List<String>.from(data['applicableItems'] ?? []),
      applicableCategories: List<String>.from(data['applicableCategories'] ?? []),
      minPurchaseAmount: data['minPurchaseAmount'],
      description: data['description'],
      isActive: data['isActive'] ?? true,
      isPublic: data['isPublic'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'code': code,
      'creatorId': creatorId,
      'type': type.name,
      'value': value,
      'maxUses': maxUses,
      'maxUsesPerUser': maxUsesPerUser,
      'usedCount': usedCount,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'applicableItems': applicableItems,
      'applicableCategories': applicableCategories,
      'minPurchaseAmount': minPurchaseAmount,
      'description': description,
      'isActive': isActive,
      'isPublic': isPublic,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  String get displayValue {
    if (type == PromoCodeType.percentage) {
      return '$value% off';
    }
    return '$value LP off';
  }

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get hasReachedMaxUses => maxUses != null && usedCount >= maxUses!;
}

/// Validation result
class PromoCodeValidationResult {
  final bool isValid;
  final String? errorMessage;
  final PromoCode? promoCode;
  final int discountAmount;
  final int finalAmount;

  PromoCodeValidationResult._({
    required this.isValid,
    this.errorMessage,
    this.promoCode,
    this.discountAmount = 0,
    this.finalAmount = 0,
  });

  factory PromoCodeValidationResult.valid({
    required PromoCode promoCode,
    required int discountAmount,
    required int finalAmount,
  }) {
    return PromoCodeValidationResult._(
      isValid: true,
      promoCode: promoCode,
      discountAmount: discountAmount,
      finalAmount: finalAmount,
    );
  }

  factory PromoCodeValidationResult.invalid(String message) {
    return PromoCodeValidationResult._(
      isValid: false,
      errorMessage: message,
    );
  }
}

/// Code usage statistics
class PromoCodeStats {
  final int totalUses;
  final int uniqueUsers;
  final int totalDiscountGiven;

  PromoCodeStats({
    required this.totalUses,
    required this.uniqueUsers,
    required this.totalDiscountGiven,
  });
}


import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../utils/notification_integration.dart';
import 'lp_economy_service.dart';
import 'refund_validation_service.dart';
import 'dart:async';

/// Refund request status enum
enum RefundStatus {
  pending,
  approved,
  rejected,
  processed,
  cancelled,
}

/// Refund reason categories
enum RefundReason {
  notAsDescribed,
  technicalIssues,
  duplicatePurchase,
  accidentalPurchase,
  qualityConcerns,
  other,
}

/// Model for refund requests
class RefundRequest {
  final String id;
  final String userId;
  final String itemId;
  final String itemType; // 'item' or 'bundle'
  final String itemTitle;
  final String sellerId;
  final int amountPaid;
  final RefundReason reason;
  final String? reasonDescription;
  final RefundStatus status;
  final DateTime purchaseDate;
  final DateTime requestDate;
  final DateTime? processedDate;
  final String? processorId;
  final String? rejectionReason;
  final bool autoApproved;

  RefundRequest({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.itemType,
    required this.itemTitle,
    required this.sellerId,
    required this.amountPaid,
    required this.reason,
    this.reasonDescription,
    required this.status,
    required this.purchaseDate,
    required this.requestDate,
    this.processedDate,
    this.processorId,
    this.rejectionReason,
    this.autoApproved = false,
  });

  /// Check if refund is within 24-hour window
  bool get isWithinRefundWindow {
    final now = DateTime.now();
    final timeSincePurchase = now.difference(purchaseDate);
    return timeSincePurchase.inHours < 24;
  }

  /// Get remaining time for refund eligibility
  Duration get remainingRefundTime {
    final deadline = purchaseDate.add(const Duration(hours: 24));
    final remaining = deadline.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Create from Firestore document
  factory RefundRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RefundRequest(
      id: doc.id,
      userId: data['userId'] ?? '',
      itemId: data['itemId'] ?? '',
      itemType: data['itemType'] ?? 'item',
      itemTitle: data['itemTitle'] ?? '',
      sellerId: data['sellerId'] ?? '',
      amountPaid: data['amountPaid'] ?? 0,
      reason: RefundReason.values.firstWhere(
        (r) => r.name == data['reason'],
        orElse: () => RefundReason.other,
      ),
      reasonDescription: data['reasonDescription'],
      status: RefundStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => RefundStatus.pending,
      ),
      purchaseDate: (data['purchaseDate'] as Timestamp).toDate(),
      requestDate: (data['requestDate'] as Timestamp).toDate(),
      processedDate: data['processedDate'] != null
          ? (data['processedDate'] as Timestamp).toDate()
          : null,
      processorId: data['processorId'],
      rejectionReason: data['rejectionReason'],
      autoApproved: data['autoApproved'] ?? false,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'itemId': itemId,
      'itemType': itemType,
      'itemTitle': itemTitle,
      'sellerId': sellerId,
      'amountPaid': amountPaid,
      'reason': reason.name,
      'reasonDescription': reasonDescription,
      'status': status.name,
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'requestDate': Timestamp.fromDate(requestDate),
      'processedDate':
          processedDate != null ? Timestamp.fromDate(processedDate!) : null,
      'processorId': processorId,
      'rejectionReason': rejectionReason,
      'autoApproved': autoApproved,
    };
  }

  /// Create a copy with modified fields
  RefundRequest copyWith({
    String? id,
    String? userId,
    String? itemId,
    String? itemType,
    String? itemTitle,
    String? sellerId,
    int? amountPaid,
    RefundReason? reason,
    String? reasonDescription,
    RefundStatus? status,
    DateTime? purchaseDate,
    DateTime? requestDate,
    DateTime? processedDate,
    String? processorId,
    String? rejectionReason,
    bool? autoApproved,
  }) {
    return RefundRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemId: itemId ?? this.itemId,
      itemType: itemType ?? this.itemType,
      itemTitle: itemTitle ?? this.itemTitle,
      sellerId: sellerId ?? this.sellerId,
      amountPaid: amountPaid ?? this.amountPaid,
      reason: reason ?? this.reason,
      reasonDescription: reasonDescription ?? this.reasonDescription,
      status: status ?? this.status,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      requestDate: requestDate ?? this.requestDate,
      processedDate: processedDate ?? this.processedDate,
      processorId: processorId ?? this.processorId,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      autoApproved: autoApproved ?? this.autoApproved,
    );
  }
}

/// Result of refund eligibility check
class RefundEligibility {
  final bool isEligible;
  final String? reason;
  final Duration? remainingTime;
  final int refundAmount;

  RefundEligibility({
    required this.isEligible,
    this.reason,
    this.remainingTime,
    required this.refundAmount,
  });
}

/// Result of refund processing
class RefundResult {
  final bool success;
  final String message;
  final RefundRequest? request;
  final int? refundedAmount;

  RefundResult({
    required this.success,
    required this.message,
    this.request,
    this.refundedAmount,
  });
}

/// Service for managing refund requests
///
/// Features:
/// - 24-hour refund window policy
/// - Auto-approval for eligible requests
/// - LP reversal for buyer and seller
/// - Notification integration
/// - Refund history tracking
class RefundService {
  final FirebaseFirestore _firestore;
  final LPEconomyService _lpEconomyService;

  // Firestore collection references
  CollectionReference get _refundRequestsRef =>
      _firestore.collection('refund_requests');
  CollectionReference get _purchasesRef =>
      _firestore.collection('marketplace_purchases');
  CollectionReference get _bundlePurchasesRef =>
      _firestore.collection('bundle_purchases');
  CollectionReference get _marketplaceItemsRef =>
      _firestore.collection('marketplace_items');
  CollectionReference get _bundlesRef =>
      _firestore.collection('marketplace_bundles');

  RefundService({
    FirebaseFirestore? firestore,
    LPEconomyService? lpEconomyService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _lpEconomyService = lpEconomyService ?? LPEconomyService();

  // ========================================
  // Eligibility Checking
  // ========================================

  /// Check if a purchase is eligible for refund
  Future<RefundEligibility> checkRefundEligibility({
    required String userId,
    required String itemId,
    String itemType = 'item',
  }) async {
    try {
      // Check if already refunded
      final existingRequest = await _refundRequestsRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .where('status', whereIn: ['pending', 'approved', 'processed']).get();

      if (existingRequest.docs.isNotEmpty) {
        return RefundEligibility(
          isEligible: false,
          reason: 'A refund request already exists for this item',
          refundAmount: 0,
        );
      }

      // Get purchase details
      final purchaseRef =
          itemType == 'bundle' ? _bundlePurchasesRef : _purchasesRef;
      final purchaseQuery = await purchaseRef
          .where('userId', isEqualTo: userId)
          .where(itemType == 'bundle' ? 'bundleId' : 'itemId',
              isEqualTo: itemId)
          .get();

      if (purchaseQuery.docs.isEmpty) {
        return RefundEligibility(
          isEligible: false,
          reason: 'No purchase found for this item',
          refundAmount: 0,
        );
      }

      final purchaseData =
          purchaseQuery.docs.first.data() as Map<String, dynamic>;
      final purchaseDate = (purchaseData['purchaseDate'] as Timestamp).toDate();
      final amountPaid =
          purchaseData['amountPaid'] ?? purchaseData['totalPaid'] ?? 0;

      // Check 24-hour window
      final now = DateTime.now();
      final timeSincePurchase = now.difference(purchaseDate);

      if (timeSincePurchase.inHours >= 24) {
        return RefundEligibility(
          isEligible: false,
          reason: 'Refund window (24 hours) has expired',
          refundAmount: 0,
        );
      }

      final deadline = purchaseDate.add(const Duration(hours: 24));
      final remainingTime = deadline.difference(now);

      return RefundEligibility(
        isEligible: true,
        remainingTime: remainingTime,
        refundAmount: amountPaid,
      );
    } catch (e) {
      return RefundEligibility(
        isEligible: false,
        reason: 'Error checking eligibility: $e',
        refundAmount: 0,
      );
    }
  }

  // ========================================
  // Refund Request Creation
  // ========================================

  /// Create a refund request
  Future<RefundResult> createRefundRequest({
    required String userId,
    required String itemId,
    required RefundReason reason,
    String? reasonDescription,
    String itemType = 'item',
  }) async {
    try {
      // Check eligibility
      final eligibility = await checkRefundEligibility(
        userId: userId,
        itemId: itemId,
        itemType: itemType,
      );

      if (!eligibility.isEligible) {
        return RefundResult(
          success: false,
          message: eligibility.reason ?? 'Not eligible for refund',
        );
      }

      // 🆕 VALIDATE REFUND REQUEST (Fraud Detection)
      final validator = RefundValidationService();
      final validationResult = await validator.validateRefundRequest(
        userId: userId,
        itemId: itemId,
        reason: reason,
        reasonDescription: reasonDescription,
        itemType: itemType,
      );

      // Auto-reject if validation fails
      if (!validationResult.isApproved &&
          !validationResult.requiresManualReview) {
        return RefundResult(
          success: false,
          message: validationResult.rejectionReason ??
              'Refund request validation failed',
        );
      }

      // Log validation result
      print('✅ Refund validation: ${validationResult.summary}');
      print(
          '   Risk Score: ${(validationResult.riskScore * 100).toStringAsFixed(1)}%');
      if (validationResult.requiresManualReview) {
        print('   ⚠️ Flagged for manual review');
      }

      // Get item/bundle details
      String itemTitle;
      String sellerId;
      DateTime purchaseDate;

      if (itemType == 'bundle') {
        final bundleDoc = await _bundlesRef.doc(itemId).get();
        if (!bundleDoc.exists) {
          return RefundResult(
            success: false,
            message: 'Bundle not found',
          );
        }
        final bundleData = bundleDoc.data() as Map<String, dynamic>;
        itemTitle = bundleData['title'] ?? 'Unknown Bundle';
        sellerId = bundleData['curatorId'] ?? '';

        final purchaseQuery = await _bundlePurchasesRef
            .where('userId', isEqualTo: userId)
            .where('bundleId', isEqualTo: itemId)
            .get();
        final purchaseData =
            purchaseQuery.docs.first.data() as Map<String, dynamic>;
        purchaseDate = (purchaseData['purchaseDate'] as Timestamp).toDate();
      } else {
        final itemDoc = await _marketplaceItemsRef.doc(itemId).get();
        if (!itemDoc.exists) {
          return RefundResult(
            success: false,
            message: 'Item not found',
          );
        }
        final itemData = itemDoc.data() as Map<String, dynamic>;
        itemTitle = itemData['title'] ?? 'Unknown Item';
        sellerId = itemData['sellerId'] ?? '';

        final purchaseQuery = await _purchasesRef
            .where('userId', isEqualTo: userId)
            .where('itemId', isEqualTo: itemId)
            .get();
        final purchaseData =
            purchaseQuery.docs.first.data() as Map<String, dynamic>;
        purchaseDate = (purchaseData['purchaseDate'] as Timestamp).toDate();
      }

      // Auto-approve for eligible requests within window
      final autoApprove = eligibility.remainingTime != null &&
          eligibility.remainingTime!.inHours >= 1;

      final requestRef = _refundRequestsRef.doc();
      final request = RefundRequest(
        id: requestRef.id,
        userId: userId,
        itemId: itemId,
        itemType: itemType,
        itemTitle: itemTitle,
        sellerId: sellerId,
        amountPaid: eligibility.refundAmount,
        reason: reason,
        reasonDescription: reasonDescription,
        status: autoApprove ? RefundStatus.approved : RefundStatus.pending,
        purchaseDate: purchaseDate,
        requestDate: DateTime.now(),
        autoApproved: autoApprove,
      );

      await requestRef.set(request.toFirestore());

      // If auto-approved, process immediately
      if (autoApprove) {
        return await processRefund(requestRef.id);
      }

      // Notify seller about pending refund request (use generic notification)
      await NotificationIntegration.itemComment(
        creatorId: sellerId,
        commenterName: 'System',
        itemTitle: itemTitle,
        commentText:
            'A refund request has been submitted for ${eligibility.refundAmount} LP',
        itemId: itemId,
      );

      return RefundResult(
        success: true,
        message: 'Refund request submitted successfully',
        request: request,
      );
    } catch (e) {
      return RefundResult(
        success: false,
        message: 'Failed to create refund request: $e',
      );
    }
  }

  // ========================================
  // Refund Processing
  // ========================================

  /// Process an approved refund request
  Future<RefundResult> processRefund(String requestId) async {
    try {
      final requestDoc = await _refundRequestsRef.doc(requestId).get();
      if (!requestDoc.exists) {
        return RefundResult(
          success: false,
          message: 'Refund request not found',
        );
      }

      final request = RefundRequest.fromFirestore(requestDoc);

      if (request.status == RefundStatus.processed) {
        return RefundResult(
          success: false,
          message: 'Refund already processed',
        );
      }

      if (request.status == RefundStatus.rejected ||
          request.status == RefundStatus.cancelled) {
        return RefundResult(
          success: false,
          message: 'Refund request was ${request.status.name}',
        );
      }

      // Calculate amounts
      final buyerRefund = request.amountPaid;
      // Creator received 70%, platform got 30%
      final creatorDeduction = (request.amountPaid * 0.7).round();

      // Refund buyer using awardLP
      await _lpEconomyService.awardLP(
        userId: request.userId,
        amount: buyerRefund,
        source: 'Refund for: ${request.itemTitle}',
        type: LPTransactionType.refundIssued,
        relatedItemId: request.itemId,
        showNotification: true,
      );

      // Deduct from seller using spendLP (as a refund deduction)
      await _lpEconomyService.spendLP(
        userId: request.sellerId,
        amount: creatorDeduction,
        source: 'Refund deduction for: ${request.itemTitle}',
        type: LPTransactionType.refund,
        relatedItemId: request.itemId,
      );

      // Update request status
      await _refundRequestsRef.doc(requestId).update({
        'status': RefundStatus.processed.name,
        'processedDate': FieldValue.serverTimestamp(),
      });

      // Remove from user's purchased items
      if (request.itemType == 'bundle') {
        final purchaseQuery = await _bundlePurchasesRef
            .where('userId', isEqualTo: request.userId)
            .where('bundleId', isEqualTo: request.itemId)
            .get();
        for (var doc in purchaseQuery.docs) {
          await doc.reference.delete();
        }
      } else {
        final purchaseQuery = await _purchasesRef
            .where('userId', isEqualTo: request.userId)
            .where('itemId', isEqualTo: request.itemId)
            .get();
        for (var doc in purchaseQuery.docs) {
          await doc.reference.delete();
        }

        // Decrement sales count
        await _marketplaceItemsRef.doc(request.itemId).update({
          'salesCount': FieldValue.increment(-1),
        });
      }

      // Send notifications using existing static methods
      await NotificationIntegration.itemUnlocked(
        buyerId: request.userId,
        itemTitle: 'Refund: ${request.itemTitle}',
        itemId: request.itemId,
        lpSpent: -buyerRefund, // Negative to indicate refund
      );

      return RefundResult(
        success: true,
        message: 'Refund processed successfully',
        request: request.copyWith(
          status: RefundStatus.processed,
          processedDate: DateTime.now(),
        ),
        refundedAmount: buyerRefund,
      );
    } catch (e) {
      return RefundResult(
        success: false,
        message: 'Failed to process refund: $e',
      );
    }
  }

  /// Reject a refund request (admin/seller action)
  Future<RefundResult> rejectRefund({
    required String requestId,
    required String processorId,
    required String rejectionReason,
  }) async {
    try {
      final requestDoc = await _refundRequestsRef.doc(requestId).get();
      if (!requestDoc.exists) {
        return RefundResult(
          success: false,
          message: 'Refund request not found',
        );
      }

      final request = RefundRequest.fromFirestore(requestDoc);

      if (request.status != RefundStatus.pending) {
        return RefundResult(
          success: false,
          message: 'Can only reject pending requests',
        );
      }

      await _refundRequestsRef.doc(requestId).update({
        'status': RefundStatus.rejected.name,
        'processedDate': FieldValue.serverTimestamp(),
        'processorId': processorId,
        'rejectionReason': rejectionReason,
      });

      // Notify buyer about rejection using generic notification method
      await NotificationIntegration.itemComment(
        creatorId: request.userId,
        commenterName: 'System',
        itemTitle: request.itemTitle,
        commentText: 'Your refund request was rejected: $rejectionReason',
        itemId: request.itemId,
      );

      return RefundResult(
        success: true,
        message: 'Refund request rejected',
        request: request.copyWith(
          status: RefundStatus.rejected,
          processorId: processorId,
          rejectionReason: rejectionReason,
        ),
      );
    } catch (e) {
      return RefundResult(
        success: false,
        message: 'Failed to reject refund: $e',
      );
    }
  }

  /// Cancel a refund request (buyer action)
  Future<RefundResult> cancelRefundRequest(
      String requestId, String userId) async {
    try {
      final requestDoc = await _refundRequestsRef.doc(requestId).get();
      if (!requestDoc.exists) {
        return RefundResult(
          success: false,
          message: 'Refund request not found',
        );
      }

      final request = RefundRequest.fromFirestore(requestDoc);

      if (request.userId != userId) {
        return RefundResult(
          success: false,
          message: 'Not authorized to cancel this request',
        );
      }

      if (request.status != RefundStatus.pending) {
        return RefundResult(
          success: false,
          message: 'Can only cancel pending requests',
        );
      }

      await _refundRequestsRef.doc(requestId).update({
        'status': RefundStatus.cancelled.name,
      });

      return RefundResult(
        success: true,
        message: 'Refund request cancelled',
        request: request.copyWith(status: RefundStatus.cancelled),
      );
    } catch (e) {
      return RefundResult(
        success: false,
        message: 'Failed to cancel refund request: $e',
      );
    }
  }

  // ========================================
  // Query Methods
  // ========================================

  /// Get user's refund requests
  Future<List<RefundRequest>> getUserRefundRequests(String userId) async {
    try {
      final snapshot = await _refundRequestsRef
          .where('userId', isEqualTo: userId)
          .orderBy('requestDate', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => RefundRequest.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get seller's refund requests (requests on their items)
  Future<List<RefundRequest>> getSellerRefundRequests(String sellerId) async {
    try {
      final snapshot = await _refundRequestsRef
          .where('sellerId', isEqualTo: sellerId)
          .orderBy('requestDate', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => RefundRequest.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get pending refund requests (for admin)
  Future<List<RefundRequest>> getPendingRefundRequests() async {
    try {
      final snapshot = await _refundRequestsRef
          .where('status', isEqualTo: RefundStatus.pending.name)
          .orderBy('requestDate', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => RefundRequest.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get refund request by ID
  Future<RefundRequest?> getRefundRequest(String requestId) async {
    try {
      final doc = await _refundRequestsRef.doc(requestId).get();
      if (!doc.exists) return null;
      return RefundRequest.fromFirestore(doc);
    } catch (e) {
      return null;
    }
  }

  /// Stream refund request updates
  Stream<RefundRequest?> streamRefundRequest(String requestId) {
    return _refundRequestsRef.doc(requestId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return RefundRequest.fromFirestore(doc);
    });
  }

  /// Stream user's refund requests
  Stream<List<RefundRequest>> streamUserRefundRequests(String userId) {
    return _refundRequestsRef
        .where('userId', isEqualTo: userId)
        .orderBy('requestDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RefundRequest.fromFirestore(doc))
            .toList());
  }

  // ========================================
  // Statistics
  // ========================================

  /// Get user's refund statistics
  Future<Map<String, dynamic>> getUserRefundStats(String userId) async {
    try {
      final requests = await getUserRefundRequests(userId);

      int totalRequests = requests.length;
      int approvedCount = 0;
      int rejectedCount = 0;
      int pendingCount = 0;
      int totalRefunded = 0;

      for (var request in requests) {
        switch (request.status) {
          case RefundStatus.processed:
            approvedCount++;
            totalRefunded += request.amountPaid;
            break;
          case RefundStatus.rejected:
            rejectedCount++;
            break;
          case RefundStatus.pending:
          case RefundStatus.approved:
            pendingCount++;
            break;
          default:
            break;
        }
      }

      return {
        'totalRequests': totalRequests,
        'approvedCount': approvedCount,
        'rejectedCount': rejectedCount,
        'pendingCount': pendingCount,
        'totalRefunded': totalRefunded,
        'approvalRate': totalRequests > 0
            ? (approvedCount / totalRequests * 100).round()
            : 0,
      };
    } catch (e) {
      return {
        'totalRequests': 0,
        'approvedCount': 0,
        'rejectedCount': 0,
        'pendingCount': 0,
        'totalRefunded': 0,
        'approvalRate': 0,
      };
    }
  }

  /// Get seller's refund statistics
  Future<Map<String, dynamic>> getSellerRefundStats(String sellerId) async {
    try {
      final requests = await getSellerRefundRequests(sellerId);

      int totalRequests = requests.length;
      int processedCount = 0;
      int totalDeducted = 0;

      for (var request in requests) {
        if (request.status == RefundStatus.processed) {
          processedCount++;
          // Creator deduction is 70% of the paid amount
          totalDeducted += (request.amountPaid * 0.7).round();
        }
      }

      return {
        'totalRequests': totalRequests,
        'processedCount': processedCount,
        'totalDeducted': totalDeducted,
        'refundRate': totalRequests > 0
            ? (processedCount / totalRequests * 100).round()
            : 0,
      };
    } catch (e) {
      return {
        'totalRequests': 0,
        'processedCount': 0,
        'totalDeducted': 0,
        'refundRate': 0,
      };
    }
  }

  // ========================================
  // Helper Methods
  // ========================================

  /// Get human-readable reason text
  String getReasonText(RefundReason reason) {
    switch (reason) {
      case RefundReason.notAsDescribed:
        return 'Not as described';
      case RefundReason.technicalIssues:
        return 'Technical issues';
      case RefundReason.duplicatePurchase:
        return 'Duplicate purchase';
      case RefundReason.accidentalPurchase:
        return 'Accidental purchase';
      case RefundReason.qualityConcerns:
        return 'Quality concerns';
      case RefundReason.other:
        return 'Other';
    }
  }

  /// Get status color for UI
  String getStatusColor(RefundStatus status) {
    switch (status) {
      case RefundStatus.pending:
        return 'orange';
      case RefundStatus.approved:
        return 'blue';
      case RefundStatus.processed:
        return 'green';
      case RefundStatus.rejected:
        return 'red';
      case RefundStatus.cancelled:
        return 'grey';
    }
  }
}

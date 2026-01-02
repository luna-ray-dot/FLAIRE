import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import 'refund_service.dart';

/// Comprehensive Refund Request Validation Service
/// 
/// Provides multi-level validation for refund requests:
/// - Eligibility validation (time window, purchase status)
/// - Fraud detection (pattern analysis)
/// - Policy compliance checks
/// - User history analysis
class RefundValidationService {
  factory RefundValidationService() => _instance;
  RefundValidationService._internal();
  static final RefundValidationService _instance = RefundValidationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Validation thresholds
  static const int maxRefundsPerMonth = 5;
  static const double maxRefundRatioThreshold = 0.3; // 30% refund rate is suspicious
  static const int minPurchaseAgeSuspicious = 5; // Minutes - immediate refund is suspicious
  static const int refundWindowHours = 24;

  /// Comprehensive validation of a refund request
  /// 
  /// Returns a validation result with approval recommendation
  Future<RefundValidationResult> validateRefundRequest({
    required String userId,
    required String itemId,
    required RefundReason reason,
    String? reasonDescription,
    String itemType = 'item',
  }) async {
    try {
      Logger.info('Validating refund: user=$userId, item=$itemId');

      final validations = <ValidationCheck>[];
      bool overallApproved = true;
      double riskScore = 0.0;

      // 1. Basic eligibility check
      final eligibilityCheck = await _checkBasicEligibility(userId, itemId, itemType);
      validations.add(eligibilityCheck);
      if (!eligibilityCheck.passed) {
        overallApproved = false;
      }

      // 2. Time window check
      final timeCheck = await _checkTimeWindow(userId, itemId, itemType);
      validations.add(timeCheck);
      if (!timeCheck.passed) {
        overallApproved = false;
      }
      riskScore += timeCheck.riskContribution;

      // 3. Duplicate request check
      final duplicateCheck = await _checkDuplicateRequests(userId, itemId);
      validations.add(duplicateCheck);
      if (!duplicateCheck.passed) {
        overallApproved = false;
      }

      // 4. User history check (fraud detection)
      final historyCheck = await _checkUserHistory(userId);
      validations.add(historyCheck);
      riskScore += historyCheck.riskContribution;
      if (historyCheck.riskContribution > 0.5) {
        // High risk - require manual review
      }

      // 5. Reason validation
      final reasonCheck = _validateReason(reason, reasonDescription);
      validations.add(reasonCheck);
      riskScore += reasonCheck.riskContribution;

      // 6. Purchase pattern check
      final patternCheck = await _checkPurchasePatterns(userId, itemId);
      validations.add(patternCheck);
      riskScore += patternCheck.riskContribution;

      // 7. Item-specific checks
      final itemCheck = await _checkItemSpecificRules(itemId, itemType);
      validations.add(itemCheck);
      if (!itemCheck.passed) {
        overallApproved = false;
      }

      // Calculate final decision
      final decision = _calculateDecision(validations, riskScore, overallApproved);

      Logger.info('Refund validation complete: ${decision.name}, risk=$riskScore');

      return RefundValidationResult(
        isApproved: decision == RefundDecision.autoApprove,
        decision: decision,
        validations: validations,
        riskScore: riskScore.clamp(0.0, 1.0),
        summary: _generateSummary(validations, decision),
        requiresManualReview: decision == RefundDecision.manualReview,
        rejectionReason: decision == RefundDecision.reject 
            ? _getRejectionReason(validations) 
            : null,
      );
    } catch (e) {
      Logger.error('Refund validation error: $e');
      return RefundValidationResult(
        isApproved: false,
        decision: RefundDecision.error,
        validations: [],
        riskScore: 1.0,
        summary: 'Validation error occurred: $e',
        requiresManualReview: true,
        rejectionReason: null,
      );
    }
  }

  /// Check basic eligibility (purchase exists, not already refunded)
  Future<ValidationCheck> _checkBasicEligibility(
    String userId,
    String itemId,
    String itemType,
  ) async {
    try {
      // Check if purchase exists
      final collection = itemType == 'bundle' 
          ? 'bundle_purchases' 
          : 'marketplace_purchases';
      
      final purchaseQuery = await _firestore
          .collection(collection)
          .where('userId', isEqualTo: userId)
          .where(itemType == 'bundle' ? 'bundleId' : 'itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      if (purchaseQuery.docs.isEmpty) {
        return ValidationCheck(
          name: 'Purchase Verification',
          passed: false,
          message: 'No purchase record found for this item',
          riskContribution: 0.0,
        );
      }

      final purchaseData = purchaseQuery.docs.first.data();
      
      // Check if already refunded
      if (purchaseData['isRefunded'] == true) {
        return ValidationCheck(
          name: 'Purchase Verification',
          passed: false,
          message: 'This purchase has already been refunded',
          riskContribution: 0.0,
        );
      }

      return ValidationCheck(
        name: 'Purchase Verification',
        passed: true,
        message: 'Valid purchase found',
        riskContribution: 0.0,
      );
    } catch (e) {
      return ValidationCheck(
        name: 'Purchase Verification',
        passed: false,
        message: 'Error verifying purchase: $e',
        riskContribution: 0.0,
      );
    }
  }

  /// Check if refund is within time window
  Future<ValidationCheck> _checkTimeWindow(
    String userId,
    String itemId,
    String itemType,
  ) async {
    try {
      final collection = itemType == 'bundle' 
          ? 'bundle_purchases' 
          : 'marketplace_purchases';

      final purchaseQuery = await _firestore
          .collection(collection)
          .where('userId', isEqualTo: userId)
          .where(itemType == 'bundle' ? 'bundleId' : 'itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      if (purchaseQuery.docs.isEmpty) {
        return ValidationCheck(
          name: 'Time Window',
          passed: false,
          message: 'No purchase found',
          riskContribution: 0.0,
        );
      }

      final purchaseData = purchaseQuery.docs.first.data();
      final purchaseDate = (purchaseData['purchaseDate'] as Timestamp).toDate();
      final now = DateTime.now();
      final timeSincePurchase = now.difference(purchaseDate);

      // Check if within 24 hour window
      if (timeSincePurchase.inHours >= refundWindowHours) {
        return ValidationCheck(
          name: 'Time Window',
          passed: false,
          message: 'Refund window (24 hours) has expired',
          riskContribution: 0.0,
        );
      }

      // Flag suspicious immediate refunds (less than 5 minutes)
      double risk = 0.0;
      String message;
      if (timeSincePurchase.inMinutes < minPurchaseAgeSuspicious) {
        risk = 0.2;
        message = 'Very quick refund request (${timeSincePurchase.inMinutes} min) - flagged for review';
      } else {
        final remainingHours = refundWindowHours - timeSincePurchase.inHours;
        message = 'Within refund window ($remainingHours hours remaining)';
      }

      return ValidationCheck(
        name: 'Time Window',
        passed: true,
        message: message,
        riskContribution: risk,
      );
    } catch (e) {
      return ValidationCheck(
        name: 'Time Window',
        passed: false,
        message: 'Error checking time window: $e',
        riskContribution: 0.0,
      );
    }
  }

  /// Check for duplicate refund requests
  Future<ValidationCheck> _checkDuplicateRequests(
    String userId,
    String itemId,
  ) async {
    try {
      final existingQuery = await _firestore
          .collection('refund_requests')
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      for (final doc in existingQuery.docs) {
        final status = doc.data()['status'];
        if (status == 'pending' || status == 'approved' || status == 'processed') {
          return ValidationCheck(
            name: 'Duplicate Check',
            passed: false,
            message: 'An active refund request already exists',
            riskContribution: 0.0,
          );
        }
      }

      // Check if previously rejected (still allow, but flag)
      final rejectedCount = existingQuery.docs
          .where((d) => d.data()['status'] == 'rejected')
          .length;

      if (rejectedCount > 0) {
        return ValidationCheck(
          name: 'Duplicate Check',
          passed: true,
          message: 'Previous request was rejected - allow retry',
          riskContribution: 0.1,
        );
      }

      return ValidationCheck(
        name: 'Duplicate Check',
        passed: true,
        message: 'No duplicate requests found',
        riskContribution: 0.0,
      );
    } catch (e) {
      return ValidationCheck(
        name: 'Duplicate Check',
        passed: true,
        message: 'Could not check duplicates: $e',
        riskContribution: 0.0,
      );
    }
  }

  /// Check user's refund history for abuse patterns
  Future<ValidationCheck> _checkUserHistory(String userId) async {
    try {
      // Get refunds in the last 30 days
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      
      final recentRefunds = await _firestore
          .collection('refund_requests')
          .where('userId', isEqualTo: userId)
          .where('requestDate', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      final refundCount = recentRefunds.docs.length;

      // Get total purchases in same period
      final recentPurchases = await _firestore
          .collection('marketplace_purchases')
          .where('userId', isEqualTo: userId)
          .where('purchaseDate', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      final purchaseCount = recentPurchases.docs.length;

      // Check against thresholds
      if (refundCount >= maxRefundsPerMonth) {
        return ValidationCheck(
          name: 'User History',
          passed: true, // Still allow but flag
          message: 'High refund frequency ($refundCount in 30 days) - requires review',
          riskContribution: 0.5,
        );
      }

      // Check refund ratio
      if (purchaseCount > 3) {
        final refundRatio = refundCount / purchaseCount;
        if (refundRatio >= maxRefundRatioThreshold) {
          return ValidationCheck(
            name: 'User History',
            passed: true,
            message: 'High refund rate (${(refundRatio * 100).toInt()}%) - flagged',
            riskContribution: 0.3,
          );
        }
      }

      return ValidationCheck(
        name: 'User History',
        passed: true,
        message: 'Normal refund history ($refundCount refunds / $purchaseCount purchases)',
        riskContribution: 0.0,
      );
    } catch (e) {
      return ValidationCheck(
        name: 'User History',
        passed: true,
        message: 'Could not analyze history: $e',
        riskContribution: 0.0,
      );
    }
  }

  /// Validate the refund reason
  ValidationCheck _validateReason(RefundReason reason, String? description) {
    double risk = 0.0;
    String message;

    switch (reason) {
      case RefundReason.notAsDescribed:
        message = 'Reason: Item not as described';
        risk = 0.0;
        break;
      case RefundReason.technicalIssues:
        message = 'Reason: Technical issues';
        risk = 0.0;
        break;
      case RefundReason.duplicatePurchase:
        message = 'Reason: Duplicate purchase';
        risk = 0.0;
        break;
      case RefundReason.accidentalPurchase:
        message = 'Reason: Accidental purchase';
        risk = 0.1; // Slightly higher risk
        break;
      case RefundReason.qualityConcerns:
        message = 'Reason: Quality concerns';
        risk = 0.0;
        break;
      case RefundReason.other:
        if (description == null || description.length < 10) {
          message = 'Reason: Other - insufficient explanation';
          risk = 0.2;
        } else {
          message = 'Reason: Other - with explanation';
          risk = 0.1;
        }
        break;
    }

    // Check for vague descriptions
    if (description != null && description.isNotEmpty) {
      if (description.length < 20) {
        risk += 0.05;
        message += ' (brief explanation)';
      }
    }

    return ValidationCheck(
      name: 'Reason Validation',
      passed: true,
      message: message,
      riskContribution: risk,
    );
  }

  /// Check for suspicious purchase patterns
  Future<ValidationCheck> _checkPurchasePatterns(
    String userId,
    String itemId,
  ) async {
    try {
      // Check if user has purchased from this seller before and refunded
      final purchaseDoc = await _firestore
          .collection('marketplace_purchases')
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      if (purchaseDoc.docs.isEmpty) {
        return ValidationCheck(
          name: 'Pattern Analysis',
          passed: true,
          message: 'No patterns detected',
          riskContribution: 0.0,
        );
      }

      final sellerId = purchaseDoc.docs.first.data()['sellerId'];

      // Check refund history with this seller
      final sellerRefunds = await _firestore
          .collection('refund_requests')
          .where('userId', isEqualTo: userId)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      if (sellerRefunds.docs.length >= 3) {
        return ValidationCheck(
          name: 'Pattern Analysis',
          passed: true,
          message: 'Multiple refunds from same seller (${sellerRefunds.docs.length})',
          riskContribution: 0.3,
        );
      }

      return ValidationCheck(
        name: 'Pattern Analysis',
        passed: true,
        message: 'No suspicious patterns',
        riskContribution: 0.0,
      );
    } catch (e) {
      return ValidationCheck(
        name: 'Pattern Analysis',
        passed: true,
        message: 'Could not analyze patterns',
        riskContribution: 0.0,
      );
    }
  }

  /// Check item-specific refund rules
  Future<ValidationCheck> _checkItemSpecificRules(
    String itemId,
    String itemType,
  ) async {
    try {
      final collection = itemType == 'bundle' 
          ? 'marketplace_bundles' 
          : 'marketplace_items';

      final itemDoc = await _firestore.collection(collection).doc(itemId).get();

      if (!itemDoc.exists) {
        return ValidationCheck(
          name: 'Item Rules',
          passed: false,
          message: 'Item not found',
          riskContribution: 0.0,
        );
      }

      final data = itemDoc.data()!;

      // Check if item has custom no-refund policy
      if (data['noRefundPolicy'] == true) {
        return ValidationCheck(
          name: 'Item Rules',
          passed: false,
          message: 'This item has a no-refund policy',
          riskContribution: 0.0,
        );
      }

      // Check if item is still available/not deleted
      if (data['status'] == 'deleted' || data['status'] == 'suspended') {
        return ValidationCheck(
          name: 'Item Rules',
          passed: true,
          message: 'Item no longer available - auto-approve refund',
          riskContribution: -0.2, // Reduce risk for this case
        );
      }

      return ValidationCheck(
        name: 'Item Rules',
        passed: true,
        message: 'Item allows refunds',
        riskContribution: 0.0,
      );
    } catch (e) {
      return ValidationCheck(
        name: 'Item Rules',
        passed: true,
        message: 'Could not check item rules',
        riskContribution: 0.0,
      );
    }
  }

  /// Calculate final decision based on all validations
  RefundDecision _calculateDecision(
    List<ValidationCheck> validations,
    double riskScore,
    bool allPassed,
  ) {
    // If any critical check failed, reject
    if (!allPassed) {
      return RefundDecision.reject;
    }

    // If risk is high, require manual review
    if (riskScore >= 0.5) {
      return RefundDecision.manualReview;
    }

    // If risk is moderate, also manual review
    if (riskScore >= 0.3) {
      return RefundDecision.manualReview;
    }

    // Low risk - auto approve
    return RefundDecision.autoApprove;
  }

  /// Generate summary for the validation result
  String _generateSummary(List<ValidationCheck> validations, RefundDecision decision) {
    final passedCount = validations.where((v) => v.passed).length;
    final totalCount = validations.length;

    switch (decision) {
      case RefundDecision.autoApprove:
        return 'All $totalCount checks passed. Refund auto-approved.';
      case RefundDecision.manualReview:
        return '$passedCount/$totalCount checks passed. Requires manual review.';
      case RefundDecision.reject:
        final failedChecks = validations.where((v) => !v.passed).map((v) => v.name).join(', ');
        return 'Refund rejected. Failed checks: $failedChecks';
      case RefundDecision.error:
        return 'Validation error occurred.';
    }
  }

  /// Get rejection reason from failed validations
  String _getRejectionReason(List<ValidationCheck> validations) {
    final failed = validations.where((v) => !v.passed).toList();
    if (failed.isEmpty) return 'Unknown reason';
    return failed.map((v) => v.message).join('; ');
  }
}

/// Individual validation check result
class ValidationCheck {
  final String name;
  final bool passed;
  final String message;
  final double riskContribution;

  ValidationCheck({
    required this.name,
    required this.passed,
    required this.message,
    required this.riskContribution,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'passed': passed,
      'message': message,
      'risk': riskContribution,
    };
  }
}

/// Refund decision outcome
enum RefundDecision {
  autoApprove,
  manualReview,
  reject,
  error,
}

/// Complete validation result
class RefundValidationResult {
  final bool isApproved;
  final RefundDecision decision;
  final List<ValidationCheck> validations;
  final double riskScore;
  final String summary;
  final bool requiresManualReview;
  final String? rejectionReason;

  RefundValidationResult({
    required this.isApproved,
    required this.decision,
    required this.validations,
    required this.riskScore,
    required this.summary,
    required this.requiresManualReview,
    this.rejectionReason,
  });

  /// Get risk level label
  String get riskLevel {
    if (riskScore >= 0.7) return 'High Risk';
    if (riskScore >= 0.4) return 'Moderate Risk';
    if (riskScore >= 0.2) return 'Low Risk';
    return 'Minimal Risk';
  }

  /// Get color hint for UI
  String get riskColorHint {
    if (riskScore >= 0.7) return 'red';
    if (riskScore >= 0.4) return 'orange';
    if (riskScore >= 0.2) return 'yellow';
    return 'green';
  }

  Map<String, dynamic> toMap() {
    return {
      'isApproved': isApproved,
      'decision': decision.name,
      'validations': validations.map((v) => v.toMap()).toList(),
      'riskScore': riskScore,
      'summary': summary,
      'requiresManualReview': requiresManualReview,
      'rejectionReason': rejectionReason,
    };
  }
}


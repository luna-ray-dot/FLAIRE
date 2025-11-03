import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';
import '../models/subscription.dart';
import '../models/payment.dart';

/// Webhook Sync Service
///
/// Handles synchronization of payment webhook events from Firebase Functions
/// to local app state. Listens to Firestore documents updated by webhooks
/// and updates the app state accordingly.
class WebhookSyncService {
  static final WebhookSyncService _instance = WebhookSyncService._internal();
  factory WebhookSyncService() => _instance;
  WebhookSyncService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Stream subscriptions
  final Map<String, Stream<DocumentSnapshot>> _listeners = {};

  /// Start listening to subscription changes
  Stream<Subscription?> listenToSubscriptionChanges() {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      Logger.error(
          'Cannot listen to subscription changes: User not authenticated');
      return Stream.value(null);
    }

    return _firestore
        .collection('subscriptions')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        return null;
      }

      try {
        final data = snapshot.data();
        if (data == null) return null;

        return Subscription(
          id: snapshot.id,
          userId: userId,
          tier: data['tier'] ?? 'free',
          status: data['status'] ?? 'inactive',
          provider: data['paymentProvider'] ?? 'stripe',
          subscriptionId:
              data['subscriptionId'] ?? data['flutterwaveSubscriptionId'],
          currentPeriodStart:
              (data['currentPeriodStart'] as Timestamp?)?.toDate(),
          currentPeriodEnd: (data['currentPeriodEnd'] as Timestamp?)?.toDate(),
          cancelAtPeriodEnd: data['cancelAtPeriodEnd'] ?? false,
          amount: (data['amount'] as num?)?.toDouble(),
          currency: data['currency'],
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          updatedAt:
              (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      } catch (e, stackTrace) {
        Logger.error('Error parsing subscription data', null, e, stackTrace);
        return null;
      }
    });
  }

  /// Listen to payment events
  Stream<List<Payment>> listenToPayments({int limit = 50}) {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      Logger.error('Cannot listen to payments: User not authenticated');
      return Stream.value([]);
    }

    return _firestore
        .collection('payments')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) {
            try {
              final data = doc.data();
              return Payment(
                id: doc.id,
                userId: userId,
                transactionId:
                    data['transactionId'] ?? data['invoiceId'] ?? doc.id,
                amount: (data['amount'] as num).toDouble(),
                currency: data['currency'] ?? 'USD',
                status: data['status'] ?? 'pending',
                provider: data['provider'] ?? 'stripe',
                subscriptionId: data['subscriptionId'],
                paymentType: data['paymentType'],
                failureReason: data['failureReason'],
                paidAt: (data['paidAt'] as Timestamp?)?.toDate(),
                createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
              );
            } catch (e, stackTrace) {
              Logger.error('Error parsing payment data', null, e, stackTrace);
              return null;
            }
          })
          .whereType<Payment>()
          .toList();
    });
  }

  /// Listen to payment receipts
  Stream<List<Receipt>> listenToReceipts({int limit = 50}) {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      Logger.error('Cannot listen to receipts: User not authenticated');
      return Stream.value([]);
    }

    return _firestore
        .collection('receipts')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) {
            try {
              final data = doc.data();
              return Receipt(
                id: doc.id,
                userId: userId,
                invoiceId: data['invoiceId'] ?? data['transactionId'],
                invoiceNumber: data['invoiceNumber'] ?? data['reference'],
                amount: (data['amount'] as num).toDouble(),
                currency: data['currency'] ?? 'USD',
                receiptUrl: data['receiptUrl'],
                hostedInvoiceUrl: data['hostedInvoiceUrl'],
                paidAt: (data['paidAt'] as Timestamp?)?.toDate(),
                createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
              );
            } catch (e, stackTrace) {
              Logger.error('Error parsing receipt data', null, e, stackTrace);
              return null;
            }
          })
          .whereType<Receipt>()
          .toList();
    });
  }

  /// Get current subscription status
  Future<Subscription?> getCurrentSubscription() async {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      Logger.error('Cannot get subscription: User not authenticated');
      return null;
    }

    try {
      final doc =
          await _firestore.collection('subscriptions').doc(userId).get();

      if (!doc.exists) {
        return null;
      }

      final data = doc.data();
      if (data == null) return null;

      return Subscription(
        id: doc.id,
        userId: userId,
        tier: data['tier'] ?? 'free',
        status: data['status'] ?? 'inactive',
        provider: data['paymentProvider'] ?? 'stripe',
        subscriptionId:
            data['subscriptionId'] ?? data['flutterwaveSubscriptionId'],
        currentPeriodStart:
            (data['currentPeriodStart'] as Timestamp?)?.toDate(),
        currentPeriodEnd: (data['currentPeriodEnd'] as Timestamp?)?.toDate(),
        cancelAtPeriodEnd: data['cancelAtPeriodEnd'] ?? false,
        amount: (data['amount'] as num?)?.toDouble(),
        currency: data['currency'],
        createdAt:
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        updatedAt:
            (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    } catch (e, stackTrace) {
      Logger.error('Error getting current subscription', null, e, stackTrace);
      return null;
    }
  }

  /// Get payment history
  Future<List<Payment>> getPaymentHistory({int limit = 50}) async {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      Logger.error('Cannot get payment history: User not authenticated');
      return [];
    }

    try {
      final snapshot = await _firestore
          .collection('payments')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) {
            try {
              final data = doc.data();
              return Payment(
                id: doc.id,
                userId: userId,
                transactionId:
                    data['transactionId'] ?? data['invoiceId'] ?? doc.id,
                amount: (data['amount'] as num).toDouble(),
                currency: data['currency'] ?? 'USD',
                status: data['status'] ?? 'pending',
                provider: data['provider'] ?? 'stripe',
                subscriptionId: data['subscriptionId'],
                paymentType: data['paymentType'],
                failureReason: data['failureReason'],
                paidAt: (data['paidAt'] as Timestamp?)?.toDate(),
                createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
              );
            } catch (e, stackTrace) {
              Logger.error('Error parsing payment data', null, e, stackTrace);
              return null;
            }
          })
          .whereType<Payment>()
          .toList();
    } catch (e, stackTrace) {
      Logger.error('Error getting payment history', null, e, stackTrace);
      return [];
    }
  }

  /// Check if user has active subscription
  Future<bool> hasActiveSubscription() async {
    final subscription = await getCurrentSubscription();

    if (subscription == null) return false;

    return subscription.status == 'active' || subscription.status == 'trialing';
  }

  /// Check if subscription needs attention (payment failed, etc.)
  Future<bool> subscriptionNeedsAttention() async {
    final subscription = await getCurrentSubscription();

    if (subscription == null) return false;

    return subscription.status == 'past_due' ||
        subscription.status == 'unpaid' ||
        subscription.status == 'incomplete';
  }

  /// Get subscription tier
  Future<String> getSubscriptionTier() async {
    final subscription = await getCurrentSubscription();
    return subscription?.tier ?? 'free';
  }

  /// Check if user has premium access
  Future<bool> hasPremiumAccess() async {
    final subscription = await getCurrentSubscription();

    if (subscription == null) return false;

    return (subscription.status == 'active' ||
            subscription.status == 'trialing') &&
        (subscription.tier == 'premium' ||
            subscription.tier == 'student' ||
            subscription.tier == 'pro');
  }

  /// Listen to subscription status for specific features
  Stream<bool> listenToFeatureAccess(String feature) {
    return listenToSubscriptionChanges().map((subscription) {
      if (subscription == null) return false;

      if (subscription.status != 'active' &&
          subscription.status != 'trialing') {
        return false;
      }

      // Define feature access per tier
      switch (feature) {
        case 'ai_tutor':
          return subscription.tier != 'free';
        case 'unlimited_questions':
          return subscription.tier == 'premium' || subscription.tier == 'pro';
        case 'offline_mode':
          return subscription.tier != 'free';
        case 'priority_support':
          return subscription.tier == 'pro';
        case 'advanced_analytics':
          return subscription.tier == 'premium' || subscription.tier == 'pro';
        default:
          return false;
      }
    });
  }

  /// Get failed payments that need retry
  Future<List<Payment>> getFailedPayments() async {
    final userId = _auth.currentUser?.uid;

    if (userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('payments')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'failed')
          .orderBy('createdAt', descending: true)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) {
            try {
              final data = doc.data();
              return Payment(
                id: doc.id,
                userId: userId,
                transactionId: data['transactionId'] ?? doc.id,
                amount: (data['amount'] as num).toDouble(),
                currency: data['currency'] ?? 'USD',
                status: 'failed',
                provider: data['provider'] ?? 'stripe',
                failureReason: data['failureReason'],
                createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
              );
            } catch (e) {
              return null;
            }
          })
          .whereType<Payment>()
          .toList();
    } catch (e, stackTrace) {
      Logger.error('Error getting failed payments', null, e, stackTrace);
      return [];
    }
  }

  /// Dispose all listeners
  void dispose() {
    _listeners.clear();
  }
}

// Simple models for webhook data
class Subscription {
  final String id;
  final String userId;
  final String tier;
  final String status;
  final String provider;
  final String? subscriptionId;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  final bool cancelAtPeriodEnd;
  final double? amount;
  final String? currency;
  final DateTime createdAt;
  final DateTime updatedAt;

  Subscription({
    required this.id,
    required this.userId,
    required this.tier,
    required this.status,
    required this.provider,
    this.subscriptionId,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.cancelAtPeriodEnd = false,
    this.amount,
    this.currency,
    required this.createdAt,
    required this.updatedAt,
  });
}

class Payment {
  final String id;
  final String userId;
  final String transactionId;
  final double amount;
  final String currency;
  final String status;
  final String provider;
  final String? subscriptionId;
  final String? paymentType;
  final String? failureReason;
  final DateTime? paidAt;
  final DateTime createdAt;

  Payment({
    required this.id,
    required this.userId,
    required this.transactionId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.provider,
    this.subscriptionId,
    this.paymentType,
    this.failureReason,
    this.paidAt,
    required this.createdAt,
  });
}

class Receipt {
  final String id;
  final String userId;
  final String? invoiceId;
  final String? invoiceNumber;
  final double amount;
  final String currency;
  final String? receiptUrl;
  final String? hostedInvoiceUrl;
  final DateTime? paidAt;
  final DateTime createdAt;

  Receipt({
    required this.id,
    required this.userId,
    this.invoiceId,
    this.invoiceNumber,
    required this.amount,
    required this.currency,
    this.receiptUrl,
    this.hostedInvoiceUrl,
    this.paidAt,
    required this.createdAt,
  });
}

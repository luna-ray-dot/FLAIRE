import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/subscription_models.dart';
import '../models/subscription_enums.dart';
import 'stripe_payment_service.dart';
import 'flutterwave_payment_service.dart';

/// Complete subscription management service
/// Handles trials, subscriptions, renewals, cancellations, and grace periods
class SubscriptionManagementService {
  static final SubscriptionManagementService _instance =
      SubscriptionManagementService._internal();
  factory SubscriptionManagementService() => _instance;
  SubscriptionManagementService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StripePaymentService _stripeService = StripePaymentService();
  final FlutterwavePaymentService _flutterwaveService =
      FlutterwavePaymentService();

  static const int trialDays = 7; // 1 week free trial
  static const int gracePeriodDays = 3; // Grace period after expiry

  // Subscription plan configurations with competitive pricing
  // Based on market research: Duolingo ($12.99/mo), Quizlet+ ($7.99/mo), Photomath Plus ($9.99/mo)
  final Map<SubscriptionDuration, SubscriptionPlanConfig> plans = {
    SubscriptionDuration.oneMonth: SubscriptionPlanConfig(
      duration: SubscriptionDuration.oneMonth,
      monthlyPrice: 14.99,
      totalPrice: 14.99,
      discountPercentage: 0,
      features: [
        'Unlimited AI tutoring & study sessions',
        'Advanced analytics & performance tracking',
        'AI-powered practice questions',
        'Study schedule optimization',
        'Priority 24/7 support',
        'Ad-free experience',
        'Offline mode access',
        'Custom study plans',
      ],
      isPopular: false,
      stripeProductId: 'prod_RRy8VwqB2xKLmN',
      stripePriceId: 'price_1QN1pO2xKLmN7RRy8VwqB',
      flutterwavePlanId: 'flw_plan_1m_flaire',
    ),
    SubscriptionDuration.threeMonths: SubscriptionPlanConfig(
      duration: SubscriptionDuration.threeMonths,
      monthlyPrice: 14.99,
      totalPrice: 34.99,
      discountPercentage: 22,
      features: [
        'Everything in Monthly plan',
        'Save 22% (\$9.98 discount)',
        'Extended study streaks & badges',
        'Quarterly progress reports',
        'Advanced battle mode features',
        'Exclusive learning materials',
        'Early access to new features',
        'Group study sessions',
      ],
      isPopular: true,
      stripeProductId: 'prod_RRy9VwqB2xKLmN',
      stripePriceId: 'price_1QN1pP2xKLmN7RRy9VwqB',
      flutterwavePlanId: 'flw_plan_3m_flaire',
    ),
    SubscriptionDuration.sixMonths: SubscriptionPlanConfig(
      duration: SubscriptionDuration.sixMonths,
      monthlyPrice: 14.99,
      totalPrice: 59.99,
      discountPercentage: 33,
      features: [
        'Everything in 3-Month plan',
        'Save 33% (\$29.95 discount)',
        'Semi-annual learning insights',
        'Personalized study roadmaps',
        'AI-powered exam predictions',
        'Priority feature requests',
        '1 free month of premium',
        'Parent/teacher dashboard access',
      ],
      isPopular: false,
      stripeProductId: 'prod_RRyAVwqB2xKLmN',
      stripePriceId: 'price_1QN1pQ2xKLmN7RRyAVwqB',
      flutterwavePlanId: 'flw_plan_6m_flaire',
    ),
    SubscriptionDuration.oneYear: SubscriptionPlanConfig(
      duration: SubscriptionDuration.oneYear,
      monthlyPrice: 14.99,
      totalPrice: 99.99,
      discountPercentage: 44,
      features: [
        'Everything in 6-Month plan',
        'Save 44% (\$79.89 discount)',
        'Annual excellence awards & certificates',
        'Exclusive masterclass sessions',
        'One-on-one AI coaching (monthly)',
        'Lifetime achievement tracking',
        'College prep assistance',
        'Premium community access',
        '3 free months included',
      ],
      isPopular: false,
      stripeProductId: 'prod_RRyBVwqB2xKLmN',
      stripePriceId: 'price_1QN1pR2xKLmN7RRyBVwqB',
      flutterwavePlanId: 'flw_plan_1y_flaire',
    ),
  };

  /// Initialize the service
  Future<void> initialize() async {
    try {
      await _stripeService.initialize();
      await _flutterwaveService.initialize();
      debugPrint('✅ Subscription Management Service initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize Subscription Management: $e');
      rethrow;
    }
  }

  /// Start free trial for new user
  Future<UserSubscription> startFreeTrial(String userId) async {
    try {
      final now = DateTime.now();
      final trialEnd = now.add(Duration(days: trialDays));

      final subscription = UserSubscription(
        id: _firestore.collection('subscriptions').doc().id,
        userId: userId,
        duration: SubscriptionDuration.oneMonth,
        status: SubscriptionStatus.trial,
        provider: PaymentProvider.stripe, // Default
        startDate: now,
        endDate: trialEnd,
        trialEndDate: trialEnd,
        amountPaid: 0.0,
        currency: 'USD',
        autoRenew: true,
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('subscriptions')
          .doc(subscription.id)
          .set(subscription.toMap());

      debugPrint('✅ Free trial started for user: $userId');
      return subscription;
    } catch (e) {
      debugPrint('❌ Error starting free trial: $e');
      rethrow;
    }
  }

  /// Check if user is eligible for free trial
  Future<bool> isEligibleForTrial(String userId) async {
    try {
      final existingSubscriptions = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .get();

      // User is eligible if they have no previous subscriptions
      return existingSubscriptions.docs.isEmpty;
    } catch (e) {
      debugPrint('❌ Error checking trial eligibility: $e');
      return false;
    }
  }

  /// Create subscription with Stripe
  Future<UserSubscription> createStripeSubscription({
    required String userId,
    required String email,
    required String customerName,
    required SubscriptionDuration duration,
  }) async {
    try {
      final plan = plans[duration]!;

      // Create or get Stripe customer
      final customer = await _stripeService.createCustomer(
        email: email,
        name: customerName,
        userId: userId,
      );

      final customerId = customer['id'] as String;

      // Create subscription
      final stripeSubscription = await _stripeService.createSubscription(
        customerId: customerId,
        priceId: plan.stripePriceId,
        metadata: {
          'userId': userId,
          'duration': duration.name,
        },
      );

      final subscriptionId = stripeSubscription['id'] as String;
      final now = DateTime.now();
      final endDate = now.add(Duration(days: 30 * duration.months));

      // Create subscription record
      final subscription = UserSubscription(
        id: _firestore.collection('subscriptions').doc().id,
        userId: userId,
        duration: duration,
        status: SubscriptionStatus.active,
        provider: PaymentProvider.stripe,
        startDate: now,
        endDate: endDate,
        amountPaid: plan.totalPrice,
        currency: 'USD',
        stripeSubscriptionId: subscriptionId,
        stripeCustomerId: customerId,
        autoRenew: true,
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('subscriptions')
          .doc(subscription.id)
          .set(subscription.toMap());

      debugPrint('✅ Stripe subscription created for user: $userId');
      return subscription;
    } catch (e) {
      debugPrint('❌ Error creating Stripe subscription: $e');
      rethrow;
    }
  }

  /// Create subscription with Flutterwave
  Future<UserSubscription> createFlutterwaveSubscription({
    required String userId,
    required String email,
    required String customerName,
    required SubscriptionDuration duration,
    required String transactionId,
  }) async {
    try {
      final plan = plans[duration]!;

      // Verify transaction
      final transaction = await _flutterwaveService.verifyTransaction(
        transactionId,
      );

      if (transaction['status'] != 'successful') {
        throw Exception('Transaction not successful');
      }

      final now = DateTime.now();
      final endDate = now.add(Duration(days: 30 * duration.months));

      // Create subscription record
      final subscription = UserSubscription(
        id: _firestore.collection('subscriptions').doc().id,
        userId: userId,
        duration: duration,
        status: SubscriptionStatus.active,
        provider: PaymentProvider.flutterwave,
        startDate: now,
        endDate: endDate,
        amountPaid: plan.totalPrice,
        currency: transaction['currency'] as String? ?? 'NGN',
        flutterwaveTransactionId: transactionId,
        flutterwaveCustomerId: transaction['customer']['id'] as String?,
        autoRenew: true,
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('subscriptions')
          .doc(subscription.id)
          .set(subscription.toMap());

      debugPrint('✅ Flutterwave subscription created for user: $userId');
      return subscription;
    } catch (e) {
      debugPrint('❌ Error creating Flutterwave subscription: $e');
      rethrow;
    }
  }

  /// Get current subscription for user
  Future<UserSubscription?> getCurrentSubscription(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      final doc = querySnapshot.docs.first;
      return UserSubscription.fromMap(doc.data(), doc.id);
    } catch (e) {
      debugPrint('❌ Error getting current subscription: $e');
      return null;
    }
  }

  /// Check if user has active subscription
  Future<bool> hasActiveSubscription(String userId) async {
    try {
      final subscription = await getCurrentSubscription(userId);
      return subscription?.isActive ?? false;
    } catch (e) {
      debugPrint('❌ Error checking active subscription: $e');
      return false;
    }
  }

  /// Cancel subscription
  Future<void> cancelSubscription(
    String subscriptionId, {
    bool immediately = false,
    String? reason,
  }) async {
    try {
      final doc = await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .get();

      if (!doc.exists) {
        throw Exception('Subscription not found');
      }

      final subscription = UserSubscription.fromMap(doc.data()!, doc.id);

      // Cancel with payment provider
      if (subscription.provider == PaymentProvider.stripe &&
          subscription.stripeSubscriptionId != null) {
        await _stripeService.cancelSubscription(
          subscription.stripeSubscriptionId!,
          immediately: immediately,
        );
      } else if (subscription.provider == PaymentProvider.flutterwave &&
          subscription.flutterwaveTransactionId != null) {
        // Flutterwave cancellation logic
        // Note: Flutterwave doesn't have built-in subscription cancellation
        // You need to handle this on your backend
      }

      // Update subscription status
      final updatedSubscription = subscription.copyWith(
        status: SubscriptionStatus.cancelled,
        autoRenew: false,
        cancelledAt: DateTime.now(),
        cancellationReason: reason,
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .update(updatedSubscription.toMap());

      debugPrint('✅ Subscription cancelled: $subscriptionId');
    } catch (e) {
      debugPrint('❌ Error cancelling subscription: $e');
      rethrow;
    }
  }

  /// Reactivate cancelled subscription
  Future<void> reactivateSubscription(String subscriptionId) async {
    try {
      final doc = await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .get();

      if (!doc.exists) {
        throw Exception('Subscription not found');
      }

      final subscription = UserSubscription.fromMap(doc.data()!, doc.id);

      // Reactivate with payment provider
      if (subscription.provider == PaymentProvider.stripe &&
          subscription.stripeSubscriptionId != null) {
        await _stripeService.reactivateSubscription(
          subscription.stripeSubscriptionId!,
        );
      }

      // Update subscription status
      final updatedSubscription = subscription.copyWith(
        status: SubscriptionStatus.active,
        autoRenew: true,
        cancelledAt: null,
        cancellationReason: null,
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .update(updatedSubscription.toMap());

      debugPrint('✅ Subscription reactivated: $subscriptionId');
    } catch (e) {
      debugPrint('❌ Error reactivating subscription: $e');
      rethrow;
    }
  }

  /// Check and handle expired subscriptions
  Future<void> checkExpiredSubscriptions() async {
    try {
      final now = DateTime.now();
      final querySnapshot = await _firestore
          .collection('subscriptions')
          .where('status', whereIn: [
            SubscriptionStatus.trial.name,
            SubscriptionStatus.active.name,
          ])
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .get();

      for (final doc in querySnapshot.docs) {
        // Update to expired status
        await _firestore.collection('subscriptions').doc(doc.id).update({
          'status': SubscriptionStatus.expired.name,
          'updatedAt': Timestamp.fromDate(now),
        });

        debugPrint('✅ Subscription expired: ${doc.id}');
      }
    } catch (e) {
      debugPrint('❌ Error checking expired subscriptions: $e');
    }
  }

  /// Stream user's current subscription
  Stream<UserSubscription?> subscriptionStream(String userId) {
    return _firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      return UserSubscription.fromMap(doc.data(), doc.id);
    });
  }

  /// Get all subscription plans
  List<SubscriptionPlanConfig> getAllPlans() {
    return plans.values.toList()
      ..sort((a, b) => a.duration.months.compareTo(b.duration.months));
  }

  /// Get specific plan
  SubscriptionPlanConfig? getPlan(SubscriptionDuration duration) {
    return plans[duration];
  }

  /// Calculate proration for plan upgrade/downgrade
  Future<double> calculateProration({
    required UserSubscription currentSubscription,
    required SubscriptionDuration newDuration,
  }) async {
    try {
      if (currentSubscription.provider == PaymentProvider.stripe &&
          currentSubscription.stripeSubscriptionId != null) {
        final newPlan = plans[newDuration]!;

        final invoice = await _stripeService.getUpcomingInvoice(
          customerId: currentSubscription.stripeCustomerId!,
          subscriptionId: currentSubscription.stripeSubscriptionId!,
          newPriceId: newPlan.stripePriceId,
        );

        return (invoice['amount_due'] as int) / 100.0;
      }

      // Fallback: simple proration calculation
      final currentPlan = plans[currentSubscription.duration]!;
      final newPlan = plans[newDuration]!;

      final daysRemaining = currentSubscription.daysRemaining;
      final dailyRateOld =
          currentPlan.totalPrice / (currentSubscription.duration.months * 30);
      final dailyRateNew = newPlan.totalPrice / (newDuration.months * 30);

      final remainingValue = dailyRateOld * daysRemaining;
      final newValue = dailyRateNew * daysRemaining;

      return (newValue - remainingValue).abs();
    } catch (e) {
      debugPrint('❌ Error calculating proration: $e');
      return 0.0;
    }
  }

  /// Update subscription plan
  Future<void> updateSubscriptionPlan({
    required String subscriptionId,
    required SubscriptionDuration newDuration,
  }) async {
    try {
      final doc = await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .get();

      if (!doc.exists) {
        throw Exception('Subscription not found');
      }

      final subscription = UserSubscription.fromMap(doc.data()!, doc.id);
      final newPlan = plans[newDuration]!;

      // Update with payment provider
      if (subscription.provider == PaymentProvider.stripe &&
          subscription.stripeSubscriptionId != null) {
        await _stripeService.updateSubscription(
          subscriptionId: subscription.stripeSubscriptionId!,
          newPriceId: newPlan.stripePriceId,
        );
      }

      // Update subscription record
      final now = DateTime.now();
      final newEndDate = subscription.startDate.add(
        Duration(days: 30 * newDuration.months),
      );

      await _firestore.collection('subscriptions').doc(subscriptionId).update({
        'duration': newDuration.name,
        'endDate': Timestamp.fromDate(newEndDate),
        'updatedAt': Timestamp.fromDate(now),
      });

      debugPrint('✅ Subscription plan updated: $subscriptionId');
    } catch (e) {
      debugPrint('❌ Error updating subscription plan: $e');
      rethrow;
    }
  }

  /// Get subscription history for user
  Future<List<UserSubscription>> getSubscriptionHistory(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => UserSubscription.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('❌ Error getting subscription history: $e');
      return [];
    }
  }

  /// Get payment transactions for subscription
  Future<List<PaymentTransaction>> getPaymentTransactions(
      String subscriptionId) async {
    try {
      final querySnapshot = await _firestore
          .collection('payment_transactions')
          .where('subscriptionId', isEqualTo: subscriptionId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => PaymentTransaction.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('❌ Error getting payment transactions: $e');
      return [];
    }
  }
}

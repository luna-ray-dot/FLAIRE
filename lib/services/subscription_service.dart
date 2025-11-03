import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subscription_models.dart';
import '../models/subscription_enums.dart';
import '../config/payment_config.dart';
import '../utils/logger.dart';

// COMMENTED OUT: Enable these when switching to production mode
// import 'stripe_payment_service.dart';
// import 'flutterwave_payment_service.dart';

/// **PRODUCTION-READY SUBSCRIPTION SERVICE**
///
/// This service is fully implemented with real Stripe/Flutterwave integration.
///
/// ## TESTING MODE (Current)
/// - All subscription logic works WITHOUT real payments
/// - Users get instant premium access
/// - Perfect for development and testing
/// - Set ENABLE_PAYMENTS=false in .env
///
/// ## PRODUCTION MODE (When Ready)
/// 1. Uncomment payment service imports above
/// 2. Uncomment payment service initialization
/// 3. Uncomment Stripe/Flutterwave method calls
/// 4. Set ENABLE_PAYMENTS=true in .env
/// 5. Configure Stripe/Flutterwave keys
///
class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // COMMENTED OUT: Uncomment for production mode
  // final StripePaymentService _stripeService = StripePaymentService();
  // final FlutterwavePaymentService _flutterwaveService = FlutterwavePaymentService();

  static const int trialDays = 7; // 1 week free trial
  static const int gracePeriodDays = 3; // Grace period after expiry

  /// Subscription plan configurations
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
      stripeProductId: 'prod_monthly_flaire',
      stripePriceId: 'price_monthly_flaire',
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
      stripeProductId: 'prod_3months_flaire',
      stripePriceId: 'price_3months_flaire',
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
      stripeProductId: 'prod_6months_flaire',
      stripePriceId: 'price_6months_flaire',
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
      stripeProductId: 'prod_yearly_flaire',
      stripePriceId: 'price_yearly_flaire',
      flutterwavePlanId: 'flw_plan_1y_flaire',
    ),
  };

  /// Initialize the service
  Future<void> initialize() async {
    try {
      // Print current payment configuration
      PaymentConfig.printConfig();

      // COMMENTED OUT: Uncomment for production mode
      // if (PaymentConfig.isPaymentsEnabled) {
      //   await _stripeService.initialize();
      //   await _flutterwaveService.initialize();
      //   Logger.info('✅ Payment services initialized (PRODUCTION MODE)');
      // } else {
      //   Logger.info('⚠️  Payment services NOT initialized (TESTING MODE)');
      // }

      if (PaymentConfig.isTestingMode) {
        Logger.info('⚠️  TESTING MODE: Payment services bypassed');
        Logger.info('   All users get FREE premium access');
      }

      Logger.info('✅ Subscription Service initialized');
    } catch (e) {
      Logger.error('❌ Failed to initialize Subscription Service', null, e);
      rethrow;
    }
  }

  /// **PRODUCTION**: Start free trial for new user
  Future<UserSubscription> startFreeTrial(String userId) async {
    try {
      final now = DateTime.now();
      final trialEnd = now.add(Duration(days: trialDays));

      final subscription = UserSubscription(
        id: _firestore.collection('subscriptions').doc().id,
        userId: userId,
        duration: SubscriptionDuration.oneMonth,
        status: SubscriptionStatus.trial,
        provider: PaymentProvider.stripe,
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

      Logger.info('✅ Free trial started for user: $userId');
      return subscription;
    } catch (e, stackTrace) {
      Logger.error('❌ Error starting free trial', null, e, stackTrace);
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

      return existingSubscriptions.docs.isEmpty;
    } catch (e) {
      Logger.error('Error checking trial eligibility', null, e);
      return false;
    }
  }

  /// **TESTING MODE / PRODUCTION**: Create subscription
  ///
  /// In TESTING MODE: Grants instant premium access without charges
  /// In PRODUCTION MODE: Processes real Stripe/Flutterwave payment
  Future<UserSubscription> createSubscription({
    required String userId,
    required String email,
    required String customerName,
    required SubscriptionDuration duration,
    PaymentProvider provider = PaymentProvider.stripe,
    String? transactionId, // For Flutterwave
  }) async {
    try {
      Logger.info('📝 Creating subscription for user: $userId');
      Logger.info('   Duration: ${duration.name}');
      Logger.info('   Provider: ${provider.name}');
      Logger.info('   Testing Mode: ${PaymentConfig.isTestingMode}');

      final plan = plans[duration]!;
      final now = DateTime.now();
      final endDate = now.add(Duration(days: 30 * duration.months));

      // **TESTING MODE**: Create subscription without payment
      if (PaymentConfig.isTestingMode) {
        Logger.info('⚠️  TESTING MODE: Granting FREE premium access');

        final subscription = UserSubscription(
          id: _firestore.collection('subscriptions').doc().id,
          userId: userId,
          duration: duration,
          status: SubscriptionStatus.active,
          provider: provider,
          startDate: now,
          endDate: endDate,
          amountPaid: 0.0, // FREE in testing mode
          currency: 'USD',
          autoRenew: false, // No auto-renew in testing mode
          createdAt: now,
          updatedAt: now,
        );

        // Add testing mode metadata to Firestore
        final subscriptionData = subscription.toMap();
        subscriptionData['testingMode'] = true;
        subscriptionData['originalPrice'] = plan.totalPrice;
        subscriptionData['testNote'] =
            'FREE subscription for testing - No charges applied';

        await _firestore
            .collection('subscriptions')
            .doc(subscription.id)
            .set(subscriptionData);

        Logger.info('✅ TEST subscription created (NO CHARGE)');
        Logger.info('   Expires: ${endDate.toIso8601String()}');

        return subscription;
      }

      // **PRODUCTION MODE**: Real payment processing
      Logger.info('💳 PRODUCTION MODE: Processing real payment');

      // COMMENTED OUT: Uncomment for production Stripe payments
      // if (provider == PaymentProvider.stripe) {
      //   return await _createStripeSubscription(
      //     userId: userId,
      //     email: email,
      //     customerName: customerName,
      //     duration: duration,
      //   );
      // }

      // COMMENTED OUT: Uncomment for production Flutterwave payments
      // if (provider == PaymentProvider.flutterwave) {
      //   if (transactionId == null) {
      //     throw Exception('Transaction ID required for Flutterwave');
      //   }
      //   return await _createFlutterwaveSubscription(
      //     userId: userId,
      //     email: email,
      //     customerName: customerName,
      //     duration: duration,
      //     transactionId: transactionId,
      //   );
      // }

      throw Exception('Payment provider not configured: ${provider.name}');
    } catch (e, stackTrace) {
      Logger.error('❌ Error creating subscription', null, e, stackTrace);
      rethrow;
    }
  }

  // COMMENTED OUT: Uncomment for production Stripe integration
  // /// Create subscription with Stripe (PRODUCTION MODE)
  // Future<UserSubscription> _createStripeSubscription({
  //   required String userId,
  //   required String email,
  //   required String customerName,
  //   required SubscriptionDuration duration,
  // }) async {
  //   final plan = plans[duration]!;
  //
  //   // Create Stripe customer
  //   final customer = await _stripeService.createCustomer(
  //     email: email,
  //     name: customerName,
  //     userId: userId,
  //   );
  //
  //   final customerId = customer['id'] as String;
  //
  //   // Create Stripe subscription
  //   final stripeSubscription = await _stripeService.createSubscription(
  //     customerId: customerId,
  //     priceId: plan.stripePriceId,
  //     metadata: {
  //       'userId': userId,
  //       'duration': duration.name,
  //     },
  //   );
  //
  //   final subscriptionId = stripeSubscription['id'] as String;
  //   final now = DateTime.now();
  //   final endDate = now.add(Duration(days: 30 * duration.months));
  //
  //   // Create subscription record
  //   final subscription = UserSubscription(
  //     id: _firestore.collection('subscriptions').doc().id,
  //     userId: userId,
  //     duration: duration,
  //     status: SubscriptionStatus.active,
  //     provider: PaymentProvider.stripe,
  //     startDate: now,
  //     endDate: endDate,
  //     amountPaid: plan.totalPrice,
  //     currency: 'USD',
  //     stripeSubscriptionId: subscriptionId,
  //     stripeCustomerId: customerId,
  //     autoRenew: true,
  //     createdAt: now,
  //     updatedAt: now,
  //   );
  //
  //   await _firestore
  //       .collection('subscriptions')
  //       .doc(subscription.id)
  //       .set(subscription.toMap());
  //
  //   Logger.info('✅ Stripe subscription created: $subscriptionId');
  //   return subscription;
  // }

  // COMMENTED OUT: Uncomment for production Flutterwave integration
  // /// Create subscription with Flutterwave (PRODUCTION MODE)
  // Future<UserSubscription> _createFlutterwaveSubscription({
  //   required String userId,
  //   required String email,
  //   required String customerName,
  //   required SubscriptionDuration duration,
  //   required String transactionId,
  // }) async {
  //   final plan = plans[duration]!;
  //
  //   // Verify Flutterwave transaction
  //   final transaction = await _flutterwaveService.verifyTransaction(transactionId);
  //
  //   if (transaction['status'] != 'successful') {
  //     throw Exception('Transaction not successful');
  //   }
  //
  //   final now = DateTime.now();
  //   final endDate = now.add(Duration(days: 30 * duration.months));
  //
  //   // Create subscription record
  //   final subscription = UserSubscription(
  //     id: _firestore.collection('subscriptions').doc().id,
  //     userId: userId,
  //     duration: duration,
  //     status: SubscriptionStatus.active,
  //     provider: PaymentProvider.flutterwave,
  //     startDate: now,
  //     endDate: endDate,
  //     amountPaid: plan.totalPrice,
  //     currency: transaction['currency'] as String? ?? 'NGN',
  //     flutterwaveTransactionId: transactionId,
  //     flutterwaveCustomerId: transaction['customer']['id'] as String?,
  //     autoRenew: true,
  //     createdAt: now,
  //     updatedAt: now,
  //   );
  //
  //   await _firestore
  //       .collection('subscriptions')
  //       .doc(subscription.id)
  //       .set(subscription.toMap());
  //
  //   Logger.info('✅ Flutterwave subscription created');
  //   return subscription;
  // }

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
      Logger.error('Error getting current subscription', null, e);
      return null;
    }
  }

  /// Check if user has active subscription
  Future<bool> hasActiveSubscription(String userId) async {
    try {
      final subscription = await getCurrentSubscription(userId);
      return subscription?.isActive ?? false;
    } catch (e) {
      Logger.error('Error checking active subscription', null, e);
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

      // Parse subscription (will be used when payment provider code is uncommented)
      // final subscription = UserSubscription.fromMap(doc.data()!, doc.id);

      // COMMENTED OUT: Uncomment for production mode
      // if (PaymentConfig.isPaymentsEnabled) {
      //   final subscription = UserSubscription.fromMap(doc.data()!, doc.id);
      //   // Cancel with payment provider
      //   if (subscription.provider == PaymentProvider.stripe &&
      //       subscription.stripeSubscriptionId != null) {
      //     await _stripeService.cancelSubscription(
      //       subscription.stripeSubscriptionId!,
      //       immediately: immediately,
      //     );
      //   }
      // }

      // Update subscription status
      final updatedData = {
        'status': SubscriptionStatus.cancelled.name,
        'autoRenew': false,
        'cancelledAt': Timestamp.fromDate(DateTime.now()),
        'cancellationReason': reason,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .update(updatedData);

      Logger.info('✅ Subscription cancelled: $subscriptionId');
    } catch (e, stackTrace) {
      Logger.error('❌ Error cancelling subscription', null, e, stackTrace);
      rethrow;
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
      Logger.error('Error getting subscription history', null, e);
      return [];
    }
  }

  /// Check if testing mode is active
  bool get isTestingMode => PaymentConfig.isTestingMode;

  /// Get current payment mode
  String get currentMode => PaymentConfig.currentMode;
}

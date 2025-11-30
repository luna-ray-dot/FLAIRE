/// Subscription Tier Configuration
///
/// This file defines all subscription plans, pricing, features, and Stripe product IDs.
/// Use this as reference when setting up Stripe products and implementing payment flows.
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/subscription_enums.dart';

/// Subscription Tiers with Pricing and Features
class SubscriptionTiers {
  // ============================================================================
  // PRICING (USD)
  // ============================================================================

  /// Monthly subscription: $14.99/month (base price)
  static const double monthlyPrice = 14.99;

  /// 3-month subscription: $11.66/month (22% discount) - Total: $34.99
  static const double threeMonthPrice = 34.99;
  static const double threeMonthMonthlyEquivalent = 11.66;
  static const int threeMonthDiscount = 22;

  /// 6-month subscription: $9.99/month (33% discount) - Total: $59.99
  static const double sixMonthPrice = 59.99;
  static const double sixMonthMonthlyEquivalent = 9.99;
  static const int sixMonthDiscount = 33;

  /// 1-year subscription: $8.33/month (44% discount) - Total: $99.99
  static const double yearlyPrice = 99.99;
  static const double yearlyMonthlyEquivalent = 8.33;
  static const int yearlyDiscount = 44;

  // ============================================================================
  // FREE TRIAL
  // ============================================================================

  /// Free trial duration: 7 days
  static const int freeTrialDays = 7;

  /// Trial is ONE-TIME per user (never eligible again after expiration)
  static const bool trialIsRepeatable = false;

  // ============================================================================
  // STRIPE PRODUCT IDs (Loaded from environment)
  // ============================================================================
  // NOTE: These must be created in your Stripe Dashboard first
  // Go to: https://dashboard.stripe.com/products
  // Create a product named "FLAIRE Premium" with the following prices

  /// Stripe Product ID for FLAIRE Premium subscription
  /// Create at: https://dashboard.stripe.com/products
  static String get stripeProductId =>
      dotenv.env['STRIPE_PRODUCT_ID'] ?? 'prod_XXXXXXXXXXXXXXXX';

  /// Stripe Price ID for Monthly plan ($14.99/month)
  /// Recurring: Every 1 month
  static String get stripeMonthlyPriceId =>
      dotenv.env['STRIPE_MONTHLY_PRICE_ID'] ?? 'price_XXXXXXXXXXXXXXXX';

  /// Stripe Price ID for 3-Month plan ($34.99 total, billed every 3 months)
  /// Recurring: Every 3 months
  static String get stripeThreeMonthPriceId =>
      dotenv.env['STRIPE_3MONTH_PRICE_ID'] ?? 'price_XXXXXXXXXXXXXXXX';

  /// Stripe Price ID for 6-Month plan ($59.99 total, billed every 6 months)
  /// Recurring: Every 6 months
  static String get stripeSixMonthPriceId =>
      dotenv.env['STRIPE_6MONTH_PRICE_ID'] ?? 'price_XXXXXXXXXXXXXXXX';

  /// Stripe Price ID for 1-Year plan ($99.99 total, billed every 12 months)
  /// Recurring: Every 12 months
  static String get stripeYearlyPriceId =>
      dotenv.env['STRIPE_YEARLY_PRICE_ID'] ?? 'price_XXXXXXXXXXXXXXXX';

  // ============================================================================
  // FLUTTERWAVE PLAN IDs (Loaded from environment)
  // ============================================================================
  // NOTE: These must be created in your Flutterwave Dashboard first
  // Go to: https://dashboard.flutterwave.com/payment-plans

  /// Flutterwave Plan ID for Monthly plan
  static String get flutterwaveMonthlyPlanId =>
      dotenv.env['FLUTTERWAVE_MONTHLY_PLAN_ID'] ?? 'plan_XXXXXXXXXXXXXXXX';

  /// Flutterwave Plan ID for 3-Month plan
  static String get flutterwaveThreeMonthPlanId =>
      dotenv.env['FLUTTERWAVE_3MONTH_PLAN_ID'] ?? 'plan_XXXXXXXXXXXXXXXX';

  /// Flutterwave Plan ID for 6-Month plan
  static String get flutterwaveSixMonthPlanId =>
      dotenv.env['FLUTTERWAVE_6MONTH_PLAN_ID'] ?? 'plan_XXXXXXXXXXXXXXXX';

  /// Flutterwave Plan ID for 1-Year plan
  static String get flutterwaveYearlyPlanId =>
      dotenv.env['FLUTTERWAVE_YEARLY_PLAN_ID'] ?? 'plan_XXXXXXXXXXXXXXXX';

  // ============================================================================
  // FEATURES BY TIER
  // ============================================================================

  /// Free tier features (no subscription, expired trial)
  static const List<String> freeTierFeatures = [
    'Limited AI tutoring (10 questions/day)',
    'Basic flashcards',
    'Basic analytics',
    'Single study session',
  ];

  /// Premium tier features (all paid plans + active trial)
  static const List<String> premiumTierFeatures = [
    '✅ Unlimited AI tutoring',
    '✅ Advanced AI chatbot with memory',
    '✅ Advanced analytics & insights',
    '✅ Battle mode & gamification',
    '✅ Group study rooms',
    '✅ Unlimited flashcard sessions',
    '✅ Custom study plans',
    '✅ Offline mode',
    '✅ Performance tracking',
    '✅ Peer comparison analytics',
    '✅ Priority support',
    '✅ All premium content',
  ];

  // ============================================================================
  // TESTING MODE (DEVELOPMENT ONLY)
  // ============================================================================

  /// When PaymentConfig.isTestingMode is true (ENABLE_PAYMENTS=false):
  /// - All subscription purchases are FREE
  /// - No Stripe/Flutterwave API calls are made
  /// - Subscriptions are instantly created in Firestore with status=active
  /// - Users get full premium access without paying
  /// - Testing mode banner shows in UI
  ///
  /// This allows complete testing of subscription flows without charges.
  /// To enable production payments:
  /// 1. Set ENABLE_PAYMENTS=true in .env
  /// 2. Uncomment Stripe/Flutterwave service imports in subscription_service.dart
  /// 3. Uncomment payment API calls in _createStripeSubscription() and _createFlutterwaveSubscription()
  /// 4. Verify Stripe/Flutterwave configuration in payment_config.dart
  static const String testingModeNote = '''
🧪 TESTING MODE ENABLED
When ENABLE_PAYMENTS=false:
- All subscriptions are FREE
- No actual payments processed
- Full premium features unlocked
- Perfect for testing & development

To enable real payments:
1. Update .env: ENABLE_PAYMENTS=true
2. Uncomment payment code in subscription_service.dart
3. Test with Stripe test mode first
4. Deploy with production keys
''';

  // ============================================================================
  // SUBSCRIPTION PLAN HELPER METHODS
  // ============================================================================

  /// Get Stripe Price ID for a given billing cycle
  static String? getStripePriceId(SubscriptionDuration billingCycle) {
    switch (billingCycle) {
      case SubscriptionDuration.oneMonth:
        return stripeMonthlyPriceId;
      case SubscriptionDuration.threeMonths:
        return stripeThreeMonthPriceId;
      case SubscriptionDuration.sixMonths:
        return stripeSixMonthPriceId;
      case SubscriptionDuration.oneYear:
        return stripeYearlyPriceId;
    }
  }

  /// Get Flutterwave Plan ID for a given billing cycle
  static String? getFlutterwavePlanId(SubscriptionDuration billingCycle) {
    switch (billingCycle) {
      case SubscriptionDuration.oneMonth:
        return flutterwaveMonthlyPlanId;
      case SubscriptionDuration.threeMonths:
        return flutterwaveThreeMonthPlanId;
      case SubscriptionDuration.sixMonths:
        return flutterwaveSixMonthPlanId;
      case SubscriptionDuration.oneYear:
        return flutterwaveYearlyPlanId;
    }
  }

  /// Get total price for a billing cycle
  static double getTotalPrice(SubscriptionDuration billingCycle) {
    switch (billingCycle) {
      case SubscriptionDuration.oneMonth:
        return monthlyPrice;
      case SubscriptionDuration.threeMonths:
        return threeMonthPrice;
      case SubscriptionDuration.sixMonths:
        return sixMonthPrice;
      case SubscriptionDuration.oneYear:
        return yearlyPrice;
    }
  }

  /// Get monthly equivalent price for a billing cycle
  static double getMonthlyEquivalent(SubscriptionDuration billingCycle) {
    switch (billingCycle) {
      case SubscriptionDuration.oneMonth:
        return monthlyPrice;
      case SubscriptionDuration.threeMonths:
        return threeMonthMonthlyEquivalent;
      case SubscriptionDuration.sixMonths:
        return sixMonthMonthlyEquivalent;
      case SubscriptionDuration.oneYear:
        return yearlyMonthlyEquivalent;
    }
  }

  /// Get discount percentage for a billing cycle
  static int getDiscountPercentage(SubscriptionDuration billingCycle) {
    switch (billingCycle) {
      case SubscriptionDuration.oneMonth:
        return 0;
      case SubscriptionDuration.threeMonths:
        return threeMonthDiscount;
      case SubscriptionDuration.sixMonths:
        return sixMonthDiscount;
      case SubscriptionDuration.oneYear:
        return yearlyDiscount;
    }
  }

  /// Calculate savings vs monthly plan
  static double calculateSavings(SubscriptionDuration billingCycle,
      {required int months}) {
    final totalPrice = getTotalPrice(billingCycle);
    final monthlyCost = monthlyPrice * months;
    return monthlyCost - totalPrice;
  }

  /// Get plan display name
  static String getPlanName(SubscriptionDuration billingCycle) {
    switch (billingCycle) {
      case SubscriptionDuration.oneMonth:
        return 'Monthly Plan';
      case SubscriptionDuration.threeMonths:
        return '3-Month Plan';
      case SubscriptionDuration.sixMonths:
        return '6-Month Plan';
      case SubscriptionDuration.oneYear:
        return 'Annual Plan';
    }
  }

  /// Get recommended badge (for best value plan)
  static bool isRecommended(SubscriptionDuration billingCycle) {
    return billingCycle ==
        SubscriptionDuration.oneYear; // Annual plan is best value (44% off)
  }
}

// ============================================================================
// STRIPE SETUP GUIDE
// ============================================================================
/*
TO SET UP STRIPE PRODUCTS:

1. Go to Stripe Dashboard: https://dashboard.stripe.com/products
2. Click "Create product"
3. Enter product details:
   - Name: FLAIRE Premium
   - Description: Premium subscription with unlimited AI tutoring, advanced analytics, and all features
   - Upload product image (optional)

4. Create 4 prices for this product:
   
   A) Monthly Plan:
      - Price: $14.99
      - Billing period: Monthly
      - Recurring: Every 1 month
      - Copy the Price ID (starts with price_) to stripeMonthlyPriceId
   
   B) 3-Month Plan:
      - Price: $34.99
      - Billing period: Custom
      - Recurring: Every 3 months
      - Copy the Price ID to stripeThreeMonthPriceId
   
   C) 6-Month Plan:
      - Price: $59.99
      - Billing period: Custom
      - Recurring: Every 6 months
      - Copy the Price ID to stripeSixMonthPriceId
   
   D) Annual Plan:
      - Price: $99.99
      - Billing period: Yearly
      - Recurring: Every 12 months
      - Copy the Price ID to stripeYearlyPriceId

5. Copy the Product ID (starts with prod_) to stripeProductId

6. Set up webhooks (required for subscription status updates):
   - Go to: https://dashboard.stripe.com/webhooks
   - Add endpoint: https://your-domain.com/api/stripe-webhook
   - Select events:
     * customer.subscription.created
     * customer.subscription.updated
     * customer.subscription.deleted
     * invoice.payment_succeeded
     * invoice.payment_failed
   - Copy webhook signing secret to .env as STRIPE_WEBHOOK_SECRET

7. Test in Stripe Test Mode first:
   - Use test card: 4242 4242 4242 4242 (any future expiry, any CVC)
   - Verify subscription creation in Stripe Dashboard
   - Verify subscription status in your Firestore

8. When ready for production:
   - Toggle "View test data" OFF in Stripe Dashboard
   - Use production API keys in .env
   - Set ENABLE_PAYMENTS=true
*/

// ============================================================================
// FLUTTERWAVE SETUP GUIDE (Alternative/Additional Payment Provider)
// ============================================================================
/*
TO SET UP FLUTTERWAVE PAYMENT PLANS:

1. Go to Flutterwave Dashboard: https://dashboard.flutterwave.com/payment-plans
2. Click "Create Payment Plan"
3. Create 4 plans:
   
   A) Monthly Plan:
      - Plan Name: FLAIRE Premium - Monthly
      - Amount: $14.99 USD
      - Interval: Monthly
      - Copy Plan ID to flutterwaveMonthlyPlanId
   
   B) 3-Month Plan:
      - Plan Name: FLAIRE Premium - 3 Months
      - Amount: $34.99 USD
      - Interval: Quarterly
      - Copy Plan ID to flutterwaveThreeMonthPlanId
   
   C) 6-Month Plan:
      - Plan Name: FLAIRE Premium - 6 Months
      - Amount: $59.99 USD
      - Interval: Bi-annually
      - Copy Plan ID to flutterwaveSixMonthPlanId
   
   D) Annual Plan:
      - Plan Name: FLAIRE Premium - Annual
      - Amount: $99.99 USD
      - Interval: Yearly
      - Copy Plan ID to flutterwaveYearlyPlanId

4. Set up webhooks:
   - Go to: https://dashboard.flutterwave.com/settings/webhooks
   - Add webhook URL: https://your-domain.com/api/flutterwave-webhook
   - Copy webhook secret hash to .env as FLUTTERWAVE_WEBHOOK_SECRET

5. Test with test mode keys first, then switch to live keys for production
*/

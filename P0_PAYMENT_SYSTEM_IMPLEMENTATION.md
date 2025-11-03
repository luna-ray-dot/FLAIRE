# P0 Payment System - Complete Implementation Guide

## 📋 Overview

This document describes the complete implementation of FLAIRE's production-ready payment and subscription system. The system is designed with **TESTING MODE** built-in, allowing complete testing of all subscription flows **without incurring any charges**.

### Key Features

✅ **Dual-Mode Architecture**: Testing mode (FREE) vs Production mode (real payments)  
✅ **Multiple Payment Providers**: Stripe (primary) + Flutterwave (alternative)  
✅ **Flexible Plans**: Monthly, 3-month, 6-month, and annual subscriptions  
✅ **Free Trial**: 7-day trial for new users (one-time only)  
✅ **Visual Indicators**: Clear testing mode banners in UI  
✅ **Production-Ready**: Complete payment code ready to uncomment  

---

## 🧪 Testing Mode (Default)

### What is Testing Mode?

Testing mode allows you to **test the complete subscription system without paying anything**. When enabled:

- ✅ All subscription purchases are **FREE**
- ✅ No Stripe/Flutterwave API calls are made
- ✅ Subscriptions are instantly created in Firestore
- ✅ Users get **full premium access** immediately
- ✅ Testing mode banner shows in UI (orange gradient)
- ✅ Perfect for development and QA testing

### How to Enable Testing Mode

Testing mode is **ENABLED BY DEFAULT**. The system checks the `ENABLE_PAYMENTS` environment variable:

```bash
# .env file
ENABLE_PAYMENTS=false  # Testing mode (default) - NO CHARGES
```

### Testing Mode Files

All payment-related files are configured for testing mode:

1. **`lib/config/payment_config.dart`**
   - Reads `ENABLE_PAYMENTS` from `.env`
   - Exposes `PaymentConfig.isTestingMode` flag
   - Provides `printConfig()` debug method

2. **`lib/services/subscription_service.dart`**
   - `createSubscription()` method has dual-mode logic
   - Testing mode: Creates FREE subscription in Firestore only
   - Production mode: Commented Stripe/Flutterwave calls ready to uncomment

3. **UI Components with Testing Banners**
   - `lib/screens/pricing_page.dart` - Orange "TESTING MODE" banner
   - `lib/screens/dashboard/dashboard_screen.dart` - Dashboard testing indicator
   - Success dialogs show "🧪 Testing Mode: FREE Premium Access"

### Testing the Subscription Flow

1. **Start the app**:
   ```bash
   flutter run
   ```

2. **Verify testing mode**:
   - Look for orange "🧪 TESTING MODE" banner on pricing page
   - Banner shows: "No payments required • Free premium access for testing"

3. **Test subscription purchase**:
   - Navigate to Pricing Page
   - Select any plan (Monthly, 3-month, 6-month, Annual)
   - Click "Subscribe with Stripe" or "Subscribe with Flutterwave"
   - **Result**: Instant subscription created, NO payment charged

4. **Verify premium access**:
   - Check Dashboard for premium features
   - All AI tutoring, analytics, battles should be unlocked
   - Subscription status: `active` in Firestore

5. **Test free trial**:
   - New users automatically get 7-day trial
   - Trial grants full premium access
   - After trial expires, user can purchase subscription

### What Happens in Testing Mode?

When `ENABLE_PAYMENTS=false`, the `createSubscription()` method:

```dart
if (PaymentConfig.isTestingMode) {
  // TESTING MODE: Create FREE subscription without payment
  final subscription = UserSubscription(
    // ... subscription details
    amountPaid: 0.0,  // FREE
    status: SubscriptionStatus.active,
    // ... metadata includes testingMode: true
  );
  
  await FirebaseFirestore.instance
    .collection('users')
    .doc(userId)
    .collection('subscriptions')
    .add({
      ...subscriptionData,
      'testingMode': true,
      'testNote': 'FREE subscription for testing',
    });
    
  return subscription; // NO Stripe/Flutterwave calls
}
```

**Key Points:**
- Subscription created directly in Firestore
- `amountPaid: 0.0` (FREE)
- `testingMode: true` in metadata
- No payment provider API calls
- Status immediately set to `active`

---

## 🚀 Production Mode Setup

### When to Enable Production Mode?

Enable production mode when you're ready to:
- Accept real payments from users
- Process subscriptions through Stripe/Flutterwave
- Deploy to production environment
- Charge users for premium access

### Step-by-Step Production Switch

#### 1. Set Up Stripe Products (Required)

Before enabling payments, create products in Stripe Dashboard:

**A. Create Product:**
1. Go to [Stripe Dashboard > Products](https://dashboard.stripe.com/products)
2. Click "Create product"
3. Enter:
   - Name: `FLAIRE Premium`
   - Description: `Premium subscription with unlimited AI tutoring, advanced analytics, and all features`
4. Copy the **Product ID** (starts with `prod_`)

**B. Create 4 Prices:**

Create these prices for the product:

| Plan | Price | Billing Period | Stripe Price ID |
|------|-------|----------------|-----------------|
| Monthly | $14.99 | Every 1 month | `price_XXXXXX` (copy this) |
| 3-Month | $34.99 | Every 3 months | `price_XXXXXX` (copy this) |
| 6-Month | $59.99 | Every 6 months | `price_XXXXXX` (copy this) |
| Annual | $99.99 | Every 12 months | `price_XXXXXX` (copy this) |

**C. Update Subscription Tiers Configuration:**

Edit `lib/config/subscription_tiers.dart`:

```dart
// Replace these with your actual Stripe IDs
static const String stripeProductId = 'prod_XXXXXXXXXXXXXXXX'; // Your Product ID
static const String stripeMonthlyPriceId = 'price_XXXXXXXXXXXXXXXX'; // Monthly Price ID
static const String stripeThreeMonthPriceId = 'price_XXXXXXXXXXXXXXXX'; // 3-Month Price ID
static const String stripeSixMonthPriceId = 'price_XXXXXXXXXXXXXXXX'; // 6-Month Price ID
static const String stripeYearlyPriceId = 'price_XXXXXXXXXXXXXXXX'; // Annual Price ID
```

**D. Set Up Webhooks:**

1. Go to [Stripe Dashboard > Webhooks](https://dashboard.stripe.com/webhooks)
2. Click "Add endpoint"
3. Enter webhook URL: `https://your-domain.com/api/stripe-webhook`
4. Select events:
   - ✅ `customer.subscription.created`
   - ✅ `customer.subscription.updated`
   - ✅ `customer.subscription.deleted`
   - ✅ `invoice.payment_succeeded`
   - ✅ `invoice.payment_failed`
5. Copy the **Webhook signing secret** (starts with `whsec_`)

#### 2. Update Environment Variables

Edit `.env` file:

```bash
# ============================================================================
# PAYMENT SYSTEM CONFIGURATION
# ============================================================================

# ENABLE_PAYMENTS: Controls testing vs production mode
# - false (default): Testing mode - NO CHARGES, instant premium access
# - true: Production mode - REAL PAYMENTS via Stripe/Flutterwave
ENABLE_PAYMENTS=true  # ⚠️ CHANGED TO TRUE FOR PRODUCTION

# ============================================================================
# STRIPE CONFIGURATION (Primary Payment Provider)
# ============================================================================

# Stripe Publishable Key (safe to expose in client-side code)
# Test mode: pk_test_xxxxx
# Production: pk_live_xxxxx
STRIPE_PUBLISHABLE_KEY=pk_live_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  # Your LIVE publishable key

# Stripe Secret Key (KEEP SECRET - server-side only)
# Test mode: sk_test_xxxxx
# Production: sk_live_xxxxx
STRIPE_SECRET_KEY=sk_live_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  # Your LIVE secret key

# Stripe Webhook Secret (for verifying webhook signatures)
# Obtained from: https://dashboard.stripe.com/webhooks
STRIPE_WEBHOOK_SECRET=whsec_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  # Your webhook secret

# ============================================================================
# FLUTTERWAVE CONFIGURATION (Alternative Payment Provider)
# ============================================================================

# Flutterwave Public Key
FLUTTERWAVE_PUBLIC_KEY=FLWPUBK-XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX-X

# Flutterwave Secret Key (KEEP SECRET)
FLUTTERWAVE_SECRET_KEY=FLWSECK-XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX-X

# Flutterwave Encryption Key (for securing payment data)
FLUTTERWAVE_ENCRYPTION_KEY=FLWSECK_TESTXXXXXXXXXXXXXXXX

# Flutterwave Webhook Secret Hash (for verifying webhooks)
FLUTTERWAVE_WEBHOOK_SECRET=your_webhook_secret_hash
```

#### 3. Uncomment Payment Service Imports

Edit `lib/services/subscription_service.dart`:

Find this at the top of the file:

```dart
// COMMENTED OUT: Uncomment for production mode
// import 'package:stripe_sdk/stripe_sdk.dart';
// import '../services/stripe_service.dart';
// import '../services/flutterwave_service.dart';
```

**Change to:**

```dart
// PRODUCTION MODE: Payment service imports
import 'package:stripe_sdk/stripe_sdk.dart';
import '../services/stripe_service.dart';
import '../services/flutterwave_service.dart';
```

#### 4. Uncomment Payment API Calls

In `lib/services/subscription_service.dart`, find `createSubscription()` method:

**A. Find this section (around line 225):**

```dart
// COMMENTED OUT: Uncomment for production mode
// if (PaymentConfig.isPaymentsEnabled) {
//   if (provider == PaymentProvider.stripe) {
//     final stripeSubscription = await _createStripeSubscription(
//       userId: userId,
//       plan: plan,
//       userEmail: userEmail,
//     );
//     subscription = subscription.copyWith(
//       stripeSubscriptionId: stripeSubscription['id'],
//       stripeCustomerId: stripeSubscription['customerId'],
//     );
//   } else if (provider == PaymentProvider.flutterwave) {
//     // Similar Flutterwave code...
//   }
// }
```

**Change to (uncomment the block):**

```dart
// PRODUCTION MODE: Create subscription with payment provider
if (PaymentConfig.isPaymentsEnabled) {
  if (provider == PaymentProvider.stripe) {
    final stripeSubscription = await _createStripeSubscription(
      userId: userId,
      plan: plan,
      userEmail: userEmail,
    );
    subscription = subscription.copyWith(
      stripeSubscriptionId: stripeSubscription['id'],
      stripeCustomerId: stripeSubscription['customerId'],
    );
  } else if (provider == PaymentProvider.flutterwave) {
    final flutterwaveSubscription = await _createFlutterwaveSubscription(
      userId: userId,
      plan: plan,
      userEmail: userEmail,
    );
    subscription = subscription.copyWith(
      flutterwaveSubscriptionId: flutterwaveSubscription['id'],
      flutterwaveCustomerId: flutterwaveSubscription['customerId'],
    );
  }
}
```

**B. Find the `_createStripeSubscription()` method (around line 300):**

```dart
// COMMENTED OUT: Uncomment for production mode
// Future<Map<String, dynamic>> _createStripeSubscription(...) async {
//   // Full Stripe subscription creation code
// }
```

**Uncomment the entire method:**

```dart
Future<Map<String, dynamic>> _createStripeSubscription({
  required String userId,
  required SubscriptionPlan plan,
  required String userEmail,
}) async {
  try {
    // Initialize Stripe service
    final stripeService = StripeService();
    
    // Get Stripe Price ID from subscription tiers
    final priceId = SubscriptionTiers.getStripePriceId(plan.billingCycle);
    if (priceId == null) {
      throw Exception('No Stripe price ID found for ${plan.billingCycle}');
    }
    
    // Create or get customer
    final customerId = await stripeService.createCustomer(
      email: userEmail,
      metadata: {'userId': userId},
    );
    
    // Create subscription
    final subscription = await stripeService.createSubscription(
      customerId: customerId,
      priceId: priceId,
      metadata: {
        'userId': userId,
        'planName': plan.name,
        'billingCycle': plan.billingCycle.name,
      },
    );
    
    return {
      'id': subscription['id'],
      'customerId': customerId,
      'status': subscription['status'],
    };
  } catch (e) {
    logger.error('Failed to create Stripe subscription: $e');
    rethrow;
  }
}
```

**C. Do the same for `_createFlutterwaveSubscription()` method**

#### 5. Test with Stripe Test Mode FIRST

Before going live, test with Stripe test mode:

```bash
# .env - Use TEST keys first
ENABLE_PAYMENTS=true  # Enable payments
STRIPE_PUBLISHABLE_KEY=pk_test_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  # Test key
STRIPE_SECRET_KEY=sk_test_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  # Test key
```

**Test with Stripe test cards:**
- Success: `4242 4242 4242 4242` (any future expiry, any CVC)
- Decline: `4000 0000 0000 0002`
- Requires authentication: `4000 0025 0000 3155`

**Verify:**
1. Subscription created in Stripe Dashboard (test mode)
2. Subscription record in Firestore with `stripeSubscriptionId`
3. Payment transaction record created
4. User granted premium access
5. Testing mode banner **removed** from UI

#### 6. Deploy to Production

Once testing is successful:

1. **Switch to production keys in `.env`:**
   ```bash
   STRIPE_PUBLISHABLE_KEY=pk_live_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
   STRIPE_SECRET_KEY=sk_live_XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
   ```

2. **Deploy backend webhook handler** (if using cloud functions)

3. **Verify webhook endpoint** is accessible and returning 200 OK

4. **Monitor Stripe Dashboard** for incoming subscriptions

5. **Test with a real card** (small amount) to verify end-to-end flow

---

## 💰 Subscription Plans & Pricing

### Pricing Structure

| Plan | Price | Billing Cycle | Monthly Equivalent | Discount |
|------|-------|---------------|-------------------|----------|
| **Monthly** | $14.99 | Every 1 month | $14.99/month | 0% |
| **3-Month** | $34.99 | Every 3 months | $11.66/month | **22% OFF** |
| **6-Month** | $59.99 | Every 6 months | $9.99/month | **33% OFF** |
| **Annual** | $99.99 | Every 12 months | $8.33/month | **44% OFF** 🏆 |

### Recommended Plan

The **Annual Plan** offers the best value:
- Save **$80/year** vs monthly billing
- **44% discount** (highest savings)
- Only $8.33/month
- Marked as "RECOMMENDED" in UI

### Free Trial

- **Duration**: 7 days
- **Eligibility**: First-time users only (one-time per user)
- **Features**: Full premium access during trial
- **Auto-start**: Trial automatically starts after onboarding
- **Renewal**: User must subscribe after trial ends (no auto-charge)

---

## 🗂️ File Structure

### Core Configuration

```
lib/config/
├── payment_config.dart           # Central payment configuration
│   ├── PaymentConfig class
│   ├── isPaymentsEnabled (reads ENABLE_PAYMENTS from .env)
│   ├── isTestingMode (inverse of isPaymentsEnabled)
│   ├── Stripe configuration getters
│   ├── Flutterwave configuration getters
│   └── printConfig() debug method
│
└── subscription_tiers.dart       # Subscription plans & pricing
    ├── Pricing constants
    ├── Stripe Product/Price IDs
    ├── Flutterwave Plan IDs
    ├── Feature lists (free vs premium)
    ├── Helper methods (getPlanName, getDiscountPercentage, etc.)
    └── Setup guides (Stripe & Flutterwave)
```

### Services

```
lib/services/
└── subscription_service.dart     # Main subscription management service
    ├── initialize() - Set up payment providers
    ├── createSubscription() - Dual-mode subscription creation
    │   ├── Testing mode: Creates FREE subscription in Firestore
    │   └── Production mode: Calls Stripe/Flutterwave APIs
    ├── startFreeTrial() - 7-day trial creation
    ├── isEligibleForTrial() - Check trial eligibility
    ├── getCurrentSubscription() - Get active subscription
    ├── hasActiveSubscription() - Check subscription status
    ├── cancelSubscription() - Cancel subscription
    ├── subscriptionStream() - Real-time subscription updates
    ├── getAllPlans() - Get available subscription plans
    └── getSubscriptionHistory() - User's subscription history
```

### UI Components

```
lib/screens/
├── pricing_page.dart              # Subscription purchase page
│   ├── _buildTestingModeBanner() - Orange testing mode banner
│   ├── _handleStripeSubscription() - Subscription purchase flow
│   ├── Success dialog with testing/production mode message
│   └── Plan cards with pricing & features
│
└── dashboard/dashboard_screen.dart  # Main dashboard
    ├── Testing mode banner (orange gradient)
    ├── Trial warning banner (if applicable)
    └── Premium feature access
```

### Environment Configuration

```
.env.example                       # Template for environment variables
.env                              # Actual environment variables (git-ignored)
```

---

## 🔐 Security Best Practices

### API Keys

1. **Never commit API keys** to version control
   - Add `.env` to `.gitignore`
   - Use `.env.example` as template

2. **Use environment-specific keys**
   - Development: Test mode keys
   - Staging: Test mode keys
   - Production: Live mode keys

3. **Rotate keys regularly**
   - Stripe Dashboard > API keys > Roll keys
   - Update `.env` and redeploy

### Webhook Security

1. **Verify webhook signatures**
   ```dart
   final signature = request.headers['stripe-signature'];
   final event = Stripe.constructEvent(
     payload: request.body,
     signature: signature,
     secret: STRIPE_WEBHOOK_SECRET,
   );
   ```

2. **Use HTTPS only** for webhook endpoints

3. **Implement idempotency** to prevent duplicate processing

### User Data

1. **Never store credit card details** - Let Stripe handle this
2. **Hash sensitive data** in Firestore
3. **Use Firestore Security Rules** to protect subscription data:

```javascript
// firestore.rules
match /users/{userId}/subscriptions/{subscriptionId} {
  allow read, write: if request.auth.uid == userId;
}
```

---

## 📊 Firestore Schema

### Users Collection

```
users/{userId}/subscriptions/{subscriptionId}
```

**Subscription Document:**

```json
{
  "id": "sub_123456",
  "userId": "user_abc123",
  "plan": {
    "id": "annual_plan",
    "name": "Annual Plan",
    "billingCycle": "yearly",
    "price": 99.99,
    "totalPrice": 99.99,
    "currency": "USD"
  },
  "provider": "stripe",
  "status": "active",
  "startDate": "2025-01-15T10:30:00Z",
  "endDate": "2026-01-15T10:30:00Z",
  "currentPeriodStart": "2025-01-15T10:30:00Z",
  "currentPeriodEnd": "2026-01-15T10:30:00Z",
  "autoRenew": true,
  "amountPaid": 99.99,
  "currency": "USD",
  "paymentMethod": "card_ending_4242",
  "stripeSubscriptionId": "sub_stripe_123",
  "stripeCustomerId": "cus_stripe_456",
  "createdAt": "2025-01-15T10:30:00Z",
  "updatedAt": "2025-01-15T10:30:00Z",
  
  // TESTING MODE ONLY (when ENABLE_PAYMENTS=false)
  "testingMode": true,
  "testNote": "FREE subscription for testing"
}
```

### Payment Transactions Collection

```
users/{userId}/payment_transactions/{transactionId}
```

**Transaction Document:**

```json
{
  "id": "txn_123456",
  "userId": "user_abc123",
  "subscriptionId": "sub_123456",
  "provider": "stripe",
  "amount": 99.99,
  "currency": "USD",
  "status": "succeeded",
  "stripePaymentIntentId": "pi_stripe_789",
  "createdAt": "2025-01-15T10:30:00Z",
  "metadata": {
    "planName": "Annual Plan",
    "billingCycle": "yearly"
  }
}
```

---

## 🧪 Testing Checklist

### Testing Mode Verification

- [ ] `.env` has `ENABLE_PAYMENTS=false`
- [ ] Orange testing mode banner shows on pricing page
- [ ] Orange testing mode banner shows on dashboard
- [ ] Selecting any plan creates subscription instantly (no payment)
- [ ] Subscription has `testingMode: true` in Firestore
- [ ] `amountPaid: 0.0` in subscription document
- [ ] User gets premium access immediately
- [ ] Success dialog shows "🧪 Testing Mode: FREE Premium Access"
- [ ] No Stripe/Flutterwave API calls logged

### Free Trial Testing

- [ ] New user automatically gets 7-day trial after onboarding
- [ ] Trial subscription created in Firestore
- [ ] Trial grants full premium access
- [ ] Trial expiration date calculated correctly
- [ ] User can only get ONE trial (never eligible again)
- [ ] Trial warning banner shows when close to expiration
- [ ] Subscription required dialog shows after trial expires

### Production Mode Testing (Stripe Test Mode)

- [ ] `.env` has `ENABLE_PAYMENTS=true`
- [ ] Stripe test keys configured
- [ ] Testing mode banner **removed** from UI
- [ ] Stripe payment form displays correctly
- [ ] Test card `4242 4242 4242 4242` processes successfully
- [ ] Subscription created in Stripe Dashboard (test mode)
- [ ] Subscription created in Firestore with `stripeSubscriptionId`
- [ ] Payment transaction record created
- [ ] User granted premium access after payment
- [ ] Webhook received and processed correctly
- [ ] Subscription status updates in real-time

### Edge Cases

- [ ] Existing subscriber can upgrade/downgrade plan
- [ ] User can cancel subscription (status changes to `cancelled`)
- [ ] Cancelled subscription expires at period end
- [ ] Payment failure handled gracefully (retry logic)
- [ ] Network error handled (retry mechanism)
- [ ] Duplicate subscription prevented (already has active subscription)
- [ ] Trial eligibility checked correctly (can't get trial twice)

---

## 🚨 Troubleshooting

### Common Issues

#### 1. "Testing mode banner not showing"

**Solution:**
- Check `.env` file exists in project root
- Verify `ENABLE_PAYMENTS=false` in `.env`
- Restart app after changing `.env`
- Run `PaymentConfig.printConfig()` to verify configuration

#### 2. "Subscription not created in Firestore"

**Solution:**
- Check Firestore Security Rules allow write
- Verify user is authenticated
- Check Firebase console for errors
- Review app logs for exceptions

#### 3. "Stripe API error: No such price"

**Solution:**
- Verify Stripe Price IDs in `subscription_tiers.dart`
- Check you're using correct environment keys (test vs live)
- Ensure prices are created in Stripe Dashboard
- Price IDs must match exactly (case-sensitive)

#### 4. "Webhook not receiving events"

**Solution:**
- Verify webhook URL is publicly accessible (HTTPS)
- Check webhook secret matches `.env` value
- Ensure webhook endpoint returns 200 OK
- Review Stripe Dashboard > Webhooks > Events log
- Test webhook with Stripe CLI: `stripe listen --forward-to localhost:3000/webhook`

#### 5. "Payment succeeded but subscription not activated"

**Solution:**
- Check webhook handler is processing `invoice.payment_succeeded` event
- Verify Firestore update logic in webhook handler
- Review webhook logs for errors
- Ensure subscription ID matches between Stripe and Firestore

---

## 📈 Monitoring & Analytics

### Key Metrics to Track

1. **Subscription Metrics:**
   - New subscriptions per day
   - Active subscriptions count
   - Churn rate (cancellations)
   - Revenue per plan (monthly, annual, etc.)
   - Average subscription value

2. **Trial Metrics:**
   - Trial start rate
   - Trial-to-paid conversion rate
   - Trial expiration actions (subscribe vs churn)

3. **Payment Metrics:**
   - Payment success rate
   - Payment failure reasons
   - Failed payment recovery rate

4. **User Metrics:**
   - Premium vs free user ratio
   - Feature usage by subscription tier
   - User retention by plan type

### Monitoring Tools

- **Stripe Dashboard**: Real-time subscription and payment data
- **Firebase Analytics**: User behavior and conversion tracking
- **Firestore Console**: Subscription document monitoring
- **Crashlytics**: Error tracking and crash reports

---

## 🎯 Production Deployment Checklist

Before deploying to production:

### Pre-Deployment

- [ ] All Stripe products and prices created
- [ ] Stripe webhook configured and tested
- [ ] `.env` updated with production keys
- [ ] `ENABLE_PAYMENTS=true` in production `.env`
- [ ] Payment service imports uncommented
- [ ] Payment API calls uncommented
- [ ] Testing mode banners removed (automatic when ENABLE_PAYMENTS=true)
- [ ] Firestore Security Rules reviewed
- [ ] Stripe test mode transactions successful
- [ ] Free trial flow tested
- [ ] Subscription upgrade/downgrade tested
- [ ] Cancellation flow tested

### Deployment

- [ ] Deploy backend webhook handler
- [ ] Deploy Flutter app to stores
- [ ] Verify webhook endpoint is reachable
- [ ] Test end-to-end with real (small amount) transaction
- [ ] Monitor Stripe Dashboard for incoming events
- [ ] Monitor Firestore for subscription creation
- [ ] Monitor error logs for any issues

### Post-Deployment

- [ ] Set up monitoring alerts (payment failures, etc.)
- [ ] Document rollback procedure
- [ ] Train support team on subscription management
- [ ] Create user documentation for subscription features
- [ ] Set up regular Stripe reconciliation process

---

## 📚 Additional Resources

- **Stripe Documentation**: https://stripe.com/docs
- **Flutterwave Documentation**: https://developer.flutterwave.com
- **Flutter Stripe Package**: https://pub.dev/packages/stripe_sdk
- **Firebase Firestore**: https://firebase.google.com/docs/firestore
- **Subscription Tiers Reference**: `lib/config/subscription_tiers.dart`

---

## 🆘 Support

For issues or questions:

1. Check this documentation first
2. Review `lib/config/subscription_tiers.dart` for Stripe setup guide
3. Check Stripe Dashboard logs
4. Review Firestore Security Rules
5. Contact development team

---

**Last Updated**: January 2025  
**Version**: 1.0.0  
**Status**: Production Ready ✅

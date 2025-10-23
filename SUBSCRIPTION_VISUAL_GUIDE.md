# 🎨 SUBSCRIPTION SYSTEM - VISUAL OVERVIEW

## 📱 Pricing Page UI Preview

```
╔════════════════════════════════════════════════════════════╗
║                      FLAIRE SUBSCRIPTION                    ║
╠════════════════════════════════════════════════════════════╣
║                                                            ║
║  ✨ PREMIUM                                                ║
║                                                            ║
║  Unlock Your Full                                          ║
║  Learning Potential                                        ║
║                                                            ║
║  Choose the perfect plan for your educational journey      ║
║                                                            ║
║  ┌──────────────────────────────────────────────────────┐ ║
║  │  🎉  7-Day Free Trial                                │ ║
║  │     Experience all premium features risk-free!        │ ║
║  └──────────────────────────────────────────────────────┘ ║
║                                                            ║
║  ┌──────────────────┬──────────────────┐                  ║
║  │   💳 Stripe      │  🏦 Flutterwave  │                  ║
║  └──────────────────┴──────────────────┘                  ║
║                                                            ║
║  ┌────────────────────────────────────────────┐           ║
║  │  1 Month                      │  $9.99     │           ║
║  │  Standard Price               │  /1 month  │           ║
║  │                                            │           ║
║  │  ✓ Unlimited AI study sessions            │           ║
║  │  ✓ Advanced analytics                     │           ║
║  │  ✓ Priority support                       │           ║
║  │  ✓ All premium features                   │           ║
║  │                                            │           ║
║  │  [       Start Free Trial        ]        │           ║
║  └────────────────────────────────────────────┘           ║
║                                                            ║
║  ┌────────────────────────────────────────────┐           ║
║  │  ⭐ MOST POPULAR                           │           ║
║  ├────────────────────────────────────────────┤           ║
║  │  3 Months          -17%       │  $24.99    │           ║
║  │  Save 17%                     │  /3 months │           ║
║  │  $29.97 without discount                   │           ║
║  │                                            │           ║
║  │  ✓ Everything in 1 Month plan              │           ║
║  │  ✓ Save 17% on subscription                │           ║
║  │  ✓ Extended study streaks                  │           ║
║  │  ✓ Quarterly progress reports              │           ║
║  │                                            │           ║
║  │  [       Start Free Trial        ]        │           ║
║  └────────────────────────────────────────────┘           ║
║                                                            ║
║  ┌────────────────────────────────────────────┐           ║
║  │  6 Months          -25%       │  $44.99    │           ║
║  │  Save 25%                     │  /6 months │           ║
║  │  $59.94 without discount                   │           ║
║  │                                            │           ║
║  │  ✓ Everything in 3 Months plan             │           ║
║  │  ✓ Save 25% on subscription                │           ║
║  │  ✓ Semi-annual learning insights           │           ║
║  │  ✓ Personalized study roadmaps             │           ║
║  │                                            │           ║
║  │  [       Start Free Trial        ]        │           ║
║  └────────────────────────────────────────────┘           ║
║                                                            ║
║  ┌────────────────────────────────────────────┐           ║
║  │  1 Year            -33%       │  $79.99    │           ║
║  │  Save 33%                     │  /12 months│           ║
║  │  $119.88 without discount                  │           ║
║  │                                            │           ║
║  │  ✓ Everything in 6 Months plan             │           ║
║  │  ✓ Save 33% on subscription                │           ║
║  │  ✓ Annual excellence awards                │           ║
║  │  ✓ Exclusive learning materials            │           ║
║  │  ✓ One-on-one coaching sessions            │           ║
║  │                                            │           ║
║  │  [       Start Free Trial        ]        │           ║
║  └────────────────────────────────────────────┘           ║
║                                                            ║
║  ┌────────────────────────────────────────────┐           ║
║  │  All Plans Include                         │           ║
║  │  ────────────────────────────────────      │           ║
║  │  🧠 AI-Powered Study Assistant             │           ║
║  │  📊 Advanced Learning Analytics            │           ║
║  │  💬 24/7 Priority Support                  │           ║
║  │  ☁️  Cross-Device Sync                     │           ║
║  │  🔒 Secure & Private                       │           ║
║  └────────────────────────────────────────────┘           ║
║                                                            ║
║  ┌────────────────────────────────────────────┐           ║
║  │  ℹ️  Good to Know                          │           ║
║  │  ────────────────────────────────────      │           ║
║  │  • Cancel anytime, no questions asked      │           ║
║  │  • Secure payments via Stripe              │           ║
║  │  • 7-day money-back guarantee              │           ║
║  │  • Instant access to all features          │           ║
║  │  • No hidden fees or charges               │           ║
║  └────────────────────────────────────────────┘           ║
║                                                            ║
╚════════════════════════════════════════════════════════════╝
```

---

## 🎯 User Flow Diagram

```
New User
   │
   ├─→ Sign Up
   │     │
   │     ├─→ Automatic 7-Day Free Trial ✅
   │     │      │
   │     │      ├─→ Full Access to All Features
   │     │      │
   │     │      └─→ Day 5: Trial Expiry Warning ⚠️
   │     │
   │     └─→ Day 7: Trial Expires
   │            │
   │            └─→ Pricing Page Prompt 💳
   │                  │
   │                  ├─→ Select Plan (1M, 3M, 6M, 1Y)
   │                  │
   │                  ├─→ Choose Payment Method
   │                  │     │
   │                  │     ├─→ Stripe (Global) 🌍
   │                  │     │     │
   │                  │     │     ├─→ Card Payment
   │                  │     │     ├─→ Apple Pay
   │                  │     │     └─→ Google Pay
   │                  │     │
   │                  │     └─→ Flutterwave (Africa) 🌍
   │                  │           │
   │                  │           ├─→ Card Payment
   │                  │           ├─→ Mobile Money
   │                  │           ├─→ Bank Transfer
   │                  │           └─→ USSD
   │                  │
   │                  ├─→ Payment Success ✅
   │                  │     │
   │                  │     └─→ Subscription Active
   │                  │           │
   │                  │           ├─→ Access All Features
   │                  │           │
   │                  │           └─→ Auto-Renewal Setup
   │                  │
   │                  └─→ Payment Failed ❌
   │                        │
   │                        └─→ Retry or Contact Support
   │
   └─→ Existing User
         │
         └─→ Check Subscription Status
               │
               ├─→ Active ✅
               │     │
               │     ├─→ Full Access
               │     │
               │     └─→ Manage Subscription
               │           │
               │           ├─→ Upgrade Plan ⬆️
               │           ├─→ Downgrade Plan ⬇️
               │           ├─→ Cancel ❌
               │           └─→ Reactivate 🔄
               │
               ├─→ Expired ⏰
               │     │
               │     └─→ Renew Subscription 🔄
               │
               └─→ Cancelled ❌
                     │
                     └─→ Reactivate or New Plan 🔄
```

---

## 💳 Payment Flow

```
┌─────────────────────────────────────────────────────────┐
│                    PAYMENT FLOW                         │
└─────────────────────────────────────────────────────────┘

User Clicks "Subscribe"
         │
         ├─→ STRIPE FLOW (Global)
         │      │
         │      ├─→ 1. Create Stripe Customer
         │      │      └─→ Returns: customer_id
         │      │
         │      ├─→ 2. Create Payment Intent
         │      │      └─→ Returns: payment_intent_id
         │      │
         │      ├─→ 3. Show Stripe Checkout
         │      │      │
         │      │      ├─→ User Enters Card Details
         │      │      │
         │      │      └─→ Stripe Processes Payment
         │      │
         │      ├─→ 4. Create Subscription
         │      │      └─→ Returns: subscription_id
         │      │
         │      ├─→ 5. Save to Firebase
         │      │      └─→ /subscriptions/{id}
         │      │
         │      └─→ 6. Webhook Confirmation ✅
         │             └─→ Activate Features
         │
         └─→ FLUTTERWAVE FLOW (Africa)
                │
                ├─→ 1. Initialize Payment
                │      └─→ Returns: payment_link
                │
                ├─→ 2. Show Payment Modal
                │      │
                │      ├─→ User Selects Method
                │      │     ├─→ Card
                │      │     ├─→ Mobile Money
                │      │     ├─→ Bank Transfer
                │      │     └─→ USSD
                │      │
                │      └─→ Flutterwave Processes
                │
                ├─→ 3. Verify Transaction
                │      └─→ Returns: transaction_id
                │
                ├─→ 4. Save to Firebase
                │      └─→ /subscriptions/{id}
                │
                └─→ 5. Webhook Confirmation ✅
                       └─→ Activate Features
```

---

## 📊 Database Structure

```
Firebase Firestore
│
├─→ /subscriptions/{subscriptionId}
│    ├─ id: "sub_123abc"
│    ├─ userId: "user_456def"
│    ├─ duration: "threeMonths"
│    ├─ status: "active"
│    ├─ provider: "stripe"
│    ├─ startDate: 2024-01-01T00:00:00Z
│    ├─ endDate: 2024-04-01T00:00:00Z
│    ├─ trialEndDate: null
│    ├─ amountPaid: 24.99
│    ├─ currency: "USD"
│    ├─ stripeSubscriptionId: "sub_stripe_123"
│    ├─ stripeCustomerId: "cus_stripe_456"
│    ├─ flutterwaveTransactionId: null
│    ├─ flutterwaveCustomerId: null
│    ├─ autoRenew: true
│    ├─ cancelledAt: null
│    ├─ cancellationReason: null
│    ├─ createdAt: 2024-01-01T00:00:00Z
│    └─ updatedAt: 2024-01-01T00:00:00Z
│
└─→ /payment_transactions/{transactionId}
     ├─ id: "txn_789ghi"
     ├─ userId: "user_456def"
     ├─ subscriptionId: "sub_123abc"
     ├─ provider: "stripe"
     ├─ status: "success"
     ├─ amount: 24.99
     ├─ currency: "USD"
     ├─ stripePaymentIntentId: "pi_stripe_789"
     ├─ flutterwaveTransactionId: null
     ├─ errorMessage: null
     ├─ metadata: {...}
     ├─ createdAt: 2024-01-01T00:00:00Z
     └─ updatedAt: 2024-01-01T00:00:00Z
```

---

## 🎨 Color Scheme

```
Primary Colors:
┌─────────────┬─────────────┬─────────────┐
│   Primary   │  Secondary  │   Accent    │
│   #2196F3   │   #FF9800   │   #4CAF50   │
│   (Blue)    │  (Orange)   │   (Green)   │
└─────────────┴─────────────┴─────────────┘

Status Colors:
┌─────────────┬─────────────┬─────────────┐
│   Active    │   Trial     │   Expired   │
│   #4CAF50   │   #FFC107   │   #F44336   │
│   (Green)   │  (Amber)    │    (Red)    │
└─────────────┴─────────────┴─────────────┘

Payment Providers:
┌─────────────┬─────────────┐
│   Stripe    │ Flutterwave │
│   #635BFF   │   #F5A623   │
│  (Purple)   │  (Orange)   │
└─────────────┴─────────────┘
```

---

## 📈 Analytics Events

```
User Journey Events:
│
├─→ pricing_page_viewed
│    └─ Parameters: user_id, timestamp
│
├─→ payment_provider_selected
│    └─ Parameters: provider (stripe/flutterwave)
│
├─→ plan_selected
│    └─ Parameters: plan (1m/3m/6m/1y), amount
│
├─→ trial_started
│    └─ Parameters: user_id, trial_end_date
│
├─→ subscription_started
│    └─ Parameters: plan, amount, provider, trial
│
├─→ payment_succeeded
│    └─ Parameters: amount, currency, provider
│
├─→ payment_failed
│    └─ Parameters: error_code, error_message
│
├─→ subscription_cancelled
│    └─ Parameters: reason, days_active
│
└─→ subscription_reactivated
     └─ Parameters: plan, days_inactive
```

---

## 🔐 Security Architecture

```
Client (Flutter App)
      │
      ├─→ Environment Variables (.env)
      │      ├─ STRIPE_PUBLISHABLE_KEY
      │      └─ FLUTTERWAVE_PUBLIC_KEY
      │
      ├─→ Payment Services
      │      ├─ stripe_payment_service.dart
      │      └─ flutterwave_payment_service.dart
      │
      └─→ Firebase Firestore
             └─ Security Rules ✅
                  ├─ Users can only read own subscriptions
                  ├─ Users can only create own subscriptions
                  └─ Only backend can update status

Server/Backend (Firebase Functions)
      │
      ├─→ Environment Variables (Secret)
      │      ├─ STRIPE_SECRET_KEY
      │      ├─ STRIPE_WEBHOOK_SECRET
      │      ├─ FLUTTERWAVE_SECRET_KEY
      │      └─ FLUTTERWAVE_ENCRYPTION_KEY
      │
      ├─→ Webhook Handlers
      │      ├─ Stripe Webhooks
      │      │    ├─ subscription.created
      │      │    ├─ subscription.updated
      │      │    ├─ invoice.payment_succeeded
      │      │    └─ invoice.payment_failed
      │      │
      │      └─ Flutterwave Webhooks
      │           ├─ charge.completed
      │           └─ subscription.cancelled
      │
      └─→ Scheduled Functions
             └─ Check Expired Subscriptions (Daily)
```

---

## 📱 Responsive Design

```
Mobile View (< 600px)
┌─────────────────────┐
│   Single Column     │
│   ┌─────────────┐   │
│   │  Plan Card  │   │
│   └─────────────┘   │
│   ┌─────────────┐   │
│   │  Plan Card  │   │
│   └─────────────┘   │
└─────────────────────┘

Tablet View (600-1200px)
┌───────────────────────────┐
│     Two Columns           │
│  ┌──────────┬──────────┐  │
│  │Plan Card │Plan Card │  │
│  └──────────┴──────────┘  │
│  ┌──────────┬──────────┐  │
│  │Plan Card │Plan Card │  │
│  └──────────┴──────────┘  │
└───────────────────────────┘

Desktop View (> 1200px)
┌─────────────────────────────────────┐
│         Four Columns                │
│  ┌──────┬──────┬──────┬──────┐     │
│  │Plan  │Plan  │Plan  │Plan  │     │
│  │Card  │Card  │Card  │Card  │     │
│  └──────┴──────┴──────┴──────┘     │
└─────────────────────────────────────┘
```

---

## 🎯 Conversion Optimization

```
Pricing Page Optimization:
│
├─→ Visual Hierarchy
│    ├─ Most Popular badge on 3-month plan
│    ├─ Larger font for discounts
│    └─ Contrasting colors for CTAs
│
├─→ Social Proof
│    ├─ "Most Popular" badge
│    ├─ Savings calculator
│    └─ Feature comparison
│
├─→ Urgency
│    ├─ Trial expiry countdown
│    ├─ Limited time offers (future)
│    └─ Scarcity messaging (future)
│
├─→ Trust Signals
│    ├─ Secure payment badges
│    ├─ Money-back guarantee
│    ├─ Testimonials (future)
│    └─ Support availability
│
└─→ Friction Reduction
     ├─ One-click provider selection
     ├─ Clear pricing (no hidden fees)
     ├─ Easy cancellation policy
     └─ Multiple payment options
```

---

**🎉 Your subscription system is visually stunning and conversion-optimized!**

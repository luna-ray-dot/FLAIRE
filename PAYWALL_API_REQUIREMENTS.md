# 🔑 API KEYS SETUP GUIDE - FLAIRE Subscription System

## Date: October 21, 2025

---

## 🎯 WHAT YOU'LL SET UP

This guide will help you set up payment processing for your FLAIRE app using:
- **Stripe** (Global payments - Credit cards worldwide)
- **Flutterwave** (African payments - Local payment methods)

**Time needed:** 45-60 minutes total

---

## 📋 PREREQUISITES

Before starting, make sure you have:
- [ ] Valid email address
- [ ] Valid phone number
- [ ] Business/personal details ready
- [ ] Bank account details (for payouts)
- [ ] Government ID (for Flutterwave KYC)

---

## 🔵 PART 1: STRIPE SETUP (20 minutes)

### Step 1: Create Stripe Account

1. **Go to Stripe:**
   ```
   https://dashboard.stripe.com/register
   ```

2. **Sign up with:**
   - Email address
   - Full name
   - Password
   - Country (select your country)

3. **Verify your email:**
   - Check inbox for verification email
   - Click verification link

4. **Complete account setup:**
   - Business name: "FLAIRE"
   - Business type: Choose appropriate (e.g., "Education")
   - Industry: "Educational services"
   - Website: Your app website (or leave blank for now)

### Step 2: Get Test API Keys

1. **Go to Developers → API Keys:**
   ```
   https://dashboard.stripe.com/test/apikeys
   ```

2. **You'll see two keys:**
   - **Publishable key** (starts with `pk_test_`)
   - **Secret key** (starts with `sk_test_`) - Click "Reveal test key"

3. **Copy both keys** (we'll add them to .env file later)

### Step 3: Create Products in Stripe

1. **Go to Products:**
   ```
   https://dashboard.stripe.com/test/products
   ```

2. **Click "Add product"** and create 4 products:

   **Product 1: 1 Month Plan**
   - Name: `FLAIRE - 1 Month Premium`
   - Description: `Monthly subscription to FLAIRE AI study app`
   - Pricing model: `Recurring`
   - Price: `$14.99`
   - Billing period: `Monthly`
   - Click "Save product"
   - **Copy the Price ID** (starts with `price_`)

   **Product 2: 3 Month Plan**
   - Name: `FLAIRE - 3 Month Premium`
   - Description: `3-month subscription (22% off)`
   - Pricing model: `Recurring`
   - Price: `$34.99`
   - Billing period: `Every 3 months`
   - Click "Save product"
   - **Copy the Price ID**

   **Product 3: 6 Month Plan**
   - Name: `FLAIRE - 6 Month Premium`
   - Description: `6-month subscription (33% off)`
   - Pricing model: `Recurring`
   - Price: `$59.99`
   - Billing period: `Every 6 months`
   - Click "Save product"
   - **Copy the Price ID**

   **Product 4: 1 Year Plan**
   - Name: `FLAIRE - 1 Year Premium`
   - Description: `Annual subscription (44% off)`
   - Pricing model: `Recurring`
   - Price: `$99.99`
   - Billing period: `Yearly`
   - Click "Save product"
   - **Copy the Price ID**

### Step 4: Configure Stripe Settings

1. **Customer Portal** (for subscription management):
   ```
   https://dashboard.stripe.com/test/settings/billing/portal
   ```
   - Enable customer portal
   - Allow customers to: Cancel subscriptions, Update payment methods
   - Save settings

2. **Business Settings:**
   ```
   https://dashboard.stripe.com/test/settings/public
   ```
   - Add business details
   - Add support email
   - Save

---

## 🟠 PART 2: FLUTTERWAVE SETUP (20 minutes)

### Step 1: Create Flutterwave Account

1. **Go to Flutterwave:**
   ```
   https://dashboard.flutterwave.com/signup
   ```

2. **Sign up with:**
   - Full name
   - Email address
   - Phone number
   - Password
   - Country (select African country for best support)

3. **Verify your email and phone:**
   - Check inbox for verification email
   - Enter OTP sent to phone

### Step 2: Complete Business Profile

1. **Go to Settings → Business Profile:**
   ```
   https://dashboard.flutterwave.com/settings/profile
   ```

2. **Fill in details:**
   - Business name: "FLAIRE"
   - Business type: "Education Technology"
   - Industry: "Education"
   - Business address
   - Business registration number (if applicable)

### Step 3: Get Test API Keys

1. **Go to Settings → API Keys:**
   ```
   https://dashboard.flutterwave.com/settings/apis
   ```

2. **Switch to "Test" mode** (toggle at top)

3. **You'll see:**
   - **Public Key** (starts with `FLWPUBK_TEST-`)
   - **Secret Key** (starts with `FLWSECK_TEST-`)
   - **Encryption Key** (starts with `FLWSECK_TEST`)

4. **Copy all three keys**

### Step 4: Configure Webhook (Optional but Recommended)

1. **Go to Settings → Webhooks:**
   ```
   https://dashboard.flutterwave.com/settings/webhooks
   ```

2. **Add webhook URL:**
   ```
   https://your-app.com/api/flutterwave/webhook
   ```
   (You'll set this up later with Firebase Functions)

3. **Copy the webhook secret hash**

### Step 5: KYC Verification (For Live Mode Later)

**Note:** You need this to go live, but not for testing

1. **Go to Settings → Verification:**
   ```
   https://dashboard.flutterwave.com/settings/verification
   ```

2. **Submit required documents:**
   - Government-issued ID
   - Proof of address
   - Business registration (if applicable)
   - Bank account details

3. **Wait for approval** (usually 1-3 business days)

---

## 🔧 PART 3: ADD KEYS TO YOUR APP (10 minutes)

### Step 1: Create .env File

1. **Navigate to your project:**
   ```bash
   cd /home/kali/Desktop/FLAIRE
   ```

2. **Create .env file:**
   ```bash
   nano .env
   ```

3. **Add all your keys:**
   ```bash
   # Stripe API Keys (Test Mode)
   STRIPE_PUBLISHABLE_KEY=pk_test_YOUR_KEY_HERE
   STRIPE_SECRET_KEY=sk_test_YOUR_KEY_HERE
   
   # Stripe Price IDs
   STRIPE_PRICE_1_MONTH=price_YOUR_1MONTH_PRICE_ID
   STRIPE_PRICE_3_MONTHS=price_YOUR_3MONTH_PRICE_ID
   STRIPE_PRICE_6_MONTHS=price_YOUR_6MONTH_PRICE_ID
   STRIPE_PRICE_1_YEAR=price_YOUR_1YEAR_PRICE_ID
   
   # Flutterwave API Keys (Test Mode)
   FLUTTERWAVE_PUBLIC_KEY=FLWPUBK_TEST-YOUR_KEY_HERE
   FLUTTERWAVE_SECRET_KEY=FLWSECK_TEST-YOUR_KEY_HERE
   FLUTTERWAVE_ENCRYPTION_KEY=FLWSECK_TEST-YOUR_KEY_HERE
   
   # App Configuration
   APP_NAME=FLAIRE
   APP_CURRENCY=USD
   TRIAL_DAYS=7
   ```

4. **Save and exit:**
   - Press `Ctrl + X`
   - Press `Y` to confirm
   - Press `Enter` to save

### Step 2: Verify .env is in .gitignore

```bash
# Check if .env is ignored
grep "^\.env$" .gitignore

# If not found, add it
echo ".env" >> .gitignore
```

### Step 3: Load Environment Variables

**Your app is already configured to load .env!** ✅

The environment config is set up in:
- `lib/config/environment_config.dart`

---

## 🧪 PART 4: TEST THE PAYMENT FLOW (10 minutes)

### Test with Stripe

1. **Run your app:**
   ```bash
   flutter run
   ```

2. **Navigate to pricing page**

3. **Select any plan**

4. **Use Stripe test card:**
   ```
   Card Number: 4242 4242 4242 4242
   Expiry: 12/34 (any future date)
   CVC: 123 (any 3 digits)
   ZIP: 12345 (any 5 digits)
   ```

5. **Verify:**
   - ✅ Payment processes successfully
   - ✅ Subscription appears in Stripe dashboard
   - ✅ App unlocks premium features
   - ✅ Trial converts to paid subscription

### Test with Flutterwave

1. **Select payment method:** Card, Bank Transfer, Mobile Money, etc.

2. **Use Flutterwave test cards:**
   ```
   Successful Payment:
   Card: 5531 8866 5214 2950
   CVV: 564
   Expiry: 09/32
   Pin: 3310
   OTP: 12345
   
   Failed Payment (to test error handling):
   Card: 5258 5859 2266 7284
   CVV: 883
   Expiry: 09/32
   Pin: 3310
   ```

3. **Verify:**
   - ✅ Payment processes
   - ✅ Transaction appears in Flutterwave dashboard
   - ✅ Webhook received (if configured)
   - ✅ Subscription activates

---

## 🔒 PART 5: SECURITY CHECKLIST

### Before Going Live:

- [ ] **Test Mode Keys Work** - Verified payments in test mode
- [ ] **Live Mode Keys Ready** - Obtained live keys from both services
- [ ] **.env in .gitignore** - Keys won't be committed to Git
- [ ] **Environment Variables Secure** - Using EnvironmentConfig class
- [ ] **Stripe Products Created** - All 4 pricing tiers configured
- [ ] **Flutterwave KYC Complete** - Business verified for live payments
- [ ] **Webhooks Configured** - Real-time payment updates
- [ ] **Error Handling Tested** - Failed payments handled gracefully
- [ ] **Customer Portal Enabled** - Users can manage subscriptions
- [ ] **Receipts Configured** - Users receive payment confirmations

---

## 🚀 PART 6: GO LIVE CHECKLIST

### When Ready for Production:

1. **Switch to Live Keys:**
   ```bash
   # Update .env file
   STRIPE_PUBLISHABLE_KEY=pk_live_YOUR_LIVE_KEY
   STRIPE_SECRET_KEY=sk_live_YOUR_LIVE_KEY
   
   FLUTTERWAVE_PUBLIC_KEY=FLWPUBK-YOUR_LIVE_KEY
   FLUTTERWAVE_SECRET_KEY=FLWSECK-YOUR_LIVE_KEY
   ```

2. **Update Stripe Price IDs:**
   - Create live products in Stripe
   - Update price IDs in .env

3. **Complete Flutterwave KYC:**
   - Submit all verification documents
   - Wait for approval

4. **Test with Small Real Payment:**
   - Process $0.50 test charge
   - Verify everything works
   - Refund the test payment

5. **Deploy to Production:**
   ```bash
   flutter build apk --release
   flutter build ios --release
   ```

6. **Monitor Dashboards:**
   - Stripe: https://dashboard.stripe.com
   - Flutterwave: https://dashboard.flutterwave.com

---

## 📊 MONITORING & ANALYTICS

### Stripe Dashboard

**Key Metrics to Track:**
- **MRR (Monthly Recurring Revenue)**
- **Churn Rate** (cancellations)
- **Trial Conversion Rate** (trial → paid)
- **Failed Payments** (update card prompts)

**Go to:**
```
https://dashboard.stripe.com/dashboard
```

### Flutterwave Dashboard

**Key Metrics to Track:**
- **Total Transaction Volume**
- **Success Rate**
- **Settlement Status** (payouts)
- **Disputes** (chargebacks)

**Go to:**
```
https://dashboard.flutterwave.com/dashboard
```

---

## 🆘 TROUBLESHOOTING

### "Payment failed" Error

**Possible causes:**
1. Invalid API keys → Check .env file
2. Test mode mismatch → Ensure both keys are test/live
3. Network issue → Check internet connection
4. Card declined → Try different test card

**Fix:**
```bash
# Verify API keys are loaded
flutter run --dart-define=DEBUG_ENV=true

# Check logs
flutter logs | grep -i "stripe\|flutterwave"
```

### "Subscription not activating" Error

**Possible causes:**
1. Webhook not configured
2. Firebase write permissions
3. User ID mismatch

**Fix:**
1. Check Firestore rules
2. Verify webhook endpoint
3. Check Firebase console logs

### "Test card not working"

**Stripe test cards:**
- Success: `4242 4242 4242 4242`
- Decline: `4000 0000 0000 0002`
- Insufficient funds: `4000 0000 0000 9995`

**Flutterwave test cards:**
- See test credentials in dashboard settings

---

## 📞 SUPPORT CONTACTS

### Stripe Support
- Email: support@stripe.com
- Docs: https://stripe.com/docs
- Discord: https://stripe.com/go/developer-chat

### Flutterwave Support
- Email: hi@flutterwavego.com
- Docs: https://developer.flutterwave.com
- Phone: Check dashboard for regional numbers

---

## ✅ COMPLETION CHECKLIST

Before considering setup complete:

### API Keys
- [ ] Stripe test keys added to .env
- [ ] Stripe live keys obtained (for later)
- [ ] Flutterwave test keys added to .env
- [ ] Flutterwave live keys obtained (for later)

### Product Configuration
- [ ] Created 4 Stripe products (1M, 3M, 6M, 1Y)
- [ ] Copied all Price IDs to .env
- [ ] Verified prices match ($14.99-$99.99)
- [ ] Enabled customer portal

### Testing
- [ ] Tested successful Stripe payment
- [ ] Tested failed Stripe payment
- [ ] Tested successful Flutterwave payment
- [ ] Tested failed Flutterwave payment
- [ ] Verified subscription activates
- [ ] Verified paywall unlocks
- [ ] Tested subscription cancellation

### Security
- [ ] .env file in .gitignore
- [ ] Keys not committed to Git
- [ ] Using EnvironmentConfig class
- [ ] Error handling implemented

### Production Ready
- [ ] Flutterwave KYC submitted
- [ ] Bank account connected (for payouts)
- [ ] Webhook endpoints configured
- [ ] Monitoring dashboards bookmarked
- [ ] Support contacts saved

---

## 🎉 CONGRATULATIONS!

Your payment system is now configured! You can:

✅ Accept payments from anywhere in the world (Stripe)
✅ Accept African local payments (Flutterwave)
✅ Track revenue in real-time
✅ Manage subscriptions automatically
✅ Handle trials and upgrades seamlessly

**Next steps:**
1. Test thoroughly with test keys (this week)
2. Complete Flutterwave KYC (if not done)
3. Switch to live keys when ready
4. Launch and start earning revenue! 💰

---

## 📚 ADDITIONAL RESOURCES

### Documentation
- [SUBSCRIPTION_SYSTEM_COMPLETE.md](SUBSCRIPTION_SYSTEM_COMPLETE.md) - Full system overview
- [SUBSCRIPTION_INTEGRATION_COMPLETE.md](SUBSCRIPTION_INTEGRATION_COMPLETE.md) - Integration guide
- [PAYWALL_TESTING_GUIDE.txt](PAYWALL_TESTING_GUIDE.txt) - Testing flows

### External Resources
- Stripe Docs: https://stripe.com/docs/payments
- Flutterwave Docs: https://developer.flutterwave.com
- Flutter Stripe Package: https://pub.dev/packages/flutter_stripe

---

**Questions or issues?** Check the troubleshooting section or refer to the support contacts above.

**Ready to accept payments!** 🚀💳
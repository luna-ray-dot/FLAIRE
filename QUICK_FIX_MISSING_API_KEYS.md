# ⚡ QUICK FIX GUIDE - Missing API Keys

## 🚨 **CRITICAL ISSUES FOUND**

Your `.env.development` file is missing **15 API keys**. Here's what to do:

---

## 🔴 **URGENT (App Will Crash!)**

### **Payment Keys Missing** - Subscription features will crash the app!

**Problem:** Lines 141-189 in `lib/config/environment_config.dart` throw Exceptions if these are missing:

```dart
throw Exception('STRIPE_PUBLISHABLE_KEY environment variable is required');
throw Exception('FLUTTERWAVE_PUBLIC_KEY environment variable is required');
```

**Quick Fix (Development Only):**

**Option A: Add Test Keys** (Recommended)
1. Go to https://dashboard.stripe.com/test/apikeys
2. Create account (free)
3. Copy test keys:
   ```env
   STRIPE_PUBLISHABLE_KEY=pk_test_51Hx...
   STRIPE_SECRET_KEY=sk_test_51Hx...
   ```

**Option B: Disable Temporarily**
Edit `.env.development` and add placeholder values:
```env
STRIPE_PUBLISHABLE_KEY=pk_test_disabled
STRIPE_SECRET_KEY=sk_test_disabled
STRIPE_WEBHOOK_SECRET=whsec_disabled
FLUTTERWAVE_PUBLIC_KEY=FLWPUBK_TEST-disabled
FLUTTERWAVE_SECRET_KEY=FLWSECK_TEST-disabled
FLUTTERWAVE_ENCRYPTION_KEY=FLWSECK_TEST-disabled
```

**⚠️ Warning:** Payment features won't work, but app won't crash!

---

## 🟡 **HIGH PRIORITY (Email Features Broken)**

### **SendGrid API Key is Placeholder**

**Current Value:**
```env
SENDGRID_API_KEY=YOUR_SENDGRID_API_KEY_HERE  # ← Not real!
```

**Impact:**
- ❌ Email verification emails won't send
- ❌ Password reset won't work
- ❌ Welcome emails disabled

**Quick Fix:**
1. Go to https://app.sendgrid.com/
2. Sign up (free tier: 100 emails/day)
3. Settings → API Keys → Create API Key
4. Replace in `.env.development`:
   ```env
   SENDGRID_API_KEY=SG.abc123xyz...
   ```

---

## 🟡 **HIGH PRIORITY (Analytics Not Tracking)**

### **Firebase Measurement ID is Placeholder**

**Current Value:**
```env
FIREBASE_MEASUREMENT_ID=G-XXXXX  # ← Not real!
```

**Quick Fix:**
1. Go to https://console.firebase.google.com/
2. Select your project: `maxx-a1e63`
3. Project Settings → General
4. Copy Measurement ID (looks like `G-ABC123XYZ`)
5. Replace in `.env.development`

---

## 🟢 **OPTIONAL (Enhanced Features)**

These are nice to have but app works without them:

### **AI Services** (Image/Video Generation)
```env
GEMINI_API_KEY=...        # AI image generation
CLAUDE_API_KEY=...        # Alternative AI responses
HUGGINGFACE_API_KEY=...   # Video/animation generation
```

**Get Keys:**
- Gemini: https://makersuite.google.com/app/apikey
- Claude: https://console.anthropic.com/account/keys
- Hugging Face: https://huggingface.co/settings/tokens

### **Google Services** (YouTube, Gmail, Maps)
```env
YOUTUBE_API_KEY=...       # Video integration
GMAIL_API_KEY=...         # Email features
GOOGLE_MAPS_API_KEY=...   # Location features
```

**Get Keys:** Google Cloud Console → APIs & Services → Enable APIs → Credentials

---

## ✅ **RECOMMENDED MINIMAL SETUP**

For a **working development environment**, add these **3 keys**:

1. **Stripe Test Keys** (to prevent crashes):
   ```bash
   # Go to: https://dashboard.stripe.com/test/apikeys
   # Copy both pk_test and sk_test keys
   ```

2. **Flutterwave Test Keys** (to prevent crashes):
   ```bash
   # Go to: https://dashboard.flutterwave.com/settings/apis
   # Switch to Test mode, copy keys
   ```

3. **SendGrid API Key** (for emails):
   ```bash
   # Go to: https://app.sendgrid.com/settings/api_keys
   # Create new key with full access
   ```

**Time Required:** ~15 minutes

---

## 🔧 **STEP-BY-STEP: GET STRIPE KEYS (5 min)**

1. Go to https://dashboard.stripe.com/register
2. Sign up with email (free account)
3. Skip onboarding questions
4. Click "Developers" in top nav
5. Click "API keys"
6. Toggle "Test mode" ON (top right)
7. Copy "Publishable key" (starts with `pk_test_`)
8. Click "Reveal test key" for Secret key (starts with `sk_test_`)
9. Paste both into `.env.development`

**Done!** ✅

---

## 🔧 **STEP-BY-STEP: GET SENDGRID KEY (5 min)**

1. Go to https://signup.sendgrid.com/
2. Sign up (free tier)
3. Verify email address
4. Go to https://app.sendgrid.com/settings/api_keys
5. Click "Create API Key"
6. Name: "FLAIRE Development"
7. Permissions: "Full Access"
8. Click "Create & View"
9. Copy key (starts with `SG.`)
10. Paste into `.env.development`

**Done!** ✅

---

## 🔧 **STEP-BY-STEP: GET FIREBASE MEASUREMENT ID (2 min)**

1. Go to https://console.firebase.google.com/
2. Click on project "maxx-a1e63"
3. Click gear icon → "Project settings"
4. Scroll to "Your apps" section
5. Under Android app, find "Measurement ID"
6. Copy value (looks like `G-ABC123XYZ`)
7. Paste into `.env.development`

**Done!** ✅

---

## 📋 **CURRENT STATUS CHECKLIST**

```
🔴 CRITICAL (App crashes without):
  [✗] STRIPE_PUBLISHABLE_KEY - GET NOW!
  [✗] STRIPE_SECRET_KEY - GET NOW!
  [✗] STRIPE_WEBHOOK_SECRET - GET NOW!
  [✗] FLUTTERWAVE_PUBLIC_KEY - GET NOW!
  [✗] FLUTTERWAVE_SECRET_KEY - GET NOW!
  [✗] FLUTTERWAVE_ENCRYPTION_KEY - GET NOW!

🟡 HIGH PRIORITY (Features broken):
  [✗] SENDGRID_API_KEY - Email features broken
  [✗] FIREBASE_MEASUREMENT_ID - Analytics not tracking

🟢 OPTIONAL (Enhanced features):
  [✗] GEMINI_API_KEY - AI image generation
  [✗] CLAUDE_API_KEY - Alternative AI
  [✗] HUGGINGFACE_API_KEY - Video generation
  [✗] YOUTUBE_API_KEY - YouTube integration
  [✗] GMAIL_API_KEY - Gmail features
  [✗] GOOGLE_MAPS_API_KEY - Maps features

✅ ALREADY SET:
  [✓] FIREBASE_API_KEY
  [✓] FIREBASE_PROJECT_ID
  [✓] OPENAI_API_KEY
  [✓] ENCRYPTION_KEY
  [✓] JWT_SECRET
```

---

## 🚀 **QUICK START (Minimal Setup)**

**Total Time: 15 minutes**

```bash
# 1. Get Stripe keys (5 min)
→ https://dashboard.stripe.com/test/apikeys
→ Copy pk_test_... and sk_test_...

# 2. Get Flutterwave keys (5 min)
→ https://dashboard.flutterwave.com/settings/apis
→ Copy FLWPUBK_TEST-... and FLWSECK_TEST-...

# 3. Get SendGrid key (5 min)
→ https://app.sendgrid.com/settings/api_keys
→ Copy SG....

# 4. Update .env.development
→ Paste all keys into file

# 5. Run app
flutter pub get
flutter run
```

**Done!** 🎉 App will work without crashes!

---

## 📞 **NEED HELP?**

### Common Errors:

**"STRIPE_PUBLISHABLE_KEY environment variable is required"**
- Add Stripe keys to `.env.development` OR
- Temporarily use placeholder: `STRIPE_PUBLISHABLE_KEY=pk_test_disabled`

**"SendGrid authentication failed"**
- Get real SendGrid API key from https://app.sendgrid.com/settings/api_keys
- Make sure it starts with `SG.`

**"Firebase Analytics not working"**
- Get real Measurement ID from Firebase Console
- Should look like `G-ABC123XYZ`, not `G-XXXXX`

---

## 📊 **PRIORITY RANKING**

**Do These NOW** (App crashes without):
1. Stripe publishable key
2. Stripe secret key  
3. Flutterwave public key
4. Flutterwave secret key
5. Flutterwave encryption key

**Do These SOON** (Features broken):
6. SendGrid API key (emails)
7. Firebase Measurement ID (analytics)

**Do These LATER** (Optional):
8. Gemini API key (AI images)
9. Claude API key (alternative AI)
10. Hugging Face API key (videos)
11. YouTube API key
12. Gmail API key
13. Google Maps API key

---

**Last Updated:** October 22, 2025  
**Action Required:** Get payment keys to prevent app crashes!  
**Estimated Time:** 15 minutes for critical keys

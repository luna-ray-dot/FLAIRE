# 🔑 FLAIRE API Keys & Services Setup Guide

**Complete guide to obtaining all API keys and setting up your `.env.development` file**

---

## 📋 Table of Contents

1. [Quick Start](#quick-start)
2. [Firebase Services](#1-firebase-services-required)
3. [AI Services](#2-ai-services-required-for-core-features)
4. [Email Services](#3-email-services-required)
5. [Payment Processing](#4-payment-processing-optional-in-development)
6. [Optional Services](#5-optional-services)
7. [Security Configuration](#6-security-configuration-required)
8. [Environment File Setup](#environment-file-setup)
9. [Testing Your Configuration](#testing-your-configuration)

---

## Quick Start

1. Copy `.env.example` to `.env.development`:
   ```bash
   cp .env.example .env.development
   ```

2. Follow the sections below to get each API key
3. Paste keys into `.env.development`
4. Run `flutter run` to test

---

## 1. 🔥 Firebase Services (REQUIRED)

Firebase powers authentication, database, storage, and cloud functions.

### 🔗 Setup Link
**Main Console:** https://console.firebase.google.com/

### 📝 Step-by-Step Instructions

1. **Create a Firebase Project**
   - Visit: https://console.firebase.google.com/
   - Click "Add project"
   - Enter project name (e.g., "flaire-app")
   - Enable/disable Google Analytics (optional)
   - Click "Create project"

2. **Add Your App to Firebase**
   - In project overview, click "Add app" 
   - Select platform (iOS, Android, or Web)
   - Register your app with bundle ID/package name
   - Download `google-services.json` (Android) or `GoogleService-Info.plist` (iOS)

3. **Get Firebase Configuration**
   - Go to Project Settings (gear icon) → General
   - Scroll to "Your apps" section
   - Copy the following values:

### 🔑 Required Keys

```bash
# From Firebase Project Settings → General
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
FIREBASE_AUTH_DOMAIN=your-project.firebaseapp.com
FIREBASE_STORAGE_BUCKET=your-project.appspot.com
FIREBASE_MESSAGING_SENDER_ID=123456789012
FIREBASE_APP_ID=1:123456789012:web:xxxxxxxxxxxxx
FIREBASE_MEASUREMENT_ID=G-XXXXXXXXXX
```

4. **Enable Firebase Services**
   - **Authentication**: https://console.firebase.google.com/project/YOUR_PROJECT/authentication
     - Enable Email/Password
     - Enable Google Sign-In
     - Enable Anonymous (optional)
   
   - **Firestore Database**: https://console.firebase.google.com/project/YOUR_PROJECT/firestore
     - Click "Create database"
     - Start in test mode (for development)
   
   - **Storage**: https://console.firebase.google.com/project/YOUR_PROJECT/storage
     - Click "Get started"
     - Use default settings
   
   - **Cloud Functions**: https://console.firebase.google.com/project/YOUR_PROJECT/functions
     - Upgrade to Blaze plan (pay-as-you-go) if needed for functions

5. **Service Account (for Functions)**
   - Go to: https://console.firebase.google.com/project/YOUR_PROJECT/settings/serviceaccounts
   - Click "Generate new private key"
   - Save as `functions/keys/serviceAccount.json`
   - Add to `.env.development`:
   ```bash
   GOOGLE_APPLICATION_CREDENTIALS=functions/keys/serviceAccount.json
   ```

6. **Firebase Cloud Messaging (FCM) Server Key**
   - Go to: https://console.firebase.google.com/project/YOUR_PROJECT/settings/cloudmessaging
   - Copy "Server key"
   ```bash
   FCM_SERVER_KEY=AAAAxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
   ```

### 💰 Cost
- **Free tier**: Generous limits for development
- **Blaze plan**: Pay-as-you-go (required for Cloud Functions)
- Estimated cost for small app: $0-5/month

---

## 2. 🤖 AI Services (REQUIRED for core features)

FLAIRE uses 3 AI providers for different capabilities:

### 2A. Claude API (PRIMARY - Text Generation)

**Best for:** Creative writing, complex reasoning, empathetic responses

🔗 **Signup Link:** https://console.anthropic.com/  
🔗 **API Keys:** https://console.anthropic.com/account/keys

#### Steps:
1. Create account at https://console.anthropic.com/
2. Go to "API Keys" section
3. Click "Create Key"
4. Copy the key (starts with `sk-ant-api03-`)

```bash
CLAUDE_API_KEY=sk-ant-api03-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

**Free tier:** $5 free credits (limited time)  
**Paid pricing:** ~$3 per million input tokens, $15 per million output tokens  
**Models available:** Claude Sonnet 4.5, Claude Opus, Claude Haiku

**Documentation:** https://docs.anthropic.com/

---

### 2B. Google Gemini API (MEDIA - Image/Video Generation)

**Best for:** Image generation (Imagen 3), video generation (Veo 3), multimodal understanding

🔗 **Signup Link:** https://ai.google.dev/  
🔗 **API Keys:** https://aistudio.google.com/app/apikey

#### Steps:
1. Visit https://aistudio.google.com/
2. Sign in with Google account
3. Click "Get API key"
4. Create new API key or use existing
5. Copy the key

```bash
GEMINI_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

**Free tier:** 60 requests/minute, generous quota  
**Paid pricing:** Very cost-effective (~$0.01-0.50 per million tokens)  
**Models available:** Gemini 1.5 Pro, Gemini 1.5 Flash, Imagen 3, Veo 3

**Documentation:** https://ai.google.dev/docs

---

### 2C. OpenAI API (FALLBACK - GPT, Vision, Audio)

**Best for:** GPT-4 reasoning, image analysis (Vision), text-to-speech, speech-to-text

🔗 **Signup Link:** https://platform.openai.com/signup  
🔗 **API Keys:** https://platform.openai.com/api-keys

#### Steps:
1. Create account at https://platform.openai.com/signup
2. Add payment method: https://platform.openai.com/account/billing/overview
3. Go to API keys: https://platform.openai.com/api-keys
4. Click "Create new secret key"
5. Copy the key (starts with `sk-proj-`)

```bash
OPENAI_API_KEY=sk-proj-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

**Free tier:** $5 free credits for new accounts (expires after 3 months)  
**Paid pricing:** 
- GPT-4o: $2.50/million input tokens, $10/million output tokens
- GPT-4o-mini: $0.15/million input tokens, $0.60/million output tokens
- Whisper (STT): $0.006/minute
- TTS: $15/million characters

**Models you'll use:**
- `gpt-4o` - Best reasoning and vision
- `gpt-4o-mini` - Cost-effective for simple tasks
- `gpt-4o` (Vision) - Image analysis
- `tts-1` / `tts-1-hd` - Text-to-speech
- `whisper-1` - Speech-to-text
- `text-embedding-3-small` - Semantic search

**Documentation:** https://platform.openai.com/docs

---

### AI Configuration Options

```bash
# AI Models Configuration
OPENAI_GPT4_MODEL=gpt-4o
OPENAI_GPT4_MINI_MODEL=gpt-4o-mini
OPENAI_GPT35_MODEL=gpt-3.5-turbo
OPENAI_VISION_MODEL=gpt-4o
OPENAI_VISION_MAX_TOKENS=800
OPENAI_TTS_MODEL=tts-1
OPENAI_TTS_VOICE=nova
OPENAI_WHISPER_MODEL=whisper-1
OPENAI_EMBEDDING_MODEL=text-embedding-3-small

# AI Tutor Settings
AI_TUTOR_ENABLED=true
AI_TUTOR_DEFAULT_MODEL=gpt-4o-mini
AI_TUTOR_CONTEXT_MODEL=gpt-4o
AI_TUTOR_TEMPERATURE=0.7
AI_TUTOR_MAX_TOKENS=800

# Cost Optimization
AI_ENABLE_CACHING=true
AI_CACHE_DURATION=600
AI_MAX_CONTEXT_MESSAGES=10
```

---

## 3. 📧 Email Services (REQUIRED)

FLAIRE needs email for user verification, password reset, and parental consent (COPPA compliance).

### Option A: SendGrid (Recommended)

🔗 **Signup Link:** https://signup.sendgrid.com/  
🔗 **API Keys:** https://app.sendgrid.com/settings/api_keys

#### Steps:
1. Create account at https://signup.sendgrid.com/
2. Verify email address
3. Complete sender verification: https://app.sendgrid.com/settings/sender_auth
4. Go to API Keys: https://app.sendgrid.com/settings/api_keys
5. Click "Create API Key"
6. Name it (e.g., "FLAIRE App")
7. Select "Full Access" or "Restricted Access" (Mail Send only)
8. Copy the key (starts with `SG.`)

```bash
SENDGRID_API_KEY=SG.xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
SENDGRID_FROM_EMAIL=noreply@yourdomain.com
SENDGRID_FROM_NAME=FLAIRE App
SENDGRID_REPLY_TO_EMAIL=support@yourdomain.com
```

**Free tier:** 100 emails/day forever  
**Paid pricing:** $19.95/month for 50,000 emails  
**Documentation:** https://docs.sendgrid.com/

---

### Option B: Gmail SMTP (Testing Only)

🔗 **App Passwords:** https://myaccount.google.com/apppasswords

#### Steps:
1. Enable 2-factor authentication on your Google account
2. Visit https://myaccount.google.com/apppasswords
3. Select "Mail" and your device
4. Click "Generate"
5. Copy the 16-character app password

```bash
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_SENDER_EMAIL=your-email@gmail.com
SMTP_SENDER_PASSWORD=xxxx xxxx xxxx xxxx
SMTP_SENDER_NAME=FLAIRE App
```

**⚠️ Warning:** Gmail has a 500 emails/day limit. Use SendGrid for production.

---

### Email Configuration

```bash
# Email Feature Flags
EMAIL_ENABLED=true
EMAIL_PARENTAL_CONSENT_ENABLED=true
EMAIL_VERIFICATION_ENABLED=true
EMAIL_PASSWORD_RESET_ENABLED=true
EMAIL_WELCOME_ENABLED=true

# Email URLs (Update with your domain)
APP_BASE_URL=https://yourdomain.com
PARENTAL_CONSENT_URL=https://yourdomain.com/parent-consent
EMAIL_VERIFICATION_URL=https://yourdomain.com/verify-email
PASSWORD_RESET_URL=https://yourdomain.com/reset-password
```

---

## 4. 💳 Payment Processing (OPTIONAL in development)

**⚠️ Important:** Set `ENABLE_PAYMENTS=false` during development to avoid charges.

### 4A. Stripe (International Payments)

🔗 **Signup Link:** https://dashboard.stripe.com/register  
🔗 **API Keys:** https://dashboard.stripe.com/apikeys  
🔗 **Webhooks:** https://dashboard.stripe.com/webhooks

#### Steps:
1. Create account at https://dashboard.stripe.com/register
2. Complete business verification (for live mode)
3. Get API keys: https://dashboard.stripe.com/apikeys
   - Toggle "Viewing test data" for test keys
   - Copy "Publishable key" and "Secret key"

```bash
# Test Mode (for development)
ENABLE_PAYMENTS=false
STRIPE_PUBLISHABLE_KEY=pk_test_51xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
STRIPE_SECRET_KEY=sk_test_51xxxxxxxxxxxxxxxxxxxxxxxxxxxxx

# Production Mode (when ready)
# ENABLE_PAYMENTS=true
# STRIPE_PUBLISHABLE_KEY=pk_live_51xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# STRIPE_SECRET_KEY=sk_live_51xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

4. **Setup Webhook** (optional for now):
   - Go to https://dashboard.stripe.com/webhooks
   - Click "Add endpoint"
   - URL: `https://your-domain.com/api/stripe-webhook`
   - Events: `customer.subscription.*`, `invoice.*`, `payment_intent.*`
   - Copy webhook secret

```bash
STRIPE_WEBHOOK_SECRET=whsec_xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

**Free tier:** No monthly fees, just transaction fees  
**Transaction fees:** 2.9% + $0.30 per successful charge  
**Documentation:** https://stripe.com/docs

---

### 4B. Flutterwave (African Payments)

🔗 **Signup Link:** https://app.flutterwave.com/signup  
🔗 **API Keys:** https://dashboard.flutterwave.com/settings/apis  
🔗 **Webhooks:** https://dashboard.flutterwave.com/settings/webhooks

#### Steps:
1. Create account at https://app.flutterwave.com/signup
2. Complete KYC verification (for live mode)
3. Go to Settings → API: https://dashboard.flutterwave.com/settings/apis
4. Copy keys from "Test" tab for development

```bash
# Test Mode (for development)
FLUTTERWAVE_PUBLIC_KEY=FLWPUBK_TEST-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
FLUTTERWAVE_SECRET_KEY=FLWSECK_TEST-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
FLUTTERWAVE_ENCRYPTION_KEY=FLWSECK_TESTxxxxxxxx

# Production Mode (when ready)
# FLUTTERWAVE_PUBLIC_KEY=FLWPUBK-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# FLUTTERWAVE_SECRET_KEY=FLWSECK-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# FLUTTERWAVE_ENCRYPTION_KEY=FLWSECKxxxxxxxx
```

5. **Setup Webhook** (optional for now):
   - Go to https://dashboard.flutterwave.com/settings/webhooks
   - Click "Add webhook"
   - URL: `https://your-domain.com/api/flutterwave-webhook`
   - Copy webhook hash

```bash
FLUTTERWAVE_WEBHOOK_HASH=your_webhook_hash_here
```

**Free tier:** No setup fees  
**Transaction fees:** 1.4% per transaction (African cards), 3.8% (international)  
**Documentation:** https://developer.flutterwave.com/docs

---

## 5. 🗺️ Optional Services

### 5A. Google Maps API (Optional - for static maps)

🔗 **Get Started:** https://console.cloud.google.com/  
🔗 **Enable APIs:** https://console.cloud.google.com/apis/dashboard

#### Steps:
1. Go to Google Cloud Console: https://console.cloud.google.com/
2. Create a new project or select existing
3. Enable these APIs:
   - Maps Static API: https://console.cloud.google.com/apis/library/static-maps-backend.googleapis.com
   - Places API: https://console.cloud.google.com/apis/library/places-backend.googleapis.com
4. Go to Credentials: https://console.cloud.google.com/apis/credentials
5. Click "Create Credentials" → "API Key"
6. Restrict the key (optional but recommended):
   - HTTP referrers for web
   - Application restrictions for mobile

```bash
GOOGLE_MAPS_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

**Free tier:** $200 free credits/month  
**Pricing:** https://mapsplatform.google.com/pricing/  
**Documentation:** https://developers.google.com/maps

---

### 5B. PDF.co API (Optional - PDF text extraction)

🔗 **Signup Link:** https://app.pdf.co/signup  
🔗 **API Keys:** https://app.pdf.co/api-keys

#### Steps:
1. Create account at https://app.pdf.co/signup
2. Go to API Keys: https://app.pdf.co/api-keys
3. Copy your API key

```bash
PDF_CO_API_KEY=your_pdfco_api_key_here
```

**Free tier:** 100 API calls/month  
**Paid pricing:** $9.99/month for 1,000 calls  
**Documentation:** https://apidocs.pdf.co/

---

### 5C. CloudConvert API (Optional - document conversion)

🔗 **Signup Link:** https://cloudconvert.com/register  
🔗 **API Keys:** https://cloudconvert.com/dashboard/api/v2/keys

#### Steps:
1. Create account at https://cloudconvert.com/register
2. Go to Dashboard → API: https://cloudconvert.com/dashboard/api/v2/keys
3. Click "Create new API Key"
4. Copy the key

```bash
CLOUDCONVERT_API_KEY=your_cloudconvert_api_key_here
```

**Free tier:** 25 conversions/day  
**Paid pricing:** $9/month for 500 conversions  
**Documentation:** https://cloudconvert.com/api/v2

---

### 5D. Sentry (Optional - Error Monitoring)

🔗 **Signup Link:** https://sentry.io/signup/  
🔗 **Projects:** https://sentry.io/organizations/YOUR_ORG/projects/

#### Steps:
1. Create account at https://sentry.io/signup/
2. Create a new project (Flutter/Dart)
3. Copy the DSN (Data Source Name)

```bash
SENTRY_DSN=https://xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx@o123456.ingest.sentry.io/123456
SEND_ERRORS_IN_DEBUG=false
```

**Free tier:** 5,000 errors/month  
**Paid pricing:** $26/month for 50,000 errors  
**Documentation:** https://docs.sentry.io/platforms/flutter/

---

## 6. 🔐 Security Configuration (REQUIRED)

Generate secure random keys for encryption and JWT tokens.

### Generate Keys (macOS/Linux):

```bash
# Encryption Key (32 bytes, base64 encoded)
openssl rand -base64 32

# JWT Secret (32 bytes, base64 encoded)
openssl rand -base64 32
```

### Generate Keys (Windows):

Use PowerShell:
```powershell
# Encryption Key
[Convert]::ToBase64String((1..32 | ForEach-Object { Get-Random -Maximum 256 }))

# JWT Secret
[Convert]::ToBase64String((1..32 | ForEach-Object { Get-Random -Maximum 256 }))
```

### Add to `.env.development`:

```bash
ENCRYPTION_KEY=YOUR_GENERATED_BASE64_KEY_HERE
JWT_SECRET=YOUR_GENERATED_BASE64_SECRET_HERE
```

**⚠️ Warning:** Never commit these keys to version control. Keep them secret!

---

## 7. 👨‍💼 Admin Configuration (Optional)

```bash
# Super Admin Emails (comma-separated)
SUPER_ADMIN_EMAILS=admin@yourdomain.com,owner@yourdomain.com

# Admin Notifications
ADMIN_NOTIFICATION_EMAIL=alerts@yourdomain.com

# Security Settings
ADMIN_SESSION_TIMEOUT=30              # minutes
ADMIN_MAX_LOGIN_ATTEMPTS=5
ADMIN_LOCKOUT_DURATION=15             # minutes
ADMIN_AUDIT_RETENTION_DAYS=90
ADMIN_REQUIRE_2FA=true

# IP Whitelist (comma-separated, empty = allow all)
ADMIN_IP_WHITELIST=
```

---

## Environment File Setup

### Complete `.env.development` Template

```bash
# ========================================
# FIREBASE CONFIGURATION
# ========================================
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
FIREBASE_AUTH_DOMAIN=your-project.firebaseapp.com
FIREBASE_STORAGE_BUCKET=your-project.appspot.com
FIREBASE_MESSAGING_SENDER_ID=123456789012
FIREBASE_APP_ID=1:123456789012:web:xxxxxxxxxxxxx
FIREBASE_MEASUREMENT_ID=G-XXXXXXXXXX
GOOGLE_APPLICATION_CREDENTIALS=functions/keys/serviceAccount.json
FCM_SERVER_KEY=AAAAxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx

# ========================================
# AI CONFIGURATION
# ========================================
CLAUDE_API_KEY=sk-ant-api03-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
GEMINI_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
OPENAI_API_KEY=sk-proj-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx

# AI Models
OPENAI_GPT4_MODEL=gpt-4o
OPENAI_GPT4_MINI_MODEL=gpt-4o-mini
OPENAI_GPT35_MODEL=gpt-3.5-turbo
OPENAI_VISION_MODEL=gpt-4o
OPENAI_VISION_MAX_TOKENS=800
OPENAI_TTS_MODEL=tts-1
OPENAI_TTS_VOICE=nova
OPENAI_WHISPER_MODEL=whisper-1
OPENAI_EMBEDDING_MODEL=text-embedding-3-small

# AI Tutor
AI_TUTOR_ENABLED=true
AI_TUTOR_DEFAULT_MODEL=gpt-4o-mini
AI_TUTOR_CONTEXT_MODEL=gpt-4o
AI_TUTOR_TEMPERATURE=0.7
AI_TUTOR_MAX_TOKENS=800

# Live Voice Chat
LIVE_CHAT_ENABLED=true
LIVE_CHAT_AUTO_SPEAK=true
LIVE_CHAT_AUTO_LISTEN=true
LIVE_CHAT_VOICE_MODEL=tts-1-hd
LIVE_CHAT_VOICE_TYPE=nova
LIVE_CHAT_SPEECH_RATE=1.0

# Cost Optimization
AI_ENABLE_CACHING=true
AI_CACHE_DURATION=600
AI_MAX_CONTEXT_MESSAGES=10

# ========================================
# EMAIL CONFIGURATION
# ========================================
SENDGRID_API_KEY=SG.xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
SENDGRID_FROM_EMAIL=noreply@yourdomain.com
SENDGRID_FROM_NAME=FLAIRE App
SENDGRID_REPLY_TO_EMAIL=support@yourdomain.com

EMAIL_ENABLED=true
EMAIL_PARENTAL_CONSENT_ENABLED=true
EMAIL_VERIFICATION_ENABLED=true
EMAIL_PASSWORD_RESET_ENABLED=true
EMAIL_WELCOME_ENABLED=true

APP_BASE_URL=https://yourdomain.com
PARENTAL_CONSENT_URL=https://yourdomain.com/parent-consent
EMAIL_VERIFICATION_URL=https://yourdomain.com/verify-email
PASSWORD_RESET_URL=https://yourdomain.com/reset-password

# ========================================
# SMTP CONFIGURATION (Alternative)
# ========================================
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_SENDER_EMAIL=your-email@gmail.com
SMTP_SENDER_PASSWORD=xxxx xxxx xxxx xxxx
SMTP_SENDER_NAME=FLAIRE App

# ========================================
# PAYMENT CONFIGURATION
# ========================================
ENABLE_PAYMENTS=false

# Stripe (Test Mode)
STRIPE_PUBLISHABLE_KEY=pk_test_51xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
STRIPE_SECRET_KEY=sk_test_51xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
STRIPE_WEBHOOK_SECRET=whsec_xxxxxxxxxxxxxxxxxxxxxxxxxxxxx

# Flutterwave (Test Mode)
FLUTTERWAVE_PUBLIC_KEY=FLWPUBK_TEST-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
FLUTTERWAVE_SECRET_KEY=FLWSECK_TEST-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
FLUTTERWAVE_ENCRYPTION_KEY=FLWSECK_TESTxxxxxxxx
FLUTTERWAVE_WEBHOOK_HASH=your_webhook_hash_here

# ========================================
# OPTIONAL SERVICES
# ========================================
GOOGLE_MAPS_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
PDF_CO_API_KEY=your_pdfco_api_key_here
CLOUDCONVERT_API_KEY=your_cloudconvert_api_key_here
SENTRY_DSN=https://xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx@o123456.ingest.sentry.io/123456
SEND_ERRORS_IN_DEBUG=false

# ========================================
# SECURITY CONFIGURATION
# ========================================
ENCRYPTION_KEY=YOUR_GENERATED_BASE64_KEY_HERE
JWT_SECRET=YOUR_GENERATED_BASE64_SECRET_HERE

# ========================================
# APP CONFIGURATION
# ========================================
APP_ENV=development
APP_VERSION=1.0.0
APP_NAME=Flaire

# Feature Flags
ANALYTICS_ENABLED=true
CRASHLYTICS_ENABLED=true
AI_TUTOR_ENABLED=true
OFFLINE_MODE_ENABLED=true
REAL_TIME_BATTLES_ENABLED=true
PROCTORING_ENABLED=true
SOCIAL_FEATURES_ENABLED=true

# Performance
CACHE_ENABLED=true
CACHE_DURATION=3600
MAX_CACHE_SIZE=100

# ========================================
# ADMIN CONFIGURATION
# ========================================
SUPER_ADMIN_EMAILS=admin@yourdomain.com
ADMIN_NOTIFICATION_EMAIL=alerts@yourdomain.com
ADMIN_SESSION_TIMEOUT=30
ADMIN_MAX_LOGIN_ATTEMPTS=5
ADMIN_LOCKOUT_DURATION=15
ADMIN_AUDIT_RETENTION_DAYS=90
ADMIN_REQUIRE_2FA=true
ADMIN_IP_WHITELIST=
```

---

## Testing Your Configuration

### 1. Validate Environment Variables

Run this command to check if all required keys are set:

```bash
flutter run
```

The app will log warnings for any missing keys:
- ✅ Green checkmarks = configured
- ⚠️ Yellow warnings = optional but missing
- ❌ Red errors = required but missing

### 2. Test Individual Services

#### Test Firebase Connection:
```dart
// Should connect without errors
await Firebase.initializeApp();
```

#### Test AI Services:
```dart
// Check in app logs
// You should see: "✅ Claude backend initialized"
// You should see: "✅ Gemini backend initialized"
// You should see: "✅ OpenAI backend initialized"
```

#### Test Email Service:
```dart
// Try password reset or email verification
// Check SendGrid dashboard for sent emails
```

### 3. Check Configuration Status

Navigate to Settings → Developer Options (if enabled) to see:
- API connection status
- Service availability
- Configuration warnings

---

## 💰 Cost Estimates

### Minimal Setup (Development)
- **Firebase**: Free tier (Spark plan)
- **AI Services**: $10-20/month (testing)
- **SendGrid**: Free (100 emails/day)
- **Total**: $10-20/month

### Production Setup (Small App)
- **Firebase**: $25-50/month (Blaze plan)
- **AI Services**: $50-200/month (depending on usage)
- **SendGrid**: $20/month (50,000 emails)
- **Stripe/Flutterwave**: Transaction fees only
- **Total**: $95-270/month

### Production Setup (Large App)
- **Firebase**: $200-500/month
- **AI Services**: $500-2,000/month
- **SendGrid**: $100/month (500,000 emails)
- **Payment processing**: 2-3% of revenue
- **Total**: $800-2,600/month (+ payment fees)

---

## 📚 Quick Reference Links

| Service | Signup | Dashboard | Documentation | Pricing |
|---------|--------|-----------|---------------|---------|
| **Firebase** | [Signup](https://console.firebase.google.com/) | [Console](https://console.firebase.google.com/) | [Docs](https://firebase.google.com/docs) | [Pricing](https://firebase.google.com/pricing) |
| **Claude** | [Signup](https://console.anthropic.com/) | [Console](https://console.anthropic.com/) | [Docs](https://docs.anthropic.com/) | [Pricing](https://www.anthropic.com/pricing) |
| **Gemini** | [Signup](https://ai.google.dev/) | [AI Studio](https://aistudio.google.com/) | [Docs](https://ai.google.dev/docs) | [Pricing](https://ai.google.dev/pricing) |
| **OpenAI** | [Signup](https://platform.openai.com/signup) | [Dashboard](https://platform.openai.com/) | [Docs](https://platform.openai.com/docs) | [Pricing](https://openai.com/pricing) |
| **SendGrid** | [Signup](https://signup.sendgrid.com/) | [Dashboard](https://app.sendgrid.com/) | [Docs](https://docs.sendgrid.com/) | [Pricing](https://sendgrid.com/pricing/) |
| **Stripe** | [Signup](https://dashboard.stripe.com/register) | [Dashboard](https://dashboard.stripe.com/) | [Docs](https://stripe.com/docs) | [Pricing](https://stripe.com/pricing) |
| **Flutterwave** | [Signup](https://app.flutterwave.com/signup) | [Dashboard](https://dashboard.flutterwave.com/) | [Docs](https://developer.flutterwave.com/docs) | [Pricing](https://flutterwave.com/us/pricing) |
| **Google Maps** | [Signup](https://console.cloud.google.com/) | [Console](https://console.cloud.google.com/) | [Docs](https://developers.google.com/maps) | [Pricing](https://mapsplatform.google.com/pricing/) |
| **Sentry** | [Signup](https://sentry.io/signup/) | [Dashboard](https://sentry.io/) | [Docs](https://docs.sentry.io/) | [Pricing](https://sentry.io/pricing/) |

---

## 🆘 Troubleshooting

### Common Issues

**1. Firebase initialization fails**
- ✅ Check if `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) is in the correct location
- ✅ Verify all Firebase keys in `.env.development` match Firebase console
- ✅ Ensure Firebase project has Authentication, Firestore, and Storage enabled

**2. AI requests fail**
- ✅ Check API key is correctly copied (no extra spaces)
- ✅ Verify API key has sufficient credits/balance
- ✅ Check if you're hitting rate limits (upgrade plan if needed)
- ✅ Look at app logs for specific error messages

**3. Emails not sending**
- ✅ Verify SendGrid sender email is verified
- ✅ Check SendGrid activity feed: https://app.sendgrid.com/activity
- ✅ For Gmail SMTP, ensure app password (not regular password) is used
- ✅ Check spam folder if emails not appearing in inbox

**4. Payment testing not working**
- ✅ Ensure `ENABLE_PAYMENTS=false` for testing mode
- ✅ Use Stripe test keys (starts with `pk_test_` and `sk_test_`)
- ✅ Use Flutterwave test keys (contains `_TEST`)
- ✅ Check Stripe/Flutterwave dashboard for test transactions

**5. Environment variables not loading**
- ✅ Ensure file is named exactly `.env.development` (not `.env` or `.env.dev`)
- ✅ Restart the app completely (hot restart may not reload env vars)
- ✅ Check for syntax errors (no quotes needed for values, no spaces around `=`)

---

## 🔒 Security Best Practices

1. **Never commit `.env.development` to git**
   - Already in `.gitignore`, but double-check
   - Use environment variables in CI/CD instead

2. **Use different keys for development and production**
   - Separate Firebase projects
   - Separate API keys
   - Separate payment accounts (test vs live)

3. **Rotate keys regularly**
   - Every 90 days for production
   - Immediately if compromised

4. **Restrict API keys**
   - Limit Firebase keys to specific apps
   - Add HTTP referrers for web
   - Set spending limits on AI APIs

5. **Enable 2FA everywhere possible**
   - Firebase
   - AI provider accounts
   - Payment gateways
   - Email services

---

## 📞 Support

If you need help setting up any service:

1. **Check service documentation** (links above)
2. **Search Stack Overflow** for specific errors
3. **Contact service support** (most have free support tiers)
4. **Check FLAIRE docs** in `/docs` folder
5. **Create GitHub issue** with details

---

## ✅ Checklist

Use this checklist to track your setup progress:

### Required Services
- [ ] Firebase Project created
- [ ] Firebase Authentication enabled
- [ ] Firestore Database created
- [ ] Firebase Storage enabled
- [ ] Firebase Cloud Messaging configured
- [ ] Claude API key obtained
- [ ] Gemini API key obtained
- [ ] OpenAI API key obtained
- [ ] SendGrid account created and sender verified
- [ ] Encryption key generated
- [ ] JWT secret generated

### Optional Services
- [ ] Stripe account created (test mode)
- [ ] Flutterwave account created (test mode)
- [ ] Google Maps API key obtained
- [ ] PDF.co account created
- [ ] CloudConvert account created
- [ ] Sentry project created

### Configuration
- [ ] `.env.development` file created
- [ ] All required keys added to `.env.development`
- [ ] `google-services.json` added (Android)
- [ ] `GoogleService-Info.plist` added (iOS)
- [ ] Service account JSON added to `functions/keys/`
- [ ] App runs without environment errors

---

**Last Updated:** November 30, 2025  
**Version:** 1.0.0  
**Maintainer:** FLAIRE Development Team

---

🎉 **You're all set!** Once you've completed this setup, your FLAIRE app will have all the services it needs to run properly.

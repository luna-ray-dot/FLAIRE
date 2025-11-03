# 🌐 External Services Implementation Guide

**Complete reference for all external service integrations in FLAIRE**

---

## 📋 Quick Reference

### Services Status Overview

| Service | Status | Required | Config File | API Key Source |
|---------|--------|----------|-------------|----------------|
| Firebase | ✅ Active | YES | firebase_options.dart | Auto-generated |
| OpenAI GPT-4 | ✅ Active | YES | environment_config.dart | .env |
| Stripe | ✅ Active | Optional* | environment_config.dart | .env |
| Flutterwave | ✅ Active | Optional* | environment_config.dart | .env |
| Google Gemini | ✅ Active | Optional | environment_config.dart | .env |
| Anthropic Claude | ✅ Active | Optional | environment_config.dart | .env |
| PDF.co | ✅ Active | Optional | environment_config.dart | .env |
| CloudConvert | ✅ Active | Optional | environment_config.dart | .env |
| Google Maps | ✅ Active | Optional | ai_config.dart | .env |
| Gmail API | ✅ Active | Optional | OAuth | N/A |
| YouTube API | ✅ Configured | Optional | ai_config.dart | .env |
| SendGrid | ✅ Active | Optional | Cloud Functions | Server-side |

*Required if ENABLE_PAYMENTS=true

---

## 🔧 Service Implementation Details

### 1. Firebase (REQUIRED)

**Purpose:** Authentication, Database (Firestore), Storage, Cloud Functions

**Configuration:**
- **File:** `lib/firebase_options.dart` (auto-generated)
- **API Key:** Hardcoded (by design - client-safe)
- **Security:** Enforced via Firestore/Storage rules

**Usage:**
```dart
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

**Services Used:**
- Firebase Authentication (Email, Google, Apple)
- Cloud Firestore (Real-time database)
- Cloud Storage (File uploads)
- Cloud Functions (Server-side logic)
- Firebase Analytics
- Firebase Crashlytics

**Documentation:** https://firebase.google.com/

---

### 2. OpenAI GPT-4 (REQUIRED)

**Purpose:** AI Tutor, Course Generation, Chatbot, Content Analysis

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Key:** `OPENAI_API_KEY` from .env
- **Getter:** `EnvironmentConfig.openAIApiKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/chatgpt_service.dart';

final chatGPT = ChatGPTService(
  apiKey: EnvironmentConfig.openAIApiKey,
);

final response = await chatGPT.chat(
  message: "Explain calculus",
  conversationHistory: history,
);
```

**Services Used:**
- `ChatGPTService` - Basic chat completion
- `ChatGPTServiceV2` - Streaming responses
- `AdvancedAIService` - Multi-model support
- `AdaptiveLearningService` - Course generation

**Models:** GPT-4, GPT-4-Turbo, GPT-3.5-Turbo

**Documentation:** https://platform.openai.com/docs

**Get API Key:** https://platform.openai.com/api-keys

---

### 3. Stripe (OPTIONAL - Payments)

**Purpose:** Payment processing (subscriptions, one-time payments)

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Keys:**
  - `STRIPE_PUBLISHABLE_KEY` (client-side)
  - `STRIPE_SECRET_KEY` (server-side/Cloud Functions)
- **Getters:**
  - `EnvironmentConfig.stripePublishableKey`
  - `EnvironmentConfig.stripeSecretKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/stripe_service.dart';

final stripe = StripeService(
  publishableKey: EnvironmentConfig.stripePublishableKey,
  secretKey: EnvironmentConfig.stripeSecretKey,
);

final paymentIntent = await stripe.createPaymentIntent(
  amount: 999, // $9.99
  currency: 'usd',
);
```

**Features Implemented:**
- Subscription management
- One-time payments
- Payment history
- Refunds
- Webhooks (Cloud Functions)

**Testing Mode:**
- Set `ENABLE_PAYMENTS=false` in environment
- Free tier access for all users
- No actual charges

**Documentation:** https://stripe.com/docs

**Get API Key:** https://dashboard.stripe.com/apikeys

---

### 4. Flutterwave (OPTIONAL - Payments)

**Purpose:** Alternative payment processor (Africa-focused)

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Keys:**
  - `FLUTTERWAVE_PUBLIC_KEY` (client-side)
  - `FLUTTERWAVE_SECRET_KEY` (server-side)
- **Getters:**
  - `EnvironmentConfig.flutterwavePublicKey`
  - `EnvironmentConfig.flutterwaveSecretKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/flutterwave_service.dart';

final flutterwave = FlutterwaveService(
  publicKey: EnvironmentConfig.flutterwavePublicKey,
  secretKey: EnvironmentConfig.flutterwaveSecretKey,
);

final payment = await flutterwave.initializePayment(
  amount: 999,
  currency: 'NGN',
);
```

**Documentation:** https://developer.flutterwave.com/docs

**Get API Key:** https://dashboard.flutterwave.com/settings/apis

---

### 5. Google Gemini (OPTIONAL - AI)

**Purpose:** Alternative AI backend for image generation and chat

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Key:** `GEMINI_API_KEY` from .env
- **Getter:** `EnvironmentConfig.geminiApiKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/ai/gemini_backend.dart';

final gemini = GeminiBackend(
  apiKey: EnvironmentConfig.geminiApiKey,
);

final response = await gemini.chat(
  message: "Explain photosynthesis",
);
```

**Fallback:** If not configured, falls back to OpenAI

**Models:** Gemini Pro, Gemini Pro Vision, Imagen 2

**Documentation:** https://ai.google.dev/docs

**Get API Key:** https://makersuite.google.com/app/apikey

---

### 6. Anthropic Claude (OPTIONAL - AI)

**Purpose:** Alternative AI backend for chat and analysis

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Key:** `CLAUDE_API_KEY` from .env
- **Getter:** `EnvironmentConfig.claudeApiKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/ai/claude_backend.dart';

final claude = ClaudeBackend(
  apiKey: EnvironmentConfig.claudeApiKey,
);

final response = await claude.chat(
  message: "Explain quantum mechanics",
);
```

**Fallback:** If not configured, falls back to OpenAI

**Models:** Claude 3 Opus, Claude 3 Sonnet, Claude 3 Haiku

**Documentation:** https://docs.anthropic.com/

**Get API Key:** https://console.anthropic.com/

---

### 7. PDF.co (OPTIONAL - Document Processing)

**Purpose:** PDF text extraction and OCR

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Key:** `PDF_CO_API_KEY` from .env
- **Getter:** `EnvironmentConfig.pdfCoApiKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/document_upload_service.dart';

final docService = DocumentUploadService();

final text = await docService.extractTextFromPDF(
  pdfUrl: fileUrl,
);
```

**Features:**
- PDF to text extraction
- OCR for scanned documents
- Table extraction
- Form field extraction

**Fallback:** Basic PDF parsing (limited functionality)

**Documentation:** https://apidocs.pdf.co/

**Get API Key:** https://app.pdf.co/

---

### 8. CloudConvert (OPTIONAL - Document Processing)

**Purpose:** Document format conversion (DOCX → PDF)

**Configuration:**
- **File:** `lib/config/environment_config.dart`
- **API Key:** `CLOUDCONVERT_API_KEY` from .env
- **Getter:** `EnvironmentConfig.cloudConvertApiKey`

**Usage:**
```dart
import '../config/environment_config.dart';
import '../services/document_upload_service.dart';

final docService = DocumentUploadService();

final pdfUrl = await docService.convertDocxToPdf(
  docxUrl: fileUrl,
);
```

**Supported Conversions:**
- DOCX → PDF
- DOC → PDF
- TXT → PDF
- HTML → PDF

**Fallback:** Request user to upload PDF directly

**Documentation:** https://cloudconvert.com/api/v2

**Get API Key:** https://cloudconvert.com/dashboard/api/v2/keys

---

### 9. Google Maps (OPTIONAL - Location)

**Purpose:** Maps, location search, directions

**Configuration:**
- **File:** `lib/config/ai_config.dart`
- **API Key:** `MAPS_API_KEY` from .env
- **Getter:** `AIConfig.mapsAPIKey`

**Usage:**
```dart
import '../config/ai_config.dart';
import '../services/maps_service.dart';

final maps = MapsService();

// Search places
final places = await maps.searchPlaces('libraries near me');

// Get directions
final directions = await maps.getDirections(
  origin: 'New York, NY',
  destination: 'Boston, MA',
);

// Geocode address
final coords = await maps.geocodeAddress('1600 Amphitheatre Parkway');
```

**APIs Used:**
- Places API (search, details, nearby)
- Directions API
- Geocoding API
- Reverse Geocoding API

**Fallback:** Location features disabled

**Documentation:** https://developers.google.com/maps/documentation

**Get API Key:** https://console.cloud.google.com/apis/credentials

---

### 10. Gmail API (OPTIONAL - Email)

**Purpose:** Send/receive emails via Gmail

**Configuration:**
- **Authentication:** OAuth2 via Google Sign-In
- **No API Key Required:** Uses OAuth tokens

**Usage:**
```dart
import '../services/gmail_service.dart';

final gmail = GmailService();

// Initialize with OAuth
final success = await gmail.initialize();

// Send email
await gmail.sendEmail(
  to: 'student@example.com',
  subject: 'Course Materials',
  body: 'Here are your study materials...',
);

// Get inbox
final messages = await gmail.getInboxMessages(maxResults: 10);
```

**OAuth Scopes Required:**
- `https://www.googleapis.com/auth/gmail.send`
- `https://www.googleapis.com/auth/gmail.readonly`
- `https://www.googleapis.com/auth/gmail.compose`

**Fallback:** Email features disabled

**Documentation:** https://developers.google.com/gmail/api

**Setup:** Configure OAuth consent screen in Google Cloud Console

---

### 11. YouTube Data API (OPTIONAL)

**Purpose:** Video integration and management

**Configuration:**
- **File:** `lib/config/ai_config.dart`
- **API Key:** `YOUTUBE_API_KEY` from .env
- **Getter:** `AIConfig.youtubeAPIKey`

**Status:** ✅ Configured (service implementation TBD)

**Planned Features:**
- Educational video search
- Video playlist management
- Video metadata extraction
- Transcript extraction

**Documentation:** https://developers.google.com/youtube/v3

**Get API Key:** https://console.cloud.google.com/apis/credentials

---

### 12. SendGrid (OPTIONAL - Email)

**Purpose:** Transactional email delivery

**Configuration:**
- **Location:** Firebase Cloud Functions (server-side)
- **API Key:** Stored in Firebase Functions config
- **Client:** No API key needed

**Usage:**
```dart
import '../services/email_service.dart';

final emailService = EmailService();

await emailService.sendWelcomeEmail(
  to: 'newuser@example.com',
  userName: 'John Doe',
);
```

**Email Types:**
- Welcome emails
- Password reset
- Course completion certificates
- Subscription confirmations
- Payment receipts

**Fallback:** Email features disabled

**Documentation:** https://docs.sendgrid.com/

**Get API Key:** https://app.sendgrid.com/settings/api_keys

---

## 🔐 Environment Setup

### .env File Template

Create a `.env` file in the project root with these variables:

```bash
# ============================================
# REQUIRED SERVICES
# ============================================

# Firebase (auto-configured via firebase_options.dart)
FIREBASE_API_KEY=your-firebase-api-key

# OpenAI (REQUIRED for AI features)
OPENAI_API_KEY=sk-your-openai-api-key-here

# ============================================
# PAYMENT SERVICES (Optional)
# ============================================

# Stripe
STRIPE_PUBLISHABLE_KEY=pk_test_your-stripe-publishable-key
STRIPE_SECRET_KEY=sk_test_your-stripe-secret-key

# Flutterwave
FLUTTERWAVE_PUBLIC_KEY=FLWPUBK_TEST-your-flutterwave-public-key
FLUTTERWAVE_SECRET_KEY=FLWSECK_TEST-your-flutterwave-secret-key

# Payment Mode (set to false for testing without charges)
ENABLE_PAYMENTS=false

# ============================================
# AI SERVICES (Optional - fallback to OpenAI)
# ============================================

# Google Gemini
GEMINI_API_KEY=your-gemini-api-key-here

# Anthropic Claude
CLAUDE_API_KEY=sk-ant-your-claude-api-key-here

# Hugging Face
HUGGINGFACE_API_KEY=hf_your-huggingface-api-key-here

# ============================================
# DOCUMENT PROCESSING (Optional)
# ============================================

# PDF.co (PDF text extraction, OCR)
PDF_CO_API_KEY=your-pdfco-api-key-here

# CloudConvert (DOCX to PDF conversion)
CLOUDCONVERT_API_KEY=your-cloudconvert-api-key-here

# ============================================
# GOOGLE SERVICES (Optional)
# ============================================

# Google Maps
GOOGLE_MAPS_API_KEY=AIza-your-google-maps-api-key
MAPS_API_KEY=AIza-your-google-maps-api-key

# YouTube Data API
YOUTUBE_API_KEY=AIza-your-youtube-api-key

# Gmail API (uses OAuth, no API key needed)
# Configure in Google Cloud Console

# ============================================
# EMAIL SERVICE (Optional)
# ============================================

# SendGrid (configured in Firebase Cloud Functions)
SENDGRID_API_KEY=SG.your-sendgrid-api-key
```

### Security Checklist

- [ ] `.env` file is in `.gitignore`
- [ ] Never commit `.env` to version control
- [ ] Use separate API keys for development/staging/production
- [ ] Rotate API keys quarterly
- [ ] Monitor API usage for anomalies
- [ ] Set up billing alerts on all services

---

## 🧪 Testing Without API Keys

### Minimum Configuration for Testing

You can test FLAIRE with just these keys:

```bash
FIREBASE_API_KEY=your-firebase-key
OPENAI_API_KEY=sk-your-openai-key
ENABLE_PAYMENTS=false
```

All other services will gracefully degrade:
- Payment features → Free tier only
- Alternative AI backends → Falls back to OpenAI
- Document processing → Basic parsing
- Maps/Gmail → Features disabled

---

## 📊 Cost Estimates

### Monthly Costs (Approximate)

| Service | Free Tier | Paid Usage | Est. Monthly Cost |
|---------|-----------|------------|-------------------|
| Firebase | 10GB storage, 50K reads/day | Pay-as-you-go | $5-50 |
| OpenAI | N/A | $0.01-0.03 per 1K tokens | $20-200 |
| Stripe | First $1M free | 2.9% + $0.30 per transaction | Based on revenue |
| Flutterwave | N/A | 3.8% per transaction | Based on revenue |
| Gemini | 60 requests/min free | Pay-as-you-go | $0-20 |
| Claude | N/A | Variable pricing | $0-50 |
| PDF.co | 100 requests/month | $0.10 per request | $0-10 |
| CloudConvert | 25 conversions/day | $0.008 per conversion | $0-10 |
| Google Maps | $200 credit/month | Pay-as-you-go | $0-20 |
| Gmail API | Free (OAuth) | N/A | $0 |
| YouTube API | 10,000 units/day | Pay-as-you-go | $0 |
| SendGrid | 100 emails/day | $0.0006 per email | $0-10 |

**Total Estimated Range:** $25-400/month (varies by usage)

---

## 🚀 Production Deployment Checklist

### Before Going Live

1. **Environment Variables**
   - [ ] All production API keys added to hosting platform
   - [ ] Separate keys for staging and production
   - [ ] Remove test/sandbox keys

2. **Firebase Configuration**
   - [ ] Firestore security rules configured
   - [ ] Storage security rules configured
   - [ ] App bundle ID restrictions enabled
   - [ ] Domain restrictions enabled (web)
   - [ ] Authentication methods configured

3. **Payment Services**
   - [ ] Switch to production API keys
   - [ ] Set `ENABLE_PAYMENTS=true`
   - [ ] Test payment flows end-to-end
   - [ ] Configure webhooks in Stripe/Flutterwave dashboards
   - [ ] Set up refund policies

4. **AI Services**
   - [ ] Monitor usage and set budget alerts
   - [ ] Implement rate limiting
   - [ ] Configure content moderation
   - [ ] Test fallback mechanisms

5. **Monitoring**
   - [ ] Set up Firebase Analytics
   - [ ] Configure Crashlytics
   - [ ] Enable API usage monitoring
   - [ ] Set up cost alerts

---

## 📚 Additional Resources

### Documentation Links
- [EnvironmentConfig Implementation](lib/config/environment_config.dart)
- [AIConfig Implementation](lib/config/ai_config.dart)
- [Environment Validator](lib/config/env_validator.dart)
- [API Key Audit Report](API_KEY_AUDIT_REPORT.md)

### Support
For implementation questions, refer to the service-specific documentation or contact the development team.

---

**Last Updated:** $(date)
**Maintained By:** FLAIRE Development Team

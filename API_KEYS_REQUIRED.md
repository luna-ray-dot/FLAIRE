# FLAIRE App - Complete API Keys Reference Guide
**Generated:** October 17, 2025

## 📋 Overview
This document lists ALL API keys, credentials, and configurations required by the FLAIRE education app.

---

## 🔥 **1. FIREBASE CONFIGURATION** (REQUIRED ✅)

### Firebase Project Details
```env
FIREBASE_PROJECT_ID=maxx-a1e63
FIREBASE_API_KEY=AIzaSyAzsoxknpYyz2ay-WCxyIl_simdNuGnPR4
FIREBASE_AUTH_DOMAIN=maxx-a1e63.firebaseapp.com
FIREBASE_STORAGE_BUCKET=maxx-a1e63.firebasestorage.app
FIREBASE_MESSAGING_SENDER_ID=875756370813
FIREBASE_APP_ID=1:875756370813:android:32467f7ab3391a89d8aa14
FIREBASE_MEASUREMENT_ID=G-XXXXX
```

### Firebase Services Used:
- ✅ **Authentication** - User login/signup
- ✅ **Firestore Database** - Real-time data storage
- ✅ **Cloud Storage** - File uploads (PDFs, images)
- ✅ **Cloud Messaging (FCM)** - Push notifications
- ✅ **Analytics** - User behavior tracking
- ✅ **Crashlytics** - Error reporting

### Firebase Server Keys:
```env
FCM_SERVER_KEY=AIzaSyA-duckXIruoVJCIZ-OdMqmhrTgB1ijpSQ
GOOGLE_APPLICATION_CREDENTIALS=functions/keys/serviceAccount.json
```

### Emulator Configuration (Development):
```env
FIRESTORE_EMULATOR_HOST=localhost:8080
FIREBASE_AUTH_EMULATOR_HOST=localhost:9099
FIREBASE_STORAGE_EMULATOR_HOST=localhost:9199
```

**Where to Get:** [Firebase Console](https://console.firebase.google.com/)
- Create project → Project Settings → General
- Download `google-services.json` for Android
- Download `GoogleService-Info.plist` for iOS

---

## 🤖 **2. OPENAI / CHATGPT** (REQUIRED ✅)

```env
OPENAI_API_KEY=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
```

### Used For:
- ✅ **AI Tutor** - Conversational AI assistance
- ✅ **Study Plan Generation** - Personalized learning paths
- ✅ **Content Summarization** - Document analysis
- ✅ **Question Generation** - Quiz creation
- ✅ **Text Analysis** - Study material processing
- ✅ **Streaming Chat** - Real-time AI responses

### Models Used:
- `gpt-4-turbo-preview` (primary)
- `gpt-3.5-turbo` (fallback)

**Where to Get:** [OpenAI Platform](https://platform.openai.com/api-keys)
- Sign up → API Keys → Create new secret key
- Billing → Add payment method (required for production)

**Cost Estimate:** $0.01-0.03 per 1K tokens (~750 words)

---

## 🎨 **3. GOOGLE GEMINI API** (OPTIONAL - Image Generation)

```env
GEMINI_API_KEY=your_gemini_api_key_here
```

### Used For:
- ⚠️ **Imagen 2** - AI image generation (optional feature)
- ⚠️ **Multimodal AI** - Vision + Text analysis

**Where to Get:** [Google AI Studio](https://makersuite.google.com/app/apikey)
- Enable Gemini API → Generate API key

**Status:** Optional - app works without it, but image generation features disabled

---

## 🤗 **4. HUGGING FACE API** (OPTIONAL - Video/Animation)

```env
HUGGINGFACE_API_KEY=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
```

### Used For:
- ⚠️ **Univideo/AnimateDiff** - Video generation
- ⚠️ **Image Animation** - Animated learning content
- ⚠️ **Alternative AI Models** - Fallback for OpenAI

### Models Used:
- `ByteDance/Animatediff`
- `stabilityai/stable-video-diffusion-img2vid-xt`

**Where to Get:** [Hugging Face Settings](https://huggingface.co/settings/tokens)
- Create account → Settings → Access Tokens → New token

**Status:** Optional - for advanced multimedia features

---

## 📺 **5. YOUTUBE DATA API** (OPTIONAL - Video Integration)

```env
YOUTUBE_API_KEY=AIzaSyA-MeUGakE9n_89yLGoqtrCx-WNghNZbFM
```

### Used For:
- ⚠️ **Educational Video Search** - Find study materials
- ⚠️ **Video Recommendations** - Curated content
- ⚠️ **Embed YouTube Videos** - In-app video player

**Where to Get:** [Google Cloud Console](https://console.cloud.google.com/)
- APIs & Services → Enable YouTube Data API v3 → Credentials → Create API key

**Quota:** 10,000 units/day (free tier)

---

## 📧 **6. GMAIL API** (OPTIONAL - Email Features)

```env
GMAIL_API_KEY=AQ.Ab8RN6KM8BnYnLXnv9RILEFF6tJGdVnVPQS-rgOLyUH-lt_UrQ
```

### Used For:
- ⚠️ **Email Notifications** - Send study reminders
- ⚠️ **Document Sharing** - Email study materials
- ⚠️ **OAuth Login** - Google Sign-In

**Where to Get:** [Google Cloud Console](https://console.cloud.google.com/)
- APIs & Services → Enable Gmail API → Credentials → OAuth 2.0 Client

**Status:** Optional - for email integration features

---

## 🗺️ **7. GOOGLE MAPS API** (OPTIONAL - Location Features)

```env
MAPS_API_KEY=AIzaSyDDRSPuCJi__L2SRzNh9i8nVmJs2FagRcw
```

### Used For:
- ⚠️ **Study Group Locations** - Find nearby study groups
- ⚠️ **Campus Maps** - Navigate school/university
- ⚠️ **Library Finder** - Locate study spaces

**Where to Get:** [Google Cloud Console](https://console.cloud.google.com/)
- APIs & Services → Enable Maps SDK for Android/iOS → Credentials

**Status:** Optional - for location-based features

---

## 🔐 **8. SECURITY & ENCRYPTION** (REQUIRED ✅)

```env
ENCRYPTION_KEY=0fMTnwhyV+pD78anBKo4nP8bVZ11s2+agKFjYUqPQg8=
JWT_SECRET=8q86quOQsOu1NCTqumR851XA5qVpvDPMo7wLiiUJ2VQ=
```

### Used For:
- ✅ **Data Encryption** - Secure user data (must be 32 characters)
- ✅ **JWT Tokens** - Secure authentication
- ✅ **Password Hashing** - Secure credentials

**How to Generate:**
```bash
# Encryption Key (32 bytes base64)
openssl rand -base64 32

# JWT Secret (32 bytes base64)
openssl rand -base64 32
```

**⚠️ CRITICAL:** Never commit these to version control!

---

## 📄 **9. DOCUMENT PROCESSING APIs** (OPTIONAL)

### PDF.co API
```env
PDF_CO_API_KEY=YOUR_PDF_CO_API_KEY
```
- Used for: PDF text extraction
- Where: [PDF.co](https://pdf.co/)

### CloudConvert API
```env
CLOUDCONVERT_API_KEY=YOUR_CLOUDCONVERT_API_KEY
```
- Used for: DOCX/PDF conversions
- Where: [CloudConvert](https://cloudconvert.com/)

**Status:** Optional - fallback document processing

---

## ⚙️ **10. APP CONFIGURATION**

```env
# App Identity
APP_ENV=development
APP_VERSION=1.0.0
APP_NAME=Flaire

# Analytics
ANALYTICS_ENABLED=true
CRASHLYTICS_ENABLED=true

# Performance
CACHE_ENABLED=true
CACHE_DURATION=3600
MAX_CACHE_SIZE=100
MAX_FILE_SIZE_MB=10

# Feature Flags
AI_TUTOR_ENABLED=true
OFFLINE_MODE_ENABLED=true
REAL_TIME_BATTLES_ENABLED=true
PROCTORING_ENABLED=true
SOCIAL_FEATURES_ENABLED=true
```

---

## 📊 **API KEY PRIORITY MATRIX**

### ✅ **CRITICAL (App won't run without these):**
1. **FIREBASE_API_KEY** - Core authentication & database
2. **FIREBASE_PROJECT_ID** - Firebase project identifier
3. **OPENAI_API_KEY** - AI tutor & study features
4. **ENCRYPTION_KEY** - Data security
5. **JWT_SECRET** - Authentication tokens

### ⚠️ **IMPORTANT (Major features disabled without):**
6. **FCM_SERVER_KEY** - Push notifications
7. **FIREBASE_STORAGE_BUCKET** - File uploads

### 💡 **OPTIONAL (Enhanced features):**
8. **GEMINI_API_KEY** - AI image generation
9. **HUGGINGFACE_API_KEY** - Video/animation features
10. **YOUTUBE_API_KEY** - Video integration
11. **GMAIL_API_KEY** - Email features
12. **MAPS_API_KEY** - Location features
13. **PDF_CO_API_KEY** - Advanced PDF processing
14. **CLOUDCONVERT_API_KEY** - Document conversions

---

## 🔧 **SETUP INSTRUCTIONS**

### Step 1: Create `.env` file
```bash
cd /home/kali/Desktop/FLAIRE
cp env.example .env
```

### Step 2: Edit `.env` with your API keys
```bash
nano .env  # or use your preferred editor
```

### Step 3: Verify configuration
```bash
flutter pub get
flutter analyze --no-pub
```

### Step 4: Run the app
```bash
flutter run
```

---

## 📁 **FILES CONTAINING API KEYS**

### Configuration Files:
- ✅ `.env` - Main environment variables (NEVER commit!)
- ✅ `.env.development` - Development environment
- ✅ `env.example` - Example template (safe to commit)
- ✅ `lib/config/environment_config.dart` - Config loader
- ✅ `lib/config/ai_config.dart` - AI service configs
- ✅ `android/app/google-services.json` - Firebase Android config
- ✅ `ios/Runner/GoogleService-Info.plist` - Firebase iOS config

### Code References:
- `lib/services/ai_service.dart` - OpenAI integration
- `lib/services/chatgpt_service_v2.dart` - ChatGPT streaming
- `lib/services/study_plan_service.dart` - Study plan AI
- `lib/services/ai_file_analysis_service.dart` - Document processing

---

## 🔒 **SECURITY BEST PRACTICES**

### ✅ DO:
- Store API keys in `.env` files
- Use environment variables
- Add `.env` to `.gitignore`
- Rotate keys regularly
- Use separate keys for dev/prod
- Enable API key restrictions (IP, domain)
- Monitor API usage/billing

### ❌ DON'T:
- Commit API keys to Git
- Share keys in Slack/Discord
- Use production keys in development
- Hard-code keys in source files
- Store keys in screenshots
- Use same key across multiple projects

---

## 💰 **COST ESTIMATES (Monthly)**

### Free Tier Limits:
- **Firebase:** 1GB storage, 10GB/month transfer (FREE)
- **OpenAI:** Pay-as-you-go (~$5-50/month depending on usage)
- **Gemini:** 60 requests/minute (FREE tier available)
- **Hugging Face:** Rate limited (FREE tier available)
- **YouTube API:** 10,000 units/day (FREE)
- **Gmail API:** 1 billion quota units/day (FREE)

### Estimated Monthly Cost:
- **Minimum (Essential features only):** $5-10/month
- **Typical (Most features enabled):** $20-50/month
- **Heavy Usage (1000+ active users):** $100-500/month

---

## 🆘 **TROUBLESHOOTING**

### "OPENAI_API_KEY not set" Warning
```bash
# Add to .env:
OPENAI_API_KEY=sk-proj-YOUR_KEY_HERE
```

### "FIREBASE_PROJECT_ID environment variable is required"
```bash
# Add to .env:
FIREBASE_PROJECT_ID=your-project-id
```

### "Unknown Kotlin JVM target: 21" (FIXED ✅)
- Kotlin upgraded to 2.1.0
- Run: `flutter clean && flutter pub get`

### API Key Not Working
1. Check key is valid (no extra spaces)
2. Verify billing enabled (OpenAI)
3. Check API restrictions (IP/domain)
4. Confirm API is enabled in cloud console

---

## 📞 **SUPPORT & DOCUMENTATION**

### Official Documentation:
- [Firebase Docs](https://firebase.google.com/docs)
- [OpenAI API Docs](https://platform.openai.com/docs)
- [Google AI Studio](https://ai.google.dev/)
- [Hugging Face Docs](https://huggingface.co/docs)
- [YouTube API Docs](https://developers.google.com/youtube/v3)

### Quick Links:
- Firebase Console: https://console.firebase.google.com/
- OpenAI Platform: https://platform.openai.com/
- Google Cloud Console: https://console.cloud.google.com/

---

## ✅ **CURRENT STATUS**

- ✅ Kotlin upgraded to 2.1.0
- ✅ Flutter analyze: No issues found!
- ✅ All TODOs resolved
- ✅ 5 core services implemented
- ✅ Ready for deployment

**Last Updated:** October 17, 2025
**App Version:** 1.0.0
**Status:** Production Ready 🚀

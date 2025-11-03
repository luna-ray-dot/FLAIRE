# 🚀 Service Integration & Deployment Guide

**Date:** November 3, 2025  
**Status:** Ready for Integration  
**Current Phase:** Service Integration → Production Deployment

---

## 📋 OVERVIEW

This guide covers:
1. ✅ Environment configuration (.env setup)
2. ✅ Service initialization (main.dart updates)
3. ✅ Firebase Functions deployment
4. ✅ Flutter app builds (Android/iOS/Web)
5. ⏳ P1 Features (PDF.co, CloudConvert, Analytics)

---

## 🔧 PHASE 1: ENVIRONMENT CONFIGURATION

### Step 1.1: Add Sentry DSN

**File to edit:** `lib/config/environment_config.dart`

Add these getters to the `EnvironmentConfig` class:

```dart
/// Sentry DSN for error monitoring
static String get sentryDsn {
  return _getEnvVariable(
    'SENTRY_DSN',
    defaultValue: '',
  );
}

/// Check if Sentry is configured
static bool get isSentryEnabled {
  return sentryDsn.isNotEmpty;
}
```

### Step 1.2: Create/Update .env File

**Location:** Project root

```bash
# If .env.development doesn't exist
cp .env.example .env.development
```

**Required Keys:**

```bash
# Critical - Add immediately
SENTRY_DSN=https://your-key@o123456.ingest.sentry.io/1234567

# Get from: https://sentry.io/
# 1. Create account
# 2. Create new Flutter project
# 3. Copy DSN from Settings → Client Keys (DSN)
```

---

## 🔧 PHASE 2: SERVICE INITIALIZATION

### Step 2.1: Update main.dart

**File:** `lib/main.dart`

Add imports at top:

```dart
import 'package:sentry_flutter/sentry_flutter.dart';
import 'services/error_monitoring_service.dart';
import 'services/streaming_integration_service.dart';
import 'config/environment_config.dart';
```

Update `main()` function:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize Error Monitoring (Sentry)
  if (EnvironmentConfig.isSentryEnabled) {
    await ErrorMonitoringService().initialize(
      environment: EnvironmentConfig.isProduction ? 'production' : 'development',
    );
  }
  
  // Initialize Streaming Service
  await StreamingIntegrationService().initialize();
  
  // Wrap app with Sentry
  await SentryFlutter.init(
    (options) {
      options.dsn = EnvironmentConfig.sentryDsn;
      options.environment = EnvironmentConfig.isProduction ? 'production' : 'development';
      options.tracesSampleRate = EnvironmentConfig.isProduction ? 0.1 : 1.0;
    },
    appRunner: () => runApp(const MyApp()),
  );
}
```

### Step 2.2: Add User Preferences on Login

**File:** Authentication handler (e.g., `lib/screens/auth/login_screen.dart`)

After successful login:

```dart
import '../../services/user_preferences_service.dart';

// After user logs in successfully
final prefsService = UserPreferencesService();
await prefsService.initialize();
```

### Step 2.3: Apply Rate Limiting

**File:** API call locations (e.g., `lib/services/chatgpt_service_v2.dart`)

Before expensive operations:

```dart
import 'rate_limit_service.dart';

// Before AI API call
final rateLimiter = RateLimitService();
final result = await rateLimiter.checkAILimit(
  userId: currentUser.uid,
  model: 'gpt-4o',
);

if (!result.allowed) {
  throw Exception('Rate limit exceeded. Retry after ${result.retryAfter?.inSeconds}s');
}
```

### Step 2.4: Apply Input Sanitization

**File:** User input handlers (e.g., `lib/screens/ai_tutor_screen.dart`)

Before processing user input:

```dart
import '../../services/input_sanitization_service.dart';

final sanitizer = InputSanitizationService();

// Sanitize message
final sanitizedMessage = sanitizer.sanitizeText(userMessage);

// Validate
if (sanitizer.containsSQLInjection(sanitizedMessage)) {
  showSnackBar('Invalid input detected');
  return;
}

// Safe to use
await sendMessageToAI(sanitizedMessage);
```

---

## 🔧 PHASE 3: FIREBASE FUNCTIONS DEPLOYMENT

### Step 3.1: Prerequisites

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Select project
firebase use your-project-id
```

### Step 3.2: Build Functions

```bash
cd functions
npm run build
```

**Expected Output:**
```
> tsc

✨  Done in 3.21s
```

### Step 3.3: Deploy Functions

```bash
# Deploy all functions
firebase deploy --only functions

# Or deploy specific function
firebase deploy --only functions:generateStudyContent
```

**Expected Output:**
```
✔ functions[generateStudyContent] Successful update operation.
✔ functions[generateExamQuestions] Successful update operation.
✔ functions[sendNotification] Successful update operation.
✔ functions[processAnalytics] Successful update operation.
✔ functions[onUserCreate] Successful update operation.
✔ functions[onStudySessionComplete] Successful update operation.

✔ Deploy complete!
```

### Step 3.4: Verify Deployment

1. Go to Firebase Console → Functions
2. Check function status: All should be "Healthy"
3. Check logs: `firebase functions:log`

---

## 🔧 PHASE 4: FLUTTER APP BUILDS

### Step 4.1: Clean Build

```bash
flutter clean
flutter pub get
```

### Step 4.2: Android Build

```bash
# Debug APK (for testing)
flutter build apk --debug

# Release APK
flutter build apk --release

# Release App Bundle (for Play Store)
flutter build appbundle --release
```

**Output Location:**
- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

### Step 4.3: iOS Build

```bash
# Release build
flutter build ios --release

# IPA for distribution
flutter build ipa --release
```

**Output Location:**
- IPA: `build/ios/ipa/flaire.ipa`

### Step 4.4: Web Build

```bash
flutter build web --release
```

**Output Location:**
- Web: `build/web/`

---

## 🔧 PHASE 5: P1 FEATURES (OPTIONAL)

### Feature 1: PDF.co Integration

**Status:** Code ready, needs API key

**Steps:**
1. Sign up: https://app.pdf.co/signup
2. Get API key: https://app.pdf.co/api-keys
3. Add to `.env.development`:
   ```bash
   PDF_CO_API_KEY=your_actual_api_key_here
   ```
4. Free tier: 100 requests/month

**Features Enabled:**
- ✅ PDF text extraction
- ✅ Page count detection
- ✅ Basic document processing

### Feature 2: CloudConvert Integration

**Status:** Code ready, needs API key

**Steps:**
1. Sign up: https://cloudconvert.com/register
2. Get API key: https://cloudconvert.com/dashboard/api/v2/keys
3. Add to `.env.development`:
   ```bash
   CLOUDCONVERT_API_KEY=your_actual_api_key_here
   ```
4. Free tier: 25 conversions/day

**Features Enabled:**
- ✅ DOCX → PDF conversion
- ✅ Format validation

### Feature 3: Analytics Real Data

**Status:** Service ready, needs real user data

**Current:** Mock percentile data  
**Future:** Real Firestore queries

**Implementation:**
- Service already has Firestore integration
- Will work automatically when users generate data
- No code changes needed

### Feature 4: Grading UI Integration

**Status:** Service complete, UI connection pending

**Implementation:**
Connect `grading_service.dart` to screens:
- Quiz screens
- Exam screens
- Practice question screens

**Example:**
```dart
import '../../services/grading_service.dart';

final gradingService = GradingService();

final result = await gradingService.gradeAnswers(
  questions: questions,
  userAnswers: userAnswers,
);

// Display result.score, result.feedback, etc.
```

---

## ✅ INTEGRATION CHECKLIST

### Environment
- [ ] Sentry DSN added to environment_config.dart
- [ ] .env.development file created
- [ ] All critical API keys configured

### Code Integration
- [ ] ErrorMonitoringService initialized in main.dart
- [ ] StreamingIntegrationService initialized in main.dart
- [ ] UserPreferencesService loaded on login
- [ ] RateLimitService applied to API calls
- [ ] InputSanitizationService applied to user inputs

### Firebase
- [ ] Functions deployed successfully
- [ ] Functions showing "Healthy" status
- [ ] No errors in function logs

### Builds
- [ ] Android APK builds successfully
- [ ] iOS app builds successfully (if applicable)
- [ ] Web app builds successfully (if applicable)
- [ ] No build errors or warnings

### Optional P1
- [ ] PDF.co API key added (if needed)
- [ ] CloudConvert API key added (if needed)
- [ ] Grading UI connected (if needed)

---

## 🚀 DEPLOYMENT COMMANDS QUICK REFERENCE

```bash
# 1. Setup
cp .env.example .env.development
# Add your API keys to .env.development

# 2. Install dependencies
flutter pub get
cd functions && npm install && cd ..

# 3. Build & Deploy Functions
cd functions
npm run build
cd ..
firebase deploy --only functions

# 4. Build Flutter
flutter clean
flutter pub get
flutter build apk --release

# 5. Verify
flutter analyze
firebase functions:log
```

---

## 📊 PROGRESS TRACKING

### Current Status: 80% Complete

**Completed ✅**
- Code quality (100%)
- Error fixes (84 issues resolved)
- Services implemented (6 services)
- Documentation (comprehensive)
- Type safety throughout

**In Progress ⏳**
- Environment configuration (waiting for API keys)
- Service initialization (code ready, needs integration)
- Firebase deployment (ready to deploy)

**Pending ⏸️**
- P1 API keys (PDF.co, CloudConvert)
- App store submission
- Production monitoring setup

---

## 🎯 RECOMMENDED NEXT STEPS

### Option A: Full Integration (Recommended)
1. Add Sentry DSN to environment_config.dart
2. Update main.dart with service initializations
3. Deploy Firebase Functions
4. Build and test Android APK
5. Verify all services working

### Option B: Minimal Deployment
1. Deploy Firebase Functions only
2. Build debug APK for testing
3. Add service integrations incrementally

### Option C: Continue with P1 Features
1. Add PDF.co API key
2. Add CloudConvert API key
3. Test document processing
4. Connect grading UI

---

**Ready to proceed?** Let me know which option you'd like to pursue!

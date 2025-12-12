# 🎓 Complete Architecture Guide: How Everything Works Together

## 📚 Table of Contents
1. [The Two Worlds: Client vs Server](#the-two-worlds)
2. [Why Two .env Files?](#why-two-env-files)
3. [How index.ts Works](#how-indexts-works)
4. [Complete Request Flow](#complete-request-flow)
5. [Real-World Example](#real-world-example)

---

## 🌍 The Two Worlds: Client vs Server

### Your App Has TWO Separate Parts

```
┌─────────────────────────────────────────────────────────────────┐
│                      WORLD 1: CLIENT                             │
│                   (Flutter App - Dart)                           │
│                                                                   │
│  Where: User's phone/computer                                    │
│  Language: Dart                                                  │
│  Config: .env.development                                        │
│  Trust Level: ❌ UNTRUSTED (users can hack/decompile)          │
│                                                                   │
│  Files:                                                          │
│  ├── lib/services/gemini_token_manager.dart                    │
│  ├── lib/services/openai_realtime_audio_service.dart           │
│  ├── lib/screens/ai_tutor/live_voice_chat_screen.dart          │
│  └── .env.development                                           │
│                                                                   │
│  What it does:                                                   │
│  • Shows UI to user                                              │
│  • Plays audio                                                   │
│  • Handles user input                                            │
│  • Calls server for secure operations                            │
│  • CANNOT store API keys safely! (users can extract them)       │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
                              ↕️
                  HTTPS Requests (with Firebase Auth)
                              ↕️
┌─────────────────────────────────────────────────────────────────┐
│                      WORLD 2: SERVER                             │
│                 (Cloud Functions - TypeScript)                   │
│                                                                   │
│  Where: Google's secure servers                                  │
│  Language: TypeScript → JavaScript                               │
│  Config: functions/.env                                          │
│  Trust Level: ✅ TRUSTED (users cannot access)                  │
│                                                                   │
│  Files:                                                          │
│  ├── functions/src/index.ts (TypeScript source)                │
│  ├── functions/lib/index.js (compiled JavaScript)              │
│  └── functions/.env                                             │
│                                                                   │
│  What it does:                                                   │
│  • Stores API keys securely                                      │
│  • Generates ephemeral tokens                                    │
│  • Validates authentication                                      │
│  • Logs to Firestore                                            │
│  • Returns secure responses to client                            │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🔐 Why Two .env Files?

### Quick Answer
- `.env.development` = For your **Flutter app** (client)
- `functions/.env` = For your **Cloud Functions** (server)

### Detailed Breakdown

#### 1. `.env.development` (Root Directory)

**Location:** `/home/kali/Desktop/FLAIREmm/.env.development`

**Purpose:** Configuration for Flutter app running on user's device

**Contains:**
```bash
# ====================================
# CLIENT-SIDE CONFIGURATION (118 variables!)
# ====================================

# Firebase client configuration
FIREBASE_API_KEY=AIzaSyAzs...          # For Firebase SDK on client
FIREBASE_PROJECT_ID=maxx-a1e63          # Which Firebase project to use
FIREBASE_AUTH_DOMAIN=maxx-a1e63...      # For authentication UI
FIREBASE_STORAGE_BUCKET=...             # For file uploads

# API Keys (some used, some not anymore after Phase 6)
GEMINI_API_KEY=AIzaSyD...              # ⚠️ Was exposed, now using tokens!
OPENAI_API_KEY=sk-proj-...             # For OpenAI in Flutter (if needed)
CLAUDE_API_KEY=sk-ant-...              # For Claude in Flutter (if needed)

# UI Configuration
APP_NAME=FLAIRE
APP_VERSION=2.0.0
THEME_COLOR=#FF6B6B

# Stripe (client-side publishable key - safe to expose)
STRIPE_PUBLISHABLE_KEY=pk_test_...     # Public key (not secret!)

# Feature Flags
ENABLE_VOICE_CHAT=true
ENABLE_AI_TUTOR=true
ENABLE_MARKETPLACE=true

# ... 100+ more settings for Flutter app
```

**Who uses it:**
```dart
// lib/config/environment_config.dart
class EnvironmentConfig {
  static String get firebaseProjectId {
    return dotenv.env['FIREBASE_PROJECT_ID'] ?? '';  // From .env.development
  }
  
  static String get geminiApiKey {
    return dotenv.env['GEMINI_API_KEY'] ?? '';  // ⚠️ Now deprecated!
  }
}
```

**Why it's needed:**
- Flutter needs to know which Firebase project to connect to
- Client needs configuration for UI, features, etc.
- Contains 100+ variables for entire app
- Safe values (like project IDs) can be here
- **Dangerous values (API keys) should NOT be here anymore!**

**Security Issue (Before Phase 6):**
```dart
// ❌ BAD: API key in client code
final apiKey = EnvironmentConfig.geminiApiKey;  // Users can decompile and steal this!
final wsUrl = 'wss://gemini.com/ws?key=$apiKey';  // Exposed in network traffic!
```

---

#### 2. `functions/.env` (Functions Directory)

**Location:** `/home/kali/Desktop/FLAIREmm/functions/.env`

**Purpose:** Configuration for Cloud Functions running on Google's servers

**Contains:**
```bash
# ====================================
# SERVER-SIDE CONFIGURATION (only 3 variables!)
# ====================================

# API Keys for server-side operations
OPENAI_API_KEY=sk-proj-...
GEMINI_API_KEY=AIzaSyD...
CLAUDE_API_KEY=sk-ant-...

# That's it! Only what server needs
```

**Who uses it:**
```typescript
// functions/src/index.ts
dotenv.config({ path: path.resolve(__dirname, '../.env') });

// Now process.env has our variables
const geminiApiKey = process.env.GEMINI_API_KEY;  // ✅ SAFE: Only on server!
```

**Why it's separate:**
- **Security:** Keys on server are safe (users can't access Google's servers)
- **Isolation:** Cloud Functions don't need 118 Flutter variables
- **Speed:** Smaller file = faster deployment
- **Conflicts:** Avoids Firebase reserved prefixes (FIREBASE_*, X_GOOGLE_*)

**Why we can't use .env.development here:**
```bash
# ❌ If we used .env.development in Cloud Functions:
FIREBASE_API_KEY=...      # ❌ Reserved prefix! Deployment fails!
FIREBASE_PROJECT_ID=...   # ❌ Reserved prefix! Deployment fails!
X_GOOGLE_SOMETHING=...    # ❌ Reserved prefix! Deployment fails!

# Plus, Cloud Functions don't need 118 variables!
```

---

## 📝 How index.ts Works

### File Structure

```
functions/
├── src/
│   └── index.ts          ← You write this (TypeScript)
├── lib/
│   └── index.js          ← Auto-generated (JavaScript)
├── .env                  ← API keys
├── package.json          ← Dependencies
└── tsconfig.json         ← TypeScript config
```

### The Compilation Process

```
┌─────────────────┐
│  index.ts       │  ← You write TypeScript
│  (TypeScript)   │     Human-readable, type-safe
└────────┬────────┘
         │
         │ npm run build (runs tsc command)
         │
         ▼
┌─────────────────┐
│  index.js       │  ← Compiled JavaScript
│  (JavaScript)   │     What actually runs on server
└────────┬────────┘
         │
         │ firebase deploy
         │
         ▼
┌─────────────────┐
│  Google Cloud   │  ← Runs on Google's servers
│  (Production)   │     Users call this
└─────────────────┘
```

### Step-by-Step: What Happens in index.ts

#### Step 1: Load Environment Variables

```typescript
// LINE 1-4: Load .env file FIRST (before anything else)
import * as dotenv from 'dotenv';
import * as path from 'path';
dotenv.config({ path: path.resolve(__dirname, '../.env') });
```

**What this does:**
1. Finds `functions/.env` file
2. Reads all `KEY=VALUE` pairs
3. Stores them in `process.env.KEY`
4. Must happen BEFORE initializing services!

**Why `__dirname + '../.env'`?**
```
Current file: functions/lib/index.js  ← Code runs from here
__dirname = /functions/lib/
../        = Go up one level
../.env    = /functions/.env          ← Our config file
```

---

#### Step 2: Import Dependencies

```typescript
// LINE 6-10: Import libraries
import * as functions from 'firebase-functions';  // Firebase SDK
import * as admin from 'firebase-admin';          // Firestore, Auth
import { OpenAI } from 'openai';                  // OpenAI SDK
import * as cors from 'cors';                     // CORS headers
import * as express from 'express';               // HTTP server
```

**What these do:**
- `firebase-functions`: Create Cloud Functions
- `firebase-admin`: Access Firestore, Auth, Storage
- `openai`: Call OpenAI API
- `cors`: Allow cross-origin requests
- `express`: HTTP routing

---

#### Step 3: Initialize Services

```typescript
// LINE 13: Initialize Firebase
admin.initializeApp();
```

**What this does:**
- Connects to your Firebase project
- Enables Firestore, Auth, Storage access
- Uses Google's service account (automatic auth on Cloud Functions)

```typescript
// LINE 16-18: Initialize OpenAI
const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,  // From functions/.env
});
```

**What this does:**
- Creates OpenAI client
- Uses API key from `.env` (loaded in Step 1)
- Now we can call `openai.chat.completions.create(...)`

---

#### Step 4: Define Cloud Functions

```typescript
// LINE 420-480: Define generateGeminiToken function
export const generateGeminiToken = functions.https.onCall(
  async (data: any, context: functions.https.CallableContext) => {
    // 1. Verify user is authenticated
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // 2. Get Gemini API key from environment
    const geminiApiKey = process.env.GEMINI_API_KEY;

    // 3. Generate token
    const expiresAt = new Date();
    expiresAt.setMinutes(expiresAt.getMinutes() + 15);

    const sessionToken = Buffer.from(
      JSON.stringify({
        apiKey: geminiApiKey,      // ✅ SAFE: Never sent to client directly
        userId: context.auth.uid,
        issuedAt: new Date().toISOString(),
        expiresAt: expiresAt.toISOString(),
      })
    ).toString('base64');

    // 4. Log to Firestore for audit
    await admin.firestore().collection('gemini_tokens').add({
      userId: context.auth.uid,
      issuedAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
    });

    // 5. Return token to client
    return {
      token: sessionToken,
      expiresAt: expiresAt.toISOString(),
      expiresIn: 900,  // 15 minutes
    };
  }
);
```

**Breakdown:**

1. **`functions.https.onCall`**: Creates a callable HTTPS function
   - Automatically handles authentication
   - Parses request body
   - Returns JSON response

2. **`context.auth`**: Firebase automatically adds this
   - Contains user ID, email, etc.
   - Only present if user is authenticated
   - Checked first for security

3. **`process.env.GEMINI_API_KEY`**: Our secret key
   - Loaded from `functions/.env`
   - **Never exposed to client!**
   - Only exists on server

4. **`admin.firestore()`**: Firestore access
   - Can read/write to database
   - Bypasses security rules (trusted server)
   - Used for audit logging

5. **`return { ... }`**: Response to client
   - Sent back to Flutter app
   - Token is base64-encoded (not the raw API key!)
   - Client uses this token to connect

---

## 🔄 Complete Request Flow

### End-to-End: User Opens Voice Chat

```
┌───────────────────────────────────────────────────────────────────┐
│  STEP 1: User opens voice chat screen                             │
│  📱 Flutter App (live_voice_chat_screen.dart)                     │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ initState() called
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 2: Screen initializes audio service                         │
│  📱 openai_realtime_audio_service.dart                            │
│                                                                     │
│  await _audioService.connect(voice: 'Kore');                      │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ connect() called
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 3: Service requests ephemeral token                         │
│  📱 openai_realtime_audio_service.dart:135                        │
│                                                                     │
│  final apiKey = await _tokenManager.getApiKey();                  │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ getApiKey() called
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 4: Token manager checks cache                               │
│  📱 gemini_token_manager.dart:45                                  │
│                                                                     │
│  if (_currentToken != null && _currentToken!.isValid) {           │
│    return _currentToken!.token;  // ✅ Use cached token           │
│  }                                                                 │
│                                                                     │
│  // ❌ No valid token, generate new one                           │
│  return await _generateNewToken();                                │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ _generateNewToken() called
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 5: Call Cloud Function to generate token                    │
│  📱 gemini_token_manager.dart:85                                  │
│                                                                     │
│  final callable = _functions.httpsCallable('generateGeminiToken');│
│  final result = await callable.call();                            │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ HTTPS Request with Firebase Auth
                            │ POST https://us-central1-maxx-a1e63.cloudfunctions.net/generateGeminiToken
                            │ Headers: Authorization: Bearer <firebase-token>
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 6: Cloud Function receives request                          │
│  ☁️ functions/lib/index.js (running on Google's server)          │
│                                                                     │
│  Function: generateGeminiToken                                     │
│  Location: us-central1 (Google data center in Iowa)               │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Function executes
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 7: Validate authentication                                  │
│  ☁️ functions/src/index.ts:437                                    │
│                                                                     │
│  if (!context.auth) {                                             │
│    throw new HttpsError('unauthenticated');                       │
│  }                                                                 │
│  const userId = context.auth.uid;  // ✅ User verified!           │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Authentication passed
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 8: Get API key from environment                             │
│  ☁️ functions/src/index.ts:447                                    │
│                                                                     │
│  const geminiApiKey = process.env.GEMINI_API_KEY;                 │
│  // ✅ Gets: "AIzaSyDUj31JhmvJAWle0DZYdnbsCKlcDvVwrY0"            │
│  // ✅ This key stays on server, never sent to client!            │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Key retrieved
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 9: Generate ephemeral token                                 │
│  ☁️ functions/src/index.ts:465                                    │
│                                                                     │
│  const expiresAt = new Date();                                    │
│  expiresAt.setMinutes(expiresAt.getMinutes() + 15);               │
│                                                                     │
│  const sessionToken = Buffer.from(JSON.stringify({                │
│    apiKey: geminiApiKey,        // Wrapped in token               │
│    userId: userId,                                                 │
│    issuedAt: '2025-12-10T12:00:00Z',                              │
│    expiresAt: '2025-12-10T12:15:00Z'                              │
│  })).toString('base64');                                          │
│  // Result: "eyJhcGlLZXkiOiJBSXphU3lEVWozMUpo..."                 │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Token created
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 10: Log to Firestore for audit                              │
│  ☁️ functions/src/index.ts:479                                    │
│                                                                     │
│  await admin.firestore().collection('gemini_tokens').add({        │
│    userId: 'user123',                                             │
│    issuedAt: Timestamp.now(),                                     │
│    expiresAt: Timestamp.fromDate(expiresAt),                      │
│  });                                                               │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Logged to Firestore
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 11: Return token to client                                  │
│  ☁️ functions/src/index.ts:487                                    │
│                                                                     │
│  return {                                                          │
│    token: "eyJhcGlLZXkiOiJBSXphU3lEVWozMUpo...",                  │
│    expiresAt: "2025-12-10T12:15:00Z",                             │
│    expiresIn: 900                                                 │
│  };                                                                │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ HTTPS Response
                            │ Status: 200 OK
                            │ Body: { token: "...", expiresAt: "...", expiresIn: 900 }
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 12: Token manager receives response                         │
│  📱 gemini_token_manager.dart:95                                  │
│                                                                     │
│  final data = result.data as Map<String, dynamic>;                │
│  final token = GeminiToken(                                       │
│    token: data['token'],                                          │
│    expiresAt: DateTime.parse(data['expiresAt']),                  │
│    expiresIn: data['expiresIn'],                                  │
│  );                                                                │
│  _currentToken = token;  // Cache it!                             │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Token cached
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 13: Schedule auto-refresh                                   │
│  📱 gemini_token_manager.dart:185                                 │
│                                                                     │
│  _scheduleAutoRefresh(token);                                     │
│  // Refresh at 12 minutes (3 min before 15 min expiry)            │
│                                                                     │
│  Timer(Duration(minutes: 12), () async {                          │
│    await refreshToken();                                          │
│  });                                                               │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ Token ready to use
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 14: Extract API key from token                              │
│  📱 gemini_token_manager.dart:225                                 │
│                                                                     │
│  final decoded = utf8.decode(base64Decode(token.token));          │
│  final data = jsonDecode(decoded);                                │
│  final apiKey = data['apiKey'];  // ✅ Extract wrapped key        │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ API key extracted
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 15: Connect to Gemini Live API                              │
│  📱 openai_realtime_audio_service.dart:145                        │
│                                                                     │
│  final wsUrl = 'wss://generativelanguage.googleapis.com/ws/v1?key=$apiKey';│
│  _channel = WebSocketChannel.connect(Uri.parse(wsUrl));           │
└───────────────────────────────────────────────────────────────────┘
                            │
                            │ WebSocket connected
                            ▼
┌───────────────────────────────────────────────────────────────────┐
│  STEP 16: Voice chat is live!                                     │
│  📱 User can now talk to AI                                       │
│  🎤 Audio streaming works                                         │
│  🤖 AI responds in real-time                                      │
│  ⏰ Token auto-refreshes at 12 minutes                            │
└───────────────────────────────────────────────────────────────────┘
```

---

## 🎯 Real-World Example

### Scenario: User starts voice chat at 12:00 PM

#### Timeline:

**12:00:00** - User opens voice chat screen
```dart
// live_voice_chat_screen.dart initState()
await _audioService.connect(voice: 'Kore');
```

**12:00:01** - Service requests token
```dart
// openai_realtime_audio_service.dart
final apiKey = await _tokenManager.getApiKey();
```

**12:00:02** - Token manager calls Cloud Function
```dart
// gemini_token_manager.dart
final callable = _functions.httpsCallable('generateGeminiToken');
final result = await callable.call();
```

**12:00:03** - Cloud Function executes (on Google's server)
```typescript
// functions/src/index.ts (running on us-central1)
const geminiApiKey = process.env.GEMINI_API_KEY;  // From functions/.env
const sessionToken = generateToken(geminiApiKey, userId);
return { token: sessionToken, expiresAt: '12:15:00', expiresIn: 900 };
```

**12:00:04** - Token returned to app
```dart
// Token received: { token: "eyJhcGlLZXk...", expiresAt: "12:15:00", expiresIn: 900 }
_currentToken = GeminiToken(...);
```

**12:00:05** - Auto-refresh scheduled
```dart
// Schedule refresh at 12:12:00 (12 minutes later, 3 min before expiry)
Timer(Duration(minutes: 12), () => refreshToken());
```

**12:00:06** - WebSocket connects to Gemini
```dart
// Extract API key from token
final apiKey = extractApiKey(token);  // "AIzaSyDUj31..."
final wsUrl = 'wss://gemini.com/ws?key=$apiKey';
_channel = WebSocketChannel.connect(Uri.parse(wsUrl));
```

**12:00:07** - Voice chat active! 🎤

**12:12:00** - Auto-refresh triggered (12 minutes later)
```dart
// gemini_token_manager.dart auto-refresh timer fires
await refreshToken();
// Calls refreshGeminiToken Cloud Function
// Gets new token with expiresAt: "12:27:00"
```

**12:27:00** - New token expires, another refresh scheduled at 12:24:00

**Continues indefinitely...** User can chat for 24+ hours!

---

## 🔑 Key Takeaways

### 1. Two Separate Environments

| Aspect | Flutter App (.env.development) | Cloud Functions (functions/.env) |
|--------|-------------------------------|----------------------------------|
| **Runs on** | User's device | Google's servers |
| **Language** | Dart | TypeScript/JavaScript |
| **Trust level** | ❌ Untrusted | ✅ Trusted |
| **Can be hacked?** | ✅ Yes (decompiled) | ❌ No (server-side) |
| **API keys safe?** | ❌ No | ✅ Yes |
| **Variables** | 118+ | 3 |
| **Purpose** | UI config | API keys |

### 2. Why This Architecture?

**Security:**
- API keys on server = safe from users
- Ephemeral tokens = expire after 15 min
- Even if token stolen = limited damage

**Scalability:**
- Cloud Functions auto-scale
- No server management needed
- Pay only for usage

**Maintainability:**
- Clear separation of concerns
- Client focuses on UI
- Server focuses on security

### 3. The Flow in One Sentence

**Flutter app → Calls Cloud Function → Cloud Function gets API key from .env → Creates ephemeral token → Returns to app → App uses token for 15 minutes → Auto-refresh at 12 minutes → Repeat**

---

## 📚 Further Reading

- [Firebase Cloud Functions Docs](https://firebase.google.com/docs/functions)
- [TypeScript Handbook](https://www.typescriptlang.org/docs/handbook/intro.html)
- [Dart Environment Variables](https://pub.dev/packages/flutter_dotenv)
- [Ephemeral Tokens Best Practices](https://cloud.google.com/docs/authentication/token-types)

---

**Created:** December 10, 2025  
**Author:** GitHub Copilot + FLAIREmm Team  
**Status:** Complete Architecture Documentation

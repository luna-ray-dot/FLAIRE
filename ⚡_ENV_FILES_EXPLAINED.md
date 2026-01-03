# 📚 Why Flutter Uses `.env.development` but Functions Use `.env`

**Question:** Why are we not using `.env.development` in Cloud Functions, but rather `.env`?

**Answer:** Different deployment contexts require different environment file strategies.

---

## 🏗️ Architecture Overview

```
FLAIRE Project
├── / (root)
│   ├── .env                    ← For Flutter app (currently used)
│   └── .env.development        ← For Flutter app (should be used)
│
└── /functions
    ├── .env                    ← For Cloud Functions ✅
    └── .env.example            ← Template
```

---

## 🎯 Current Configuration

### **1. Flutter App (Mobile/Desktop)**

**Location:** `/lib/main.dart` (line 43)

```dart
// ✅ Load .env.development before anything else
await dotenv.load(fileName: '.env.development');
```

**Why `.env.development`?**
- Flutter app runs on **development devices** (your phone, simulator, desktop)
- Contains **development-specific** configuration
- Includes **full API keys** for testing
- **Local development only** - never deployed to production

### **2. Cloud Functions (Backend)**

**Location:** `/functions/src/index.ts` (line 4)

```typescript
// Load environment variables from .env file
import * as dotenv from 'dotenv';
import * as path from 'path';
dotenv.config({ path: path.resolve(__dirname, '../.env') });
```

**Why `.env` (not `.env.development`)?**
- Cloud Functions run on **Google Cloud servers** (production environment)
- Deployed to **Firebase hosting** (shared infrastructure)
- Uses **single environment** (no separate dev/prod files on server)
- Environment variables managed by **Firebase Functions config** in production

---

## 🔍 Why The Difference?

| Aspect | Flutter App | Cloud Functions |
|--------|-------------|-----------------|
| **Runs On** | Your local device | Google Cloud servers |
| **Context** | Development only | Production deployment |
| **API Keys** | Full access for testing | Secured via Firebase config |
| **File Used** | `.env.development` | `.env` (local), `firebase config` (production) |
| **Purpose** | Local development | Backend services |

---

## 🚨 The Current Problem

**Your Flutter app is configured to load `.env.development`, but you were modifying `.env`!**

### **What Happened:**

```dart
// main.dart says:
await dotenv.load(fileName: '.env.development');  // ← Loads THIS file

// But you updated:
.env  // ← App doesn't read this file!

// Result:
App kept using old keys from .env.development
```

### **The Fix We Applied:**

```bash
# Copied all keys from .env.development to .env
cp .env.development .env

# But this doesn't help Flutter app because it reads .env.development!
# That's why app needs full restart - to reload .env.development
```

---

## ✅ Correct Configuration

### **Option 1: Keep Current Setup** (Recommended)

**Flutter uses `.env.development` (as configured in main.dart):**

```dart
// lib/main.dart line 43:
await dotenv.load(fileName: '.env.development');  // ✅ Correct
```

**Cloud Functions use `.env`:**

```typescript
// functions/src/index.ts line 4:
dotenv.config({ path: path.resolve(__dirname, '../.env') });  // ✅ Correct
```

**Action Required:**
- ✅ Keep modifying `.env.development` for Flutter app changes
- ✅ Keep modifying `functions/.env` for Cloud Functions changes
- ✅ They are separate because they run in different environments

### **Option 2: Change Flutter to Use `.env`**

If you want Flutter to use `.env` instead:

**Change lib/main.dart line 43:**

```dart
// FROM:
await dotenv.load(fileName: '.env.development');

// TO:
await dotenv.load(fileName: '.env');
```

**But this is NOT recommended because:**
- `.env.development` clearly indicates development environment
- Separates dev keys from production config
- Standard convention in many frameworks

---

## 📝 Best Practice: Correct Workflow

### **When Changing Flutter App API Keys:**

```bash
# Edit the correct file:
nano .env.development

# Then FULL RESTART (not hot reload):
flutter run
```

### **When Changing Cloud Functions API Keys:**

```bash
# Edit functions .env:
nano functions/.env

# Redeploy functions:
cd functions
npm run deploy
```

---

## 🔐 Production Deployment

### **Flutter App (Production Build):**

```bash
# Production builds should use environment variables from:
# 1. --dart-define flags at build time
# 2. Firebase Remote Config (runtime)
# 3. Secure backend proxy (AIProxyService)

# Build command example:
flutter build apk --dart-define=ENVIRONMENT=production
```

### **Cloud Functions (Production):**

```bash
# Set production secrets using Firebase CLI:
firebase functions:config:set openai.api_key="sk-..."
firebase functions:config:set claude.api_key="sk-ant-..."

# Deploy with production config:
firebase deploy --only functions
```

**Production keys are NOT in `.env` files!**

---

## 🐛 Why Your Issue Happened

### **Timeline:**

1. ✅ Your paid API keys were in `.env.development`
2. ✅ Flutter app configured to load `.env.development`
3. ❌ You saw error and assumed app loads `.env`
4. ❌ We copied `.env.development` → `.env`
5. ⚠️ App still loads `.env.development`, not `.env`!
6. ✅ Full restart required to reload `.env.development`

### **Root Cause:**

```
App was correctly configured, but we fixed the WRONG file!

Should have verified: Which file does Flutter load?
Answer in main.dart: .env.development

Fix: Either modify .env.development OR change main.dart to load .env
```

---

## 🔧 Immediate Fix Options

### **Option A: Use .env.development** (Recommended - Already Configured)

```dart
// lib/main.dart line 43 (CURRENT - NO CHANGE NEEDED):
await dotenv.load(fileName: '.env.development');
```

**Action:** Your `.env.development` already has working keys, just restart app!

### **Option B: Switch to .env** (Requires Code Change)

**Change main.dart:**

```dart
// lib/main.dart line 43:
await dotenv.load(fileName: '.env');  // Changed from .env.development
```

**Then restart app**

---

## ✅ Recommended Solution

**Keep current configuration - just use the right file:**

1. **Flutter app** → Edit `.env.development` ✅ (already has your keys)
2. **Cloud Functions** → Edit `functions/.env` ✅
3. **Full restart** after any .env changes ✅

**Why this is better:**
- Clear separation between development and production
- Standard convention (`.env.development` = dev environment)
- Already configured correctly in main.dart
- No code changes needed

---

## 📊 Current Status

```bash
# Flutter Configuration (main.dart):
✅ Loads: .env.development

# Your API Keys Location:
✅ .env.development - HAS valid keys (OpenAI, Claude)
✅ .env - ALSO has valid keys (we copied them)

# Problem:
⚠️ App loads .env.development but you thought it loads .env
⚠️ Hot reload doesn't reload ANY .env file
⚠️ Need full restart to reload .env.development
```

---

## 🎯 Action Required NOW

**Since your app loads `.env.development` (not `.env`):**

```bash
# 1. Verify .env.development has correct keys:
grep "^OPENAI_API_KEY=" .env.development | head -c 40
grep "^CLAUDE_API_KEY=" .env.development | head -c 40

# 2. FULL RESTART (Ctrl+C then flutter run):
flutter run

# 3. Test document upload - should work completely!
```

---

## 📚 Summary

**Question:** Why functions use `.env` but app uses `.env.development`?

**Answer:**
- **Different environments** = different files
- **Flutter app** runs locally → uses `.env.development` (development config)
- **Cloud Functions** run on servers → uses `.env` (server config)
- **This is correct behavior** and standard practice
- **Your issue:** Not about which file, but about needing full restart!

---

**Next Step:** Full restart your Flutter app (Ctrl+C → flutter run) and it will work! 🚀

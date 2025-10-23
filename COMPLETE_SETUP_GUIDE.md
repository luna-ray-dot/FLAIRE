# 🚀 Complete FLAIRE Setup Guide - Step by Step

## 📋 Overview

This guide will walk you through **4 critical setup tasks** in order. Follow each step carefully.

**Total Time Required**: ~60-75 minutes  
**Difficulty**: Medium  
**Prerequisites**: Access to Google Cloud Console & Firebase Console

---

## ✅ Setup Checklist

- [ ] **Task 1**: Add Google Maps API Key (Android) - 15 minutes
- [ ] **Task 2**: Download GoogleService-Info.plist (iOS) - 5 minutes
- [ ] **Task 3**: Update REVERSED_CLIENT_ID (iOS) - 5 minutes
- [ ] **Task 4**: Complete Gmail OAuth Setup - 45 minutes

---

# 🗺️ TASK 1: Add Google Maps API Key (Android)

**⏱️ Time**: ~15 minutes  
**Why**: Without this, Google Maps won't work on Android

## Step 1.1: Open Google Cloud Console

1. Go to: **https://console.cloud.google.com/**
2. Sign in with your Google account
3. Click the project dropdown at the top
4. Select: **maxx-a1e63**

```
┌─────────────────────────────────┐
│ Google Cloud Console            │
│                                 │
│ Select Project: maxx-a1e63  ▼  │
└─────────────────────────────────┘
```

## Step 1.2: Enable Maps SDK for Android

1. In the left sidebar, click **"APIs & Services"** → **"Library"**
2. In the search bar, type: `Maps SDK for Android`
3. Click on **"Maps SDK for Android"**
4. Click the blue **"ENABLE"** button (if not already enabled)
5. Wait 30-60 seconds for it to activate

```
┌────────────────────────────────────────┐
│ Maps SDK for Android                   │
│                                        │
│ [  ENABLE  ]  or  [ ✓ API ENABLED ]   │
└────────────────────────────────────────┘
```

## Step 1.3: Create API Key

1. In the left sidebar, click **"APIs & Services"** → **"Credentials"**
2. Click **"+ CREATE CREDENTIALS"** at the top
3. Select **"API key"** from the dropdown
4. A popup will show your new API key

```
┌───────────────────────────────────────────┐
│ API key created                           │
│                                           │
│ Your API key:                             │
│ AIzaSyC...................................│
│                                           │
│ [ Copy ]  [ Restrict Key ]  [ Close ]    │
└───────────────────────────────────────────┘
```

5. **IMPORTANT**: Click **"Copy"** to copy the API key
6. Click **"Restrict Key"** (recommended for security)

## Step 1.4: Restrict API Key (Security Best Practice)

1. In the "API restrictions" section:
   - Select **"Restrict key"**
   - Check **"Maps SDK for Android"**
   
2. In the "Application restrictions" section:
   - Select **"Android apps"**
   - Click **"+ Add an item"**
   - Enter package name: `com.flaire.app` (or your actual package name)
   - Enter SHA-1 fingerprint (optional for now, needed for production)

3. Click **"SAVE"** at the bottom

## Step 1.5: Add API Key to AndroidManifest.xml

1. Open your terminal/code editor
2. Open file: `android/app/src/main/AndroidManifest.xml`
3. Find line ~110 (press Ctrl+G in most editors to go to line)
4. Look for this:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE" />
```

5. Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your actual API key:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="AIzaSyC..." />
```

6. **Save the file** (Ctrl+S or Cmd+S)

## Step 1.6: Verify

Run this command to verify the change:

```bash
grep -n "com.google.android.geo.API_KEY" android/app/src/main/AndroidManifest.xml
```

You should see your actual API key (not the placeholder).

✅ **Task 1 Complete!** Google Maps will now work on Android.

---

# 🍎 TASK 2: Download GoogleService-Info.plist (iOS)

**⏱️ Time**: ~5 minutes  
**Why**: Required for Firebase and Google Sign-In to work on iOS

## Step 2.1: Open Firebase Console

1. Go to: **https://console.firebase.google.com/**
2. Click on your project: **maxx-a1e63**

```
┌─────────────────────────────┐
│ Your Firebase projects      │
│                             │
│  📦 maxx-a1e63              │
│     Click here              │
└─────────────────────────────┘
```

## Step 2.2: Navigate to iOS App Settings

1. In the project overview, look for the iOS app icon (🍎)
2. If you don't see an iOS app, click **"Add app"** → **"iOS"**
3. Click the **gear icon** ⚙️ next to your iOS app
4. Select **"Project settings"**

```
Project Overview
├─ 🤖 Android app
├─ 🍎 iOS app  ← Click the gear icon ⚙️ here
└─ 🌐 Web app
```

## Step 2.3: Download the Config File

1. Scroll down to **"Your apps"** section
2. Find your iOS app
3. Click **"GoogleService-Info.plist"** download button

```
┌──────────────────────────────────────┐
│ iOS app                              │
│ Bundle ID: com.flaire.app            │
│                                      │
│ [ GoogleService-Info.plist ↓ ]      │
│                                      │
└──────────────────────────────────────┘
```

4. The file will download to your **Downloads** folder

## Step 2.4: Add File to Your Project

### Option A: Using Terminal (Easier)

```bash
# Navigate to your project
cd /home/kali/Desktop/FLAIRE

# Copy the downloaded file to iOS Runner directory
cp ~/Downloads/GoogleService-Info.plist ios/Runner/

# Verify it's there
ls -la ios/Runner/GoogleService-Info.plist
```

### Option B: Using File Manager

1. Open your **Downloads** folder
2. Find **GoogleService-Info.plist**
3. Copy the file
4. Navigate to: `/home/kali/Desktop/FLAIRE/ios/Runner/`
5. Paste the file there

## Step 2.5: Add to Xcode Project (If Using Xcode)

If you're using Xcode on macOS:

1. Open Xcode
2. Open your project: `ios/Runner.xcworkspace`
3. Drag `GoogleService-Info.plist` into the **Runner** folder in Xcode
4. Check **"Copy items if needed"**
5. Check **"Runner"** target
6. Click **"Finish"**

## Step 2.6: Verify

Run this command to verify:

```bash
cat ios/Runner/GoogleService-Info.plist | grep -A 1 "REVERSED_CLIENT_ID"
```

You should see something like:
```xml
<key>REVERSED_CLIENT_ID</key>
<string>com.googleusercontent.apps.123456789-abc...</string>
```

**✅ Task 2 Complete!** Keep this file open - you'll need it for Task 3.

---

# 🔑 TASK 3: Update REVERSED_CLIENT_ID (iOS)

**⏱️ Time**: ~5 minutes  
**Why**: Required for Google Sign-In OAuth to work on iOS

## Step 3.1: Copy REVERSED_CLIENT_ID

From the previous task, you should have `GoogleService-Info.plist` open.

Run this command to extract the REVERSED_CLIENT_ID:

```bash
cat ios/Runner/GoogleService-Info.plist | grep -A 1 "REVERSED_CLIENT_ID" | tail -n 1 | sed 's/.*<string>\(.*\)<\/string>.*/\1/'
```

**Copy the output** (it looks like: `com.googleusercontent.apps.123456789-abc...`)

Or manually:
1. Open `ios/Runner/GoogleService-Info.plist` in a text editor
2. Search for `REVERSED_CLIENT_ID`
3. Copy the value (the long string starting with `com.googleusercontent.apps.`)

```xml
<key>REVERSED_CLIENT_ID</key>
<string>com.googleusercontent.apps.123456789-abc...</string>
         ↑ Copy this entire string ↑
```

## Step 3.2: Update Info.plist

1. Open file: `ios/Runner/Info.plist`
2. Press Ctrl+F (or Cmd+F) and search for: `YOUR-CLIENT-ID`
3. You'll find this around line 130:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
        </array>
    </dict>
</array>
```

4. Replace `YOUR-CLIENT-ID` with the actual value you copied (keep `com.googleusercontent.apps.` prefix)

**BEFORE**:
```xml
<string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
```

**AFTER**:
```xml
<string>com.googleusercontent.apps.123456789-abc...</string>
```

5. **Save the file** (Ctrl+S or Cmd+S)

## Step 3.3: Verify

Run this command to verify:

```bash
grep -A 2 "CFBundleURLSchemes" ios/Runner/Info.plist | grep "com.googleusercontent.apps"
```

You should see your actual REVERSED_CLIENT_ID (not "YOUR-CLIENT-ID").

✅ **Task 3 Complete!** Google Sign-In will now work on iOS.

---

# 📧 TASK 4: Complete Gmail OAuth Setup

**⏱️ Time**: ~45 minutes  
**Why**: Required for Gmail integration to send/receive emails

## Overview

This is the most complex task. You'll need to:
1. Enable Gmail API
2. Configure OAuth consent screen
3. Add Gmail scopes
4. Create OAuth credentials for Android & iOS

## Step 4.1: Open the Detailed Guide

The complete Gmail OAuth setup is documented in detail. Open this file:

📖 **File**: `START_HERE_GMAIL_SETUP.md`

Run this command to open it:

```bash
cat START_HERE_GMAIL_SETUP.md
```

Or open it in your code editor.

## Step 4.2: Follow the Fast-Track Setup

In `START_HERE_GMAIL_SETUP.md`, go to the **"🚀 Fast-Track Setup (20 minutes)"** section.

The steps are:

### A. Enable Gmail API (5 min)
1. Go to: https://console.cloud.google.com/
2. Select project: **maxx-a1e63**
3. APIs & Services → Library
4. Search: "Gmail API"
5. Click "ENABLE"

### B. Configure OAuth Consent Screen (10 min)
1. APIs & Services → OAuth consent screen
2. User Type: **External**
3. Fill in:
   - App name: **FLAIRE**
   - User support email: **your email**
   - Developer contact: **your email**
4. Add scopes:
   - `.../auth/gmail.send`
   - `.../auth/gmail.readonly`
   - `.../auth/gmail.compose`
5. Add test users (your Gmail address)
6. Click "SAVE AND CONTINUE"

### C. Create Android OAuth Client (15 min)
1. APIs & Services → Credentials
2. CREATE CREDENTIALS → OAuth client ID
3. Application type: **Android**
4. Name: `FLAIRE Android`
5. Package name: `com.flaire.app`
6. SHA-1 fingerprint: Run this command:

```bash
cd android
./gradlew signingReport
```

Copy the SHA1 from "debug" variant and paste it.

7. Click "CREATE"

### D. Create iOS OAuth Client (15 min)
1. APIs & Services → Credentials
2. CREATE CREDENTIALS → OAuth client ID
3. Application type: **iOS**
4. Name: `FLAIRE iOS`
5. Bundle ID: Get from GoogleService-Info.plist:

```bash
cat ios/Runner/GoogleService-Info.plist | grep -A 1 "BUNDLE_ID" | tail -n 1
```

6. Click "CREATE"

## Step 4.3: Use the Interactive Checklist

For a guided experience, use:

📋 **File**: `GMAIL_SETUP_CHECKLIST.md`

```bash
cat GMAIL_SETUP_CHECKLIST.md
```

This has checkboxes for every step.

## Step 4.4: Verify Gmail Setup

After completing all steps, run the verification script:

```bash
chmod +x verify_gmail_setup.sh
./verify_gmail_setup.sh
```

This will check:
- ✅ Gmail service code exists
- ✅ Environment files configured
- ✅ Android google-services.json exists
- ✅ iOS GoogleService-Info.plist exists
- ⚠️ OAuth setup status

✅ **Task 4 Complete!** Gmail integration is now ready.

---

# 🎉 ALL TASKS COMPLETE!

## 🧪 Testing Your Setup

### Test on Android:

```bash
flutter clean
flutter pub get
flutter run -d android
```

Test these features:
- [ ] Google Maps loads
- [ ] Location permissions work
- [ ] Gmail can send email (AI Chat → Tools → Gmail)
- [ ] Push notifications work

### Test on iOS:

```bash
flutter clean
flutter pub get
flutter run -d ios
```

Test these features:
- [ ] Google Sign-In works
- [ ] Gmail can send email
- [ ] Voice recording works
- [ ] Location permissions work

---

## 📚 Reference Documentation

| Document | Purpose |
|----------|---------|
| `START_HERE_GMAIL_SETUP.md` | Gmail OAuth quick start |
| `GMAIL_OAUTH_SETUP_GUIDE.md` | Detailed 45-min guide |
| `GMAIL_SETUP_CHECKLIST.md` | Interactive checklist |
| `HOW_GMAIL_WORKS_IN_APP.md` | Code architecture |
| `INFO_PLIST_UPDATE_COMPLETE.md` | iOS config summary |
| `ANDROID_MANIFEST_UPDATE_COMPLETE.md` | Android config summary |

---

## 🆘 Troubleshooting

### Google Maps not showing on Android
- ✅ Verify API key in AndroidManifest.xml (line ~110)
- ✅ Check if Maps SDK for Android is enabled in Cloud Console
- ✅ Restart app after adding API key

### Google Sign-In fails on iOS
- ✅ Verify GoogleService-Info.plist is in `ios/Runner/`
- ✅ Verify REVERSED_CLIENT_ID in Info.plist (line ~130)
- ✅ Check if iOS OAuth client is created in Cloud Console

### Gmail integration not working
- ✅ Run `./verify_gmail_setup.sh` to check setup
- ✅ Verify Gmail API is enabled in Cloud Console
- ✅ Check OAuth consent screen is configured
- ✅ Verify OAuth clients (Android + iOS) are created
- ✅ Check test users are added

### Build errors
```bash
# Clean and rebuild
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter run
```

---

## 📞 Quick Commands Reference

```bash
# Verify Gmail setup
./verify_gmail_setup.sh

# Get Android SHA-1 fingerprint
cd android && ./gradlew signingReport

# Check if GoogleService-Info.plist exists
ls -la ios/Runner/GoogleService-Info.plist

# Verify API key in AndroidManifest
grep "com.google.android.geo.API_KEY" android/app/src/main/AndroidManifest.xml

# Run app
flutter run

# Clean build
flutter clean && flutter pub get
```

---

## ✅ Final Checklist

- [ ] **Task 1**: Google Maps API key added to AndroidManifest.xml
- [ ] **Task 2**: GoogleService-Info.plist downloaded and added to `ios/Runner/`
- [ ] **Task 3**: REVERSED_CLIENT_ID updated in Info.plist
- [ ] **Task 4**: Gmail OAuth setup complete (consent screen + OAuth clients)
- [ ] **Tested**: App runs on Android
- [ ] **Tested**: App runs on iOS
- [ ] **Tested**: Google Maps works
- [ ] **Tested**: Gmail integration works

---

## 🎯 You're Done! 🚀

Your FLAIRE app is now **100% configured** and ready for development and deployment!

**Next Steps**:
- Build your app features
- Test on real devices
- Submit to App Store / Play Store

**Need help?** Refer to the documentation files listed above.

---

**Created**: October 22, 2025  
**Status**: Ready for Production  
**Platforms**: iOS ✅ | Android ✅

# Gmail OAuth 2.0 Setup Guide for FLAIRE App

**Date:** October 22, 2025  
**Status:** Required for Gmail Integration  
**Time Required:** 30-45 minutes

---

## 📋 Overview

Your FLAIRE app uses Gmail API to:
- ✅ Send emails on behalf of users
- ✅ Read user inbox messages
- ✅ Compose drafts
- ✅ Search emails

**Important:** Gmail API requires OAuth 2.0 authentication. A simple API key will NOT work.

---

## ⚠️ Current Issues to Fix

1. ❌ `.env.development` contains unused `GMAIL_API_KEY` (should be removed)
2. ❌ Missing `google-services.json` (Android)
3. ❌ Missing `GoogleService-Info.plist` (iOS)
4. ⚠️ Gmail API may not be enabled in Google Cloud Console
5. ⚠️ OAuth consent screen may not be configured

---

## 🚀 Step-by-Step Setup

### STEP 1: Google Cloud Console Setup (15 mins)

#### 1.1 Access Google Cloud Console

1. Go to: https://console.cloud.google.com/
2. Select your project: **maxx-a1e63** (from your Firebase config)
3. If no project exists, create one

#### 1.2 Enable Gmail API

1. Navigate to: **APIs & Services** → **Library**
2. Search for: **Gmail API**
3. Click **Enable**
4. Wait for activation (takes ~1 minute)

#### 1.3 Configure OAuth Consent Screen

1. Go to: **APIs & Services** → **OAuth consent screen**
2. Choose **External** (for public use) or **Internal** (if G Suite)
3. Fill in required fields:

```
App name: FLAIRE
User support email: support@yourapp.com
Developer contact: your-email@gmail.com
App logo: (upload your app icon - optional)
App domain: flaireapp.com (or your actual domain)
Authorized domains: flaireapp.com
Privacy Policy: https://flaireapp.com/privacy (your index.html)
Terms of Service: https://flaireapp.com/terms (optional)
```

4. Click **Save and Continue**

#### 1.4 Add OAuth Scopes

1. Click **Add or Remove Scopes**
2. Add these Gmail scopes:

```
https://www.googleapis.com/auth/gmail.send
https://www.googleapis.com/auth/gmail.readonly
https://www.googleapis.com/auth/gmail.compose
https://www.googleapis.com/auth/userinfo.email
https://www.googleapis.com/auth/userinfo.profile
```

3. Click **Update** → **Save and Continue**

#### 1.5 Add Test Users (if in Testing mode)

1. Click **Add Users**
2. Add your test email addresses:
   - your-email@gmail.com
   - tester@gmail.com
   - etc.
3. Click **Save and Continue**

---

### STEP 2: Create OAuth 2.0 Credentials (10 mins)

#### 2.1 Create OAuth Client ID for Android

1. Go to: **APIs & Services** → **Credentials**
2. Click **+ CREATE CREDENTIALS** → **OAuth client ID**
3. Select **Android**
4. Fill in:

```
Name: FLAIRE Android
Package name: com.flaire.app (check your android/app/build.gradle)
SHA-1 certificate fingerprint: <see instructions below>
```

**Get SHA-1 Fingerprint (Debug):**
```bash
cd android
./gradlew signingReport
```
Copy the SHA-1 hash from the debug keystore.

**Get SHA-1 Fingerprint (Release):**
```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

5. Click **Create**
6. Download the JSON file (keep it safe)

#### 2.2 Create OAuth Client ID for iOS

1. Click **+ CREATE CREDENTIALS** → **OAuth client ID**
2. Select **iOS**
3. Fill in:

```
Name: FLAIRE iOS
Bundle ID: com.flaire.app (check your ios/Runner.xcodeproj)
```

4. Click **Create**
5. Download the plist file

#### 2.3 Create OAuth Client ID for Web (Optional - for testing)

1. Click **+ CREATE CREDENTIALS** → **OAuth client ID**
2. Select **Web application**
3. Fill in:

```
Name: FLAIRE Web
Authorized JavaScript origins: http://localhost:8080
Authorized redirect URIs: http://localhost:8080/auth/callback
```

4. Click **Create**
5. Copy the **Client ID** and **Client Secret**

---

### STEP 3: Configure Firebase Project (10 mins)

#### 3.1 Download Firebase Config Files

1. Go to: https://console.firebase.google.com/
2. Select project: **maxx-a1e63**
3. Go to **Project Settings** (gear icon)

**For Android:**
1. Scroll to **Your apps** → Android app
2. Click **google-services.json** → Download
3. Place at: `android/app/google-services.json`

**For iOS:**
1. Scroll to **Your apps** → iOS app
2. Click **GoogleService-Info.plist** → Download
3. Place at: `ios/Runner/GoogleService-Info.plist`

#### 3.2 Verify Firebase Authentication

1. In Firebase Console → **Authentication** → **Sign-in method**
2. Ensure **Google** is enabled
3. If not:
   - Click **Google** → **Enable**
   - Enter **Web SDK configuration** (Web client ID from OAuth)
   - Save

---

### STEP 4: Update Flutter Code (5 mins)

#### 4.1 Clean Up Environment Variables

**Remove the incorrect Gmail API key from `.env.development`:**

The line `GMAIL_API_KEY=your_gmail_api_key_here` should be **deleted** because:
- Gmail API uses OAuth 2.0 tokens, not API keys
- Your `google_sign_in` package handles OAuth automatically
- The config comes from `google-services.json` / `GoogleService-Info.plist`

#### 4.2 Verify Google Sign-In Configuration

Your app already has the correct setup in `pubspec.yaml`:
```yaml
google_sign_in: ^7.2.0
googleapis: ^15.0.0
```

#### 4.3 Update Android Configuration (if needed)

Edit `android/app/build.gradle`:

```gradle
android {
    defaultConfig {
        // ...existing config...
        minSdkVersion 21  // Required for Google Sign-In
    }
}
```

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest>
    <!-- Add internet permission -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    
    <application>
        <!-- Add this inside <application> tag -->
        <meta-data
            android:name="com.google.android.gms.version"
            android:value="@integer/google_play_services_version" />
    </application>
</manifest>
```

#### 4.4 Update iOS Configuration (if needed)

Edit `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- Add your reversed client ID from GoogleService-Info.plist -->
            <string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
        </array>
    </dict>
</array>
```

Get the reversed client ID from `GoogleService-Info.plist`:
```xml
<key>REVERSED_CLIENT_ID</key>
<string>com.googleusercontent.apps.875756370813-XXXXXXXX</string>
```

---

### STEP 5: Test Gmail Integration (5 mins)

#### 5.1 Run the App

```bash
# Clean build
flutter clean
flutter pub get

# Run on Android
flutter run -d android

# Run on iOS
flutter run -d ios
```

#### 5.2 Test OAuth Flow

1. In your app, trigger Gmail sign-in
2. You should see Google OAuth consent screen
3. Grant permissions for Gmail scopes
4. Test sending an email
5. Test reading inbox

#### 5.3 Expected Behavior

✅ **Success:**
- OAuth consent screen appears
- User can approve Gmail permissions
- Email sends successfully
- Inbox loads correctly

❌ **Common Errors:**

**Error: "Sign in failed"**
- Check SHA-1 fingerprint matches
- Verify `google-services.json` is in place
- Ensure package name matches

**Error: "API not enabled"**
- Enable Gmail API in Cloud Console
- Wait 5-10 minutes for propagation

**Error: "Invalid OAuth client"**
- Check OAuth client ID matches in Firebase
- Verify bundle ID / package name

**Error: "Access denied"**
- Add scopes to OAuth consent screen
- Add test user email (if in testing mode)

---

## 🔒 Security Best Practices

### ✅ DO:
- ✅ Store OAuth tokens securely (Firebase handles this)
- ✅ Request minimal scopes needed
- ✅ Handle token refresh automatically
- ✅ Implement proper error handling
- ✅ Log users out properly (clear tokens)

### ❌ DON'T:
- ❌ Store client secrets in frontend code
- ❌ Hardcode OAuth credentials
- ❌ Request unnecessary Gmail permissions
- ❌ Cache sensitive email content locally
- ❌ Share OAuth refresh tokens

---

## 📊 Gmail API Quotas & Limits

**Free Tier Limits:**
- 1 billion quota units per day
- Send message: 100 units
- Read message: 5 units
- Typical app can send ~10 million emails/day

**Rate Limits:**
- 250 quota units per user per second
- ~50 emails per second per user

**Cost:**
- Free for most use cases
- Enterprise: Contact Google Cloud Sales

---

## 🧪 Testing Checklist

Before going to production:

- [ ] OAuth consent screen configured
- [ ] Gmail API enabled
- [ ] All required scopes added
- [ ] Test users added (if in testing mode)
- [ ] Android SHA-1 fingerprint correct
- [ ] iOS bundle ID matches
- [ ] `google-services.json` in place
- [ ] `GoogleService-Info.plist` in place
- [ ] Removed `GMAIL_API_KEY` from `.env.development`
- [ ] Sign-in flow works on Android
- [ ] Sign-in flow works on iOS
- [ ] Can send email successfully
- [ ] Can read inbox
- [ ] Can search emails
- [ ] Token refresh works
- [ ] Sign-out clears tokens

---

## 📚 Additional Resources

**Official Documentation:**
- Gmail API: https://developers.google.com/gmail/api
- Google Sign-In Flutter: https://pub.dev/packages/google_sign_in
- OAuth 2.0: https://developers.google.com/identity/protocols/oauth2

**Your Implementation:**
- Gmail Service: `lib/services/gmail_service.dart`
- Auth Provider: `lib/providers/auth_provider.dart`
- Privacy Policy: `index.html`

**Support:**
- Google Cloud Support: https://cloud.google.com/support
- Stack Overflow: https://stackoverflow.com/questions/tagged/gmail-api
- Firebase Community: https://firebase.google.com/support

---

## 🎯 Next Steps

1. **Immediate:** Remove `GMAIL_API_KEY` from `.env.development`
2. **Today:** Complete Steps 1-3 (Google Cloud Console setup)
3. **Today:** Download and add config files (Step 3)
4. **Tomorrow:** Test on Android and iOS (Step 5)
5. **Before Launch:** Complete security review
6. **Before Launch:** Submit app for OAuth verification (if public)

---

## ⚡ Quick Reference Commands

```bash
# Get Android SHA-1 (Debug)
cd android && ./gradlew signingReport

# Get Android SHA-1 (Release)
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android

# Clean Flutter build
flutter clean && flutter pub get

# Run with verbose logging
flutter run -v

# Check Flutter doctor
flutter doctor -v
```

---

## 🆘 Troubleshooting

**Issue:** "OAuth client not found"
**Solution:** Verify client ID in `google-services.json` matches Google Cloud Console

**Issue:** "Redirect URI mismatch"
**Solution:** Check `REVERSED_CLIENT_ID` in iOS Info.plist

**Issue:** "Gmail API not enabled"
**Solution:** Enable in Google Cloud Console → wait 10 minutes

**Issue:** "Insufficient permissions"
**Solution:** Add all required scopes to OAuth consent screen

**Issue:** App verification required
**Solution:** For public apps, submit verification form (takes 1-3 weeks)

---

**Last Updated:** October 22, 2025  
**Maintained by:** FLAIRE Development Team  
**Version:** 1.0.0

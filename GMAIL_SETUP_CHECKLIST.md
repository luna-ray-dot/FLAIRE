# 📋 Gmail OAuth 2.0 Setup Checklist

**Quick Reference Guide** | Last Updated: October 22, 2025

---

## ✅ Pre-Setup Checklist

Before you begin, ensure you have:

- [ ] Google account with admin access
- [ ] Firebase project: **maxx-a1e63** (already configured)
- [ ] Access to Google Cloud Console
- [ ] Flutter development environment set up
- [ ] 30-45 minutes of uninterrupted time

---

## 🎯 Step-by-Step Checklist

### Phase 1: Google Cloud Console (15 mins)

#### Enable Gmail API
- [ ] Go to [Google Cloud Console](https://console.cloud.google.com/)
- [ ] Select project: **maxx-a1e63**
- [ ] Navigate to: **APIs & Services** → **Library**
- [ ] Search and enable: **Gmail API**
- [ ] Wait for activation confirmation

#### Configure OAuth Consent Screen
- [ ] Go to: **APIs & Services** → **OAuth consent screen**
- [ ] Select: **External** user type
- [ ] Fill in app details:
  - [ ] App name: **FLAIRE**
  - [ ] Support email: your-email@gmail.com
  - [ ] App logo: (optional)
  - [ ] Authorized domain: flaireapp.com
  - [ ] Privacy policy URL: https://flaireapp.com/privacy
- [ ] Click **Save and Continue**

#### Add OAuth Scopes
- [ ] Click **Add or Remove Scopes**
- [ ] Select these scopes:
  - [ ] `https://www.googleapis.com/auth/gmail.send`
  - [ ] `https://www.googleapis.com/auth/gmail.readonly`
  - [ ] `https://www.googleapis.com/auth/gmail.compose`
  - [ ] `https://www.googleapis.com/auth/userinfo.email`
  - [ ] `https://www.googleapis.com/auth/userinfo.profile`
- [ ] Click **Update** → **Save and Continue**

#### Add Test Users (if in Testing mode)
- [ ] Click **Add Users**
- [ ] Add your test email(s)
- [ ] Click **Save and Continue**

---

### Phase 2: Create OAuth Credentials (10 mins)

#### Android OAuth Client
- [ ] Go to: **APIs & Services** → **Credentials**
- [ ] Click **+ CREATE CREDENTIALS** → **OAuth client ID**
- [ ] Select **Android**
- [ ] Get SHA-1 fingerprint:
  ```bash
  cd android && ./gradlew signingReport
  ```
- [ ] Fill in:
  - [ ] Name: FLAIRE Android
  - [ ] Package name: `com.flaire.app` (verify in build.gradle)
  - [ ] SHA-1 fingerprint: (paste from command above)
- [ ] Click **Create**
- [ ] Download JSON (optional - for backup)

#### iOS OAuth Client
- [ ] Click **+ CREATE CREDENTIALS** → **OAuth client ID**
- [ ] Select **iOS**
- [ ] Fill in:
  - [ ] Name: FLAIRE iOS
  - [ ] Bundle ID: `com.flaire.app` (verify in Xcode)
- [ ] Click **Create**
- [ ] Download plist (optional - for backup)

---

### Phase 3: Firebase Configuration (10 mins)

#### Download Firebase Config Files
- [ ] Go to [Firebase Console](https://console.firebase.google.com/)
- [ ] Select project: **maxx-a1e63**
- [ ] Go to **Project Settings** (gear icon)

**For Android:**
- [ ] Scroll to **Your apps** → Android app
- [ ] Click **google-services.json**
- [ ] Download the file
- [ ] Place at: `android/app/google-services.json`
- [ ] Verify file exists: `ls -la android/app/google-services.json`

**For iOS:**
- [ ] Scroll to **Your apps** → iOS app
- [ ] Click **GoogleService-Info.plist**
- [ ] Download the file
- [ ] Place at: `ios/Runner/GoogleService-Info.plist`
- [ ] Add to Xcode project (drag & drop in Xcode)
- [ ] Verify file exists: `ls -la ios/Runner/GoogleService-Info.plist`

#### Verify Firebase Authentication
- [ ] In Firebase Console → **Authentication** → **Sign-in method**
- [ ] Ensure **Google** provider is enabled
- [ ] If not enabled:
  - [ ] Click **Google** → **Enable**
  - [ ] Enter Web SDK configuration
  - [ ] Save

---

### Phase 4: Flutter Configuration (5 mins)

#### Verify Dependencies
- [ ] Open `pubspec.yaml`
- [ ] Confirm these packages exist:
  ```yaml
  google_sign_in: ^7.2.0
  googleapis: ^15.0.0
  ```
- [ ] Run: `flutter pub get`

#### Android Setup
- [ ] Open `android/app/build.gradle`
- [ ] Verify `minSdkVersion 21` or higher
- [ ] Open `android/app/src/main/AndroidManifest.xml`
- [ ] Ensure internet permissions:
  ```xml
  <uses-permission android:name="android.permission.INTERNET" />
  ```

#### iOS Setup
- [ ] Open `ios/Runner/Info.plist`
- [ ] Find `REVERSED_CLIENT_ID` in `GoogleService-Info.plist`
- [ ] Add URL scheme to `Info.plist`:
  ```xml
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
      </array>
    </dict>
  </array>
  ```
- [ ] Replace `YOUR-CLIENT-ID` with actual reversed client ID

---

### Phase 5: Testing (10 mins)

#### Clean Build
- [ ] Run: `flutter clean`
- [ ] Run: `flutter pub get`
- [ ] Run: `rm -rf build` (optional deep clean)

#### Test on Android
- [ ] Connect Android device/emulator
- [ ] Run: `flutter run -d android`
- [ ] Trigger Gmail sign-in in app
- [ ] Verify OAuth consent screen appears
- [ ] Grant Gmail permissions
- [ ] Test sending email
- [ ] Test reading inbox
- [ ] Check logs for errors

#### Test on iOS
- [ ] Connect iOS device/simulator
- [ ] Run: `flutter run -d ios`
- [ ] Trigger Gmail sign-in in app
- [ ] Verify OAuth consent screen appears
- [ ] Grant Gmail permissions
- [ ] Test sending email
- [ ] Test reading inbox
- [ ] Check logs for errors

---

## 🐛 Common Issues & Solutions

### Issue: "Sign in failed"
- [ ] Verify SHA-1 fingerprint is correct
- [ ] Check `google-services.json` exists in `android/app/`
- [ ] Verify package name matches in all configs
- [ ] Rebuild app: `flutter clean && flutter run`

### Issue: "API not enabled"
- [ ] Enable Gmail API in Cloud Console
- [ ] Wait 5-10 minutes for propagation
- [ ] Clear app data and retry

### Issue: "Invalid OAuth client"
- [ ] Verify client ID in Firebase matches Cloud Console
- [ ] Check bundle ID / package name consistency
- [ ] Re-download config files from Firebase

### Issue: "Access denied"
- [ ] Add required scopes to OAuth consent screen
- [ ] Add test user email (if in testing mode)
- [ ] Check user is on allowlist

### Issue: "Redirect URI mismatch" (iOS)
- [ ] Verify `REVERSED_CLIENT_ID` in `Info.plist`
- [ ] Check URL scheme is correct
- [ ] Rebuild iOS project

---

## 📝 Quick Commands Reference

```bash
# Get Android SHA-1 fingerprint
cd android && ./gradlew signingReport

# Clean Flutter build
flutter clean && flutter pub get

# Run on Android with logs
flutter run -d android -v

# Run on iOS with logs
flutter run -d ios -v

# Check Flutter setup
flutter doctor -v

# View Android logs
flutter logs

# Rebuild iOS pods
cd ios && pod install --repo-update && cd ..
```

---

## ✅ Final Verification

Before deploying to production:

- [ ] OAuth consent screen fully configured
- [ ] All required scopes added
- [ ] Gmail API enabled and active
- [ ] Android credentials created with correct SHA-1
- [ ] iOS credentials created with correct bundle ID
- [ ] `google-services.json` in correct location
- [ ] `GoogleService-Info.plist` in correct location
- [ ] Removed `GMAIL_API_KEY` from `.env.development` ✅ (DONE)
- [ ] Tested sign-in on Android
- [ ] Tested sign-in on iOS
- [ ] Tested sending email
- [ ] Tested reading inbox
- [ ] Tested searching emails
- [ ] Error handling works properly
- [ ] Sign-out clears tokens correctly
- [ ] Privacy policy updated with Gmail permissions
- [ ] App verification submitted (if going public)

---

## 🎯 Success Criteria

You'll know setup is complete when:

✅ OAuth consent screen appears when signing in  
✅ User can approve Gmail permissions  
✅ Email sends successfully  
✅ Inbox loads with messages  
✅ Search returns relevant emails  
✅ No console errors related to authentication  
✅ Token refresh works automatically  

---

## 📞 Need Help?

- **Full Guide:** See `GMAIL_OAUTH_SETUP_GUIDE.md`
- **Code:** Check `lib/services/gmail_service.dart`
- **Google Docs:** https://developers.google.com/gmail/api
- **Flutter Package:** https://pub.dev/packages/google_sign_in
- **Firebase Support:** https://firebase.google.com/support

---

**Status:** 🟡 Setup in progress  
**Last Updated:** October 22, 2025  
**Next Review:** After testing phase

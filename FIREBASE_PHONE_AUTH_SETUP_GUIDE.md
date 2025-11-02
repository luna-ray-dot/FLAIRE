# Firebase Phone Authentication Setup Guide

## 📱 Complete Guide to Enable Phone Authentication in FLAIRE

This guide walks you through setting up Firebase Phone Authentication for the FLAIRE app across all platforms (iOS, Android, and Web).

---

## 🎯 Overview

Phone authentication in FLAIRE allows users to:
- Sign in using their phone number and SMS verification code
- Sign up with phone number as the primary credential
- Link phone number to existing email/Google/Apple accounts
- Enable multi-factor authentication (MFA) with phone number

**Backend Implementation:** ✅ 100% Complete  
**UI Implementation:** ✅ 100% Complete  
**Firebase Configuration:** ⚠️ Required (this guide)

---

## 📋 Prerequisites

Before starting, ensure you have:
- [ ] Firebase project created for FLAIRE
- [ ] Firebase CLI installed: `npm install -g firebase-tools`
- [ ] Flutter project connected to Firebase (`flutterfire configure`)
- [ ] Access to Firebase Console with **Owner** or **Editor** role
- [ ] Test phone number for development

---

## 🔧 Step 1: Enable Phone Authentication in Firebase Console

### 1.1 Navigate to Authentication Settings

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your FLAIRE project
3. Click **Authentication** in the left sidebar
4. Click the **Sign-in method** tab

### 1.2 Enable Phone Provider

1. Scroll to **Sign-in providers** section
2. Find **Phone** in the list
3. Click on **Phone**
4. Toggle **Enable** to ON
5. Click **Save**

![Phone Auth Enable](https://firebase.google.com/docs/auth/images/phone-auth-enable.png)

---

## 🌐 Step 2: Configure Authorized Domains

Phone authentication requires your app domains to be authorized in Firebase.

### 2.1 Add Authorized Domains

1. In **Authentication > Settings** tab
2. Scroll to **Authorized domains** section
3. Click **Add domain**
4. Add the following domains:

**For Development:**
```
localhost
```

**For Production:**
```
yourdomain.com
www.yourdomain.com
flaire-app.web.app  (if using Firebase Hosting)
```

**For Testing:**
```
*.firebaseapp.com
```

### 2.2 Verify Domain Authorization

Your authorized domains should look like:
- `localhost` ✅
- `yourdomain.com` ✅
- `flaire-app.firebaseapp.com` ✅

---

## 🔐 Step 3: Configure reCAPTCHA for Web (Required for Web Platform)

Firebase Phone Auth uses reCAPTCHA v2 to prevent abuse on web platforms.

### 3.1 Enable reCAPTCHA

1. Firebase automatically generates reCAPTCHA for your project
2. Test it in your web app (it will show a checkbox "I'm not a robot")

### 3.2 Configure reCAPTCHA Settings (Optional)

If you want to customize reCAPTCHA:

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your Firebase project
3. Navigate to **APIs & Services > Credentials**
4. Find your reCAPTCHA key
5. Configure allowed domains

### 3.3 Testing reCAPTCHA

For development, Firebase provides invisible reCAPTCHA that doesn't interrupt testing.

**Production Note:** Users will see "I'm not a robot" checkbox on web.

---

## 📱 Step 4: Android Configuration

### 4.1 Enable SHA Certificate Fingerprints

1. Generate debug SHA-1 fingerprint:

```bash
cd android
./gradlew signingReport
```

2. Copy the SHA-1 and SHA-256 fingerprints
3. In Firebase Console:
   - Go to **Project Settings**
   - Select your Android app
   - Click **Add fingerprint**
   - Paste SHA-1 and SHA-256

### 4.2 Download google-services.json

1. In Firebase Console > Project Settings
2. Scroll to **Your apps** section
3. Select Android app
4. Click **Download google-services.json**
5. Replace `android/app/google-services.json`

### 4.3 Verify AndroidManifest.xml

Ensure `android/app/src/main/AndroidManifest.xml` has:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECEIVE_SMS"/>
<uses-permission android:name="android.permission.READ_SMS"/>
```

---

## 🍎 Step 5: iOS Configuration

### 5.1 Enable App Check (Optional but Recommended)

1. In Firebase Console > App Check
2. Click **Register** for your iOS app
3. Select **DeviceCheck** provider
4. Click **Save**

### 5.2 Download GoogleService-Info.plist

1. In Firebase Console > Project Settings
2. Scroll to **Your apps** section
3. Select iOS app
4. Click **Download GoogleService-Info.plist**
5. Replace `ios/Runner/GoogleService-Info.plist`

### 5.3 Configure APNs (Apple Push Notification Service)

Phone Auth on iOS requires APNs for silent push notifications.

1. Go to [Apple Developer Portal](https://developer.apple.com/)
2. Generate APNs Authentication Key:
   - **Certificates, Identifiers & Profiles** > **Keys**
   - Click **+** to create new key
   - Enable **Apple Push Notifications service (APNs)**
   - Download `.p8` key file

3. Upload to Firebase:
   - Firebase Console > Project Settings > Cloud Messaging
   - iOS app configuration
   - Upload APNs Authentication Key (.p8 file)
   - Enter Key ID and Team ID

### 5.4 Update Info.plist

Ensure `ios/Runner/Info.plist` has:

```xml
<key>FirebaseAppDelegateProxyEnabled</key>
<false/>
```

---

## 🧪 Step 6: Set Up Test Phone Numbers (For Development)

To avoid SMS costs during development, add test phone numbers.

### 6.1 Add Test Numbers

1. Firebase Console > Authentication > Sign-in method
2. Scroll to **Phone numbers for testing** section
3. Click **Add phone number**
4. Add test numbers with verification codes:

**Example:**
```
Phone Number: +1 650 555 1234
Verification Code: 123456

Phone Number: +91 98765 43210
Verification Code: 654321
```

### 6.2 Use Test Numbers

When testing with these numbers:
- No SMS will be sent
- Use the pre-defined verification code
- No charges applied

---

## 🚀 Step 7: Deploy and Test

### 7.1 Test on Android

```bash
flutter run -d android
```

**Test Flow:**
1. Open app
2. Go to Login screen
3. Click "Continue with Phone"
4. Enter phone number: `+1 650 555 1234`
5. Click "Send Code"
6. Enter OTP: `123456`
7. Verify successful sign-in

### 7.2 Test on iOS

```bash
flutter run -d ios
```

**Test Flow:** Same as Android

### 7.3 Test on Web

```bash
flutter run -d chrome --web-port=5000
```

**Test Flow:**
1. Open http://localhost:5000
2. reCAPTCHA will appear
3. Complete "I'm not a robot"
4. Enter phone number
5. Receive SMS (use test number for free testing)
6. Enter OTP code

---

## 📊 Step 8: Monitor Usage and Quota

### 8.1 Check SMS Quota

1. Firebase Console > Authentication > Usage
2. Monitor **SMS quota**
3. Check SMS sent per day/month

**Free Tier:**
- 10,000 verifications/month (multi-factor auth)
- Additional SMS charged based on region

**Pricing:**
- US/Canada: $0.01-0.02 per SMS
- India: $0.01 per SMS
- China: $0.05 per SMS

### 8.2 Set Up Alerts

1. Firebase Console > Usage and billing
2. Set budget alerts
3. Configure email notifications

---

## 🔒 Step 9: Security Best Practices

### 9.1 Enable App Check (Production)

App Check prevents abuse by verifying requests come from your app.

```bash
# Install App Check
flutter pub add firebase_app_check
```

**Configuration:**
```dart
// lib/main.dart
await FirebaseAppCheck.instance.activate(
  androidProvider: AndroidProvider.playIntegrity,
  appleProvider: AppleProvider.deviceCheck,
  webProvider: ReCaptchaV3Provider('recaptcha-site-key'),
);
```

### 9.2 Rate Limiting

Firebase automatically rate limits SMS:
- 5 SMS per phone number per hour
- 10 SMS per IP address per hour

### 9.3 Monitor for Abuse

1. Firebase Console > Authentication > Usage
2. Check for unusual patterns:
   - High SMS volume to single number
   - Multiple failed verifications
   - Rapid sign-in attempts

---

## 🐛 Step 10: Troubleshooting

### Common Issues

#### Issue 1: "Invalid phone number format"
**Solution:**
- Use E.164 format: `+[country code][number]`
- Example: `+14155552671` (US), `+919876543210` (India)

#### Issue 2: "SMS not received"
**Solution:**
- Check Firebase quota (might be exhausted)
- Verify phone number is correct
- Use test phone numbers for development
- Check spam/blocked messages

#### Issue 3: "reCAPTCHA verification failed" (Web)
**Solution:**
- Ensure domain is authorized in Firebase Console
- Check if reCAPTCHA is enabled
- Try in incognito/private mode
- Clear browser cache

#### Issue 4: "Session expired" during OTP entry
**Solution:**
- Firebase OTP expires in 30 seconds (on some platforms)
- Increase timeout in code (check phone_auth_service.dart)
- Request new OTP

#### Issue 5: "Invalid OTP code"
**Solution:**
- Check code is 6 digits
- Verify you're using latest OTP (old codes expire)
- Use test verification codes for test numbers

#### Issue 6: iOS - "Missing APNs configuration"
**Solution:**
- Upload APNs Authentication Key to Firebase
- Verify Team ID and Key ID are correct
- Check Info.plist has FirebaseAppDelegateProxyEnabled

---

## 📝 Production Checklist

Before launching to production:

- [ ] Phone provider enabled in Firebase Console
- [ ] All production domains authorized
- [ ] APNs configured for iOS (if supporting iOS)
- [ ] reCAPTCHA tested on web
- [ ] Test phone numbers removed (or kept for staging)
- [ ] App Check enabled (recommended)
- [ ] SMS quota alerts configured
- [ ] Rate limiting verified
- [ ] Privacy policy updated (mention SMS usage)
- [ ] Terms of service updated (phone number collection)
- [ ] User consent flow implemented (already done in phone_auth_screen.dart)

---

## 🔗 Additional Resources

- [Firebase Phone Auth Documentation](https://firebase.google.com/docs/auth/flutter/phone-auth)
- [Firebase App Check](https://firebase.google.com/docs/app-check)
- [reCAPTCHA Documentation](https://developers.google.com/recaptcha)
- [Firebase Pricing](https://firebase.google.com/pricing)

---

## 📞 Support

If you encounter issues:

1. Check Firebase Console logs
2. Review error messages in Flutter console
3. Test with test phone numbers first
4. Check this guide's troubleshooting section
5. Contact Firebase Support (for quota/billing issues)

---

## ✅ Completion Status

- **Backend:** ✅ Fully implemented
- **UI Screens:** ✅ Created and integrated
- **Navigation:** ✅ Routes configured
- **Firebase Setup:** ⚠️ Follow this guide
- **Testing:** ⚠️ See PHONE_AUTH_TESTING_GUIDE.md

**Next Step:** Configure Firebase following this guide, then test the complete flow!

---

*Last Updated: [Current Date]*  
*FLAIRE App Version: 1.0.0*  
*Firebase Phone Auth Version: 100% Complete*

# Google Sign-In Setup Guide for FLAIRE

## ⚠️ Critical Configuration Issue

Your `google-services.json` file has an **empty `oauth_client` array**, which will cause Google Sign-In to fail with errors like:
- "DEVELOPER_ERROR"
- "Error code 10"
- "Failed to get ID token"

## 🔧 How to Fix

### Step 1: Get Your SHA-1 Fingerprint

Run this command in your terminal:

```bash
cd /home/kali/Desktop/FLAIRE/android

# For debug builds:
./gradlew signingReport
```

Look for the SHA1 fingerprint under `Variant: debug` or `Variant: release`.

Alternatively, use keytool:

```bash
# For debug keystore (default location)
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

### Step 2: Add SHA-1 to Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **maxx-a1e63**
3. Click the gear icon ⚙️ → **Project settings**
4. Under "Your apps", find your Android app (**com.example.axiora**)
5. Scroll down to "SHA certificate fingerprints"
6. Click **Add fingerprint**
7. Paste your SHA-1 fingerprint
8. Click **Save**

### Step 3: Download New google-services.json

1. In Firebase Console → Project settings → Your apps
2. Click **Download google-services.json**
3. Replace the file at: `android/app/google-services.json`

### Step 4: Verify OAuth Client ID

The new `google-services.json` should have an `oauth_client` section like this:

```json
"oauth_client": [
  {
    "client_id": "YOUR_CLIENT_ID.apps.googleusercontent.com",
    "client_type": 3
  },
  {
    "client_id": "YOUR_OTHER_CLIENT_ID.apps.googleusercontent.com",
    "client_type": 1,
    "android_info": {
      "package_name": "com.example.axiora",
      "certificate_hash": "YOUR_SHA1_HASH"
    }
  }
]
```

### Step 5: Configure Google Cloud Console (if needed)

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your project
3. Navigate to **APIs & Services** → **Credentials**
4. Ensure you have OAuth 2.0 Client IDs for:
   - **Web application** (for `serverClientId`)
   - **Android** (with your SHA-1 fingerprint)

### Step 6: Verify serverClientId

Your `auth_service.dart` uses this serverClientId:
```
875756370813-21s1n5biqr59120uh5qjjkt4331s610o.apps.googleusercontent.com
```

Make sure this matches your **Web application** OAuth client ID in Google Cloud Console.

### Step 7: Clean and Rebuild

```bash
cd /home/kali/Desktop/FLAIRE
flutter clean
flutter pub get
flutter build apk --debug
```

## 🧪 Testing

After configuration:
1. Uninstall the app from your device/emulator
2. Install the new build
3. Try Google Sign-In

## 📝 Common Errors and Solutions

| Error | Cause | Solution |
|-------|-------|----------|
| DEVELOPER_ERROR (10) | Missing SHA-1 | Add SHA-1 to Firebase Console |
| Sign-in canceled | User canceled | Normal behavior |
| Network error | No internet | Check connectivity |
| 12500 | Play Services issue | Update Google Play Services |
| 12501 | User canceled | Normal behavior |
| account-exists-with-different-credential | Email linked to another provider | Use original sign-in method |

## 📱 Current Configuration

**Firebase Project:** maxx-a1e63
**Android Package:** com.example.axiora  
**Server Client ID:** 875756370813-21s1n5biqr59120uh5qjjkt4331s610o.apps.googleusercontent.com

## 🔍 Debugging

To see detailed Google Sign-In logs, run:
```bash
flutter run --verbose
```

Or check Android logs:
```bash
adb logcat | grep -i "GoogleSignIn\|OAuth\|Auth"
```

# ✅ FLAIRE Setup - Printable Checklist

**Print this page and check off items as you complete them!**

---

## 📋 TASK 1: Google Maps API Key (Android) - 15 minutes

- [ ] **1.1** Go to https://console.cloud.google.com/
- [ ] **1.2** Select project: **maxx-a1e63**
- [ ] **1.3** Navigate to: APIs & Services → Library
- [ ] **1.4** Search for: **Maps SDK for Android**
- [ ] **1.5** Click **ENABLE** button
- [ ] **1.6** Navigate to: APIs & Services → Credentials
- [ ] **1.7** Click: **+ CREATE CREDENTIALS** → **API key**
- [ ] **1.8** Copy the API key: `_________________________________`
- [ ] **1.9** Click **Restrict Key** (recommended)
- [ ] **1.10** Set restrictions:
  - [ ] API restrictions: Maps SDK for Android
  - [ ] Application restrictions: Android apps
  - [ ] Package name: `com.flaire.app`
- [ ] **1.11** Click **SAVE**
- [ ] **1.12** Open file: `android/app/src/main/AndroidManifest.xml`
- [ ] **1.13** Go to line ~110
- [ ] **1.14** Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with actual API key
- [ ] **1.15** Save file (Ctrl+S)
- [ ] **1.16** Verify with: `grep "com.google.android.geo.API_KEY" android/app/src/main/AndroidManifest.xml`

✅ **TASK 1 COMPLETE!**

---

## 📋 TASK 2: Download GoogleService-Info.plist (iOS) - 5 minutes

- [ ] **2.1** Go to https://console.firebase.google.com/
- [ ] **2.2** Click project: **maxx-a1e63**
- [ ] **2.3** Click gear icon ⚙️ → Project settings
- [ ] **2.4** Scroll to "Your apps" section
- [ ] **2.5** Find iOS app (🍎)
- [ ] **2.6** Click **GoogleService-Info.plist** download button
- [ ] **2.7** File downloads to ~/Downloads/ folder
- [ ] **2.8** Copy file to project:
  - [ ] Option A: Run `cp ~/Downloads/GoogleService-Info.plist ios/Runner/`
  - [ ] Option B: Manually copy to `/home/kali/Desktop/FLAIRE/ios/Runner/`
- [ ] **2.9** Verify with: `ls -la ios/Runner/GoogleService-Info.plist`
- [ ] **2.10** (Optional) If using Xcode: Drag file into Runner folder in Xcode

✅ **TASK 2 COMPLETE!** (Keep this file open for Task 3)

---

## 📋 TASK 3: Update REVERSED_CLIENT_ID (iOS) - 5 minutes

- [ ] **3.1** Get REVERSED_CLIENT_ID from GoogleService-Info.plist:
  - [ ] Run: `cat ios/Runner/GoogleService-Info.plist | grep -A 1 "REVERSED_CLIENT_ID"`
- [ ] **3.2** Copy the value (looks like: `com.googleusercontent.apps.123...`)
  - [ ] Paste here: `_________________________________`
- [ ] **3.3** Open file: `ios/Runner/Info.plist`
- [ ] **3.4** Go to line ~130
- [ ] **3.5** Search for: `YOUR-CLIENT-ID` (Ctrl+F)
- [ ] **3.6** Find this line:
  ```xml
  <string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
  ```
- [ ] **3.7** Replace `YOUR-CLIENT-ID` with actual REVERSED_CLIENT_ID value
- [ ] **3.8** Save file (Ctrl+S)
- [ ] **3.9** Verify with: `grep "com.googleusercontent.apps" ios/Runner/Info.plist`

✅ **TASK 3 COMPLETE!**

---

## 📋 TASK 4: Gmail OAuth Setup (Google Cloud Console) - 45 minutes

### Part A: Enable Gmail API (5 min)

- [ ] **4.1** Go to https://console.cloud.google.com/
- [ ] **4.2** Select project: **maxx-a1e63**
- [ ] **4.3** Navigate to: APIs & Services → Library
- [ ] **4.4** Search for: **Gmail API**
- [ ] **4.5** Click on Gmail API result
- [ ] **4.6** Click **ENABLE** button
- [ ] **4.7** Wait for activation (~30 seconds)

### Part B: Configure OAuth Consent Screen (10 min)

- [ ] **4.8** Navigate to: APIs & Services → OAuth consent screen
- [ ] **4.9** Select User Type: **External**
- [ ] **4.10** Click **CREATE**
- [ ] **4.11** Fill in App Information:
  - [ ] App name: `FLAIRE`
  - [ ] User support email: `_________________________________`
  - [ ] App logo: (optional)
  - [ ] Developer contact: `_________________________________`
- [ ] **4.12** Click **SAVE AND CONTINUE**
- [ ] **4.13** Add Scopes (Click "ADD OR REMOVE SCOPES"):
  - [ ] Find and check: `.../auth/gmail.send`
  - [ ] Find and check: `.../auth/gmail.readonly`
  - [ ] Find and check: `.../auth/gmail.compose`
- [ ] **4.14** Click **UPDATE** at bottom
- [ ] **4.15** Click **SAVE AND CONTINUE**
- [ ] **4.16** Add Test Users:
  - [ ] Click **+ ADD USERS**
  - [ ] Enter your Gmail: `_________________________________`
  - [ ] Click **ADD**
- [ ] **4.17** Click **SAVE AND CONTINUE**
- [ ] **4.18** Review summary and click **BACK TO DASHBOARD**

### Part C: Create Android OAuth Client (15 min)

- [ ] **4.19** Get SHA-1 fingerprint:
  - [ ] Run: `cd android && ./gradlew signingReport`
  - [ ] Look for "SHA1:" under "Variant: debug"
  - [ ] Copy SHA-1: `_________________________________`
- [ ] **4.20** Navigate to: APIs & Services → Credentials
- [ ] **4.21** Click: **+ CREATE CREDENTIALS** → **OAuth client ID**
- [ ] **4.22** Application type: **Android**
- [ ] **4.23** Name: `FLAIRE Android`
- [ ] **4.24** Package name: `com.flaire.app`
- [ ] **4.25** SHA-1 certificate fingerprint: (paste from step 4.19)
- [ ] **4.26** Click **CREATE**
- [ ] **4.27** Note the Client ID (optional): `_________________________________`

### Part D: Create iOS OAuth Client (15 min)

- [ ] **4.28** Get iOS Bundle ID:
  - [ ] Run: `cat ios/Runner/GoogleService-Info.plist | grep -A 1 "BUNDLE_ID" | tail -n 1`
  - [ ] Copy Bundle ID: `_________________________________`
- [ ] **4.29** Navigate to: APIs & Services → Credentials
- [ ] **4.30** Click: **+ CREATE CREDENTIALS** → **OAuth client ID**
- [ ] **4.31** Application type: **iOS**
- [ ] **4.32** Name: `FLAIRE iOS`
- [ ] **4.33** Bundle ID: (paste from step 4.28)
- [ ] **4.34** Click **CREATE**
- [ ] **4.35** Note the Client ID (optional): `_________________________________`

### Part E: Verify Setup

- [ ] **4.36** Run verification script: `./verify_gmail_setup.sh`
- [ ] **4.37** Check output - all should be ✅

✅ **TASK 4 COMPLETE!**

---

## 🧪 TESTING CHECKLIST

### Test on Android
- [ ] Run: `flutter clean && flutter pub get`
- [ ] Run: `flutter run -d android`
- [ ] Test: Google Maps loads
- [ ] Test: Location permission request
- [ ] Test: Gmail send email (AI Chat → Tools → Gmail)
- [ ] Test: Push notifications

### Test on iOS
- [ ] Run: `flutter clean && flutter pub get`
- [ ] Run: `cd ios && pod install && cd ..`
- [ ] Run: `flutter run -d ios`
- [ ] Test: Google Sign-In works
- [ ] Test: Gmail send email
- [ ] Test: Voice recording permission
- [ ] Test: Location permission

---

## 📚 HELPFUL COMMANDS

```bash
# Verify Gmail setup
./verify_gmail_setup.sh

# Get Android SHA-1
cd android && ./gradlew signingReport

# Get iOS Bundle ID
cat ios/Runner/GoogleService-Info.plist | grep -A 1 "BUNDLE_ID"

# Check API key in Android manifest
grep "com.google.android.geo.API_KEY" android/app/src/main/AndroidManifest.xml

# Check REVERSED_CLIENT_ID in iOS
grep "com.googleusercontent.apps" ios/Runner/Info.plist

# Clean and rebuild
flutter clean && flutter pub get && flutter run
```

---

## 🆘 TROUBLESHOOTING

If something doesn't work, check:

- [ ] **Maps not showing**: Verify API key in AndroidManifest.xml
- [ ] **Google Sign-In fails**: Verify GoogleService-Info.plist exists
- [ ] **Gmail not working**: Run `./verify_gmail_setup.sh`
- [ ] **Build errors**: Run `flutter clean && flutter pub get`
- [ ] **iOS build fails**: Run `cd ios && pod install`

---

## ✅ FINAL CHECKLIST

- [ ] ✅ Task 1: Google Maps API key added
- [ ] ✅ Task 2: GoogleService-Info.plist downloaded and added
- [ ] ✅ Task 3: REVERSED_CLIENT_ID updated
- [ ] ✅ Task 4: Gmail OAuth setup complete
- [ ] ✅ Tested on Android
- [ ] ✅ Tested on iOS
- [ ] ✅ All features working

---

## 🎉 COMPLETION

**Date Completed**: _______________  
**Time Taken**: _______________  
**Notes**: 

_____________________________________________________________

_____________________________________________________________

_____________________________________________________________

---

**Status**: 🚀 READY FOR PRODUCTION!

**Next Steps**: Start building features, test on real devices, deploy to stores!

---

**Reference Documents**:
- `COMPLETE_SETUP_GUIDE.md` - Detailed step-by-step guide
- `START_HERE_GMAIL_SETUP.md` - Gmail OAuth quick start
- `verify_gmail_setup.sh` - Automated verification script

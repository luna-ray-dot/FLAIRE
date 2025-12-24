# 🔴 CRITICAL: Register Firebase App Check Debug Token

## Problem Detected
Your image generation attempt shows this error:
```
Error getting App Check token. Error: App attestation failed. code: 403
```

This means Firebase App Check is enabled but the debug token isn't registered in Firebase Console.

## ✅ Solution (3 Steps - Takes 2 Minutes)

### Step 1: Find Your Debug Token
Look in the terminal output for a line like this:
```
D/FirebaseAppCheck: Firebase App Check debug token: XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX
```

**If you don't see it**, run this command to restart the app and watch for the token:
```bash
cd /home/kali/Desktop/FLAIREmm
flutter run | grep -i "app check"
```

The debug token will appear in the first few seconds of startup.

### Step 2: Register the Token in Firebase Console

1. **Go to Firebase Console**: https://console.firebase.google.com/project/maxx-a1e63/appcheck
2. **Click "App Check" in the left sidebar**
3. **Find your Android app** (com.example.axiora)
4. **Click "Manage debug tokens"**
5. **Click "Add debug token"**
6. **Paste your debug token** (from Step 1)
7. **Give it a name** (e.g., "Kali Emulator")
8. **Click "Save"**

### Step 3: Restart the App
```bash
# Stop the current app (press 'q' in the running terminal or Ctrl+C)
# Then restart:
cd /home/kali/Desktop/FLAIREmm
flutter run
```

## 🔍 Alternative: Temporarily Disable App Check for Testing

If you can't register the debug token right now, you can temporarily disable App Check enforcement:

**In Firebase Console**:
1. Go to App Check settings
2. Find "Unenforced APIs" section
3. Add these Cloud Functions to the unenforced list:
   - `geminiGenerateImage`
   - `generateImageWithImagen`

Then restart your app and try again.

## ⚠️ Why This Happened
We enabled Firebase App Check in `lib/config/firebase_config.dart` to fix the authentication errors. This is correct for production, but in development (emulator), you need to register debug tokens so the app can bypass Play Integrity attestation.

## 📋 Expected Outcome
After registering the debug token, you should see:
```
✅ App Check token obtained successfully
✅ Image generation request sent to Cloud Function
✅ Image URL returned and displayed
```

---

**Need Help?** 
- Check Firebase Console: https://console.firebase.google.com/project/maxx-a1e63/appcheck
- Look for debug token in terminal output
- Make sure you're looking at the Android app (not iOS or Web)

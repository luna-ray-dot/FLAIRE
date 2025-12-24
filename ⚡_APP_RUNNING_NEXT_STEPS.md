# 🎉 App Is Running - Next Steps

## ✅ Current Status
Your Flutter app is now running on device SM S938W with the updated Firebase configuration!

## 🔍 What to Monitor in Your Terminal/Logs

### 1. App Check Debug Token (PRIORITY 1)
Look for a message like this in your terminal:
```
[firebase_app_check] Firebase App Check debug token: 9F8E7D6C-5B4A-3210-9876-543210FEDCBA
```

**When you see it:**
1. Copy the token (the part after "debug token: ")
2. Go to: https://console.firebase.google.com/project/maxx-a1e63/appcheck/apps
3. Select your Android app (SM S938W)
4. Click "Manage debug tokens" 
5. Click "Add debug token"
6. Paste the token
7. Click "Save"

⏱️ **This only needs to be done ONCE per device**

### 2. Firestore Index Errors (PRIORITY 2)
Look for errors like:
```
[cloud_firestore] The query requires an index. You can create it here: 
https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes?create_composite=...
```

**When you see these URLs:**
1. Copy the ENTIRE URL (including all the query parameters)
2. Paste it into your browser
3. Click the "Create Index" button
4. Repeat for each URL you see
5. Wait 5-15 minutes for indexes to build

### 3. Permission Denied Errors
You should **NOT** see these anymore (we fixed them):
```
❌ OLD (Should be gone): Listen for Query(users/.../xp_history...) failed: PERMISSION_DENIED
❌ OLD (Should be gone): Listen for Query(exam_submissions...) failed: PERMISSION_DENIED
```

If you still see permission errors:
- Note which collection is failing
- Check the Firebase Console to confirm rules deployed
- Let me know and I'll help debug

### 4. Cloud Functions Auth Errors
Watch for:
```
[firebase_functions/unauthenticated] UNAUTHENTICATED
```

This should be fixed after you register the App Check debug token (Step 1 above).

### 5. Missing User Profile
You might see:
```
User profile not found: kILY7vn0vJPbrh9Sbe7X93uvbW43
```

**Options to fix:**
- Wait - it may auto-create on next sign-in
- Or manually create in Firebase Console:
  - Collection: `user_profiles`
  - Document ID: `kILY7vn0vJPbrh9Sbe7X93uvbW43`
  - Add basic fields (username, email, etc.)

## 📋 Checklist

- [ ] **App Check Token**: Copied and registered in Firebase Console
- [ ] **Index URLs**: Clicked all index creation URLs from errors
- [ ] **No Permission Errors**: Confirmed xp_history and exam_submissions work
- [ ] **Image Generation**: Test after App Check token is registered
- [ ] **Index Building**: Check Console - wait for "Enabled" status

## 🧪 Testing After Setup

### Test 1: XP History (Should Work Now)
Navigate to any area that tracks XP changes. Should load without "PERMISSION_DENIED" errors.

### Test 2: Exams (Should Work After Indexes Build)
Try viewing or taking an exam. Initially may show index URL, click it, then wait for index to build.

### Test 3: Image Generation (Should Work After App Check)
Try generating an image with the AI tutor or any image generation feature. Should work after registering the App Check debug token.

## 📊 Firebase Console Quick Links

| Service | URL |
|---------|-----|
| App Check | https://console.firebase.google.com/project/maxx-a1e63/appcheck/apps |
| Firestore Indexes | https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes |
| Firestore Rules | https://console.firebase.google.com/project/maxx-a1e63/firestore/rules |
| Cloud Functions | https://console.firebase.google.com/project/maxx-a1e63/functions/list |
| Firestore Data | https://console.firebase.google.com/project/maxx-a1e63/firestore/databases/-default-/data |

## ⏰ Time Estimates

- Registering App Check token: **30 seconds**
- Creating indexes from URLs: **2 minutes**
- Indexes building: **5-15 minutes**
- Testing everything works: **5 minutes**

**Total: ~20-30 minutes** (mostly waiting for index builds)

## 🆘 Troubleshooting

### No App Check Token Appearing?
- Check if App Check code is properly initialized
- Look in `lib/config/firebase_config.dart` - should have `FirebaseAppCheck.instance.activate()`
- Try hot restart: Press `R` in the terminal

### Index URLs Not Appearing?
- Navigate to areas that use exams or xp_history
- Try triggering queries (view exams list, check XP history, etc.)
- Indexes might already exist - check Firebase Console

### Still Getting Permission Errors?
- Verify rules deployed: https://console.firebase.google.com/project/maxx-a1e63/firestore/rules
- Check the rules tab shows recent deployment timestamp
- Try refreshing your Firebase console

## 📝 What We Fixed

✅ **Firestore Rules**:
- Added `xp_history` subcollection read/write rules
- Added `exam_submissions` collection rules with owner checks

✅ **Firebase App Check**:
- Enabled in `lib/config/firebase_config.dart`
- Debug provider for development
- Play Integrity for production

✅ **Firestore Indexes** (pending manual creation):
- 3 new composite indexes defined
- Ready to create via Console URLs

---

## 🎯 Current Action Required

**RIGHT NOW:**
1. Watch your terminal for the App Check debug token
2. Watch for any Firestore index creation URLs
3. Click each URL as they appear
4. Register the debug token when you see it

**Keep the app running** and navigate through different features to trigger all the queries that need indexes!

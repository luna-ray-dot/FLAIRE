# 🔴 CRITICAL FIREBASE FIXES - DO THESE NOW

Your app is running but **4 critical Firebase issues** are blocking functionality. Here's the exact order to fix them:

---

## ✅ Step 1: Deploy Updated Security Rules (MANUAL)

The rules have been updated in `firestore.rules` but Firebase CLI is timing out. **Deploy manually:**

### Option A: Use Firebase Console (RECOMMENDED - 2 minutes)

1. Go to: https://console.firebase.google.com/project/maxx-a1e63/firestore/rules
2. **Copy the entire contents** of `firestore.rules` from this project
3. **Paste** into the Firebase Console editor
4. Click **"Publish"**

### Option B: Try CLI again (may timeout)
```bash
cd /home/kali/Desktop/FLAIREmmmm
firebase deploy --only firestore:rules
```

**What this fixes:**
- ✅ Permission denied on `user_notifications`
- ✅ Permission denied on `users/{userId}/study_materials`
- ✅ Permission denied on `users/{userId}/practice_sessions`
- ✅ Permission denied on `ai_usage`

---

## 🔥 Step 2: Create Missing User Profile Document (CRITICAL - 1 minute)

Your user document is **completely missing**, breaking PresenceManager and other features.

### Create it in Firebase Console:

1. Go to: https://console.firebase.google.com/project/maxx-a1e63/firestore/data
2. Navigate to collection: **`user_profiles`**
3. Click **"Add document"**
4. Document ID: `kILY7vn0vJPbrh9Sbe7X93uvbW43`
5. Add these fields:

```
displayName: "Your Name" (string)
email: "approvedthuram@gmail.com" (string)
username: "approvedthuram" (string)
createdAt: [Click clock icon → Use server timestamp]
lastActive: [Click clock icon → Use server timestamp]
isOnline: false (boolean)
level: 1 (number)
xp: 0 (number)
totalXP: 0 (number)
```

6. Click **"Save"**

**What this fixes:**
- ✅ PresenceManager errors
- ✅ "No document to update" errors
- ✅ User profile features

---

## 📊 Step 3: Create Missing Firestore Indexes (5 minutes)

**10+ queries are failing** due to missing indexes. Click each URL below (opens directly to index creation page):

### Battles Collection Indexes (7 indexes):

1. **battles (status + startedAt)**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGgoKBnN0YXR1cxABGg0KCXN0YXJ0ZWRBdBACGgwKCF9fbmFtZV9fEAI
   ```

2. **battles (status + lastActivityAt)**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGgoKBnN0YXR1cxABGhAKDGxhc3RBY3Rpdml0eUF0EAIaDAoIX19uYW1lX18QAg
   ```

3. **battles (participantIds + status + completedAt) - Variant 1**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGhAKDHBhcnRpY2lwYW50SWRzEAIaDAoIX19uYW1lX18QAg
   ```

4. **battles (participantIds + status + completedAt) - Variant 2**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGhAKDHBhcnRpY2lwYW50SWRzEAIaDAoIX19uYW1lX18QAg
   ```

5. **battles (status + completedAt)**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGgoKBnN0YXR1cxABGg8KC2NvbXBsZXRlZEF0EAIaDAoIX19uYW1lX18QAg
   ```

### Tournaments Collection Indexes (2 indexes):

6. **tournaments (participants + createdAt)**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Cktwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy90b3VybmFtZW50cy9pbmRleGVzL18QARoPCgtwYXJ0aWNpcGFudHMQAhoLCgdjcmVhdGVkQXQQAhoMCghfX25hbWVfXxAC
   ```

7. **tournaments (status + createdAt)**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Cktwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy90b3VybmFtZW50cy9pbmRleGVzL18QARoKCgZzdGF0dXMQARoLCgdjcmVhdGVkQXQQAhoMCghfX25hbWVfXxAC
   ```

### User Collections Indexes (3 indexes):

8. **user_notifications (userId + timestamp)**
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=ClFwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2VyX25vdGlmaWNhdGlvbnMvaW5kZXhlcy9fEAEaCQoFdXNlcklkEAEaDQoJdGltZXN0YW1wEAIaDAoIX19uYW1lX18QAg
   ```

9. **study_materials (isCovered + uploadedAt)** - under users subcollection
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=CmNwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2Vycy9jb2xsZWN0aW9uR3JvdXBzL3N0dWR5X21hdGVyaWFscy9pbmRleGVzL18QARoNCglpc0NvdmVyZWQQARoNCgl1cGxvYWRlZEF0EAIaDAoIX19uYW1lX18QAg
   ```

10. **practice_sessions (startTime)** - under users subcollection
    ```
    https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=CmVwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2Vycy9jb2xsZWN0aW9uR3JvdXBzL3ByYWN0aWNlX3Nlc3Npb25zL2luZGV4ZXMvXxABGg0KCXN0YXJ0VGltZRACGgwKCF9fbmFtZV9fEAI
    ```

### How to use the URLs:
1. **Click each URL** (Ctrl+Click to open in new tab)
2. Firebase Console will **auto-fill the index configuration**
3. Just click **"Create index"** button
4. Repeat for all 10 indexes

⏱️ **Build time:** 5-15 minutes (Firebase builds them automatically)

**What this fixes:**
- ✅ All "FAILED_PRECONDITION" errors
- ✅ Battles queries
- ✅ Tournaments queries
- ✅ Notifications queries
- ✅ Study materials queries
- ✅ Practice sessions queries

---

## 🛡️ Step 4: Fix App Check (OPTIONAL - Security Hardening)

App Check is **failing attestation** - the app is using placeholder tokens (security risk).

### Quick Debug Token Fix (for development):

```bash
# 1. Run this to extract debug token from logs
adb logcat | grep "App Check debug token"

# OR check Flutter console output when app starts
# Look for: "App Check debug token: XXXXX-XXXX-XXXX-XXXX"
```

### Register Debug Token:
1. Go to: https://console.firebase.google.com/project/maxx-a1e63/appcheck/apps
2. Find your Android app
3. Click "Manage debug tokens"
4. Click "Add debug token"
5. Paste the token from logs
6. Click "Add"

### For Production (Play Integrity):
1. Generate SHA-256 certificate fingerprint:
   ```bash
   cd android
   ./gradlew signingReport
   ```
2. Add fingerprint to Firebase Console:
   - Go to: Project Settings → Your App → Add fingerprint
3. Wait 5-10 minutes for propagation

**What this fixes:**
- ✅ App Check token errors
- ✅ Security attestation
- ✅ API protection

---

## 🎯 PRIORITY ORDER:

1. **User Profile** (1 min) - CRITICAL: Unblocks PresenceManager
2. **Indexes** (5 min clicking + 15 min building) - CRITICAL: Unblocks all queries
3. **Security Rules** (2 min) - HIGH: Unblocks 4 collections
4. **App Check** (10 min) - MEDIUM: Security hardening

---

## ✅ After All Fixes:

### Hot Restart Your App:
```bash
# In the terminal where flutter run is active, press:
r  # Hot reload
# OR
R  # Hot restart (full app restart)
```

### Verify Fixes:
Watch the logs - you should see:
- ✅ No more "No document to update" errors
- ✅ No more "FAILED_PRECONDITION" errors  
- ✅ No more "PERMISSION_DENIED" errors
- ✅ App Check tokens working (optional)

---

## 📝 Estimated Total Time:
- **Minimum (Steps 1-3):** ~20 minutes
- **Full fix (Steps 1-4):** ~35 minutes

---

## 🆘 If Something Fails:

### Rules deployment stuck?
→ Use Firebase Console (Option A in Step 1)

### Index creation fails?
→ Check Firebase billing plan (Spark = 200 indexes limit)

### App still has errors after fixes?
→ Do a **Hot Restart** (press `R` in terminal)
→ Or **Full Restart** (stop flutter run, run again)

---

## 📊 Current Status:

✅ **DONE:**
- Build error fixed
- App running
- Initial rules deployed (xp_history, exam_submissions)
- Updated rules file ready

⚠️ **TODO:**
- Deploy updated security rules
- Create user profile document  
- Create 10 Firestore indexes
- Fix App Check attestation

---

**START HERE:** Create the user profile document (Step 2) while indexes are building!

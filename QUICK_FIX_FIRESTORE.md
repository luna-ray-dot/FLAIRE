# 🚀 Quick Fix: Firestore Setup Guide

## ⚡ 5-Minute Firestore Fix

### Step 1: Create Indexes (Click Links)

**Open Firebase Console → Your Project → Firestore Database**

The app logs provide auto-generated links. Click each one:

1. **Flashcards Review Queue Index**
   - Console will auto-populate all fields
   - Click "Create Index"
   - Wait 2-5 minutes for deployment

2. **Flashcard Reviews Index**
   - Click link from logs
   - Click "Create Index"

3. **Battle Results Index**
   - Click link from logs
   - Click "Create Index"

4. **Flashcards Last Reviewed Index**
   - Click link from logs
   - Click "Create Index"

5. **Achievements Index**
   - Click link from logs
   - Click "Create Index"

---

### Step 2: Update Security Rules

**Firebase Console → Firestore Database → Rules Tab**

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    function isSignedIn() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return isSignedIn() && request.auth.uid == userId;
    }
    
    // User profiles - public read, own write
    match /users/{userId} {
      allow read: if isSignedIn();
      allow write: if isOwner(userId);
    }
    
    // User-owned collections
    match /flashcards/{cardId} {
      allow read, write: if isSignedIn() && isOwner(resource.data.userId);
    }
    
    match /flashcard_reviews/{reviewId} {
      allow read, write: if isSignedIn() && isOwner(resource.data.userId);
    }
    
    match /battle_results/{resultId} {
      allow read: if isSignedIn();
      allow write: if isOwner(resource.data.userId);
    }
    
    match /achievements/{achievementId} {
      allow read: if isSignedIn();
      allow write: if isOwner(resource.data.userId);
    }
    
    match /analytics_events/{eventId} {
      allow read, write: if isOwner(resource.data.userId);
    }
    
    // Subcollections
    match /users/{userId}/study_sessions/{sessionId} {
      allow read, write: if isOwner(userId);
    }
    
    match /lp_wallets/{walletId} {
      allow read, write: if isOwner(walletId);
    }
    
    match /daily_goals/{goalId} {
      allow read, write: if isSignedIn() && goalId.matches('.*' + request.auth.uid + '.*');
    }
    
    match /voice_chat_sessions/{sessionId} {
      allow read, write: if isOwner(sessionId);
    }
  }
}
```

**Click "Publish" in Firebase Console**

---

### Step 3: Test the App

```bash
# Hot restart the app
flutter run

# Or full rebuild
flutter clean
flutter run
```

---

## ✅ Success Indicators

After applying fixes, you should see:

### In Terminal (No More Errors):
```
✅ No "PERMISSION_DENIED" errors
✅ No "FAILED_PRECONDITION" errors
✅ No "requires an index" messages
✅ No WorkManager initialization errors
```

### In App (Working Features):
- ✅ Flashcard reviews load instantly
- ✅ Battle history displays correctly
- ✅ Achievements page works
- ✅ Study sessions track properly
- ✅ Leaderboard shows rankings

---

## 🔧 If Indexes Take Too Long

Indexes usually deploy in 2-5 minutes, but can take up to 1 hour for large collections.

**Check Index Status:**
Firebase Console → Firestore Database → Indexes Tab

**Status States:**
- 🟡 **Building** - Wait, don't worry (2-60 min)
- 🟢 **Enabled** - Ready to use
- 🔴 **Error** - Delete and recreate

---

## 📋 Troubleshooting

### "Still seeing PERMISSION_DENIED"
- ✅ Verify rules published (check Firebase Console)
- ✅ Hot restart app (not just hot reload)
- ✅ Check `resource.data.userId` matches your user ID

### "Index not working"
- ✅ Wait 5 more minutes
- ✅ Check index status in Firebase Console
- ✅ Verify all fields match exactly

### "App still crashes on background tasks"
- ✅ Rebuild app: `flutter clean && flutter run`
- ✅ Check MainActivity.kt was updated
- ✅ Clear app data in device settings

---

## 🎯 Priority Order

1. **FIRST:** Create all 5 indexes (use auto-generated links from logs)
2. **SECOND:** Update security rules
3. **THIRD:** Publish rules in Firebase Console
4. **FOURTH:** Hot restart app
5. **FIFTH:** Test flashcard reviews, battles, achievements

---

## ⏱️ Estimated Time

| Task | Duration |
|------|----------|
| Click index creation links | 2 minutes |
| Copy & paste security rules | 1 minute |
| Wait for index deployment | 2-5 minutes |
| Test app features | 2 minutes |
| **TOTAL** | **7-10 minutes** |

---

## 📞 Need Help?

If you see persistent errors after following this guide:

1. **Check Firebase Console Logs:** Firestore → Usage → Logs
2. **Verify User Authentication:** Make sure you're logged in
3. **Check Collection Names:** Ensure they match exactly (case-sensitive)
4. **Review Index Fields:** All fields must match query requirements

---

**Pro Tip:** Keep the Firebase Console open in a browser tab while developing. You'll see real-time errors and can fix them immediately.

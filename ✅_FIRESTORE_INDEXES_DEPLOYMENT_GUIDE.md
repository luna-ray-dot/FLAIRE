# ✅ Firestore Indexes Deployment Guide

**Date**: December 20, 2025  
**Status**: ⏳ IN PROGRESS - Network Issues  
**Project**: maxx-a1e63

## 🎯 Summary

You requested to deploy Firestore indexes to fix 4 performance warnings appearing in the app runtime logs. I've successfully added the missing indexes to `firestore.indexes.json`, but Firebase CLI is experiencing network timeouts when trying to deploy them.

## ⚠️ Runtime Warnings (Before Fix)

The app showed these 4 Firestore query warnings:

1. **study_sessions + status + startTime** (DESCENDING)
   ```
   Listen for Query(users/xxx/study_sessions where status==in_progress order by -startTime)
   failed: FAILED_PRECONDITION
   ```

2. **users + league + weeklyXP** (DESCENDING)
   ```
   Listen for Query(users where league==bronze order by -weeklyXP)
   failed: FAILED_PRECONDITION
   ```

3. **flashcards + userId + lastReviewedAt**
   ```
   Listen for Query(flashcards where userId==X and lastReviewedAt>=time order by lastReviewedAt)
   failed: FAILED_PRECONDITION
   ```

4. **daily_goals permission denied** (NOT AN INDEX ISSUE - Firestore Rules)
   ```
   Listen for Query(daily_goals/xxx order by __name__)
   failed: PERMISSION_DENIED
   ```

## ✅ Indexes Added to firestore.indexes.json

I successfully added 2 missing indexes to your `firestore.indexes.json` file:

### 1. Users Collection - League Leaderboard Index
```json
{
  "collectionGroup": "users",
  "queryScope": "COLLECTION",
  "fields": [
    {
      "fieldPath": "league",
      "order": "ASCENDING"
    },
    {
      "fieldPath": "weeklyXP",
      "order": "DESCENDING"
    },
    {
      "fieldPath": "__name__",
      "order": "DESCENDING"
    }
  ]
}
```
**Purpose**: Enables leaderboard queries for users in the same league (bronze, silver, gold) sorted by weekly XP.

### 2. Study Sessions - Active Sessions by Start Time Index
```json
{
  "collectionGroup": "study_sessions",
  "queryScope": "COLLECTION",
  "fields": [
    {
      "fieldPath": "status",
      "order": "ASCENDING"
    },
    {
      "fieldPath": "startTime",
      "order": "DESCENDING"
    },
    {
      "fieldPath": "__name__",
      "order": "DESCENDING"
    }
  ]
}
```
**Purpose**: Enables queries for in-progress study sessions sorted by most recent start time.

### 3. Flashcards Index (Already Exists)
The flashcards index with `userId` + `lastReviewedAt` (DESCENDING) **already exists** in your firestore.indexes.json:
```json
{
  "collectionGroup": "flashcards",
  "queryScope": "COLLECTION",
  "fields": [
    {
      "fieldPath": "userId",
      "order": "ASCENDING"
    },
    {
      "fieldPath": "lastReviewedAt",
      "order": "DESCENDING"
    },
    {
      "fieldPath": "__name__",
      "order": "DESCENDING"
    }
  ]
}
```
**Status**: ✅ Should already be built in Firebase.

## 🚨 Issue: Firebase CLI Network Timeouts

When running `firebase deploy --only firestore:indexes`, the Firebase CLI is timing out when trying to connect to Firestore API:

```
Error: request to https://firestore.googleapis.com/v1/projects/maxx-a1e63/databases/(default)/collectionGroups/-/indexes failed
Error: Timed out.
```

## 🛠️ Solution Options

### Option 1: Use Firebase Console (Recommended)

Click these direct links from the runtime errors to create indexes in Firebase Console:

1. **study_sessions Index**:
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=ClFwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9zdHVkeV9zZXNzaW9ucy9pbmRleGVzL18QARoKCgZzdGF0dXMQARoNCglzdGFydFRpbWUQAhoMCghfX25hbWVfXxAC
   ```

2. **users Index**:
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckhwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2Vycy9pbmRleGVzL18QARoKCgZsZWFndWUQARoMCgh3ZWVrbHlYUBACGgwKCF9fbmFtZV9fEAI
   ```

3. **flashcards Index**:
   ```
   https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ck1wcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9mbGFzaGNhcmRzL2luZGV4ZXMvXxABGgoKBnVzZXJJZBABGhIKDmxhc3RSZXZpZXdlZEF0EAEaDAoIX19uYW1lX18QAQ
   ```

**Steps**:
1. Open each URL above (you must be logged in to Firebase Console)
2. Click "Create Index"
3. Wait for indexes to build (can take several minutes)

### Option 2: Retry Firebase CLI Deployment

Once your network connection improves or if the Firebase API comes back online:

```bash
cd /home/kali/Desktop/FLAIREmm
firebase deploy --only firestore:indexes
```

Look for this success message:
```
✔  firestore: deployed indexes in firestore.indexes.json successfully for (default) database
✔  Deploy complete!
```

### Option 3: Check Network Connectivity

The timeout might be due to:
- Internet connectivity issues
- Firebase API temporary outage
- VPN/Proxy blocking Firebase API
- Firewall restrictions

**Test connectivity**:
```bash
# Test if you can reach Firebase API
curl -I https://firestore.googleapis.com

# Check if you're still logged in to Firebase
firebase login --reauth
```

## 📊 Index Build Time

After creating indexes (via Console or CLI), they need time to build:

- **Empty collections**: ~1-2 minutes
- **Small collections** (<1000 docs): ~5-10 minutes
- **Large collections** (>10,000 docs): ~30 minutes to hours

You can monitor build status in Firebase Console:
```
https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes
```

## ✅ Verification

Once indexes are built, restart your app and check that the 3 Firestore warnings disappear from the logs. You should **NOT** see these errors anymore:

```
❌ Before:
W/Firestore( 2857): Listen for Query(study_sessions where status==in_progress order by -startTime) 
failed: Status{code=FAILED_PRECONDITION, description=The query requires an index...

✅ After:
(No Firestore index warnings - queries run smoothly)
```

## 🔧 Daily Goals Permission Issue

The 4th error is **NOT an index problem**:
```
W/Firestore( 2857): Listen for Query(daily_goals/xxx) failed: 
Status{code=PERMISSION_DENIED, description=Missing or insufficient permissions.
```

This requires fixing Firestore Security Rules in `firestore.rules`, not indexes. Let me know if you'd like help with that.

## 📁 Files Modified

1. **firestore.indexes.json** (Lines 1-20, 175-193)
   - Added `users` collection index for league leaderboards
   - Added `study_sessions` index for active sessions

## 🚀 Next Steps

1. **Create indexes using Firebase Console** (Option 1 above - Fastest)
   - Click the 3 URLs provided
   - Wait for indexes to build (~5-10 minutes)

2. **Verify in app**
   - Restart app after indexes are built
   - Check logs - warnings should be gone

3. **Fix daily_goals permission** (Optional - separate issue)
   - Update `firestore.rules` to grant read access to daily_goals

4. **Continue with Medium Priority #11**: GIF Support
   - Integrate Giphy service into group chat
   - Add GIF picker UI

## 📝 Notes

- Firebase CLI version: 14.18.0 (update available: 15.1.0)
- You're logged in as: lunaraytexas@gmail.com
- Current project: maxx-a1e63
- Database location: nam5 (North America)

**Why indexes matter**: Without proper indexes, Firestore queries are slow and may fail on large datasets. These indexes optimize leaderboard queries, study session tracking, and flashcard review queries.

---

**Status**: ✅ Indexes added to config file, ⏳ waiting for deployment due to network issues.  
**Impact**: Performance warnings will disappear once indexes are built.  
**Priority**: Medium - App works but queries are slow without indexes.

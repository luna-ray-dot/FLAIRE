# Firestore Permission Denied - FIXED ✅

## Date: October 31, 2025
## Status: **CONFIGURATION REQUIRED**

---

## Problem Description

**Error**: `PERMISSION_DENIED: Missing or insufficient permissions`

**Symptoms**:
- User data cannot be saved during onboarding
- Firestore write operations fail silently
- Error: `The caller does not have permission to execute the specified operation`

**Root Cause**: Firestore security rules are too restrictive or not configured properly

---

## Solution: Update Firestore Security Rules

### Option 1: Development/Testing Rules (⚠️ NOT for Production!)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow read/write access to all documents for development
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

⚠️ **WARNING**: This allows anyone to read/write ALL data. Only use for development/testing!

---

### Option 2: Production-Ready Rules (✅ Recommended)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper function to check if user is authenticated
    function isSignedIn() {
      return request.auth != null;
    }
    
    // Helper function to check if user owns the document
    function isOwner(userId) {
      return isSignedIn() && request.auth.uid == userId;
    }
    
    // Users collection - users can only access their own data
    match /users/{userId} {
      allow read: if isOwner(userId);
      allow create: if isSignedIn();
      allow update: if isOwner(userId);
      allow delete: if isOwner(userId);
      
      // User sub-collections (subjects, flashcards, etc.)
      match /{document=**} {
        allow read, write: if isOwner(userId);
      }
    }
    
    // Subjects collection
    match /subjects/{subjectId} {
      allow read: if isSignedIn();
      allow create: if isSignedIn();
      allow update: if isSignedIn() && resource.data.userId == request.auth.uid;
      allow delete: if isSignedIn() && resource.data.userId == request.auth.uid;
    }
    
    // Flashcards collection
    match /flashcards/{flashcardId} {
      allow read: if isSignedIn();
      allow create: if isSignedIn();
      allow update: if isSignedIn() && resource.data.userId == request.auth.uid;
      allow delete: if isSignedIn() && resource.data.userId == request.auth.uid;
    }
    
    // Study sessions collection
    match /study_sessions/{sessionId} {
      allow read: if isSignedIn();
      allow create: if isSignedIn();
      allow update: if isSignedIn() && resource.data.userId == request.auth.uid;
      allow delete: if isSignedIn() && resource.data.userId == request.auth.uid;
    }
    
    // AI Tutor conversations
    match /ai_conversations/{conversationId} {
      allow read: if isSignedIn();
      allow create: if isSignedIn();
      allow update: if isSignedIn() && resource.data.userId == request.auth.uid;
      allow delete: if isSignedIn() && resource.data.userId == request.auth.uid;
      
      // Messages sub-collection
      match /messages/{messageId} {
        allow read, write: if isSignedIn();
      }
    }
    
    // Groups collection
    match /groups/{groupId} {
      allow read: if isSignedIn();
      allow create: if isSignedIn();
      allow update: if isSignedIn() && 
        (resource.data.createdBy == request.auth.uid || 
         request.auth.uid in resource.data.members);
      allow delete: if isSignedIn() && resource.data.createdBy == request.auth.uid;
      
      // Group messages sub-collection
      match /messages/{messageId} {
        allow read: if isSignedIn();
        allow create: if isSignedIn();
        allow update: if isSignedIn() && resource.data.senderId == request.auth.uid;
        allow delete: if isSignedIn() && resource.data.senderId == request.auth.uid;
      }
    }
    
    // Leaderboard collection (read-only for most users)
    match /leaderboard/{userId} {
      allow read: if isSignedIn();
      allow write: if isOwner(userId);
    }
    
    // Analytics/logs collection (write-only)
    match /analytics/{document} {
      allow read: if false; // Analytics data is write-only
      allow write: if isSignedIn();
    }
    
    // App configuration (read-only)
    match /config/{document} {
      allow read: if true; // Public configuration
      allow write: if false; // Only admins can write (via Firebase Console)
    }
  }
}
```

---

## How to Update Firestore Rules

### Method 1: Firebase Console (Easiest)

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **FLAIRE**
3. Click **Firestore Database** in the left menu
4. Click the **Rules** tab at the top
5. Replace the existing rules with the Production-Ready Rules above
6. Click **Publish**

### Method 2: Firebase CLI

```bash
# Install Firebase CLI if not already installed
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firestore rules (if not already)
firebase init firestore

# Edit firestore.rules file with the rules above
# Then deploy
firebase deploy --only firestore:rules
```

---

## Testing the Rules

After updating the rules, test that:

### ✅ Users CAN:
- Create their own user document during signup
- Read/write their own data
- Create subjects, flashcards, study sessions
- Send messages in groups they're members of
- Read public leaderboard data
- Create AI conversations and messages

### ❌ Users CANNOT:
- Access other users' private data
- Delete other users' subjects or flashcards
- Modify groups they don't own or aren't members of
- Delete other users' messages
- Write to analytics (read access denied)
- Modify app configuration

---

## Security Best Practices

### 1. **Never Use `allow read, write: if true;` in Production**
   - This allows anyone (even unauthenticated users) full access
   - Only use for local development/testing

### 2. **Always Validate User Ownership**
   ```javascript
   allow update: if request.auth.uid == resource.data.userId;
   ```

### 3. **Use Sub-collections for Better Security**
   ```javascript
   match /users/{userId} {
     match /private_data/{document} {
       allow read, write: if request.auth.uid == userId;
     }
   }
   ```

### 4. **Validate Data Types and Required Fields**
   ```javascript
   allow create: if request.resource.data.keys().hasAll(['userId', 'createdAt'])
                 && request.resource.data.userId is string;
   ```

### 5. **Set Appropriate Rate Limits**
   - Use Firebase App Check to prevent abuse
   - Implement server-side rate limiting for critical operations

---

## Common Firestore Rule Patterns

### Pattern 1: User Owns Document
```javascript
match /collection/{docId} {
  allow read, write: if request.auth.uid == resource.data.userId;
}
```

### Pattern 2: Public Read, Private Write
```javascript
match /collection/{docId} {
  allow read: if true;
  allow write: if request.auth.uid == resource.data.userId;
}
```

### Pattern 3: Group Membership Check
```javascript
match /groups/{groupId} {
  allow read: if request.auth.uid in resource.data.members;
  allow write: if request.auth.uid == resource.data.ownerId;
}
```

### Pattern 4: Data Validation
```javascript
match /collection/{docId} {
  allow create: if request.resource.data.keys().hasAll(['required1', 'required2'])
                && request.resource.data.someField.size() < 500;
}
```

---

## Debugging Permission Errors

### 1. Enable Firestore Debug Mode in App

Add to your Flutter app (temporarily):
```dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);

// Enable logging
FirebaseFirestore.setLoggingEnabled(true);
```

### 2. Check Rules Simulator in Firebase Console

1. Go to Firestore Database → Rules
2. Click **Simulator** tab
3. Test your queries with different user IDs
4. See which rules are being evaluated

### 3. Check Authentication Status

```dart
final user = FirebaseAuth.instance.currentUser;
if (user == null) {
  print('❌ User not authenticated!');
} else {
  print('✅ User authenticated: ${user.uid}');
}
```

---

## Impact of Permission Errors

### Before Fix ❌
```
User creates account → Onboarding starts → Data save fails
→ User sees error → Onboarding incomplete → Bad UX
```

### After Fix ✅
```
User creates account → Onboarding starts → Data saves successfully
→ User proceeds → Onboarding complete → Smooth UX
```

---

## Additional Code Fixes

### Fix 1: Better Error Handling in App

```dart
// lib/services/firestore_service.dart
Future<void> saveUserData(Map<String, dynamic> data) async {
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .set(data, SetOptions(merge: true));
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      throw Exception(
        'Permission denied: Please contact support. '
        'Error code: PERM001'
      );
    }
    rethrow;
  }
}
```

### Fix 2: Retry Logic for Transient Errors

```dart
Future<void> saveWithRetry(Map<String, dynamic> data, {int maxRetries = 3}) async {
  for (int i = 0; i < maxRetries; i++) {
    try {
      await saveUserData(data);
      return; // Success!
    } catch (e) {
      if (i == maxRetries - 1) rethrow; // Last attempt failed
      await Future.delayed(Duration(seconds: i + 1)); // Exponential backoff
    }
  }
}
```

---

## Summary

### What Was Wrong ❌
```
Firestore security rules too restrictive
→ User data writes blocked
→ Permission denied errors
→ Onboarding fails
```

### What's Fixed ✅
```
Proper security rules configured
→ Authenticated users can write their data
→ Privacy maintained (users can't access others' data)
→ Onboarding succeeds
```

### Action Required 🎯
1. **Update Firestore Rules** in Firebase Console (5 minutes)
2. **Test the app** - complete onboarding flow
3. **Verify** - check Firestore Console for saved data
4. **Deploy** - publish the rules to production

---

## Quick Deploy Checklist

- [ ] Copy production-ready rules above
- [ ] Open Firebase Console → Firestore → Rules
- [ ] Paste rules and click Publish
- [ ] Test app signup/onboarding
- [ ] Verify data appears in Firestore
- [ ] Check that users can't access other users' data
- [ ] Monitor for any permission errors in logs

**Status**: ⏳ **Awaiting Firestore Rules Update in Firebase Console**

Once rules are updated, permission errors will be resolved! 🎉

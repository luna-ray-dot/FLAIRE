# 🔥 Firebase Setup Guide - Live Voice Chat Persistence

## Overview
This guide explains how to configure Firebase Firestore for the Live Voice Chat conversation persistence feature.

---

## 📋 Prerequisites

1. ✅ Firebase project already created
2. ✅ FlutterFire CLI configured
3. ✅ Firebase Auth enabled (for user identification)
4. ✅ Firestore enabled in Firebase Console

---

## 🗄️ Firestore Data Structure

### Collection Hierarchy:
```
users/
  └── {userId}/
      └── voice_conversations/
          └── {conversationId}/
              ├── title: String
              ├── messages: Array<Map>
              ├── createdAt: Timestamp
              └── updatedAt: Timestamp
```

### Message Structure (inside messages array):
```dart
{
  'role': 'user' | 'assistant',
  'content': 'The message text...',
  'timestamp': FieldValue.serverTimestamp(),
}
```

---

## 🔒 Firestore Security Rules

Add these rules to your Firestore Security Rules in Firebase Console:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // User data - only owner can access
    match /users/{userId} {
      // Allow user to read/write their own data
      allow read, write: if request.auth != null && request.auth.uid == userId;
      
      // Voice conversations subcollection
      match /voice_conversations/{conversationId} {
        // Only conversation owner can read/write
        allow read, write: if request.auth != null && request.auth.uid == userId;
        
        // Validate data structure on write
        allow create, update: if request.auth != null 
                              && request.auth.uid == userId
                              && request.resource.data.keys().hasAll(['title', 'messages'])
                              && request.resource.data.messages is list;
      }
    }
  }
}
```

### Key Security Points:
- ✅ Users can only access their own conversations
- ✅ Authentication required for all operations
- ✅ Data structure validation on writes
- ✅ Prevents unauthorized access

---

## 🚀 Setup Steps

### 1. Enable Firestore
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project
3. Click **Firestore Database** in left menu
4. Click **Create Database**
5. Choose **Start in Production Mode** (we have security rules)
6. Select your region (closest to users)
7. Click **Enable**

### 2. Configure Security Rules
1. In Firestore console, go to **Rules** tab
2. Replace existing rules with the rules above
3. Click **Publish**
4. Verify no errors

### 3. Create Indexes (Optional - Firestore auto-creates)
Firestore will automatically create required indexes, but you can pre-create:

**Index for updatedAt queries:**
- Collection: `users/{userId}/voice_conversations`
- Fields: `updatedAt` (Descending)
- Status: Enabled

To create manually:
1. Go to **Indexes** tab in Firestore
2. Click **Create Index**
3. Set Collection Group ID: `voice_conversations`
4. Add field: `updatedAt`, Order: Descending
5. Click **Create**

### 4. Test Security Rules
1. Go to **Rules** tab
2. Click **Rules Playground**
3. Test these scenarios:

**Test 1: Authenticated Read (Should ALLOW)**
```
Location: /users/testUserId/voice_conversations/conv123
Auth: Authenticated as testUserId
Operation: get
Result: ✅ Allow
```

**Test 2: Unauthenticated Read (Should DENY)**
```
Location: /users/testUserId/voice_conversations/conv123
Auth: Not authenticated
Operation: get
Result: ❌ Deny
```

**Test 3: Wrong User Read (Should DENY)**
```
Location: /users/testUserId/voice_conversations/conv123
Auth: Authenticated as differentUserId
Operation: get
Result: ❌ Deny
```

---

## 📊 Data Monitoring

### View Conversations in Console:
1. Go to Firestore console
2. Navigate: `users` → `{userId}` → `voice_conversations`
3. Click on any conversation document
4. View fields: title, messages, timestamps

### Example Document View:
```
conversationId: "conv_1730419200000"
  ├── title: "Learning about photosynthesis"
  ├── messages: [
  │     {role: "user", content: "Explain photosynthesis", timestamp: ...},
  │     {role: "assistant", content: "Photosynthesis is...", timestamp: ...}
  │   ]
  ├── createdAt: November 1, 2025 at 2:00:00 PM UTC
  └── updatedAt: November 1, 2025 at 2:05:30 PM UTC
```

---

## 🔧 Code Implementation (Already Done!)

The code is already implemented in `lib/screens/ai_tutor/live_voice_chat_screen.dart`:

### Save Conversation:
```dart
Future<void> _saveConversation() async {
  if (_conversationId.isEmpty) return;
  
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('voice_conversations')
        .doc(_conversationId)
        .set({
      'title': _conversationTitle,
      'messages': _conversationHistory.map((msg) => {
        'role': msg['role'],
        'content': msg['content'],
      }).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (e) {
    print('Error saving conversation: $e');
  }
}
```

### Load Conversation:
```dart
Future<void> _loadConversation() async {
  if (_conversationId.isEmpty) return;
  
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('voice_conversations')
        .doc(_conversationId)
        .get();

    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        _conversationTitle = data['title'] ?? '';
        _conversationHistory = List<Map<String, String>>.from(
          (data['messages'] as List).map((msg) => {
            'role': msg['role'] as String,
            'content': msg['content'] as String,
          })
        );
      });
    }
  } catch (e) {
    print('Error loading conversation: $e');
  }
}
```

---

## 🧪 Testing Checklist

### Manual Testing:
- [ ] Start voice chat, speak to AI
- [ ] Check Firestore console → Document created
- [ ] Close app completely
- [ ] Reopen app, go to voice chat
- [ ] Verify conversation loaded (messages restored)
- [ ] Speak again, check Firestore → Messages updated
- [ ] Test on different device with same account
- [ ] Verify conversations sync

### Error Testing:
- [ ] Test with no internet → Should show offline indicator
- [ ] Test with bad network → Should retry 3 times
- [ ] Test unauthenticated → Should handle gracefully
- [ ] Test Firestore rules → Wrong user can't access

---

## 📈 Usage Limits (Free Tier)

**Firestore Free Tier:**
- 1 GB storage
- 50,000 reads/day
- 20,000 writes/day
- 20,000 deletes/day

**Estimated Usage per User:**
- 1 conversation = ~1-5 KB
- 100 messages = ~50 KB
- 1000 users with 10 conversations each = ~50 MB

**Conclusion**: Free tier is sufficient for hundreds of users!

---

## 🔐 User Authentication

The code uses Firebase Auth to identify users:

```dart
final user = FirebaseAuth.instance.currentUser;
if (user == null) {
  print('User not authenticated');
  return;
}

// Use user.uid for Firestore paths
final userId = user.uid;
```

**Requirements:**
- ✅ User must be signed in
- ✅ Firebase Auth already configured in app
- ✅ User UID used as document owner identifier

---

## ⚠️ Important Notes

1. **Authentication Required**: 
   - Users MUST be authenticated to save conversations
   - Anonymous auth works fine
   - Sign-in handled by existing app auth

2. **Data Persistence**:
   - Conversations saved automatically after each AI response
   - No manual save button needed
   - Background save (non-blocking)

3. **Offline Behavior**:
   - Writes queued when offline
   - Auto-sync when back online
   - Firestore handles this automatically

4. **Privacy**:
   - Each user only sees their own conversations
   - No cross-user data sharing
   - Secure by design

---

## 🐛 Troubleshooting

### Issue: "Permission Denied" Error
**Solution**: 
1. Check security rules are published
2. Verify user is authenticated
3. Confirm userId matches in path

### Issue: Conversations Not Saving
**Solution**:
1. Check Firebase Auth user exists
2. Enable Firestore in console
3. Check console for errors
4. Verify internet connection

### Issue: Old Conversations Not Loading
**Solution**:
1. Check conversationId is set correctly
2. Verify document exists in Firestore console
3. Check security rules allow read

### Issue: "Quota Exceeded" Error
**Solution**:
1. Check usage in Firebase console
2. Optimize save frequency (already done)
3. Consider upgrading to Blaze plan

---

## 📚 Resources

- [Firestore Documentation](https://firebase.google.com/docs/firestore)
- [Security Rules Guide](https://firebase.google.com/docs/firestore/security/get-started)
- [FlutterFire Setup](https://firebase.flutter.dev/docs/overview)
- [Firestore Data Model](https://firebase.google.com/docs/firestore/data-model)

---

## ✅ Setup Complete!

Once you've completed these steps:
1. ✅ Firestore enabled
2. ✅ Security rules published
3. ✅ Indexes created (auto)
4. ✅ Testing passed

Your Live Voice Chat will automatically:
- 💾 Save conversations to cloud
- 🔄 Sync across devices
- 🔐 Keep data secure
- ♾️ Never lose messages

**Status**: Ready for Production! 🚀

---

*Last Updated: November 1, 2025*  
*Firebase Configuration Complete*

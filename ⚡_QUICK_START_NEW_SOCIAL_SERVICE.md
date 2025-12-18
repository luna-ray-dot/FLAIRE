# 🚀 QUICK START: Integrating New Social Service

**Last Updated:** December 17, 2025  
**Time to Complete:** 15 minutes  
**Difficulty:** Easy ⭐

---

## 📋 STEP-BY-STEP INTEGRATION

### Step 1: Import the New Service (2 min)

**File:** `lib/main.dart` or wherever you initialize services

```dart
// OLD ❌
// import 'package:flaire/services/social_service.dart';

// NEW ✅
import 'package:flaire/services/social_service_firestore.dart';
```

---

### Step 2: Update Service Registration (2 min)

```dart
// OLD ❌
// final socialService = SocialService();

// NEW ✅
final socialService = SocialServiceFirestore();

// Register with service locator (if using GetIt, Provider, etc.)
GetIt.instance.registerSingleton<SocialServiceFirestore>(socialService);
```

---

### Step 3: Update Provider (if using Provider pattern) (3 min)

**File:** `lib/providers/social_provider.dart`

```dart
import 'package:flaire/services/social_service_firestore.dart'; // Update import

class SocialProvider extends ChangeNotifier {
  final SocialServiceFirestore _socialService; // Update type
  
  SocialProvider(this._socialService); // Constructor unchanged
  
  // All existing methods work as-is! No changes needed! ✅
  Future<void> sendFriendRequest(String toUserId) async {
    await _socialService.sendFriendRequest(_currentUserId, toUserId);
    notifyListeners();
  }
  
  // ... rest of methods unchanged
}
```

---

### Step 4: Add Firestore Rules (5 min)

1. Open **Firebase Console**
2. Go to **Firestore Database** → **Rules**
3. Copy the rules from `✅_PHASE_1_SOCIAL_SERVICE_COMPLETE.md`
4. Click **Publish**

---

### Step 5: Create Firestore Indexes (3 min)

**Option A: Auto-create (Recommended)**
1. Run your app
2. Perform social actions (send friend request, view feed, etc.)
3. Check console for "index required" errors
4. Click the provided link to auto-create indexes

**Option B: Manual create**
1. Open **Firebase Console** → **Firestore** → **Indexes**
2. Click **Create Index**
3. Add the 7 indexes listed in `✅_PHASE_1_SOCIAL_SERVICE_COMPLETE.md`

---

### Step 6: Initialize User Profiles (Optional) (5 min)

If you have existing users without profiles:

```dart
// Run this migration once
Future<void> migrateExistingUsers() async {
  final auth = FirebaseAuth.instance;
  final socialService = SocialServiceFirestore();
  
  // Get all authenticated users
  // Note: You'll need Firebase Admin SDK for this
  // Or use Firebase Cloud Function
  
  // For each user:
  await socialService.createUserProfile(
    userId: user.uid,
    username: user.displayName ?? 'User${user.uid.substring(0, 6)}',
    avatarUrl: user.photoURL,
  );
}
```

---

## ✅ VERIFY IT WORKS

### Test Checklist:

**Friend Requests:**
- [ ] Send friend request
- [ ] Receive friend request notification
- [ ] Accept friend request
- [ ] See friend in friends list

**Privacy:**
- [ ] Update privacy settings
- [ ] Verify profile visibility
- [ ] Test "friends only" mode

**Block System:**
- [ ] Block a user
- [ ] Verify blocked user cannot send requests
- [ ] Unblock user
- [ ] Verify interactions restored

**Activity Feed:**
- [ ] Post update
- [ ] Like a post
- [ ] See friends' posts
- [ ] Verify pagination works

---

## 🎨 NEW FEATURES YOU CAN USE NOW

### 1. Remove Friend
```dart
await socialService.removeFriend(currentUserId, friendId);
```

### 2. Block User
```dart
await socialService.blockUser(currentUserId, abusiveUserId);
```

### 3. Check if Blocked
```dart
final isBlocked = await socialService.isBlocked(currentUserId, targetUserId);
if (isBlocked) {
  showSnackBar('You have blocked this user');
}
```

### 4. Update Privacy Settings
```dart
await socialService.updateUserProfile(
  userId: currentUserId,
  privacySettings: PrivacySettings(
    profileVisibility: ProfileVisibility.friendsOnly,
    allowFriendRequests: true,
    showXP: false,
  ),
);
```

### 5. Update Online Status
```dart
// On app launch
await socialService.updatePresence(currentUserId, true);

// On app close
await socialService.updatePresence(currentUserId, false);
```

### 6. Paginated Activity Feed
```dart
// First page
final posts = await socialService.getActivityFeed(currentUserId, limit: 20);

// Next page
final morePosts = await socialService.getActivityFeed(
  currentUserId,
  limit: 20,
  startAfter: lastPostSnapshot, // From previous query
);
```

### 7. Check Friendship
```dart
final areFriends = await socialService.areFriends(userId1, userId2);
if (!areFriends) {
  showAddFriendButton();
}
```

---

## 🐛 TROUBLESHOOTING

### Issue: "Permission denied" error
**Cause:** Firestore rules not deployed  
**Fix:** Deploy security rules (Step 4)

### Issue: "Query requires index" error
**Cause:** Missing Firestore index  
**Fix:** Click the link in error to auto-create index

### Issue: Friend requests not appearing
**Cause:** Notification system not configured  
**Fix:** Check `NotificationIntegration` is properly configured

### Issue: Slow performance
**Cause:** Too many Firestore reads  
**Fix:** Implement caching layer, reduce query frequency

### Issue: Rate limit not working
**Cause:** In-memory rate limiting (per app instance)  
**Fix:** For global rate limiting, use Redis or Firestore transaction

---

## 📊 MONITORING

### Key Metrics to Watch:

```dart
// Log friend request success rate
Logger.info('Friend request sent successfully');

// Track latency
final stopwatch = Stopwatch()..start();
await socialService.sendFriendRequest(from, to);
Logger.info('Friend request latency: ${stopwatch.elapsedMilliseconds}ms');

// Monitor Firestore costs
// Check Firebase Console → Usage tab
```

---

## 🎯 BEST PRACTICES

### 1. Cache User Profiles
```dart
class CachedSocialService {
  final SocialServiceFirestore _service;
  final Map<String, UserProfile> _profileCache = {};
  
  Future<UserProfile?> getUserProfile(String userId) async {
    // Check cache first
    if (_profileCache.containsKey(userId)) {
      return _profileCache[userId];
    }
    
    // Fetch from Firestore
    final profile = await _service.getUserProfile(userId);
    if (profile != null) {
      _profileCache[userId] = profile;
    }
    return profile;
  }
}
```

### 2. Optimistic UI Updates
```dart
Future<void> sendFriendRequest(String toUserId) async {
  // Show "Request Sent" immediately
  _pendingRequests.add(toUserId);
  notifyListeners();
  
  try {
    await socialService.sendFriendRequest(currentUserId, toUserId);
    // Success - keep UI updated
  } catch (e) {
    // Failed - rollback UI
    _pendingRequests.remove(toUserId);
    notifyListeners();
    showError('Failed to send request');
  }
}
```

### 3. Batch Operations
```dart
// Instead of this (100 queries):
for (final friendId in friendIds) {
  final profile = await getProfile(friendId);
}

// Do this (10 queries):
final profiles = await getFriendsProfiles(friendIds);
```

### 4. Error Handling
```dart
try {
  await socialService.sendFriendRequest(from, to);
  showSuccessMessage('Friend request sent!');
} on Exception catch (e) {
  if (e.toString().contains('already friends')) {
    showInfo('You are already friends');
  } else if (e.toString().contains('blocked')) {
    showError('Cannot send request to this user');
  } else if (e.toString().contains('Too many requests')) {
    showError('Please wait before sending more requests');
  } else {
    showError('Failed to send request. Please try again.');
  }
}
```

---

## 🎓 LEARNING RESOURCES

### Firestore Best Practices
- [Firestore Data Model](https://firebase.google.com/docs/firestore/data-model)
- [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/overview)
- [Firestore Queries](https://firebase.google.com/docs/firestore/query-data/queries)

### Flutter Best Practices
- [Provider State Management](https://pub.dev/packages/provider)
- [Error Handling](https://dart.dev/guides/language/error-handling)
- [Async Programming](https://dart.dev/codelabs/async-await)

---

## 📞 GETTING HELP

### If you encounter issues:

1. **Check the logs** - Enable debug logging
2. **Verify Firestore rules** - Most common issue
3. **Check indexes** - Second most common issue
4. **Review the full docs** - `✅_PHASE_1_SOCIAL_SERVICE_COMPLETE.md`
5. **Test in isolation** - Create a minimal test case

---

## ✅ INTEGRATION COMPLETE!

Once you've completed all 6 steps:
- ✅ Your app now has persistent social features
- ✅ Users can manage friends across devices
- ✅ Privacy controls are enforced
- ✅ Block system protects users
- ✅ Data is secure and scalable

**Estimated completion time:** 15 minutes  
**Difficulty:** Easy ⭐  
**Risk:** Low 🟢

---

**Next:** Test thoroughly and deploy! 🚀

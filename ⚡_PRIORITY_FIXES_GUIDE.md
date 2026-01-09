# ⚡ QUICK FIX GUIDE - Priority Issues
**For:** Marketplace, Social, Groups, Friends & Profile Features  
**Date:** January 8, 2026

---

## 🎯 HIGH PRIORITY FIXES

### FIX #1: Real-Time Presence System (Friends Feature)

**Current Issue:** Online status is simulated, not real-time  
**Impact:** Users see fake online status  
**Estimated Time:** 2 hours

#### Step 1: Create Presence Service
Create `lib/services/user_presence_service.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

enum PresenceStatus { online, away, studying, inBattle, offline }

class UserPresenceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  /// Update user's presence status
  Future<void> updatePresence({
    required String userId,
    required PresenceStatus status,
    String? currentActivity,
    String? currentSubject,
  }) async {
    try {
      await _firestore.collection('user_presence').doc(userId).set({
        'status': status.name,
        'lastSeen': FieldValue.serverTimestamp(),
        'currentActivity': currentActivity,
        'currentSubject': currentSubject,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      Logger.info('Updated presence for $userId: ${status.name}');
    } catch (e) {
      Logger.error('Error updating presence: $e');
    }
  }
  
  /// Set user online when app opens
  Future<void> setOnline(String userId) async {
    await updatePresence(userId: userId, status: PresenceStatus.online);
  }
  
  /// Set user offline when app closes
  Future<void> setOffline(String userId) async {
    await updatePresence(userId: userId, status: PresenceStatus.offline);
  }
  
  /// Listen to friend's presence
  Stream<Map<String, dynamic>> listenToPresence(String userId) {
    return _firestore
        .collection('user_presence')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        return {
          'status': PresenceStatus.offline.name,
          'lastSeen': DateTime.now(),
        };
      }
      return snapshot.data()!;
    });
  }
  
  /// Get online friends (for a list of friend IDs)
  Stream<List<Map<String, dynamic>>> getOnlineFriends(List<String> friendIds) {
    if (friendIds.isEmpty) {
      return Stream.value([]);
    }
    
    // Firestore 'in' query supports max 10 items, so batch queries
    final chunks = <List<String>>[];
    for (var i = 0; i < friendIds.length; i += 10) {
      chunks.add(friendIds.sublist(
        i,
        i + 10 > friendIds.length ? friendIds.length : i + 10,
      ));
    }
    
    return Stream.fromIterable(chunks).asyncMap((chunk) async {
      final snapshot = await _firestore
          .collection('user_presence')
          .where(FieldPath.documentId, whereIn: chunk)
          .where('status', whereIn: ['online', 'studying', 'inBattle'])
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'userId': doc.id,
          ...data,
        };
      }).toList();
    }).expand((element) => [element]).toList().asStream();
  }
}
```

#### Step 2: Update SocialProvider

In `lib/providers/social_provider.dart`, replace simulation with real-time:

```dart
// Remove _simulateOnlineStatus() method

// Add real-time presence listener
final UserPresenceService _presenceService = UserPresenceService();
final Map<String, StreamSubscription> _presenceSubscriptions = {};

Future<void> loadFriendsWithPresence(String userId) async {
  await loadFriends(userId);
  
  // Listen to each friend's presence
  for (final friend in _friends) {
    _presenceSubscriptions[friend.friendId]?.cancel();
    _presenceSubscriptions[friend.friendId] = _presenceService
        .listenToPresence(friend.friendId)
        .listen((presenceData) {
      _onlineStatus[friend.friendId] = 
          presenceData['status'] != 'offline';
      _currentActivity[friend.friendId] = 
          presenceData['currentActivity'];
      notifyListeners();
    });
  }
}

@override
void dispose() {
  // Cancel all presence subscriptions
  for (final sub in _presenceSubscriptions.values) {
    sub.cancel();
  }
  super.dispose();
}
```

#### Step 3: Update App Lifecycle

In your main app widget or auth provider:

```dart
class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final UserPresenceService _presenceService = UserPresenceService();
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setUserOnline();
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setUserOffline();
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    switch (state) {
      case AppLifecycleState.resumed:
        _presenceService.setOnline(userId);
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _presenceService.updatePresence(
          userId: userId,
          status: PresenceStatus.away,
        );
        break;
      case AppLifecycleState.detached:
        _presenceService.setOffline(userId);
        break;
      default:
        break;
    }
  }
  
  Future<void> _setUserOnline() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await _presenceService.setOnline(userId);
    }
  }
  
  Future<void> _setUserOffline() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await _presenceService.setOffline(userId);
    }
  }
}
```

---

### FIX #2: Message Pagination (Groups Feature)

**Current Issue:** Loads all messages at once (performance issue)  
**Impact:** Slow for groups with 1000+ messages  
**Estimated Time:** 1.5 hours

#### Step 1: Update GroupChatProvider

In `lib/providers/group_chat_provider.dart`:

```dart
// Add pagination state
int _messageLimit = 50;
DocumentSnapshot? _lastMessageDoc;
bool _hasMoreMessages = true;

bool get hasMoreMessages => _hasMoreMessages;

// Update loadMessages to support pagination
Future<void> loadMessages(String groupId, {bool loadMore = false}) async {
  try {
    _isLoading = true;
    notifyListeners();

    if (!loadMore) {
      // Cancel existing subscription
      await _cancelMessageSubscription();
      _currentGroupId = groupId;
      _lastMessageDoc = null;
      _hasMoreMessages = true;
      _messages.clear();
    }

    // Build query with pagination
    Query query = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(_messageLimit);

    // If loading more, start after last document
    if (loadMore && _lastMessageDoc != null) {
      query = query.startAfterDocument(_lastMessageDoc!);
    }

    final snapshot = await query.get();
    
    if (snapshot.docs.isEmpty) {
      _hasMoreMessages = false;
    } else {
      _lastMessageDoc = snapshot.docs.last;
      
      final newMessages = snapshot.docs
          .map((doc) => GroupMessage.fromMap(doc.data()))
          .toList();
      
      if (loadMore) {
        _messages.addAll(newMessages);
      } else {
        _messages = newMessages;
        
        // Set up real-time listener for new messages only
        _messageSubscription = _firestore
            .collection('groups')
            .doc(groupId)
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(1)
            .snapshots()
            .listen((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            final latestMessage = GroupMessage.fromMap(
              snapshot.docs.first.data(),
            );
            
            // Only add if not already in list
            if (!_messages.any((m) => m.id == latestMessage.id)) {
              _messages.insert(0, latestMessage);
              notifyListeners();
            }
          }
        });
      }
    }

    // Load pinned messages
    _pinnedMessages = await _groupChatService.getPinnedMessages(groupId);

    _isLoading = false;
    notifyListeners();
  } catch (e) {
    Logger.error('Error loading messages: $e');
    _isLoading = false;
    notifyListeners();
  }
}

// Add method to load more messages
Future<void> loadMoreMessages() async {
  if (_currentGroupId != null && _hasMoreMessages && !_isLoading) {
    await loadMessages(_currentGroupId!, loadMore: true);
  }
}
```

#### Step 2: Update GroupChatScreen UI

In `lib/screens/groups/group_chat_screen.dart`:

```dart
// In build method, wrap ListView with NotificationListener
NotificationListener<ScrollNotification>(
  onNotification: (scrollInfo) {
    // Load more when user scrolls to bottom
    if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
      final provider = context.read<GroupChatProvider>();
      if (provider.hasMoreMessages && !provider.isLoading) {
        provider.loadMoreMessages();
      }
    }
    return false;
  },
  child: ListView.builder(
    reverse: true, // Start from bottom
    controller: _scrollController,
    itemCount: messages.length + (provider.hasMoreMessages ? 1 : 0),
    itemBuilder: (context, index) {
      // Show loading indicator at top when loading more
      if (index == messages.length) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          ),
        );
      }
      
      final message = messages[index];
      return _buildMessageBubble(message);
    },
  ),
);
```

---

### FIX #3: Connect Daily Goals to Real Data (Profile Feature)

**Current Issue:** Daily card count is hardcoded  
**Impact:** Daily goals feature not useful  
**Estimated Time:** 1 hour

#### Step 1: Create Daily Stats Service

Create `lib/services/daily_stats_service.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

class DailyStatsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Get flashcards completed today
  Future<int> getCardsCompletedToday(String userId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      
      // Query flashcards reviewed today
      final snapshot = await _firestore
          .collection('flashcard_sessions')
          .where('userId', isEqualTo: userId)
          .where('completedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('completedAt', isLessThan: Timestamp.fromDate(endOfDay))
          .get();
      
      // Count total cards from all sessions today
      int totalCards = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalCards += (data['cardsReviewed'] as int? ?? 0);
      }
      
      Logger.info('User $userId completed $totalCards cards today');
      return totalCards;
    } catch (e) {
      Logger.error('Error getting daily card count: $e');
      return 0;
    }
  }
  
  /// Listen to daily card count (real-time)
  Stream<int> listenToDailyCardCount(String userId) {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    
    return _firestore
        .collection('flashcard_sessions')
        .where('userId', isEqualTo: userId)
        .where('completedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .snapshots()
        .map((snapshot) {
      int totalCards = 0;
      for (final doc in snapshot.docs) {
        totalCards += (doc.data()['cardsReviewed'] as int? ?? 0);
      }
      return totalCards;
    });
  }
  
  /// Get user's daily goal
  Future<int> getDailyGoal(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return userDoc.data()?['dailyCardGoal'] as int? ?? 50;
    } catch (e) {
      Logger.error('Error getting daily goal: $e');
      return 50; // Default
    }
  }
  
  /// Update user's daily goal
  Future<void> updateDailyGoal(String userId, int newGoal) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'dailyCardGoal': newGoal,
      });
      Logger.info('Updated daily goal for $userId: $newGoal');
    } catch (e) {
      Logger.error('Error updating daily goal: $e');
    }
  }
}
```

#### Step 2: Update ProfileScreen

In `lib/screens/profile/profile_screen.dart`:

```dart
import '../../services/daily_stats_service.dart';

class _ProfileScreenState extends State<ProfileScreen> {
  final DailyStatsService _statsService = DailyStatsService();
  StreamSubscription<int>? _dailyCardSubscription;
  
  int _dailyCardGoal = 50;
  int _cardsCompletedToday = 0;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<UserProvider>().loadUser(auth.user!.id);
        _loadDailyStats(auth.user!.id);
      }
    });
  }
  
  Future<void> _loadDailyStats(String userId) async {
    // Load daily goal
    final goal = await _statsService.getDailyGoal(userId);
    setState(() {
      _dailyCardGoal = goal;
    });
    
    // Listen to daily card count in real-time
    _dailyCardSubscription?.cancel();
    _dailyCardSubscription = _statsService
        .listenToDailyCardCount(userId)
        .listen((count) {
      if (mounted) {
        setState(() {
          _cardsCompletedToday = count;
        });
      }
    });
  }
  
  @override
  void dispose() {
    _dailyCardSubscription?.cancel();
    super.dispose();
  }
  
  // Rest of your code...
}
```

#### Step 3: Add Firestore Index

Add to `firestore.indexes.json`:

```json
{
  "collectionGroup": "flashcard_sessions",
  "queryScope": "COLLECTION",
  "fields": [
    {"fieldPath": "userId", "order": "ASCENDING"},
    {"fieldPath": "completedAt", "order": "DESCENDING"}
  ]
}
```

Deploy: `firebase deploy --only firestore:indexes`

---

## 🔍 TESTING CHECKLIST

### After Fix #1 (Real-Time Presence)
- [ ] Open app → User shows as "Online" in friends list
- [ ] Close app → User shows as "Offline" after 1 minute
- [ ] Start study session → User shows "Studying Math"
- [ ] Join battle → User shows "In Battle"
- [ ] Check multiple friends → Each shows correct status

### After Fix #2 (Message Pagination)
- [ ] Join group with 100+ messages → Only 50 load initially
- [ ] Scroll to top → Load more button appears
- [ ] Click load more → Next 50 messages load
- [ ] Send new message → Appears immediately at bottom
- [ ] Check performance → Scroll is smooth

### After Fix #3 (Daily Goals)
- [ ] Complete 10 flashcards → Counter shows "10/50"
- [ ] Complete 25 more → Counter updates to "35/50"
- [ ] Reach goal → Celebration animation plays
- [ ] Next day → Counter resets to "0/50"
- [ ] Change goal to 100 → Counter shows "35/100"

---

## 📊 EXPECTED IMPACT

### Performance Improvements
```
Before Fixes:
- Group with 1000 messages: 3-5 seconds load time
- Friends list presence: Fake data, no real-time
- Daily goals: Static number, no value

After Fixes:
- Group with 1000 messages: <1 second initial load ✅
- Friends list presence: Real-time updates ✅
- Daily goals: Live tracking, motivational ✅
```

### User Experience Improvements
```
✅ Friends feature feels alive with real presence
✅ Groups load fast even with lots of history
✅ Daily goals actually track progress
✅ Users stay motivated with live stats
✅ App feels more responsive overall
```

---

## 🚀 DEPLOYMENT STEPS

### 1. Add Firestore Indexes
```bash
cd /home/kali/Music/FLAIREE
firebase deploy --only firestore:indexes
```

Wait 5-10 minutes for indexes to build.

### 2. Test Locally
```bash
flutter run
```

Test all three fixes with checklist above.

### 3. Deploy to Production
```bash
flutter build apk --release
# Or
flutter build ios --release
```

### 4. Monitor Performance
- Check Firebase console for query performance
- Monitor crash reports for errors
- Watch analytics for user engagement

---

## 📝 ADDITIONAL RECOMMENDATIONS

### After Completing These Fixes

1. **Add Friend Activity Feed** - Show recent friend activities
2. **Add Price Alerts** - Notify when marketplace items drop in price
3. **Add Typing Indicators** - Show who's typing in groups
4. **Optimize Friend Suggestions** - Cache AI calculations

---

**Fix Guide Generated:** January 8, 2026  
**Total Fixes:** 3 HIGH Priority  
**Estimated Total Time:** 4.5 hours  
**Expected Impact:** High (Major UX improvements)  
**Deployment Risk:** Low (Non-breaking changes)

# 🔧 Notification System Integration - Implementation Plan

**Date**: December 17, 2025  
**Status**: ⏳ IN PROGRESS  
**Objective**: Complete notification system integration across the app

---

## ✅ Phase 1: Fix Username/Email Issues (COMPLETE)

### Changes Made:

**1. notification_integration.dart** - Updated `groupInviteReceived()`
- Added `inviterName` parameter (optional)
- Fetches inviter's username/displayName from Firestore if not provided
- Uses username → displayName fallback chain
- Updated notification body to show: `"{username} invited you to join {groupName}"`

**2. group_service.dart** - Updated `sendGroupInvite()`
- Fetches inviter's username before sending notification
- Passes inviter's name to `groupInviteReceived()`
- Updated activity log to show invitee name

### Result:
✅ All group invites now use usernames instead of emails  
✅ Mentions already use senderName parameter (correct)  
✅ Username fallback chain: username → displayName → "Someone"

---

## 🔄 Phase 2: Register Navigation Routes (IN PROGRESS)

### Routes to Add in `app_router.dart`:

```dart
// 🔔 Notification Routes
static const String notificationListRoute = '/notifications/list';
static const String groupInfoRoute = '/groups/info';  // May already exist
static const String battleResultsRoute = '/battle/results';  // May already exist
static const String tournamentRoute = '/tournament';
static const String marketplaceItemRoute = '/marketplace/item';  // Check if exists
static const String aiTutorRoute = '/ai_tutor';
static const String studySessionRoute = '/study/session';
static const String flashcardsRoute = '/study/flashcards';
static const String quizRoute = '/study/quiz';
static const String documentViewRoute = '/documents/view';
static const String pollRoute = '/poll';
static const String eventDetailRoute = '/events/detail';
static const String profileRoute = '/profile';
static const String gamificationRoute = '/gamification';  // Check if exists
```

### Route Handlers to Add:

**In the route builder switch statement**, add these cases:

```dart
case AppRouter.notificationListRoute:
  return MaterialPageRoute(
    builder: (_) => const NotificationListScreen(),
  );

case AppRouter.groupInfoRoute:
  final groupId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => GroupInfoScreen(groupId: groupId),
  );

case AppRouter.battleResultsRoute:
  final battleId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => BattleResultsScreen(battleId: battleId),
  );

case AppRouter.tournamentRoute:
  final tournamentId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => TournamentScreen(tournamentId: tournamentId),
  );

case AppRouter.aiTutorRoute:
  final args = settings.arguments as Map<String, dynamic>?;
  return MaterialPageRoute(
    builder: (_) => AITutorMainScreen(sessionId: args?['sessionId']),
  );

case AppRouter.studySessionRoute:
  final sessionId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => StudySessionScreen(sessionId: sessionId),
  );

case AppRouter.flashcardsRoute:
  final args = settings.arguments as Map<String, dynamic>?;
  return MaterialPageRoute(
    builder: (_) => FlashcardListScreen(deckId: args?['deckId']),
  );

case AppRouter.quizRoute:
  final quizId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => QuizScreen(quizId: quizId),
  );

case AppRouter.documentViewRoute:
  final documentId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => DocumentViewScreen(documentId: documentId),
  );

case AppRouter.pollRoute:
  final pollId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => PollScreen(pollId: pollId),
  );

case AppRouter.eventDetailRoute:
  final eventId = settings.arguments as String;
  return MaterialPageRoute(
    builder: (_) => EventDetailScreen(eventId: eventId),
  );
```

**Note**: Some screens may not exist yet. For those, create placeholder screens or skip for now.

---

## 🔔 Phase 3: Add NotificationBellIcon to App Bars

### Screens to Update:

#### 1. **Dashboard Screen** (`lib/screens/dashboard/dashboard_screen.dart`)
Add to app bar:
```dart
actions: [
  NotificationBellIcon(
    userId: currentUserId,
    onTap: () {
      Navigator.pushNamed(context, '/notifications/list');
    },
  ),
],
```

#### 2. **Settings Screen** (`lib/screens/settings/settings_screen.dart`)
Add to app bar actions

#### 3. **Groups Screen** (`lib/screens/groups/groups_screen.dart`)
Add to app bar actions

#### 4. **Marketplace Home** (`lib/screens/marketplace/marketplace_home_screen.dart`)
Add to app bar actions

#### 5. **Battle Main Screen** (`lib/screens/battle/battle_main_screen.dart`)
Add to app bar actions

---

## 🔗 Phase 4: Connect Notification Screen to Dashboard & Settings

### Dashboard Integration:

**Option 1: Add to Quick Actions**
```dart
// In dashboard grid/list
QuickActionCard(
  icon: Icons.notifications_outlined,
  title: 'Notifications',
  subtitle: 'View all notifications',
  onTap: () => Navigator.pushNamed(context, '/notifications/list'),
)
```

**Option 2: Add to Navigation Drawer**
```dart
ListTile(
  leading: Icon(Icons.notifications),
  title: Text('Notifications'),
  onTap: () {
    Navigator.pop(context); // Close drawer
    Navigator.pushNamed(context, '/notifications/list');
  },
)
```

### Settings Integration:

Add to settings menu:
```dart
ListTile(
  leading: Icon(Icons.notifications_outlined),
  title: Text('Notifications'),
  subtitle: Text('View and manage notifications'),
  trailing: Icon(Icons.chevron_right),
  onTap: () => Navigator.pushNamed(context, '/notifications/list'),
)
```

---

## 🧪 Phase 5: Create Test Notification Script

Create `lib/utils/test_notifications.dart`:

```dart
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notifications/notification_service.dart';
import '../utils/notification_integration.dart';

class TestNotifications {
  static Future<void> sendTestNotifications() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      print('❌ No user logged in');
      return;
    }

    print('📤 Sending test notifications to user: $userId');

    // Test 1: Group Invite
    await NotificationIntegration.groupInviteReceived(
      userId: userId,
      groupName: 'Test Study Group',
      groupId: 'test-group-id',
      inviterId: 'test-inviter-id',
      inviterName: 'TestUser',
    );
    print('✅ Group invite sent');

    // Test 2: Battle Invite
    await NotificationIntegration.sendNotification(
      userId: userId,
      title: 'Battle Challenge!',
      body: 'TestUser challenged you to a battle',
      type: NotificationType.battleInvite,
      data: {'battleId': 'test-battle-id'},
    );
    print('✅ Battle invite sent');

    // Test 3: AI Image Generated
    await NotificationIntegration.sendNotification(
      userId: userId,
      title: 'AI Image Ready ✨',
      body: 'Your AI-generated image is ready',
      type: NotificationType.aiImageGenerated,
      data: {'sessionId': 'test-session-id'},
    );
    print('✅ AI notification sent');

    // Test 4: Marketplace Item
    await NotificationIntegration.sendNotification(
      userId: userId,
      title: 'Item Trending 📈',
      body: 'Your item is trending!',
      type: NotificationType.itemTrending,
      data: {'itemId': 'test-item-id'},
    );
    print('✅ Marketplace notification sent');

    // Test 5: Achievement
    await NotificationIntegration.sendNotification(
      userId: userId,
      title: 'Achievement Unlocked! 🏆',
      body: 'You earned the "Test Champion" badge',
      type: NotificationType.achievementUnlocked,
      data: {},
    );
    print('✅ Achievement notification sent');

    print('🎉 All test notifications sent!');
  }

  /// Send all 100+ notification types for testing
  static Future<void> sendAllNotificationTypes() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      print('❌ No user logged in');
      return;
    }

    print('📤 Sending ALL notification types...');

    for (var type in NotificationType.values) {
      await NotificationIntegration.sendNotification(
        userId: userId,
        title: 'Test: ${type.name}',
        body: 'Testing notification type: ${type.name}',
        type: type,
        data: {'test': true},
      );
      print('✅ Sent: ${type.name}');
      
      // Small delay to avoid overwhelming Firestore
      await Future.delayed(Duration(milliseconds: 100));
    }

    print('🎉 All ${NotificationType.values.length} notification types sent!');
  }
}
```

### Add Test Button to Settings:

```dart
// In settings screen (dev mode only)
if (kDebugMode) {
  ListTile(
    leading: Icon(Icons.bug_report),
    title: Text('Test Notifications'),
    onTap: () async {
      await TestNotifications.sendTestNotifications();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Test notifications sent!')),
      );
    },
  ),
}
```

---

## 📋 Phase 6: Verification Checklist

### Before Deployment:

- [ ] All routes registered in app_router.dart
- [ ] NotificationBellIcon added to 5+ screens
- [ ] Notification screen accessible from dashboard
- [ ] Notification screen accessible from settings
- [ ] Test notifications working
- [ ] Navigation from notifications working
- [ ] Badge counts updating in real-time
- [ ] Filter dialog working
- [ ] Username (not email) showing in all notifications
- [ ] Mentions using username
- [ ] Flutter analyze passes (0 errors)
- [ ] Manual testing complete

### During Deployment:

1. Create Firestore indexes (auto-suggested on first run)
2. Test with real users
3. Monitor Firestore usage
4. Check notification delivery
5. Verify navigation works
6. Test badge updates

---

## 🚀 Phase 7: Production Deployment Steps

### 1. Pre-Deployment Testing
```bash
# Run full analysis
flutter analyze

# Run tests
flutter test

# Build release APK
flutter build apk --release

# Build iOS
flutter build ios --release
```

### 2. Firestore Setup
- Create composite indexes:
  - `user_notifications`: userId (↑) + timestamp (↓)
  - `user_notifications`: userId (↑) + type (↑) + timestamp (↓)
  - `user_notifications`: userId (↑) + isRead (↑)

### 3. Deploy to Stores
- Update version number in pubspec.yaml
- Update changelogs
- Submit to Play Store
- Submit to App Store

### 4. Post-Deployment Monitoring
- Monitor crash reports
- Check notification delivery rates
- Review user feedback
- Monitor Firestore costs

---

## 📝 Implementation Order

1. ✅ **Phase 1**: Fix username/email (COMPLETE)
2. ⏳ **Phase 2**: Register routes (IN PROGRESS)
3. ⏳ **Phase 3**: Add bell icons
4. ⏳ **Phase 4**: Connect to dashboard/settings
5. ⏳ **Phase 5**: Create test script
6. ⏳ **Phase 6**: Verification
7. ⏳ **Phase 7**: Production deployment

---

## 🎯 Next Steps

**Immediate actions:**
1. Complete Phase 2 (register routes)
2. Implement Phase 3 (add bell icons)
3. Implement Phase 4 (dashboard/settings links)
4. Create Phase 5 (test script)

**Estimated Time:** 2-3 hours total

---

**Status**: ✅ Phase 1 Complete, Phases 2-7 Ready for Implementation

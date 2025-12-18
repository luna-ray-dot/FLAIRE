# 🔔 Notification System - Quick Reference Guide

## 🎯 For Users

### How to View Notifications

**Method 1: Bell Icon (Fastest)**
- Look for the 🔔 bell icon in the top-right of Dashboard or Settings
- Red badge shows unread count
- Tap bell → Opens notification list

**Method 2: Dashboard Card**
- Open Dashboard
- Scroll to feature cards
- Tap "Notifications" card → Opens notification list

**Method 3: Settings Menu**
- Open Settings
- Find "Notifications" section
- Tap "View All Notifications" → Opens notification list

---

## 🧪 For Developers/Testers

### How to Test Notifications

1. **Open Settings Screen**
2. **Scroll to "Debug & Testing" section**
3. **Tap "Test Notifications"**
4. **Choose a test option:**
   - **Group Invite** - Test group invitation notification
   - **Friend Request** - Test friend request notification
   - **Battle Challenge** - Test battle challenge notification
   - **Send All Tests** - Sends all 5 test types at once
   - **Clear Test Notifications** - Clears all local test notifications

### Test Notification Types

| Test Type | Icon | Body Message |
|-----------|------|--------------|
| Group Invite | 👥 | "TestUser invited you to join Study Group #1" |
| Friend Request | 👤 | "TestFriend sent you a friend request" |
| Battle Challenge | 🎮 | "BattleMaster challenged you to a Math battle!" |
| Study Reminder | 📚 | "You have 15 flashcards due for review" |
| Achievement | 🏆 | "🎉 You earned the 'Week Streak' badge!" |

### Verification Steps

1. **Send test notifications**
2. **Check bell icon** → Should show red badge with count
3. **Open notification list** → All tests should appear
4. **Check notification details** → Verify username displays correctly
5. **Mark as read** → Badge count should decrease
6. **Clear notifications** → Badge should disappear

---

## 💻 For Developers

### How to Send Notifications Programmatically

```dart
import '../utils/test_notifications.dart';

// Send individual test
await TestNotifications.sendTestGroupInvite();
await TestNotifications.sendTestFriendRequest();
await TestNotifications.sendTestBattleChallenge();
await TestNotifications.sendTestStudyReminder();
await TestNotifications.sendTestAchievement();

// Send all at once
await TestNotifications.sendAllTestNotifications();

// Clear all
await TestNotifications.clearTestNotifications();
```

### Using NotificationService Directly

```dart
import '../services/notifications/notification_service.dart';

await NotificationService.sendNotification(
  userId: user.uid,
  title: 'Custom Title',
  body: 'Custom notification message',
  type: NotificationType.general,
  data: {
    'key': 'value',
  },
);
```

### Notification Types Available

See `lib/services/notifications/notification_service.dart` for complete enum:
- General: `general`
- Messages: `groupMessage`, `directMessage`, `groupMention`
- Groups: `groupInvite`, `groupJoined`, `groupMemberJoined`
- Study: `studySessionStarting`, `flashcardDue`, `quizAvailable`
- Social: `friendRequest`, `achievementUnlocked`, `levelUp`
- Battles: `battleInvite`, `battleStarted`, `battleWon`
- Marketplace: `itemPublished`, `itemPurchased`, `revenueMilestone`
- And 50+ more types...

---

## 🎨 UI Components

### NotificationBellIcon Widget

```dart
import '../../widgets/notification_bell_icon.dart';

// In AppBar actions:
actions: [
  const NotificationBellIcon(),
],
```

**Features:**
- Auto-updates unread count in real-time
- Shows red badge when unread notifications exist
- Navigates to notification list on tap
- Hides when user not logged in

---

## 🔗 Routes

```dart
// Navigate to notification list
AppRouter.pushNamed(context, AppRouter.notificationsListRoute);

// Or using Navigator
Navigator.pushNamed(context, '/notifications/list');
```

**Available Routes:**
- `/notifications/list` - Notification list screen
- `/notifications/detail` - Notification detail (currently redirects to list)

---

## 🐛 Troubleshooting

### Bell icon not showing?
- Check if user is logged in (bell auto-hides when logged out)
- Verify import: `import '../../widgets/notification_bell_icon.dart';`

### Badge count not updating?
- Notifications must be stored in Firestore with `isRead: false`
- Check Firestore collection: `notifications`
- Verify query: `userId == currentUser.uid && isRead == false`

### Test notifications not appearing?
- Check notification permissions on device
- Verify NotificationService is initialized
- Check if quiet hours are enabled
- Try "Send All Tests" instead of individual tests

### Routes not working?
- Verify routes are registered in `lib/navigation/app_router.dart`
- Check route constants match usage
- Rebuild app after route changes

---

## 📱 Mobile vs Web

### Mobile (Android/iOS)
- ✅ Local notifications supported
- ✅ Push notifications supported (via Firebase)
- ✅ Notification badges work
- ✅ Sound and vibration work

### Web
- ✅ Web push notifications (requires user permission)
- ⚠️ Badge count in browser tab (browser support varies)
- ⚠️ Sound support (browser dependent)

---

## 🚀 Production Considerations

### Before Deploying:

1. **Hide Debug Section:**
   - Consider adding feature flag to hide "Debug & Testing" section
   - Or restrict to admin/developer accounts only

2. **Test Notification Cleanup:**
   - Ensure test notifications are clearly marked
   - Consider auto-cleanup of old test notifications

3. **Notification Permissions:**
   - Prompt users for notification permissions on first launch
   - Provide clear instructions on how to enable notifications

4. **Performance:**
   - Bell icon uses StreamBuilder (real-time updates)
   - Consider caching unread count for large notification datasets

---

## 📖 Related Files

- **Widget:** `lib/widgets/notification_bell_icon.dart`
- **Routes:** `lib/navigation/app_router.dart`
- **List Screen:** `lib/screens/notifications/notification_list_screen.dart`
- **Service:** `lib/services/notifications/notification_service.dart`
- **Test Utils:** `lib/utils/test_notifications.dart`
- **Integration:** `lib/utils/notification_integration.dart`

---

*Last updated: December 18, 2025*

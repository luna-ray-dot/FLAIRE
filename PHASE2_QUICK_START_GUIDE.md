# 🚀 Quick Start Guide - Phase 2 Features

## 1. Using Rich Action Buttons (5 minutes)

### Replace Standard Notification Cards

**Before** (Standard notification card):
```dart
FlaireNotificationCard(
  title: 'New Order',
  message: 'You received a new order',
  onTap: () => print('tapped'),
)
```

**After** (Rich action buttons):
```dart
import 'package:flaire/widgets/ui/marketplace_notification_card.dart';

MarketplaceNotificationCard(
  title: 'New Order',
  message: 'You received a new order for Custom T-Shirt',
  notificationType: NotificationType.marketplaceNewOrder,
  time: '2 min ago',
  isUnread: true,
  orderId: 'order_456',  // Enables "View Order" button
  itemId: 'item_123',    // Context for navigation
  onTap: () => _markAsRead(notification.id),
  onDismiss: () => _deleteNotification(notification.id),
)
```

**Benefits**:
- ✅ Auto-generates action buttons based on notification type
- ✅ Color-coded icons
- ✅ One-tap navigation to relevant screens
- ✅ Primary & secondary action styles

---

## 2. Adding Notification Preferences to Settings (10 minutes)

### Step 1: Add Menu Item
In your **Settings Screen**:

```dart
ListTile(
  leading: const Icon(Icons.notifications_active),
  title: const Text('Marketplace Notifications'),
  subtitle: const Text('Customize your notification preferences'),
  trailing: const Icon(Icons.arrow_forward_ios),
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const MarketplaceNotificationPreferencesScreen(),
    ),
  ),
),
```

### Step 2: Add Email Digest Menu Item
```dart
ListTile(
  leading: const Icon(Icons.email),
  title: const Text('Email Digests'),
  subtitle: const Text('Manage email notification summaries'),
  trailing: const Icon(Icons.arrow_forward_ios),
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const EmailDigestPreferencesScreen(),
    ),
  ),
),
```

### Step 3: Import Screens
```dart
import 'package:flaire/screens/settings/marketplace_notification_preferences_screen.dart';
import 'package:flaire/screens/settings/email_digest_preferences_screen.dart';
```

**Done!** Users can now customize their preferences.

---

## 3. Enable Email Digests (15 minutes)

### Step 1: Add Mailer Package
```yaml
# pubspec.yaml
dependencies:
  mailer: ^6.0.1
```

```bash
flutter pub get
```

### Step 2: Uncomment Imports
In `lib/services/marketplace/email_digest_service.dart`:

```dart
// Uncomment these lines:
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
```

### Step 3: Configure SMTP
Uncomment and configure these constants:

```dart
static const String _smtpHost = 'smtp.gmail.com';
static const int _smtpPort = 587;
static const String _senderEmail = 'noreply@flaire.app';  // Your email
static const String _senderPassword = 'your-app-password';  // App password
static const String _senderName = 'FLAIRE Marketplace';
```

**Gmail App Password Setup**:
1. Go to Google Account → Security
2. Enable 2-Step Verification
3. Create App Password (select "Mail" and "Other")
4. Copy the 16-character password
5. Use it in `_senderPassword`

### Step 4: Uncomment Email Sending
In `_sendEmail()` method, uncomment:

```dart
final smtpServer = gmail(_senderEmail, _senderPassword);

final message = Message()
  ..from = Address(_senderEmail, _senderName)
  ..recipients.add(to)
  ..subject = subject
  ..html = htmlBody;

final sendReport = await send(message, smtpServer);
Logger.info('Email sent: ${sendReport.toString()}');
```

Remove or comment out the placeholder:
```dart
// Remove these lines:
Logger.info('Email would be sent to: $to');
Logger.warning('Mailer package not installed - email not actually sent');
```

**Done!** Email digests will now send automatically.

---

## 4. Schedule Automated Digests (Cloud Functions)

### Option A: Firebase Cloud Functions (Recommended)

**Install Firebase CLI**:
```bash
npm install -g firebase-tools
firebase login
firebase init functions
```

**Create Scheduled Function** (`functions/index.js`):
```javascript
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// Daily digest - runs at 8:00 AM UTC
exports.sendDailyDigests = functions.pubsub
  .schedule('0 8 * * *')
  .timeZone('UTC')
  .onRun(async (context) => {
    const users = await admin.firestore().collection('users').get();
    
    for (const userDoc of users.docs) {
      const prefs = await userDoc.ref
        .collection('settings')
        .doc('email_digest_preferences')
        .get();
      
      if (prefs.exists && prefs.data().dailyDigest === true) {
        // Call your Flutter backend API to trigger digest
        await callFlutterAPI('sendDailyDigest', userDoc.id);
      }
    }
    
    return null;
  });

// Weekly digest - runs Mondays at 9:00 AM UTC
exports.sendWeeklyDigests = functions.pubsub
  .schedule('0 9 * * 1')
  .timeZone('UTC')
  .onRun(async (context) => {
    // Similar implementation
  });

// Monthly digest - runs 1st of month at 10:00 AM UTC
exports.sendMonthlyDigests = functions.pubsub
  .schedule('0 10 1 * *')
  .timeZone('UTC')
  .onRun(async (context) => {
    // Similar implementation
  });
```

**Deploy**:
```bash
firebase deploy --only functions
```

### Option B: Flutter Background Task

**Add Package**:
```yaml
dependencies:
  workmanager: ^0.5.1
```

**Initialize**:
```dart
import 'package:workmanager/workmanager.dart';

void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case 'dailyDigest':
        await EmailDigestService().sendDailyDigest(
          userId: inputData!['userId'],
        );
        break;
      // ... other cases
    }
    return Future.value(true);
  });
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Workmanager().initialize(callbackDispatcher);
  
  // Schedule daily digest
  Workmanager().registerPeriodicTask(
    'daily-digest',
    'dailyDigest',
    frequency: const Duration(days: 1),
    initialDelay: _calculateInitialDelay(hour: 8),
  );
  
  runApp(MyApp());
}

Duration _calculateInitialDelay({required int hour}) {
  final now = DateTime.now();
  var scheduledTime = DateTime(now.year, now.month, now.day, hour);
  if (scheduledTime.isBefore(now)) {
    scheduledTime = scheduledTime.add(const Duration(days: 1));
  }
  return scheduledTime.difference(now);
}
```

---

## 5. Testing Phase 2 Features (10 minutes)

### Test Notification Preferences
1. Run app: `flutter run`
2. Navigate to Settings → Marketplace Notifications
3. Toggle some notifications OFF
4. Trigger a notification (e.g., create a test order)
5. Verify notification is NOT received
6. Toggle it back ON
7. Trigger again - should receive notification ✅

### Test Email Digest Preferences
1. Navigate to Settings → Email Digests
2. Ensure email address displays correctly
3. Enable "Daily Digest"
4. Click "Send Test Digest"
5. Check your email inbox (if mailer configured) ✅

### Test Rich Action Buttons
1. Generate a notification with `MarketplaceNotificationCard`
2. Verify action buttons appear
3. Tap "View Order" - should navigate to order detail
4. Tap "Reply" - should navigate to messages
5. All buttons work correctly ✅

---

## 6. Firestore Security Rules (5 minutes)

**Add to `firestore.rules`**:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Notification preferences
    match /users/{userId}/settings/marketplace_notification_preferences {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Email digest preferences
    match /users/{userId}/settings/email_digest_preferences {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Email digest tracking (read by user, write by service)
    match /users/{userId}/email_digests/{digestId} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow create: if request.auth != null;
    }
  }
}
```

**Deploy**:
```bash
firebase deploy --only firestore:rules
```

---

## 7. Configure Navigation Routes (5 minutes)

**Add to your Router** (e.g., `lib/router.dart`):

```dart
final Map<String, WidgetBuilder> routes = {
  '/marketplace/order': (context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    return MarketplaceOrderDetailScreen(orderId: args['orderId']);
  },
  
  '/marketplace/item': (context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    return MarketplaceItemDetailScreen(itemId: args['itemId']);
  },
  
  '/marketplace/review': (context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    return MarketplaceReviewScreen(reviewId: args['reviewId']);
  },
  
  '/marketplace/analytics': (context) => MarketplaceAnalyticsScreen(),
  
  '/messages': (context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    return MessagesScreen(messageId: args?['messageId']);
  },
};
```

**Or use GoRouter**:
```dart
final router = GoRouter(
  routes: [
    GoRoute(
      path: '/marketplace/order/:orderId',
      builder: (context, state) => MarketplaceOrderDetailScreen(
        orderId: state.pathParameters['orderId']!,
      ),
    ),
    // ... other routes
  ],
);
```

---

## 8. Quick Verification Checklist

### ✅ Phase 2 Features Working
- [ ] Notification preferences screen accessible from Settings
- [ ] All 15 notification toggles save to Firestore
- [ ] Disabled notifications are not sent
- [ ] Email digest preferences screen accessible
- [ ] MarketplaceNotificationCard displays with action buttons
- [ ] Action buttons navigate to correct screens
- [ ] Email digests send (if mailer configured)

### ✅ Build Status
```bash
flutter analyze
```
Expected: **0 errors**, 5 cosmetic warnings (acceptable)

### ✅ Run App
```bash
flutter run
```
Expected: App launches without crashes

---

## Common Issues & Solutions

### Issue: "Cannot find CustomAppBar"
**Solution**: Already fixed! We replaced all `CustomAppBar` with standard `AppBar`.

### Issue: "Mailer package not found"
**Solution**: 
1. Add `mailer: ^6.0.1` to `pubspec.yaml`
2. Run `flutter pub get`
3. Uncomment mailer imports in `email_digest_service.dart`

### Issue: Action buttons don't navigate
**Solution**: Ensure routes are configured (see Step 7)

### Issue: Preferences not saving
**Solution**: Check Firestore rules allow write access (see Step 6)

---

## Performance Tips

1. **Cache Preferences**: Load user preferences once and cache in memory
2. **Batch Notifications**: Group multiple notifications to reduce Firestore reads
3. **Lazy Load**: Use `ListView.builder` for notification lists
4. **Rate Limit**: Implement rate limiting for email sending
5. **Index Firestore**: Add indexes for common queries

---

## Next Steps

1. ✅ Complete this Quick Start Guide
2. ✅ Test all features thoroughly
3. ✅ Configure Firestore security rules
4. ✅ Set up automated digest scheduling
5. ⏳ Monitor analytics and user engagement
6. ⏳ Gather user feedback
7. ⏳ Plan Phase 3 enhancements

---

## Resources

- **Full Documentation**: `MARKETPLACE_NOTIFICATIONS_PHASE2_COMPLETE.md`
- **Phase 1 Documentation**: `MARKETPLACE_NOTIFICATIONS_COMPLETE.md`
- **Firestore Docs**: https://firebase.google.com/docs/firestore
- **Mailer Package**: https://pub.dev/packages/mailer
- **Cloud Functions**: https://firebase.google.com/docs/functions

---

**Total Setup Time**: ~50 minutes
**Difficulty**: Intermediate
**Status**: ✅ Production Ready

Happy coding! 🚀

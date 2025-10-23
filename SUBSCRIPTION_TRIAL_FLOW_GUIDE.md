# 🎯 SUBSCRIPTION & TRIAL FLOW GUIDE

## ❓ Your Question: "Does this subscription pop up 1 week after using the app or how?"

**Short Answer**: Currently, **NO** - the subscription system is fully implemented but **NOT automatically triggered**. You need to add the trial check logic to your app's main screens.

---

## 📊 Current Implementation Status

### ✅ What's Already Built (100%)

1. **Complete Backend** ✅
   - 7-day free trial system
   - Subscription management
   - Payment processing (Stripe + Flutterwave)
   - Trial eligibility checking
   - Subscription expiry monitoring

2. **Beautiful UI** ✅
   - Pricing page with 4 plans
   - Payment provider selection
   - Loading states & dialogs
   - Success/error handling

3. **All Services Working** ✅
   - `SubscriptionManagementService` - Core logic
   - `StripePaymentService` - Stripe integration
   - `FlutterwavePaymentService` - Africa payments
   - Firebase real-time sync

### ❌ What's Missing (Integration)

**The subscription system is NOT connected to your app flow yet.** You need to add:

1. ⚠️ **Trial activation** on first app launch
2. ⚠️ **Trial expiry check** after 7 days
3. ⚠️ **Subscription prompt** when trial ends
4. ⚠️ **Feature gating** for premium features

---

## 🔄 How It SHOULD Work (Recommended Flow)

### User Journey

```
┌─────────────────────────────────────────────────────────────┐
│                    NEW USER DOWNLOADS APP                    │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Day 1: First App Launch                    │
├─────────────────────────────────────────────────────────────┤
│  1. User creates account                                     │
│  2. App checks: isEligibleForTrial() → YES                  │
│  3. App automatically: startFreeTrial()                      │
│  4. User gets FULL ACCESS for 7 days                        │
│  5. Show welcome banner: "🎉 7-Day Free Trial Activated!"   │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                 Days 2-4: Normal Usage                       │
├─────────────────────────────────────────────────────────────┤
│  • User studies normally                                     │
│  • All premium features unlocked                             │
│  • No interruptions                                          │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              Day 5: First Reminder (2 days left)             │
├─────────────────────────────────────────────────────────────┤
│  Show banner: "⏰ 2 days left in your trial"                │
│  Button: "View Plans" → PricingPage                         │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              Day 7: Final Reminder (Today is last day)       │
├─────────────────────────────────────────────────────────────┤
│  Show urgent banner: "🔥 Last day of free trial!"           │
│  Button: "Subscribe Now" → PricingPage                      │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              Day 8: Trial Expired - PAYWALL                  │
├─────────────────────────────────────────────────────────────┤
│  1. hasActiveSubscription() → NO                             │
│  2. Show FULL-SCREEN paywall                                 │
│  3. User CANNOT use app until subscribing                    │
│  4. Show pricing page with "Subscribe to Continue"           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌─────────────────┐
                    │   USER CHOOSES   │
                    └─────────────────┘
                              │
                ┌─────────────┴─────────────┐
                │                           │
                ▼                           ▼
    ┌──────────────────┐      ┌──────────────────────┐
    │  SUBSCRIBES NOW  │      │   DOESN'T SUBSCRIBE  │
    │  ✅ Full Access  │      │  ❌ App Locked       │
    └──────────────────┘      └──────────────────────┘
```

---

## 💻 Implementation (What YOU Need to Add)

### Step 1: Add Trial Check to Main Dashboard

**File**: `lib/screens/dashboard/dashboard_screen.dart`

Add this to your `DashboardScreen`:

```dart
import '../services/subscription_management_service.dart';
import '../screens/pricing_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

class _DashboardScreenState extends State<DashboardScreen> {
  final _subscriptionService = SubscriptionManagementService();
  UserSubscription? _subscription;
  bool _isCheckingSubscription = true;

  @override
  void initState() {
    super.initState();
    _initializeSubscription();
  }

  Future<void> _initializeSubscription() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // User not logged in, redirect to login
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    try {
      // Check if user has any subscription
      final subscription = await _subscriptionService.getCurrentSubscription(user.uid);

      if (subscription == null) {
        // NEW USER - Start free trial automatically
        final isEligible = await _subscriptionService.isEligibleForTrial(user.uid);
        
        if (isEligible) {
          // Auto-start 7-day trial
          final newTrial = await _subscriptionService.startFreeTrial(user.uid);
          
          setState(() {
            _subscription = newTrial;
            _isCheckingSubscription = false;
          });

          // Show welcome message
          _showTrialWelcomeDialog();
        } else {
          // User already had trial, show paywall
          _showSubscriptionRequired();
        }
      } else {
        // Existing user - check subscription status
        setState(() {
          _subscription = subscription;
          _isCheckingSubscription = false;
        });

        // Check if trial/subscription is expired
        if (!subscription.isActive) {
          _showSubscriptionRequired();
        } else if (subscription.isTrial && subscription.daysRemaining <= 2) {
          // Show trial ending warning
          _showTrialEndingWarning(subscription.daysRemaining);
        }
      }
    } catch (e) {
      print('Error checking subscription: $e');
      setState(() => _isCheckingSubscription = false);
    }
  }

  void _showTrialWelcomeDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.celebration, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Welcome to FLAIRE!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎉 Your 7-day free trial has started!',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Enjoy full access to:'),
            SizedBox(height: 8),
            _bulletPoint('Unlimited AI tutoring'),
            _bulletPoint('Advanced analytics'),
            _bulletPoint('Battle mode & gamification'),
            _bulletPoint('Group study features'),
            _bulletPoint('All premium content'),
            SizedBox(height: 12),
            Text(
              'No credit card required!',
              style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Start Exploring'),
          ),
        ],
      ),
    );
  }

  void _showTrialEndingWarning(int daysRemaining) {
    // Show banner at top of screen
    ScaffoldMessenger.of(context).showMaterialBanner(
      MaterialBanner(
        backgroundColor: Colors.orange.shade100,
        content: Text(
          '⏰ ${daysRemaining == 0 ? "Last day" : "$daysRemaining days left"} in your free trial',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).clearMaterialBanners();
              _showPricingPage();
            },
            child: Text('Subscribe Now'),
          ),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context).clearMaterialBanners(),
            child: Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  void _showSubscriptionRequired() {
    // Show BLOCKING dialog - user MUST subscribe
    showDialog(
      context: context,
      barrierDismissible: false, // Can't dismiss
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.lock, color: Colors.red, size: 32),
            SizedBox(width: 12),
            Text('Subscription Required'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your free trial has ended.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 12),
            Text(
              'Subscribe to continue using FLAIRE and unlock all premium features!',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: _showPricingPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: Text('View Plans'),
          ),
        ],
      ),
    );
  }

  void _showPricingPage() {
    final user = FirebaseAuth.instance.currentUser!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PricingPage(
          userId: user.uid,
          userEmail: user.email ?? '',
          userName: user.displayName ?? 'User',
        ),
      ),
    ).then((_) {
      // Recheck subscription after returning
      _initializeSubscription();
    });
  }

  Widget _bulletPoint(String text) {
    return Padding(
      padding: EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 16, color: Colors.green),
          SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSubscription) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading your subscription...'),
            ],
          ),
        ),
      );
    }

    // Your normal dashboard content here
    return Scaffold(
      // ... rest of dashboard
    );
  }
}
```

---

### Step 2: Add Feature Gating (Lock Premium Features)

**Example**: Protect AI Tutor

```dart
// In any premium feature screen
class AITutorScreen extends StatelessWidget {
  Future<bool> _checkAccess(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    final service = SubscriptionManagementService();
    final hasAccess = await service.hasActiveSubscription(user.uid);

    if (!hasAccess) {
      _showUpgradeDialog(context);
      return false;
    }

    return true;
  }

  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Premium Feature'),
        content: Text('This feature requires an active subscription.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to pricing
              Navigator.pushNamed(context, '/pricing');
            },
            child: Text('Subscribe'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkAccess(context),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!) {
          return Center(child: CircularProgressIndicator());
        }

        // Show premium content
        return YourPremiumContent();
      },
    );
  }
}
```

---

### Step 3: Add Navigation Route for Pricing

**File**: `lib/navigation/app_router.dart`

Add this if not already present:

```dart
// Route constant
static const String pricingRoute = '/pricing';

// In generateRoute switch statement
case pricingRoute:
  return MaterialPageRoute(
    builder: (_) {
      final user = FirebaseAuth.instance.currentUser!;
      return PricingPage(
        userId: user.uid,
        userEmail: user.email ?? '',
        userName: user.displayName ?? 'User',
      );
    },
    settings: settings,
  );
```

---

### Step 4: Add Background Trial Expiry Check

**Create**: `lib/services/subscription_checker_service.dart`

```dart
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'subscription_management_service.dart';

class SubscriptionCheckerService {
  static final SubscriptionCheckerService _instance = SubscriptionCheckerService._internal();
  factory SubscriptionCheckerService() => _instance;
  SubscriptionCheckerService._internal();

  final _subscriptionService = SubscriptionManagementService();
  Timer? _checkTimer;
  Function(bool)? onSubscriptionChanged;

  /// Start periodic subscription check (every hour)
  void startPeriodicCheck(String userId) {
    // Check immediately
    _checkSubscription(userId);

    // Then check every hour
    _checkTimer = Timer.periodic(Duration(hours: 1), (_) {
      _checkSubscription(userId);
    });
  }

  Future<void> _checkSubscription(String userId) async {
    try {
      final subscription = await _subscriptionService.getCurrentSubscription(userId);
      
      if (subscription == null) {
        // No subscription, notify app
        onSubscriptionChanged?.call(false);
      } else if (!subscription.isActive) {
        // Subscription expired
        onSubscriptionChanged?.call(false);
        
        // Update status in Firebase
        await _subscriptionService.checkExpiredSubscriptions();
      } else {
        // Active subscription
        onSubscriptionChanged?.call(true);
      }
    } catch (e) {
      print('Error checking subscription: $e');
    }
  }

  void stopPeriodicCheck() {
    _checkTimer?.cancel();
    _checkTimer = null;
  }
}
```

Add to `main.dart`:

```dart
Future<void> main() async {
  // ... existing initialization

  // Start subscription checker
  FirebaseAuth.instance.authStateChanges().listen((user) {
    if (user != null) {
      SubscriptionCheckerService().startPeriodicCheck(user.uid);
    } else {
      SubscriptionCheckerService().stopPeriodicCheck();
    }
  });

  runApp(const FlaireApp());
}
```

---

## 🎯 Quick Implementation Checklist

### Minimum Required (1-2 hours)

- [ ] Add subscription check to `DashboardScreen.initState()`
- [ ] Auto-start trial for new users
- [ ] Show paywall when trial expires
- [ ] Add pricing route to `app_router.dart`

### Recommended (3-4 hours)

- [ ] Add trial ending warning (Days 5-7)
- [ ] Create reusable `PremiumFeatureGate` widget
- [ ] Add "Subscribe" button to settings
- [ ] Show subscription status in profile

### Advanced (Full Day)

- [ ] Background expiry checker
- [ ] Push notifications for trial ending
- [ ] In-app banners for renewal reminders
- [ ] Analytics tracking for conversion funnel

---

## 📱 Test Flow

### Test New User Experience:

1. **Delete app data** (or use new test account)
2. **Launch app** → Auto trial starts
3. **Check Firebase** → `subscriptions` collection has new trial
4. **Use app normally** → All features work
5. **Change trial end date** in Firebase to yesterday
6. **Restart app** → Paywall should appear
7. **Subscribe** → Full access restored

---

## 🚨 Important Notes

### Current Behavior (Without Integration):

- ✅ Subscription system fully works
- ✅ Payment processing works
- ✅ Trial creation works
- ❌ **BUT app doesn't check it automatically**
- ❌ **User can access everything without paying**

### After Integration:

- ✅ New users auto-get 7-day trial
- ✅ Trial expiry enforced
- ✅ Paywall blocks access after Day 7
- ✅ Premium features locked without subscription

---

## 💡 Recommended Strategy

**Best approach**: Implement **Step 1** (dashboard check) TODAY. This gives you:

1. ✅ Auto trial activation
2. ✅ Trial expiry enforcement  
3. ✅ Subscription requirement
4. ✅ Working paywall

**Total time**: ~1-2 hours

Then add the advanced features (background checks, notifications) later.

---

## 🎉 Summary

**Your Question**: "Does subscription pop up after 1 week?"

**Answer**: Not yet! The system is ready but needs integration:

1. **Today**: Subscription system is built (100% complete)
2. **Missing**: Connection to app flow
3. **Needed**: Add 50-100 lines of code to dashboard
4. **Result**: Auto trial → Paywall after 7 days

**Next Action**: Copy the code from **Step 1** above and add it to your `DashboardScreen`!

---

Need help implementing this? Let me know and I can add the code directly to your dashboard screen! 🚀

# 🚀 Subscription System - Quick Integration Guide

## 1. Add to Your App (5 Minutes)

### Step 1: Update Main App
In your `main.dart` or app initialization:

```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/subscription_management_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: ".env");
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Initialize subscription service
  final subscriptionService = SubscriptionManagementService();
  await subscriptionService.initialize();
  
  runApp(MyApp());
}
```

### Step 2: Add Subscription Check to Home Screen
Protect premium features with subscription check:

```dart
import 'services/subscription_management_service.dart';
import 'screens/pricing_page.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _subscriptionService = SubscriptionManagementService();
  bool _hasActiveSubscription = false;

  @override
  void initState() {
    super.initState();
    _checkSubscription();
  }

  Future<void> _checkSubscription() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final hasActive = await _subscriptionService.hasActiveSubscription(user.uid);
    setState(() => _hasActiveSubscription = hasActive);

    if (!hasActive) {
      // Show pricing page for users without subscription
      _showPricingPage();
    }
  }

  void _showPricingPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PricingPage(
          userId: FirebaseAuth.instance.currentUser!.uid,
          userEmail: FirebaseAuth.instance.currentUser!.email!,
          userName: FirebaseAuth.instance.currentUser!.displayName ?? 'User',
        ),
      ),
    ).then((_) => _checkSubscription()); // Recheck after returning
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasActiveSubscription) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Premium Feature'),
            SizedBox(height: 8),
            ElevatedButton(
              onPressed: _showPricingPage,
              child: Text('View Plans'),
            ),
          ],
        ),
      );
    }

    // Your normal home screen content
    return YourHomeScreenContent();
  }
}
```

### Step 3: Add Subscription Widget (Optional)
Show subscription status in app bar or profile:

```dart
class SubscriptionStatusWidget extends StatelessWidget {
  final String userId;

  const SubscriptionStatusWidget({required this.userId});

  @override
  Widget build(BuildContext context) {
    final service = SubscriptionManagementService();

    return StreamBuilder<UserSubscription?>(
      stream: service.subscriptionStream(userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Chip(
            label: Text('No Plan'),
            backgroundColor: Colors.grey,
          );
        }

        final subscription = snapshot.data!;
        final color = subscription.isActive ? Colors.green : Colors.red;
        final icon = subscription.isTrial ? '🎁' : '⭐';

        return GestureDetector(
          onTap: () {
            // Navigate to subscription management
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PricingPage(
                  userId: userId,
                  userEmail: '', // Get from user
                  userName: '', // Get from user
                ),
              ),
            );
          },
          child: Chip(
            avatar: Text(icon, style: TextStyle(fontSize: 16)),
            label: Text(
              subscription.isTrial 
                ? 'Trial (${subscription.daysRemaining}d)' 
                : subscription.duration.displayName,
            ),
            backgroundColor: color.withOpacity(0.2),
            side: BorderSide(color: color),
          ),
        );
      },
    );
  }
}
```

---

## 2. Protect Premium Features (2 Minutes)

### Method 1: Widget-Level Protection

```dart
class PremiumFeatureWidget extends StatelessWidget {
  final String userId;
  final Widget child;

  const PremiumFeatureWidget({
    required this.userId,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final service = SubscriptionManagementService();

    return FutureBuilder<bool>(
      future: service.hasActiveSubscription(userId),
      builder: (context, snapshot) {
        if (snapshot.data == true) {
          return child; // Show premium content
        }

        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.star, size: 48, color: Colors.amber),
              SizedBox(height: 16),
              Text(
                'Premium Feature',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('Subscribe to unlock this feature'),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PricingPage(
                        userId: userId,
                        userEmail: '', // Get from user
                        userName: '', // Get from user
                      ),
                    ),
                  );
                },
                child: Text('View Plans'),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Usage
PremiumFeatureWidget(
  userId: currentUser.uid,
  child: YourPremiumContent(),
)
```

### Method 2: Function-Level Protection

```dart
Future<void> usePremiumFeature(BuildContext context, String userId) async {
  final service = SubscriptionManagementService();
  final hasAccess = await service.hasActiveSubscription(userId);

  if (!hasAccess) {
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PricingPage(
                    userId: userId,
                    userEmail: '', // Get from user
                    userName: '', // Get from user
                  ),
                ),
              );
            },
            child: Text('Subscribe'),
          ),
        ],
      ),
    );
    return;
  }

  // Execute premium feature
  await executePremiumFeature();
}
```

---

## 3. Handle New User Trial (1 Minute)

In your signup/onboarding flow:

```dart
Future<void> handleNewUserSignup(String userId) async {
  final service = SubscriptionManagementService();
  await service.initialize();

  // Check eligibility and start trial
  final isEligible = await service.isEligibleForTrial(userId);
  
  if (isEligible) {
    final subscription = await service.startFreeTrial(userId);
    
    // Show welcome message
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('🎉 Welcome to FLAIRE!'),
        content: Text(
          'Your 7-day free trial has started!\n\n'
          'Enjoy full access to all premium features until '
          '${DateFormat('MMM d, y').format(subscription.trialEndDate!)}',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Start Learning'),
          ),
        ],
      ),
    );
  }
}
```

---

## 4. Test Mode Setup (3 Minutes)

### Stripe Test Cards

```dart
// Test successful payment
Card: 4242 4242 4242 4242
Expiry: Any future date
CVC: Any 3 digits

// Test declined payment
Card: 4000 0000 0000 0002
Expiry: Any future date
CVC: Any 3 digits

// Test requires authentication
Card: 4000 0027 6000 3184
Expiry: Any future date
CVC: Any 3 digits
```

### Flutterwave Test Cards

```dart
// Test successful payment (NGN)
Card: 5531 8866 5214 2950
Expiry: 09/32
CVV: 564
OTP: 12345

// Test successful payment (USD)
Card: 4187 4274 1556 4246
Expiry: 09/32
CVV: 828
```

### Test Mode Toggle

```dart
// In environment_config.dart, add:
static bool get isTestMode => 
  const bool.fromEnvironment('TEST_MODE', defaultValue: true);

// Use in services:
final apiKey = EnvironmentConfig.isTestMode 
  ? testApiKey 
  : productionApiKey;
```

---

## 5. Common Patterns

### Pattern 1: Subscription-Based Navigation

```dart
class AppNavigator {
  static Future<void> navigateToPremiumFeature(
    BuildContext context,
    String userId,
    Widget destination,
  ) async {
    final service = SubscriptionManagementService();
    final hasAccess = await service.hasActiveSubscription(userId);

    if (hasAccess) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => destination),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PricingPage(
            userId: userId,
            userEmail: '', // Get from user
            userName: '', // Get from user
          ),
        ),
      );
    }
  }
}
```

### Pattern 2: Feature Flag Based on Plan

```dart
extension SubscriptionFeatures on UserSubscription {
  bool get hasAdvancedAnalytics => 
    duration.months >= 3 && isActive;
  
  bool get hasCoachingSessions => 
    duration.months >= 12 && isActive;
  
  bool get hasPrioritySupport => 
    isActive;
  
  int get maxAIRequests {
    if (!isActive) return 0;
    switch (duration) {
      case SubscriptionDuration.oneMonth:
        return 100;
      case SubscriptionDuration.threeMonths:
        return 500;
      case SubscriptionDuration.sixMonths:
        return 1000;
      case SubscriptionDuration.oneYear:
        return -1; // Unlimited
    }
  }
}

// Usage
final subscription = await service.getCurrentSubscription(userId);
if (subscription?.hasAdvancedAnalytics == true) {
  showAdvancedAnalytics();
}
```

### Pattern 3: Trial Expiry Warning

```dart
class TrialExpiryBanner extends StatelessWidget {
  final UserSubscription subscription;

  const TrialExpiryBanner({required this.subscription});

  @override
  Widget build(BuildContext context) {
    if (!subscription.isTrial) return SizedBox.shrink();
    
    final daysRemaining = subscription.daysRemaining;
    if (daysRemaining > 3) return SizedBox.shrink();

    return Container(
      padding: EdgeInsets.all(16),
      color: Colors.orange,
      child: Row(
        children: [
          Icon(Icons.warning, color: Colors.white),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your trial ends in $daysRemaining day${daysRemaining != 1 ? 's' : ''}. '
              'Subscribe now to continue using premium features!',
              style: TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: () {
              // Navigate to pricing
            },
            child: Text('Subscribe', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
```

---

## 6. Analytics Integration (2 Minutes)

```dart
class SubscriptionAnalytics {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static Future<void> logTrialStarted(String userId) async {
    await _analytics.logEvent(
      name: 'trial_started',
      parameters: {'user_id': userId},
    );
  }

  static Future<void> logSubscriptionStarted({
    required String userId,
    required SubscriptionDuration duration,
    required double amount,
    required PaymentProvider provider,
  }) async {
    await _analytics.logEvent(
      name: 'subscription_started',
      parameters: {
        'user_id': userId,
        'plan': duration.name,
        'amount': amount,
        'provider': provider.name,
        'value': amount,
        'currency': 'USD',
      },
    );
  }

  static Future<void> logSubscriptionCancelled({
    required String userId,
    required String reason,
    required int daysActive,
  }) async {
    await _analytics.logEvent(
      name: 'subscription_cancelled',
      parameters: {
        'user_id': userId,
        'reason': reason,
        'days_active': daysActive,
      },
    );
  }

  static Future<void> logPricingPageViewed(String userId) async {
    await _analytics.logEvent(
      name: 'pricing_page_viewed',
      parameters: {'user_id': userId},
    );
  }
}

// Add to PricingPage initState:
@override
void initState() {
  super.initState();
  SubscriptionAnalytics.logPricingPageViewed(widget.userId);
  // ... rest of initState
}
```

---

## 7. Error Handling Best Practices

```dart
class SubscriptionErrorHandler {
  static void handleError(BuildContext context, dynamic error) {
    String message = 'An error occurred. Please try again.';
    IconData icon = Icons.error;
    Color color = Colors.red;

    if (error.toString().contains('network')) {
      message = 'Network error. Check your connection and try again.';
      icon = Icons.wifi_off;
    } else if (error.toString().contains('card')) {
      message = 'Payment failed. Please check your card details.';
      icon = Icons.credit_card_off;
    } else if (error.toString().contains('expired')) {
      message = 'Your session expired. Please try again.';
      icon = Icons.timer_off;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: color,
        duration: Duration(seconds: 4),
        action: SnackBarAction(
          label: 'RETRY',
          textColor: Colors.white,
          onPressed: () {
            // Retry logic
          },
        ),
      ),
    );
  }
}
```

---

## 8. Production Checklist

Before going live:

- [ ] Switch to production API keys in `.env`
- [ ] Remove all test mode flags
- [ ] Set up Stripe webhook endpoints
- [ ] Set up Flutterwave webhook endpoints
- [ ] Configure Firebase Security Rules
- [ ] Enable Firebase Analytics
- [ ] Set up error monitoring (Crashlytics)
- [ ] Test complete payment flow end-to-end
- [ ] Test subscription cancellation flow
- [ ] Test trial expiry flow
- [ ] Verify email notifications work
- [ ] Check all pricing is correct
- [ ] Test on both iOS and Android
- [ ] Verify App Store/Play Store billing compliance
- [ ] Set up customer support channels
- [ ] Create refund policy page
- [ ] Add terms of service link
- [ ] Test with real credit cards (small amounts)

---

## 🎉 You're Ready!

Your subscription system is fully integrated. Users can now:
1. ✅ Start 7-day free trial
2. ✅ Subscribe to any of 4 plans
3. ✅ Pay via Stripe or Flutterwave
4. ✅ Manage their subscription
5. ✅ Access premium features

**Next**: Monitor your first subscriptions and iterate based on user feedback!

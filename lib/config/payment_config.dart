import 'package:flutter_dotenv/flutter_dotenv.dart';

/// **PAYMENT CONFIGURATION**
///
/// Controls whether real payments are enabled or bypassed for testing.
///
/// ## DEVELOPMENT MODE (Current: true)
/// - `bypassSubscription = true`: All premium features unlocked FREE
/// - No subscription checks enforced
/// - Perfect for development and QA testing
///
/// ## TESTING MODE
/// - When `isTestingMode = true`: Payment flows work WITHOUT charges
/// - Users get instant premium access for testing
/// - Stripe/Flutterwave APIs are NOT called
///
/// ## PRODUCTION MODE
/// - Set `ENABLE_PAYMENTS=true` in `.env` file
/// - Set `BYPASS_SUBSCRIPTION=false` in `.env` file
/// - Configure Stripe publishable/secret keys
/// - Set up Stripe webhooks endpoint
class PaymentConfig {
  // ═══════════════════════════════════════════════════════════════════════════
  // 🔧 DEVELOPMENT BYPASS - Set to false for production!
  // ═══════════════════════════════════════════════════════════════════════════

  /// When true, ALL subscription/premium checks are bypassed
  /// Users get full access to everything without paying
  ///
  /// Environment Variable: BYPASS_SUBSCRIPTION
  /// - Default: true (development mode - all features unlocked)
  /// - Production: false (normal subscription logic)
  static bool get bypassSubscription {
    final envValue = dotenv.maybeGet('BYPASS_SUBSCRIPTION')?.toLowerCase();
    // Default to true if not set (development mode)
    if (envValue == null || envValue.isEmpty) return true;
    return envValue == 'true' || envValue == '1' || envValue == 'yes';
  }

  /// **TESTING MODE CONTROL**
  ///
  /// Set this to `false` to enable real payments.
  ///
  /// Environment Variable: ENABLE_PAYMENTS
  /// - Default: false (testing mode)
  /// - Production: true (real payments)
  static bool get isPaymentsEnabled {
    final envValue = dotenv.maybeGet('ENABLE_PAYMENTS')?.toLowerCase();
    return envValue == 'true' || envValue == '1' || envValue == 'yes';
  }

  /// Testing mode is the inverse of payments enabled
  static bool get isTestingMode => !isPaymentsEnabled;

  /// Stripe configuration
  static String get stripePublishableKey =>
      dotenv.maybeGet('STRIPE_PUBLISHABLE_KEY') ?? '';

  static String get stripeSecretKey =>
      dotenv.maybeGet('STRIPE_SECRET_KEY') ?? '';

  static String get stripeWebhookSecret =>
      dotenv.maybeGet('STRIPE_WEBHOOK_SECRET') ?? '';

  /// Flutterwave configuration
  static String get flutterwavePublicKey =>
      dotenv.maybeGet('FLUTTERWAVE_PUBLIC_KEY') ?? '';

  static String get flutterwaveSecretKey =>
      dotenv.maybeGet('FLUTTERWAVE_SECRET_KEY') ?? '';

  static String get flutterwaveEncryptionKey =>
      dotenv.maybeGet('FLUTTERWAVE_ENCRYPTION_KEY') ?? '';

  /// Test mode indicators
  static bool get isStripeConfigured =>
      stripePublishableKey.isNotEmpty && stripeSecretKey.isNotEmpty;

  static bool get isFlutterwaveConfigured =>
      flutterwavePublicKey.isNotEmpty && flutterwaveSecretKey.isNotEmpty;

  /// Get current payment mode as string
  static String get currentMode =>
      isTestingMode ? 'TESTING MODE' : 'PRODUCTION MODE';

  /// Validation
  static bool get canProcessPayments {
    if (isTestingMode) return true; // Testing mode always ready
    return isStripeConfigured || isFlutterwaveConfigured;
  }

  /// Get configuration summary
  static Map<String, dynamic> getSummary() {
    return {
      'paymentMode': currentMode,
      'paymentsEnabled': isPaymentsEnabled,
      'testingMode': isTestingMode,
      'stripeConfigured': isStripeConfigured,
      'flutterwaveConfigured': isFlutterwaveConfigured,
      'canProcessPayments': canProcessPayments,
    };
  }

  /// Print configuration (for debugging)
  static void printConfig() {
    print('┌─────────────────────────────────────────┐');
    print('│     PAYMENT SYSTEM CONFIGURATION       │');
    print('├─────────────────────────────────────────┤');
    print('│ Mode: ${currentMode.padRight(31)} │');
    print('│ Payments Enabled: ${isPaymentsEnabled.toString().padRight(23)} │');
    print('│ Testing Mode: ${isTestingMode.toString().padRight(27)} │');
    print('│ Stripe Ready: ${isStripeConfigured.toString().padRight(27)} │');
    print(
        '│ Flutterwave Ready: ${isFlutterwaveConfigured.toString().padRight(22)} │');
    print('└─────────────────────────────────────────┘');

    if (isTestingMode) {
      print('⚠️  TESTING MODE: No charges will be made');
      print('   All users get FREE premium access for testing');
      print('   To enable payments: Set ENABLE_PAYMENTS=true in .env');
    }
  }
}

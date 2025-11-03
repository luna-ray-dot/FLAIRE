import 'package:flutter_dotenv/flutter_dotenv.dart';

/// **PAYMENT CONFIGURATION**
///
/// Controls whether real payments are enabled or bypassed for testing.
///
/// ## TESTING MODE (Current: true)
/// - When `true`: All payment flows work WITHOUT charges
/// - Users get instant premium access for testing
/// - Stripe/Flutterwave APIs are NOT called
/// - Perfect for development and QA testing
///
/// ## PRODUCTION MODE (Set to: false)
/// - When `false`: Real Stripe/Flutterwave payments are processed
/// - Users must pay to access premium features
/// - All payment APIs are called
/// - Webhooks handle subscription events
///
/// ## How to Switch to Production:
/// 1. Set `ENABLE_PAYMENTS=true` in `.env` file
/// 2. Configure Stripe publishable/secret keys
/// 3. Set up Stripe webhooks endpoint
/// 4. Test with Stripe test mode first
/// 5. Switch to live keys when ready
class PaymentConfig {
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

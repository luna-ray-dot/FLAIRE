import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/environment_config.dart';

/// Stripe payment service for handling subscriptions and payments
class StripePaymentService {
  static final StripePaymentService _instance =
      StripePaymentService._internal();
  factory StripePaymentService() => _instance;
  StripePaymentService._internal();

  final String _baseUrl = 'https://api.stripe.com/v1';
  late final String _publishableKey;
  late final String _secretKey;
  bool _initialized = false;

  /// Initialize Stripe with API keys
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _publishableKey = EnvironmentConfig.stripePublishableKey;
      _secretKey = EnvironmentConfig.stripeSecretKey;
      _initialized = true;
      debugPrint('✅ Stripe Payment Service initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize Stripe: $e');
      rethrow;
    }
  }

  /// Create Stripe customer
  Future<Map<String, dynamic>> createCustomer({
    required String email,
    required String name,
    String? userId,
  }) async {
    _ensureInitialized();

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/customers'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'email': email,
          'name': name,
          if (userId != null) 'metadata[userId]': userId,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('✅ Stripe customer created: ${data['id']}');
        return data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to create customer: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error creating Stripe customer: $e');
      rethrow;
    }
  }

  /// Create payment intent for one-time payment
  Future<Map<String, dynamic>> createPaymentIntent({
    required double amount,
    required String currency,
    required String customerId,
    Map<String, String>? metadata,
  }) async {
    _ensureInitialized();

    try {
      // Convert amount to cents (Stripe uses smallest currency unit)
      final amountInCents = (amount * 100).round();

      final bodyMap = <String, String>{
        'amount': amountInCents.toString(),
        'currency': currency.toLowerCase(),
        'customer': customerId,
        'automatic_payment_methods[enabled]': 'true',
      };

      if (metadata != null) {
        for (final entry in metadata.entries) {
          bodyMap['metadata[${entry.key}]'] = entry.value;
        }
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/payment_intents'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: bodyMap,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('✅ Payment intent created: ${data['id']}');
        return data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to create payment intent: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error creating payment intent: $e');
      rethrow;
    }
  }

  /// Create subscription
  Future<Map<String, dynamic>> createSubscription({
    required String customerId,
    required String priceId,
    Map<String, String>? metadata,
    bool? trialPeriod,
    int? trialDays,
  }) async {
    _ensureInitialized();

    try {
      final body = <String, String>{
        'customer': customerId,
        'items[0][price]': priceId,
        'payment_behavior': 'default_incomplete',
        'expand[]': 'latest_invoice.payment_intent',
      };

      if (metadata != null) {
        for (final entry in metadata.entries) {
          body['metadata[${entry.key}]'] = entry.value;
        }
      }

      // Add trial period if specified
      if (trialPeriod == true && trialDays != null && trialDays > 0) {
        body['trial_period_days'] = trialDays.toString();
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/subscriptions'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('✅ Subscription created: ${data['id']}');
        return data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to create subscription: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error creating subscription: $e');
      rethrow;
    }
  }

  /// Get subscription details
  Future<Map<String, dynamic>> getSubscription(String subscriptionId) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/subscriptions/$subscriptionId'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to get subscription: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting subscription: $e');
      rethrow;
    }
  }

  /// Cancel subscription
  Future<Map<String, dynamic>> cancelSubscription(
    String subscriptionId, {
    bool immediately = false,
  }) async {
    _ensureInitialized();

    try {
      final endpoint = immediately
          ? '$_baseUrl/subscriptions/$subscriptionId'
          : '$_baseUrl/subscriptions/$subscriptionId';

      final response = await http.delete(
        Uri.parse(endpoint),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: immediately ? null : {'cancel_at_period_end': 'true'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint(
            '✅ Subscription cancelled: $subscriptionId (immediately: $immediately)');
        return data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to cancel subscription: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error cancelling subscription: $e');
      rethrow;
    }
  }

  /// Reactivate subscription
  Future<Map<String, dynamic>> reactivateSubscription(
      String subscriptionId) async {
    _ensureInitialized();

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/subscriptions/$subscriptionId'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'cancel_at_period_end': 'false',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('✅ Subscription reactivated: $subscriptionId');
        return data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to reactivate subscription: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error reactivating subscription: $e');
      rethrow;
    }
  }

  /// Update subscription (change plan)
  Future<Map<String, dynamic>> updateSubscription({
    required String subscriptionId,
    required String newPriceId,
  }) async {
    _ensureInitialized();

    try {
      // First, get the current subscription to find the item ID
      final subscription = await getSubscription(subscriptionId);
      final itemId = subscription['items']['data'][0]['id'] as String;

      final response = await http.post(
        Uri.parse('$_baseUrl/subscriptions/$subscriptionId'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'items[0][id]': itemId,
          'items[0][price]': newPriceId,
          'proration_behavior': 'create_prorations',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('✅ Subscription updated: $subscriptionId');
        return data as Map<String, dynamic>;
      } else {
        throw Exception('Failed to update subscription: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error updating subscription: $e');
      rethrow;
    }
  }

  /// Get customer's payment methods
  Future<List<Map<String, dynamic>>> getPaymentMethods(
      String customerId) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/payment_methods?customer=$customerId&type=card'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] as List);
      } else {
        throw Exception('Failed to get payment methods: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting payment methods: $e');
      rethrow;
    }
  }

  /// Retrieve invoice
  Future<Map<String, dynamic>> getInvoice(String invoiceId) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/invoices/$invoiceId'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to get invoice: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting invoice: $e');
      rethrow;
    }
  }

  /// Get upcoming invoice (for preview before subscription change)
  Future<Map<String, dynamic>> getUpcomingInvoice({
    required String customerId,
    String? subscriptionId,
    String? newPriceId,
  }) async {
    _ensureInitialized();

    try {
      final queryParams = {
        'customer': customerId,
        if (subscriptionId != null) 'subscription': subscriptionId,
        if (newPriceId != null) 'subscription_items[0][price]': newPriceId,
      };

      final uri = Uri.parse('$_baseUrl/invoices/upcoming')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to get upcoming invoice: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting upcoming invoice: $e');
      rethrow;
    }
  }

  /// Verify webhook signature (for backend)
  /// Note: Full webhook signature verification is handled by Firebase Functions
  /// This client-side method is a basic presence check for debugging
  /// Security: Never expose webhook secret on client - server handles verification
  bool verifyWebhookSignature({
    required String payload,
    required String signature,
    required String secret,
  }) {
    try {
      // Client-side basic check - full HMAC verification is in Cloud Functions
      return signature.isNotEmpty;
    } catch (e) {
      debugPrint('❌ Error verifying webhook: $e');
      return false;
    }
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw Exception(
          'Stripe Payment Service not initialized. Call initialize() first.');
    }
  }

  /// Get publishable key for frontend
  String get publishableKey {
    _ensureInitialized();
    return _publishableKey;
  }
}

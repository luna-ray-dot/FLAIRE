import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/environment_config.dart';

/// Flutterwave payment service for African markets
class FlutterwavePaymentService {
  static final FlutterwavePaymentService _instance =
      FlutterwavePaymentService._internal();
  factory FlutterwavePaymentService() => _instance;
  FlutterwavePaymentService._internal();

  final String _baseUrl = 'https://api.flutterwave.com/v3';
  late final String _publicKey;
  late final String _secretKey;
  late final String _encryptionKey;
  bool _initialized = false;

  /// Initialize Flutterwave with API keys
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _publicKey = EnvironmentConfig.flutterwavePublicKey;
      _secretKey = EnvironmentConfig.flutterwaveSecretKey;
      _encryptionKey = EnvironmentConfig.flutterwaveEncryptionKey;
      _initialized = true;
      debugPrint('✅ Flutterwave Payment Service initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize Flutterwave: $e');
      rethrow;
    }
  }

  /// Generate transaction reference
  String _generateTxRef() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(999999);
    return 'FLW_${timestamp}_$random';
  }

  /// Encrypt card details (reserved for future direct card charge feature)
  // ignore: unused_element
  String _encryptCardData(Map<String, dynamic> cardData) {
    final jsonData = json.encode(cardData);
    final key = utf8.encode(_encryptionKey);
    final data = utf8.encode(jsonData);

    // HMAC-SHA256 encryption for card data
    // Note: Direct card charges require PCI compliance - use Flutterwave checkout instead
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(data);

    return base64.encode(digest.bytes);
  }

  /// Initialize payment
  Future<Map<String, dynamic>> initializePayment({
    required double amount,
    required String currency,
    required String email,
    required String customerName,
    String? phoneNumber,
    required String redirectUrl,
    Map<String, dynamic>? metadata,
  }) async {
    _ensureInitialized();

    try {
      final txRef = _generateTxRef();

      final body = {
        'tx_ref': txRef,
        'amount': amount.toString(),
        'currency': currency.toUpperCase(),
        'redirect_url': redirectUrl,
        'payment_options': 'card,mobilemoney,ussd,banktransfer',
        'customer': {
          'email': email,
          'name': customerName,
          if (phoneNumber != null) 'phonenumber': phoneNumber,
        },
        if (metadata != null) 'meta': metadata,
        'customizations': {
          'title': 'FLAIRE Subscription',
          'description': 'Subscribe to FLAIRE AI Study Platform',
          'logo': 'https://flaire.app/logo.png',
        },
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/payments'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          debugPrint('✅ Flutterwave payment initialized: $txRef');
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception('Payment initialization failed: ${data['message']}');
        }
      } else {
        throw Exception('Failed to initialize payment: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error initializing Flutterwave payment: $e');
      rethrow;
    }
  }

  /// Verify payment transaction
  Future<Map<String, dynamic>> verifyTransaction(String transactionId) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/transactions/$transactionId/verify'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          debugPrint('✅ Transaction verified: $transactionId');
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception(
              'Transaction verification failed: ${data['message']}');
        }
      } else {
        throw Exception('Failed to verify transaction: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error verifying transaction: $e');
      rethrow;
    }
  }

  /// Get transaction details
  Future<Map<String, dynamic>> getTransaction(String transactionId) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/transactions/$transactionId'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception('Failed to get transaction: ${data['message']}');
        }
      } else {
        throw Exception('Failed to get transaction: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting transaction: $e');
      rethrow;
    }
  }

  /// Create payment plan (for recurring payments)
  Future<Map<String, dynamic>> createPaymentPlan({
    required String name,
    required double amount,
    required String interval,
    required int duration,
    String? currency,
  }) async {
    _ensureInitialized();

    try {
      final body = {
        'name': name,
        'amount': amount.toString(),
        'interval': interval, // daily, weekly, monthly, yearly
        'duration': duration,
        'currency': currency ?? 'NGN',
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/payment-plans'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          debugPrint('✅ Payment plan created: ${data['data']['id']}');
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception('Failed to create payment plan: ${data['message']}');
        }
      } else {
        throw Exception('Failed to create payment plan: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error creating payment plan: $e');
      rethrow;
    }
  }

  /// Get payment plan
  Future<Map<String, dynamic>> getPaymentPlan(String planId) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/payment-plans/$planId'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception('Failed to get payment plan: ${data['message']}');
        }
      } else {
        throw Exception('Failed to get payment plan: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting payment plan: $e');
      rethrow;
    }
  }

  /// Cancel payment plan
  Future<bool> cancelPaymentPlan(String planId) async {
    _ensureInitialized();

    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/payment-plans/$planId/cancel'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('✅ Payment plan cancelled: $planId');
        return data['status'] == 'success';
      } else {
        throw Exception('Failed to cancel payment plan: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error cancelling payment plan: $e');
      rethrow;
    }
  }

  /// Subscribe to payment plan
  Future<Map<String, dynamic>> subscribeToPaymentPlan({
    required String email,
    required String planId,
    String? customerName,
  }) async {
    _ensureInitialized();

    try {
      final txRef = _generateTxRef();

      final body = {
        'tx_ref': txRef,
        'email': email,
        'payment_plan': planId,
        if (customerName != null) 'customer_name': customerName,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/payments'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          debugPrint('✅ Subscribed to payment plan: $planId');
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception('Failed to subscribe: ${data['message']}');
        }
      } else {
        throw Exception('Failed to subscribe: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error subscribing to payment plan: $e');
      rethrow;
    }
  }

  /// Refund transaction
  Future<Map<String, dynamic>> refundTransaction({
    required String transactionId,
    double? amount,
  }) async {
    _ensureInitialized();

    try {
      final body = {
        'id': transactionId,
        if (amount != null) 'amount': amount.toString(),
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/transactions/$transactionId/refund'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          debugPrint('✅ Transaction refunded: $transactionId');
          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception('Refund failed: ${data['message']}');
        }
      } else {
        throw Exception('Failed to refund transaction: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error refunding transaction: $e');
      rethrow;
    }
  }

  /// Get customer subscriptions
  Future<List<Map<String, dynamic>>> getCustomerSubscriptions(
      String email) async {
    _ensureInitialized();

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/subscriptions?email=$email'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          return List<Map<String, dynamic>>.from(data['data'] as List);
        } else {
          throw Exception('Failed to get subscriptions: ${data['message']}');
        }
      } else {
        throw Exception('Failed to get subscriptions: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error getting customer subscriptions: $e');
      rethrow;
    }
  }

  /// Verify webhook signature
  bool verifyWebhookSignature({
    required String signature,
    required String payload,
  }) {
    try {
      final secretHash = sha256.convert(utf8.encode(_secretKey)).toString();
      return signature == secretHash;
    } catch (e) {
      debugPrint('❌ Error verifying webhook: $e');
      return false;
    }
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw Exception(
          'Flutterwave Payment Service not initialized. Call initialize() first.');
    }
  }

  /// Get public key for frontend
  String get publicKey {
    _ensureInitialized();
    return _publicKey;
  }
}

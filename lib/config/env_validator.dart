import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../utils/logger.dart';

/// Validation severity levels
enum ValidationSeverity {
  error, // Critical - app cannot function
  warning, // Important - feature degradation
  info, // Nice to have - optional features
}

/// Validation result for a single environment variable
class EnvValidationResult {
  final String key;
  final bool isValid;
  final ValidationSeverity severity;
  final String? message;
  final String? suggestion;

  EnvValidationResult({
    required this.key,
    required this.isValid,
    required this.severity,
    this.message,
    this.suggestion,
  });

  bool get isError => severity == ValidationSeverity.error;
  bool get isWarning => severity == ValidationSeverity.warning;
}

/// Comprehensive environment variable validator
/// Validates required keys, formats, and production readiness
class EnvValidator {
  static const String _envFile = '.env';

  /// Required environment variables for basic app functionality
  static const Map<String, ValidationSeverity> _requiredKeys = {
    // Firebase (Critical)
    'FIREBASE_API_KEY': ValidationSeverity.error,
    'FIREBASE_AUTH_DOMAIN': ValidationSeverity.error,
    'FIREBASE_PROJECT_ID': ValidationSeverity.error,
    'FIREBASE_STORAGE_BUCKET': ValidationSeverity.error,
    'FIREBASE_MESSAGING_SENDER_ID': ValidationSeverity.error,
    'FIREBASE_APP_ID': ValidationSeverity.error,

    // OpenAI (Critical for AI features)
    'OPENAI_API_KEY': ValidationSeverity.error,

    // Security (Critical)
    'ENCRYPTION_KEY': ValidationSeverity.error,
    'JWT_SECRET': ValidationSeverity.error,

    // Payment (High priority but app can run without)
    'STRIPE_PUBLISHABLE_KEY': ValidationSeverity.warning,
    'STRIPE_SECRET_KEY': ValidationSeverity.warning,
    'FLUTTERWAVE_PUBLIC_KEY': ValidationSeverity.warning,
    'FLUTTERWAVE_SECRET_KEY': ValidationSeverity.warning,

    // Email (High priority for auth)
    'SENDGRID_API_KEY': ValidationSeverity.warning,
    'SENDGRID_FROM_EMAIL': ValidationSeverity.warning,

    // Optional features
    'GOOGLE_MAPS_API_KEY': ValidationSeverity.info,
    'PDF_CO_API_KEY': ValidationSeverity.info,
    'CLOUDCONVERT_API_KEY': ValidationSeverity.info,
    'GEMINI_API_KEY': ValidationSeverity.info,
    'CLAUDE_API_KEY': ValidationSeverity.info,
  };

  /// Known test/development key patterns that should not be in production
  static const Map<String, List<String>> _testKeyPatterns = {
    'STRIPE_PUBLISHABLE_KEY': ['pk_test_'],
    'STRIPE_SECRET_KEY': ['sk_test_'],
    'FLUTTERWAVE_PUBLIC_KEY': ['FLWPUBK_TEST', 'FLWPUBK-TEST'],
    'FLUTTERWAVE_SECRET_KEY': ['FLWSECK_TEST', 'FLWSECK-TEST'],
  };

  /// Expected key format patterns
  static final Map<String, RegExp> _keyFormatPatterns = {
    'FIREBASE_API_KEY': RegExp(r'^[A-Za-z0-9_-]{30,}$'),
    'OPENAI_API_KEY': RegExp(r'^sk-[A-Za-z0-9_-]{20,}$'),
    'STRIPE_PUBLISHABLE_KEY': RegExp(r'^pk_(test|live)_[A-Za-z0-9]{24,}$'),
    'STRIPE_SECRET_KEY': RegExp(r'^sk_(test|live)_[A-Za-z0-9]{24,}$'),
    'SENDGRID_API_KEY': RegExp(r'^SG\.[A-Za-z0-9_-]{22}\.[A-Za-z0-9_-]{43}$'),
  };

  /// Validate all environment variables
  static Future<List<EnvValidationResult>> validateAll({
    bool isProduction = false,
  }) async {
    final results = <EnvValidationResult>[];

    // Check if .env file exists
    if (!await _envFileExists()) {
      results.add(EnvValidationResult(
        key: '.env',
        isValid: false,
        severity: ValidationSeverity.error,
        message: 'Environment file not found',
        suggestion: 'Create .env file from .env.example: cp .env.example .env',
      ));
      return results;
    }

    // Validate each required key
    for (final entry in _requiredKeys.entries) {
      final key = entry.key;
      final severity = entry.value;

      final value = dotenv.env[key];

      // Check if key exists and is not empty
      if (value == null || value.isEmpty) {
        results.add(EnvValidationResult(
          key: key,
          isValid: false,
          severity: severity,
          message: 'Missing or empty',
          suggestion: _getSuggestionForKey(key),
        ));
        continue;
      }

      // Check if using test keys in production
      if (isProduction && _isTestKey(key, value)) {
        results.add(EnvValidationResult(
          key: key,
          isValid: false,
          severity: ValidationSeverity.error,
          message: 'Test key detected in production mode',
          suggestion: 'Replace with production key',
        ));
        continue;
      }

      // Validate key format
      final formatValidation = _validateKeyFormat(key, value);
      if (!formatValidation.isValid) {
        results.add(formatValidation);
        continue;
      }

      // All checks passed
      results.add(EnvValidationResult(
        key: key,
        isValid: true,
        severity: severity,
      ));
    }

    return results;
  }

  /// Check if environment file exists
  static Future<bool> _envFileExists() async {
    final file = File(_envFile);
    return await file.exists();
  }

  /// Check if a key value is a test/development key
  static bool _isTestKey(String key, String value) {
    final patterns = _testKeyPatterns[key];
    if (patterns == null) return false;

    return patterns.any((pattern) => value.contains(pattern));
  }

  /// Validate key format based on expected pattern
  static EnvValidationResult _validateKeyFormat(String key, String value) {
    final pattern = _keyFormatPatterns[key];

    if (pattern == null) {
      // No specific format required
      return EnvValidationResult(
        key: key,
        isValid: true,
        severity: _requiredKeys[key]!,
      );
    }

    final isValid = pattern.hasMatch(value);

    return EnvValidationResult(
      key: key,
      isValid: isValid,
      severity: _requiredKeys[key]!,
      message: isValid ? null : 'Invalid format',
      suggestion: isValid ? null : _getFormatSuggestion(key),
    );
  }

  /// Get helpful suggestion for missing key
  static String _getSuggestionForKey(String key) {
    final suggestions = {
      'FIREBASE_API_KEY':
          'Get from Firebase Console > Project Settings > General',
      'OPENAI_API_KEY': 'Get from https://platform.openai.com/api-keys',
      'STRIPE_PUBLISHABLE_KEY': 'Get from https://dashboard.stripe.com/apikeys',
      'STRIPE_SECRET_KEY': 'Get from https://dashboard.stripe.com/apikeys',
      'SENDGRID_API_KEY': 'Get from https://app.sendgrid.com/settings/api_keys',
      'FLUTTERWAVE_PUBLIC_KEY':
          'Get from https://dashboard.flutterwave.com/settings/apis',
      'ENCRYPTION_KEY': 'Generate with: openssl rand -base64 32',
      'JWT_SECRET': 'Generate with: openssl rand -base64 32',
      'GOOGLE_MAPS_API_KEY': 'Get from Google Cloud Console',
      'PDF_CO_API_KEY': 'Get from https://app.pdf.co/api-keys',
      'CLOUDCONVERT_API_KEY':
          'Get from https://cloudconvert.com/dashboard/api/v2/keys',
    };

    return suggestions[key] ?? 'Set this value in your .env file';
  }

  /// Get format suggestion for invalid key
  static String _getFormatSuggestion(String key) {
    final suggestions = {
      'OPENAI_API_KEY': 'Should start with "sk-" followed by 20+ characters',
      'STRIPE_PUBLISHABLE_KEY': 'Should start with "pk_test_" or "pk_live_"',
      'STRIPE_SECRET_KEY': 'Should start with "sk_test_" or "sk_live_"',
      'SENDGRID_API_KEY': 'Should start with "SG." and be 69 characters long',
    };

    return suggestions[key] ?? 'Check the format in documentation';
  }

  /// Validate and print results (for startup check)
  static Future<bool> validateAndPrint({
    bool isProduction = false,
    bool failOnWarnings = false,
  }) async {
    Logger.info('🔍 Validating environment configuration...');

    final results = await validateAll(isProduction: isProduction);

    final errors = results.where((r) => !r.isValid && r.isError).toList();
    final warnings = results.where((r) => !r.isValid && r.isWarning).toList();
    final infos = results
        .where((r) => !r.isValid && r.severity == ValidationSeverity.info)
        .toList();

    // Print errors
    if (errors.isNotEmpty) {
      Logger.error('❌ CRITICAL ERRORS (${errors.length}):');
      for (final result in errors) {
        Logger.error('  • ${result.key}: ${result.message}');
        if (result.suggestion != null) {
          Logger.info('    💡 ${result.suggestion}');
        }
      }
      Logger.error('');
    }

    // Print warnings
    if (warnings.isNotEmpty) {
      Logger.warning('⚠️  WARNINGS (${warnings.length}):');
      for (final result in warnings) {
        Logger.warning('  • ${result.key}: ${result.message}');
        if (result.suggestion != null) {
          Logger.info('    💡 ${result.suggestion}');
        }
      }
      Logger.warning('');
    }

    // Print info
    if (infos.isNotEmpty) {
      Logger.info('ℹ️  INFO (${infos.length}):');
      for (final result in infos) {
        Logger.info('  • ${result.key}: ${result.message}');
      }
      Logger.info('');
    }

    // Summary
    final hasErrors = errors.isNotEmpty;
    final hasWarnings = warnings.isNotEmpty;

    if (!hasErrors && !hasWarnings) {
      Logger.info('✅ Environment validation passed!');
      return true;
    } else if (hasErrors) {
      Logger.error(
          '❌ Environment validation FAILED with ${errors.length} errors');
      Logger.error('   Fix the errors above before running the app.');
      return false;
    } else if (hasWarnings && failOnWarnings) {
      Logger.warning(
          '⚠️  Environment validation FAILED with ${warnings.length} warnings');
      Logger.warning('   Fix warnings or set failOnWarnings=false');
      return false;
    } else {
      Logger.warning(
          '⚠️  Environment validation passed with ${warnings.length} warnings');
      Logger.warning('   Some features may be limited.');
      return true;
    }
  }

  /// Quick check if environment is ready (without detailed logging)
  static Future<bool> isReady() async {
    final results = await validateAll();
    final errors = results.where((r) => !r.isValid && r.isError);
    return errors.isEmpty;
  }

  /// Get validation summary for UI display
  static Future<Map<String, dynamic>> getValidationSummary({
    bool isProduction = false,
  }) async {
    final results = await validateAll(isProduction: isProduction);

    final errors = results.where((r) => !r.isValid && r.isError).toList();
    final warnings = results.where((r) => !r.isValid && r.isWarning).toList();
    final valid = results.where((r) => r.isValid).toList();

    return {
      'total': results.length,
      'valid': valid.length,
      'errors': errors.length,
      'warnings': warnings.length,
      'isReady': errors.isEmpty,
      'errorDetails': errors
          .map((r) => {
                'key': r.key,
                'message': r.message,
                'suggestion': r.suggestion,
              })
          .toList(),
      'warningDetails': warnings
          .map((r) => {
                'key': r.key,
                'message': r.message,
                'suggestion': r.suggestion,
              })
          .toList(),
    };
  }

  /// Check specific feature availability based on env vars
  static bool isFeatureAvailable(String feature) {
    switch (feature) {
      case 'ai_tutor':
        return _hasKey('OPENAI_API_KEY');

      case 'payment':
        return _hasKey('STRIPE_PUBLISHABLE_KEY') ||
            _hasKey('FLUTTERWAVE_PUBLIC_KEY');

      case 'stripe_payment':
        return _hasKey('STRIPE_PUBLISHABLE_KEY') &&
            _hasKey('STRIPE_SECRET_KEY');

      case 'flutterwave_payment':
        return _hasKey('FLUTTERWAVE_PUBLIC_KEY') &&
            _hasKey('FLUTTERWAVE_SECRET_KEY');

      case 'email':
        return _hasKey('SENDGRID_API_KEY');

      case 'maps':
        return _hasKey('GOOGLE_MAPS_API_KEY');

      case 'document_upload':
        return _hasKey('PDF_CO_API_KEY') || _hasKey('CLOUDCONVERT_API_KEY');

      case 'pdf_extraction':
        return _hasKey('PDF_CO_API_KEY');

      case 'docx_conversion':
        return _hasKey('CLOUDCONVERT_API_KEY');

      case 'gemini':
        return _hasKey('GEMINI_API_KEY');

      case 'claude':
        return _hasKey('CLAUDE_API_KEY');

      default:
        return false;
    }
  }

  /// Helper to check if key exists and is not empty
  static bool _hasKey(String key) {
    final value = dotenv.env[key];
    return value != null && value.isNotEmpty;
  }

  /// Detect environment mode from keys
  static String detectEnvironment() {
    // Check if using test keys
    final stripeKey = dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
    final flutterwaveKey = dotenv.env['FLUTTERWAVE_PUBLIC_KEY'] ?? '';

    if (stripeKey.contains('_test_') || flutterwaveKey.contains('_TEST')) {
      return 'development';
    }

    if (stripeKey.contains('_live_') || !flutterwaveKey.contains('_TEST')) {
      return 'production';
    }

    return 'unknown';
  }
}

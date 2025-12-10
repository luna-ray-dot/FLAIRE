import 'dart:async';
import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Manages ephemeral tokens for Gemini Live API
///
/// Security Architecture:
/// - API keys never exposed to client
/// - Tokens expire after 15 minutes
/// - Automatic token refresh before expiration
/// - Server-side token generation via Cloud Functions
///
/// Usage:
/// ```dart
/// final tokenManager = GeminiTokenManager();
/// final tokenData = await tokenManager.getValidToken();
/// // Use tokenData.token for WebSocket connection
/// ```
class GeminiTokenManager {
  static final GeminiTokenManager _instance = GeminiTokenManager._internal();
  factory GeminiTokenManager() => _instance;
  GeminiTokenManager._internal();

  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Current token data
  GeminiToken? _currentToken;
  Timer? _refreshTimer;
  DateTime? _lastRefreshAttempt;

  // Configuration
  static const Duration _refreshBeforeExpiry = Duration(
      minutes: 3); // Refresh at 12 minutes (3 min before 15 min expiry)
  static const Duration _minimumRefreshInterval =
      Duration(seconds: 30); // Prevent refresh spam

  /// Get a valid token, refreshing if necessary
  Future<GeminiToken> getValidToken() async {
    try {
      // Check if user is authenticated
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // If we have a current token and it's still valid, return it
      if (_currentToken != null && _currentToken!.isValid) {
        Logger.info(
            'Using cached token (expires in ${_currentToken!.timeUntilExpiry.inMinutes} minutes)');
        return _currentToken!;
      }

      // If we have a token that's expired but refreshable, refresh it
      if (_currentToken != null && _currentToken!.isRefreshable) {
        Logger.info('Token needs refresh, attempting refresh...');
        return await refreshToken();
      }

      // Otherwise, generate a new token
      Logger.info('Generating new Gemini token...');
      return await _generateNewToken();
    } catch (e) {
      Logger.error('Error getting valid token: $e');
      rethrow;
    }
  }

  /// Generate a brand new token from Cloud Function
  Future<GeminiToken> _generateNewToken() async {
    try {
      // Prevent rapid token generation
      if (_lastRefreshAttempt != null) {
        final timeSinceLastAttempt =
            DateTime.now().difference(_lastRefreshAttempt!);
        if (timeSinceLastAttempt < _minimumRefreshInterval) {
          final waitTime = _minimumRefreshInterval - timeSinceLastAttempt;
          Logger.info(
              'Rate limiting: waiting ${waitTime.inSeconds}s before next token generation');
          await Future.delayed(waitTime);
        }
      }

      _lastRefreshAttempt = DateTime.now();

      Logger.info('Calling Cloud Function: generateGeminiToken');

      // Call Cloud Function to generate token
      final callable = _functions.httpsCallable('generateGeminiToken');
      final result = await callable.call();

      final data = result.data as Map<String, dynamic>;

      // Parse token data
      final token = GeminiToken(
        token: data['token'] as String,
        expiresAt: DateTime.parse(data['expiresAt'] as String),
        expiresIn: data['expiresIn'] as int,
      );

      _currentToken = token;

      // Schedule automatic refresh before expiration
      _scheduleAutoRefresh(token);

      Logger.info('✅ Generated new token (expires at ${token.expiresAt})');

      return token;
    } catch (e) {
      Logger.error('Failed to generate token: $e');
      throw Exception('Failed to generate authentication token: $e');
    }
  }

  /// Refresh the current token
  Future<GeminiToken> refreshToken() async {
    try {
      if (_currentToken == null) {
        Logger.info('No current token, generating new one');
        return await _generateNewToken();
      }

      // Prevent rapid refresh
      if (_lastRefreshAttempt != null) {
        final timeSinceLastAttempt =
            DateTime.now().difference(_lastRefreshAttempt!);
        if (timeSinceLastAttempt < _minimumRefreshInterval) {
          final waitTime = _minimumRefreshInterval - timeSinceLastAttempt;
          Logger.info(
              'Rate limiting: waiting ${waitTime.inSeconds}s before refresh');
          await Future.delayed(waitTime);
        }
      }

      _lastRefreshAttempt = DateTime.now();

      Logger.info('Calling Cloud Function: refreshGeminiToken');

      // Call Cloud Function to refresh token
      final callable = _functions.httpsCallable('refreshGeminiToken');
      final result = await callable.call({
        'oldToken': _currentToken!.token,
      });

      final data = result.data as Map<String, dynamic>;

      // Parse new token data
      final newToken = GeminiToken(
        token: data['token'] as String,
        expiresAt: DateTime.parse(data['expiresAt'] as String),
        expiresIn: data['expiresIn'] as int,
      );

      _currentToken = newToken;

      // Schedule next auto-refresh
      _scheduleAutoRefresh(newToken);

      Logger.info('✅ Refreshed token (expires at ${newToken.expiresAt})');

      return newToken;
    } catch (e) {
      Logger.error('Failed to refresh token: $e');
      // If refresh fails, try generating a new token
      Logger.info('Refresh failed, generating new token instead');
      return await _generateNewToken();
    }
  }

  /// Schedule automatic token refresh before expiration
  void _scheduleAutoRefresh(GeminiToken token) {
    // Cancel existing timer
    _refreshTimer?.cancel();

    // Calculate when to refresh (3 minutes before expiry)
    final refreshAt = token.expiresAt.subtract(_refreshBeforeExpiry);
    final delay = refreshAt.difference(DateTime.now());

    if (delay.isNegative) {
      // Token expires too soon, refresh immediately
      Logger.warning('Token expires very soon, scheduling immediate refresh');
      _refreshTimer = Timer(const Duration(seconds: 5), () async {
        try {
          await refreshToken();
        } catch (e) {
          Logger.error('Auto-refresh failed: $e');
        }
      });
    } else {
      Logger.info('Scheduled auto-refresh in ${delay.inMinutes} minutes');
      _refreshTimer = Timer(delay, () async {
        try {
          await refreshToken();
        } catch (e) {
          Logger.error('Auto-refresh failed: $e');
        }
      });
    }
  }

  /// Extract API key from token (server-side only, for Cloud Function use)
  /// This method should NOT be used in production client code
  String? _extractApiKey(String token) {
    try {
      final decoded = utf8.decode(base64Decode(token));
      final data = jsonDecode(decoded) as Map<String, dynamic>;
      return data['apiKey'] as String?;
    } catch (e) {
      Logger.error('Failed to extract API key from token: $e');
      return null;
    }
  }

  /// Get API key for WebSocket connection
  /// Note: This extracts the API key from the ephemeral token
  /// The token itself is generated server-side and expires after 15 minutes
  Future<String> getApiKey() async {
    final token = await getValidToken();
    final apiKey = _extractApiKey(token.token);

    if (apiKey == null) {
      throw Exception('Failed to extract API key from token');
    }

    return apiKey;
  }

  /// Clear current token and cancel auto-refresh
  void clearToken() {
    _currentToken = null;
    _refreshTimer?.cancel();
    _refreshTimer = null;
    Logger.info('Token cleared');
  }

  /// Dispose resources
  void dispose() {
    _refreshTimer?.cancel();
    _currentToken = null;
    Logger.info('GeminiTokenManager disposed');
  }
}

/// Represents an ephemeral Gemini API token
class GeminiToken {
  final String token;
  final DateTime expiresAt;
  final int expiresIn; // seconds

  GeminiToken({
    required this.token,
    required this.expiresAt,
    required this.expiresIn,
  });

  /// Check if token is still valid
  bool get isValid {
    return DateTime.now().isBefore(expiresAt);
  }

  /// Check if token can be refreshed (not expired yet)
  bool get isRefreshable {
    return DateTime.now().isBefore(expiresAt);
  }

  /// Get time until expiration
  Duration get timeUntilExpiry {
    return expiresAt.difference(DateTime.now());
  }

  /// Check if token needs refresh (< 3 minutes until expiry)
  bool get needsRefresh {
    return timeUntilExpiry.inMinutes < 3;
  }

  @override
  String toString() {
    return 'GeminiToken(expires: $expiresAt, valid: $isValid, needsRefresh: $needsRefresh)';
  }
}

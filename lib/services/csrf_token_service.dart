import 'dart:math';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

/// CSRF token manager for protecting state-changing operations
class CsrfTokenService implements Disposable {
  // Store tokens in memory (keyed by session ID)
  final Map<String, CsrfToken> _tokens = {};

  // Token expiration time (30 minutes)
  static const Duration _tokenExpiration = Duration(minutes: 30);

  // Maximum number of tokens per session
  static const int _maxTokensPerSession = 10;

  CsrfTokenService();

  /// Generate a new CSRF token
  String generateToken(String userId, String sessionId) {
    // Generate random bytes
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));

    // Create token string from random bytes + timestamp
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final tokenData = '$userId:$sessionId:$timestamp:${base64Encode(bytes)}';

    // Hash the token data
    final tokenHash = sha256.convert(utf8.encode(tokenData)).toString();

    // Store token
    final token = CsrfToken(
      token: tokenHash,
      userId: userId,
      sessionId: sessionId,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(_tokenExpiration),
    );

    _tokens[tokenHash] = token;

    // Clean up old tokens for this session
    _cleanupOldTokens(sessionId);

    debugPrint('CsrfTokenService: Generated token for user $userId');
    return tokenHash;
  }

  /// Validate a CSRF token
  bool validateToken(String token, String userId, String sessionId) {
    final storedToken = _tokens[token];

    if (storedToken == null) {
      debugPrint('CsrfTokenService: Token not found: $token');
      return false;
    }

    // Check if token expired
    if (DateTime.now().isAfter(storedToken.expiresAt)) {
      debugPrint('CsrfTokenService: Token expired: $token');
      _tokens.remove(token);
      return false;
    }

    // Check if user ID matches
    if (storedToken.userId != userId) {
      debugPrint('CsrfTokenService: User ID mismatch for token: $token');
      return false;
    }

    // Check if session ID matches
    if (storedToken.sessionId != sessionId) {
      debugPrint('CsrfTokenService: Session ID mismatch for token: $token');
      return false;
    }

    debugPrint('CsrfTokenService: Token validated successfully');
    return true;
  }

  /// Consume a token (single-use tokens)
  bool consumeToken(String token, String userId, String sessionId) {
    final isValid = validateToken(token, userId, sessionId);

    if (isValid) {
      // Remove token after use (single-use)
      _tokens.remove(token);
      debugPrint('CsrfTokenService: Token consumed: $token');
    }

    return isValid;
  }

  /// Refresh a token (extend expiration)
  String? refreshToken(String oldToken, String userId, String sessionId) {
    if (validateToken(oldToken, userId, sessionId)) {
      // Remove old token
      _tokens.remove(oldToken);

      // Generate new token
      return generateToken(userId, sessionId);
    }

    return null;
  }

  /// Clean up old tokens for a session (keep only recent ones)
  void _cleanupOldTokens(String sessionId) {
    final sessionTokens = _tokens.entries
        .where((entry) => entry.value.sessionId == sessionId)
        .toList();

    if (sessionTokens.length > _maxTokensPerSession) {
      // Sort by creation time
      sessionTokens
          .sort((a, b) => b.value.createdAt.compareTo(a.value.createdAt));

      // Remove oldest tokens
      for (var i = _maxTokensPerSession; i < sessionTokens.length; i++) {
        _tokens.remove(sessionTokens[i].key);
      }
    }
  }

  /// Invalidate all tokens for a session
  void invalidateSession(String sessionId) {
    _tokens.removeWhere((key, token) => token.sessionId == sessionId);
    debugPrint(
        'CsrfTokenService: Invalidated all tokens for session: $sessionId');
  }

  /// Invalidate all tokens for a user
  void invalidateUser(String userId) {
    _tokens.removeWhere((key, token) => token.userId == userId);
    debugPrint('CsrfTokenService: Invalidated all tokens for user: $userId');
  }

  /// Get active token count for a session
  int getSessionTokenCount(String sessionId) {
    return _tokens.values.where((token) => token.sessionId == sessionId).length;
  }

  /// Check if a token exists (without validating)
  bool tokenExists(String token) {
    return _tokens.containsKey(token);
  }

  @override
  void dispose() {
    _tokens.clear();
    debugPrint('CsrfTokenService: Disposed');
  }
}

/// CSRF token data model
class CsrfToken {
  final String token;
  final String userId;
  final String sessionId;
  final DateTime createdAt;
  final DateTime expiresAt;

  CsrfToken({
    required this.token,
    required this.userId,
    required this.sessionId,
    required this.createdAt,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Duration get timeUntilExpiry => expiresAt.difference(DateTime.now());

  Map<String, dynamic> toMap() {
    return {
      'token': token,
      'userId': userId,
      'sessionId': sessionId,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
    };
  }
}

/// Exception thrown when CSRF validation fails
class CsrfValidationException implements Exception {
  final String message;

  CsrfValidationException(this.message);

  @override
  String toString() => 'CsrfValidationException: $message';
}

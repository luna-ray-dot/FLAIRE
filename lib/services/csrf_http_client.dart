import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'csrf_token_service.dart';

/// HTTP client wrapper with CSRF protection
class CsrfProtectedHttpClient extends http.BaseClient {
  final http.Client _inner;
  final CsrfTokenService _csrfService;
  final String Function() _getUserId;
  final String Function() _getSessionId;

  CsrfProtectedHttpClient({
    required http.Client innerClient,
    required CsrfTokenService csrfService,
    required String Function() getUserId,
    required String Function() getSessionId,
  })  : _inner = innerClient,
        _csrfService = csrfService,
        _getUserId = getUserId,
        _getSessionId = getSessionId;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // Only add CSRF token to state-changing methods
    if (_isStateChangingMethod(request.method)) {
      final userId = _getUserId();
      final sessionId = _getSessionId();

      if (userId.isNotEmpty && sessionId.isNotEmpty) {
        // Generate a new CSRF token
        final token = _csrfService.generateToken(userId, sessionId);

        // Add CSRF token to headers
        request.headers['X-CSRF-Token'] = token;
        request.headers['X-User-Id'] = userId;
        request.headers['X-Session-Id'] = sessionId;

        debugPrint(
            'CsrfProtectedHttpClient: Added CSRF token to ${request.method} ${request.url}');
      } else {
        debugPrint(
            'CsrfProtectedHttpClient: Warning - No user/session ID for ${request.method} ${request.url}');
      }
    }

    return _inner.send(request);
  }

  /// Check if HTTP method is state-changing
  bool _isStateChangingMethod(String method) {
    final stateChangingMethods = ['POST', 'PUT', 'PATCH', 'DELETE'];
    return stateChangingMethods.contains(method.toUpperCase());
  }
}

/// Mixin for adding CSRF protection to services
mixin CsrfProtection {
  CsrfTokenService? _csrfService;
  String? _currentUserId;
  String? _currentSessionId;

  /// Initialize CSRF protection
  void initializeCsrfProtection({
    required CsrfTokenService csrfService,
    required String userId,
    required String sessionId,
  }) {
    _csrfService = csrfService;
    _currentUserId = userId;
    _currentSessionId = sessionId;
  }

  /// Generate a CSRF token for the current user/session
  String generateCsrfToken() {
    if (_csrfService == null ||
        _currentUserId == null ||
        _currentSessionId == null) {
      throw CsrfValidationException('CSRF protection not initialized');
    }

    return _csrfService!.generateToken(_currentUserId!, _currentSessionId!);
  }

  /// Validate a CSRF token
  bool validateCsrfToken(String token) {
    if (_csrfService == null ||
        _currentUserId == null ||
        _currentSessionId == null) {
      throw CsrfValidationException('CSRF protection not initialized');
    }

    return _csrfService!
        .validateToken(token, _currentUserId!, _currentSessionId!);
  }

  /// Consume a CSRF token (single-use)
  bool consumeCsrfToken(String token) {
    if (_csrfService == null ||
        _currentUserId == null ||
        _currentSessionId == null) {
      throw CsrfValidationException('CSRF protection not initialized');
    }

    return _csrfService!
        .consumeToken(token, _currentUserId!, _currentSessionId!);
  }

  /// Add CSRF token to headers map
  Map<String, String> addCsrfHeaders(Map<String, String>? headers) {
    final newHeaders = headers ?? {};
    final token = generateCsrfToken();

    newHeaders['X-CSRF-Token'] = token;
    newHeaders['X-User-Id'] = _currentUserId ?? '';
    newHeaders['X-Session-Id'] = _currentSessionId ?? '';

    return newHeaders;
  }

  /// Check if CSRF protection is initialized
  bool get isCsrfInitialized =>
      _csrfService != null &&
      _currentUserId != null &&
      _currentSessionId != null;
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import '../utils/logger.dart';
import '../config/environment_config.dart';

class ApiService {
  factory ApiService() => _instance;
  ApiService._internal();
  static String get _baseUrl => EnvironmentConfig.apiBaseUrl;
  static const Duration _timeout = Duration(seconds: 30);
  static const int _maxRetries = 3;

  final http.Client _client = http.Client();
  final Connectivity _connectivity = Connectivity();

  String? _authToken;
  String? _refreshToken;
  Timer? _tokenRefreshTimer;

  // Singleton pattern
  static final ApiService _instance = ApiService._internal();

  // Set authentication tokens
  void setAuthTokens(String authToken, String refreshToken) {
    _authToken = authToken;
    _refreshToken = refreshToken;
    _startTokenRefreshTimer();
  }

  // Clear authentication tokens
  void clearAuthTokens() {
    _authToken = null;
    _refreshToken = null;
    _tokenRefreshTimer?.cancel();
  }

  // Generic API request method
  Future<ApiResponse<T>> request<T>({
    required String endpoint,
    required HttpMethod method,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
    int retryCount = 0,
  }) async {
    try {
      // Check internet connectivity
      if (!await _isConnected()) {
        return ApiResponse.error('No internet connection');
      }

      // Prepare headers
      final requestHeaders = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (requiresAuth && _authToken != null)
          'Authorization': 'Bearer $_authToken',
        ...?headers,
      };

      // Prepare URL
      final uri = _buildUri(endpoint, queryParams);

      // Prepare request body
      final requestBody = body != null ? jsonEncode(body) : null;

      Logger.api('Making ${method.name} request to: $uri');

      // Make HTTP request
      http.Response response;
      switch (method) {
        case HttpMethod.get:
          response =
              await _client.get(uri, headers: requestHeaders).timeout(_timeout);
          break;
        case HttpMethod.post:
          response = await _client
              .post(uri, headers: requestHeaders, body: requestBody)
              .timeout(_timeout);
          break;
        case HttpMethod.put:
          response = await _client
              .put(uri, headers: requestHeaders, body: requestBody)
              .timeout(_timeout);
          break;
        case HttpMethod.patch:
          response = await _client
              .patch(uri, headers: requestHeaders, body: requestBody)
              .timeout(_timeout);
          break;
        case HttpMethod.delete:
          response = await _client
              .delete(uri, headers: requestHeaders)
              .timeout(_timeout);
          break;
      }

      Logger.api('Response status: ${response.statusCode}');

      // Handle response
      return _handleResponse<T>(response, endpoint, method, body, headers,
          queryParams, requiresAuth, retryCount);
    } catch (e) {
      Logger.error('API request failed: $e');
      return ApiResponse.error('Request failed: $e');
    }
  }

  // Handle HTTP response
  Future<ApiResponse<T>> _handleResponse<T>(
    http.Response response,
    String endpoint,
    HttpMethod method,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Map<String, dynamic>? queryParams,
    bool requiresAuth,
    int retryCount,
  ) async {
    switch (response.statusCode) {
      case 200:
      case 201:
        return ApiResponse.success(_parseResponse<T>(response.body));
      case 401:
        // Token expired, try to refresh
        if (requiresAuth && retryCount < _maxRetries) {
          final refreshResult = await _refreshAuthToken();
          if (refreshResult.isSuccess) {
            return request<T>(
              endpoint: endpoint,
              method: method,
              body: body,
              headers: headers,
              queryParams: queryParams,
              requiresAuth: requiresAuth,
              retryCount: retryCount + 1,
            );
          }
        }
        return ApiResponse.error('Authentication failed');
      case 403:
        return ApiResponse.error('Access forbidden');
      case 404:
        return ApiResponse.error('Resource not found');
      case 422:
        return ApiResponse.error(
            'Validation failed: ${_parseError(response.body)}');
      case 429:
        return ApiResponse.error('Rate limit exceeded');
      case 500:
        return ApiResponse.error('Internal server error');
      default:
        return ApiResponse.error(
            'Request failed with status: ${response.statusCode}');
    }
  }

  // Parse response body
  T? _parseResponse<T>(String body) {
    try {
      if (T == String) return body as T;
      if (T == Map<String, dynamic>) return jsonDecode(body) as T;
      if (T == List<Map<String, dynamic>>) {
        return (jsonDecode(body) as List).cast<Map<String, dynamic>>() as T;
      }
      return jsonDecode(body) as T;
    } catch (e) {
      Logger.error('Error parsing response: $e');
      return null;
    }
  }

  // Parse error message
  String _parseError(String body) {
    try {
      final error = jsonDecode(body);
      return error['message'] ?? error['error'] ?? 'Unknown error';
    } catch (e) {
      return body;
    }
  }

  // Build URI with query parameters
  Uri _buildUri(String endpoint, Map<String, dynamic>? queryParams) {
    final uri = Uri.parse('$_baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(
          queryParameters:
              queryParams.map((key, value) => MapEntry(key, value.toString())));
    }
    return uri;
  }

  // Check internet connectivity
  Future<bool> _isConnected() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult.isNotEmpty &&
          !connectivityResult.contains(ConnectivityResult.none);
    } catch (e) {
      return false;
    }
  }

  // Refresh authentication token
  Future<ApiResponse<Map<String, dynamic>>> _refreshAuthToken() async {
    if (_refreshToken == null) {
      return ApiResponse.error('No refresh token available');
    }

    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refreshToken': _refreshToken}),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _authToken = data['accessToken'];
        _refreshToken = data['refreshToken'];
        _startTokenRefreshTimer();
        return ApiResponse.success(data);
      } else {
        return ApiResponse.error('Token refresh failed');
      }
    } catch (e) {
      Logger.error('Error refreshing token: $e');
      return ApiResponse.error('Token refresh failed: $e');
    }
  }

  // Start token refresh timer
  void _startTokenRefreshTimer() {
    _tokenRefreshTimer?.cancel();
    _tokenRefreshTimer = Timer.periodic(const Duration(minutes: 50), (timer) {
      _refreshAuthToken();
    });
  }

  // Specific API methods
  Future<ApiResponse<Map<String, dynamic>>> login(
      String email, String password) async {
    return request<Map<String, dynamic>>(
      endpoint: '/auth/login',
      method: HttpMethod.post,
      body: {'email': email, 'password': password},
      requiresAuth: false,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> register(
      Map<String, dynamic> userData) async {
    return request<Map<String, dynamic>>(
      endpoint: '/auth/register',
      method: HttpMethod.post,
      body: userData,
      requiresAuth: false,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getUserProfile() async {
    return request<Map<String, dynamic>>(
      endpoint: '/user/profile',
      method: HttpMethod.get,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateUserProfile(
      Map<String, dynamic> userData) async {
    return request<Map<String, dynamic>>(
      endpoint: '/user/profile',
      method: HttpMethod.put,
      body: userData,
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getStudySessions({
    int? page,
    int? limit,
    String? subject,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = <String, dynamic>{
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (subject != null) 'subject': subject,
      if (startDate != null) 'startDate': startDate.toIso8601String(),
      if (endDate != null) 'endDate': endDate.toIso8601String(),
    };

    return request<List<Map<String, dynamic>>>(
      endpoint: '/study/sessions',
      method: HttpMethod.get,
      queryParams: queryParams,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createStudySession(
      Map<String, dynamic> sessionData) async {
    return request<Map<String, dynamic>>(
      endpoint: '/study/sessions',
      method: HttpMethod.post,
      body: sessionData,
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getFlashcardDecks({
    int? page,
    int? limit,
    String? subject,
    bool? isPublic,
  }) async {
    final queryParams = <String, dynamic>{
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (subject != null) 'subject': subject,
      if (isPublic != null) 'isPublic': isPublic,
    };

    return request<List<Map<String, dynamic>>>(
      endpoint: '/flashcards/decks',
      method: HttpMethod.get,
      queryParams: queryParams,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createFlashcardDeck(
      Map<String, dynamic> deckData) async {
    return request<Map<String, dynamic>>(
      endpoint: '/flashcards/decks',
      method: HttpMethod.post,
      body: deckData,
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getBattles({
    int? page,
    int? limit,
    String? status,
    String? subject,
  }) async {
    final queryParams = <String, dynamic>{
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (status != null) 'status': status,
      if (subject != null) 'subject': subject,
    };

    return request<List<Map<String, dynamic>>>(
      endpoint: '/battles',
      method: HttpMethod.get,
      queryParams: queryParams,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createBattle(
      Map<String, dynamic> battleData) async {
    return request<Map<String, dynamic>>(
      endpoint: '/battles',
      method: HttpMethod.post,
      body: battleData,
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getGroups({
    int? page,
    int? limit,
    String? subject,
    String? type,
  }) async {
    final queryParams = <String, dynamic>{
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (subject != null) 'subject': subject,
      if (type != null) 'type': type,
    };

    return request<List<Map<String, dynamic>>>(
      endpoint: '/groups',
      method: HttpMethod.get,
      queryParams: queryParams,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createGroup(
      Map<String, dynamic> groupData) async {
    return request<Map<String, dynamic>>(
      endpoint: '/groups',
      method: HttpMethod.post,
      body: groupData,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> uploadFile(
      File file, String endpoint) async {
    try {
      final request =
          http.MultipartRequest('POST', Uri.parse('$_baseUrl$endpoint'));
      request.headers['Authorization'] = 'Bearer $_authToken';
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return ApiResponse.success(jsonDecode(response.body));
      } else {
        return ApiResponse.error('File upload failed: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error uploading file: $e');
      return ApiResponse.error('File upload failed: $e');
    }
  }

  // Dispose resources
  void dispose() {
    _client.close();
    _tokenRefreshTimer?.cancel();
  }
}

// Supporting classes
class ApiResponse<T> {
  ApiResponse._({
    required this.isSuccess,
    this.data,
    this.error,
    this.statusCode,
  });

  factory ApiResponse.success(T? data, [int? statusCode]) {
    return ApiResponse._(
      isSuccess: true,
      data: data,
      statusCode: statusCode,
    );
  }

  factory ApiResponse.error(String error, [int? statusCode]) {
    return ApiResponse._(
      isSuccess: false,
      error: error,
      statusCode: statusCode,
    );
  }
  final bool isSuccess;
  final T? data;
  final String? error;
  final int? statusCode;
}

enum HttpMethod {
  get,
  post,
  put,
  patch,
  delete,
}

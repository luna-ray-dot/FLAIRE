import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Client for Firebase Functions Express API browse endpoints.
///
/// Backend path (prod): https://<region>-<project>.cloudfunctions.net/api/browse/...
/// Emulator path: http://127.0.0.1:5001/<project>/<region>/api/browse/...
class BrowseBackendService {
  BrowseBackendService({FirebaseAuth? auth, http.Client? client})
      : _auth = auth ?? FirebaseAuth.instance,
        _client = client ?? http.Client();

  final FirebaseAuth _auth;
  final http.Client _client;

  // Lightweight in-memory caches (per app run).
  static final Map<String, BrowseAnswerResponse> _answerCache =
      <String, BrowseAnswerResponse>{};
  static final Map<String, BrowseFetchResponse> _fetchCache =
      <String, BrowseFetchResponse>{};

  // If you already use Functions emulator in dev, you can set this via --dart-define.
  static String get functionsRegion =>
      const String.fromEnvironment('FIREBASE_FUNCTIONS_REGION',
          defaultValue: 'us-central1');

  static String get firebaseProjectId =>
      const String.fromEnvironment('FIREBASE_PROJECT_ID',
          defaultValue: 'maxx-a1e63');

  static String get functionsBaseUrl {
    final override = const String.fromEnvironment('FUNCTIONS_API_BASE_URL');
    if (override.isNotEmpty) return override;

    // Default to deployed HTTPS endpoint.
    return 'https://$functionsRegion-$firebaseProjectId.cloudfunctions.net/api';
  }

  Future<Map<String, String>> _authHeaders() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw BrowseBackendException('Please sign in to use web browsing.');
    }

    final token = await user.getIdToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<BrowseAnswerResponse> answer({
    required String query,
    int maxSources = 5,
    int maxCharsPerSource = 10000,
  }) async {
    final cacheKey = '$query|$maxSources|$maxCharsPerSource';
    final cached = _answerCache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse('$functionsBaseUrl/browse/answer');
    final headers = await _authHeaders();

    final res = await _client.post(
      uri,
      headers: headers,
      body: jsonEncode({
        'query': query,
        'maxSources': maxSources,
        'maxCharsPerSource': maxCharsPerSource,
      }),
    );

    if (res.statusCode == 401) {
      throw BrowseBackendException(
          'Authentication required. Please sign in again.');
    }

    if (res.statusCode == 429) {
      int? resetAt;
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          final v = decoded['resetAt'];
          if (v is num) resetAt = v.toInt();
        }
      } catch (_) {
        // ignore
      }
      throw BrowseBackendRateLimitException(
        'Rate limit exceeded. Please try again in a moment.',
        resetAt: resetAt,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw BrowseBackendException('Browse service error (${res.statusCode}).');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final parsed = BrowseAnswerResponse.fromJson(json);
    _answerCache[cacheKey] = parsed;
    return parsed;
  }

  Future<BrowseFetchResponse> fetch({
    required String url,
    int maxChars = 12000,
  }) async {
    final cacheKey = '$url|$maxChars';
    final cached = _fetchCache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse('$functionsBaseUrl/browse/fetch');
    final headers = await _authHeaders();

    final res = await _client.post(
      uri,
      headers: headers,
      body: jsonEncode({'url': url, 'maxChars': maxChars}),
    );

    if (res.statusCode == 401) {
      throw BrowseBackendException(
          'Authentication required. Please sign in again.');
    }

    if (res.statusCode == 429) {
      int? resetAt;
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          final v = decoded['resetAt'];
          if (v is num) resetAt = v.toInt();
        }
      } catch (_) {
        // ignore
      }
      throw BrowseBackendRateLimitException(
        'Rate limit exceeded. Please try again in a moment.',
        resetAt: resetAt,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw BrowseBackendException('Browse service error (${res.statusCode}).');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final parsed = BrowseFetchResponse.fromJson(json);
    _fetchCache[cacheKey] = parsed;
    return parsed;
  }

  void dispose() {
    _client.close();
  }
}

class BrowseBackendException implements Exception {
  BrowseBackendException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BrowseBackendRateLimitException extends BrowseBackendException {
  BrowseBackendRateLimitException(super.message, {this.resetAt});

  /// Epoch millis when the rate limit window resets (if provided by backend).
  final int? resetAt;
}

class BrowseAnswerResponse {
  BrowseAnswerResponse({required this.answer, required this.sources});

  final String answer;
  final List<BrowseSource> sources;

  factory BrowseAnswerResponse.fromJson(Map<String, dynamic> json) {
    final sourcesJson =
        (json['sources'] as List<dynamic>? ?? const <dynamic>[]);
    return BrowseAnswerResponse(
      answer: (json['answer'] as String?) ?? '',
      sources: sourcesJson
          .map((e) => BrowseSource.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BrowseSource {
  BrowseSource({required this.id, required this.url, this.title, this.excerpt});

  final int id;
  final String url;
  final String? title;
  final String? excerpt;

  factory BrowseSource.fromJson(Map<String, dynamic> json) {
    return BrowseSource(
      id: (json['id'] as num?)?.toInt() ?? 0,
      url: (json['url'] as String?) ?? '',
      title: json['title'] as String?,
      excerpt: json['excerpt'] as String?,
    );
  }
}

class BrowseFetchResponse {
  BrowseFetchResponse({
    required this.url,
    this.title,
    required this.text,
    this.excerpt,
  });

  final String url;
  final String? title;
  final String text;
  final String? excerpt;

  factory BrowseFetchResponse.fromJson(Map<String, dynamic> json) {
    return BrowseFetchResponse(
      url: (json['url'] as String?) ?? '',
      title: json['title'] as String?,
      text: (json['text'] as String?) ?? '',
      excerpt: json['excerpt'] as String?,
    );
  }
}

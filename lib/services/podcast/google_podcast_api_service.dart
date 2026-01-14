/// Google Podcast API Service (NotebookLM-style)
///
/// This service integrates with Google's Discovery Engine Podcast API
/// to generate AI-powered podcasts from documents, similar to NotebookLM.
///
/// API Documentation: https://cloud.google.com/generative-ai-app-builder/docs/podcast-api
///
/// Key Features:
/// - Automatic script generation and voice synthesis
/// - Support for multiple input formats (text, PDF, HTML, etc.)
/// - Two podcast lengths: SHORT (~4-5 min) and STANDARD (~10 min)
/// - Focus prompt for guiding content direction
///
/// Requirements:
/// - Google Cloud Project with Discovery Engine API enabled
/// - Service account with appropriate permissions
/// - Access granted by Google (currently limited availability)
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:path/path.dart' as path;

/// Podcast generation length options
enum GooglePodcastLength {
  /// Short podcast: approximately 4-5 minutes
  short,

  /// Standard podcast: approximately 10 minutes
  standard,
}

/// Status of podcast generation operation
enum GooglePodcastOperationStatus {
  /// Operation is still in progress
  pending,

  /// Operation completed successfully
  completed,

  /// Operation failed
  failed,

  /// Unknown status
  unknown,
}

/// Represents a source document for podcast generation
class PodcastSourceContent {
  /// Raw text content
  final String? rawText;

  /// Raw bytes content (for binary files like PDF)
  final Uint8List? rawBytes;

  /// MIME type of the raw bytes content
  final String? mimeType;

  /// Create from raw text
  PodcastSourceContent.fromText(this.rawText)
      : rawBytes = null,
        mimeType = null;

  /// Create from raw bytes with MIME type
  PodcastSourceContent.fromBytes(this.rawBytes, this.mimeType) : rawText = null;

  /// Create from a file
  static Future<PodcastSourceContent> fromFile(File file) async {
    final bytes = await file.readAsBytes();
    final mimeType = _getMimeType(file.path);
    return PodcastSourceContent.fromBytes(bytes, mimeType);
  }

  /// Get MIME type from file extension
  static String _getMimeType(String filePath) {
    final ext = path.extension(filePath).toLowerCase();
    switch (ext) {
      case '.pdf':
        return 'application/pdf';
      case '.html':
      case '.htm':
        return 'text/html';
      case '.txt':
        return 'text/plain';
      case '.md':
        return 'text/markdown';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case '.ppt':
        return 'application/vnd.ms-powerpoint';
      case '.pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      default:
        return 'application/octet-stream';
    }
  }

  /// Convert to API request format
  Map<String, dynamic> toJson() {
    if (rawText != null) {
      return {'rawText': rawText};
    } else if (rawBytes != null && mimeType != null) {
      return {
        'rawBytes': {
          'bytes': base64Encode(rawBytes!),
          'mimeType': mimeType,
        }
      };
    }
    throw StateError(
        'PodcastSourceContent must have either rawText or rawBytes');
  }
}

/// Result of a podcast generation request
class GooglePodcastGenerationResult {
  /// The podcast resource name (ID)
  final String podcastName;

  /// The operation name for polling status
  final String operationName;

  /// Current status
  final GooglePodcastOperationStatus status;

  /// Audio URL (available when completed)
  final String? audioUrl;

  /// Transcript URL (available when completed)
  final String? transcriptUrl;

  /// Error message if failed
  final String? errorMessage;

  /// Generation progress (0.0 - 1.0)
  final double progress;

  GooglePodcastGenerationResult({
    required this.podcastName,
    required this.operationName,
    required this.status,
    this.audioUrl,
    this.transcriptUrl,
    this.errorMessage,
    this.progress = 0.0,
  });

  /// Check if generation is complete
  bool get isComplete => status == GooglePodcastOperationStatus.completed;

  /// Check if generation failed
  bool get isFailed => status == GooglePodcastOperationStatus.failed;

  /// Check if generation is still pending
  bool get isPending => status == GooglePodcastOperationStatus.pending;

  @override
  String toString() {
    return 'GooglePodcastGenerationResult('
        'podcastName: $podcastName, '
        'status: $status, '
        'progress: ${(progress * 100).toStringAsFixed(1)}%'
        ')';
  }
}

/// Service for interacting with Google's Podcast API
class GooglePodcastApiService {
  /// Base URL for the Discovery Engine API
  static const String _baseUrl = 'https://discoveryengine.googleapis.com';

  /// API version
  static const String _apiVersion = 'v1';

  /// Google Cloud Project ID
  final String _projectId;

  /// OAuth2 access token or API key
  String? _accessToken;

  /// Service account credentials (JSON) - used during authentication
  // ignore: unused_field
  Map<String, dynamic>? _serviceAccountCredentials;

  /// HTTP client for making requests
  final http.Client _httpClient;

  /// Whether the service is initialized
  bool _isInitialized = false;

  /// Singleton instance
  static GooglePodcastApiService? _instance;

  /// Get singleton instance
  static GooglePodcastApiService get instance {
    _instance ??= GooglePodcastApiService._internal();
    return _instance!;
  }

  /// Internal constructor
  GooglePodcastApiService._internal()
      : _projectId = dotenv.env['GOOGLE_CLOUD_PROJECT_ID'] ?? '',
        _httpClient = http.Client();

  /// Constructor for testing
  @visibleForTesting
  GooglePodcastApiService.forTesting({
    required String projectId,
    required http.Client httpClient,
  })  : _projectId = projectId,
        _httpClient = httpClient;

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Check for required configuration
    if (_projectId.isEmpty) {
      throw PodcastApiException(
        'GOOGLE_CLOUD_PROJECT_ID is not configured',
        code: 'MISSING_PROJECT_ID',
      );
    }

    // Try to get access token
    await _refreshAccessToken();

    _isInitialized = true;
    debugPrint(
        '✅ GooglePodcastApiService initialized for project: $_projectId');
  }

  /// Refresh the OAuth2 access token
  Future<void> _refreshAccessToken() async {
    // Option 1: Use provided access token from environment
    final envToken = dotenv.env['GOOGLE_CLOUD_ACCESS_TOKEN'];
    if (envToken != null && envToken.isNotEmpty) {
      _accessToken = envToken;
      return;
    }

    // Option 2: Use service account credentials
    final serviceAccountPath = dotenv.env['GOOGLE_CLOUD_SERVICE_ACCOUNT_JSON'];
    if (serviceAccountPath != null && serviceAccountPath.isNotEmpty) {
      await _authenticateWithServiceAccount(serviceAccountPath);
      return;
    }

    // Option 3: Use API key (limited functionality)
    final apiKey = dotenv.env['GOOGLE_CLOUD_API_KEY'];
    if (apiKey != null && apiKey.isNotEmpty) {
      // API key is used differently, set a flag
      _accessToken = 'API_KEY:$apiKey';
      return;
    }

    throw PodcastApiException(
      'No Google Cloud authentication configured. Please set one of: '
      'GOOGLE_CLOUD_ACCESS_TOKEN, GOOGLE_CLOUD_SERVICE_ACCOUNT_JSON, or GOOGLE_CLOUD_API_KEY',
      code: 'MISSING_CREDENTIALS',
    );
  }

  /// Authenticate using service account credentials
  Future<void> _authenticateWithServiceAccount(String credentialsPath) async {
    try {
      final file = File(credentialsPath);
      if (!await file.exists()) {
        throw PodcastApiException(
          'Service account file not found: $credentialsPath',
          code: 'CREDENTIALS_NOT_FOUND',
        );
      }

      final jsonStr = await file.readAsString();
      _serviceAccountCredentials = json.decode(jsonStr) as Map<String, dynamic>;

      // Get access token using service account
      // This would typically use google_sign_in or googleapis_auth package
      // For now, we'll require the access token to be provided separately
      debugPrint(
          '⚠️ Service account loaded. Access token must be obtained separately.');

      // In production, you would use:
      // final credentials = ServiceAccountCredentials.fromJson(_serviceAccountCredentials!);
      // final client = await clientViaServiceAccount(credentials, _scopes);
      // _accessToken = client.credentials.accessToken.data;
    } catch (e) {
      throw PodcastApiException(
        'Failed to load service account credentials: $e',
        code: 'CREDENTIALS_ERROR',
      );
    }
  }

  /// Get authorization headers
  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (_accessToken != null) {
      if (_accessToken!.startsWith('API_KEY:')) {
        // Don't add Authorization header for API key
      } else {
        headers['Authorization'] = 'Bearer $_accessToken';
      }
    }

    return headers;
  }

  /// Build the base URL for podcast operations
  String get _podcastBaseUrl =>
      '$_baseUrl/$_apiVersion/projects/$_projectId/locations/global/podcasts';

  /// Check if the service is available
  Future<bool> isAvailable() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      return _projectId.isNotEmpty && _accessToken != null;
    } catch (e) {
      debugPrint('❌ GooglePodcastApiService not available: $e');
      return false;
    }
  }

  /// Generate a podcast from source content
  ///
  /// [sources] - List of source documents (text, PDF, HTML, etc.)
  /// [length] - Podcast length (SHORT: ~4-5 min, STANDARD: ~10 min)
  /// [focusPrompt] - Optional guidance for content direction
  /// [title] - Optional title for the podcast
  ///
  /// Returns a [GooglePodcastGenerationResult] with operation details
  Future<GooglePodcastGenerationResult> generatePodcast({
    required List<PodcastSourceContent> sources,
    GooglePodcastLength length = GooglePodcastLength.standard,
    String? focusPrompt,
    String? title,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (sources.isEmpty) {
      throw PodcastApiException(
        'At least one source document is required',
        code: 'MISSING_SOURCES',
      );
    }

    if (sources.length > 20) {
      throw PodcastApiException(
        'Maximum 20 source documents allowed',
        code: 'TOO_MANY_SOURCES',
      );
    }

    // Build request body
    final requestBody = <String, dynamic>{
      'sourceContents': sources.map((s) => s.toJson()).toList(),
      'generationSpec': {
        'length': length == GooglePodcastLength.short ? 'SHORT' : 'STANDARD',
      },
    };

    // Add optional focus prompt
    if (focusPrompt != null && focusPrompt.isNotEmpty) {
      requestBody['generationSpec']['focusPrompt'] = focusPrompt;
    }

    // Add optional title
    if (title != null && title.isNotEmpty) {
      requestBody['displayName'] = title;
    }

    debugPrint('🎙️ Starting podcast generation...');
    debugPrint('   Sources: ${sources.length}');
    debugPrint('   Length: ${length.name}');
    if (focusPrompt != null) {
      debugPrint('   Focus: $focusPrompt');
    }

    try {
      final response = await _httpClient.post(
        Uri.parse(_podcastBaseUrl),
        headers: _headers,
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body) as Map<String, dynamic>;

        // Extract operation details from response
        final operationName = responseData['name'] as String? ?? '';
        final podcastName = _extractPodcastName(operationName);

        return GooglePodcastGenerationResult(
          podcastName: podcastName,
          operationName: operationName,
          status: GooglePodcastOperationStatus.pending,
          progress: 0.0,
        );
      } else {
        final errorBody = json.decode(response.body) as Map<String, dynamic>;
        final errorMessage = errorBody['error']?['message'] as String? ??
            'Unknown error occurred';

        throw PodcastApiException(
          errorMessage,
          code: 'API_ERROR',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is PodcastApiException) rethrow;
      throw PodcastApiException(
        'Failed to generate podcast: $e',
        code: 'NETWORK_ERROR',
      );
    }
  }

  /// Poll the status of a podcast generation operation
  ///
  /// [operationName] - The operation name returned from generatePodcast
  ///
  /// Returns updated [GooglePodcastGenerationResult] with current status
  Future<GooglePodcastGenerationResult> checkGenerationStatus(
    String operationName,
  ) async {
    if (!_isInitialized) {
      await initialize();
    }

    final podcastName = _extractPodcastName(operationName);
    final operationId = _extractOperationId(operationName);

    final url = '$_podcastBaseUrl/$podcastName/operations/$operationId';

    try {
      final response = await _httpClient.get(
        Uri.parse(url),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body) as Map<String, dynamic>;

        final done = responseData['done'] as bool? ?? false;
        final metadata =
            responseData['metadata'] as Map<String, dynamic>? ?? {};
        final progressPercent = metadata['progressPercent'] as int? ?? 0;

        if (done) {
          // Check for error
          if (responseData.containsKey('error')) {
            final error = responseData['error'] as Map<String, dynamic>;
            return GooglePodcastGenerationResult(
              podcastName: podcastName,
              operationName: operationName,
              status: GooglePodcastOperationStatus.failed,
              errorMessage: error['message'] as String? ?? 'Generation failed',
              progress: progressPercent / 100.0,
            );
          }

          // Get the podcast details
          final podcast = await getPodcast(podcastName);
          return podcast;
        } else {
          return GooglePodcastGenerationResult(
            podcastName: podcastName,
            operationName: operationName,
            status: GooglePodcastOperationStatus.pending,
            progress: progressPercent / 100.0,
          );
        }
      } else {
        throw PodcastApiException(
          'Failed to check status: ${response.statusCode}',
          code: 'STATUS_CHECK_FAILED',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is PodcastApiException) rethrow;
      throw PodcastApiException(
        'Failed to check generation status: $e',
        code: 'NETWORK_ERROR',
      );
    }
  }

  /// Get details of a completed podcast
  ///
  /// [podcastName] - The podcast resource name
  Future<GooglePodcastGenerationResult> getPodcast(String podcastName) async {
    if (!_isInitialized) {
      await initialize();
    }

    final url = '$_podcastBaseUrl/$podcastName';

    try {
      final response = await _httpClient.get(
        Uri.parse(url),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body) as Map<String, dynamic>;

        // Extract audio and transcript URLs
        final audioUri = responseData['audio']?['uri'] as String?;
        final transcriptUri = responseData['transcript']?['uri'] as String?;
        final state = responseData['state'] as String? ?? 'STATE_UNSPECIFIED';

        GooglePodcastOperationStatus status;
        switch (state) {
          case 'ACTIVE':
            status = GooglePodcastOperationStatus.completed;
            break;
          case 'CREATING':
            status = GooglePodcastOperationStatus.pending;
            break;
          default:
            status = GooglePodcastOperationStatus.unknown;
        }

        return GooglePodcastGenerationResult(
          podcastName: podcastName,
          operationName: '',
          status: status,
          audioUrl: audioUri,
          transcriptUrl: transcriptUri,
          progress:
              status == GooglePodcastOperationStatus.completed ? 1.0 : 0.5,
        );
      } else {
        throw PodcastApiException(
          'Failed to get podcast: ${response.statusCode}',
          code: 'GET_PODCAST_FAILED',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is PodcastApiException) rethrow;
      throw PodcastApiException(
        'Failed to get podcast details: $e',
        code: 'NETWORK_ERROR',
      );
    }
  }

  /// Delete a podcast
  ///
  /// [podcastName] - The podcast resource name to delete
  Future<void> deletePodcast(String podcastName) async {
    if (!_isInitialized) {
      await initialize();
    }

    final url = '$_podcastBaseUrl/$podcastName';

    try {
      final response = await _httpClient.delete(
        Uri.parse(url),
        headers: _headers,
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw PodcastApiException(
          'Failed to delete podcast: ${response.statusCode}',
          code: 'DELETE_FAILED',
          statusCode: response.statusCode,
        );
      }

      debugPrint('🗑️ Podcast deleted: $podcastName');
    } catch (e) {
      if (e is PodcastApiException) rethrow;
      throw PodcastApiException(
        'Failed to delete podcast: $e',
        code: 'NETWORK_ERROR',
      );
    }
  }

  /// Download the podcast audio to a local file
  ///
  /// [audioUrl] - The audio URL from the podcast result
  /// [destinationPath] - Local file path to save the audio
  Future<File> downloadAudio(String audioUrl, String destinationPath) async {
    try {
      final response = await _httpClient.get(
        Uri.parse(audioUrl),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final file = File(destinationPath);
        await file.writeAsBytes(response.bodyBytes);
        debugPrint('✅ Audio downloaded to: $destinationPath');
        return file;
      } else {
        throw PodcastApiException(
          'Failed to download audio: ${response.statusCode}',
          code: 'DOWNLOAD_FAILED',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is PodcastApiException) rethrow;
      throw PodcastApiException(
        'Failed to download audio: $e',
        code: 'NETWORK_ERROR',
      );
    }
  }

  /// Download the podcast transcript
  ///
  /// [transcriptUrl] - The transcript URL from the podcast result
  Future<String> downloadTranscript(String transcriptUrl) async {
    try {
      final response = await _httpClient.get(
        Uri.parse(transcriptUrl),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return response.body;
      } else {
        throw PodcastApiException(
          'Failed to download transcript: ${response.statusCode}',
          code: 'DOWNLOAD_FAILED',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is PodcastApiException) rethrow;
      throw PodcastApiException(
        'Failed to download transcript: $e',
        code: 'NETWORK_ERROR',
      );
    }
  }

  /// Generate a podcast and wait for completion
  ///
  /// This is a convenience method that combines generatePodcast and
  /// polls for status until completion.
  ///
  /// [sources] - List of source documents
  /// [length] - Podcast length
  /// [focusPrompt] - Optional guidance for content
  /// [title] - Optional title
  /// [onProgress] - Callback for progress updates
  /// [pollInterval] - Interval between status checks (default: 5 seconds)
  /// [timeout] - Maximum time to wait (default: 30 minutes)
  Future<GooglePodcastGenerationResult> generatePodcastAndWait({
    required List<PodcastSourceContent> sources,
    GooglePodcastLength length = GooglePodcastLength.standard,
    String? focusPrompt,
    String? title,
    void Function(double progress)? onProgress,
    Duration pollInterval = const Duration(seconds: 5),
    Duration timeout = const Duration(minutes: 30),
  }) async {
    // Start generation
    var result = await generatePodcast(
      sources: sources,
      length: length,
      focusPrompt: focusPrompt,
      title: title,
    );

    onProgress?.call(result.progress);

    final startTime = DateTime.now();

    // Poll until complete or timeout
    while (result.isPending) {
      // Check timeout
      if (DateTime.now().difference(startTime) > timeout) {
        throw PodcastApiException(
          'Podcast generation timed out after ${timeout.inMinutes} minutes',
          code: 'TIMEOUT',
        );
      }

      // Wait before polling
      await Future.delayed(pollInterval);

      // Check status
      result = await checkGenerationStatus(result.operationName);
      onProgress?.call(result.progress);

      debugPrint(
          '📊 Generation progress: ${(result.progress * 100).toStringAsFixed(1)}%');
    }

    if (result.isFailed) {
      throw PodcastApiException(
        result.errorMessage ?? 'Podcast generation failed',
        code: 'GENERATION_FAILED',
      );
    }

    return result;
  }

  /// Extract podcast name from operation name
  String _extractPodcastName(String operationName) {
    // Format: projects/{project}/locations/{location}/podcasts/{podcast}/operations/{operation}
    final parts = operationName.split('/');
    final podcastIndex = parts.indexOf('podcasts');
    if (podcastIndex != -1 && podcastIndex + 1 < parts.length) {
      return parts[podcastIndex + 1];
    }
    return operationName;
  }

  /// Extract operation ID from operation name
  String _extractOperationId(String operationName) {
    // Format: projects/{project}/locations/{location}/podcasts/{podcast}/operations/{operation}
    final parts = operationName.split('/');
    final operationsIndex = parts.indexOf('operations');
    if (operationsIndex != -1 && operationsIndex + 1 < parts.length) {
      return parts[operationsIndex + 1];
    }
    return operationName;
  }

  /// Dispose resources
  void dispose() {
    _httpClient.close();
    _instance = null;
    _isInitialized = false;
  }
}

/// Exception thrown by the Podcast API service
class PodcastApiException implements Exception {
  /// Error message
  final String message;

  /// Error code
  final String code;

  /// HTTP status code (if applicable)
  final int? statusCode;

  PodcastApiException(
    this.message, {
    required this.code,
    this.statusCode,
  });

  @override
  String toString() => 'PodcastApiException($code): $message';
}

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration for the Flaire app
/// This class handles environment-specific settings and secure configuration
class EnvironmentConfig {
  static const String _defaultApiBaseUrl = 'https://api.flaire.com/v1';
  static const String _defaultWebsocketUrl = 'wss://api.flaire.com/v1/ws';

  // Environment detection
  static bool get isDevelopment => kDebugMode;
  static bool get isProduction => kReleaseMode;
  static bool get isTesting =>
      kDebugMode && const bool.fromEnvironment('TESTING');

  // API Configuration
  static String get apiBaseUrl {
    if (isTesting) {
      return const String.fromEnvironment('API_BASE_URL',
          defaultValue: 'http://localhost:3000');
    }
    return const String.fromEnvironment('API_BASE_URL',
        defaultValue: _defaultApiBaseUrl);
  }

  static String get websocketUrl {
    if (isTesting) {
      return const String.fromEnvironment('WEBSOCKET_URL',
          defaultValue: 'ws://localhost:3000');
    }
    return const String.fromEnvironment('WEBSOCKET_URL',
        defaultValue: _defaultWebsocketUrl);
  }

  // Firebase Configuration - These should be set via environment variables
  static String get firebaseProjectId {
    final projectId = const String.fromEnvironment('FIREBASE_PROJECT_ID');
    if (projectId.isNotEmpty) return projectId;
    final de = dotenv.env['FIREBASE_PROJECT_ID'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('FIREBASE_PROJECT_ID environment variable is required');
  }

  static String get firebaseApiKey {
    final apiKey = const String.fromEnvironment('FIREBASE_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['FIREBASE_API_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('FIREBASE_API_KEY environment variable is required');
  }

  static String get firebaseAuthDomain {
    final authDomain = const String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
    if (authDomain.isNotEmpty) return authDomain;
    final de = dotenv.env['FIREBASE_AUTH_DOMAIN'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('FIREBASE_AUTH_DOMAIN environment variable is required');
  }

  static String get firebaseStorageBucket {
    final storageBucket =
        const String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
    if (storageBucket.isNotEmpty) return storageBucket;
    final de = dotenv.env['FIREBASE_STORAGE_BUCKET'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('FIREBASE_STORAGE_BUCKET environment variable is required');
  }

  // OpenAI Configuration
  static String get openAIApiKey {
    final apiKey = const String.fromEnvironment('OPENAI_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['OPENAI_API_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    if (isDevelopment) {
      debugPrint(
          '⚠️ Warning: OPENAI_API_KEY not set. AI features will be limited.');
      return '';
    }
    throw Exception('OPENAI_API_KEY environment variable is required');
  }

  // OpenAI Models Configuration
  static String get openAIGPT4Model =>
      dotenv.env['OPENAI_GPT4_MODEL'] ?? 'gpt-4o';

  static String get openAIGPT4MiniModel =>
      dotenv.env['OPENAI_GPT4_MINI_MODEL'] ?? 'gpt-4o-mini';

  static String get openAIGPT35Model =>
      dotenv.env['OPENAI_GPT35_MODEL'] ?? 'gpt-3.5-turbo';

  static String get openAIVisionModel =>
      dotenv.env['OPENAI_VISION_MODEL'] ?? 'gpt-4o';

  static int get openAIVisionMaxTokens =>
      int.tryParse(dotenv.env['OPENAI_VISION_MAX_TOKENS'] ?? '') ?? 800;

  static String get openAITTSModel => dotenv.env['OPENAI_TTS_MODEL'] ?? 'tts-1';

  static String get openAITTSVoice => dotenv.env['OPENAI_TTS_VOICE'] ?? 'nova';

  static String get openAIWhisperModel =>
      dotenv.env['OPENAI_WHISPER_MODEL'] ?? 'whisper-1';

  static String get openAIEmbeddingModel =>
      dotenv.env['OPENAI_EMBEDDING_MODEL'] ?? 'text-embedding-3-small';

  // ElevenLabs Configuration for ultra-realistic voice synthesis
  static String get elevenLabsApiKey {
    final apiKey = const String.fromEnvironment('ELEVENLABS_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['ELEVENLABS_API_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    if (isDevelopment) {
      debugPrint(
          '⚠️ Warning: ELEVENLABS_API_KEY not set. Voice chat will use fallback TTS.');
      return '';
    }
    return '';
  }

  // AI Tutor Configuration
  static bool get aiTutorEnabled =>
      dotenv.env['AI_TUTOR_ENABLED']?.toLowerCase() == 'true';

  static String get aiTutorDefaultModel =>
      dotenv.env['AI_TUTOR_DEFAULT_MODEL'] ?? 'gpt-4o-mini';

  static String get aiTutorContextModel =>
      dotenv.env['AI_TUTOR_CONTEXT_MODEL'] ?? 'gpt-4o';

  static double get aiTutorTemperature =>
      double.tryParse(dotenv.env['AI_TUTOR_TEMPERATURE'] ?? '') ?? 0.7;

  static int get aiTutorMaxTokens =>
      int.tryParse(dotenv.env['AI_TUTOR_MAX_TOKENS'] ?? '') ?? 800;

  static String get aiTutorSystemPrompt =>
      dotenv.env['AI_TUTOR_SYSTEM_PROMPT'] ??
      'You are an expert AI tutor for the FLAIRE learning platform.';

  // Live Voice Chat Configuration
  static bool get liveChatEnabled =>
      dotenv.env['LIVE_CHAT_ENABLED']?.toLowerCase() == 'true';

  static bool get liveChatAutoSpeak =>
      dotenv.env['LIVE_CHAT_AUTO_SPEAK']?.toLowerCase() == 'true';

  static bool get liveChatAutoListen =>
      dotenv.env['LIVE_CHAT_AUTO_LISTEN']?.toLowerCase() == 'true';

  static String get liveChatVoiceModel =>
      dotenv.env['LIVE_CHAT_VOICE_MODEL'] ?? 'tts-1-hd';

  static String get liveChatVoiceType =>
      dotenv.env['LIVE_CHAT_VOICE_TYPE'] ?? 'nova';

  static double get liveChatSpeechRate =>
      double.tryParse(dotenv.env['LIVE_CHAT_SPEECH_RATE'] ?? '') ?? 1.0;

  // AI Cost Optimization
  static bool get aiEnableCaching =>
      dotenv.env['AI_ENABLE_CACHING']?.toLowerCase() == 'true';

  static int get aiCacheDuration =>
      int.tryParse(dotenv.env['AI_CACHE_DURATION'] ?? '') ?? 600;

  static int get aiMaxContextMessages =>
      int.tryParse(dotenv.env['AI_MAX_CONTEXT_MESSAGES'] ?? '') ?? 10;

  /// Gemini API Key (optional - multimodal AI capabilities)
  static String get geminiApiKey {
    final apiKey = const String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['GEMINI_API_KEY'] ?? '';
    return de;
  }

  // Gemini Live API Configuration (Native Audio)
  static String get geminiLiveApiWsUrl =>
      'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1alpha.GenerativeService.BidiGenerateContent';

  // Gemini 2.0 Flash Experimental - ONLY model that supports Live API (multimodal voice)
  // Note: gemini-2.5-flash does NOT support Live API WebSocket streaming
  static String get geminiLiveApiModel =>
      dotenv.env['GEMINI_LIVE_API_MODEL'] ?? 'models/gemini-2.0-flash-exp';

  static String get geminiLiveApiVoice =>
      dotenv.env['GEMINI_LIVE_API_VOICE'] ?? 'Kore';

  /// Google Cloud Project ID (optional - for Vertex AI image generation)
  static String get googleCloudProjectId {
    final projectId = const String.fromEnvironment('GOOGLE_CLOUD_PROJECT_ID');
    if (projectId.isNotEmpty) return projectId;
    final de = dotenv.env['GOOGLE_CLOUD_PROJECT_ID'] ?? '';
    return de; // Return empty string if not set, allowing fallback
  }

  static bool get useEphemeralTokens =>
      dotenv.env['USE_EPHEMERAL_TOKENS']?.toLowerCase() == 'true';

  static String get tokenRefreshEndpoint =>
      dotenv.env['TOKEN_REFRESH_ENDPOINT'] ??
      'https://us-central1-flaire-app.cloudfunctions.net/generateToken';

  static int get geminiAudioSampleRate =>
      int.tryParse(dotenv.env['GEMINI_AUDIO_SAMPLE_RATE'] ?? '') ?? 16000;

  /// Claude API Key (optional - creative/empathetic AI)
  static String get claudeApiKey {
    final apiKey = const String.fromEnvironment('CLAUDE_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['CLAUDE_API_KEY'] ?? '';
    return de;
  }

  /// PDF.co API Key (optional - PDF text extraction)
  static String? get pdfCoApiKey {
    final apiKey = const String.fromEnvironment('PDF_CO_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['PDF_CO_API_KEY'] ?? '';
    return de.isEmpty ? null : de;
  }

  /// CloudConvert API Key (optional - document conversion)
  static String? get cloudConvertApiKey {
    final apiKey = const String.fromEnvironment('CLOUDCONVERT_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['CLOUDCONVERT_API_KEY'] ?? '';
    return de.isEmpty ? null : de;
  }

  // Security Configuration
  static String get encryptionKey {
    final key = const String.fromEnvironment('ENCRYPTION_KEY');
    if (key.isNotEmpty) return key;
    final de = dotenv.env['ENCRYPTION_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('ENCRYPTION_KEY environment variable is required');
  }

  static String get jwtSecret {
    final secret = const String.fromEnvironment('JWT_SECRET');
    if (secret.isNotEmpty) return secret;
    final de = dotenv.env['JWT_SECRET'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('JWT_SECRET environment variable is required');
  }

  // Feature Flags
  static bool get analyticsEnabled =>
      const bool.fromEnvironment('ANALYTICS_ENABLED', defaultValue: true);
  static bool get crashlyticsEnabled =>
      const bool.fromEnvironment('CRASHLYTICS_ENABLED', defaultValue: true);
  static bool get enableLogging =>
      const bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);
  static bool get enableDebugLogging =>
      const bool.fromEnvironment('ENABLE_DEBUG_LOGGING', defaultValue: true);

  // Google Maps API Key
  static String get googleMapsApiKey {
    final apiKey = const String.fromEnvironment('GOOGLE_MAPS_API_KEY');
    if (apiKey.isNotEmpty) return apiKey;
    final de = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    // Return empty string if not set (optional service)
    return '';
  }

  // Payment Configuration - Stripe
  static String get stripePublishableKey {
    final key = const String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
    if (key.isNotEmpty) return key;
    final de = dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('STRIPE_PUBLISHABLE_KEY environment variable is required');
  }

  static String get stripeSecretKey {
    final key = const String.fromEnvironment('STRIPE_SECRET_KEY');
    if (key.isNotEmpty) return key;
    final de = dotenv.env['STRIPE_SECRET_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('STRIPE_SECRET_KEY environment variable is required');
  }

  static String get stripeWebhookSecret {
    final secret = const String.fromEnvironment('STRIPE_WEBHOOK_SECRET');
    if (secret.isNotEmpty) return secret;
    final de = dotenv.env['STRIPE_WEBHOOK_SECRET'] ?? '';
    return de; // Optional for client-side
  }

  // Payment Configuration - Flutterwave
  static String get flutterwavePublicKey {
    final key = const String.fromEnvironment('FLUTTERWAVE_PUBLIC_KEY');
    if (key.isNotEmpty) return key;
    final de = dotenv.env['FLUTTERWAVE_PUBLIC_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('FLUTTERWAVE_PUBLIC_KEY environment variable is required');
  }

  static String get flutterwaveSecretKey {
    final key = const String.fromEnvironment('FLUTTERWAVE_SECRET_KEY');
    if (key.isNotEmpty) return key;
    final de = dotenv.env['FLUTTERWAVE_SECRET_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception('FLUTTERWAVE_SECRET_KEY environment variable is required');
  }

  static String get flutterwaveEncryptionKey {
    final key = const String.fromEnvironment('FLUTTERWAVE_ENCRYPTION_KEY');
    if (key.isNotEmpty) return key;
    final de = dotenv.env['FLUTTERWAVE_ENCRYPTION_KEY'] ?? '';
    if (de.isNotEmpty) return de;
    throw Exception(
        'FLUTTERWAVE_ENCRYPTION_KEY environment variable is required');
  }

  // ============================================================================
  // ADMIN CONFIGURATION
  // ============================================================================

  /// Super admin emails (comma-separated list)
  static String get superAdminEmails {
    final emails = const String.fromEnvironment('SUPER_ADMIN_EMAILS');
    if (emails.isNotEmpty) return emails;
    return dotenv.env['SUPER_ADMIN_EMAILS'] ?? '';
  }

  /// Admin notification email for alerts
  static String get adminNotificationEmail {
    final email = const String.fromEnvironment('ADMIN_NOTIFICATION_EMAIL');
    if (email.isNotEmpty) return email;
    return dotenv.env['ADMIN_NOTIFICATION_EMAIL'] ?? '';
  }

  /// Admin session timeout in minutes
  static int get adminSessionTimeout {
    final timeout = const String.fromEnvironment('ADMIN_SESSION_TIMEOUT');
    if (timeout.isNotEmpty) return int.tryParse(timeout) ?? 30;
    return int.tryParse(dotenv.env['ADMIN_SESSION_TIMEOUT'] ?? '') ?? 30;
  }

  /// Max login attempts before lockout
  static int get adminMaxLoginAttempts {
    final attempts = const String.fromEnvironment('ADMIN_MAX_LOGIN_ATTEMPTS');
    if (attempts.isNotEmpty) return int.tryParse(attempts) ?? 5;
    return int.tryParse(dotenv.env['ADMIN_MAX_LOGIN_ATTEMPTS'] ?? '') ?? 5;
  }

  /// Lockout duration in minutes
  static int get adminLockoutDuration {
    final duration = const String.fromEnvironment('ADMIN_LOCKOUT_DURATION');
    if (duration.isNotEmpty) return int.tryParse(duration) ?? 15;
    return int.tryParse(dotenv.env['ADMIN_LOCKOUT_DURATION'] ?? '') ?? 15;
  }

  /// Audit log retention in days
  static int get adminAuditRetentionDays {
    final days = const String.fromEnvironment('ADMIN_AUDIT_RETENTION_DAYS');
    if (days.isNotEmpty) return int.tryParse(days) ?? 90;
    return int.tryParse(dotenv.env['ADMIN_AUDIT_RETENTION_DAYS'] ?? '') ?? 90;
  }

  /// Admin IP whitelist (comma-separated, empty = allow all)
  static String get adminIPWhitelist {
    final ips = const String.fromEnvironment('ADMIN_IP_WHITELIST');
    if (ips.isNotEmpty) return ips;
    return dotenv.env['ADMIN_IP_WHITELIST'] ?? '';
  }

  /// Whether 2FA is required for admin login
  static bool get adminRequire2FA {
    final require = const String.fromEnvironment('ADMIN_REQUIRE_2FA');
    if (require.isNotEmpty) return require.toLowerCase() == 'true';
    return dotenv.env['ADMIN_REQUIRE_2FA']?.toLowerCase() == 'true';
  }

  // Sentry Error Monitoring
  static String get sentryDsn {
    final dsn = const String.fromEnvironment('SENTRY_DSN');
    if (dsn.isNotEmpty) return dsn;
    final de = dotenv.env['SENTRY_DSN'] ?? '';
    if (de.isNotEmpty) return de;
    // Return empty string if not set (optional service)
    return '';
  }

  /// Check if Sentry is configured
  static bool get isSentryEnabled {
    return sentryDsn.isNotEmpty;
  }

  static bool get sendErrorsInDebug =>
      const bool.fromEnvironment('SEND_ERRORS_IN_DEBUG', defaultValue: false);

  // Rate Limiting
  static int get apiRateLimit =>
      const int.fromEnvironment('API_RATE_LIMIT', defaultValue: 100);
  static int get aiRateLimit =>
      const int.fromEnvironment('AI_RATE_LIMIT', defaultValue: 20);

  // Timeouts
  static Duration get apiTimeout => const Duration(seconds: 30);

  static Duration get aiTimeout => const Duration(seconds: 60);

  // File Upload Limits
  static int get maxFileSizeMB =>
      const int.fromEnvironment('MAX_FILE_SIZE_MB', defaultValue: 10);
  static List<String> get allowedFileTypes =>
      const ['pdf', 'docx', 'txt', 'png', 'jpg', 'jpeg'];

  // Validation
  static void validate() {
    try {
      // Validate only critical environment variables needed for app startup
      firebaseProjectId;
      firebaseApiKey;
      firebaseAuthDomain;
      firebaseStorageBucket;

      // Log warnings for optional services
      if (openAIApiKey.isEmpty && isDevelopment) {
        debugPrint(
            '⚠️ Warning: OPENAI_API_KEY not set. AI features will be limited.');
      }

      debugPrint('✅ Environment configuration validated successfully');
    } catch (e) {
      debugPrint('❌ Environment configuration validation failed: $e');
      rethrow;
    }
  }
}

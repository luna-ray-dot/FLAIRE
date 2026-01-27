import 'package:flutter_dotenv/flutter_dotenv.dart';

/// AI Configuration for FLAIRE
///
/// ⚠️ SECURITY WARNING ⚠️
/// API keys should NOT be stored in client-side code in production!
/// Use Firebase Cloud Functions (AIProxyService) to route all AI requests
/// through the secure backend. This file provides fallback configuration
/// for development only.
///
/// In production, set [useSecureProxy] = true and configure keys in Firebase Functions.
class AIConfig {
  // ============================================================================
  // SECURITY CONFIGURATION
  // ============================================================================

  /// When true, all AI requests are routed through Firebase Cloud Functions.
  /// This keeps API keys secure on the server. Recommended for production.
  static bool useSecureProxy = false; // Set to true for production

  /// Whether to allow direct API calls (development only).
  /// Set to false in production to prevent accidental key exposure.
  static bool allowDirectAPICalls = true; // Set to false for production

  // ============================================================================
  // PRIMARY AI CORE: Claude 3.5 Sonnet (Most Powerful Available)
  // ============================================================================
  // ============================================================================
  // VERTEX AI CONFIGURATION (Google Cloud)
  // ============================================================================

  /// Google Cloud Project ID for Vertex AI access
  static String get vertexProjectId {
    return const String.fromEnvironment('GOOGLE_CLOUD_PROJECT_ID').isNotEmpty
        ? const String.fromEnvironment('GOOGLE_CLOUD_PROJECT_ID')
        : dotenv.env['GOOGLE_CLOUD_PROJECT_ID'] ?? 'maxx-a1e63';
  }

  /// Google Cloud region for Vertex AI
  static const String vertexRegion = 'us-central1';

  /// Service Account credentials for Vertex AI authentication
  static String get vertexServiceAccountKey {
    if (!allowDirectAPICalls) return '';
    return const String.fromEnvironment('GOOGLE_SERVICE_ACCOUNT_KEY').isNotEmpty
        ? const String.fromEnvironment('GOOGLE_SERVICE_ACCOUNT_KEY')
        : dotenv.env['GOOGLE_SERVICE_ACCOUNT_KEY'] ?? '';
  }

  // ============================================================================
  // PRIMARY AI CORE: Claude 3.5 Sonnet via Vertex AI
  // ============================================================================

  /// Get Claude API key from environment (fallback to direct API)
  /// Note: In production, use Vertex AI for enterprise-grade access
  static String get claudeAPIKey {
    if (!allowDirectAPICalls) return '';
    return const String.fromEnvironment('CLAUDE_API_KEY').isNotEmpty
        ? const String.fromEnvironment('CLAUDE_API_KEY')
        : dotenv.env['CLAUDE_API_KEY'] ?? '';
  }

  // Claude Sonnet 4.5 - Latest and most powerful model (May 2025)
  // - 200K context window (massive input capacity)
  // - 8192 max output tokens (large output capacity)
  // - Superior reasoning and analysis
  // - Best for complex educational content generation
  // - Primary: Direct API (Vertex AI model name TBD)
  // NOTE: Verified available via API on January 24, 2026
  static const String claudeModel =
      'claude-sonnet-4-20250514'; // Claude Sonnet 4.5 (latest, tested working)
  static const String claudeVertexModel =
      'claude-sonnet-4@20250514'; // Vertex AI model name (if available)

  // Vertex AI endpoint URL
  static String get claudeVertexUrl =>
      'https://$vertexRegion-aiplatform.googleapis.com/v1/projects/$vertexProjectId/locations/$vertexRegion/publishers/anthropic/models/$claudeVertexModel:streamGenerateContent';

  // Direct API endpoint (fallback)
  static const String claudeBaseUrl = 'https://api.anthropic.com/v1';
  static const String claudeVersion = '2023-06-01'; // API version

  // Maximum token limits for Claude 3.5 Sonnet
  static const int maxInputTokens = 200000; // 200K context window
  static const int maxOutputTokens =
      8192; // 8K max output for Claude 3.5 Sonnet
  static const int defaultOutputTokens =
      4000; // Conservative default for compatibility
  static const int largeOutputTokens = 8192; // For complex generations

  // ============================================================================
  // MEDIA GENERATION: DALL-E 3 (Primary) + Gemini (Fallback)
  // ============================================================================

  // ============================================================================
  // PRIMARY: OpenAI DALL-E 3 - Image Generation
  // ============================================================================
  /// Get OpenAI API key from environment
  /// Note: In production, use AIProxyService.openaiChat() for secure API access
  static String get openAIKey {
    if (!allowDirectAPICalls) return '';
    return const String.fromEnvironment('OPENAI_API_KEY').isNotEmpty
        ? const String.fromEnvironment('OPENAI_API_KEY')
        : dotenv.env['OPENAI_API_KEY'] ?? '';
  }

  // Dynamic model selection - can be changed at runtime by IntelligentModelRouter
  static String _currentOpenAIModel = 'gpt-4o';

  static String get openAIModel => _currentOpenAIModel;

  /// Set OpenAI model dynamically (used by IntelligentModelRouter)
  static void setOpenAIModel(String model) {
    _currentOpenAIModel = model;
  }

  /// Reset to default model
  static void resetOpenAIModel() {
    _currentOpenAIModel = 'gpt-4o';
  }

  static const String openAIImageModel = 'dall-e-3'; // Primary image generation
  static const String openAIBaseUrl = 'https://api.openai.com/v1';

  // OpenAI GPT-4o token limits (GPT-4.1 equivalent)
  static const int openAIMaxTokens = 128000; // 128K context window
  static const int openAIMaxOutput =
      16384; // 16K output limit (highest available)

  // ============================================================================
  // FALLBACK: Gemini (Text + Video)
  // ============================================================================
  /// Get Gemini API key from environment
  /// Note: In production, use AIProxyService.geminiChat() for secure API access
  static String get geminiAPIKey {
    if (!allowDirectAPICalls) return '';
    return const String.fromEnvironment('GEMINI_API_KEY').isNotEmpty
        ? const String.fromEnvironment('GEMINI_API_KEY')
        : dotenv.env['GEMINI_API_KEY'] ?? '';
  }

  // Imagen 4 - Legacy image generation model (fallback only)
  // Imagen 4 models available:
  // - 'imagen-4.0-generate-001' (standard - balanced quality and speed)
  // - 'imagen-4.0-ultra-generate-001' (ultra - highest quality)
  // - 'imagen-4.0-fast-generate-001' (fast - optimized for speed)
  @Deprecated(
      'Use DALL-E 3 (openAIImageModel) as primary. Imagen 4 is fallback only.')
  static const String geminiImageModel =
      'imagen-4.0-generate-001'; // Imagen 4 (fallback)

  // Veo 3 - Latest video generation model (Nov 2025)
  static const String geminiVideoModel = 'veo-3.0-generate-preview'; // Veo 3

  // Gemini 2.5 Flash - Latest stable multimodal model (Dec 2024)
  // Provides best balance of speed, intelligence, and stability
  static const String geminiTextModel =
      'gemini-2.5-flash'; // Latest stable Flash model for AI Tutor

  // Gemini embedding model for RAG
  static const String geminiEmbeddingModel = 'text-embedding-004';
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com';

  // ============================================================================
  // LEGACY: HuggingFace (Gemini Veo 3 preferred for video generation)
  // ============================================================================
  /// Get HuggingFace API key from environment
  static String get huggingFaceKey =>
      const String.fromEnvironment('HUGGINGFACE_API_KEY').isNotEmpty
          ? const String.fromEnvironment('HUGGINGFACE_API_KEY')
          : dotenv.env['HUGGINGFACE_API_KEY'] ?? '';

  // ============================================================================
  // OTHER GOOGLE SERVICES
  // ============================================================================
  static String get youtubeAPIKey =>
      const String.fromEnvironment('YOUTUBE_API_KEY').isNotEmpty
          ? const String.fromEnvironment('YOUTUBE_API_KEY')
          : dotenv.env['YOUTUBE_API_KEY'] ?? '';

  static String get gmailAPIKey =>
      const String.fromEnvironment('GMAIL_API_KEY').isNotEmpty
          ? const String.fromEnvironment('GMAIL_API_KEY')
          : dotenv.env['GMAIL_API_KEY'] ?? '';

  static String get mapsAPIKey =>
      const String.fromEnvironment('MAPS_API_KEY').isNotEmpty
          ? const String.fromEnvironment('MAPS_API_KEY')
          : dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  // ============================================================================
  // GIPHY - GIF SEARCH & SHARING
  // ============================================================================
  /// Get Giphy API key from environment
  /// Free tier: 1000 requests/day
  /// Sign up at: https://developers.giphy.com/
  static String get giphyAPIKey =>
      const String.fromEnvironment('GIPHY_API_KEY').isNotEmpty
          ? const String.fromEnvironment('GIPHY_API_KEY')
          : dotenv.env['GIPHY_API_KEY'] ?? '';

  static const String giphyBaseUrl = 'https://api.giphy.com/v1/gifs';

  // ============================================================================
  // ELEVENLABS - PREMIUM TTS (Ultra-realistic AI Voices)
  // ============================================================================
  /// Get ElevenLabs API key from environment
  /// Note: In production, use AIProxyService for secure API access
  static String get elevenLabsAPIKey {
    if (!allowDirectAPICalls) return '';
    return const String.fromEnvironment('ELEVENLABS_API_KEY').isNotEmpty
        ? const String.fromEnvironment('ELEVENLABS_API_KEY')
        : dotenv.env['ELEVENLABS_API_KEY'] ?? '';
  }

  static const String elevenLabsBaseUrl = 'https://api.elevenlabs.io/v1';

  // ============================================================================
  // GOOGLE CLOUD TTS - Standard Quality TTS
  // ============================================================================
  /// Get Google Cloud API key from environment
  static String get googleCloudAPIKey {
    if (!allowDirectAPICalls) return '';
    return const String.fromEnvironment('GOOGLE_CLOUD_API_KEY').isNotEmpty
        ? const String.fromEnvironment('GOOGLE_CLOUD_API_KEY')
        : dotenv.env['GOOGLE_CLOUD_API_KEY'] ?? '';
  }

  // ============================================================================
  // API ENDPOINTS
  // ============================================================================
  static const String youtubeBaseUrl = 'https://www.googleapis.com/youtube/v3';

  // ============================================================================
  // MODEL PRIORITY & ROUTING CONFIGURATION
  // ============================================================================
  static const Map<String, List<String>> modelPriority = {
    'text': ['claude-sonnet-4.5', 'gpt-4-turbo'], // Text generation priority
    'reasoning': ['claude-sonnet-4.5', 'gpt-4-turbo'], // Complex reasoning
    'tutoring': ['claude-sonnet-4.5', 'gpt-4-turbo'], // AI tutoring
    'image': [
      'dall-e-3',
      'gemini-imagen-4'
    ], // Image generation (DALL-E 3 primary)
    'video': ['gemini-veo-3'], // Video generation
    'multimodal': ['gemini-2.0', 'gpt-4-vision'], // Vision + text
  };

  // ============================================================================
  // COST TRACKING (per 1M tokens or per generation)
  // ============================================================================
  static const Map<String, double> costPerToken = {
    'claude-sonnet-4.5-input': 0.000003, // $3 per 1M input tokens
    'claude-sonnet-4.5-output': 0.000015, // $15 per 1M output tokens
    'gpt-4-turbo-input': 0.00001, // $10 per 1M input tokens
    'gpt-4-turbo-output': 0.00003, // $30 per 1M output tokens
    'dall-e-3': 0.04, // ~$0.04 per image generation (HD quality)
    'gemini-veo-3': 0.05, // ~$0.05 per video generation
    'gemini-imagen-4': 0.02, // ~$0.02 per image generation (fallback)
    'gemini-imagen-3': 0.02, // Legacy key for backwards compatibility
  };

  // ============================================================================
  // DEPRECATED MODELS (for backwards compatibility)
  // ============================================================================
  @Deprecated('Use geminiVideoModel (Veo 3) instead')
  static const String huggingFaceBaseUrl =
      'https://api-inference.huggingface.co';

  @Deprecated('Use geminiVideoModel (Veo 3) instead')
  static const String univideoModel = 'ByteDance/Animatediff';

  @Deprecated('Use openAIImageModel (DALL-E 3) instead')
  static const String imageModel = 'stabilityai/stable-diffusion-xl-base-1.0';

  @Deprecated('Use geminiVideoModel (Veo 3) instead')
  static const String videoModel = 'cerspense/zeroscope_v2_576w';
}

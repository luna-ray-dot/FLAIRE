import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIConfig {
  // ============================================================================
  // PRIMARY AI CORE: Claude Sonnet 4.5
  // ============================================================================
  static String get claudeAPIKey =>
      const String.fromEnvironment('CLAUDE_API_KEY').isNotEmpty
          ? const String.fromEnvironment('CLAUDE_API_KEY')
          : dotenv.env['CLAUDE_API_KEY'] ?? '';

  static const String claudeModel =
      'claude-sonnet-4-20250514'; // Latest Sonnet 4.5
  static const String claudeBaseUrl = 'https://api.anthropic.com/v1';
  static const String claudeVersion = '2023-06-01'; // API version

  // ============================================================================
  // MEDIA GENERATION: Gemini (Imagen 3 + Veo 3)
  // ============================================================================
  static String get geminiAPIKey =>
      const String.fromEnvironment('GEMINI_API_KEY').isNotEmpty
          ? const String.fromEnvironment('GEMINI_API_KEY')
          : dotenv.env['GEMINI_API_KEY'] ?? '';

  // Imagen 3 - Latest image generation model (Nov 2025)
  static const String geminiImageModel = 'imagen-3.0-generate-002'; // Imagen 3
  // Veo 3 - Latest video generation model (Nov 2025)
  static const String geminiVideoModel = 'veo-3.0-generate-preview'; // Veo 3
  static const String geminiTextModel = 'gemini-2.0-flash-exp'; // Multimodal
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com';

  // ============================================================================
  // FALLBACK: OpenAI (ChatGPT)
  // ============================================================================
  static String get openAIKey =>
      const String.fromEnvironment('OPENAI_API_KEY').isNotEmpty
          ? const String.fromEnvironment('OPENAI_API_KEY')
          : dotenv.env['OPENAI_API_KEY'] ?? '';

  static const String openAIModel = 'gpt-4-turbo-2024-04-09';
  static const String openAIBaseUrl = 'https://api.openai.com/v1';

  // ============================================================================
  // DEPRECATED: HuggingFace (replaced by Gemini Veo 3)
  // ============================================================================
  @Deprecated('Use Gemini Veo 3 for video generation instead')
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
    'image': ['gemini-imagen-3', 'dall-e-3'], // Image generation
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
    'gemini-veo-3': 0.05, // ~$0.05 per video generation
    'gemini-imagen-3': 0.02, // ~$0.02 per image generation
  };

  // ============================================================================
  // DEPRECATED MODELS (for backwards compatibility)
  // ============================================================================
  @Deprecated('Use geminiVideoModel (Veo 3) instead')
  static const String huggingFaceBaseUrl =
      'https://api-inference.huggingface.co';

  @Deprecated('Use geminiVideoModel (Veo 3) instead')
  static const String univideoModel = 'ByteDance/Animatediff';

  @Deprecated('Use geminiImageModel (Imagen 3) instead')
  static const String imageModel = 'stabilityai/stable-diffusion-xl-base-1.0';

  @Deprecated('Use geminiVideoModel (Veo 3) instead')
  static const String videoModel = 'cerspense/zeroscope_v2_576w';
}

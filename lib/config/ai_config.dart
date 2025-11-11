class AIConfig {
  // ============================================================================
  // PRIMARY AI CORE: Claude Sonnet 4.5
  // ============================================================================
  static const String claudeAPIKey = String.fromEnvironment(
    'CLAUDE_API_KEY',
    defaultValue: 'YOUR_CLAUDE_API_KEY_HERE',
  );
  static const String claudeModel =
      'claude-sonnet-4-20250514'; // Latest Sonnet 4.5
  static const String claudeBaseUrl = 'https://api.anthropic.com/v1';
  static const String claudeVersion = '2023-06-01'; // API version

  // ============================================================================
  // MEDIA GENERATION: Gemini (Imagen 3 + Veo 3)
  // ============================================================================
  static const String geminiAPIKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'YOUR_GEMINI_API_KEY_HERE',
  );
  static const String geminiImageModel =
      'imagen-3-fast-generate-001'; // Imagen 3
  static const String geminiVideoModel = 'veo-2-generate-001'; // Veo 3 (latest)
  static const String geminiTextModel = 'gemini-2.0-flash-exp'; // Multimodal
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com';

  // ============================================================================
  // FALLBACK: OpenAI (ChatGPT)
  // ============================================================================
  static const String openAIKey = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: 'YOUR_OPENAI_API_KEY_HERE',
  );
  static const String openAIModel = 'gpt-4-turbo-2024-04-09';
  static const String openAIBaseUrl = 'https://api.openai.com/v1';

  // ============================================================================
  // DEPRECATED: HuggingFace (replaced by Gemini Veo 3)
  // ============================================================================
  @Deprecated('Use Gemini Veo 3 for video generation instead')
  static const String huggingFaceKey = String.fromEnvironment(
    'HUGGINGFACE_API_KEY',
    defaultValue: 'YOUR_HUGGINGFACE_API_KEY_HERE',
  );

  // ============================================================================
  // OTHER GOOGLE SERVICES
  // ============================================================================
  static const String youtubeAPIKey = String.fromEnvironment(
    'YOUTUBE_API_KEY',
    defaultValue: 'YOUR_YOUTUBE_API_KEY_HERE',
  );

  static const String gmailAPIKey = String.fromEnvironment(
    'GMAIL_API_KEY',
    defaultValue: 'YOUR_GMAIL_API_KEY_HERE',
  );

  static const String mapsAPIKey = String.fromEnvironment(
    'MAPS_API_KEY',
    defaultValue: 'YOUR_MAPS_API_KEY_HERE',
  );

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

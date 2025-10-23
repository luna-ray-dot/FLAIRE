class AIConfig {
  // ChatGPT (OpenAI)
  static const String openAIKey = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: 'YOUR_OPENAI_API_KEY_HERE',
  );

  // Hugging Face (for Univideo - unified image & video generation)
  static const String huggingFaceKey = String.fromEnvironment(
    'HUGGINGFACE_API_KEY',
    defaultValue: 'YOUR_HUGGINGFACE_API_KEY_HERE',
  );

  // YouTube Data API
  static const String youtubeAPIKey = String.fromEnvironment(
    'YOUTUBE_API_KEY',
    defaultValue: 'YOUR_YOUTUBE_API_KEY_HERE',
  );

  // Gmail API (for email operations)
  static const String gmailAPIKey = String.fromEnvironment(
    'GMAIL_API_KEY',
    defaultValue: 'YOUR_GMAIL_API_KEY_HERE',
  );

  // Google Maps API
  static const String mapsAPIKey = String.fromEnvironment(
    'MAPS_API_KEY',
    defaultValue: 'YOUR_MAPS_API_KEY_HERE',
  );

  // Google Gemini API (for Imagen 2 image generation)
  static const String geminiAPIKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'YOUR_GEMINI_API_KEY_HERE',
  );

  // API Endpoints
  static const String huggingFaceBaseUrl =
      'https://api-inference.huggingface.co';
  static const String openAIBaseUrl = 'https://api.openai.com/v1';
  static const String youtubeBaseUrl = 'https://www.googleapis.com/youtube/v3';
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com';

  // Model IDs - Using Univideo for both image and video generation
  static const String univideoModel = 'ByteDance/Animatediff';
  // Alternative unified models:
  // - 'stabilityai/stable-video-diffusion-img2vid-xt'
  // - 'ByteDance/AnimateDiff'
  // - 'ali-vilab/i2vgen-xl'

  // Fallback models if Univideo unavailable
  static const String imageModel = 'stabilityai/stable-diffusion-xl-base-1.0';
  static const String videoModel = 'cerspense/zeroscope_v2_576w';
}

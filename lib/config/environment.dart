class Environment {
  // API Configuration
  static const String apiBaseUrl = 'https://api.flaire.com/v1';
  static const String websocketUrl = 'wss://api.flaire.com/v1/ws';

  // Firebase Configuration
  static const String firebaseProjectId = 'flaire-app';
  static const String firebaseApiKey = 'your-firebase-api-key';
  static const String firebaseAuthDomain = 'flaire-app.firebaseapp.com';
  static const String firebaseStorageBucket = 'flaire-app.appspot.com';

  // OpenAI Configuration
  static const String openAIApiKey = 'your-openai-api-key';

  // Code Execution API (Judge0 CE)
  // Get free API key from: https://rapidapi.com/judge0-official/api/judge0-ce
  // Alternative: Leave empty to use free Piston API
  static const String judge0ApiKey = ''; // Add your RapidAPI key here

  // Security
  static const String encryptionKey = 'your-32-character-encryption-key';
  static const String jwtSecret = 'your-jwt-secret';

  // Analytics
  static const bool analyticsEnabled = true;
  static const bool crashlyticsEnabled = true;

  // Development
  static const bool isDevelopment = true;
  static const bool isProduction = false;
  static const bool enableLogging = true;
  static const bool enableDebugLogging = true;
}

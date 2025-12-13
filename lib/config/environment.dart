/// @deprecated Use EnvironmentConfig instead - this file contains placeholder values only
/// DO NOT use any values from this file in production code.
/// All configuration should come from .env files via EnvironmentConfig.
@Deprecated('Use EnvironmentConfig from environment_config.dart instead')
class Environment {
  // API Configuration
  static const String apiBaseUrl = 'https://api.flaire.com/v1';
  static const String websocketUrl = 'wss://api.flaire.com/v1/ws';

  // Firebase Configuration - PLACEHOLDERS ONLY
  static const String firebaseProjectId = 'flaire-app';
  @Deprecated('Use EnvironmentConfig.firebaseApiKey')
  static const String firebaseApiKey = ''; // Removed placeholder
  static const String firebaseAuthDomain = 'flaire-app.firebaseapp.com';
  static const String firebaseStorageBucket = 'flaire-app.appspot.com';

  // OpenAI Configuration - PLACEHOLDERS ONLY
  @Deprecated('Use EnvironmentConfig.openAIApiKey')
  static const String openAIApiKey = ''; // Removed placeholder

  // Code Execution API (Judge0 CE)
  static const String judge0ApiKey = '';

  // Security - NEVER commit real values
  @Deprecated('Use FlutterSecureStorage for encryption keys')
  static const String encryptionKey = ''; // Removed placeholder
  @Deprecated('JWT secrets should be server-side only')
  static const String jwtSecret = ''; // Removed placeholder

  // Analytics
  static const bool analyticsEnabled = true;
  static const bool crashlyticsEnabled = true;

  // Development
  static const bool isDevelopment = true;
  static const bool isProduction = false;
  static const bool enableLogging = true;
  static const bool enableDebugLogging = true;
}

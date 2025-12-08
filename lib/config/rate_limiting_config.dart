/// Rate Limiting Configuration
///
/// Protects API endpoints and expensive operations from abuse
class RateLimitingConfig {
  // Podcast generation limits
  static const int maxPodcastsPerUserPerDay = 20;
  static const int maxPodcastsPerUserPerHour = 5;
  static const int maxConcurrentGenerations = 3;

  // API call limits (per user)
  static const int maxGeminiCallsPerMinute = 60; // Gemini API limit
  static const int maxElevenLabsCallsPerMinute = 10; // ElevenLabs limit
  static const int maxRAGQueriesPerMinute = 30;

  // File upload limits
  static const int maxDocumentSizeBytes = 10 * 1024 * 1024; // 10MB
  static const int maxDocumentsPerPodcast = 10;
  static const int maxAudioDurationMinutes = 60;

  // Storage limits (per user)
  static const int maxStoragePerUserGB = 5; // 5GB per user
  static const int maxPodcastsStoredPerUser = 100;

  // Rate limit time windows (in seconds)
  static const int perMinuteWindow = 60;
  static const int perHourWindow = 3600;
  static const int perDayWindow = 86400;

  // Cooldown periods (in seconds)
  static const int failedGenerationCooldown = 300; // 5 minutes
  static const int apiErrorCooldown = 60; // 1 minute
  static const int rateLimitCooldown = 3600; // 1 hour

  // Retry configuration
  static const int maxRetries = 3;
  static const int retryDelaySeconds = 5;
  static const double retryBackoffMultiplier = 2.0;

  // Circuit breaker configuration
  static const int circuitBreakerThreshold = 5; // failures before opening
  static const int circuitBreakerTimeoutSeconds = 60;

  // Cache configuration
  static const int ragCacheDurationHours = 24;
  static const int scriptCacheDurationHours = 1;
  static const int embeddingCacheDurationDays = 7;

  // Monitoring thresholds
  static const double highUsageThreshold = 0.8; // 80% of limit
  static const double criticalUsageThreshold = 0.95; // 95% of limit

  // Error tracking
  static const int maxErrorsBeforeAlert = 10;
  static const int errorTrackingWindowMinutes = 5;
}

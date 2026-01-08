/// Error types for podcast generation failures
enum PodcastErrorType {
  quotaExceeded,
  authError,
  synthesisError,
  scriptError,
  mergingError,
  apiError,
  unknown,
}

/// Custom exception for podcast generation errors with specific types
class PodcastGenerationException implements Exception {
  final String message;
  final PodcastErrorType type;
  final dynamic originalError;

  PodcastGenerationException(
    this.message, {
    this.type = PodcastErrorType.unknown,
    this.originalError,
  });

  @override
  String toString() => 'PodcastGenerationException: $message';
}

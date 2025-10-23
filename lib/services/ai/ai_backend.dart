import '../../core/result/result.dart';

/// Abstract AI backend contract. Implementations can wrap OpenAI, Gemini, Claude, etc.
abstract class AIBackend {
  /// A stable name for metrics/logging (e.g., 'openai', 'gemini', 'claude').
  String get name;

  /// Whether this backend supports server-side streaming for chat responses.
  bool get supportsStreaming;

  /// Generic chat interface that mirrors model-agnostic request bodies.
  /// For OpenAI-style backends, this typically routes to /chat/completions.
  Future<Result<Map<String, dynamic>>> chat(Map<String, dynamic> requestBody);
}

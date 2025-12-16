typedef RetryCondition = bool Function(Object error);

/// Simple exponential backoff retry helper
class Retry {
  /// Run [action] with retry and exponential backoff.
  ///
  /// [maxAttempts]: total attempts including the first try.
  /// [initialDelay]: first backoff delay.
  /// [maxDelay]: cap delay growth.
  /// [shouldRetry]: optional predicate to decide retry on error.
  static Future<T> run<T>(
    Future<T> Function() action, {
    int maxAttempts = 3,
    Duration initialDelay = const Duration(milliseconds: 300),
    Duration maxDelay = const Duration(seconds: 2),
    RetryCondition? shouldRetry,
  }) async {
    int attempt = 0;
    Duration delay = initialDelay;

    while (true) {
      attempt++;
      try {
        return await action();
      } catch (e) {
        final doRetry = attempt < maxAttempts && (shouldRetry?.call(e) ?? true);
        if (!doRetry) rethrow;

        await Future.delayed(delay);
        // Exponential backoff with cap
        final nextMillis = (delay.inMilliseconds * 2).clamp(
          initialDelay.inMilliseconds,
          maxDelay.inMilliseconds,
        );
        delay = Duration(milliseconds: nextMillis);
      }
    }
  }
}

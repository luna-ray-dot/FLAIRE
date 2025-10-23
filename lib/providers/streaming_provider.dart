import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/streaming_ai_service.dart';

/// State management for streaming AI responses
///
/// This provider manages the lifecycle of streaming AI responses,
/// handling start, data, error, and completion events with proper
/// cleanup and disposal.
///
/// Features:
/// - StreamController-based state management
/// - Event handling for all streaming states
/// - Proper resource cleanup
/// - Integration with Provider pattern
/// - Cancellation support
///
/// Usage:
/// ```dart
/// final provider = StreamingProvider();
///
/// provider.startStreaming(
///   stream: service.streamCompletion(messages: messages),
///   onComplete: () => print('Done!'),
/// );
///
/// // Listen to state changes
/// provider.addListener(() {
///   print('State: ${provider.state}');
///   print('Text: ${provider.accumulatedText}');
/// });
/// ```
class StreamingProvider extends ChangeNotifier {
  StreamSubscription<String>? _subscription;
  final StringBuffer _buffer = StringBuffer();

  StreamingState _state = StreamingState.idle;
  Object? _error;

  /// Current streaming state
  StreamingState get state => _state;

  /// Accumulated text from streaming
  String get accumulatedText => _buffer.toString();

  /// Whether currently streaming
  bool get isStreaming => _state == StreamingState.streaming;

  /// Whether streaming completed successfully
  bool get isComplete => _state == StreamingState.complete;

  /// Whether an error occurred
  bool get hasError => _state == StreamingState.error;

  /// Current error (if any)
  Object? get error => _error;

  /// Start streaming from a token stream
  ///
  /// Automatically manages state transitions and resource cleanup.
  /// Previous streams are cancelled before starting a new one.
  void startStreaming({
    required Stream<String> stream,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) {
    // Cancel any existing stream
    cancelStreaming();

    // Reset state
    _buffer.clear();
    _error = null;
    _setState(StreamingState.streaming);

    // Start listening
    _subscription = stream.listen(
      (token) {
        _buffer.write(token);
        notifyListeners();
      },
      onError: (error) {
        _error = error;
        _setState(StreamingState.error);
        onError?.call(error);
      },
      onDone: () {
        _setState(StreamingState.complete);
        onComplete?.call();
      },
      cancelOnError: true,
    );
  }

  /// Start streaming with chunk-based updates (token + full text)
  void startStreamingWithAccumulation({
    required Stream<StreamChunk> stream,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) {
    // Cancel any existing stream
    cancelStreaming();

    // Reset state
    _buffer.clear();
    _error = null;
    _setState(StreamingState.streaming);

    // Start listening
    _subscription = stream.listen(
      (chunk) {
        // Update buffer with full text (already accumulated in chunk)
        _buffer.clear();
        _buffer.write(chunk.fullText);
        notifyListeners();
      },
      onError: (error) {
        _error = error;
        _setState(StreamingState.error);
        onError?.call(error);
      },
      onDone: () {
        _setState(StreamingState.complete);
        onComplete?.call();
      },
      cancelOnError: true,
    ) as StreamSubscription<String>?;
  }

  /// Cancel current streaming operation
  void cancelStreaming() {
    _subscription?.cancel();
    _subscription = null;

    if (_state == StreamingState.streaming) {
      _setState(StreamingState.cancelled);
    }
  }

  /// Reset to initial state
  void reset() {
    cancelStreaming();
    _buffer.clear();
    _error = null;
    _setState(StreamingState.idle);
  }

  /// Update state and notify listeners
  void _setState(StreamingState newState) {
    if (_state != newState) {
      _state = newState;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Streaming state enumeration
enum StreamingState {
  /// Initial state, no streaming activity
  idle,

  /// Currently streaming tokens
  streaming,

  /// Streaming completed successfully
  complete,

  /// An error occurred during streaming
  error,

  /// Streaming was cancelled by user
  cancelled,
}

/// Extension for user-friendly state descriptions
extension StreamingStateExtension on StreamingState {
  String get description {
    switch (this) {
      case StreamingState.idle:
        return 'Ready';
      case StreamingState.streaming:
        return 'Streaming...';
      case StreamingState.complete:
        return 'Complete';
      case StreamingState.error:
        return 'Error';
      case StreamingState.cancelled:
        return 'Cancelled';
    }
  }

  bool get isActive => this == StreamingState.streaming;
  bool get isFinished =>
      this == StreamingState.complete ||
      this == StreamingState.error ||
      this == StreamingState.cancelled;
}

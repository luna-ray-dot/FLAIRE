import 'package:flutter/material.dart';
import 'dart:async';

/// A widget that displays AI responses with real-time streaming animation
///
/// This widget provides a ChatGPT-like experience by rendering text
/// token-by-token as it arrives from the streaming service, with smooth
/// animations and progress feedback.
///
/// Features:
/// - Real-time token-by-token rendering
/// - Typing indicator animation (blinking cursor)
/// - Smooth auto-scrolling to show latest content
/// - Error state display
/// - Progress feedback
/// - 60 FPS smooth rendering
///
/// Usage:
/// ```dart
/// StreamingResponseWidget(
///   tokenStream: streamingService.streamCompletion(messages: messages),
///   onComplete: () => print('Streaming complete'),
///   onError: (error) => print('Error: $error'),
/// )
/// ```
class StreamingResponseWidget extends StatefulWidget {
  /// The stream of tokens to display
  final Stream<String> tokenStream;

  /// Callback when streaming completes successfully
  final VoidCallback? onComplete;

  /// Callback when an error occurs
  final void Function(Object error)? onError;

  /// Text style for the response
  final TextStyle? textStyle;

  /// Show typing indicator (blinking cursor)
  final bool showTypingIndicator;

  /// Auto-scroll to bottom as new content arrives
  final bool autoScroll;

  /// Animation duration for cursor blink
  final Duration cursorBlinkDuration;

  const StreamingResponseWidget({
    super.key,
    required this.tokenStream,
    this.onComplete,
    this.onError,
    this.textStyle,
    this.showTypingIndicator = true,
    this.autoScroll = true,
    this.cursorBlinkDuration = const Duration(milliseconds: 530),
  });

  @override
  State<StreamingResponseWidget> createState() =>
      _StreamingResponseWidgetState();
}

class _StreamingResponseWidgetState extends State<StreamingResponseWidget>
    with SingleTickerProviderStateMixin {
  final StringBuffer _buffer = StringBuffer();
  final ScrollController _scrollController = ScrollController();

  StreamSubscription<String>? _subscription;
  bool _isStreaming = false;
  bool _isComplete = false;
  Object? _error;

  // Typing indicator animation
  late AnimationController _cursorController;
  late Animation<double> _cursorOpacity;

  @override
  void initState() {
    super.initState();

    // Initialize cursor animation
    _cursorController = AnimationController(
      duration: widget.cursorBlinkDuration,
      vsync: this,
    )..repeat(reverse: true);

    _cursorOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _cursorController, curve: Curves.easeInOut),
    );

    // Start listening to token stream
    _startStreaming();
  }

  void _startStreaming() {
    setState(() {
      _isStreaming = true;
      _isComplete = false;
      _error = null;
      _buffer.clear();
    });

    _subscription = widget.tokenStream.listen(
      _onToken,
      onError: _onError,
      onDone: _onComplete,
      cancelOnError: true,
    );
  }

  void _onToken(String token) {
    if (!mounted) return;

    setState(() {
      _buffer.write(token);
    });

    // Auto-scroll to bottom
    if (widget.autoScroll && _scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _onError(Object error) {
    if (!mounted) return;

    setState(() {
      _isStreaming = false;
      _isComplete = true;
      _error = error;
    });

    _cursorController.stop();
    widget.onError?.call(error);
  }

  void _onComplete() {
    if (!mounted) return;

    setState(() {
      _isStreaming = false;
      _isComplete = true;
    });

    _cursorController.stop();
    widget.onComplete?.call();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _scrollController.dispose();
    _cursorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultTextStyle = theme.textTheme.bodyLarge ?? const TextStyle();

    // Handle error state
    if (_error != null) {
      return _buildErrorState(theme);
    }

    // Handle empty state
    if (_buffer.isEmpty && !_isStreaming) {
      return _buildEmptyState(theme);
    }

    return _buildStreamingContent(defaultTextStyle);
  }

  Widget _buildErrorState(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Streaming Error',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _error.toString(),
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Initializing stream...',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreamingContent(TextStyle defaultTextStyle) {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main content with typing cursor
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: _buffer.toString(),
                  style: widget.textStyle ?? defaultTextStyle,
                ),
                // Typing indicator cursor
                if (_isStreaming && widget.showTypingIndicator)
                  WidgetSpan(
                    child: AnimatedBuilder(
                      animation: _cursorOpacity,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _cursorOpacity.value,
                          child: Container(
                            width: 2,
                            height: (widget.textStyle ?? defaultTextStyle)
                                    .fontSize ??
                                14,
                            margin: const EdgeInsets.only(left: 2),
                            decoration: BoxDecoration(
                              color: widget.textStyle?.color ??
                                  defaultTextStyle.color ??
                                  Colors.black,
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Completion indicator
          if (_isComplete && !_isStreaming)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Complete',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A simplified version for displaying streaming text inline
class StreamingTextWidget extends StatefulWidget {
  final Stream<String> tokenStream;
  final TextStyle? textStyle;
  final bool showCursor;

  const StreamingTextWidget({
    super.key,
    required this.tokenStream,
    this.textStyle,
    this.showCursor = true,
  });

  @override
  State<StreamingTextWidget> createState() => _StreamingTextWidgetState();
}

class _StreamingTextWidgetState extends State<StreamingTextWidget> {
  final StringBuffer _buffer = StringBuffer();
  StreamSubscription<String>? _subscription;
  bool _isStreaming = true;

  @override
  void initState() {
    super.initState();
    _subscription = widget.tokenStream.listen(
      (token) {
        if (mounted) {
          setState(() => _buffer.write(token));
        }
      },
      onDone: () {
        if (mounted) {
          setState(() => _isStreaming = false);
        }
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _buffer.toString() + (_isStreaming && widget.showCursor ? '▊' : ''),
      style: widget.textStyle,
    );
  }
}

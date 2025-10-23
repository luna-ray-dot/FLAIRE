import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/chatgpt_service_v2.dart';
import '../providers/chat_provider.dart';
import '../widgets/streaming_response_widget.dart';
import '../providers/streaming_provider.dart';

/// Complete example demonstrating all streaming AI features
///
/// This example showcases:
/// - StreamingResponseWidget for real-time display
/// - ChatProvider integration with streaming mode
/// - StreamingProvider state management
/// - User controls (send, cancel, toggle streaming)
/// - Error handling and retry logic
/// - Performance monitoring
class StreamingAIChatExample extends StatefulWidget {
  const StreamingAIChatExample({super.key});

  @override
  State<StreamingAIChatExample> createState() => _StreamingAIChatExampleState();
}

class _StreamingAIChatExampleState extends State<StreamingAIChatExample> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late ChatGPTServiceV2 _chatGPTService;

  @override
  void initState() {
    super.initState();
    // Initialize ChatGPT service with API key
    _chatGPTService = ChatGPTServiceV2(apiKey: 'your-api-key-here');
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _chatGPTService.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(ChatProvider chatProvider) async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();

    if (chatProvider.streamingEnabled) {
      // Send with streaming
      await chatProvider.sendMessageStreaming(
        message: message,
        chatGPTService: _chatGPTService,
      );
    } else {
      // Send without streaming (legacy mode)
      await chatProvider.sendMessage(message);
    }

    // Scroll to bottom
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, chatProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Streaming AI Chat'),
            actions: [
              // Streaming mode toggle
              Row(
                children: [
                  const Text('Streaming'),
                  Switch(
                    value: chatProvider.streamingEnabled,
                    onChanged: (value) {
                      chatProvider.setStreamingEnabled(value);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            value
                                ? 'Streaming mode enabled 🚀'
                                : 'Streaming mode disabled',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: Column(
            children: [
              // Status bar
              _buildStatusBar(chatProvider),

              // Chat messages
              Expanded(
                child: _buildMessageList(chatProvider),
              ),

              // Input field
              _buildInputField(chatProvider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBar(ChatProvider chatProvider) {
    if (!chatProvider.streamingEnabled) {
      return const SizedBox.shrink();
    }

    final state = chatProvider.streamingProvider.state;

    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (state) {
      case StreamingState.idle:
        statusColor = Colors.grey;
        statusIcon = Icons.check_circle_outline;
        statusText = 'Ready';
        break;
      case StreamingState.streaming:
        statusColor = Colors.blue;
        statusIcon = Icons.sync;
        statusText = 'Streaming...';
        break;
      case StreamingState.complete:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Complete';
        break;
      case StreamingState.error:
        statusColor = Colors.red;
        statusIcon = Icons.error_outline;
        statusText = 'Error';
        break;
      case StreamingState.cancelled:
        statusColor = Colors.orange;
        statusIcon = Icons.cancel_outlined;
        statusText = 'Cancelled';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(color: statusColor.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          if (chatProvider.isStreaming)
            TextButton.icon(
              onPressed: () {
                chatProvider.cancelStreaming();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Streaming cancelled'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              icon: const Icon(Icons.stop),
              label: const Text('Cancel'),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageList(ChatProvider chatProvider) {
    if (chatProvider.chatHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Start a conversation!',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              chatProvider.streamingEnabled
                  ? 'Messages will stream in real-time 🚀'
                  : 'Enable streaming for faster responses',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount:
          chatProvider.chatHistory.length + (chatProvider.isStreaming ? 1 : 0),
      itemBuilder: (context, index) {
        // Show streaming response at the end
        if (index == chatProvider.chatHistory.length) {
          return _buildStreamingMessage(chatProvider);
        }

        final message = chatProvider.chatHistory[index];
        final isUser = message['role'] == 'user';

        return _buildMessageBubble(
          message['content'] ?? '',
          isUser: isUser,
          timestamp: message['timestamp'],
        );
      },
    );
  }

  Widget _buildStreamingMessage(ChatProvider chatProvider) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: StreamingResponseWidget(
          tokenStream:
              chatProvider.streamingProvider.state == StreamingState.streaming
                  ? Stream.value(chatProvider.streamingProvider.accumulatedText)
                  : const Stream.empty(),
          textStyle: const TextStyle(fontSize: 16),
          showTypingIndicator: true,
          autoScroll: false, // We handle scrolling at the list level
          onComplete: () {
            print('Streaming complete!');
          },
          onError: (error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $error'),
                backgroundColor: Colors.red,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMessageBubble(
    String message, {
    required bool isUser,
    DateTime? timestamp,
  }) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: isUser ? Colors.white : Colors.black,
              ),
            ),
            if (timestamp != null) ...[
              const SizedBox(height: 8),
              Text(
                _formatTimestamp(timestamp),
                style: TextStyle(
                  fontSize: 12,
                  color: isUser ? Colors.white70 : Colors.grey[600],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInputField(ChatProvider chatProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: chatProvider.streamingEnabled
                    ? 'Type a message (streaming enabled)...'
                    : 'Type a message...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(chatProvider),
              enabled: !chatProvider.isLoading && !chatProvider.isStreaming,
            ),
          ),
          const SizedBox(width: 12),
          FloatingActionButton(
            onPressed: chatProvider.isLoading || chatProvider.isStreaming
                ? null
                : () => _sendMessage(chatProvider),
            child: chatProvider.isLoading || chatProvider.isStreaming
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}

/// Simple usage example for quick integration
class SimpleStreamingExample extends StatelessWidget {
  const SimpleStreamingExample({super.key});

  @override
  Widget build(BuildContext context) {
    final chatGPTService = ChatGPTServiceV2(apiKey: 'your-api-key');

    return Scaffold(
      appBar: AppBar(title: const Text('Simple Streaming')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamingResponseWidget(
          tokenStream: chatGPTService.streamRequest(
            messages: [
              {
                'role': 'user',
                'content': 'Explain quantum computing in simple terms'
              },
            ],
          ),
          textStyle: const TextStyle(fontSize: 16),
          onComplete: () => print('Done!'),
          onError: (error) => print('Error: $error'),
        ),
      ),
    );
  }
}

/// Advanced example with manual StreamingProvider control
class AdvancedStreamingExample extends StatefulWidget {
  const AdvancedStreamingExample({super.key});

  @override
  State<AdvancedStreamingExample> createState() =>
      _AdvancedStreamingExampleState();
}

class _AdvancedStreamingExampleState extends State<AdvancedStreamingExample> {
  final _streamingProvider = StreamingProvider();
  final _chatGPTService = ChatGPTServiceV2(apiKey: 'your-api-key');

  @override
  void initState() {
    super.initState();

    // Listen to streaming state changes
    _streamingProvider.addListener(() {
      setState(() {});

      if (_streamingProvider.state == StreamingState.complete) {
        print('Final text: ${_streamingProvider.accumulatedText}');
      }
    });
  }

  void _startStreaming() {
    _streamingProvider.startStreaming(
      stream: _chatGPTService.streamRequest(
        messages: [
          {'role': 'user', 'content': 'Tell me a joke'},
        ],
      ),
      onComplete: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Streaming complete!')),
        );
      },
      onError: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $error'),
            backgroundColor: Colors.red,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Advanced Streaming')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // State indicator
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'State: ${_streamingProvider.state.description}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Is Streaming: ${_streamingProvider.isStreaming}'),
                    Text('Is Complete: ${_streamingProvider.isComplete}'),
                    Text('Has Error: ${_streamingProvider.hasError}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Text display
            Expanded(
              child: Card(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _streamingProvider.accumulatedText.isEmpty
                        ? 'Click "Start Streaming" to begin'
                        : _streamingProvider.accumulatedText,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Controls
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        _streamingProvider.isStreaming ? null : _startStreaming,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Streaming'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _streamingProvider.isStreaming
                        ? _streamingProvider.cancelStreaming
                        : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('Cancel'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _streamingProvider.reset,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _streamingProvider.dispose();
    _chatGPTService.dispose();
    super.dispose();
  }
}

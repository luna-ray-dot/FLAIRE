import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:gal/gal.dart';
import '../../models/ai_chat_message.dart';
import '../../services/premium_ai_service.dart';
import '../../services/gemini_service.dart';
import '../../utils/logger.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';

class PremiumAIChatScreen extends StatefulWidget {
  const PremiumAIChatScreen({super.key});

  @override
  State<PremiumAIChatScreen> createState() => _PremiumAIChatScreenState();
}

class _PremiumAIChatScreenState extends State<PremiumAIChatScreen>
    with TickerProviderStateMixin {
  final PremiumAIService _aiService = PremiumAIService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<AIChatMessage> _messages = [];
  bool _isLoading = false;
  late AnimationController _backgroundController;

  @override
  void initState() {
    super.initState();
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _addWelcomeMessage();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _backgroundController.dispose();
    super.dispose();
  }

  void _addWelcomeMessage() {
    setState(() {
      _messages.add(AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content:
            '👋 Welcome to FLAIRE AI Premium!\n\nI can help you with:\n• Intelligent conversations (ChatGPT-4)\n• Generate videos from text\n• Create stunning images\n• Find YouTube videos\n\nWhat would you like to do today?',
        type: MessageType.text,
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
  }

  MessageType _detectIntent(String message) {
    final lowerMessage = message.toLowerCase();

    if (lowerMessage.contains('video') &&
        (lowerMessage.contains('generate') ||
            lowerMessage.contains('create') ||
            lowerMessage.contains('make'))) {
      return MessageType.video;
    }

    if (lowerMessage.contains('image') &&
        (lowerMessage.contains('generate') ||
            lowerMessage.contains('create') ||
            lowerMessage.contains('draw') ||
            lowerMessage.contains('make'))) {
      return MessageType.image;
    }

    if (lowerMessage.contains('youtube') ||
        lowerMessage.contains('search video') ||
        lowerMessage.contains('find video')) {
      return MessageType.youtube;
    }

    return MessageType.text;
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _isLoading) return;

    final userMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: message,
      type: MessageType.text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
      _isLoading = true;
      _messageController.clear();
    });

    _scrollToBottom();

    try {
      final intent = _detectIntent(message);

      switch (intent) {
        case MessageType.video:
          await _handleVideoGeneration(message);
          break;
        case MessageType.image:
          await _handleImageGeneration(message);
          break;
        case MessageType.youtube:
          await _handleYouTubeSearch(message);
          break;
        case MessageType.text:
        default:
          await _handleChatMessage(message);
      }
    } catch (e) {
      Logger.error('Error processing message: $e');
      _addErrorMessage('Sorry, I encountered an error. Please try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleChatMessage(String message) async {
    final history = _messages
        .where((m) => m.type == MessageType.text)
        .map((m) => {
              'role': m.isUser ? 'user' : 'assistant',
              'content': m.content,
            })
        .toList();

    final response = await _aiService.chatWithGPT(message, history: history);

    setState(() {
      _messages.add(AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: response,
        type: MessageType.text,
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });

    _scrollToBottom();
  }

  Future<void> _handleVideoGeneration(String prompt) async {
    final cleanPrompt = prompt
        .replaceAll(
            RegExp(r'(generate|create|make)\s+(a\s+)?video\s+(of|about)?',
                caseSensitive: false),
            '')
        .trim();

    // Use GeminiService with Veo 2 for video generation
    final geminiService = GeminiService();
    final result = await geminiService.generateVideo(
      prompt: cleanPrompt,
      durationSeconds: 5,
      aspectRatio: VideoAspectRatio.landscape,
      onProgress: (progress) {
        debugPrint(
            'Video generation progress: ${progress.toStringAsFixed(1)}%');
      },
    );

    if (result.isSuccess && result.data != null) {
      final videoData = result.data!;

      // Save video data to a temporary file for playback
      final tempDir = Directory.systemTemp;
      final videoFile = File(
          '${tempDir.path}/generated_video_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await videoFile.writeAsBytes(videoData.bytes);

      setState(() {
        _messages.add(AIChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content: 'Generated video: $cleanPrompt',
          type: MessageType.video,
          isUser: false,
          timestamp: DateTime.now(),
          mediaPath: videoFile.path,
        ));
      });
    } else {
      // Show error message
      setState(() {
        _messages.add(AIChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content:
              'Failed to generate video: ${result.error ?? "Unknown error"}',
          type: MessageType.text,
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
    }

    _scrollToBottom();
  }

  Future<void> _handleImageGeneration(String prompt) async {
    final cleanPrompt = prompt
        .replaceAll(
            RegExp(
                r'(generate|create|make|draw)\s+(an?\s+)?image\s+(of|about)?',
                caseSensitive: false),
            '')
        .trim();

    final imagePath = await _aiService.generateImage(cleanPrompt);

    setState(() {
      _messages.add(AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: 'Generated image: $cleanPrompt',
        type: MessageType.image,
        isUser: false,
        timestamp: DateTime.now(),
        mediaPath: imagePath,
      ));
    });

    _scrollToBottom();
  }

  Future<void> _handleYouTubeSearch(String query) async {
    final cleanQuery = query
        .replaceAll(
            RegExp(r'(search|find)\s+(on\s+)?youtube\s+(for|about)?',
                caseSensitive: false),
            '')
        .trim();

    final videos = await _aiService.searchYouTube(cleanQuery);

    if (videos.isEmpty) {
      _addErrorMessage('No videos found for "$cleanQuery"');
      return;
    }

    setState(() {
      _messages.add(AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: 'Found ${videos.length} videos for: $cleanQuery',
        type: MessageType.youtube,
        isUser: false,
        timestamp: DateTime.now(),
        metadata: {
          'videos': videos.map((v) => v.toMap()).toList(),
        },
      ));
    });

    _scrollToBottom();
  }

  void _addErrorMessage(String error) {
    setState(() {
      _messages.add(AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: error,
        type: MessageType.error,
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _downloadMedia(String path, String type) async {
    try {
      if (type == 'video' || type == 'image') {
        await Gal.putVideo(path); // gal package method
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$type saved to gallery!'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      Logger.error('Error downloading media: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                const Text('Failed to download. Please check permissions.'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0F0C29),
              const Color(0xFF302B63),
              const Color(0xFF24243E),
            ].map((color) {
              return Color.lerp(
                color,
                AppTheme.primaryColor,
                (_backgroundController.value * 0.3).clamp(0.0, 1.0),
              )!;
            }).toList(),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _buildMessageList(),
              ),
              if (_isLoading) _buildLoadingIndicator(),
              _buildQuickActions(),
              _buildInputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.3),
            context.infoColor.withValues(alpha: 0.2),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: context.dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: context.overlayIconColor),
            onPressed: () => Navigator.pop(context),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(Icons.auto_awesome,
                color: context.onPrimaryColor, size: 24),
          )
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 2000.ms)
              .shake(duration: 3000.ms, hz: 0.5, rotation: 0.02),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FLAIRE AI Premium',
                  style: TextStyle(
                    color: context.overlayTextColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    )
                        .animate(onPlay: (controller) => controller.repeat())
                        .fadeIn(duration: 1000.ms)
                        .fadeOut(duration: 1000.ms),
                    const SizedBox(width: 6),
                    Text(
                      'Online • GPT-4',
                      style: TextStyle(
                        color: context.overlayTextColor.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message)
            .animate()
            .fadeIn(duration: 300.ms, delay: 50.ms)
            .slideY(begin: 0.2, end: 0, duration: 300.ms);
      },
    );
  }

  Widget _buildMessageBubble(AIChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Column(
          crossAxisAlignment: message.isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (message.type == MessageType.video && message.mediaPath != null)
              _buildVideoPlayer(message.mediaPath!)
            else if (message.type == MessageType.image &&
                message.mediaPath != null)
              _buildImageViewer(message.mediaPath!)
            else if (message.type == MessageType.youtube &&
                message.metadata != null)
              _buildYouTubeResults(message.metadata!['videos'])
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: message.isUser
                      ? LinearGradient(
                          colors: [AppTheme.primaryColor, context.infoColor],
                        )
                      : LinearGradient(
                          colors: [
                            context.surfaceColor.withValues(alpha: 0.1),
                            context.surfaceColor.withValues(alpha: 0.05),
                          ],
                        ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: message.type == MessageType.error
                        ? AppTheme.errorColor.withValues(alpha: 0.5)
                        : context.dividerColor.withValues(alpha: 0.1),
                    width: 1,
                  ),
                  boxShadow: message.isUser
                      ? [
                          BoxShadow(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  message.content,
                  style: TextStyle(
                    color: message.isUser
                        ? context.onPrimaryColor
                        : context.textPrimary,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              _formatTime(message.timestamp),
              style: TextStyle(
                color: context.textTertiary.withValues(alpha: 0.5),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer(String videoPath) {
    return VideoPlayerWidget(
        videoPath: videoPath,
        onDownload: () => _downloadMedia(videoPath, 'video'));
  }

  Widget _buildImageViewer(String imagePath) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.dividerColor.withValues(alpha: 0.2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            Image.file(
              File(imagePath),
              fit: BoxFit.cover,
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.8),
                    context.surfaceColor.withValues(alpha: 0.6),
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _downloadMedia(imagePath, 'image'),
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: context.onPrimaryColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYouTubeResults(List<dynamic> videos) {
    return Column(
      children: videos.map<Widget>((videoData) {
        final video = YouTubeVideo.fromMap(videoData as Map<String, dynamic>);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.surfaceColor.withValues(alpha: 0.1),
                context.surfaceColor.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: context.dividerColor.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: CachedNetworkImage(
                  imageUrl: video.thumbnailUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 180,
                    color: context.surfaceColor,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      video.channelTitle,
                      style: TextStyle(
                        color: context.textSecondary.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => _launchURL(video.youtubeUrl),
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text('Watch on YouTube'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorColor,
                        foregroundColor: context.onPrimaryColor,
                        minimumSize: const Size(double.infinity, 40),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildLoadingIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryColor.withValues(alpha: 0.2),
                  context.infoColor.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      context.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'AI is thinking...',
                  style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 2000.ms),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildQuickActionChip(
              'Generate Image',
              Icons.image,
              'Generate an image of a futuristic city',
            ),
            const SizedBox(width: 8),
            _buildQuickActionChip(
              'Create Video',
              Icons.video_library,
              'Create a video of nature landscapes',
            ),
            const SizedBox(width: 8),
            _buildQuickActionChip(
              'Search YouTube',
              Icons.search,
              'Search YouTube for Flutter tutorials',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionChip(String label, IconData icon, String prompt) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: context.onPrimaryColor),
      label: Text(label),
      labelStyle: TextStyle(color: context.textPrimary, fontSize: 12),
      backgroundColor: context.surfaceColor.withValues(alpha: 0.1),
      side: BorderSide(color: context.dividerColor.withValues(alpha: 0.2)),
      onPressed: () {
        _messageController.text = prompt;
      },
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.surfaceColor.withValues(alpha: 0.3),
            context.surfaceColor.withValues(alpha: 0.2),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: context.dividerColor.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                controller: _messageController,
                style: TextStyle(color: context.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Ask AI anything...',
                  hintStyle: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.5),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryColor, context.infoColor],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(Icons.send_rounded, color: context.onPrimaryColor),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class VideoPlayerWidget extends StatefulWidget {
  final String videoPath;
  final VoidCallback onDownload;

  const VideoPlayerWidget({
    super.key,
    required this.videoPath,
    required this.onDownload,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.videoPath))
      ..initialize().then((_) {
        setState(() => _isInitialized = true);
        _controller.setLooping(true);
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.dividerColor.withValues(alpha: 0.2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: _controller.value.aspectRatio,
              child: VideoPlayer(_controller),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.8),
                    context.surfaceColor.withValues(alpha: 0.6),
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      _controller.value.isPlaying
                          ? Icons.pause
                          : Icons.play_arrow,
                      color: context.iconPrimary,
                    ),
                    onPressed: () {
                      setState(() {
                        _controller.value.isPlaying
                            ? _controller.pause()
                            : _controller.play();
                      });
                    },
                  ),
                  ElevatedButton.icon(
                    onPressed: widget.onDownload,
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: context.onPrimaryColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/ai_chat_message.dart';
import '../services/premium_ai_service.dart';
import '../services/chat_history_service.dart';
import '../services/voice_service.dart';
import '../services/background_task_service.dart';
import '../services/web_search_service.dart';
import '../widgets/enhanced_video_player.dart';
import '../widgets/voice_input_button.dart';
import '../widgets/message_actions.dart';
import '../widgets/chat_history_drawer.dart';
import '../utils/logger.dart';

class PremiumAIChatScreen extends StatefulWidget {
  const PremiumAIChatScreen({super.key});

  @override
  State<PremiumAIChatScreen> createState() => _PremiumAIChatScreenState();
}

class _PremiumAIChatScreenState extends State<PremiumAIChatScreen>
    with TickerProviderStateMixin {
  final PremiumAIService _aiService = PremiumAIService();
  final ChatHistoryService _historyService = ChatHistoryService();
  final VoiceService _voiceService = VoiceService();
  final WebSearchService _webSearchService = WebSearchService();
  final BackgroundTaskService _backgroundTaskService = BackgroundTaskService();

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<AIChatMessage> _messages = [];
  String? _currentConversationId;
  bool _isLoading = false;
  bool _isGeneratingInBackground = false;
  String _backgroundTaskType = '';
  Timer? _autoSaveTimer;

  late AnimationController _typingAnimationController;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _createNewConversation();

    _typingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    // Auto-save conversation every 30 seconds
    _autoSaveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _saveCurrentConversation();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _typingAnimationController.dispose();
    _autoSaveTimer?.cancel();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    await _voiceService.initializeTTS();
    await _voiceService.initializeSTT();
    await _backgroundTaskService.initialize();
  }

  Future<void> _createNewConversation() async {
    _saveCurrentConversation();

    setState(() {
      _messages.clear();
      _currentConversationId = null;
    });

    final conversationId = await _historyService.createConversation(
      title: 'New Conversation',
    );

    setState(() {
      _currentConversationId = conversationId;
    });

    // Add welcome message
    final welcomeMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: 'Hello! I\'m your FLAIRE AI assistant. I can help you with:\n\n'
          '🎨 Generate images and videos\n'
          '🌐 Search the internet\n'
          '📧 Manage your Gmail\n'
          '🗺️ Find locations on Google Maps\n'
          '🎙️ Voice conversations\n\n'
          'How can I assist you today?',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.insert(0, welcomeMessage);
    });

    await _historyService.saveMessage(_currentConversationId!, welcomeMessage);
  }

  Future<void> _loadConversation(String conversationId) async {
    _saveCurrentConversation();

    setState(() {
      _isLoading = true;
      _currentConversationId = conversationId;
    });

    try {
      final messages = await _historyService.getMessages(conversationId);
      setState(() {
        _messages.clear();
        _messages.addAll(messages.reversed); // Reverse for newest at bottom
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      Logger.error('Error loading conversation: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveCurrentConversation() async {
    if (_currentConversationId == null || _messages.isEmpty) return;

    // Update conversation title based on first user message
    final firstUserMessage = _messages.firstWhere(
      (m) => m.isUser,
      orElse: () => _messages.first,
    );

    final title = firstUserMessage.content.length > 50
        ? '${firstUserMessage.content.substring(0, 50)}...'
        : firstUserMessage.content;

    await _historyService.updateConversationTitle(
      _currentConversationId!,
      title,
    );
  }

  Future<void> _sendMessage({String? voiceText}) async {
    final text = voiceText ?? _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();

    // Create user message
    final userMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: text,
      type: MessageType.text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.insert(0, userMessage);
      _isLoading = true;
    });

    await _historyService.saveMessage(_currentConversationId!, userMessage);
    _scrollToBottom();

    try {
      // Check for special commands
      if (await _handleSpecialCommands(text)) {
        setState(() => _isLoading = false);
        return;
      }

      // Check if needs web search
      final searchResult = await _checkForWebSearch(text);
      String context = '';
      if (searchResult != null) {
        context = '\n\n[Web Search Result: ${searchResult.answer}]';
      }

      // Generate AI response
      final response = await _aiService.chatWithGPT(text + context);

      final aiMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: response,
        type: MessageType.text,
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() {
        _messages.insert(0, aiMessage);
        _isLoading = false;
      });

      await _historyService.saveMessage(_currentConversationId!, aiMessage);
      _scrollToBottom();
    } catch (e) {
      Logger.error('Error sending message: $e');

      final errorMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '❌ Sorry, I encountered an error: ${e.toString()}',
        type: MessageType.error,
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() {
        _messages.insert(0, errorMessage);
        _isLoading = false;
      });
    }
  }

  Future<bool> _handleSpecialCommands(String text) async {
    final lowerText = text.toLowerCase();

    // Image generation
    if (lowerText.contains('generate image') ||
        lowerText.contains('create image') ||
        lowerText.contains('draw')) {
      await _generateImageInBackground(text);
      return true;
    }

    // Video generation
    if (lowerText.contains('generate video') ||
        lowerText.contains('create video') ||
        lowerText.contains('make video')) {
      await _generateVideoInBackground(text);
      return true;
    }

    // Gmail
    if (lowerText.contains('send email') || lowerText.contains('gmail')) {
      _showGmailDialog(text);
      return true;
    }

    // Maps
    if (lowerText.contains('show map') ||
        lowerText.contains('find location') ||
        lowerText.contains('directions')) {
      _showMapsDialog(text);
      return true;
    }

    return false;
  }

  Future<void> _generateImageInBackground(String prompt) async {
    setState(() {
      _isGeneratingInBackground = true;
      _backgroundTaskType = 'image';
    });

    final statusMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: '🎨 Generating image in background...\n\n'
          'You can continue chatting and you\'ll receive a notification when it\'s ready!',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() => _messages.insert(0, statusMessage));
    await _historyService.saveMessage(_currentConversationId!, statusMessage);

    try {
      final taskId = 'img_${DateTime.now().millisecondsSinceEpoch}';
      await _backgroundTaskService.scheduleImageGeneration(
        prompt: prompt,
        taskId: taskId,
      );
    } catch (e) {
      Logger.error('Error scheduling background image generation: $e');
    } finally {
      setState(() => _isGeneratingInBackground = false);
    }
  }

  Future<void> _generateVideoInBackground(String prompt) async {
    setState(() {
      _isGeneratingInBackground = true;
      _backgroundTaskType = 'video';
    });

    final statusMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: '🎬 Generating video in background...\n\n'
          'This may take a few minutes. You\'ll receive a notification when it\'s ready!',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() => _messages.insert(0, statusMessage));
    await _historyService.saveMessage(_currentConversationId!, statusMessage);

    try {
      final taskId = 'vid_${DateTime.now().millisecondsSinceEpoch}';
      await _backgroundTaskService.scheduleVideoGeneration(
        prompt: prompt,
        taskId: taskId,
      );
    } catch (e) {
      Logger.error('Error scheduling background video generation: $e');
    } finally {
      setState(() => _isGeneratingInBackground = false);
    }
  }

  Future<dynamic> _checkForWebSearch(String query) async {
    final searchKeywords = [
      'search',
      'find',
      'look up',
      'what is',
      'who is',
      'when',
      'where',
      'how',
      'latest',
      'news',
      'weather'
    ];

    final lowerQuery = query.toLowerCase();
    final shouldSearch =
        searchKeywords.any((keyword) => lowerQuery.contains(keyword));

    if (shouldSearch) {
      try {
        final result = await _webSearchService.search(query);
        if (result.answer.isNotEmpty) {
          return result;
        }
      } catch (e) {
        Logger.error('Web search error: $e');
      }
    }

    return null;
  }

  void _showGmailDialog(String context) {
    final infoMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: '📧 Gmail Integration\n\n'
          'Gmail features are being set up. You\'ll soon be able to:\n'
          '• Send emails\n'
          '• Read your inbox\n'
          '• Search emails\n'
          '• Manage drafts\n\n'
          'This feature requires Gmail API configuration.',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() => _messages.insert(0, infoMessage));
  }

  void _showMapsDialog(String context) {
    final infoMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: '🗺️ Google Maps Integration\n\n'
          'Maps features are being set up. You\'ll soon be able to:\n'
          '• Find locations\n'
          '• Get directions\n'
          '• Search nearby places\n'
          '• View maps inline\n\n'
          'This feature requires Google Maps API configuration.',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() => _messages.insert(0, infoMessage));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF0F0C29),
      drawer: ChatHistoryDrawer(
        currentConversationId: _currentConversationId,
        onConversationSelected: _loadConversation,
        onNewConversation: _createNewConversation,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (_isGeneratingInBackground) _buildBackgroundTaskIndicator(),
            Expanded(child: _buildMessageList()),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF6366F1).withValues(alpha: 0.3),
            const Color(0xFFEC4899).withValues(alpha: 0.2),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.auto_awesome,
                          color: Colors.white, size: 20),
                    )
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(duration: 2000.ms),
                    const SizedBox(width: 12),
                    const Text(
                      'FLAIRE AI Assistant',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                        .fadeIn(duration: 800.ms)
                        .then()
                        .fadeOut(duration: 800.ms),
                    const SizedBox(width: 6),
                    const Text(
                      'Online',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _createNewConversation,
            tooltip: 'New Conversation',
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundTaskIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1).withValues(alpha: 0.2),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
            ).animate(onPlay: (controller) => controller.repeat()).rotate(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Generating $_backgroundTaskType in background...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
              ),
            ),
          ),
          const Icon(Icons.cloud_upload, color: Color(0xFF6366F1), size: 20),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    if (_isLoading && _messages.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (_isLoading && index == 0) {
          return _buildTypingIndicator();
        }

        final messageIndex = _isLoading ? index - 1 : index;
        final message = _messages[messageIndex];

        return _buildMessageBubble(message)
            .animate()
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.2, end: 0);
      },
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: List.generate(3, (index) {
                return Container(
                  margin: EdgeInsets.only(left: index > 0 ? 4 : 0),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF6366F1),
                    shape: BoxShape.circle,
                  ),
                )
                    .animate(
                      onPlay: (controller) => controller.repeat(),
                      delay: (index * 200).ms,
                    )
                    .fadeIn(duration: 600.ms)
                    .then()
                    .fadeOut(duration: 600.ms);
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(AIChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: message.isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: message.isUser
                    ? const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      )
                    : null,
                color:
                    message.isUser ? null : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: message.isUser
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: _buildMessageContent(message),
            ),
            if (!message.isUser)
              MessageActions(
                message: message,
                onCopy: () => _copyMessage(message.content),
                onSpeak: () => _speakMessage(message.content),
                onShare: () => _shareMessage(message),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(AIChatMessage message) {
    // Check if message contains media
    if (message.type == MessageType.image && message.mediaPath != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            message.content,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: message.mediaPath!,
              fit: BoxFit.cover,
              placeholder: (context, url) => const Center(
                child: CircularProgressIndicator(),
              ),
              errorWidget: (context, url, error) => Container(
                padding: const EdgeInsets.all(16),
                color: Colors.red.withValues(alpha: 0.2),
                child: const Text(
                  'Failed to load image',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (message.type == MessageType.video && message.mediaPath != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            message.content,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          EnhancedVideoPlayer(videoPath: message.mediaPath!),
        ],
      );
    }

    return SelectableText(
      message.content,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        height: 1.4,
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B2E),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: TextField(
                controller: _messageController,
                style: const TextStyle(color: Colors.white),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Ask me anything...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          VoiceInputButton(
            onTranscriptionComplete: (text) => _sendMessage(voiceText: text),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
              ),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendMessage,
            ),
          )
              .animate(
                target: _messageController.text.isNotEmpty ? 1 : 0,
              )
              .scale(duration: 200.ms),
        ],
      ),
    );
  }

  void _copyMessage(String content) {
    Clipboard.setData(ClipboardData(text: content));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Message copied to clipboard'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _speakMessage(String content) async {
    if (_voiceService.isSpeaking) {
      await _voiceService.stop();
    } else {
      await _voiceService.speak(content);
    }
  }

  Future<void> _shareMessage(AIChatMessage message) async {
    try {
      final conversationText =
          await _historyService.exportConversation(_currentConversationId!);
      await Share.share(
        conversationText,
        subject: 'FLAIRE AI Conversation',
      );
    } catch (e) {
      Logger.error('Error sharing conversation: $e');
    }
  }
}

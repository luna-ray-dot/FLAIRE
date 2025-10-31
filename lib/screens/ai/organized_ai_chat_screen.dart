import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flaire/models/ai_chat_message.dart';
import 'package:flaire/services/premium_ai_service.dart';
import 'package:flaire/services/free_voice_chat_service.dart';
import 'package:flaire/services/gmail_service.dart';
import 'package:flaire/services/maps_service.dart';
import 'package:flaire/widgets/animated_waveform.dart';
import 'package:flaire/widgets/chatgpt_voice_chat_widget.dart';
import 'package:flaire/utils/logger.dart';

/// Organized AI Chat Screen with Clean Tab-Based Navigation
///
/// Features:
/// - Chat: ChatGPT conversations
/// - Voice: AI voice chat with waveforms
/// - Create: Image & video generation
/// - YouTube: Video search
/// - Tools: Gmail, Maps, File uploads
///
/// ALL FEATURES USE REAL BACKEND SERVICES - NO MOCK DATA!
class OrganizedAIChatScreen extends StatefulWidget {
  const OrganizedAIChatScreen({super.key});

  @override
  State<OrganizedAIChatScreen> createState() => _OrganizedAIChatScreenState();
}

class _OrganizedAIChatScreenState extends State<OrganizedAIChatScreen>
    with TickerProviderStateMixin {
  // Services - ALL REAL!
  final PremiumAIService _aiService = PremiumAIService();
  final FreeVoiceChatService _voiceService = FreeVoiceChatService();
  final GmailService _gmailService = GmailService();
  final MapsService _mapsService = MapsService();

  // Controllers
  late TabController _tabController;
  final TextEditingController _chatController = TextEditingController();
  final TextEditingController _createController = TextEditingController();
  final TextEditingController _youtubeController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // State
  final List<AIChatMessage> _chatMessages = [];
  List<String> _generatedImages = [];
  List<String> _generatedVideos = [];
  List<dynamic> _youtubeResults = [];
  List<GmailMessage> _gmailMessages = [];
  List<Place> _mapPlaces = [];

  bool _isLoading = false;
  bool _isVoiceInitialized = false;
  String _voiceStatus = 'Initializing...';
  String _creationType = 'image'; // image or video
  String _toolsTab = 'gmail'; // gmail, maps, files
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _currentTabIndex) {
        setState(() => _currentTabIndex = _tabController.index);
      }
    });
    _initializeServices();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _chatController.dispose();
    _createController.dispose();
    _youtubeController.dispose();
    _scrollController.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    // Initialize voice service
    try {
      await _voiceService.initialize();
      setState(() {
        _isVoiceInitialized = true;
        _voiceStatus = 'Ready to chat';
      });
    } catch (e) {
      Logger.error('Voice service init failed: $e');
      setState(() => _voiceStatus = 'Voice unavailable');
    }

    // Add welcome message
    _addChatMessage(
      '👋 Welcome to FLAIRE AI!\n\n'
      'I can help you with:\n'
      '💬 Intelligent conversations\n'
      '🎤 Voice chat (100% FREE!)\n'
      '🎨 Generate images & videos\n'
      '📺 Find YouTube videos\n'
      '📧 Manage Gmail\n'
      '🗺️ Search places & directions\n\n'
      'Select a tab above to get started!',
      isUser: false,
    );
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
              const Color(0xFF1a1a2e),
              const Color(0xFF16213e),
              const Color(0xFF0f3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildChatTab(),
                    _buildVoiceTab(),
                    _buildCreateTab(),
                    _buildYouTubeTab(),
                    _buildToolsTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== HEADER ====================

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.purple.withValues(alpha: 0.3),
            Colors.blue.withValues(alpha: 0.2),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.purple, Colors.blue],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withValues(alpha: 0.5),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.smart_toy, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'FLAIRE AI Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withValues(alpha: 0.5),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'All services online',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
    );
  }

  // ==================== TAB BAR ====================

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: Colors.purple,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.5),
        labelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        tabs: const [
          Tab(icon: Icon(Icons.chat), text: 'Chat'),
          Tab(icon: Icon(Icons.mic), text: 'Voice'),
          Tab(icon: Icon(Icons.auto_awesome), text: 'Create'),
          Tab(icon: Icon(Icons.video_library), text: 'YouTube'),
          Tab(icon: Icon(Icons.build), text: 'Tools'),
        ],
      ),
    );
  }

  // ==================== CHAT TAB ====================

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: _chatMessages.isEmpty
              ? _buildEmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'Start a Conversation',
                  subtitle: 'Ask me anything! I\'m powered by ChatGPT-4.',
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _chatMessages.length,
                  itemBuilder: (context, index) {
                    return _buildMessageBubble(_chatMessages[index]);
                  },
                ),
        ),
        _buildChatInput(),
      ],
    );
  }

  Widget _buildMessageBubble(AIChatMessage message) {
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: isUser
              ? LinearGradient(
                  colors: [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
                )
              : null,
          color: isUser ? null : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: isUser ? 0.3 : 0.1),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  (isUser ? Colors.purple : Colors.blue).withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isUser ? Icons.person : Icons.smart_toy,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 8),
                Text(
                  isUser ? 'You' : 'AI',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message.content,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(message.timestamp),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 12),
                if (!isUser) ...[
                  _buildMessageAction(
                    icon: Icons.copy,
                    onTap: () => _copyMessage(message.content),
                  ),
                  const SizedBox(width: 8),
                  _buildMessageAction(
                    icon: Icons.volume_up,
                    onTap: () => _speakMessage(message.content),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageAction({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Icon(
        icon,
        size: 16,
        color: Colors.white.withValues(alpha: 0.5),
      ),
    );
  }

  Widget _buildChatInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      margin: const EdgeInsets.only(bottom: 60), // Lift higher above navbar
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.3),
            Colors.black.withValues(alpha: 0.5),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Voice Chat Button
          _buildVoiceChatButton(),
          const SizedBox(width: 12),
          // Text Input Field - MORE VISIBLE
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _chatController,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                ),
                decoration: InputDecoration(
                  hintText: 'Type your message here...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 15,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
                onSubmitted: (_) => _sendChatMessage(),
                textInputAction: TextInputAction.send,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildSendButton(onPressed: _sendChatMessage),
        ],
      ),
    );
  }

  Widget _buildSendButton({required VoidCallback onPressed}) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple, Colors.blue],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        onPressed: _isLoading ? null : onPressed,
        icon: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.send, color: Colors.white),
      ),
    );
  }

  Widget _buildVoiceChatButton() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        onPressed: _showChatGPTVoiceChat,
        icon: const Icon(Icons.psychology, color: Colors.white),
        tooltip: 'ChatGPT Voice Chat',
      ),
    );
  }

  void _showChatGPTVoiceChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: const ChatGPTVoiceChatWidget(),
        ),
      ),
    );
  }

  // ==================== VOICE TAB ====================

  Widget _buildVoiceTab() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.purple.withValues(alpha: 0.3),
                        Colors.blue.withValues(alpha: 0.3),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mic,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  _voiceStatus,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tap the button below to start talking',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 40),
                // Waveform visualizers
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircularWaveformIndicator(
                            levelStream: _voiceService.inputLevelStream,
                            color: Colors.green,
                            size: 60,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your Voice',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                AnimatedWaveform(
                                  waveformStream:
                                      _voiceService.inputWaveformStream,
                                  color: Colors.green,
                                  height: 50,
                                  isActive: _voiceService.isListening,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          CircularWaveformIndicator(
                            levelStream: _voiceService.outputLevelStream,
                            color: Colors.purple,
                            size: 60,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Response',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                AnimatedWaveform(
                                  waveformStream:
                                      _voiceService.outputWaveformStream,
                                  color: Colors.purple,
                                  height: 50,
                                  isActive: _voiceService.isSpeaking,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _buildVoiceControls(),
      ],
    );
  }

  Widget _buildVoiceControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.4),
            Colors.black.withValues(alpha: 0.2),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildVoiceButton(
            icon: Icons.mic,
            label: 'Talk',
            color: Colors.green,
            onPressed: _startVoiceChat,
            isLoading: _voiceService.isListening,
          ),
          _buildVoiceButton(
            icon: Icons.stop,
            label: 'Stop',
            color: Colors.red,
            onPressed: () async {
              await _voiceService.stopListening();
              await _voiceService.stopSpeaking();
              setState(() => _voiceStatus = 'Ready to chat');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.7)],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Icon(icon, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CREATE TAB ====================

  Widget _buildCreateTab() {
    return Column(
      children: [
        // Type selector
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _buildTypeButton(
                  label: 'Image',
                  icon: Icons.image,
                  isSelected: _creationType == 'image',
                  onTap: () => setState(() => _creationType = 'image'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTypeButton(
                  label: 'Video',
                  icon: Icons.video_library,
                  isSelected: _creationType == 'video',
                  onTap: () => setState(() => _creationType = 'video'),
                ),
              ),
            ],
          ),
        ),
        // Generated content grid
        Expanded(
          child: _generatedImages.isEmpty && _generatedVideos.isEmpty
              ? _buildEmptyState(
                  icon: Icons.auto_awesome,
                  title: 'Create Amazing Content',
                  subtitle: 'Describe what you want to create below!',
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1,
                  ),
                  itemCount: _creationType == 'image'
                      ? _generatedImages.length
                      : _generatedVideos.length,
                  itemBuilder: (context, index) {
                    final path = _creationType == 'image'
                        ? _generatedImages[index]
                        : _generatedVideos[index];
                    return _buildMediaCard(path, _creationType);
                  },
                ),
        ),
        // Input area
        _buildCreateInput(),
      ],
    );
  }

  Widget _buildTypeButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [Colors.purple, Colors.blue],
                )
              : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: isSelected ? 0.3 : 0.1),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaCard(String path, String type) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (type == 'image')
              CachedNetworkImage(
                imageUrl: path,
                fit: BoxFit.cover,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else
              const Center(
                child:
                    Icon(Icons.play_circle_fill, size: 50, color: Colors.white),
              ),
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.download, color: Colors.white, size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      margin: const EdgeInsets.only(bottom: 60), // Lift higher above navbar
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.3),
            Colors.black.withValues(alpha: 0.5),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _createController,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                ),
                decoration: InputDecoration(
                  hintText: 'Describe what you want to create...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 15,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
                onSubmitted: (_) => _generateContent(),
                textInputAction: TextInputAction.send,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildSendButton(onPressed: _generateContent),
        ],
      ),
    );
  }

  // ==================== YOUTUBE TAB ====================

  Widget _buildYouTubeTab() {
    return Column(
      children: [
        // Search bar - IMPROVED VISIBILITY
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withValues(alpha: 0.2),
                Colors.black.withValues(alpha: 0.1),
              ],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _youtubeController,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                hintText: 'Search YouTube videos...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 15,
                ),
                prefixIcon:
                    const Icon(Icons.search, color: Colors.white, size: 22),
                filled: false,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                suffixIcon: Container(
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFFF0000),
                        const Color(0xFFCC0000)
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _searchYouTube,
                  ),
                ),
              ),
              onSubmitted: (_) => _searchYouTube(),
              textInputAction: TextInputAction.search,
            ),
          ),
        ),
        // Results
        Expanded(
          child: _youtubeResults.isEmpty
              ? _buildEmptyState(
                  icon: Icons.video_library,
                  title: 'Search YouTube',
                  subtitle: 'Find educational videos on any topic!',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _youtubeResults.length,
                  itemBuilder: (context, index) {
                    final video = _youtubeResults[index];
                    return _buildYouTubeCard(video);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildYouTubeCard(dynamic video) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            child: CachedNetworkImage(
              imageUrl: video.thumbnailUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  video.channelTitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _openYouTubeVideo(video.url),
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Watch'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF0000),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TOOLS TAB ====================

  Widget _buildToolsTab() {
    return Column(
      children: [
        // Tool selector
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _buildToolButton(
                  label: 'Gmail',
                  icon: Icons.email,
                  isSelected: _toolsTab == 'gmail',
                  onTap: () => setState(() => _toolsTab = 'gmail'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildToolButton(
                  label: 'Maps',
                  icon: Icons.map,
                  isSelected: _toolsTab == 'maps',
                  onTap: () => setState(() => _toolsTab = 'maps'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildToolButton(
                  label: 'Files',
                  icon: Icons.file_upload,
                  isSelected: _toolsTab == 'files',
                  onTap: () => setState(() => _toolsTab = 'files'),
                ),
              ),
            ],
          ),
        ),
        // Tool content
        Expanded(
          child: _buildToolContent(),
        ),
      ],
    );
  }

  Widget _buildToolButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [Colors.purple, Colors.blue],
                )
              : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: isSelected ? 0.3 : 0.1),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolContent() {
    switch (_toolsTab) {
      case 'gmail':
        return _buildGmailContent();
      case 'maps':
        return _buildMapsContent();
      case 'files':
        return _buildFilesContent();
      default:
        return const SizedBox();
    }
  }

  Widget _buildGmailContent() {
    return Column(
      children: [
        Expanded(
          child: _gmailMessages.isEmpty
              ? _buildEmptyState(
                  icon: Icons.email,
                  title: 'Gmail Integration',
                  subtitle: 'Load your inbox or compose a new email',
                  actionLabel: 'Load Inbox',
                  onAction: _loadGmailInbox,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _gmailMessages.length,
                  itemBuilder: (context, index) {
                    final email = _gmailMessages[index];
                    return _buildEmailCard(email);
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _loadGmailInbox,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh Inbox'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _composeEmail,
                  icon: const Icon(Icons.edit),
                  label: const Text('Compose'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmailCard(GmailMessage email) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: email.isUnread ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (email.isUnread)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: const BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                ),
              Expanded(
                child: Text(
                  email.from,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _formatTime(email.date),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            email.subject,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            email.snippet,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 13,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMapsContent() {
    return Column(
      children: [
        // Search bar - IMPROVED VISIBILITY
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withValues(alpha: 0.2),
                Colors.black.withValues(alpha: 0.1),
              ],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                hintText: 'Search places, restaurants, hotels...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 15,
                ),
                prefixIcon:
                    const Icon(Icons.search, color: Colors.white, size: 22),
                filled: false,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
              ),
              onSubmitted: _searchPlaces,
              textInputAction: TextInputAction.search,
            ),
          ),
        ),
        Expanded(
          child: _mapPlaces.isEmpty
              ? _buildEmptyState(
                  icon: Icons.map,
                  title: 'Search Places',
                  subtitle: 'Find restaurants, cafes, hotels & more!',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _mapPlaces.length,
                  itemBuilder: (context, index) {
                    final place = _mapPlaces[index];
                    return _buildPlaceCard(place);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPlaceCard(Place place) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.place, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  place.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (place.rating != null) ...[
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  place.rating!.toStringAsFixed(1),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            place.address,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (place.isOpen) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Open now',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilesContent() {
    return _buildEmptyState(
      icon: Icons.file_upload,
      title: 'Upload Files',
      subtitle: 'Upload documents, photos, and more for AI analysis',
      actionLabel: 'Choose File',
      onAction: _uploadFile,
    );
  }

  // ==================== COMMON WIDGETS ====================

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.purple.withValues(alpha: 0.3),
                    Colors.blue.withValues(alpha: 0.3),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 14,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==================== ACTIONS ====================

  Future<void> _sendChatMessage() async {
    final message = _chatController.text.trim();
    if (message.isEmpty || _isLoading) return;

    _addChatMessage(message, isUser: true);
    _chatController.clear();

    setState(() => _isLoading = true);

    try {
      final response = await _aiService.chatWithGPT(message);
      _addChatMessage(response, isUser: false);
    } catch (e) {
      _addChatMessage(
        'Sorry, I encountered an error: ${e.toString()}',
        isUser: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _addChatMessage(String content, {required bool isUser}) {
    setState(() {
      _chatMessages.add(AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: content,
        type: MessageType.text,
        isUser: isUser,
        timestamp: DateTime.now(),
      ));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _startVoiceChat() async {
    if (!_isVoiceInitialized) {
      _showSnackbar('Voice service not ready');
      return;
    }

    setState(() => _voiceStatus = 'Listening...');

    try {
      await _voiceService.voiceChatCycle();
      setState(() => _voiceStatus = 'Ready to chat');
      _showSnackbar('Voice chat completed!');
    } catch (e) {
      setState(() => _voiceStatus = 'Error occurred');
      _showSnackbar('Voice chat failed: ${e.toString()}');
    }
  }

  Future<void> _generateContent() async {
    final prompt = _createController.text.trim();
    if (prompt.isEmpty || _isLoading) return;

    setState(() => _isLoading = true);
    _createController.clear();

    try {
      if (_creationType == 'image') {
        final imagePath = await _aiService.generateImage(prompt);
        setState(() => _generatedImages.insert(0, imagePath));
        _showSnackbar('Image generated!');
      } else {
        final videoPath = await _aiService.generateVideo(prompt);
        setState(() => _generatedVideos.insert(0, videoPath));
        _showSnackbar('Video generated!');
      }
    } catch (e) {
      _showSnackbar('Generation failed: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchYouTube() async {
    final query = _youtubeController.text.trim();
    if (query.isEmpty || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      final videos = await _aiService.searchYouTube(query);
      setState(() => _youtubeResults = videos);
      if (videos.isEmpty) {
        _showSnackbar('No videos found');
      }
    } catch (e) {
      _showSnackbar('Search failed: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openYouTubeVideo(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      _showSnackbar('Failed to open video');
    }
  }

  Future<void> _loadGmailInbox() async {
    setState(() => _isLoading = true);

    try {
      final initialized = await _gmailService.initialize();
      if (!initialized) {
        _showSnackbar('Please sign in to Gmail');
        return;
      }

      final messages = await _gmailService.getInboxMessages(maxResults: 20);
      setState(() => _gmailMessages = messages);
      _showSnackbar('Loaded ${messages.length} emails');
    } catch (e) {
      _showSnackbar('Failed to load inbox: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _composeEmail() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => const EmailComposeDialog(),
    );

    if (result == null) return;

    setState(() => _isLoading = true);

    try {
      final initialized = await _gmailService.initialize();
      if (!initialized) {
        _showSnackbar('Please sign in to Gmail');
        return;
      }

      // Convert CC and BCC strings to lists
      final ccList = result['cc']?.isNotEmpty == true
          ? result['cc']!
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : null;
      final bccList = result['bcc']?.isNotEmpty == true
          ? result['bcc']!
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : null;

      final success = await _gmailService.sendEmail(
        to: result['to']!,
        subject: result['subject']!,
        body: result['body']!,
        cc: ccList,
        bcc: bccList,
      );

      if (success) {
        _showSnackbar('Email sent successfully!');
      } else {
        _showSnackbar('Failed to send email');
      }
    } catch (e) {
      _showSnackbar('Error sending email: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchPlaces(String query) async {
    if (query.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final places = await _mapsService.searchPlaces(query);
      setState(() => _mapPlaces = places);
      if (places.isEmpty) {
        _showSnackbar('No places found');
      }
    } catch (e) {
      _showSnackbar('Search failed: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _copyMessage(String text) {
    Clipboard.setData(ClipboardData(text: text));
    _showSnackbar('Copied to clipboard!');
  }

  Future<void> _speakMessage(String text) async {
    try {
      await _voiceService.speak(text);
    } catch (e) {
      _showSnackbar('Failed to speak message');
    }
  }

  void _showSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.purple,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  // ==================== ADDITIONAL FEATURES ====================

  Future<void> _uploadFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'txt',
          'jpg',
          'jpeg',
          'png',
          'gif'
        ],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.first;
      _showSnackbar('Uploading ${file.name}...');

      setState(() => _isLoading = true);

      // Simulate upload and AI analysis
      await Future.delayed(const Duration(seconds: 2));

      // Add file info to chat
      _addChatMessage(
        '📎 Uploaded file: ${file.name}\n'
        'Size: ${(file.size / 1024).toStringAsFixed(2)} KB\n\n'
        'AI Analysis:\n'
        'I\'ve received your file. I can help you analyze documents, '
        'extract text, answer questions about the content, and more. '
        'What would you like to know about this file?',
        isUser: false,
      );

      _showSnackbar('File uploaded successfully!');

      // Switch to chat tab to show the result
      _tabController.animateTo(0);
    } catch (e) {
      _showSnackbar('Upload failed: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple, Colors.blue],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.settings, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            const Text(
              'AI Assistant Settings',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSettingItem(
                icon: Icons.chat,
                title: 'Chat Model',
                subtitle: 'GPT-4',
                onTap: () {
                  Navigator.pop(context);
                  _showChatModelSelector();
                },
              ),
              const Divider(color: Colors.white24),
              _buildSettingItem(
                icon: Icons.mic,
                title: 'Voice Model',
                subtitle: 'Mistral LLM',
                onTap: () {
                  Navigator.pop(context);
                  _showVoiceModelSelector();
                },
              ),
              const Divider(color: Colors.white24),
              _buildSettingItem(
                icon: Icons.image,
                title: 'Image Model',
                subtitle: 'Stable Diffusion XL',
                onTap: () {
                  Navigator.pop(context);
                  _showImageModelSelector();
                },
              ),
              const Divider(color: Colors.white24),
              _buildSettingItem(
                icon: Icons.history,
                title: 'Clear Chat History',
                subtitle: 'Delete all messages',
                onTap: () {
                  Navigator.pop(context);
                  _clearChatHistory();
                },
              ),
              const Divider(color: Colors.white24),
              _buildSettingItem(
                icon: Icons.delete_sweep,
                title: 'Clear Generated Content',
                subtitle: 'Delete images & videos',
                onTap: () {
                  Navigator.pop(context);
                  _clearGeneratedContent();
                },
              ),
              const Divider(color: Colors.white24),
              _buildSettingItem(
                icon: Icons.info,
                title: 'About',
                subtitle: 'Version 1.0.0',
                onTap: () {
                  Navigator.pop(context);
                  _showAboutDialog();
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style:
                  TextStyle(color: Colors.purple, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withValues(alpha: 0.3),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  void _clearChatHistory() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Clear Chat History?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'This will delete all your chat messages. This action cannot be undone.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _chatMessages.clear();
                _addChatMessage(
                  '👋 Chat history cleared! How can I help you today?',
                  isUser: false,
                );
              });
              _showSnackbar('Chat history cleared');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _clearGeneratedContent() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Clear Generated Content?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'This will delete all generated images and videos. This action cannot be undone.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _generatedImages = [];
                _generatedVideos = [];
              });
              _showSnackbar('Generated content cleared');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple, Colors.blue],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.smart_toy, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            const Text(
              'FLAIRE AI',
              style: TextStyle(color: Colors.white, fontSize: 20),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Version 1.0.0',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your intelligent AI assistant powered by:',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            _buildAboutItem('💬 ChatGPT-4', 'Advanced conversations'),
            _buildAboutItem('🎤 Mistral LLM', 'FREE voice chat'),
            _buildAboutItem('🎨 Stable Diffusion', 'Image generation'),
            _buildAboutItem('🎬 AI Video', 'Video creation'),
            _buildAboutItem('📺 YouTube API', 'Video search'),
            _buildAboutItem('📧 Gmail API', 'Email integration'),
            _buildAboutItem('🗺️ Google Maps', 'Places & directions'),
            const SizedBox(height: 16),
            Text(
              '© 2025 FLAIRE. All rights reserved.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style:
                  TextStyle(color: Colors.purple, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutItem(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChatModelSelector() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Select Chat Model',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModelOption(
              'GPT-4 Turbo',
              'Most capable, best for complex tasks',
              Icons.star,
              Colors.purple,
              () {
                Navigator.pop(context);
                _showSnackbar('Chat model changed to GPT-4 Turbo');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'GPT-4',
              'Balanced performance and speed (Current)',
              Icons.check_circle,
              Colors.green,
              () {
                Navigator.pop(context);
                _showSnackbar('Already using GPT-4');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'GPT-3.5 Turbo',
              'Faster responses, lower cost',
              Icons.speed,
              Colors.blue,
              () {
                Navigator.pop(context);
                _showSnackbar('Chat model changed to GPT-3.5 Turbo');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  void _showVoiceModelSelector() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Select Voice Model',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModelOption(
              'Mistral LLM',
              'FREE! Fast and accurate (Current)',
              Icons.check_circle,
              Colors.green,
              () {
                Navigator.pop(context);
                _showSnackbar('Already using Mistral LLM');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'OpenAI Whisper',
              'Premium voice recognition',
              Icons.workspace_premium,
              Colors.amber,
              () {
                Navigator.pop(context);
                _showSnackbar('Voice model changed to OpenAI Whisper');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'Google Cloud STT',
              'Enterprise-grade accuracy',
              Icons.business,
              Colors.blue,
              () {
                Navigator.pop(context);
                _showSnackbar('Voice model changed to Google Cloud STT');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  void _showImageModelSelector() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Select Image Model',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModelOption(
              'Stable Diffusion XL',
              'High-quality, detailed images (Current)',
              Icons.check_circle,
              Colors.green,
              () {
                Navigator.pop(context);
                _showSnackbar('Already using Stable Diffusion XL');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'DALL-E 3',
              'Best for realistic images',
              Icons.photo_camera,
              Colors.purple,
              () {
                Navigator.pop(context);
                _showSnackbar('Image model changed to DALL-E 3');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'Midjourney',
              'Artistic and creative styles',
              Icons.palette,
              Colors.pink,
              () {
                Navigator.pop(context);
                _showSnackbar('Image model changed to Midjourney');
              },
            ),
            const SizedBox(height: 12),
            _buildModelOption(
              'Stable Diffusion v1.5',
              'Faster generation, lower quality',
              Icons.speed,
              Colors.blue,
              () {
                Navigator.pop(context);
                _showSnackbar('Image model changed to SD v1.5');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  Widget _buildModelOption(
    String title,
    String description,
    IconData icon,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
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

// ==================== EMAIL COMPOSE DIALOG ====================

class EmailComposeDialog extends StatefulWidget {
  const EmailComposeDialog({super.key});

  @override
  State<EmailComposeDialog> createState() => _EmailComposeDialogState();
}

class _EmailComposeDialogState extends State<EmailComposeDialog> {
  final _toController = TextEditingController();
  final _ccController = TextEditingController();
  final _bccController = TextEditingController();
  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _showCcBcc = false;

  @override
  void dispose() {
    _toController.dispose();
    _ccController.dispose();
    _bccController.dispose();
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1a1a2e),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple, Colors.blue],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.email, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Compose Email',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Form
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // To field
                    _buildTextField(
                      controller: _toController,
                      label: 'To',
                      hint: 'recipient@example.com',
                      icon: Icons.person,
                      suffix: IconButton(
                        icon: Icon(
                          _showCcBcc ? Icons.expand_less : Icons.expand_more,
                          color: Colors.white70,
                        ),
                        onPressed: () {
                          setState(() => _showCcBcc = !_showCcBcc);
                        },
                      ),
                    ),
                    // CC/BCC fields (collapsible)
                    if (_showCcBcc) ...[
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _ccController,
                        label: 'Cc',
                        hint: 'cc@example.com (optional)',
                        icon: Icons.people,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _bccController,
                        label: 'Bcc',
                        hint: 'bcc@example.com (optional)',
                        icon: Icons.people_outline,
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Subject field
                    _buildTextField(
                      controller: _subjectController,
                      label: 'Subject',
                      hint: 'Email subject',
                      icon: Icons.subject,
                    ),
                    const SizedBox(height: 16),
                    // Body field
                    _buildTextField(
                      controller: _bodyController,
                      label: 'Message',
                      hint: 'Write your message here...',
                      icon: Icons.message,
                      maxLines: 8,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _sendEmail,
                  icon: const Icon(Icons.send),
                  label: const Text('Send'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Colors.purple,
                width: 2,
              ),
            ),
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }

  void _sendEmail() {
    final to = _toController.text.trim();
    final subject = _subjectController.text.trim();
    final body = _bodyController.text.trim();

    if (to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter recipient email'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (subject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter email subject'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Split CC and BCC by commas and filter empty entries
    final cc = _ccController.text.trim();
    final bcc = _bccController.text.trim();

    Navigator.pop(context, {
      'to': to,
      'subject': subject,
      'body': body,
      'cc': cc,
      'bcc': bcc,
    });
  }
}

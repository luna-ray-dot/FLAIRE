import 'package:flutter/material.dart';
import 'package:flaire/services/free_voice_chat_service.dart';
import 'package:flaire/widgets/animated_waveform.dart';
import 'package:flaire/utils/logger.dart';
import 'package:flaire/theme/app_theme.dart';
import 'package:flaire/utils/theme_helper.dart';

/// AI Voice Chat Screen with Animated Waveforms
/// Uses FREE architecture:
/// - Local STT (speech_to_text)
/// - Free Hugging Face LLM (Mistral)
/// - Local TTS (flutter_tts)
class AIVoiceChatScreen extends StatefulWidget {
  const AIVoiceChatScreen({super.key});

  @override
  State<AIVoiceChatScreen> createState() => _AIVoiceChatScreenState();
}

class _AIVoiceChatScreenState extends State<AIVoiceChatScreen>
    with TickerProviderStateMixin {
  final FreeVoiceChatService _voiceService = FreeVoiceChatService();
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();

  bool _isInitialized = false;
  String _status = 'Ready';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      await _voiceService.initialize();
      setState(() {
        _isInitialized = true;
        _status = 'Ready to chat';
      });
    } catch (e) {
      Logger.error('Failed to initialize voice service: $e');
      setState(() {
        _status = 'Initialization failed';
      });
    }
  }

  @override
  void dispose() {
    _voiceService.dispose();
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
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
              _buildTabs(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildVoiceChatTab(),
                    _buildChatHistoryTab(),
                    _buildSettingsTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.2),
            context.infoColor.withValues(alpha: 0.1),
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
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryColor, context.infoColor],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.5),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(Icons.record_voice_over, color: context.onPrimaryColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Voice Assistant',
                  style: TextStyle(
                    color: context.overlayTextColor,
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
                        color: _isInitialized
                            ? AppTheme.successColor
                            : context.warningColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (_isInitialized
                                    ? AppTheme.successColor
                                    : context.warningColor)
                                .withValues(alpha: 0.5),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _status,
                      style: TextStyle(
                        color: context.overlayTextColor.withValues(alpha: 0.7),
                        fontSize: 14,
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

  Widget _buildTabs() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.dividerColor,
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorColor: AppTheme.primaryColor,
        indicatorWeight: 3,
        labelColor: context.overlayTextColor,
        unselectedLabelColor: context.overlayTextColor.withValues(alpha: 0.5),
        tabs: const [
          Tab(
            icon: Icon(Icons.mic),
            text: 'Voice Chat',
          ),
          Tab(
            icon: Icon(Icons.chat_bubble),
            text: 'History',
          ),
          Tab(
            icon: Icon(Icons.settings),
            text: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceChatTab() {
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty ? _buildEmptyState() : _buildChatMessages(),
        ),
        _buildWaveformSection(),
        _buildControlButtons(),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryColor.withValues(alpha: 0.3),
                  context.infoColor.withValues(alpha: 0.3),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.mic_none,
              size: 80,
              color: context.overlayIconColor,
            ),
          ),
          const SizedBox(height: 30),
          Text(
            'Tap to start talking',
            style: TextStyle(
              color: context.overlayTextColor.withValues(alpha: 0.9),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Your voice will be converted to text\nand sent to AI for response',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.overlayTextColor.withValues(alpha: 0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 30),
          _buildFeaturesList(),
        ],
      ),
    );
  }

  Widget _buildFeaturesList() {
    final features = [
      '🎤 Local Speech Recognition',
      '🤖 Free Hugging Face AI',
      '🔊 Text-to-Speech Output',
      '📱 Works Completely Free!',
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.dividerColor,
          width: 1,
        ),
      ),
      child: Column(
        children: features.map((feature) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Text(
                  feature.split(' ')[0],
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    feature.substring(feature.indexOf(' ') + 1),
                    style: TextStyle(
                      color: context.overlayTextColor.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChatMessages() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isUser
                ? [const Color(0xFF6366F1), const Color(0xFF8B5CF6)]
                : [
                    context.surfaceColor.withValues(alpha: 0.1),
                    context.surfaceColor.withValues(alpha: 0.05)
                  ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: context.dividerColor.withValues(alpha: isUser ? 0.3 : 0.1),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (isUser ? AppTheme.primaryColor : context.infoColor)
                  .withValues(alpha: 0.2),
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
                  color: context.overlayIconColor.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 8),
                Text(
                  isUser ? 'You' : 'AI',
                  style: TextStyle(
                    color: context.overlayTextColor.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message.text,
              style: TextStyle(
                color: context.overlayTextColor,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _formatTime(message.timestamp),
              style: TextStyle(
                color: context.overlayTextColor.withValues(alpha: 0.5),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaveformSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(
            color: context.dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Input waveform (when user speaks)
          Row(
            children: [
              CircularWaveformIndicator(
                levelStream: _voiceService.inputLevelStream,
                color: AppTheme.successColor,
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
                        color: context.overlayTextColor.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedWaveform(
                      waveformStream: _voiceService.inputWaveformStream,
                      color: AppTheme.successColor,
                      height: 60,
                      isActive: _voiceService.isListening,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Output waveform (when AI speaks)
          Row(
            children: [
              CircularWaveformIndicator(
                levelStream: _voiceService.outputLevelStream,
                color: AppTheme.primaryColor,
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
                        color: context.overlayTextColor.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedWaveform(
                      waveformStream: _voiceService.outputWaveformStream,
                      color: AppTheme.primaryColor,
                      height: 60,
                      isActive: _voiceService.isSpeaking,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons() {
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
          _buildActionButton(
            icon: Icons.mic,
            label: 'Talk',
            color: AppTheme.successColor,
            onPressed: _startVoiceChat,
            isLoading: _voiceService.isListening,
          ),
          _buildActionButton(
            icon: Icons.stop,
            label: 'Stop',
            color: AppTheme.errorColor,
            onPressed: _stopAll,
          ),
          _buildActionButton(
            icon: Icons.delete_outline,
            label: 'Clear',
            color: context.warningColor,
            onPressed: _clearMessages,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(context.onPrimaryColor),
                    ),
                  )
                : Icon(icon, color: context.onPrimaryColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: context.onPrimaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatHistoryTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80,
            color: context.overlayIconColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            'Chat History',
            style: TextStyle(
              color: context.overlayTextColor.withValues(alpha: 0.7),
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your conversation history will appear here',
            style: TextStyle(
              color: context.overlayTextColor.withValues(alpha: 0.5),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSettingCard(
          title: 'Free AI Model',
          subtitle: 'Hugging Face Mistral-7B',
          icon: Icons.psychology,
          color: AppTheme.primaryColor,
        ),
        _buildSettingCard(
          title: 'Speech Recognition',
          subtitle: 'Local device processing',
          icon: Icons.mic,
          color: AppTheme.successColor,
        ),
        _buildSettingCard(
          title: 'Text-to-Speech',
          subtitle: 'Flutter TTS engine',
          icon: Icons.volume_up,
          color: context.infoColor,
        ),
        _buildSettingCard(
          title: 'Cost',
          subtitle: '100% Free! No API costs',
          icon: Icons.attach_money,
          color: context.warningColor,
        ),
      ],
    );
  }

  Widget _buildSettingCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.2),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.dividerColor,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: context.overlayIconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.overlayTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: context.overlayTextColor.withValues(alpha: 0.6),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Actions ====================

  Future<void> _startVoiceChat() async {
    if (!_isInitialized) {
      _showSnackbar('Please wait for initialization');
      return;
    }

    setState(() => _status = 'Listening...');

    try {
      // Voice chat cycle: Listen → AI → Speak
      final response = await _voiceService.voiceChatCycle();

      // Add messages to chat
      if (_messages.isNotEmpty) {
        final lastMessage = _messages.last;
        if (!lastMessage.isUser) {
          // Add user message
          _addMessage(lastMessage.text, isUser: true);
        }
      }

      _addMessage(response, isUser: false);

      setState(() => _status = 'Ready to chat');
    } catch (e) {
      Logger.error('Error in voice chat: $e');
      setState(() => _status = 'Error occurred');
      _showSnackbar('Failed to process voice chat');
    }
  }

  void _addMessage(String text, {required bool isUser}) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: isUser,
        timestamp: DateTime.now(),
      ));
    });

    // Auto-scroll to bottom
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

  Future<void> _stopAll() async {
    await _voiceService.stopListening();
    await _voiceService.stopSpeaking();
    setState(() => _status = 'Ready to chat');
  }

  void _clearMessages() {
    setState(() {
      _messages.clear();
      _status = 'Ready to chat';
    });
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

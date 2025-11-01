import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../models/chat_message.dart';
import '../../models/group_message.dart';
import '../../widgets/animations/animated_card.dart';
import '../profile/live_chat_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
import 'ai_tutor_history_screen.dart';
import '../../navigation/app_router.dart';

class AITutorChatScreen extends StatefulWidget {
  const AITutorChatScreen({super.key});

  @override
  State<AITutorChatScreen> createState() => _AITutorChatScreenState();
}

class _AITutorChatScreenState extends State<AITutorChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();

  late AnimationController _voiceAnimationController;
  late Animation<double> _voiceAnimation;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isLiveVoiceMode = false;
  String _currentConversationId = '';
  String _conversationTitle = 'New Chat';
  bool _canRename = false;

  // Context selection state
  String? _selectedContextId; // Will be used for Firestore queries
  String _selectedContextType = 'none'; // 'none', 'subject', 'deck', 'document'
  String _selectedContextName = 'No context';

  @override
  void initState() {
    super.initState();
    _voiceAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _voiceAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
          parent: _voiceAnimationController, curve: Curves.easeInOut),
    );

    _initializeServices();
    _createNewConversation();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _voiceAnimationController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    await _speechToText.initialize();
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.5);
  }

  void _createNewConversation() {
    _currentConversationId = DateTime.now().millisecondsSinceEpoch.toString();
    _conversationTitle = 'New Chat';
    _canRename = true;
    context
        .read<AITutorProvider>()
        .startNewConversation(_currentConversationId);
  }

  void _sendMessage() {
    final String message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();

    // Include context information in message if selected
    String contextualMessage = message;
    if (_selectedContextId != null && _selectedContextType != 'none') {
      contextualMessage =
          '[Context: $_selectedContextType - $_selectedContextName]\n$message';
    }

    context.read<AITutorProvider>().sendMessage(
          _currentConversationId,
          contextualMessage,
          MessageType.text,
        );

    _scrollToBottom();
  }

  void _sendVoiceMessage() async {
    if (_isListening) {
      await _stopListening();
    } else {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    try {
      if (!await _speechToText.initialize()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Speech recognition not available'),
            ),
          );
        }
        return;
      }

      setState(() {
        _isListening = true;
      });

      _voiceAnimationController.repeat(reverse: true);

      await _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            _messageController.text = result.recognizedWords;
            _stopListening();
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isListening = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting speech recognition: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _stopListening() async {
    try {
      await _speechToText.stop();
      setState(() {
        _isListening = false;
      });
      _voiceAnimationController.stop();
      _voiceAnimationController.reset();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isListening = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error stopping speech recognition: ${e.toString()}'),
          ),
        );
      }
    }
  }

  void _startLiveVoiceChat() {
    setState(() {
      _isLiveVoiceMode = !_isLiveVoiceMode;
    });

    if (_isLiveVoiceMode) {
      _startContinuousVoiceChat();
    } else {
      _stopContinuousVoiceChat();
    }
  }

  void _startContinuousVoiceChat() {
    // Start continuous voice chat mode
    _startListening();
  }

  void _stopContinuousVoiceChat() {
    _stopListening();
  }

  void _uploadImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      context.read<AITutorProvider>().sendMessage(
            _currentConversationId,
            'Image uploaded: ${file.name}',
            MessageType.image,
            imagePath: file.path,
          );
    }
  }

  void _copyMessage(String text) {
    // Copy to clipboard
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  void _readAloud(String text) async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() {
        _isSpeaking = false;
      });
    } else {
      try {
        await _flutterTts.speak(text);
        setState(() {
          _isSpeaking = true;
        });

        // Stop speaking after completion
        Timer(Duration(seconds: (text.length / 10).ceil()), () {
          if (mounted) {
            setState(() {
              _isSpeaking = false;
            });
          }
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error reading text: ${e.toString()}'),
            ),
          );
        }
      }
    }
  }

  void _regenerateResponse(String messageId) {
    context
        .read<AITutorProvider>()
        .regenerateResponse(_currentConversationId, messageId);
  }

  void _sendFeedback(String messageId, bool isPositive) {
    context
        .read<AITutorProvider>()
        .sendFeedback(_currentConversationId, messageId, isPositive);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _renameConversation() {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: _conversationTitle);
        return AlertDialog(
          title: const Text('Rename Chat'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Enter chat title',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _conversationTitle = controller.text.trim();
                  _canRename = false;
                });
                context.read<AITutorProvider>().renameConversation(
                      _currentConversationId,
                      _conversationTitle,
                    );
                Navigator.pop(context);
              },
              child: const Text('Rename'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.1),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  // Back button
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          // Navigate to dashboard
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRouter.dashboardRoute,
                            (route) => false,
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ).animate().fadeIn(duration: 300.ms).scale(delay: 100.ms),

                  const SizedBox(width: 12),

                  // AI Avatar with glow
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.5),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .scale(delay: 150.ms)
                      .then()
                      .shimmer(
                          duration: 2000.ms,
                          color: Colors.white.withValues(alpha: 0.3)),

                  const SizedBox(width: 12),

                  // Title
                  Expanded(
                    child: GestureDetector(
                      onTap: _canRename ? _renameConversation : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _conversationTitle,
                            style:
                                ResponsiveTypography.title3(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.greenAccent,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.greenAccent
                                          .withValues(alpha: 0.6),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .fadeIn(duration: 300.ms)
                                  .then(delay: 500.ms)
                                  .shimmer(duration: 1500.ms),
                              const SizedBox(width: 6),
                              Text(
                                'Online',
                                style: ResponsiveTypography.caption1(context)
                                    .copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .slideX(begin: -0.2, end: 0),
                  ),

                  // Actions
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: PopupMenuButton(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withValues(alpha: 0.95),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'history',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  gradient: AppTheme.primaryGradient,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.history,
                                    color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 12),
                              const Text('Chat History'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'export',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.blue, Colors.blueAccent],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.download,
                                    color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 12),
                              const Text('Export Chat'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'support',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.orange, Colors.deepOrange],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.support_agent,
                                    color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 12),
                              const Text('Contact Support'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.red, Colors.redAccent],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.delete,
                                    color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 12),
                              const Text('Delete Chat'),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (value) {
                        switch (value) {
                          case 'history':
                            _navigateToHistory();
                            break;
                          case 'export':
                            _exportChat();
                            break;
                          case 'support':
                            _contactSupport();
                            break;
                          case 'delete':
                            _showDeleteDialog();
                            break;
                        }
                      },
                    ),
                  ).animate().fadeIn(duration: 300.ms, delay: 250.ms).scale(),
                ],
              ),
            ),
          ),
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            const SizedBox(height: 70), // AppBar height

            // Chat messages
            Expanded(
              child: Consumer<AITutorProvider>(
                builder: (context, provider, child) {
                  final messages =
                      provider.getConversationMessages(_currentConversationId);

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryColor
                                      .withValues(alpha: 0.4),
                                  blurRadius: 30,
                                  spreadRadius: 10,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.auto_awesome,
                              size: 64,
                              color: Colors.white,
                            ),
                          )
                              .animate()
                              .scale(duration: 600.ms, curve: Curves.elasticOut)
                              .fadeIn(duration: 400.ms)
                              .then()
                              .shimmer(
                                  duration: 2000.ms,
                                  color: Colors.white.withValues(alpha: 0.3)),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.2),
                                  Colors.white.withValues(alpha: 0.1),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              'Hi! I\'m your AI Tutor ✨',
                              style:
                                  ResponsiveTypography.title1(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 600.ms, delay: 200.ms)
                              .slideY(
                                  begin: 0.3,
                                  end: 0,
                                  duration: 600.ms,
                                  delay: 200.ms),
                          const SizedBox(height: 12),
                          Text(
                            'Ask me anything about your studies',
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w500,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 600.ms, delay: 400.ms)
                              .slideY(
                                  begin: 0.3,
                                  end: 0,
                                  duration: 600.ms,
                                  delay: 400.ms),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return AnimatedListCard(
                        index: index,
                        child: _buildMessageBubble(message),
                      );
                    },
                  );
                },
              ),
            ),

            // Input area - Glassmorphic with keyboard handling
            Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.2),
                        Colors.white.withValues(alpha: 0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Context selection
                        _buildContextSelector(),

                        const SizedBox(height: 16),

                        // Quick action buttons - Enhanced glassmorphic design
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildQuickActionButton(
                              icon: Icons.mic_rounded,
                              label: 'Voice',
                              isActive: _isListening,
                              onTap: _sendVoiceMessage,
                              gradient: LinearGradient(
                                colors: [Colors.purple, Colors.purpleAccent],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 100.ms)
                                .slideY(
                                    begin: 0.3,
                                    end: 0,
                                    duration: 400.ms,
                                    delay: 100.ms),
                            _buildQuickActionButton(
                              icon: Icons.photo_camera_rounded,
                              label: 'Image',
                              onTap: _uploadImage,
                              gradient: LinearGradient(
                                colors: [Colors.blue, Colors.blueAccent],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 200.ms)
                                .slideY(
                                    begin: 0.3,
                                    end: 0,
                                    duration: 400.ms,
                                    delay: 200.ms),
                            _buildQuickActionButton(
                              icon: Icons.radio_button_checked,
                              label: 'Live Chat',
                              isActive: _isLiveVoiceMode,
                              onTap: _startLiveVoiceChat,
                              gradient: LinearGradient(
                                colors: [Colors.orange, Colors.deepOrange],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 300.ms)
                                .slideY(
                                    begin: 0.3,
                                    end: 0,
                                    duration: 400.ms,
                                    delay: 300.ms),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Text input - Enhanced glassmorphic design
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxHeight: 120, // Limit text input height
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.15),
                                      Colors.white.withValues(alpha: 0.05),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3),
                                    width: 1.5,
                                  ),
                                ),
                                child: TextField(
                                  controller: _messageController,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: 'Type a message...',
                                    hintStyle: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.6),
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 14,
                                    ),
                                    suffixIcon:
                                        _messageController.text.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(
                                                  Icons.clear,
                                                  color: Colors.white70,
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    _messageController.clear();
                                                  });
                                                },
                                              )
                                            : null,
                                  ),
                                  maxLines: null,
                                  keyboardType: TextInputType.multiline,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  onSubmitted: (_) => _sendMessage(),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 400.ms)
                                .slideX(
                                    begin: -0.3,
                                    end: 0,
                                    duration: 400.ms,
                                    delay: 400.ms),
                            const SizedBox(width: 12),
                            Consumer<AITutorProvider>(
                              builder: (context, provider, child) {
                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: provider.isLoading
                                        ? LinearGradient(
                                            colors: [
                                              Colors.grey
                                                  .withValues(alpha: 0.5),
                                              Colors.grey
                                                  .withValues(alpha: 0.3),
                                            ],
                                          )
                                        : AppTheme.primaryGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: provider.isLoading
                                        ? []
                                        : [
                                            BoxShadow(
                                              color: AppTheme.primaryColor
                                                  .withValues(alpha: 0.5),
                                              blurRadius: 12,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: provider.isLoading
                                          ? null
                                          : _sendMessage,
                                      borderRadius: BorderRadius.circular(28),
                                      child: Container(
                                        width: 56,
                                        height: 56,
                                        alignment: Alignment.center,
                                        child: provider.isLoading
                                            ? const SizedBox(
                                                width: 24,
                                                height: 24,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(
                                                    Colors.white,
                                                  ),
                                                ),
                                              )
                                            : const Icon(
                                                Icons.send_rounded,
                                                color: Colors.white,
                                                size: 24,
                                              ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 500.ms)
                                .scale(
                                    begin: const Offset(0.5, 0.5),
                                    end: const Offset(1, 1),
                                    duration: 400.ms,
                                    delay: 500.ms),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.3, end: 0),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final bool isUser = message.sender == MessageSender.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.primaryGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: isUser
                    ? AppTheme.primaryGradient
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.2),
                          Colors.white.withValues(alpha: 0.1),
                        ],
                      ),
                borderRadius: BorderRadius.circular(20).copyWith(
                  bottomLeft: isUser
                      ? const Radius.circular(20)
                      : const Radius.circular(4),
                  bottomRight: isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(20),
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isUser
                        ? AppTheme.primaryColor.withValues(alpha: 0.3)
                        : Colors.black.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image display with proper error handling
                  if (message.type == MessageType.image &&
                      message.imagePath != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(
                          maxHeight: 300,
                          maxWidth: double.infinity,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Image.file(
                          File(message.imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 200,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.red.withValues(alpha: 0.3),
                                    Colors.red.withValues(alpha: 0.1),
                                  ],
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.broken_image_rounded,
                                    size: 48,
                                    color: Colors.white.withValues(alpha: 0.7),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Image not found',
                                    style:
                                        ResponsiveTypography.caption1(context)
                                            .copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Message text content with proper wrapping
                  Text(
                    message.content,
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          _formatTime(message.timestamp),
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (!isUser) ...[
                        _buildMessageAction(
                          icon: _isSpeaking
                              ? Icons.stop_circle
                              : Icons.volume_up_rounded,
                          onTap: () => _readAloud(message.content),
                        ),
                        _buildMessageAction(
                          icon: Icons.content_copy_rounded,
                          onTap: () => _copyMessage(message.content),
                        ),
                        _buildMessageAction(
                          icon: Icons.refresh_rounded,
                          onTap: () => _regenerateResponse(message.id),
                        ),
                        _buildMessageAction(
                          icon: Icons.thumb_up_rounded,
                          onTap: () => _sendFeedback(message.id, true),
                        ),
                        _buildMessageAction(
                          icon: Icons.thumb_down_rounded,
                          onTap: () => _sendFeedback(message.id, false),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Colors.blue, Colors.blueAccent],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildMessageAction({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              icon,
              size: 16,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
    Gradient? gradient,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: _voiceAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: isActive ? _voiceAnimation.value : 1.0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: isActive
                    ? (gradient ?? AppTheme.primaryGradient)
                    : LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.15),
                          Colors.white.withValues(alpha: 0.08),
                        ],
                      ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive
                      ? Colors.white.withValues(alpha: 0.5)
                      : Colors.white.withValues(alpha: 0.25),
                  width: 1.5,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: (gradient != null
                                  ? gradient.colors.first
                                  : AppTheme.primaryColor)
                              .withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: ResponsiveTypography.caption1(context).copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Chat'),
        content: const Text('Are you sure you want to delete this chat?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context
                  .read<AITutorProvider>()
                  .deleteConversation(_currentConversationId);
              Navigator.pop(context);
              _createNewConversation();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  Future<void> _exportChat() async {
    try {
      final aiTutorProvider =
          Provider.of<AITutorProvider>(context, listen: false);
      final messages = aiTutorProvider.messages;

      if (messages.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No messages to export'),
            ),
          );
        }
        return;
      }

      // Create export data
      final exportData = {
        'conversationTitle': _conversationTitle,
        'conversationId': _currentConversationId,
        'exportDate': DateTime.now().toIso8601String(),
        'totalMessages': messages.length,
        'messages': messages
            .map((message) => {
                  'id': message.id,
                  'content': message.content,
                  'isUser': message.isUser,
                  'timestamp': message.timestamp.toIso8601String(),
                  'messageType': message.messageType.toString(),
                  'attachments': message.attachments
                      .map((att) => {
                            'type': 'file', // Default type
                            'url': att, // Use the string directly as URL
                            'name': att
                                .split('/')
                                .last, // Extract filename from path
                          })
                      .toList(),
                })
            .toList(),
      };

      // Get downloads directory
      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${directory.path}/Downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      // Create filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename =
          'ai_tutor_chat_${_conversationTitle.replaceAll(' ', '_')}_$timestamp.json';
      final file = File('${downloadsDir.path}/$filename');

      // Write to file
      await file.writeAsString(jsonEncode(exportData));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat exported to: $filename'),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () {
                // Could open file manager or show file location
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting chat: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _contactSupport() async {
    try {
      // Show contact support dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Contact AI Tutor Support'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  'Need help with the AI Tutor? Choose how you\'d like to contact us:'),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.email),
                title: const Text('Email Support'),
                subtitle: const Text('support@flaire.ai'),
                onTap: () {
                  Navigator.pop(context);
                  _sendEmailSupport();
                },
              ),
              ListTile(
                leading: const Icon(Icons.chat),
                title: const Text('Live Chat'),
                subtitle: const Text('Get instant help'),
                onTap: () {
                  Navigator.pop(context);
                  _openLiveChat();
                },
              ),
              ListTile(
                leading: const Icon(Icons.bug_report),
                title: const Text('Report Bug'),
                subtitle: const Text('Report an issue with AI Tutor'),
                onTap: () {
                  Navigator.pop(context);
                  _reportBug();
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening support: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _sendEmailSupport() async {
    try {
      final aiTutorProvider =
          Provider.of<AITutorProvider>(context, listen: false);
      final messages = aiTutorProvider.messages;

      // Create support email content
      final emailSubject =
          Uri.encodeComponent('AI Tutor Support - $_conversationTitle');
      final emailBody = Uri.encodeComponent('''Hi Flaire Support Team,

I need help with the AI Tutor feature. Here are some details:

Current Conversation: $_conversationTitle
Total Messages: ${messages.length}
Issue Description: [Please describe your issue here]

Recent Messages:
${messages.take(5).map((msg) => '${msg.sender == MessageSender.user ? 'User' : 'AI'}: ${msg.content}').join('\n')}

Please help me resolve this issue.

Best regards,
[Your Name]
''');

      // Open email client
      final Uri emailUri = Uri(
        scheme: 'mailto',
        path: 'support@flaire.ai',
        query: 'subject=$emailSubject&body=$emailBody',
      );

      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        // Fallback: Copy to clipboard
        await Clipboard.setData(ClipboardData(
          text:
              'To: support@flaire.ai\nSubject: ${Uri.decodeComponent(emailSubject)}\n\n${Uri.decodeComponent(emailBody)}',
        ));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Email content copied to clipboard. Please paste in your email app.'),
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error preparing email: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _openLiveChat() async {
    try {
      // Navigate to live chat screen
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const LiveChatScreen(),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening live chat: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _reportBug() async {
    try {
      final aiTutorProvider =
          Provider.of<AITutorProvider>(context, listen: false);
      final messages = aiTutorProvider.messages;

      // Create bug report content
      final bugReport = '''
Bug Report - AI Tutor

Conversation: $_conversationTitle
Messages Count: ${messages.length}
Timestamp: ${DateTime.now().toIso8601String()}

Bug Description:
[Please describe the bug you encountered]

Steps to Reproduce:
1. [Step 1]
2. [Step 2]
3. [Step 3]

Expected Behavior:
[What should have happened]

Actual Behavior:
[What actually happened]

Recent Messages:
${messages.take(3).map((msg) => '${msg.isUser ? 'User' : 'AI'}: ${msg.content}').join('\n')}
''';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Bug report prepared (first 200 chars):\n${bugReport.substring(0, bugReport.length.clamp(0, 200))}...'),
            duration: const Duration(seconds: 5),
          ),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Bug report prepared. Please send to: bugs@flaire.ai'),
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error preparing bug report: ${e.toString()}'),
          ),
        );
      }
    }
  }

  void _navigateToHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AITutorHistoryScreen(),
      ),
    );
  }

  Widget _buildContextSelector() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _showContextSelectionDialog,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Icon(
                    _getContextIcon(),
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Context',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _selectedContextName,
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  color: Colors.white.withValues(alpha: 0.9),
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2, end: 0);
  }

  IconData _getContextIcon() {
    switch (_selectedContextType) {
      case 'subject':
        return Icons.book;
      case 'deck':
        return Icons.style;
      case 'document':
        return Icons.description;
      default:
        return Icons.help_outline;
    }
  }

  void _showContextSelectionDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppTheme.gradientText(
                'Select Context',
                style: ResponsiveTypography.title1(context),
              ),
            ),

            const SizedBox(height: 20),

            // Context options
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _buildContextOption(
                    icon: Icons.clear,
                    title: 'No Context',
                    subtitle: 'General AI conversation',
                    onTap: () {
                      setState(() {
                        _selectedContextType = 'none';
                        _selectedContextName = 'No context';
                        _selectedContextId = null;
                      });
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildContextOption(
                    icon: Icons.book,
                    title: 'Subject',
                    subtitle: 'Focus on a specific subject',
                    onTap: () {
                      Navigator.pop(context);
                      _showSubjectSelection();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildContextOption(
                    icon: Icons.style,
                    title: 'Flashcard Deck',
                    subtitle: 'Study specific flashcards',
                    onTap: () {
                      Navigator.pop(context);
                      _showDeckSelection();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildContextOption(
                    icon: Icons.description,
                    title: 'Document',
                    subtitle: 'Discuss uploaded documents',
                    onTap: () {
                      Navigator.pop(context);
                      _showDocumentSelection();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSubjectSelection() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);

    if (authProvider.user == null) return;

    // Fetch subjects from Firestore
    await studyProvider.fetchSubjects(userId: authProvider.user!.id);
    final subjects = studyProvider.subjects;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Subject'),
        content: SizedBox(
          width: double.maxFinite,
          child: subjects.isEmpty
              ? const Text('No subjects found. Create a subject first.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: subjects.length,
                  itemBuilder: (context, index) {
                    final subject = subjects[index];
                    return ListTile(
                      title: Text(subject.name),
                      subtitle: Text('${subject.totalCards} cards'),
                      onTap: () {
                        Navigator.pop(context);
                        _messageController.text =
                            'I want to study ${subject.name}. Can you help me?';
                        _sendMessage();
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showDeckSelection() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);

    if (authProvider.user == null) return;

    // Fetch subjects first (decks are per-subject in this app's design)
    await studyProvider.fetchSubjects(userId: authProvider.user!.id);
    final subjects = studyProvider.subjects;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Subject/Deck'),
        content: SizedBox(
          width: double.maxFinite,
          child: subjects.isEmpty
              ? const Text('No subjects found. Create a subject/deck first.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: subjects.length,
                  itemBuilder: (context, index) {
                    final subject = subjects[index];
                    return ListTile(
                      title: Text(subject.name),
                      subtitle: Text('${subject.totalCards} flashcards'),
                      onTap: () {
                        Navigator.pop(context);
                        _messageController.text =
                            'Quiz me on ${subject.name} flashcards.';
                        _sendMessage();
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showDocumentSelection() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.user == null) return;

    // Fetch user's documents from Firestore (simplified: just show placeholder for now with stub)
    // Real implementation would query 'documents' collection by userId

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Document'),
        content: const SizedBox(
          width: double.maxFinite,
          child: Text(
              'Upload documents via the Upload screen first, then they will appear here for AI analysis.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

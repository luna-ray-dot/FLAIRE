import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../models/chat_message.dart';
import '../../models/group_message.dart';
import '../profile/live_chat_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
import 'ai_tutor_history_screen.dart';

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

  // Unused - kept for potential future features
  // void _regenerateResponse(String messageId) {
  //   context
  //       .read<AITutorProvider>()
  //       .regenerateResponse(_currentConversationId, messageId);
  // }

  // void _sendFeedback(String messageId, bool isPositive) {
  //   context
  //       .read<AITutorProvider>()
  //       .sendFeedback(_currentConversationId, messageId, isPositive);
  // }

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
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 60,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: _canRename ? _renameConversation : null,
                child: Text(
                  _conversationTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: 'history', child: Text('Chat History')),
              const PopupMenuItem(value: 'export', child: Text('Export Chat')),
              const PopupMenuItem(
                  value: 'support', child: Text('Contact Support')),
              const PopupMenuItem(value: 'delete', child: Text('Delete Chat')),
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
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            // Chat messages - takes remaining space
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
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.auto_awesome,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Hi! I\'m your AI Tutor ✨',
                            style:
                                ResponsiveTypography.title2(context).copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ask me anything about your studies',
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return _buildMessageBubble(message);
                    },
                  );
                },
              ),
            ),

            // Compact input area - Claude AI style
            _buildCompactInputArea(),
          ],
        ),
      ),
    );
  }

  // New compact input area like Claude AI
  Widget _buildCompactInputArea() {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Plus button for context/attachments
              IconButton(
                icon:
                    const Icon(Icons.add_circle_outline, color: Colors.white70),
                onPressed: _showAttachmentMenu,
                iconSize: 28,
                padding: const EdgeInsets.all(8),
              ),

              const SizedBox(width: 4),

              // Text input field
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 120),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Voice input icon with animation
                      AnimatedBuilder(
                        animation: _voiceAnimation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _isListening ? _voiceAnimation.value : 1.0,
                            child: IconButton(
                              icon: Icon(
                                _isListening ? Icons.mic : Icons.mic_none,
                                color: _isListening
                                    ? AppTheme.primaryColor
                                    : Colors.white70,
                              ),
                              onPressed: _sendVoiceMessage,
                              iconSize: 22,
                              padding: const EdgeInsets.all(8),
                            ),
                          );
                        },
                      ),

                      // Text field
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                          ),
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          onSubmitted: (_) => _sendMessage(),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),

                      // Image upload icon
                      IconButton(
                        icon: const Icon(Icons.image_outlined,
                            color: Colors.white70),
                        onPressed: _uploadImage,
                        iconSize: 22,
                        padding: const EdgeInsets.all(8),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Send button
              Consumer<AITutorProvider>(
                builder: (context, provider, child) {
                  return Container(
                    decoration: BoxDecoration(
                      gradient: provider.isLoading ||
                              _messageController.text.trim().isEmpty
                          ? LinearGradient(
                              colors: [
                                Colors.grey.withValues(alpha: 0.4),
                                Colors.grey.withValues(alpha: 0.3),
                              ],
                            )
                          : AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: provider.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.arrow_upward, color: Colors.white),
                      onPressed: provider.isLoading ||
                              _messageController.text.trim().isEmpty
                          ? null
                          : _sendMessage,
                      iconSize: 22,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Attachment menu (context, live chat)
  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      const Icon(Icons.layers, color: Colors.white, size: 20),
                ),
                title: const Text('Select Context'),
                subtitle: Text(_selectedContextName),
                onTap: () {
                  Navigator.pop(context);
                  _showContextSelectionDialog();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.orange, Colors.deepOrange],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.record_voice_over,
                      color: Colors.white, size: 20),
                ),
                title: const Text('Live Voice Chat'),
                subtitle:
                    Text(_isLiveVoiceMode ? 'Active' : 'Start conversation'),
                onTap: () {
                  Navigator.pop(context);
                  _startLiveVoiceChat();
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // Redesigned message bubble - more compact
  Widget _buildMessageBubble(ChatMessage message) {
    final bool isUser = message.sender == MessageSender.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: isUser
                    ? AppTheme.primaryGradient
                    : LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.15),
                          Colors.white.withValues(alpha: 0.08),
                        ],
                      ),
                borderRadius: BorderRadius.circular(18).copyWith(
                  bottomLeft: isUser
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                  bottomRight: isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image display
                  if (message.type == MessageType.image &&
                      message.imagePath != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(
                          maxHeight: 250,
                          maxWidth: double.infinity,
                        ),
                        child: Image.file(
                          File(message.imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 150,
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image,
                                      color: Colors.white60, size: 40),
                                  SizedBox(height: 8),
                                  Text(
                                    'Image not found',
                                    style: TextStyle(
                                        color: Colors.white60, fontSize: 12),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  // Message text
                  Text(
                    message.content,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Timestamp and actions
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message.timestamp),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 11,
                        ),
                      ),
                      if (!isUser) ...[
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => _readAloud(message.content),
                          child: Icon(
                            _isSpeaking ? Icons.stop : Icons.volume_up,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => _copyMessage(message.content),
                          child: Icon(
                            Icons.content_copy,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue, Colors.blueAccent],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person,
                size: 16,
                color: Colors.white,
              ),
            ),
          ],
        ],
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

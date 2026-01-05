import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:path_provider/path_provider.dart';
import '../models/ai_chat_message.dart';
import '../services/premium_ai_service.dart';
import '../services/chat_history_service.dart';
import '../services/voice_service.dart';
import '../services/background_task_service.dart';
import '../services/web_search_service.dart';
import '../services/gmail_service.dart';
import '../services/gemini_service.dart';
import '../services/ai/diagram_necessity_analyzer.dart';
import '../services/ai/claude_service.dart';
import '../services/embedding_service.dart';
import '../helpers/static_maps_helper.dart';
import '../config/environment_config.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/enhanced_video_player.dart';
import '../widgets/voice_input_button.dart';
import '../widgets/message_actions.dart';
import '../widgets/chat_history_drawer.dart';
import '../utils/logger.dart';
import '../l10n/app_localizations.dart';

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
  final GmailService _gmailService = GmailService();
  final GeminiService _geminiService = GeminiService();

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

    final l10n = AppLocalizations.of(context);
    final conversationId = await _historyService.createConversation(
      title: l10n?.newConversation ?? 'New Conversation',
    );

    setState(() {
      _currentConversationId = conversationId;
    });

    // Add welcome message
    final welcomeMessage = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content:
          '${l10n?.welcomeAiAssistant ?? 'Hello! I\'m your FLAIRE AI assistant. I can help you with:'}\n\n'
          '${l10n?.aiCapabilities ?? '🎨 Generate images and videos\n🌐 Search the internet\n📧 Manage your Gmail\n🗺️ Find locations on Google Maps\n🎙️ Voice conversations'}\n\n'
          '${l10n?.howCanIAssist ?? 'How can I assist you today?'}',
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

      // 🧠 INTELLIGENT DIAGRAM SUGGESTION - Analyze if response would benefit from a visual
      _analyzeForDiagramSuggestion(
        userQuery: text,
        responseContent: response,
      );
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

  /// 🧠 Analyze AI response to determine if a diagram would enhance understanding
  /// Uses intelligent DiagramNecessityAnalyzer for smart decisions
  Future<void> _analyzeForDiagramSuggestion({
    required String userQuery,
    required String responseContent,
  }) async {
    // Don't analyze very short responses
    if (responseContent.length < 100) return;

    try {
      final contentToAnalyze = '''
User Question: $userQuery

AI Response: $responseContent
''';

      final contentItem = {
        'question': userQuery,
        'answer': responseContent,
        'subject': 'General',
        'topic': 'Premium AI Response',
      };

      List<DiagramNecessityResult> results;

      // Use the best available analysis method
      if (EnvironmentConfig.claudeApiKey.isNotEmpty) {
        final claudeService = ClaudeService();
        EmbeddingService? embeddingService;

        if (EnvironmentConfig.geminiApiKey.isNotEmpty) {
          embeddingService = EmbeddingService();
          embeddingService.initialize(EnvironmentConfig.geminiApiKey);
        }

        results = await DiagramNecessityAnalyzer.analyzeWithFullIntelligence(
          documentText: contentToAnalyze,
          flashcardsData: [contentItem],
          subject: 'General',
          maxDiagrams: 1,
          claudeService: claudeService,
          embeddingService: embeddingService,
          minScore: 55.0, // Higher threshold for premium chat
          llmThreshold: 65.0,
        );
      } else if (EnvironmentConfig.geminiApiKey.isNotEmpty) {
        final embeddingService = EmbeddingService();
        embeddingService.initialize(EnvironmentConfig.geminiApiKey);

        results = await DiagramNecessityAnalyzer.analyzeWithEmbeddings(
          documentText: contentToAnalyze,
          flashcardsData: [contentItem],
          subject: 'General',
          maxDiagrams: 1,
          embeddingService: embeddingService,
          minScore: 55.0,
        );
      } else {
        results = DiagramNecessityAnalyzer.analyzeWithDocument(
          documentText: contentToAnalyze,
          flashcardsData: [contentItem],
          subject: 'General',
          maxDiagrams: 1,
          minScore: 55.0,
        );
      }

      // Check if a diagram would be helpful
      if (results.isNotEmpty && results.first.shouldHaveDiagram) {
        final result = results.first;

        // Only show suggestion if confidence is high
        if (result.confidence >= 0.7 && mounted) {
          Logger.info(
              '🧠 DIAGRAM SUGGESTION: Response would benefit from ${result.recommendedType.name} '
              '(score: ${result.necessityScore.toStringAsFixed(1)}%)');

          _showDiagramSuggestionSnackbar(
            diagramType: result.recommendedType.name,
            responseContent: responseContent,
            userQuery: userQuery,
          );
        }
      }
    } catch (e) {
      Logger.warning('⚠️ Diagram analysis failed (non-critical): $e');
    }
  }

  /// 🧠 Show diagram suggestion snackbar
  void _showDiagramSuggestionSnackbar({
    required String diagramType,
    required String responseContent,
    required String userQuery,
  }) {
    if (!mounted) return;

    // Generate prompt for diagram
    final keyContent = responseContent.length > 400
        ? responseContent.substring(0, 400)
        : responseContent;

    final diagramPrompt = '''
Educational $diagramType diagram for: $userQuery

Key concepts to visualize: $keyContent

Requirements:
- Clean, professional educational style
- Clear labels with readable text
- Color-coded sections for clarity
''';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '✨ Diagram suggestion',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'A $diagramType would help explain this',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF6366F1),
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Generate',
          textColor: Colors.white,
          onPressed: () {
            _generateImageInBackground(diagramPrompt);
          },
        ),
      ),
    );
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
    final l10n = AppLocalizations.of(context);
    // Show progress message
    final progressMessage = AIChatMessage(
      id: 'progress_${DateTime.now().millisecondsSinceEpoch}',
      content:
          '🎨 ${l10n?.generatingImageWithImagen ?? 'Generating image with Imagen 3...'}',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() {
      _isGeneratingInBackground = true;
      _backgroundTaskType = 'image';
      _messages.insert(0, progressMessage);
    });

    try {
      // Generate image using Gemini service
      final result = await _geminiService.generateImage(
        prompt: prompt,
        aspectRatio: ImageAspectRatio.square,
        numberOfImages: 1,
      );

      // Remove progress message
      setState(() {
        _messages.removeWhere((m) => m.id.startsWith('progress_'));
        _isGeneratingInBackground = false;
      });

      if (result.isSuccess && result.data != null) {
        // Display generated image
        await _displayGeneratedImage(result.data!.images.first, prompt);
      } else {
        throw Exception(result.error ??
            l10n?.imageGenerationFailed ??
            'Image generation failed');
      }
    } catch (e) {
      Logger.error('Image generation error: $e');

      setState(() {
        _messages.removeWhere((m) => m.id.startsWith('progress_'));
        _isGeneratingInBackground = false;
      });

      final errorMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content:
            '❌ ${l10n?.imageGenerationFailed ?? 'Image generation failed'}: ${e.toString()}',
        type: MessageType.error,
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() => _messages.insert(0, errorMessage));
      await _historyService.saveMessage(_currentConversationId!, errorMessage);
    }
  }

  Future<void> _displayGeneratedImage(
      GeneratedImage image, String prompt) async {
    final l10n = AppLocalizations.of(context);
    try {
      // Decode base64 image
      final imageBytes = base64Decode(image.base64Data);

      // Save image to temp file for display
      final tempDir = await getTemporaryDirectory();
      final imageFile = File(
          '${tempDir.path}/flaire_img_${DateTime.now().millisecondsSinceEpoch}.png');
      await imageFile.writeAsBytes(imageBytes);

      // Create message with image
      final imageMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '🎨 ${l10n?.generatedImage ?? 'Generated Image'}:\n"$prompt"',
        type: MessageType.image,
        isUser: false,
        timestamp: DateTime.now(),
        mediaPath: imageFile.path,
      );

      setState(() => _messages.insert(0, imageMessage));
      await _historyService.saveMessage(_currentConversationId!, imageMessage);

      // Show image viewer dialog
      if (mounted) {
        await showDialog(
          context: context,
          builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext);
            return Dialog(
              backgroundColor: const Color(0xFF1E1B2E),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF6366F1).withValues(alpha: 0.3),
                          const Color(0xFFEC4899).withValues(alpha: 0.2),
                        ],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.image, color: Color(0xFF6366F1)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dialogL10n?.generatedImage ?? 'Generated Image',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(dialogContext),
                        ),
                      ],
                    ),
                  ),
                  // Image
                  Container(
                    constraints: const BoxConstraints(maxHeight: 500),
                    padding: const EdgeInsets.all(16),
                    child: InteractiveViewer(
                      child: Image.memory(
                        imageBytes,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  // Prompt
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      prompt,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // Action buttons
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildActionButton(
                          icon: Icons.download,
                          label: dialogL10n?.save ?? 'Save',
                          onPressed: () => _saveImageToDevice(imageBytes),
                        ),
                        _buildActionButton(
                          icon: Icons.share,
                          label: dialogL10n?.share ?? 'Share',
                          onPressed: () => _shareImage(imageFile.path),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }
    } catch (e) {
      Logger.error('Error displaying image: $e');
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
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
        ),
      ),
    );
  }

  Future<void> _saveImageToDevice(Uint8List imageBytes) async {
    final l10n = AppLocalizations.of(context);
    try {
      // Save to downloads or gallery
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
          '${directory.path}/flaire_image_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(imageBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${l10n?.save ?? 'Image saved'}: ${file.path}'),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '❌ ${l10n?.failedToSaveImage ?? 'Failed to save image'}: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _shareImage(String imagePath) async {
    final l10n = AppLocalizations.of(context);
    try {
      await Share.shareXFiles(
        [XFile(imagePath)],
        text: l10n?.generatedWithFlaireAi ?? 'Generated with FLAIRE AI',
      );
    } catch (e) {
      Logger.error('Error sharing image: $e');
    }
  }

  Future<void> _generateVideoInBackground(String prompt) async {
    final l10n = AppLocalizations.of(context);
    // Show initial progress message
    final progressMessage = AIChatMessage(
      id: 'progress_${DateTime.now().millisecondsSinceEpoch}',
      content:
          '🎬 ${l10n?.generatingVideoWithVeo ?? 'Generating video with Veo 2...'}\n\n'
          '${l10n?.thisMayTakeMinutes ?? 'This may take 2-10 minutes. Please wait...'}',
      type: MessageType.text,
      isUser: false,
      timestamp: DateTime.now(),
    );

    setState(() {
      _isGeneratingInBackground = true;
      _backgroundTaskType = 'video';
      _messages.insert(0, progressMessage);
    });

    try {
      // Generate video using Gemini service with progress callback
      final result = await _geminiService.generateVideo(
        prompt: prompt,
        durationSeconds: 5,
        aspectRatio: VideoAspectRatio.landscape,
        onProgress: (p) {
          // Update progress in message
          final progressPercent = (p * 100).toStringAsFixed(0);
          final updatedMessage = AIChatMessage(
            id: progressMessage.id,
            content:
                '🎬 ${l10n?.generatingVideoWithVeo ?? 'Generating video with Veo 2...'}\n\n'
                '${l10n?.progressLabel ?? 'Progress'}: $progressPercent%\n'
                '${l10n?.estimatedTimeRemaining ?? 'Estimated time remaining'}: ${_calculateRemainingTime(p)}',
            type: MessageType.text,
            isUser: false,
            timestamp: progressMessage.timestamp,
          );

          if (mounted) {
            setState(() {
              final index =
                  _messages.indexWhere((m) => m.id == progressMessage.id);
              if (index >= 0) {
                _messages[index] = updatedMessage;
              }
            });
          }
        },
      );

      // Remove progress message
      setState(() {
        _messages.removeWhere((m) => m.id.startsWith('progress_'));
        _isGeneratingInBackground = false;
      });

      if (result.isSuccess && result.data != null) {
        // Display generated video
        await _displayGeneratedVideo(result.data!, prompt);
      } else {
        throw Exception(result.error ??
            l10n?.videoGenerationFailed ??
            'Video generation failed');
      }
    } catch (e) {
      Logger.error('Video generation error: $e');

      setState(() {
        _messages.removeWhere((m) => m.id.startsWith('progress_'));
        _isGeneratingInBackground = false;
      });

      final errorMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content:
            '❌ ${l10n?.videoGenerationFailed ?? 'Video generation failed'}: ${e.toString()}',
        type: MessageType.error,
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() => _messages.insert(0, errorMessage));
      await _historyService.saveMessage(_currentConversationId!, errorMessage);
    }
  }

  String _calculateRemainingTime(double progress) {
    if (progress == 0) return '2-10 minutes';

    final estimatedTotal = 5 * 60; // 5 minutes average
    final elapsed = estimatedTotal * progress;
    final remaining = estimatedTotal - elapsed;

    final minutes = (remaining / 60).floor();
    final seconds = (remaining % 60).floor();

    if (minutes > 0) {
      return '~${minutes}m ${seconds}s';
    } else {
      return '~${seconds}s';
    }
  }

  Future<void> _displayGeneratedVideo(
      VideoGenerationResult videoResult, String prompt) async {
    final l10n = AppLocalizations.of(context);
    try {
      // Decode base64 video data
      final videoBytes = videoResult.bytes;

      // Save video to temp file
      final tempDir = await getTemporaryDirectory();
      final videoFile = File(
          '${tempDir.path}/flaire_video_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await videoFile.writeAsBytes(videoBytes);

      // Create message with video
      final videoMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '🎬 ${l10n?.generatedVideo ?? 'Generated Video'}:\n"$prompt"',
        type: MessageType.video,
        isUser: false,
        timestamp: DateTime.now(),
        mediaPath: videoFile.path,
      );

      setState(() => _messages.insert(0, videoMessage));
      await _historyService.saveMessage(_currentConversationId!, videoMessage);

      // Show success notification
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '✅ ${l10n?.videoGeneratedSuccessfully ?? 'Video generated successfully!'}'),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            action: SnackBarAction(
              label: l10n?.view ?? 'View',
              textColor: Colors.white,
              onPressed: () => _showVideoPlayer(videoFile.path, prompt),
            ),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error displaying video: $e');
    }
  }

  Future<void> _showVideoPlayer(String videoPath, String prompt) async {
    await showDialog(
      context: context,
      builder: (dialogContext) {
        final dialogL10n = AppLocalizations.of(dialogContext);
        return Dialog(
          backgroundColor: const Color(0xFF1E1B2E),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF6366F1).withValues(alpha: 0.3),
                      const Color(0xFFEC4899).withValues(alpha: 0.2),
                    ],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.videocam, color: Color(0xFF6366F1)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dialogL10n?.generatedVideo ?? 'Generated Video',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(dialogContext),
                    ),
                  ],
                ),
              ),
              // Video player
              Padding(
                padding: const EdgeInsets.all(16),
                child: EnhancedVideoPlayer(videoPath: videoPath),
              ),
              // Prompt
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  prompt,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              // Action buttons
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      icon: Icons.download,
                      label: dialogL10n?.save ?? 'Save',
                      onPressed: () => _saveVideoToDevice(videoPath),
                    ),
                    _buildActionButton(
                      icon: Icons.share,
                      label: dialogL10n?.share ?? 'Share',
                      onPressed: () => _shareVideo(videoPath),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveVideoToDevice(String videoPath) async {
    final l10n = AppLocalizations.of(context);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final newFile = File(
          '${directory.path}/flaire_video_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await File(videoPath).copy(newFile.path);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${l10n?.save ?? 'Video saved'}: ${newFile.path}'),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving video: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '❌ ${l10n?.failedToSaveVideo ?? 'Failed to save video'}: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _shareVideo(String videoPath) async {
    final l10n = AppLocalizations.of(context);
    try {
      await Share.shareXFiles(
        [XFile(videoPath)],
        text: l10n?.generatedWithFlaireAi ?? 'Generated with FLAIRE AI',
      );
    } catch (e) {
      Logger.error('Error sharing video: $e');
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

  void _showGmailDialog(String context) async {
    final toController = TextEditingController();
    final subjectController = TextEditingController();
    final bodyController = TextEditingController(text: context);

    await showDialog(
      context: this.context,
      builder: (dialogContext) {
        final dialogL10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1B2E),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.email, color: Color(0xFF6366F1)),
              ),
              const SizedBox(width: 12),
              Text(
                dialogL10n?.sendEmailViaGmail ?? 'Send Email via Gmail',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: toController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: dialogL10n?.to ?? 'To',
                    labelStyle: const TextStyle(color: Colors.white60),
                    hintText:
                        dialogL10n?.recipientEmail ?? 'recipient@example.com',
                    hintStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                    prefixIcon:
                        const Icon(Icons.person, color: Color(0xFF6366F1)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF6366F1)),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: subjectController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: dialogL10n?.subject ?? 'Subject',
                    labelStyle: const TextStyle(color: Colors.white60),
                    prefixIcon:
                        const Icon(Icons.subject, color: Color(0xFF6366F1)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF6366F1)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: bodyController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: dialogL10n?.message ?? 'Message',
                    labelStyle: const TextStyle(color: Colors.white60),
                    prefixIcon:
                        const Icon(Icons.message, color: Color(0xFF6366F1)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF6366F1)),
                    ),
                  ),
                  maxLines: 5,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(dialogL10n?.cancel ?? 'Cancel',
                  style: const TextStyle(color: Colors.white60)),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextButton.icon(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await _sendGmailEmail(
                    to: toController.text,
                    subject: subjectController.text,
                    body: bodyController.text,
                  );
                },
                icon: const Icon(Icons.send, color: Colors.white),
                label: Text(dialogL10n?.send ?? 'Send',
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendGmailEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    final l10n = AppLocalizations.of(context);
    if (to.isEmpty || subject.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '⚠️ ${l10n?.pleaseFillInAllFields ?? 'Please fill in all fields'}'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    // Validate email format
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(to)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '⚠️ ${l10n?.pleaseEnterValidEmail ?? 'Please enter a valid email address'}'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    try {
      // Show sending message
      final sendingMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content:
            '📧 ${l10n?.send ?? 'Sending'} ${l10n?.email ?? 'email'} ${l10n?.to ?? 'to'} $to...',
        type: MessageType.text,
        isUser: false,
        timestamp: DateTime.now(),
      );
      setState(() => _messages.insert(0, sendingMessage));

      // Initialize Gmail service
      final initialized = await _gmailService.initialize();

      if (!initialized) {
        throw Exception(l10n?.gmailAuthenticationFailed ??
            'Gmail authentication failed. Please sign in with your Google account.');
      }

      // Send email
      final sent = await _gmailService.sendEmail(
        to: to,
        subject: subject,
        body: body,
      );

      // Remove sending message
      setState(() => _messages.removeAt(0));

      if (sent) {
        final successMessage = AIChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content:
              '✅ ${l10n?.emailSentSuccessfully ?? 'Email sent successfully'} $to!\n\n${l10n?.subject ?? 'Subject'}: $subject',
          type: MessageType.text,
          isUser: false,
          timestamp: DateTime.now(),
        );
        setState(() => _messages.insert(0, successMessage));
        await _historyService.saveMessage(
            _currentConversationId!, successMessage);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '✅ ${l10n?.emailSentSuccessfully ?? 'Email sent successfully!'}'),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      } else {
        throw Exception(l10n?.failedToSendEmail ?? 'Failed to send email');
      }
    } catch (e) {
      Logger.error('Gmail error: $e');

      // Remove sending message if exists
      if (_messages.isNotEmpty &&
          _messages.first.content.contains(l10n?.send ?? 'Sending')) {
        setState(() => _messages.removeAt(0));
      }

      final errorMessage = AIChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content:
            '❌ ${l10n?.failedToSendEmail ?? 'Failed to send email'}: ${e.toString()}',
        type: MessageType.error,
        isUser: false,
        timestamp: DateTime.now(),
      );
      setState(() => _messages.insert(0, errorMessage));
      await _historyService.saveMessage(_currentConversationId!, errorMessage);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ ${l10n?.error ?? 'Error'}: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _showMapsDialog(String initialText) {
    // Open a dialog that lets the user enter an address or coordinates.
    final inputController = TextEditingController(text: initialText);

    showDialog(
      context: context,
      builder: (dialogCtx) {
        final dialogL10n = AppLocalizations.of(dialogCtx);
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1B2E),
          title: Row(
            children: [
              const Icon(Icons.map, color: Color(0xFF6366F1)),
              const SizedBox(width: 8),
              Text(dialogL10n?.showLocation ?? 'Show Location',
                  style: const TextStyle(color: Colors.white)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dialogL10n?.enterAddressOrCoordinates ??
                    'Enter an address, place name, or coordinates (lat,long):',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: inputController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: dialogL10n?.coordinatesHint ??
                      'e.g. 37.7749,-122.4194 or Golden Gate Bridge',
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.03),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(dialogL10n?.cancel ?? 'Cancel',
                  style: const TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
              ),
              onPressed: () async {
                final query = inputController.text.trim();
                Navigator.pop(dialogCtx);

                if (query.isEmpty) return;

                // If input looks like coordinates, render static map; otherwise open Google Maps search
                final coordMatch = RegExp(
                    r"^\s*([-+]?[0-9]*\.?[0-9]+)\s*,\s*([-+]?[0-9]*\.?[0-9]+)\s*$");
                final match = coordMatch.firstMatch(query);

                if (match != null) {
                  final lat = double.tryParse(match.group(1)!);
                  final lng = double.tryParse(match.group(2)!);
                  if (lat != null &&
                      lng != null &&
                      EnvironmentConfig.googleMapsApiKey.isNotEmpty) {
                    final url = StaticMapsHelper().generateStaticMapUrl(
                      latitude: lat,
                      longitude: lng,
                      zoom: 15,
                      width: 800,
                      height: 400,
                    );

                    if (url.isNotEmpty) {
                      final mapMessage = AIChatMessage(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        content: '🗺️ Map for $query',
                        type: MessageType.image,
                        isUser: false,
                        timestamp: DateTime.now(),
                        mediaPath: url,
                      );
                      setState(() => _messages.insert(0, mapMessage));
                      await _historyService.saveMessage(
                          _currentConversationId!, mapMessage);
                      return;
                    }
                  }
                }

                final l10n = AppLocalizations.of(context);
                // Fallback: open Google Maps search in browser
                final encoded = Uri.encodeComponent(query);
                final mapsUrl =
                    'https://www.google.com/maps/search/?api=1&query=$encoded';
                if (await canLaunchUrl(Uri.parse(mapsUrl))) {
                  await launchUrl(Uri.parse(mapsUrl),
                      mode: LaunchMode.externalApplication);
                  final infoMsg = AIChatMessage(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    content: '🔎 Opened Google Maps for: $query',
                    type: MessageType.text,
                    isUser: false,
                    timestamp: DateTime.now(),
                  );
                  setState(() => _messages.insert(0, infoMsg));
                  await _historyService.saveMessage(
                      _currentConversationId!, infoMsg);
                } else {
                  final errorMsg = AIChatMessage(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    content:
                        '❌ ${l10n?.couldNotOpenGoogleMaps ?? 'Could not open Google Maps'}: $query',
                    type: MessageType.error,
                    isUser: false,
                    timestamp: DateTime.now(),
                  );
                  setState(() => _messages.insert(0, errorMsg));
                  await _historyService.saveMessage(
                      _currentConversationId!, errorMsg);
                }
              },
              child: Text(dialogL10n?.show ?? 'Show'),
            ),
          ],
        );
      },
    );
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
    final l10n = AppLocalizations.of(context);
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
                    Text(
                      l10n?.flaireAiAssistant ?? 'FLAIRE AI Assistant',
                      style: const TextStyle(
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
                    Text(
                      l10n?.online ?? 'Online',
                      style: const TextStyle(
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
            tooltip: l10n?.newConversation ?? 'New Conversation',
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundTaskIndicator() {
    final l10n = AppLocalizations.of(context);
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
              '${l10n?.generatingInBackground ?? 'Generating'} $_backgroundTaskType ${l10n?.inBackground ?? 'in background...'}',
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
    final l10n = AppLocalizations.of(context);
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
                child: Text(
                  l10n?.failedToLoadImage ?? 'Failed to load image',
                  style: const TextStyle(color: Colors.red),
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
    final l10n = AppLocalizations.of(context);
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
                  hintText: l10n?.askMeAnything ?? 'Ask me anything...',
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
    final l10n = AppLocalizations.of(context);
    Clipboard.setData(ClipboardData(text: content));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            l10n?.messageCopiedToClipboard ?? 'Message copied to clipboard'),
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
    final l10n = AppLocalizations.of(context);
    try {
      final conversationText =
          await _historyService.exportConversation(_currentConversationId!);
      await Share.share(
        conversationText,
        subject: l10n?.flaireAiConversation ?? 'FLAIRE AI Conversation',
      );
    } catch (e) {
      Logger.error('Error sharing conversation: $e');
    }
  }
}

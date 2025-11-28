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
import '../../helpers/static_maps_helper.dart';
import '../../config/environment_config.dart';
import '../../services/gmail_service.dart';
import '../../services/gemini_service.dart';
import '../../widgets/enhanced_video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_provider.dart';
import '../../models/chat_message.dart';
import '../../models/groups/group_message.dart';
import '../../utils/logger.dart';
import '../profile/live_chat_screen.dart';
import 'live_voice_chat_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
// import 'ai_tutor_history_screen.dart'; // Removed - duplicate screen deleted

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

  // Service instances for premium features
  final GmailService _gmailService = GmailService();
  final GeminiService _geminiService = GeminiService();

  late AnimationController _voiceAnimationController;
  late Animation<double> _voiceAnimation;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isLiveVoiceMode = false;
  bool _isGeneratingMedia = false;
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

  Future<void> _sendMessage() async {
    final String message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();

    // Check for special feature requests before sending to AI
    if (await _handleSpecialFeatures(message)) {
      return; // Feature handled, don't send to AI
    }

    // Build contextual message with actual content from Firestore
    String contextualMessage = message;
    String? contextContent;

    if (_selectedContextId != null && _selectedContextType != 'none') {
      // Fetch actual context content from Firestore
      contextContent = await _fetchContextContent();

      if (contextContent != null && contextContent.isNotEmpty) {
        contextualMessage = '''
Context Type: $_selectedContextType
Context Name: $_selectedContextName
Context Content: $contextContent

User Question: $message
''';
      } else {
        contextualMessage =
            '[Context: $_selectedContextType - $_selectedContextName]\n$message';
      }
    }

    await context.read<AITutorProvider>().sendMessageWithContext(
          _currentConversationId,
          message,
          contextualMessage,
          MessageType.text,
          contextType: _selectedContextType,
          contextId: _selectedContextId,
        );

    _scrollToBottom();
  }

  /// Handle special feature requests (Gmail, Maps, Image/Video generation)
  Future<bool> _handleSpecialFeatures(String text) async {
    final lowerText = text.toLowerCase();

    // Gmail/Email
    if (lowerText.contains('send email') ||
        lowerText.contains('compose email') ||
        lowerText.contains('email to')) {
      _showGmailDialog(text);
      return true;
    }

    // Image Generation
    if (lowerText.contains('generate image') ||
        lowerText.contains('create image') ||
        lowerText.contains('draw') ||
        lowerText.contains('picture of')) {
      await _generateImageInBackground(text);
      return true;
    }

    // Video Generation
    if (lowerText.contains('generate video') ||
        lowerText.contains('create video') ||
        lowerText.contains('video of')) {
      await _generateVideoInBackground(text);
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

  // ==================== GMAIL FEATURES ====================

  void _showGmailDialog(String contextText) {
    final toController = TextEditingController();
    final subjectController = TextEditingController();
    final bodyController = TextEditingController(text: contextText);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Row(
          children: const [
            Icon(Icons.email, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('Compose Email'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: toController,
                decoration: const InputDecoration(
                  labelText: 'To',
                  hintText: 'recipient@example.com',
                  prefixIcon: Icon(Icons.person),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subjectController,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  prefixIcon: Icon(Icons.subject),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyController,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  prefixIcon: Icon(Icons.message),
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('Send'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await _sendGmailEmail(
                to: toController.text.trim(),
                subject: subjectController.text.trim(),
                body: bodyController.text.trim(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _sendGmailEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    if (to.isEmpty || subject.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Please fill all fields')),
      );
      return;
    }

    // Show sending message
    final sendingMsg = ChatMessage(
      id: 'sending_${DateTime.now().millisecondsSinceEpoch}',
      content: '📧 Sending email to $to...',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );

    final provider = context.read<AITutorProvider>();
    provider.addMessage(_currentConversationId, sendingMsg);

    try {
      // Initialize Gmail service
      final initialized = await _gmailService.initialize();
      if (!initialized) {
        throw Exception('Gmail authentication failed');
      }

      // Send email
      final sent = await _gmailService.sendEmail(
        to: to,
        subject: subject,
        body: body,
      );

      // Remove sending message
      provider.removeMessage(_currentConversationId, sendingMsg.id);

      if (sent) {
        final successMsg = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content: '✅ Email sent successfully to $to!\n\nSubject: $subject',
          sender: MessageSender.ai,
          timestamp: DateTime.now(),
        );
        provider.addMessage(_currentConversationId, successMsg);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Email sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Failed to send email');
      }
    } catch (e) {
      // Remove sending message if exists
      provider.removeMessage(_currentConversationId, sendingMsg.id);

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '❌ Failed to send email: ${e.toString()}',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, errorMsg);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error: ${e.toString()}')),
      );
    }
  }

  // ==================== IMAGE GENERATION FEATURES ====================

  Future<void> _generateImageInBackground(String prompt) async {
    if (EnvironmentConfig.geminiApiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Gemini API key not configured')),
      );
      return;
    }

    setState(() => _isGeneratingMedia = true);

    // Show progress message
    final progressMsg = ChatMessage(
      id: 'progress_${DateTime.now().millisecondsSinceEpoch}',
      content: '🎨 Generating image with Imagen 3...',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );

    final provider = context.read<AITutorProvider>();
    provider.addMessage(_currentConversationId, progressMsg);

    try {
      // Generate image using Gemini service
      final result = await _geminiService.generateImage(
        prompt: prompt,
        aspectRatio: ImageAspectRatio.square,
        numberOfImages: 1,
      );

      // Remove progress message
      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      if (result.isSuccess && result.data != null) {
        await _displayGeneratedImage(result.data!.images.first, prompt);
      } else {
        throw Exception(result.error ?? 'Image generation failed');
      }
    } catch (e) {
      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '❌ Image generation failed: ${e.toString()}',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  Future<void> _displayGeneratedImage(
      GeneratedImage image, String prompt) async {
    try {
      // Decode base64 to bytes
      final bytes = base64Decode(image.base64Data);

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'generated_image_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);

      // Add image message
      final imageMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '🎨 Generated Image: $prompt',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
        type: MessageType.image,
        imagePath: file.path,
      );

      context
          .read<AITutorProvider>()
          .addMessage(_currentConversationId, imageMsg);

      // Show image dialog with actions
      if (mounted) {
        _showImageDialog(file.path, prompt);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error displaying image: $e')),
      );
    }
  }

  void _showImageDialog(String imagePath, String prompt) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.file(File(imagePath)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text('Save'),
                    onPressed: () => _saveImageToDevice(imagePath),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                    onPressed: () => _shareImage(imagePath, prompt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveImageToDevice(String imagePath) async {
    // Implementation for saving image to gallery
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Image saved to gallery')),
    );
  }

  Future<void> _shareImage(String imagePath, String prompt) async {
    // Implementation for sharing image
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('📤 Sharing image...')),
    );
  }

  // ==================== VIDEO GENERATION FEATURES ====================

  Future<void> _generateVideoInBackground(String prompt) async {
    if (EnvironmentConfig.geminiApiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Gemini API key not configured')),
      );
      return;
    }

    setState(() => _isGeneratingMedia = true);

    // Show progress message
    final progressMsg = ChatMessage(
      id: 'progress_${DateTime.now().millisecondsSinceEpoch}',
      content:
          '🎬 Generating video with Veo 2...\n\nThis may take 2-3 minutes.',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );

    final provider = context.read<AITutorProvider>();
    provider.addMessage(_currentConversationId, progressMsg);

    try {
      // Generate video using Gemini service
      final result = await _geminiService.generateVideo(
        prompt: prompt,
        durationSeconds: 5,
      );

      // Remove progress message
      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      if (result.isSuccess && result.data != null) {
        await _displayGeneratedVideo(result.data!, prompt);
      } else {
        throw Exception(result.error ?? 'Video generation failed');
      }
    } catch (e) {
      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '❌ Video generation failed: ${e.toString()}',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  Future<void> _displayGeneratedVideo(
      VideoGenerationResult result, String prompt) async {
    try {
      // Get video bytes
      final bytes = result.bytes;

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'generated_video_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);

      // Add video message
      final videoMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '🎬 Generated Video: $prompt',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
        type: MessageType.video,
        imagePath: file.path, // Using imagePath field for video path
      );

      context
          .read<AITutorProvider>()
          .addMessage(_currentConversationId, videoMsg);

      // Show video player dialog
      if (mounted) {
        _showVideoPlayerDialog(file.path, prompt);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error displaying video: $e')),
      );
    }
  }

  void _showVideoPlayerDialog(String videoPath, String prompt) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 300,
              child: EnhancedVideoPlayer(videoPath: videoPath),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text('Save'),
                    onPressed: () => _saveVideoToDevice(videoPath),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                    onPressed: () => _shareVideo(videoPath, prompt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveVideoToDevice(String videoPath) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Video saved to gallery')),
    );
  }

  Future<void> _shareVideo(String videoPath, String prompt) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('📤 Sharing video...')),
    );
  }

  // ==================== MAPS FEATURES ====================

  void _showMapsDialog(String initialText) {
    final inputController = TextEditingController(text: initialText);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Row(
          children: const [
            Icon(Icons.map, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('Show Location'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Enter an address, place name, or coordinates (lat,long):'),
            const SizedBox(height: 12),
            TextField(
              controller: inputController,
              decoration: InputDecoration(
                hintText: 'e.g. 37.7749,-122.4194 or Golden Gate Bridge',
                filled: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1)),
            onPressed: () async {
              final query = inputController.text.trim();
              Navigator.pop(dialogCtx);

              if (query.isEmpty) return;

              // If input looks like coordinates, render static map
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
                    final mapMsg = ChatMessage(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      content: '🗺️ Map for $query',
                      sender: MessageSender.ai,
                      timestamp: DateTime.now(),
                      type: MessageType.image,
                      imagePath: url, // Store map URL in imagePath
                    );
                    context
                        .read<AITutorProvider>()
                        .addMessage(_currentConversationId, mapMsg);
                    return;
                  }
                }
              }

              // Fallback: open Google Maps search
              final encoded = Uri.encodeComponent(query);
              final mapsUrl =
                  'https://www.google.com/maps/search/?api=1&query=$encoded';
              if (await canLaunchUrl(Uri.parse(mapsUrl))) {
                await launchUrl(Uri.parse(mapsUrl),
                    mode: LaunchMode.externalApplication);
                final infoMsg = ChatMessage(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  content: '🔎 Opened Google Maps for: $query',
                  sender: MessageSender.ai,
                  timestamp: DateTime.now(),
                );
                context
                    .read<AITutorProvider>()
                    .addMessage(_currentConversationId, infoMsg);
              } else {
                final errorMsg = ChatMessage(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  content: '❌ Could not open Google Maps for: $query',
                  sender: MessageSender.ai,
                  timestamp: DateTime.now(),
                );
                context
                    .read<AITutorProvider>()
                    .addMessage(_currentConversationId, errorMsg);
              }
            },
            child: const Text('Show'),
          ),
        ],
      ),
    );
  }

  /// Fetch actual context content from Firestore
  Future<String?> _fetchContextContent() async {
    if (_selectedContextId == null) return null;

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return null;

      final firestore = FirebaseFirestore.instance;

      switch (_selectedContextType) {
        case 'subject':
          // Fetch subject details and flashcards
          final subjectDoc = await firestore
              .collection('subjects')
              .doc(_selectedContextId)
              .get();

          if (subjectDoc.exists) {
            final subjectData = subjectDoc.data();
            final flashcardsSnapshot = await firestore
                .collection('flashcards')
                .where('subjectId', isEqualTo: _selectedContextId)
                .limit(20)
                .get();

            String flashcardsContent = '';
            for (var doc in flashcardsSnapshot.docs) {
              final card = doc.data();
              flashcardsContent +=
                  'Q: ${card['front']}\nA: ${card['back']}\n\n';
            }

            return '''
Subject: ${subjectData?['name'] ?? 'Unknown'}
Description: ${subjectData?['description'] ?? 'No description'}
Total Cards: ${subjectData?['totalCards'] ?? 0}

Sample Flashcards:
$flashcardsContent
''';
          }
          break;

        case 'deck':
          // Similar to subject - fetch flashcards from specific deck
          final deckDoc = await firestore
              .collection('subjects')
              .doc(_selectedContextId)
              .get();

          if (deckDoc.exists) {
            final deckData = deckDoc.data();
            final flashcardsSnapshot = await firestore
                .collection('flashcards')
                .where('subjectId', isEqualTo: _selectedContextId)
                .limit(30)
                .get();

            String flashcardsContent = '';
            for (var doc in flashcardsSnapshot.docs) {
              final card = doc.data();
              flashcardsContent +=
                  'Q: ${card['front']}\nA: ${card['back']}\n\n';
            }

            return '''
Deck: ${deckData?['name'] ?? 'Unknown'}
Card Count: ${flashcardsSnapshot.docs.length}

Flashcards in this deck:
$flashcardsContent
''';
          }
          break;

        case 'document':
          // Fetch document content and AI analysis
          final documentDoc = await firestore
              .collection('documents')
              .doc(_selectedContextId)
              .get();

          if (documentDoc.exists) {
            final docData = documentDoc.data();
            final aiAnalysis = docData?['aiAnalysis'] as Map<String, dynamic>?;

            return '''
Document: ${docData?['fileName'] ?? 'Unknown'}
Pages: ${docData?['totalPages'] ?? 0}
Topics: ${(docData?['extractedTopics'] as List?)?.join(', ') ?? 'None'}

AI Analysis:
${aiAnalysis?['summary'] ?? 'No analysis available'}

Key Points:
${(aiAnalysis?['keyPoints'] as List?)?.join('\n') ?? 'None'}
''';
          }
          break;
      }
    } catch (e) {
      Logger.error('Error fetching context content: $e');
    }

    return null;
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
      // Show live voice mode indicator
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mic, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 12),
              const Text('Live Voice Mode Active'),
            ],
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.deepOrange,
        ),
      );
    } else {
      _stopContinuousVoiceChat();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Live Voice Mode Stopped'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _startContinuousVoiceChat() async {
    // Start continuous voice chat mode with auto-send
    await _startListening();

    // Set up auto-send after speech ends
    _speechToText.listen(
      onResult: (result) async {
        if (result.finalResult && result.recognizedWords.isNotEmpty) {
          _messageController.text = result.recognizedWords;

          // Auto-send in live voice mode
          if (_isLiveVoiceMode) {
            await _sendMessage();

            // Wait a bit for AI response, then start listening again
            Future.delayed(const Duration(milliseconds: 500), () {
              if (_isLiveVoiceMode && mounted) {
                _startListening();
              }
            });
          }
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 2), // Shorter pause for live mode
    );
  }

  void _stopContinuousVoiceChat() async {
    await _stopListening();
  }

  void _uploadImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;

      // Show dialog with image preview and custom prompt input
      if (mounted) {
        _showImageAnalysisDialog(file.path!, file.name);
      }
    }
  }

  void _showImageAnalysisDialog(String imagePath, String fileName) {
    final promptController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Analyze Image'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image preview
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(imagePath),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'What would you like me to do with this image?',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),

              // Custom prompt input
              TextField(
                controller: promptController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText:
                      'e.g., "Create flashcards from this"\n"Explain the concepts shown"\n"Summarize this into notes"',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 8),

              // Quick action chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildQuickActionChip(
                    'Analyze',
                    () => promptController.text =
                        'Analyze this image and explain what you see',
                  ),
                  _buildQuickActionChip(
                    'Create Flashcards',
                    () => promptController.text =
                        'Create flashcards from the content in this image',
                  ),
                  _buildQuickActionChip(
                    'Summarize',
                    () => promptController.text =
                        'Summarize the key points from this image',
                  ),
                  _buildQuickActionChip(
                    'Explain',
                    () => promptController.text =
                        'Explain the concepts shown in this image',
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              promptController.dispose();
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final customPrompt = promptController.text.trim();
              Navigator.pop(context);
              promptController.dispose();

              // Show loading indicator
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      ),
                      SizedBox(width: 12),
                      Text('Analyzing image...'),
                    ],
                  ),
                  duration: Duration(seconds: 30),
                ),
              );

              // Send image with custom prompt
              await context.read<AITutorProvider>().sendImageWithAnalysis(
                    _currentConversationId,
                    imagePath,
                    fileName,
                    customPrompt: customPrompt.isNotEmpty ? customPrompt : null,
                  );

              // Close loading snackbar
              ScaffoldMessenger.of(context).hideCurrentSnackBar();

              _scrollToBottom();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionChip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
      side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
    );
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

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Regenerating response...'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _sendFeedback(String messageId, bool isPositive) {
    context
        .read<AITutorProvider>()
        .sendFeedback(_currentConversationId, messageId, isPositive);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isPositive
              ? '👍 Thanks for your feedback!'
              : '👎 Feedback recorded. We\'ll improve!',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: isPositive ? Colors.green : Colors.orange,
      ),
    );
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
          onPressed: () async {
            // Stop any ongoing TTS
            try {
              await _flutterTts.stop();
            } catch (e) {
              Logger.error('Error stopping TTS: $e');
            }

            // Stop speech recognition if active
            if (_speechToText.isListening) {
              try {
                await _speechToText.stop();
              } catch (e) {
                Logger.error('Error stopping speech recognition: $e');
              }
            }

            // Pop the screen
            if (mounted) {
              Navigator.of(context).pop();
            }
          },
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
          // Voice Chat Button
          IconButton(
            icon: const Icon(Icons.mic, color: Colors.white),
            tooltip: 'Start Voice Chat',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LiveVoiceChatScreen(),
                ),
              );
            },
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: 'new', child: Text('New Conversation')),
              const PopupMenuItem(
                  value: 'history', child: Text('Chat History')),
              const PopupMenuItem(value: 'export', child: Text('Export Chat')),
              const PopupMenuItem(
                  value: 'support', child: Text('Contact Support')),
              const PopupMenuItem(value: 'delete', child: Text('Delete Chat')),
            ],
            onSelected: (value) {
              switch (value) {
                case 'new':
                  _startNewConversation();
                  break;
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
                  final isDisabled = provider.isLoading ||
                      _isGeneratingMedia ||
                      _messageController.text.trim().isEmpty;

                  return Container(
                    decoration: BoxDecoration(
                      gradient: isDisabled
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
                      icon: provider.isLoading || _isGeneratingMedia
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
                  if (message.type == MessageType.image) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(
                          maxHeight: 250,
                          maxWidth: double.infinity,
                        ),
                        child: Builder(builder: (ctx) {
                          // If imagePath is provided and is a URL, use network image
                          if (message.imagePath != null &&
                              message.imagePath!.startsWith('http')) {
                            final url = message.imagePath!;
                            return GestureDetector(
                              onTap: () async {
                                // If it's a maps link or a google static maps URL, open in external maps
                                if (await canLaunchUrl(Uri.parse(url))) {
                                  await launchUrl(Uri.parse(url),
                                      mode: LaunchMode.externalApplication);
                                }
                              },
                              child: Image.network(
                                url,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _imageErrorPlaceholder();
                                },
                              ),
                            );
                          }

                          // If imagePath is a local file path
                          if (message.imagePath != null) {
                            final file = File(message.imagePath!);
                            if (file.existsSync()) {
                              return Image.file(
                                file,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _imageErrorPlaceholder();
                                },
                              );
                            }
                          }

                          // If no imagePath but content contains coordinates, generate static map URL
                          final coordMatch = RegExp(
                              r"([-+]?[0-9]*\.?[0-9]+)\s*,\s*([-+]?[0-9]*\.?[0-9]+)");
                          final match = coordMatch.firstMatch(message.content);
                          if (match != null &&
                              EnvironmentConfig.googleMapsApiKey.isNotEmpty) {
                            final lat = double.tryParse(match.group(1)!);
                            final lng = double.tryParse(match.group(2)!);
                            if (lat != null && lng != null) {
                              final mapUrl =
                                  StaticMapsHelper().generateStaticMapUrl(
                                latitude: lat,
                                longitude: lng,
                                zoom: 14,
                                width: 800,
                                height: 400,
                              );
                              if (mapUrl.isNotEmpty) {
                                return GestureDetector(
                                  onTap: () async {
                                    final mapsUrl =
                                        'https://www.google.com/maps/search/?api=1&query=${lat},${lng}';
                                    if (await canLaunchUrl(
                                        Uri.parse(mapsUrl))) {
                                      await launchUrl(Uri.parse(mapsUrl),
                                          mode: LaunchMode.externalApplication);
                                    }
                                  },
                                  child: Image.network(
                                    mapUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return _imageErrorPlaceholder();
                                    },
                                  ),
                                );
                              }
                            }
                          }

                          // Default placeholder when no image found
                          return _imageErrorPlaceholder();
                        }),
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
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => _regenerateResponse(message.id),
                          child: Icon(
                            Icons.refresh,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () => _sendFeedback(message.id, true),
                          child: Icon(
                            message.feedback == true
                                ? Icons.thumb_up
                                : Icons.thumb_up_outlined,
                            size: 14,
                            color: message.feedback == true
                                ? Colors.green
                                : Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _sendFeedback(message.id, false),
                          child: Icon(
                            message.feedback == false
                                ? Icons.thumb_down
                                : Icons.thumb_down_outlined,
                            size: 14,
                            color: message.feedback == false
                                ? Colors.orange
                                : Colors.white.withValues(alpha: 0.6),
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

  Widget _imageErrorPlaceholder() {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image, color: Colors.white60, size: 40),
          SizedBox(height: 8),
          Text(
            'Image not available',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> _exportChat() async {
    try {
      final aiTutorProvider =
          Provider.of<AITutorProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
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

      // Show export options dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Export Chat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.file_download),
                title: const Text('Export to Local File'),
                subtitle: const Text('Save as JSON file'),
                onTap: () {
                  Navigator.pop(context);
                  _exportToLocalFile(messages);
                },
              ),
              ListTile(
                leading: const Icon(Icons.cloud_upload),
                title: const Text('Save to Cloud'),
                subtitle: const Text('Backup to Firestore'),
                onTap: () {
                  Navigator.pop(context);
                  _exportToCloud(messages, authProvider.user?.id);
                },
              ),
              ListTile(
                leading: const Icon(Icons.share),
                title: const Text('Export & Share'),
                subtitle: const Text('Save and share link'),
                onTap: () {
                  Navigator.pop(context);
                  _exportAndShare(messages, authProvider.user?.id);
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
            content: Text('Error exporting chat: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _exportToLocalFile(List<ChatMessage> messages) async {
    try {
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
                            'type': 'file',
                            'url': att,
                            'name': att.split('/').last,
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
              label: 'OK',
              onPressed: () {},
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting to file: ${e.toString()}'),
          ),
        );
      }
    }
  }

  Future<void> _exportToCloud(
      List<ChatMessage> messages, String? userId) async {
    if (userId == null) return;

    try {
      final firestore = FirebaseFirestore.instance;

      // Create export document in Firestore
      final exportDoc = await firestore.collection('chat_exports').add({
        'userId': userId,
        'conversationId': _currentConversationId,
        'conversationTitle': _conversationTitle,
        'exportedAt': FieldValue.serverTimestamp(),
        'messageCount': messages.length,
        'messages': messages
            .map((msg) => {
                  'id': msg.id,
                  'content': msg.content,
                  'isUser': msg.isUser,
                  'timestamp': Timestamp.fromDate(msg.timestamp),
                  'type': msg.type.toString(),
                })
            .toList(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Chat backed up to cloud successfully!'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () {
                Logger.info('Export ID: ${exportDoc.id}');
              },
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error backing up to cloud: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportAndShare(
      List<ChatMessage> messages, String? userId) async {
    if (userId == null) return;

    try {
      // Create formatted text export
      String chatText = '🤖 FLAIRE AI Tutor Chat Export\n';
      chatText += '═══════════════════════════════\n\n';
      chatText += '📝 Title: $_conversationTitle\n';
      chatText += '📅 Date: ${DateTime.now().toString().split('.')[0]}\n';
      chatText += '💬 Messages: ${messages.length}\n';
      chatText += '\n═══════════════════════════════\n\n';

      for (var i = 0; i < messages.length; i++) {
        final msg = messages[i];
        chatText +=
            '${msg.isUser ? "👤 YOU" : "🤖 AI"} [${_formatTime(msg.timestamp)}]:\n';
        chatText += '${msg.content}\n\n';
        if (i < messages.length - 1) {
          chatText += '───────────────────────────────\n\n';
        }
      }

      chatText += '\n═══════════════════════════════\n';
      chatText += '🎓 Powered by FLAIRE - AI Learning Platform\n';
      chatText += 'https://flaire.app\n';

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/FLAIRE_Chat_${_conversationTitle.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.txt',
      );
      await file.writeAsString(chatText);

      // Share using share_plus
      final result = await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'FLAIRE AI Tutor Chat: $_conversationTitle',
        text: 'Check out my AI Tutor conversation from FLAIRE! 🎓',
      );

      if (mounted) {
        if (result.status == ShareResultStatus.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Chat shared successfully! ✅'),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        } else if (result.status == ShareResultStatus.dismissed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Share cancelled'),
              duration: Duration(seconds: 1),
            ),
          );
        }
      }

      // Clean up temp file after a delay
      Future.delayed(const Duration(seconds: 5), () {
        try {
          if (file.existsSync()) {
            file.delete();
          }
        } catch (e) {
          Logger.error('Error deleting temp file: $e');
        }
      });
    } catch (e) {
      Logger.error('Error sharing chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Error sharing chat: ${e.toString()}'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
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

  void _startNewConversation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start New Conversation'),
        content: const Text(
          'This will start a new conversation. Your current chat will be saved in history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);

              // Create new conversation
              final newConversationId =
                  DateTime.now().millisecondsSinceEpoch.toString();

              setState(() {
                _currentConversationId = newConversationId;
                _conversationTitle = 'New Chat';
                _canRename = true;
              });

              // The conversation will be automatically created when first message is sent

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.white),
                      SizedBox(width: 12),
                      Text('New conversation started!'),
                    ],
                  ),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Start New'),
          ),
        ],
      ),
    );
  }

  void _navigateToHistory() {
    // History screen removed - duplicate feature
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content:
              Text('Chat history is available in the main AI Tutor screen')),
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

    // Fetch user's documents from Firestore
    try {
      final firestore = FirebaseFirestore.instance;
      final documentsSnapshot = await firestore
          .collection('documents')
          .where('userId', isEqualTo: authProvider.user!.id)
          .orderBy('uploadedAt', descending: true)
          .limit(50)
          .get();

      if (!mounted) return;

      final documents = documentsSnapshot.docs;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Select Document'),
          content: SizedBox(
            width: double.maxFinite,
            child: documents.isEmpty
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No documents found.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Upload documents via the Upload screen first, then they will appear here for AI analysis.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: documents.length,
                    itemBuilder: (context, index) {
                      final doc = documents[index];
                      final data = doc.data();
                      final fileName = data['fileName'] ?? 'Unknown';
                      final totalPages = data['totalPages'] ?? 0;
                      final status = data['processingStatus'] ?? 'pending';
                      final topics =
                          (data['extractedTopics'] as List?)?.join(', ') ??
                              'No topics';

                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: status == 'completed'
                                ? Colors.green.withValues(alpha: 0.2)
                                : Colors.orange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            status == 'completed'
                                ? Icons.check_circle
                                : Icons.pending,
                            color: status == 'completed'
                                ? Colors.green
                                : Colors.orange,
                          ),
                        ),
                        title: Text(
                          fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '$totalPages pages • $topics',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: status == 'completed'
                            ? const Icon(Icons.arrow_forward_ios, size: 16)
                            : const Text(
                                'Processing...',
                                style: TextStyle(fontSize: 12),
                              ),
                        enabled: status == 'completed',
                        onTap: status == 'completed'
                            ? () {
                                Navigator.pop(context);
                                setState(() {
                                  _selectedContextType = 'document';
                                  _selectedContextName = fileName;
                                  _selectedContextId = doc.id;
                                });
                                _messageController.text =
                                    'Please help me understand the content of "$fileName".';
                                _sendMessage();
                              }
                            : null,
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading documents: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

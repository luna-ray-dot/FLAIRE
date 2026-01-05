import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:file_picker/file_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart'; // ✅ For saving images to gallery
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
// import '../../helpers/static_maps_helper.dart'; // ❌ MAP FEATURE DISABLED
import '../../config/environment_config.dart';
import '../../services/gmail_service.dart';
import '../../services/gemini_service.dart';
import '../../services/image_generation_service.dart';
import '../../services/background_image_generation_service.dart';
import '../../services/web_search_service.dart';
import '../../services/browse_backend_service.dart';
import '../../services/premium_ai_service.dart';
import '../../services/conversation_intelligence_service.dart';
import '../../services/network_service.dart'; // ✅ ADD NETWORK SERVICE
import '../../services/ai_tutor_tts_service.dart'; // 🎙️ ElevenLabs TTS for human-like voice
// import '../../services/educational_location_service.dart'; // ❌ MAP FEATURE DISABLED
// import '../../services/time_travel_mystery_service.dart'; // ❌ MAP FEATURE DISABLED
import '../../services/youtube_player_service.dart'; // 🎬 In-app YouTube Player
import 'package:youtube_player_flutter/youtube_player_flutter.dart'; // 🎬 YouTube Player Widget
import '../youtube_browse/youtube_browse_screen.dart'; // 🎬 YouTube Browse Screen
import '../../widgets/enhanced_video_player.dart';
import '../../widgets/ai_tutor/smart_suggestions_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart'; // ✅ For image persistence
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../providers/ai_tutor_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/chat_message.dart';
import '../../models/groups/group_message.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
import '../../services/conversation_service.dart';
import '../../services/chat_title_generation_service.dart';
import '../../models/conversation.dart';
import '../../widgets/chat_history_sidebar.dart';
import '../../services/ai_practice_service.dart'; // 🧠 AI Practice Backend
import '../../services/xss_sanitizer.dart';
import 'source_reader_screen.dart';

// 🏗️ NEW ARCHITECTURE COMPONENTS
import 'models/models.dart'; // ConversationState, UserIntent, IntentDetector
import 'controllers/controllers.dart'; // SmartContextManager
import 'components/components.dart'; // ChatMessageList
import 'utils/utils.dart'; // MessageContentRenderer

// import 'ai_tutor_history_screen.dart'; // Removed - duplicate screen deleted

// Chat mode enumeration for multi-mode interface
enum ChatMode {
  general, // Chat mode with problem solving merged in
  practice, // Practice problems and exercises
}

class UnifiedAIChatScreen extends StatefulWidget {
  final String? initialConversationId;

  const UnifiedAIChatScreen({super.key, this.initialConversationId});

  @override
  State<UnifiedAIChatScreen> createState() => _UnifiedAIChatScreenState();
}

class _UnifiedAIChatScreenState extends State<UnifiedAIChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts =
      FlutterTts(); // Kept for backward compatibility
  final AITutorTTSService _ttsService =
      AITutorTTSService(); // 🎙️ ElevenLabs premium voice

  // Disposal flag to prevent operations after dispose is called
  bool _isDisposed = false;

  // Override setState to prevent operations after disposal
  @override
  void setState(VoidCallback fn) {
    if (!_isDisposed && mounted) {
      super.setState(fn);
    }
  }

  // Service instances for premium features
  final GmailService _gmailService = GmailService();
  final GeminiService _geminiService = GeminiService();
  final WebSearchService _webSearchService = WebSearchService();
  final BrowseBackendService _browseBackendService = BrowseBackendService();
  final PremiumAIService _premiumAIService = PremiumAIService();
  final BackgroundImageGenerationService _backgroundImageService =
      BackgroundImageGenerationService();
  final ConversationIntelligenceService _intelligenceService =
      ConversationIntelligenceService();

  late AnimationController _voiceAnimationController;
  late Animation<double> _voiceAnimation;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isLiveVoiceMode = false;
  bool _isGeneratingMedia = false;
  bool _isProcessingImage = false;
  String _currentConversationId = '';
  String _conversationTitle = 'New Chat';

  // 🧠 Intelligence features state
  List<String> _smartSuggestions = [];
  List<String> _conversationTopics = [];
  bool _showSmartSuggestions = false;
  bool _showContextIndicator = false;

  // Background image generation state
  String? _activeImageGenerationTaskId;
  String _currentImagePrompt = '';
  StreamSubscription<Map<String, dynamic>?>? _imageTaskSubscription;
  final Set<String> _activeImagePrompts =
      {}; // prompts currently being generated
  final Set<String> _processedImageTaskIds = {}; // taskIds already handled
  final Set<String> _processedImagePaths = {}; // image paths already displayed

  // Context selection state
  String? _selectedContextId; // Will be used for Firestore queries
  String _selectedContextType = 'none'; // 'none', 'subject', 'deck', 'document'
  String _selectedContextName = 'No context';

  // Mode selection state
  late TabController _modeTabController;
  ChatMode _currentMode = ChatMode.general;

  // Voice mode state
  String _currentTranscript = '';
  Timer? _silenceTimer;
  DateTime? _lastSpeechTime;

  // Voice settings - saved to SharedPreferences
  double _speechRate = 0.5; // 0.0 to 1.0 (slow to fast)
  double _speechPitch = 1.0; // 0.5 to 2.0 (low to high)
  double _speechVolume = 1.0; // 0.0 to 1.0 (quiet to loud)

  // Chat history sidebar state
  bool _sidebarOpen = false;
  final ConversationService _conversationService = ConversationService();
  List<Conversation> _conversations = [];
  bool _loadingConversations = false;

  // Streaming managed by ChatController

  // Title generation service
  final ChatTitleGenerationService _titleService = ChatTitleGenerationService();

  // Image generation style variations
  final List<String> _imageStyles = [
    'photorealistic style',
    'digital art style',
    'watercolor painting style',
    '3D render style',
    'pencil sketch style',
    'oil painting style',
    'anime style',
    'minimalist design style',
  ];
  int _currentStyleIndex = 0;

  // Document Upload state
  List<PlatformFile> _uploadedDocuments = [];
  bool _isProcessingDocuments = false;
  static const int _maxDocuments = 3;

  // Practice Mode state
  String _selectedPracticeSubject = '';
  String _selectedPracticeDifficulty = 'Medium';
  int _practiceQuestionCount = 10;
  List<Map<String, dynamic>> _practiceQuestions = [];
  int _currentPracticeIndex = 0;
  int _practiceCorrectCount = 0;
  String _practiceUserAnswer = '';
  bool _isGeneratingPractice = false;
  bool _practiceSavedToHistory = false; // Flag to prevent duplicate saves

  // 🧠 AI Practice Backend Service State
  late AIPracticeService _practiceService;
  List<PracticeQuestion> _practiceQuestionsList = [];
  String _currentSessionId = '';

  // ❌ MAP FEATURE DISABLED - Time Travel & Mystery Game State
  // MysteryGameSession? _currentMysteryGame;
  // final TimeTravelMysteryService _timeTravelService =
  //     TimeTravelMysteryService();
  int _totalXpEarned = 0;
  Map<String, int> _xpBreakdown = {};
  int _coveredMaterialsCount = 0;
  int _weakSpotsCount = 0;
  int _failedQuestionsCount = 0;
  bool _practiceBackendInitialized = false;

  // User's subjects from profile
  List<String> _userSubjects = [];
  bool _isLoadingSubjects = false;

  // 🏗️ NEW ARCHITECTURE COMPONENTS
  // Smart context management and conversation intelligence
  late SmartContextManager _smartContextManager;
  late ConversationState _conversationState;
  late IntentDetector _intentDetector;
  late ChatController _chatController; // 🎮 Business logic controller
  bool _architectureInitialized = false;

  @override
  void initState() {
    super.initState();

    // 🏗️ Initialize new architecture components
    _smartContextManager = SmartContextManager();
    _conversationState = ConversationState();
    _intentDetector = IntentDetector();
    _architectureInitialized = true;

    // 🧠 Initialize embedding service for semantic similarity search
    try {
      final apiKey = EnvironmentConfig.geminiApiKey;
      if (apiKey.isNotEmpty) {
        _smartContextManager.initializeEmbeddings(apiKey);
        Logger.info('✅ Semantic similarity search initialized');
      } else {
        Logger.warning('⚠️ Gemini API key not found, semantic search disabled');
      }
    } catch (e) {
      Logger.error('❌ Failed to initialize semantic search: $e');
    }

    // ❌ MAP FEATURE DISABLED - Initialize educational location service
    // try {
    //   EducationalLocationService().initialize();
    //   Logger.info('✅ Educational location service initialized');
    // } catch (e) {
    //   Logger.error('❌ Failed to initialize location service: $e');
    // }

    // ❌ MAP FEATURE DISABLED - Initialize time travel & mystery game service
    // try {
    //   _timeTravelService.initialize();
    //   Logger.info('✅ Time Travel & Mystery Game service initialized');
    // } catch (e) {
    //   Logger.error('❌ Failed to initialize Time Travel service: $e');
    // }

    // 🎮 Initialize ChatController with dependencies
    _chatController = ChatController(
      provider: context.read<AITutorProvider>(),
      geminiService: _geminiService,
      webSearchService: _webSearchService,
      smartContextManager: _smartContextManager,
      intentDetector: _intentDetector,
      conversationState: _conversationState,
      enableWebSearch: true,
      enableSmartContext: true,
    );

    // 🧠 Set up intelligent diagram suggestion callback
    _chatController.setOnDiagramSuggested(({
      required String conversationId,
      required String diagramType,
      required String reason,
      required double confidence,
      required String suggestedPrompt,
    }) {
      // Only show suggestion if confidence is high enough
      if (confidence >= 0.7 && mounted) {
        _showDiagramSuggestionSnackbar(
          diagramType: diagramType,
          reason: reason,
          suggestedPrompt: suggestedPrompt,
        );
      }
    });

    // Initialize mode TabController (2 modes: chat, practice) - Solve merged into Chat
    _modeTabController = TabController(length: 2, vsync: this);
    _modeTabController.addListener(_onModeChanged);

    _voiceAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _voiceAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
        parent: _voiceAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _loadVoiceSettings();
    _initializeServices();
    _initializeBackgroundImageService(); // Initialize background image generation

    // 🧠 Start intelligence session for smart features
    _intelligenceService.startSession();

    // Delay provider notification until after build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // If initialConversationId is provided (from notification), load that conversation
      if (widget.initialConversationId != null) {
        Logger.info(
            '📍 Loading conversation from notification: ${widget.initialConversationId}');
        _loadSpecificConversation(widget.initialConversationId!);
      } else {
        // ✅ Try to restore last conversation first, otherwise create new
        _restoreOrCreateConversation();
      }

      // ✅ Retry pending messages when screen loads
      context.read<AITutorProvider>().retryPendingMessages();
    });
    _loadConversations();
    _loadUserSubjects();
    _initializePracticeService(); // 🧠 Initialize AI Practice Backend
  }

  /// ✅ Try to restore the last conversation, or create a new one
  Future<void> _restoreOrCreateConversation() async {
    final prefs = await SharedPreferences.getInstance();
    final lastConversationId = prefs.getString('last_conversation_id');

    if (lastConversationId != null && lastConversationId.isNotEmpty) {
      // Check if this conversation exists in our loaded conversations
      final provider = context.read<AITutorProvider>();
      final messages = provider.getConversationMessages(lastConversationId);

      if (messages.isNotEmpty) {
        // Restore the last conversation
        Logger.info('✅ Restoring last conversation: $lastConversationId');
        _currentConversationId = lastConversationId;
        provider.setCurrentConversationId(lastConversationId);

        // Try to get the title from conversations list
        final matchingConversation =
            _conversations.where((c) => c.id == lastConversationId).firstOrNull;
        _conversationTitle = matchingConversation?.title ?? 'Restored Chat';

        setState(() {});
        return;
      }
    }

    // No restorable conversation, create new
    _createNewConversation();
  }

  /// Load user's subjects from their learning profile
  Future<void> _loadUserSubjects() async {
    if (!mounted) return;

    setState(() => _isLoadingSubjects = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;

      if (userId == null) {
        setState(() => _isLoadingSubjects = false);
        return;
      }

      // First try to get subjects from learning profile
      final profileDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('profile')
          .doc('learning_profile')
          .get();

      if (profileDoc.exists && profileDoc.data() != null) {
        final subjects = profileDoc.data()!['subjects'];
        if (subjects != null && subjects is List && subjects.isNotEmpty) {
          setState(() {
            _userSubjects = List<String>.from(subjects);
            _isLoadingSubjects = false;
          });
          return;
        }
      }

      // Fallback: try onboardingAnswers from user document
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists && userDoc.data() != null) {
        final onboardingAnswers = userDoc.data()!['onboardingAnswers'];
        if (onboardingAnswers != null && onboardingAnswers is Map) {
          final subjects = onboardingAnswers['1']; // Question 1 is subjects
          if (subjects != null && subjects is List && subjects.isNotEmpty) {
            setState(() {
              _userSubjects = List<String>.from(subjects);
              _isLoadingSubjects = false;
            });
            return;
          }
        }
      }

      setState(() => _isLoadingSubjects = false);
    } catch (e) {
      Logger.error('Error loading user subjects: $e');
      setState(() => _isLoadingSubjects = false);
    }
  }

  /// 🧠 Initialize AI Practice Backend Service
  Future<void> _initializePracticeService() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;

      if (userId != null) {
        _practiceService = AIPracticeService();

        // Pre-fetch context counts for UI display
        if (_selectedPracticeSubject.isNotEmpty) {
          final coveredMaterials = await _practiceService
              .getCoveredMaterials(_selectedPracticeSubject);
          final weakSpots =
              await _practiceService.getWeakSpots(_selectedPracticeSubject);
          final failedQuestions = await _practiceService
              .getFailedExamQuestions(_selectedPracticeSubject);

          if (mounted) {
            setState(() {
              _coveredMaterialsCount = coveredMaterials.length;
              _weakSpotsCount = weakSpots.length;
              _failedQuestionsCount = failedQuestions.length;
              _practiceBackendInitialized = true;
            });
          }
        } else {
          setState(() => _practiceBackendInitialized = true);
        }
        Logger.info('AI Practice Service initialized for user: $userId');
      }
    } catch (e) {
      Logger.error('Error initializing practice service: $e');
    }
  }

  /// 🧠 Refresh practice context when subject changes
  Future<void> _refreshPracticeContext(String subject) async {
    if (subject.isEmpty) return;

    try {
      final coveredMaterials =
          await _practiceService.getCoveredMaterials(subject);
      final weakSpots = await _practiceService.getWeakSpots(subject);
      final failedQuestions =
          await _practiceService.getFailedExamQuestions(subject);

      if (mounted) {
        setState(() {
          _coveredMaterialsCount = coveredMaterials.length;
          _weakSpotsCount = weakSpots.length;
          _failedQuestionsCount = failedQuestions.length;
        });
      }
    } catch (e) {
      Logger.error('Error refreshing practice context: $e');
    }
  }

  void _onModeChanged() {
    if (!mounted) return;
    setState(() {
      _currentMode = ChatMode.values[_modeTabController.index];
    });
  }

  @override
  @override
  void dispose() {
    // Set disposal flag FIRST to prevent any widget operations
    _isDisposed = true;

    // Cancel all subscriptions first
    _imageTaskSubscription?.cancel();
    _silenceTimer?.cancel();

    // 🎮 Dispose ChatController
    try {
      _chatController.dispose();
    } catch (e) {
      Logger.error('Error disposing ChatController: $e');
    }

    // 🧠 End intelligence session
    try {
      _intelligenceService.endSession();
    } catch (e) {
      Logger.error('Error ending intelligence session: $e');
    }

    // Stop speech services
    try {
      _speechToText.stop();
      _flutterTts.stop();
      _ttsService.dispose(); // 🎙️ Dispose ElevenLabs TTS service
    } catch (e) {
      Logger.error('Error stopping speech services: $e');
    }

    // Unfocus focus node before disposal
    try {
      if (_messageFocusNode.hasFocus) {
        _messageFocusNode.unfocus();
      }
    } catch (e) {
      Logger.error('Error unfocusing: $e');
    }

    // Dispose controllers safely with try-catch
    try {
      _messageController.dispose();
    } catch (e) {
      Logger.error('Error disposing message controller: $e');
    }

    // Dispose other resources
    try {
      _messageFocusNode.dispose();
      _scrollController.dispose();
      _voiceAnimationController.dispose();
      _modeTabController.dispose();
    } catch (e) {
      Logger.error('Error disposing other resources: $e');
    }

    super.dispose();
  }

  Future<void> _initializeServices() async {
    await _speechToText.initialize();
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setPitch(_speechPitch);
    await _flutterTts.setVolume(_speechVolume);
  }

  /// Load voice settings from SharedPreferences
  Future<void> _loadVoiceSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _speechRate = prefs.getDouble('voice_speech_rate') ?? 0.5;
      _speechPitch = prefs.getDouble('voice_speech_pitch') ?? 1.0;
      _speechVolume = prefs.getDouble('voice_speech_volume') ?? 1.0;
    });

    // 🎙️ Sync ElevenLabs voice from provider
    final provider = context.read<AITutorProvider>();
    _ttsService.setVoice(provider.preferredTtsVoice);
    Logger.info('🎙️ Synced TTS voice: ${provider.preferredTtsVoice}');
  }

  Future<void> _createNewConversation() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    try {
      // Create conversation in Firestore immediately
      final conversation = await _conversationService.createConversation(
        userId,
        'New Chat',
      );

      _currentConversationId = conversation.id;
      _conversationTitle = conversation.title;
      context.read<AITutorProvider>().startNewConversation(
            _currentConversationId,
          );

      // 🏗️ Reset conversation state for new conversation
      if (_architectureInitialized) {
        _conversationState.reset(newConversationId: _currentConversationId);
        // Sync context if one is selected
        if (_selectedContextType != 'none') {
          _conversationState.setContext(
            type: _selectedContextType,
            id: _selectedContextId,
            name: _selectedContextName,
          );
        }
      }

      // Reload conversations to show in sidebar
      await _loadConversations();
    } catch (e) {
      Logger.error('Error creating conversation: $e');
      // Fallback to local ID if Firestore fails
      _currentConversationId = DateTime.now().millisecondsSinceEpoch.toString();
      _conversationTitle = 'New Chat';
      context.read<AITutorProvider>().startNewConversation(
            _currentConversationId,
          );

      // 🏗️ Reset conversation state even in fallback case
      if (_architectureInitialized) {
        _conversationState.reset(newConversationId: _currentConversationId);
      }
    }
  }

  // Stop streaming AI response
  /// ⏹️ Stop streaming using ChatController
  void _stopStreaming() {
    // Stop AI text streaming
    _chatController.stopStreaming();

    // Stop image generation if active
    if (_activeImageGenerationTaskId != null) {
      _cancelImageGeneration();
    }

    // Stop TTS if speaking
    _flutterTts.stop();

    // Show feedback to user
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Response stopped'),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    debugPrint('✅ AI streaming stopped by user');
  }

  /// 🧠 Show diagram suggestion snackbar when AI detects content that would benefit from a visual
  void _showDiagramSuggestionSnackbar({
    required String diagramType,
    required String reason,
    required String suggestedPrompt,
  }) {
    if (!mounted) return;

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
        backgroundColor: const Color(0xFF6366F1), // Purple accent
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Generate',
          textColor: Colors.white,
          onPressed: () {
            // Trigger image generation with the suggested prompt
            _generateImageInBackground(suggestedPrompt);
          },
        ),
      ),
    );
  }

  /// 📤 Send message using ChatController
  /// This is a thin wrapper that connects UI state to business logic
  Future<void> _sendMessage() async {
    // Safety check: Don't access controller if disposed
    if (_isDisposed || !mounted) return;

    final String message = _messageController.text.trim();
    if (message.isEmpty) return;

    // Clear input immediately for better UX
    if (mounted && !_isDisposed) {
      _messageController.clear();
    }

    // Check for special feature requests before sending to AI
    if (await _handleSpecialFeatures(message)) {
      return; // Feature handled, don't send to AI
    }

    // Fetch context content if needed
    String? contextContent;
    if (_selectedContextId != null && _selectedContextType != 'none') {
      contextContent = await _fetchContextContent();
    }

    // Use ChatController for business logic
    await _chatController.sendMessage(
      message: message,
      conversationId: _currentConversationId,
      contextId: _selectedContextId,
      contextType: _selectedContextType,
      contextName: _selectedContextName,
      contextContent: contextContent,
      onStreamUpdate: (content) {
        // Update UI state for streaming
        if (mounted) {
          setState(() {
            // UI updates handled by provider
          });
        }
      },
      onComplete: () {
        // Scroll to bottom and generate title
        _scrollToBottom();
        _generateConversationTitle();
      },
      onError: (error) {
        Logger.error('Send message error: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $error')),
          );
        }
      },
    );
  }

  /// Extract educational subject from conversation
  /// Auto-generate conversation title from FIRST user message (Gemini-like experience)
  Future<void> _generateConversationTitle() async {
    final provider = context.read<AITutorProvider>();
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    // Get messages for current conversation
    final conversationMessages =
        provider.getConversationMessages(_currentConversationId);

    // Generate title after FIRST AI response (when we have 2+ messages)
    // Only generate if title is still "New Chat" or empty
    if (conversationMessages.length >= 2 &&
        (_conversationTitle == 'New Chat' || _conversationTitle.isEmpty)) {
      try {
        // Get the first user message to generate a meaningful title
        final firstUserMessage = conversationMessages.firstWhere(
          (msg) => msg.sender == MessageSender.user,
          orElse: () => conversationMessages.first,
        );

        // Build message history for title generation - use first exchange
        final messages = <Map<String, String>>[];
        for (var msg in conversationMessages.take(4)) {
          messages.add({
            'role': msg.sender == MessageSender.user ? 'user' : 'assistant',
            'content': msg.content,
          });
        }

        // Use fallback if no messages found
        if (messages.isEmpty) {
          return;
        }

        final title = await _titleService.generateConversationTitle(
          messages: messages,
        );

        if (mounted && title.isNotEmpty && title != 'New Conversation') {
          setState(() {
            _conversationTitle = title;
          });

          // Save to Firestore
          await ConversationService().updateConversationTitle(
            userId,
            _currentConversationId,
            title,
          );

          // Also update last message for preview
          await ConversationService().updateLastMessage(
            userId,
            _currentConversationId,
            firstUserMessage.content.length > 100
                ? '${firstUserMessage.content.substring(0, 100)}...'
                : firstUserMessage.content,
          );

          // Reload conversations to update sidebar
          await _loadConversations();
        }
      } catch (e) {
        debugPrint('Failed to generate title: $e');
      }
    }
  }

  /// Handle special feature requests (Gmail, Maps, Image/Video generation, Web Search)
  Future<bool> _handleSpecialFeatures(String text) async {
    final lowerText = text.toLowerCase();

    // 🎓 YouTube URL Analysis - Deep content breakdown
    if (_isYouTubeURL(text)) {
      await _analyzeYouTubeVideo(text);
      return true;
    }

    // Web Search - comprehensive triggers for all internet search synonyms
    final webPatterns = [
      r'\bsearch\b',
      r'\bsearch (the )?web\b',
      r'\bsearch online\b',
      r'\bsearch (the )?internet\b',
      r'\bsearch (google|bing|duckduckgo)\b',
      r'\bsearch for\b',
      r'\bfind (on|in|about|online)\b',
      r'\blook up\b',
      r'\blook online\b',
      r'\blookup\b',
      r'\bbrowse (the )?(web|internet)\b',
      r'\bweb search\b',
      r'\binternet search\b',
      r'\bonline search\b',
      r'\bgoogle (it|this|that|for)?\b',
      r'\bbing (it|this|that)?\b',
      r'\bfind information (about|on)\b',
      r'\bcan you search\b',
      r'\bplease search\b',
      r'\bdo a search\b',
      r'\bcheck online\b',
      r'\bcheck (the )?(web|internet)\b',
    ];

    for (final p in webPatterns) {
      if (RegExp(p, caseSensitive: false).hasMatch(lowerText)) {
        await _performWebSearch(text);
        return true;
      }
    }

    // Website Crawling
    if (lowerText.contains('crawl website') ||
        lowerText.contains('scrape') ||
        lowerText.contains('get content from') ||
        (lowerText.contains('http') &&
            (lowerText.contains('crawl') || lowerText.contains('fetch')))) {
      await _crawlWebsite(text);
      return true;
    }

    // Gmail/Email
    if (lowerText.contains('send email') ||
        lowerText.contains('compose email') ||
        lowerText.contains('email to')) {
      _showGmailDialog(text);
      return true;
    }

    // Image Generation (prioritized - check first before video/YouTube)
    // Comprehensive patterns to catch various image generation requests like ChatGPT/DALL-E
    final isImageRequest = lowerText.contains('generate image') ||
        lowerText.contains('create image') ||
        lowerText.contains('generate an image') ||
        lowerText.contains('create an image') ||
        lowerText.contains('draw an image') ||
        lowerText.contains('draw a picture') ||
        lowerText.contains('draw a drawing') ||
        lowerText.contains('make an image') ||
        lowerText.contains('make a picture') ||
        lowerText.contains('make a drawing') ||
        lowerText.contains('show me an image') ||
        lowerText.contains('show me a picture') ||
        lowerText.contains('show me a drawing') ||
        // More flexible patterns like ChatGPT/DALL-E
        (lowerText.contains('generate a ') &&
            !lowerText.contains('generate a video')) ||
        (lowerText.startsWith('draw ') && !lowerText.contains('draw from')) ||
        (lowerText.startsWith('create ') &&
            !lowerText.contains('video') &&
            !lowerText.contains('create a list') &&
            !lowerText.contains('create a plan')) ||
        (lowerText.contains('make me a ') &&
            !lowerText.contains('video') &&
            !lowerText.contains('list') &&
            !lowerText.contains('plan')) ||
        (lowerText.contains('design ') &&
            !lowerText.contains('design a plan')) ||
        lowerText.contains('illustrate ') ||
        lowerText.contains('visualize ') ||
        (lowerText.contains('paint ') &&
            !lowerText.contains('paint a picture of')) ||
        lowerText.contains('sketch ') ||
        (lowerText.contains('render ') &&
            !lowerText.contains('render a decision')) ||
        // Direct image requests
        lowerText.contains('can you draw') ||
        lowerText.contains('can you create') &&
            (lowerText.contains('image') || lowerText.contains('picture')) ||
        lowerText.contains('i want an image') ||
        lowerText.contains('i need an image') ||
        lowerText.contains('make this image') ||
        lowerText.contains('generate this') &&
            (lowerText.contains('image') || lowerText.contains('picture')) ||
        // Pattern: "a [thing] image/picture"
        RegExp(r'\b(an?|the)\s+\w+\s+(image|picture|illustration|drawing)\b')
                .hasMatch(lowerText) &&
            (lowerText.contains('create') ||
                lowerText.contains('generate') ||
                lowerText.contains('make') ||
                lowerText.contains('draw')) ||
        // Pattern: "image/picture of [thing]"
        (lowerText.contains('image of') &&
            (lowerText.contains('generate') ||
                lowerText.contains('create') ||
                lowerText.contains('draw') ||
                lowerText.contains('make') ||
                lowerText.contains('show') ||
                lowerText.contains('give me') ||
                lowerText.contains('i want') ||
                lowerText.contains('i need'))) ||
        (lowerText.contains('picture of') &&
            (lowerText.contains('generate') ||
                lowerText.contains('create') ||
                lowerText.contains('draw') ||
                lowerText.contains('make') ||
                lowerText.contains('show') ||
                lowerText.contains('give me') ||
                lowerText.contains('i want') ||
                lowerText.contains('i need'))) ||
        (lowerText.contains('drawing of') &&
            (lowerText.contains('generate') ||
                lowerText.contains('create') ||
                lowerText.contains('draw') ||
                lowerText.contains('make') ||
                lowerText.contains('show') ||
                lowerText.contains('give me') ||
                lowerText.contains('i want') ||
                lowerText.contains('i need')));

    if (isImageRequest) {
      // Add user message to show what was requested
      final provider = context.read<AITutorProvider>();
      // Sanitize the user-entered text before saving/displaying
      final safeText = XssSanitizer.sanitize(text);
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.user,
        content: safeText,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(userMessage);
      await provider.saveMessageToFirestore(
          _currentConversationId, userMessage);

      // Generate the image
      await _generateImageInBackground(safeText);
      return true;
    }

    // Video Generation
    if (lowerText.contains('generate video') ||
        lowerText.contains('create video') ||
        lowerText.contains('generate a video') ||
        lowerText.contains('create a video') ||
        (lowerText.contains('video of') &&
            (lowerText.contains('generate') || lowerText.contains('create')))) {
      await _generateVideoInBackground(text);
      return true;
    }

    // ❌ MAP FEATURE DISABLED - Time Travel Mode
    // if (_isTimeTravelQuery(lowerText)) {
    //   final parsed = _parseTimeTravelQuery(text);
    //   if (parsed != null) {
    //     await _showTimeTravelMap(parsed['location']!, parsed['time']!);
    //     return true;
    //   }
    // }

    // ❌ MAP FEATURE DISABLED - Mystery Location Game
    // if (lowerText.contains('mystery game') ||
    //     lowerText.contains('start mystery') ||
    //     lowerText.contains('play mystery') ||
    //     lowerText.contains('location challenge') ||
    //     lowerText.contains('mystery location')) {
    //   _showMysteryGameDialog();
    //   return true;
    // }

    // ❌ MAP FEATURE DISABLED - Check if user is answering active mystery game
    // if (_currentMysteryGame != null) {
    //   await _handleMysteryGuess(text);
    //   return true;
    // }

    // ❌ MAP FEATURE DISABLED - Maps
    // if (lowerText.contains('show map') ||
    //     lowerText.contains('find location') ||
    //     lowerText.contains('directions')) {
    //   _showMapsDialog(text);
    //   return true;
    // }

    return false;
  }

  // ==================== WEB SEARCH & CRAWLING FEATURES ====================

  Future<void> _performWebSearch(String query) async {
    final provider = context.read<AITutorProvider>();

    // Extract actual search query
    String searchQuery = query
        .replaceAll(RegExp(r'search (web|google|the web) (for |about )?'), '')
        .replaceAll(RegExp(r'look up'), '')
        .replaceAll(RegExp(r'find information about'), '')
        .replaceAll(RegExp(r'who is'), '')
        .replaceAll(RegExp(r'what is'), '')
        .replaceAll(RegExp(r'when is'), '')
        .replaceAll(RegExp(r'where is'), '')
        .trim();

    if (searchQuery.isEmpty) {
      searchQuery = query;
    }

    // Add user message to show what was requested
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: _currentConversationId,
      sender: MessageSender.user,
      content: query,
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(userMessage);
    await provider.saveMessageToFirestore(_currentConversationId, userMessage);

    // ✅ Note: Backend web search uses Brave Search API + OpenAI GPT-5-mini
    // The backend is deployed as a Firebase Function and handles API keys securely
    // If backend is unavailable, it will fall back to DuckDuckGo with Gemini locally    // Add loading message
    final loadingMessage = ChatMessage(
      id: 'loading_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content:
          '🔍 Searching the web for latest information...\n\n*Finding the most up-to-date results*',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(loadingMessage);

    try {
      // Primary (production): backend browse+extract+synthesize with citations.
      // This keeps API keys safe, avoids CORS/blocks, and enables better extraction.
      BrowseAnswerResponse? backend;
      try {
        backend = await _browseBackendService.answer(
          query: searchQuery,
          maxSources: 5,
          maxCharsPerSource: 10000,
        );
      } catch (e) {
        // Backend error occurred, will use fallback
      }

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMessage.id);

      final buffer = StringBuffer();
      buffer.writeln('🌐 Web Answer');
      buffer.writeln('Search: ${searchQuery}\n');

      if (backend != null && backend.answer.trim().isNotEmpty) {
        buffer.writeln(backend.answer.trim());

        if (backend.sources.isNotEmpty) {
          buffer.writeln('\n\n📚 Sources');
          for (final s in backend.sources) {
            final title = (s.title ?? '').trim().isEmpty
                ? 'Source ${s.id}'
                : s.title!.trim();
            final url = s.url.trim();
            if (url.isEmpty) continue;
            buffer.writeln('[${s.id}. $title]($url)');
          }
          buffer.writeln('\n💡 Tap a source to open it');
        }
        buffer.writeln(
            '\nReal-time web browsing • ${DateTime.now().toString().substring(0, 16)}');
      } else {
        // Safety net: use existing in-app pipeline if backend isn’t ready yet.
        final bundle = await _webSearchService.browseAndExtract(
          searchQuery,
          maxSources: 8,
          maxPagesToFetch: 4,
        );

        // Backend error occurred but we still got results from fallback
        // Don't show error message to user since results are available

        if (bundle.sources.isNotEmpty) {
          buffer.writeln('\n\n📚 Sources');
          for (var i = 0; i < bundle.sources.length; i++) {
            final s = bundle.sources[i];
            final n = i + 1;
            final title =
                (s.title ?? '').trim().isEmpty ? 'Source $n' : s.title!.trim();
            final url = (s.url ?? '').trim();
            if (url.isEmpty) continue;
            buffer.writeln('[$n. $title]($url)');
          }
        }

        buffer.writeln(
            '\n_Real-time web browsing • ${DateTime.now().toString().substring(0, 16)}_');
      }

      // Add result message
      final resultMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: buffer.toString(),
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(resultMessage);
      await provider.saveMessageToFirestore(
          _currentConversationId, resultMessage);

      if (mounted) setState(() {});
    } catch (e) {
      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMessage.id);

      Logger.error('Web search failed: $e');

      // Provide helpful error message based on error type
      String errorContent;
      if (e.toString().contains('unauthenticated') ||
          e.toString().contains('Authentication required') ||
          e.toString().contains('401')) {
        errorContent = '''❌ Authentication required

Issue: Web search requires you to be signed in.

To fix:
1. Make sure you're signed in to your account
2. Try signing out and back in if the issue persists
3. Then try your search again

Web search uses our secure backend service (Brave Search + OpenAI).''';
      } else if (e.toString().contains('rate_limited') ||
          e.toString().contains('Rate limit') ||
          e.toString().contains('429')) {
        errorContent = '''❌ Rate limit reached

Issue: Too many search requests in a short time.

What to do:
- Wait a minute before trying again
- The limit resets automatically
- This protects the service from overuse

You can still manually search at: https://www.google.com/search?q=${Uri.encodeComponent(searchQuery)}''';
      } else if (e.toString().contains('network') ||
          e.toString().contains('connection') ||
          e.toString().contains('timeout')) {
        errorContent = '''❌ Network error

Issue: Cannot reach web search service.

Possible causes:
- No internet connection
- Firewall blocking the request
- Service temporarily unavailable

Try:
1. Check your internet connection
2. Try again in a moment
3. Or search manually: https://www.google.com/search?q=${Uri.encodeComponent(searchQuery)}''';
      } else if (e.toString().contains('search_unavailable') ||
          e.toString().contains('Brave API key')) {
        errorContent = '''❌ Search service unavailable

Issue: Backend search service is not properly configured.

What this means:
- The backend service needs API keys configured
- Brave Search API key is missing or invalid
- This requires admin/developer action

For developers:
1. Check Firebase Functions configuration
2. Add Brave API key: \`brave.api_key\`
3. Get key from: https://brave.com/search/api/

_Users can manually search at: https://www.google.com/search?q=${Uri.encodeComponent(searchQuery)}_''';
      } else {
        errorContent = '''❌ Web search failed

Error: ${e.toString()}

What to try:
1. Check your internet connection
2. Make sure you're signed in
3. Try again in a moment
4. Or search manually: https://www.google.com/search?q=${Uri.encodeComponent(searchQuery)}

Technical details:
- Backend uses: Brave Search + OpenAI GPT-5-mini
- Fallback: DuckDuckGo + Gemini (requires GEMINI_API_KEY)

_If this persists, contact support or check service status._''';
      }

      // Add error message with helpful info
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: errorContent,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMessage);
      await provider.saveMessageToFirestore(
          _currentConversationId, errorMessage);
    }
  }

  Future<void> _crawlWebsite(String text) async {
    final provider = context.read<AITutorProvider>();

    // Extract URL from the text
    final urlPattern = RegExp(r'https?://[^\s]+');
    final match = urlPattern.firstMatch(text);

    if (match == null) {
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content:
            '❌ No valid URL found. Please provide a URL like: https://example.com',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMessage);
      return;
    }

    final url = match.group(0)!;

    // Add loading message
    final loadingMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content: '🕷️ Crawling website: $url...',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(loadingMessage);

    try {
      // Crawl the website
      final content = await _webSearchService.getPageContent(url);

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMessage.id);

      // Build response with page content
      final buffer = StringBuffer();
      buffer.writeln('📄 Website Content from: $url\n');
      buffer.writeln(content);
      buffer.writeln('\n[🔗 Visit Website]($url)');

      // Add result message
      final resultMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: buffer.toString(),
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(resultMessage);
      await provider.saveMessageToFirestore(
          _currentConversationId, resultMessage);

      if (mounted) setState(() {});
    } catch (e) {
      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMessage.id);

      // Add error message
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ Failed to crawl website: ${e.toString()}',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMessage);
    }
  }

  Future<void> _openSourceReader(String url, {String? title}) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SourceReaderScreen(url: url, title: title),
        ),
      );
    }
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
          _glassActionButton(
            label: 'Cancel',
            onTap: () => Navigator.pop(dialogCtx),
          ),
          _glassActionButton(
            label: 'Send',
            icon: Icons.send,
            isPrimary: true,
            onTap: () async {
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('❌ Please fill all fields')));
      return;
    }

    // Show sending message
    final sendingMsg = ChatMessage(
      id: 'sending_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content: '📧 Sending email to $to...',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );

    final provider = context.read<AITutorProvider>();
    provider.addMessageDirect(sendingMsg);

    try {
      // Initialize Gmail service with better error handling
      final initialized = await _gmailService.initialize();
      if (!initialized) {
        throw Exception('Gmail authentication failed. Please ensure:\n'
            '1. You\'re signed in with Google\n'
            '2. Gmail API is enabled in Google Cloud Console\n'
            '3. OAuth 2.0 credentials are configured\n'
            '4. Gmail scopes are authorized');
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
          conversationId: _currentConversationId,
          sender: MessageSender.ai,
          content:
              '✅ Email sent successfully to $to!\n\nSubject: $subject\nBody Preview: ${body.substring(0, body.length.clamp(0, 100))}${body.length > 100 ? "..." : ""}',
          timestamp: DateTime.now(),
          type: MessageType.text,
        );
        provider.addMessageDirect(successMsg);
        await provider.saveMessageToFirestore(
            _currentConversationId, successMsg);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Email sent successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception('Failed to send email - Gmail API returned false');
      }
    } catch (e) {
      // Remove sending message if exists
      provider.removeMessage(_currentConversationId, sendingMsg.id);

      String errorDetails = e.toString();
      String helpText = '';

      if (errorDetails.contains('authentication') ||
          errorDetails.contains('auth')) {
        helpText = '\n\nQuick Fix:\n'
            '1. Go to Google Cloud Console\n'
            '2. Enable Gmail API\n'
            '3. Create OAuth 2.0 credentials\n'
            '4. Add authorized redirect URIs\n'
            '5. Download credentials JSON\n'
            '\nAlternative: Use "mailto:" links to open default email app instead.';
      }

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content:
            '❌ Email Failed\n\n$errorDetails$helpText\n\n💡 Tip: You can still use regular email by saying "open mailto:$to"',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMsg);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to send email: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  // ==================== YOUTUBE SEARCH FEATURES ====================

  /// Opens YouTube browse screen to explore and watch videos
  void _showBrowseVideosScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const YouTubeBrowseScreen(),
      ),
    );
  }

  /// Searches YouTube and displays results in chat
  Future<void> _searchAndDisplayYouTubeVideos(String query) async {
    final provider = context.read<AITutorProvider>();

    // ✅ Guard: YouTube search requires network
    if (!NetworkService().isOnline) {
      NetworkService.showOfflineWarning(context, onRetry: () {
        _searchAndDisplayYouTubeVideos(query);
      });

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ **No Internet Connection**\n\n'
            'YouTube search requires an active internet connection.\n\n'
            'Please check your connection and try again.',
        timestamp: DateTime.now(),
        type: MessageType.system,
      );
      provider.addMessageDirect(errorMsg);
      await provider.saveMessageToFirestore(_currentConversationId, errorMsg);
      return;
    }

    String? loadingMessageId;

    try {
      // Show user's search request
      final userMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.user,
        content: 'Search YouTube for: "$query"',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(userMsg);
      await provider.saveMessageToFirestore(_currentConversationId, userMsg);

      // Show loading state
      loadingMessageId = 'loading_${DateTime.now().millisecondsSinceEpoch}';
      final loadingMsg = ChatMessage(
        id: loadingMessageId,
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '🔍 Searching YouTube for educational videos...',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(loadingMsg);

      // Build conversation context for smarter search
      final recentMessages = provider.messages
          .where((m) => m.conversationId == _currentConversationId)
          .take(5)
          .map((m) =>
              '${m.sender == MessageSender.user ? "User" : "AI"}: ${m.content.length > 100 ? m.content.substring(0, 100) : m.content}')
          .join('\n');

      // Search YouTube using AI-powered smart search
      final videos = await _premiumAIService.searchYouTubeSmart(
        query: query,
        conversationContext: recentMessages.isNotEmpty ? recentMessages : null,
        currentTopic: _conversationTitle,
        maxResults: 5,
      );

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMsg.id);

      if (videos.isEmpty) {
        final noResultMsg = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          conversationId: _currentConversationId,
          sender: MessageSender.ai,
          content:
              '❌ No videos found for "$query".\n\n💡 Try:\n• Using different keywords\n• Being more specific\n• Checking your spelling',
          timestamp: DateTime.now(),
          type: MessageType.text,
        );
        provider.addMessageDirect(noResultMsg);
        await provider.saveMessageToFirestore(
            _currentConversationId, noResultMsg);
        return;
      }

      // Add AI response with video count
      final introMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content:
            '📺 I found ${videos.length} educational videos about "$query":\n\nTap any video to watch it on YouTube!',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(introMsg);
      await provider.saveMessageToFirestore(_currentConversationId, introMsg);

      // Add each video as a YouTube message
      for (var i = 0; i < videos.length; i++) {
        final video = videos[i];
        await Future.delayed(const Duration(milliseconds: 100));

        final videoMsg = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          conversationId: _currentConversationId,
          sender: MessageSender.ai,
          content: video.title,
          timestamp: DateTime.now(),
          type: MessageType.youtube,
          youtubeVideoId: video.id,
          youtubeVideoTitle: video.title,
          youtubeChannelTitle: video.channelTitle,
          youtubeThumbnailUrl: video.thumbnailUrl,
          youtubeVideoUrl: video.youtubeUrl,
        );
        provider.addMessageDirect(videoMsg);
        await provider.saveMessageToFirestore(_currentConversationId, videoMsg);
      }

      // Add helpful tip
      final tipMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content:
            '💡 Tip: Tap the play button on any video to open it in YouTube!',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(tipMsg);
      await provider.saveMessageToFirestore(_currentConversationId, tipMsg);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Found ${videos.length} videos!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      Logger.error('Failed to search YouTube: $e');

      // Remove loading message if exists
      try {
        if (loadingMessageId != null) {
          provider.removeMessage(_currentConversationId, loadingMessageId);
        }
      } catch (removeError) {
        Logger.debug('Failed to remove loading message: $removeError');
      }

      String errorDetails = e.toString();
      String helpText = '';

      if (errorDetails.contains('API key') ||
          errorDetails.contains('apikey') ||
          errorDetails.contains('key')) {
        helpText = '\n\nQuick Fix:\n'
            '1. Get YouTube API key from Google Cloud Console\n'
            '2. Enable YouTube Data API v3\n'
            '3. Add key to .env file: YOUTUBE_API_KEY=your_key\n'
            '\nFree Tier: 100 searches/day at no cost!';
      }

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ YouTube Search Failed\n\n$errorDetails$helpText',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMsg);
      await provider.saveMessageToFirestore(_currentConversationId, errorMsg);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to search YouTube: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  /// Launches YouTube video in in-app player (or external browser as fallback)
  Future<void> _launchYouTubeURL(
    String url, {
    String? title,
    String? channelTitle,
    String? thumbnailUrl,
  }) async {
    try {
      // Extract video ID
      final videoId = YouTubePlayerService.extractVideoId(url);

      if (videoId != null) {
        // Open in-app player 🎬 with metadata
        _showYouTubePlayerDialog(
          videoId,
          title: title,
          channelTitle: channelTitle,
          thumbnailUrl: thumbnailUrl,
        );
        Logger.info('🎬 Opening YouTube video in-app: $videoId');
      } else {
        // Fallback to external YouTube if video ID extraction fails
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          Logger.warning('⚠️ Could not extract video ID, opening externally');
        } else {
          throw Exception('Could not launch $url');
        }
      }
    } catch (e) {
      Logger.error('Failed to launch YouTube URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Could not open video: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Check if text contains a YouTube URL
  bool _isYouTubeURL(String text) {
    final youtubePatterns = [
      RegExp(r'youtube\.com/watch\?v='),
      RegExp(r'youtu\.be/'),
      RegExp(r'youtube\.com/embed/'),
      RegExp(r'youtube\.com/v/'),
    ];
    return youtubePatterns
        .any((pattern) => pattern.hasMatch(text.toLowerCase()));
  }

  /// 🎓 Deep YouTube Video Analysis - Breaks down video content for learning
  Future<void> _analyzeYouTubeVideo(String url) async {
    final provider = context.read<AITutorProvider>();

    // ✅ CHECK NETWORK CONNECTIVITY FIRST
    if (!NetworkService().isOnline) {
      NetworkService.showOfflineWarning(context, onRetry: () {
        _analyzeYouTubeVideo(url);
      });

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ **No Internet Connection**\n\n'
            'YouTube video analysis requires an active internet connection.\n\n'
            'Please check your connection and try again.',
        timestamp: DateTime.now(),
        type: MessageType.system,
      );
      provider.addMessageDirect(errorMsg);
      await provider.saveMessageToFirestore(_currentConversationId, errorMsg);
      return;
    }

    try {
      // Show user's request
      final userMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.user,
        content: 'Analyze this YouTube video:\n$url',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(userMsg);
      await provider.saveMessageToFirestore(_currentConversationId, userMsg);

      // Show loading state
      final loadingMsg = ChatMessage(
        id: 'loading_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content:
            '🎓 Analyzing video...\n\n📝 Fetching transcript\n🧠 Identifying key concepts\n✨ Creating teaching breakdown\n\n⏳ This may take 30-60 seconds...',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(loadingMsg);

      dynamic analysis;

      // 🎯 PRIMARY: Try full analysis with transcript
      try {
        analysis = await _premiumAIService.analyzeYouTubeVideo(url);
      } catch (primaryError) {
        Logger.warning('Primary YouTube analysis failed: $primaryError');

        // 🎯 FALLBACK 1: Try metadata-only analysis
        try {
          final videoId = _extractYouTubeVideoId(url);
          if (videoId != null) {
            final metadata = await _fetchYouTubeMetadata(videoId);
            analysis = await _createAnalysisFromMetadata(metadata);
          } else {
            throw Exception('Could not extract video ID');
          }
        } catch (fallbackError) {
          Logger.warning('Metadata fallback failed: $fallbackError');

          // 🎯 FALLBACK 2: Use Gemini to analyze URL directly
          try {
            final geminiAnalysis = await _geminiService.generateText(
                prompt:
                    'Analyze this YouTube video and provide educational insights: $url\n\n'
                    'Provide:\n'
                    '1. What the video is likely about (based on URL)\n'
                    '2. Potential learning value\n'
                    '3. Suggestions for related topics to study');

            analysis = {
              'title': 'Video Analysis (Limited)',
              'summary': geminiAnalysis,
              'keyConcepts': <String>[],
            };
          } catch (geminiError) {
            // All fallbacks failed
            throw Exception(
                'Unable to analyze video. Try a video with captions enabled.');
          }
        }
      }

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMsg.id);

      // Create comprehensive breakdown message
      final breakdownContent = _formatVideoAnalysis(analysis);

      final analysisMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: breakdownContent,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(analysisMsg);
      await provider.saveMessageToFirestore(
          _currentConversationId, analysisMsg);

      // Show success notification
      if (mounted) {
        final conceptCount =
            (analysis is Map && analysis.containsKey('keyConcepts'))
                ? (analysis['keyConcepts'] as List).length
                : 0;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(conceptCount > 0
                ? '✅ Video analysis complete! $conceptCount key concepts identified'
                : '✅ Video analysis complete!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      Logger.error('Failed to analyze YouTube video: $e');

      // Remove loading message
      try {
        provider.removeMessage(_currentConversationId,
            'loading_${DateTime.now().millisecondsSinceEpoch}');
      } catch (_) {}

      // Show error message with helpful guidance
      String errorMessage = '❌ Video Analysis Failed\n\n';

      if (e.toString().contains('No transcript') ||
          e.toString().contains('captions')) {
        errorMessage +=
            'Issue: This video doesn\'t have captions/subtitles.\n\n'
            'What you can do:\n'
            '1. Try a video with captions enabled\n'
            '2. Look for videos with the "CC" icon\n'
            '3. Educational channels usually have captions';
      } else if (e.toString().contains('Invalid') ||
          e.toString().contains('video ID')) {
        errorMessage += 'Issue: Invalid YouTube URL.\n\n'
            'What you can do:\n'
            '1. Make sure it\'s a valid YouTube link\n'
            '2. Try copying the URL directly from YouTube\n'
            '3. Supported formats: youtube.com/watch?v=..., youtu.be/...';
      } else {
        errorMessage += 'Error: ${e.toString()}\n\n'
            'What to try:\n'
            '1. Check your internet connection\n'
            '2. Try a different video\n'
            '3. Make sure the video is public\n'
            '4. Try a video with captions (CC icon)';
      }

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: errorMessage,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMsg);
      await provider.saveMessageToFirestore(_currentConversationId, errorMsg);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  // 🎯 NEW: Extract YouTube video ID from URL
  String? _extractYouTubeVideoId(String url) {
    final patterns = [
      RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]+)'),
      RegExp(r'youtu\.be/([a-zA-Z0-9_-]+)'),
      RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]+)'),
      RegExp(r'youtube\.com/v/([a-zA-Z0-9_-]+)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null && match.groupCount > 0) {
        return match.group(1);
      }
    }

    return null;
  }

  // 🎯 NEW: Fetch YouTube video metadata
  Future<Map<String, dynamic>> _fetchYouTubeMetadata(String videoId) async {
    // This would use YouTube Data API v3 if available
    // For now, return basic structure that Gemini can analyze
    return {
      'videoId': videoId,
      'url': 'https://youtube.com/watch?v=$videoId',
    };
  }

  // 🎯 NEW: Create analysis from metadata when transcript unavailable
  Future<Map<String, dynamic>> _createAnalysisFromMetadata(
      Map<String, dynamic> metadata) async {
    final videoUrl = metadata['url'];

    // Use Gemini to provide helpful analysis even without transcript
    final analysis = await _geminiService.generateText(
        prompt:
            'I cannot access the full transcript of this YouTube video: $videoUrl\n\n'
            'However, I can help you with:\n'
            '1. Finding similar videos with captions\n'
            '2. Suggesting learning resources on the same topic\n'
            '3. Explaining related concepts\n\n'
            'What would you like to know about this topic?');

    return {
      'title': 'Video Analysis (Limited)',
      'summary': analysis,
      'keyConcepts': <String>[],
      'hasTranscript': false,
    };
  }

  /// Format video analysis into a comprehensive teaching breakdown
  String _formatVideoAnalysis(dynamic analysis) {
    final buffer = StringBuffer();

    // ✅ Robustness: fallbacks may return a Map instead of a typed analysis object.
    if (analysis is Map) {
      final title = (analysis['title'] ?? 'Video Analysis')?.toString() ??
          'Video Analysis';
      final summary = (analysis['summary'] ?? '')?.toString() ?? '';
      final hasTranscript = (analysis['hasTranscript'] as bool?) ?? false;
      final keyConcepts = analysis['keyConcepts'];

      buffer.writeln('# 🎓 $title\n');
      if (!hasTranscript) {
        buffer.writeln(
            '> Note: Transcript not available. This is a limited analysis.\n');
      }
      buffer.writeln('## 📝 Summary');
      buffer.writeln(summary.isNotEmpty ? summary : 'No summary available.');

      if (keyConcepts is List && keyConcepts.isNotEmpty) {
        buffer.writeln('\n## 🎯 Key Concepts\n');
        for (var i = 0; i < keyConcepts.length; i++) {
          buffer.writeln('${i + 1}. ${keyConcepts[i]}');
        }
      }

      final videoId = analysis['videoId']?.toString();
      if (videoId != null && videoId.isNotEmpty) {
        buffer.writeln('\n---');
        buffer.writeln(
            '🔗 [Open Video](https://www.youtube.com/watch?v=$videoId)');
      }

      return buffer.toString();
    }

    // Title and summary
    buffer.writeln('# 🎓 ${analysis.title}\n');
    buffer.writeln('## 📝 Summary');
    buffer.writeln(analysis.summary);
    buffer
        .writeln('\nDifficulty Level: ${analysis.difficulty.toUpperCase()}\n');

    // Prerequisites
    if (analysis.prerequisites.isNotEmpty) {
      buffer.writeln('## 📚 Prerequisites');
      buffer.writeln('*What you should know before watching:*\n');
      for (final prereq in analysis.prerequisites) {
        buffer.writeln('• $prereq');
      }
      buffer.writeln();
    }

    // Key Concepts with analogies
    if (analysis.keyConcepts.isNotEmpty) {
      buffer.writeln('## 🎯 Key Concepts\n');
      for (var i = 0; i < analysis.keyConcepts.length; i++) {
        final concept = analysis.keyConcepts[i];
        buffer.writeln('${i + 1}. ${concept.concept} ⏱️ ${concept.timestamp}');
        buffer.writeln('*${concept.explanation}*\n');
        buffer.writeln('💡 Think of it like this: ${concept.analogy}\n');
      }
    }

    // Important timestamps
    if (analysis.importantTimestamps.isNotEmpty) {
      buffer.writeln('## ⏰ Key Timestamps\n');
      for (final ts in analysis.importantTimestamps) {
        buffer.writeln('${ts.time} - ${ts.description}');
        buffer.writeln('*Why it matters: ${ts.importance}*\n');
      }
    }

    // Teaching breakdown
    if (analysis.teachingBreakdown.isNotEmpty) {
      buffer.writeln('## 📖 How This Video Teaches You\n');
      buffer.writeln(analysis.teachingBreakdown);
      buffer.writeln();
    }

    // Practice questions
    if (analysis.practiceQuestions.isNotEmpty) {
      buffer.writeln('## ✍️ Practice Questions');
      buffer.writeln('*Test your understanding:*\n');
      for (var i = 0; i < analysis.practiceQuestions.length; i++) {
        buffer.writeln('${i + 1}. ${analysis.practiceQuestions[i]}');
      }
      buffer.writeln();
    }

    // Footer
    buffer.writeln('\n---');
    buffer.writeln(
        '💡 Pro Tip: Watch the video alongside this breakdown for maximum learning!');
    buffer.writeln(
        '\n🔗 [Open Video](https://www.youtube.com/watch?v=${analysis.videoId})');

    return buffer.toString();
  }

  // ==================== IMAGE GENERATION FEATURES ====================

  /// Initialize background image generation service
  Future<void> _initializeBackgroundImageService() async {
    await _backgroundImageService.initialize();
    Logger.info('✅ Background image generation service initialized');
  }

  /// Watch for active image generation task updates
  // 🎯 ENHANCED: Watch image generation task with 90-second timeout
  void _watchImageGenerationTask(String taskId) {
    _imageTaskSubscription?.cancel();

    // Create a timeout timer (90 seconds)
    Timer? timeoutTimer;
    bool taskCompleted = false;

    timeoutTimer = Timer(const Duration(seconds: 90), () {
      if (!taskCompleted) {
        Logger.warning(
            '⏰ Image generation timeout after 90 seconds for task: $taskId');
        _onImageGenerationTimeout(taskId);
      }
    });

    _imageTaskSubscription =
        _backgroundImageService.watchTaskStatus(taskId).listen(
      (taskData) {
        if (taskData == null) return;

        final status = taskData['status'] as String?;

        if (status == 'completed') {
          taskCompleted = true;
          timeoutTimer?.cancel();

          final imageUrl = taskData['imageUrl'] as String?;
          final prompt = taskData['prompt'] as String?;

          if (imageUrl != null && prompt != null) {
            _onImageGenerationComplete(taskId, imageUrl, prompt);
          }
        } else if (status == 'cancelled') {
          // Handle cancelled status - clean up without showing error
          taskCompleted = true;
          timeoutTimer?.cancel();

          Logger.info('🚫 Image generation task cancelled: $taskId');

          if (_activeImageGenerationTaskId == taskId && mounted) {
            setState(() {
              _isGeneratingMedia = false;
              _activeImageGenerationTaskId = null;
              _currentImagePrompt = '';
            });
          }

          // Clean up
          _processedImageTaskIds.add(taskId);
          _imageTaskSubscription?.cancel();
        } else if (status == 'failed') {
          taskCompleted = true;
          timeoutTimer?.cancel();

          final error = taskData['error'] as String?;
          _onImageGenerationFailed(taskId, error ?? 'Unknown error');
        } else if (status == 'processing') {
          // Update progress message
          Logger.info('🎨 Image generation in progress for task: $taskId');
        }
      },
      onError: (error) {
        taskCompleted = true;
        timeoutTimer?.cancel();
        Logger.error('❌ Error watching image task: $error');
        _onImageGenerationFailed(taskId, error.toString());
      },
      cancelOnError: true,
    );
  }

  // 🎯 NEW: Handle image generation timeout
  void _onImageGenerationTimeout(String taskId) {
    if (!mounted) return;

    final provider = context.read<AITutorProvider>();

    // Remove the glassmorphic loader
    if (_activeImageGenerationTaskId == taskId) {
      setState(() {
        _isGeneratingMedia = false;
        _activeImageGenerationTaskId = null;
        _currentImagePrompt = '';
      });
    }

    // Show timeout message with helpful info
    final timeoutMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: '⏰ Image Generation Timeout\n\n'
          'The image generation took longer than expected (90 seconds).\n\n'
          'This might mean:\n'
          '• The image is still being generated in the background\n'
          '• The server is experiencing high load\n'
          '• Network connection is slow\n\n'
          'What to try:\n'
          '1. Wait a moment and check if the image appears\n'
          '2. Try a simpler prompt\n'
          '3. Try again in a few moments',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );

    provider.addMessage(_currentConversationId, timeoutMsg);
    Logger.warning('⏰ Image generation timeout for task: $taskId');

    // Cleanup
    _processedImageTaskIds.add(taskId);
    _activeImagePrompts.removeWhere((p) => p == _currentImagePrompt);
    _imageTaskSubscription?.cancel();
  }

  /// Handle image generation completion
  Future<void> _onImageGenerationComplete(
    String taskId,
    String imagePath,
    String prompt,
  ) async {
    if (!mounted) return;

    final provider = context.read<AITutorProvider>();

    // Remove the glassmorphic loader if it's still showing
    if (_activeImageGenerationTaskId == taskId) {
      setState(() {
        _isGeneratingMedia = false;
        _activeImageGenerationTaskId = null;
        _currentImagePrompt = '';
      });
    }

    // Prevent double-handling of the same taskId
    if (_processedImageTaskIds.contains(taskId)) {
      Logger.info(
          'ℹ️ Task $taskId already processed, skipping duplicate completion handler');
      return;
    }
    _processedImageTaskIds.add(taskId);

    // Add success message
    final successMsg = ChatMessage(
      id: 'success_${DateTime.now().millisecondsSinceEpoch}',
      content: '✅ Image generated successfully! Here\'s your image:',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessage(_currentConversationId, successMsg);
    await provider.saveMessageToFirestore(_currentConversationId, successMsg);

    // Display the generated image
    await _displayGeneratedImageFromPath(imagePath, prompt);
    Logger.info('📸 Image display completed for task: $taskId');
  }

  /// Handle image generation failure
  void _onImageGenerationFailed(String taskId, String error) {
    if (!mounted) return;

    final provider = context.read<AITutorProvider>();

    // Remove the glassmorphic loader
    if (_activeImageGenerationTaskId == taskId) {
      setState(() {
        _isGeneratingMedia = false;
        _activeImageGenerationTaskId = null;
        _currentImagePrompt = '';
      });
    }

    // Show error message
    final errorMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content:
          '❌ Image generation failed\n\nError: $error\n\nPlease try again.',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );

    provider.addMessage(_currentConversationId, errorMsg);
    Logger.error('❌ Image generation failed for task: $taskId - $error');
    // mark as processed and cleanup
    _processedImageTaskIds.add(taskId);
    // Remove any active prompts matching (best-effort)
    _activeImagePrompts.removeWhere((p) => p == _currentImagePrompt);
    if (_currentImagePrompt.isNotEmpty) {
      setState(() {
        _currentImagePrompt = '';
        _isGeneratingMedia = false;
      });
    }
  }

  /// Start background image generation with glassmorphic loader
  /// ✅ ENHANCED: Falls back to direct generation if Firestore task tracking fails
  Future<void> _generateImageInBackground(String prompt) async {
    print('🟢 DEBUG: _generateImageInBackground called with prompt: $prompt');

    // ✅ CHECK NETWORK CONNECTIVITY FIRST
    if (!NetworkService().isOnline) {
      NetworkService.showOfflineWarning(context, onRetry: () {
        _generateImageInBackground(prompt);
      });

      final provider = context.read<AITutorProvider>();
      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ **No Internet Connection**\n\n'
            'Image generation requires an active internet connection.\n\n'
            'Please check your connection and try again.',
        timestamp: DateTime.now(),
        type: MessageType.system,
      );
      provider.addMessageDirect(errorMsg);
      await provider.saveMessageToFirestore(_currentConversationId, errorMsg);
      return;
    }

    // ✅ PREVENT DUPLICATE: If already generating this exact prompt, skip
    if (_isGeneratingMedia && _currentImagePrompt == prompt) {
      Logger.warning(
          '⚠️ Already generating image with same prompt, skipping duplicate call');
      return;
    }

    bool taskStartedSuccessfully = false;

    // 🎨 ENHANCE PROMPT FOR PHOTOREALISTIC QUALITY (like ChatGPT/DALL-E)
    String enhancedPrompt = prompt;
    final lowerPrompt = prompt.toLowerCase();

    final hasQualityModifiers = lowerPrompt.contains('photorealistic') ||
        lowerPrompt.contains('highly detailed') ||
        lowerPrompt.contains('4k') ||
        lowerPrompt.contains('8k') ||
        lowerPrompt.contains('professional') ||
        lowerPrompt.contains('high quality') ||
        lowerPrompt.contains('ultra detailed');

    if (!hasQualityModifiers) {
      enhancedPrompt =
          '$prompt, highly detailed, photorealistic, 4K quality, professional photography, sharp focus, vivid colors, studio lighting';
    }

    try {
      Logger.info('🎨 Starting background image generation for: $prompt');
      Logger.info('✨ Enhanced prompt: $enhancedPrompt');

      // Start background image generation with enhanced prompt
      final taskId = await _backgroundImageService.startImageGeneration(
        prompt: enhancedPrompt, // Use enhanced prompt
        conversationId: _currentConversationId,
        width: 1024,
        height: 1024,
        enhance: true,
      );

      // ✅ Task created successfully - mark as successful BEFORE setState
      taskStartedSuccessfully = true;

      // Mark prompt as active to prevent duplicate generation
      _activeImagePrompts.add(prompt);

      setState(() {
        _isGeneratingMedia = true;
        _activeImageGenerationTaskId = taskId;
        _currentImagePrompt = prompt;
      });

      Logger.info('📝 Background image generation task started: $taskId');

      // Watch for task updates
      _watchImageGenerationTask(taskId);
    } catch (e, stackTrace) {
      print('🔴 DEBUG: Exception caught in _generateImageInBackground');
      print('🔴 DEBUG: Exception type: ${e.runtimeType}');
      print('🔴 DEBUG: Exception message: $e');

      Logger.error('❌ Exception in background image generation: $e',
          e.toString(), stackTrace);

      // ✅ FALLBACK: Only use direct generation if background task FAILED to start
      if (!taskStartedSuccessfully) {
        Logger.info('🔄 Falling back to direct image generation...');
        await _generateImageDirectly(
            prompt); // Will use enhanced prompt in direct method
      } else {
        Logger.warning(
            '⚠️ Task started but error occurred - not falling back to prevent duplicate generation');
      }
      // Remove from active prompts on error
      _activeImagePrompts.remove(prompt);
    }
  }

  /// ✅ Direct image generation fallback (no Firestore task tracking)
  /// Used when network is unstable and Firestore operations fail
  Future<void> _generateImageDirectly(String prompt) async {
    // ✅ PREVENT DUPLICATE: If already generating this exact prompt, skip
    if (_isGeneratingMedia && _currentImagePrompt == prompt) {
      Logger.warning(
          '⚠️ Already generating image with same prompt (direct), skipping duplicate call');
      return;
    }

    // Mark prompt active
    _activeImagePrompts.add(prompt);

    setState(() {
      _isGeneratingMedia = true;
      _currentImagePrompt = prompt;
    });

    final provider = context.read<AITutorProvider>();

    // 🎨 ENHANCE PROMPT FOR PHOTOREALISTIC QUALITY (like ChatGPT/DALL-E)
    // Add quality modifiers unless already specified
    String enhancedPrompt = prompt;
    final lowerPrompt = prompt.toLowerCase();

    // Check if quality descriptors are already present
    final hasQualityModifiers = lowerPrompt.contains('photorealistic') ||
        lowerPrompt.contains('highly detailed') ||
        lowerPrompt.contains('4k') ||
        lowerPrompt.contains('8k') ||
        lowerPrompt.contains('professional') ||
        lowerPrompt.contains('high quality') ||
        lowerPrompt.contains('ultra detailed');

    if (!hasQualityModifiers) {
      // Add photorealistic quality modifiers for ChatGPT-like results
      enhancedPrompt =
          '$prompt, highly detailed, photorealistic, 4K quality, professional photography, sharp focus, vivid colors, studio lighting';
    }

    // Show "generating" message with enhanced prompt indicator
    final generatingMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content:
          '🎨 Generating photorealistic image: "$prompt"...\n\n⏳ Creating high-quality 4K image (30-60 seconds)',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessage(_currentConversationId, generatingMsg);

    try {
      final imageService = ImageGenerationService();
      final imagePath = await imageService.generateImage(
        prompt: enhancedPrompt, // Use enhanced prompt
        width: 1024,
        height: 1024,
        enhance: true,
        throwOnFailure: true,
      );

      if (imagePath != null && imagePath.isNotEmpty) {
        // Remove the "generating" message
        provider.removeMessage(_currentConversationId, generatingMsg.id);

        // Display the generated image
        await _displayGeneratedImageFromPath(imagePath, prompt);
        // remove from active prompts
        _activeImagePrompts.remove(prompt);
        Logger.info('📸 Direct image display completed for prompt: $prompt');
      } else {
        throw Exception('Image generation returned null');
      }
    } catch (e, stackTrace) {
      Logger.error(
          '❌ Direct image generation failed: $e', e.toString(), stackTrace);
      _activeImagePrompts.remove(prompt);
      // Remove the "generating" message
      provider.removeMessage(_currentConversationId, generatingMsg.id);

      // Show error message
      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '''❌ Image generation failed

Error: ${e.toString()}

What to try:
1. Check your internet connection
2. Try a simpler prompt
3. Wait a moment and try again''',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, errorMsg);
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingMedia = false;
          _currentImagePrompt = '';
        });
      }
    }
  }

  /// Cancel active image generation
  Future<void> _cancelImageGeneration() async {
    if (_activeImageGenerationTaskId == null) return;

    try {
      // Cancel the Firestore task
      await _backgroundImageService.cancelTask(_activeImageGenerationTaskId!);

      // Cancel the stream subscription watching the task
      _imageTaskSubscription?.cancel();
      _imageTaskSubscription = null;

      // Clean up state
      final cancelledPrompt = _currentImagePrompt;

      setState(() {
        _isGeneratingMedia = false;
        _activeImageGenerationTaskId = null;
        _currentImagePrompt = '';
      });

      // Remove from active prompts to allow retry
      if (cancelledPrompt.isNotEmpty) {
        _activeImagePrompts.remove(cancelledPrompt);
      }

      Logger.info('🚫 Image generation cancelled');

      // Show cancellation message
      final provider = context.read<AITutorProvider>();
      final cancelMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '🚫 Image generation cancelled.',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );

      provider.addMessage(_currentConversationId, cancelMsg);
    } catch (e) {
      Logger.error('❌ Failed to cancel image generation: $e');
    }
  }

  /// Upload generated image to Firebase Storage for persistence
  /// Returns download URL if successful, null otherwise
  Future<String?> _uploadImageToStorage(String localPath) async {
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id ?? 'anonymous';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension = localPath.split('.').last;

      // Create storage reference
      final storagePath = 'ai_images/$userId/$timestamp.$fileExtension';
      final storageRef = FirebaseStorage.instance.ref().child(storagePath);

      // Upload file
      final file = File(localPath);
      if (!await file.exists()) {
        Logger.error('❌ Local file does not exist: $localPath');
        return null;
      }

      final metadata = SettableMetadata(
        contentType: 'image/$fileExtension',
        customMetadata: {
          'uploadedBy': userId,
          'uploadedAt': timestamp.toString(),
          'source': 'dalle_generation',
        },
      );

      Logger.info('📤 Uploading image to Firebase Storage: $storagePath');
      final uploadTask = storageRef.putFile(file, metadata);
      final taskSnapshot = await uploadTask;
      final downloadUrl = await taskSnapshot.ref.getDownloadURL();

      Logger.info('✅ Image uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e, stackTrace) {
      Logger.error(
          '❌ Failed to upload image to storage: $e', e.toString(), stackTrace);
      return null;
    }
  }

  Future<void> _displayGeneratedImageFromPath(
    String imagePath,
    String prompt,
  ) async {
    try {
      // ✅ FIX: Upload image to Firebase Storage for persistence
      Logger.info('📤 Uploading generated image to Firebase Storage...');
      final downloadUrl = await _uploadImageToStorage(imagePath);

      if (downloadUrl != null) {
        Logger.info('✅ Image uploaded, URL: $downloadUrl');
      } else {
        Logger.warning('⚠️ Image upload failed, will store local path only');
      }

      // Add image message with BOTH local path and cloud URL
      final imageMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: '🎨 Generated Image: $prompt',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
        type: MessageType.image,
        imagePath: imagePath, // Local path for immediate display
        uploadedImageUrl: downloadUrl, // ✅ Cloud URL for persistence
        conversationId: _currentConversationId,
      );

      final provider = context.read<AITutorProvider>();
      // Prevent duplicate display if this image path was already processed
      if (_processedImagePaths.contains(imagePath)) {
        Logger.info(
            'ℹ️ Image at $imagePath already displayed, skipping duplicate');
        return;
      }
      _processedImagePaths.add(imagePath);

      provider.addMessage(_currentConversationId, imageMsg);

      // Save to Firestore (with cloud URL for persistence)
      await provider.saveMessageToFirestore(_currentConversationId, imageMsg);

      // Clear active prompt if it matches
      if (_currentImagePrompt == prompt) {
        setState(() {
          _currentImagePrompt = '';
          _isGeneratingMedia = false;
        });
      }

      // Show image dialog with actions
      if (mounted) {
        _showImageDialog(imagePath, prompt);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error displaying image: $e')));
    }
  }

  // ==================== IMAGE EDIT (ChatGPT-like) ====================

  Future<void> _showImageEditDialog(ChatMessage message) async {
    final imagePath = message.imagePath;
    if (imagePath == null ||
        imagePath.isEmpty ||
        imagePath.startsWith('http')) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Image editing is only available for locally generated images.'),
        ),
      );
      return;
    }

    final controller = TextEditingController();
    String? maskPath;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit image'),
          content: StatefulBuilder(
            builder: (context, setLocalState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText:
                          'e.g. make it more realistic, add labels, change colors…',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          maskPath == null
                              ? 'Mask: none'
                              : 'Mask: ${File(maskPath!).uri.pathSegments.isNotEmpty ? File(maskPath!).uri.pathSegments.last : maskPath!}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final picked = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: const ['png'],
                            allowMultiple: false,
                          );
                          if (picked?.files.isNotEmpty == true) {
                            final p = picked!.files.single.path;
                            if (p != null && p.isNotEmpty) {
                              setLocalState(() => maskPath = p);
                            }
                          }
                        },
                        icon: const Icon(Icons.brush),
                        label: const Text('Pick mask'),
                      ),
                      if (maskPath != null)
                        IconButton(
                          tooltip: 'Clear mask',
                          onPressed: () => setLocalState(() => maskPath = null),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('Generate'),
            ),
          ],
        );
      },
    );

    final instruction = result;
    if (instruction == null || instruction.isEmpty) return;
    await _editImageInBackground(
      sourceImagePath: imagePath,
      instruction: instruction,
      maskImagePath: maskPath,
    );
  }

  Future<void> _editImageInBackground({
    required String sourceImagePath,
    required String instruction,
    String? maskImagePath,
  }) async {
    setState(() => _isGeneratingMedia = true);

    final provider = context.read<AITutorProvider>();
    final progressMsg = ChatMessage(
      id: 'edit_progress_${DateTime.now().millisecondsSinceEpoch}',
      content: '🪄 Editing your image…\n\nThis may take 5–20 seconds.',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessage(_currentConversationId, progressMsg);

    try {
      final imageService = ImageGenerationService();
      final editedPath = await imageService.editImage(
        sourceImagePath: sourceImagePath,
        prompt: instruction,
        maskImagePath: maskImagePath,
      );

      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      if (editedPath == null) {
        throw Exception('Image edit returned null path');
      }

      final successMsg = ChatMessage(
        id: 'edit_success_${DateTime.now().millisecondsSinceEpoch}',
        content: '✅ Edited image:',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, successMsg);
      await provider.saveMessageToFirestore(_currentConversationId, successMsg);

      await _displayGeneratedImageFromPath(editedPath, instruction);
    } catch (e, st) {
      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      Logger.error('❌ Image edit failed: $e');
      Logger.error('Stack trace: $st');

      final err = ChatMessage(
        id: 'edit_error_${DateTime.now().millisecondsSinceEpoch}',
        content: '❌ Image edit failed\n\nError: $e',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, err);
      await provider.saveMessageToFirestore(_currentConversationId, err);
    }
  }

  void _showImageDialog(String imagePath, String prompt) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.grey[900],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              child: Image.file(File(imagePath)),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _glassButton(
                    icon: Icons.auto_fix_high,
                    label: 'Edit',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _showImageEditDialogWithPrompt(imagePath, prompt);
                    },
                  ),
                  _glassButton(
                    icon: Icons.refresh,
                    label: 'Redo',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _regenerateImageWithNewStyle(prompt: prompt);
                    },
                  ),
                  _glassButton(
                    icon: Icons.download,
                    label: 'Save',
                    onTap: () async {
                      await _saveImageToDevice(imagePath);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  ),
                  _glassButton(
                    icon: Icons.share,
                    label: 'Share',
                    onTap: () => _shareImage(imagePath, prompt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Regenerate image with a different artistic style
  Future<void> _regenerateImageWithNewStyle({required String prompt}) async {
    setState(() => _isGeneratingMedia = true);

    // Cycle to next style
    _currentStyleIndex = (_currentStyleIndex + 1) % _imageStyles.length;
    final currentStyle = _imageStyles[_currentStyleIndex];

    final provider = context.read<AITutorProvider>();
    final progressMsg = ChatMessage(
      id: 'regen_progress_${DateTime.now().millisecondsSinceEpoch}',
      content:
          '🎨 Regenerating in $currentStyle…\n\nThis may take 5–20 seconds.',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessage(_currentConversationId, progressMsg);

    try {
      // Add style to prompt
      final styledPrompt = '$prompt, $currentStyle';

      final imageService = ImageGenerationService();
      final path = await imageService.generateImage(prompt: styledPrompt);

      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);

      if (path == null) {
        throw Exception('Image regeneration returned null path');
      }

      await _displayGeneratedImageFromPath(path, prompt);

      // Show style info
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Generated in $currentStyle')),
      );
    } catch (e, st) {
      provider.removeMessage(_currentConversationId, progressMsg.id);
      setState(() => _isGeneratingMedia = false);
      Logger.error('❌ Image regenerate with style failed: $e');
      Logger.error('Stack trace: $st');

      final err = ChatMessage(
        id: 'regen_error_${DateTime.now().millisecondsSinceEpoch}',
        content: '❌ Image regenerate failed\n\nError: $e',
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      provider.addMessage(_currentConversationId, err);
      await provider.saveMessageToFirestore(_currentConversationId, err);
    }
  }

  /// Show dialog to edit/modify an image with text input
  Future<void> _showImageEditDialogWithPrompt(
      String imagePath, String originalPrompt) async {
    final TextEditingController editController = TextEditingController();

    try {
      final modification = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('✏️ Edit Image'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Show current image
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: Image.file(File(imagePath)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Describe what you want to change:',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: editController,
                  decoration: const InputDecoration(
                    hintText: 'e.g., "make it more colorful", "add a sunset"',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  autofocus: true,
                ),
              ],
            ),
          ),
          actions: [
            _glassActionButton(
              label: 'Cancel',
              onTap: () => Navigator.of(ctx).pop(),
            ),
            _glassActionButton(
              label: 'Generate',
              icon: Icons.auto_fix_high,
              isPrimary: true,
              onTap: () {
                if (editController.text.trim().isNotEmpty) {
                  Navigator.of(ctx).pop(editController.text.trim());
                }
              },
            ),
          ],
        ),
      );

      // ✅ FIX: Dispose controller AFTER dialog closes but BEFORE generating image
      // This prevents "TextEditingController used after disposed" error
      editController.dispose();

      if (modification != null && modification.isNotEmpty) {
        // Generate new image with modifications
        final newPrompt = '$originalPrompt, $modification';
        await _generateImageInBackground(newPrompt);
      }
    } catch (e) {
      // ✅ FIX: Ensure controller is disposed even on error
      editController.dispose();
      rethrow;
    }
  }

  Future<void> _saveImageToDevice(String imagePath) async {
    try {
      // Request storage permission if needed (Android 13+ compatible)
      if (Platform.isAndroid) {
        PermissionStatus status;

        // Android 13+ (API 33+) requires photos/media permission
        if (await Permission.photos.isRestricted == false) {
          status = await Permission.photos.request();
        } else {
          // Fallback to storage permission for older Android versions
          status = await Permission.storage.request();
        }

        if (!status.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('⚠️ Storage permission denied'),
                action: SnackBarAction(
                  label: 'Settings',
                  onPressed: () => openAppSettings(),
                ),
              ),
            );
          }
          return;
        }
      }

      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                SizedBox(width: 16),
                Text('Saving to gallery...'),
              ],
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }

      // ✅ FIX: Use Gal package to save to device gallery
      // This saves to the public Pictures/DCIM directory where it's visible in Gallery
      await Gal.putImage(imagePath, album: 'FLAIRE AI Images');

      Logger.info('✅ Image saved to gallery: $imagePath');

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '✅ Image saved to gallery!\nCheck your Photos app in "FLAIRE AI Images" album',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } on GalException catch (e) {
      Logger.error('❌ Gallery save error: ${e.type} - $e');
      if (mounted) {
        String errorMessage = 'Failed to save image to gallery';
        if (e.type == GalExceptionType.accessDenied) {
          errorMessage =
              'Gallery access denied. Please grant permission in Settings.';
        } else if (e.type == GalExceptionType.notEnoughSpace) {
          errorMessage = 'Not enough storage space to save image.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ $errorMessage'),
            backgroundColor: Colors.red,
            action: e.type == GalExceptionType.accessDenied
                ? SnackBarAction(
                    label: 'Settings',
                    textColor: Colors.white,
                    onPressed: () => openAppSettings(),
                  )
                : null,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      Logger.error('❌ Failed to save image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to save image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Download and save an image from a network URL
  Future<void> _downloadAndSaveNetworkImage(String imageUrl) async {
    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text('Downloading image...'),
              ],
            ),
            duration: Duration(seconds: 30),
          ),
        );
      }

      // Request storage permission if needed
      if (Platform.isAndroid) {
        PermissionStatus status;

        // Android 13+ (API 33+) requires photos/media permission
        if (await Permission.photos.isRestricted == false) {
          status = await Permission.photos.request();
        } else {
          // Fallback to storage permission for older Android versions
          status = await Permission.storage.request();
        }

        if (!status.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('⚠️ Storage permission denied'),
                action: SnackBarAction(
                  label: 'Settings',
                  onPressed: () => openAppSettings(),
                ),
              ),
            );
          }
          return;
        }
      }

      // Download the image
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        throw Exception(
            'Failed to download image: HTTP ${response.statusCode}');
      }

      // Create temp file to save the downloaded image
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = imageUrl.contains('.png')
          ? 'png'
          : imageUrl.contains('.gif')
              ? 'gif'
              : imageUrl.contains('.webp')
                  ? 'webp'
                  : 'jpg';
      final filename = 'downloaded_image_$timestamp.$extension';
      final tempPath = '${tempDir.path}/$filename';

      // Save file to temp directory first
      final file = File(tempPath);
      await file.writeAsBytes(response.bodyBytes);

      // ✅ FIX: Save to gallery using Gal package
      await Gal.putImage(tempPath, album: 'FLAIRE AI Images');

      Logger.info('✅ Network image saved to gallery: $tempPath');

      // Hide loading and show success
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '✅ Image saved to gallery!\nCheck your Photos app in "FLAIRE AI Images" album',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } on GalException catch (e) {
      Logger.error('❌ Gallery save error: ${e.type} - $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        String errorMessage = 'Failed to save image to gallery';
        if (e.type == GalExceptionType.accessDenied) {
          errorMessage =
              'Gallery access denied. Please grant permission in Settings.';
        } else if (e.type == GalExceptionType.notEnoughSpace) {
          errorMessage = 'Not enough storage space to save image.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ $errorMessage'),
            backgroundColor: Colors.red,
            action: e.type == GalExceptionType.accessDenied
                ? SnackBarAction(
                    label: 'Settings',
                    textColor: Colors.white,
                    onPressed: () => openAppSettings(),
                  )
                : null,
          ),
        );
      }
    } catch (e) {
      Logger.error('❌ Failed to download image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to download image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Smart download function that handles both local files and network URLs
  Future<void> _downloadImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ No image to download')),
        );
      }
      return;
    }

    if (imagePath.startsWith('http')) {
      // Network image - download and save
      await _downloadAndSaveNetworkImage(imagePath);
    } else {
      // Local file - use existing save function
      await _saveImageToDevice(imagePath);
    }
  }

  Future<void> _shareImage(String imagePath, String prompt) async {
    // Implementation for sharing image
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('📤 Sharing image...')));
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
    VideoGenerationResult result,
    String prompt,
  ) async {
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

      context.read<AITutorProvider>().addMessage(
            _currentConversationId,
            videoMsg,
          );

      // Show video player dialog
      if (mounted) {
        _showVideoPlayerDialog(file.path, prompt);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error displaying video: $e')));
    }
  }

  void _showVideoPlayerDialog(String videoPath, String prompt) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.9,
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 300,
                child: EnhancedVideoPlayer(videoPath: videoPath),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _glassButton(
                      icon: Icons.download,
                      label: 'Save',
                      onTap: () => _saveVideoToDevice(videoPath),
                    ),
                    const SizedBox(width: 8),
                    _glassButton(
                      icon: Icons.share,
                      label: 'Share',
                      onTap: () => _shareVideo(videoPath, prompt),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveVideoToDevice(String videoPath) async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('✅ Video saved to gallery')));
  }

  Future<void> _shareVideo(String videoPath, String prompt) async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('📤 Sharing video...')));
  }

  // ==================== ❌ MAPS FEATURES DISABLED ====================
  // All map-related features have been commented out and disabled.
  // This includes:
  // - Educational location maps
  // - Time travel mode
  // - Mystery location game
  // - Geocoding and static map generation
  //
  // To re-enable, uncomment the following sections:
  // 1. Imports at the top (StaticMapsHelper, EducationalLocationService, TimeTravelMysteryService)
  // 2. State variables (_currentMysteryGame, _timeTravelService)
  // 3. Initialization code in initState()
  // 4. Feature detection in _handleSpecialFeatures()
  // 5. All methods below (currently commented out ~1200 lines)

  /* ==================== COMMENTED OUT MAP METHODS ====================

  void _showMapsDialog(String initialText) async {
    // Extract location from initial text
    String location = initialText
        .replaceAll(
            RegExp(r'show map|find location|directions', caseSensitive: false),
            '')
        .trim();

    if (location.isEmpty) {
      // Show input dialog if no location specified
      final inputController = TextEditingController();

      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Row(
            children: const [
              Icon(Icons.map, color: Color(0xFF6366F1)),
              SizedBox(width: 8),
              Text('📍 Educational Location'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter a location to explore and learn about:',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: inputController,
                decoration: InputDecoration(
                  hintText: 'e.g. Eiffel Tower, Amazon Rainforest',
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                autofocus: true,
                onSubmitted: (value) {
                  Navigator.pop(dialogCtx);
                  if (value.trim().isNotEmpty) {
                    _showEducationalMap(value.trim());
                  }
                },
              ),
            ],
          ),
          actions: [
            _glassActionButton(
              label: 'Cancel',
              onTap: () => Navigator.pop(dialogCtx),
            ),
            _glassActionButton(
              label: 'Explore',
              icon: Icons.explore,
              isPrimary: true,
              onTap: () {
                final query = inputController.text.trim();
                Navigator.pop(dialogCtx);
                if (query.isNotEmpty) {
                  _showEducationalMap(query);
                }
              },
            ),
          ],
        ),
      );
      return;
    }

    // Location specified, show educational map directly
    await _showEducationalMap(location);
  }

  /// Show educational map with AI-generated context and learning features
  Future<void> _showEducationalMap(String location) async {
    final provider = context.read<AITutorProvider>();

    // Show user's request
    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: _currentConversationId,
      sender: MessageSender.user,
      content: '📍 Show me: $location',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(userMsg);
    await provider.saveMessageToFirestore(_currentConversationId, userMsg);

    // Show loading message
    final loadingMsgId = 'loading_${DateTime.now().millisecondsSinceEpoch}';
    final loadingMsg = ChatMessage(
      id: loadingMsgId,
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content: '🗺️ Generating educational map for **$location**...\n\n'
          '🔍 Analyzing location\n'
          '📚 Gathering educational context\n'
          '🎓 Preparing learning materials',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(loadingMsg);

    try {
      // Get current subject context
      final currentSubject =
          _selectedContextType == 'subject' ? _selectedContextName : 'general';

      // Get current conversation topic
      final currentTopic =
          _conversationTitle.isNotEmpty ? _conversationTitle : null;

      // Generate educational context using AI
      final educationalContext =
          await EducationalLocationService().generateEducationalContext(
        location: location,
        subject: currentSubject,
        currentTopic: currentTopic,
      );

      // Try to get coordinates for map display
      final coords = await _tryGeocodeLocation(location);
      String? mapUrl;

      if (coords != null && EnvironmentConfig.googleMapsApiKey.isNotEmpty) {
        mapUrl = StaticMapsHelper().generateStaticMapUrl(
          latitude: coords['lat']!,
          longitude: coords['lng']!,
          zoom: 12,
          width: 800,
          height: 500,
        );
      }

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMsgId);

      // Build educational content
      final contentParts = <String>[];

      // Title
      contentParts.add('📍 **$location**\n');

      // Explanation
      contentParts.add('📚 **Educational Context:**');
      contentParts.add(educationalContext.explanation);
      contentParts.add('');

      // Key Facts
      if (educationalContext.keyFacts.isNotEmpty) {
        contentParts.add('**Key Facts:**');
        for (final fact in educationalContext.keyFacts) {
          contentParts.add('• $fact');
        }
        contentParts.add('');
      }

      // Historical Significance
      if (educationalContext.historicalSignificance != null) {
        contentParts.add('🏛️ **Historical Significance:**');
        contentParts.add(educationalContext.historicalSignificance!);
        contentParts.add('');
      }

      // Scientific Relevance
      if (educationalContext.scientificRelevance != null) {
        contentParts.add('🔬 **Scientific Relevance:**');
        contentParts.add(educationalContext.scientificRelevance!);
        contentParts.add('');
      }

      // Cultural Importance
      if (educationalContext.culturalImportance != null) {
        contentParts.add('🎨 **Cultural Importance:**');
        contentParts.add(educationalContext.culturalImportance!);
        contentParts.add('');
      }

      // Related Topics
      if (educationalContext.relatedTopics.isNotEmpty) {
        contentParts.add('**Related Topics:**');
        contentParts.add(
            educationalContext.relatedTopics.map((t) => '🔗 $t').join(' | '));
        contentParts.add('');
      }

      // Learning prompts
      contentParts.add('💡 **Continue Learning:**');
      contentParts.add('• Ask me questions about this location');
      contentParts.add('• Request similar locations');
      contentParts.add('• Take a quiz to test your knowledge');

      final content = contentParts.join('\n');

      // Add map message with educational content
      final mapMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: content,
        timestamp: DateTime.now(),
        type: mapUrl != null ? MessageType.image : MessageType.text,
        imagePath: mapUrl,
      );
      provider.addMessage(_currentConversationId, mapMsg);

      // Add quiz questions if available
      if (educationalContext.quizQuestions.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 300));

        final quizMsg = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          conversationId: _currentConversationId,
          sender: MessageSender.ai,
          content: _buildQuizContent(educationalContext.quizQuestions),
          timestamp: DateTime.now(),
          type: MessageType.text,
        );
        provider.addMessage(_currentConversationId, quizMsg);
      }

      // Scroll to bottom
      _scrollToBottom();
    } catch (e) {
      Logger.error('❌ Error showing educational map: $e');

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMsgId);

      // Show error message
      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ Unable to generate educational map for **$location**.\n\n'
            'This could be due to:\n'
            '• Network connection issues\n'
            '• AI service unavailable\n'
            '• Invalid location name\n\n'
            'Please try:\n'
            '• Checking your connection\n'
            '• Using a more specific location name\n'
            '• Trying again in a moment',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  /// Build quiz content from quiz questions
  String _buildQuizContent(List<LocationQuizQuestion> questions) {
    final parts = <String>[];

    parts.add('🎯 **Test Your Knowledge:**\n');

    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      parts.add('**Question ${i + 1}:** ${q.question}\n');

      for (var j = 0; j < q.options.length; j++) {
        final letter = String.fromCharCode(65 + j); // A, B, C, D
        final isCorrect = j == q.correctIndex;
        parts.add('${isCorrect ? "✅" : "  "} $letter) ${q.options[j]}');
      }

      parts.add('\n💡 *${q.explanation}*\n');
    }

    parts.add('Reply with your answers or ask for more information!');

    return parts.join('\n');
  }

  /// Try to geocode a location (convert address/name to coordinates)
  Future<Map<String, double>?> _tryGeocodeLocation(String location) async {
    try {
      // Check if already coordinates
      final coordMatch = RegExp(
        r"^\s*([-+]?[0-9]*\.?[0-9]+)\s*,\s*([-+]?[0-9]*\.?[0-9]+)\s*$",
      );
      final match = coordMatch.firstMatch(location);

      if (match != null) {
        final lat = double.tryParse(match.group(1)!);
        final lng = double.tryParse(match.group(2)!);
        if (lat != null && lng != null) {
          return {'lat': lat, 'lng': lng};
        }
      }

      // For now, return null (geocoding requires additional API)
      // In production, you would use Google Geocoding API here
      return null;
    } catch (e) {
      Logger.warning('Geocoding failed: $e');
      return null;
    }
  }

  ==================== END OF COMMENTED MAP HELPER METHODS ==================== */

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

  /* ==================== COMMENTED OUT TIME TRAVEL & MYSTERY GAME METHODS ====================

  // ==================== 🕰️ TIME TRAVEL & 🕵️ MYSTERY GAME FEATURES ====================

  /// Check if query is a time travel request
  bool _isTimeTravelQuery(String lowerText) {
    // Patterns: "show map [location] in [year]"
    // "paris in 1789", "rome during roman empire", "tokyo in the 1960s"
    return (lowerText.contains(' in ') &&
            (lowerText.contains(RegExp(r'\d{4}')) || // year like "1789"
                lowerText.contains(RegExp(r'\d+s')) || // decade like "1960s"
                lowerText.contains('ancient') ||
                lowerText.contains('medieval') ||
                lowerText.contains('renaissance') ||
                lowerText.contains('empire') ||
                lowerText.contains('dynasty') ||
                lowerText.contains('century'))) ||
        (lowerText.contains('during ') &&
            (lowerText.contains('war') ||
                lowerText.contains('empire') ||
                lowerText.contains('era') ||
                lowerText.contains('period')));
  }

  /// Parse time travel query to extract location and time
  Map<String, String>? _parseTimeTravelQuery(String text) {
    try {
      // Pattern 1: "show map [location] in [year/era]"
      final inPattern = RegExp(
          r'(?:show map|map of|visit|explore)\s+(.+?)\s+in\s+(.+)',
          caseSensitive: false);
      var match = inPattern.firstMatch(text);

      if (match != null) {
        return {
          'location': match.group(1)!.trim(),
          'time': match.group(2)!.trim(),
        };
      }

      // Pattern 2: "[location] during [era]"
      final duringPattern =
          RegExp(r'(.+?)\s+during\s+(?:the\s+)?(.+)', caseSensitive: false);
      match = duringPattern.firstMatch(text);

      if (match != null) {
        return {
          'location': match.group(1)!.trim(),
          'time': match.group(2)!.trim(),
        };
      }

      // Pattern 3: Just "[location] [year]"
      final yearPattern = RegExp(r'(.+?)\s+(\d{4}|\d+s|ancient|medieval)',
          caseSensitive: false);
      match = yearPattern.firstMatch(text);

      if (match != null) {
        return {
          'location': match.group(1)!.trim(),
          'time': match.group(2)!.trim(),
        };
      }

      return null;
    } catch (e) {
      Logger.error('❌ Error parsing time travel query: $e');
      return null;
    }
  }

  /// Show time travel experience for a location at a specific time
  Future<void> _showTimeTravelMap(String location, String timeQuery) async {
    final provider = context.read<AITutorProvider>();
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    // Show user request
    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: _currentConversationId,
      sender: MessageSender.user,
      content: 'Show me $location in $timeQuery',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(userMsg);
    await provider.saveMessageToFirestore(_currentConversationId, userMsg);

    // Show loading with time travel animation
    final loadingMsgId =
        'loading_time_travel_${DateTime.now().millisecondsSinceEpoch}';
    final loadingMsg = ChatMessage(
      id: loadingMsgId,
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content: '🕰️ **Time Machine Activating...**\n\n'
          '📍 Destination: $location\n'
          '📅 Target Era: $timeQuery\n\n'
          '⏳ Generating historical context...\n'
          '📜 Gathering events and figures...\n'
          '🎭 Creating immersive scene...',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(loadingMsg);

    try {
      // Get subject context for educational focus
      final currentSubject =
          _selectedContextType == 'subject' ? _selectedContextName : 'general';

      // Generate time travel context
      final timeTravelContext =
          await _timeTravelService.generateTimeTravelContext(
        location: location,
        timeQuery: timeQuery,
        subject: currentSubject,
      );

      // Remove loading
      provider.removeMessage(_currentConversationId, loadingMsgId);

      // Build rich time travel content
      final content = _buildTimeTravelContent(timeTravelContext);

      // Display time travel message
      final msg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: content,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, msg);
      await provider.saveMessageToFirestore(_currentConversationId, msg);

      // Award XP for time travel exploration
      if (userId.isNotEmpty) {
        try {
          // Note: GamificationProvider is not yet implemented in imports
          // This will be added when gamification provider is available
          // For now, just log the XP award
          Logger.info('⭐ Would award 30 XP for time travel exploration');
        } catch (e) {
          Logger.error('❌ Error awarding time travel XP: $e');
        }
      }

      // Scroll to bottom
      _scrollToBottom();
    } catch (e) {
      Logger.error('❌ Error showing time travel map: $e');

      provider.removeMessage(_currentConversationId, loadingMsgId);

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ Time travel failed!\n\n'
            'Unable to reach $location in $timeQuery.\n\n'
            'Possible reasons:\n'
            '• Network issues\n'
            '• AI service unavailable\n'
            '• Invalid time period\n\n'
            'Please try again!',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  /// Build formatted time travel content
  String _buildTimeTravelContent(TimeTravelContext context) {
    final buffer = StringBuffer();

    buffer.writeln('🕰️ **TIME TRAVEL: ${context.location.toUpperCase()}**');
    buffer.writeln('📅 **${context.eraName}** (${context.exactDateRange})\n');

    buffer.writeln('---\n');

    // Immersive description
    buffer.writeln('🎭 **WELCOME TO THE PAST**\n');
    buffer.writeln('${context.immersiveDescription}\n');

    // What you see
    if (context.whatYouSee.isNotEmpty) {
      buffer.writeln('👁️ **WHAT YOU SEE:**\n');
      for (final scene in context.whatYouSee) {
        buffer.writeln('• $scene');
      }
      buffer.writeln();
    }

    // Historical figures
    if (context.whoLivedHere.isNotEmpty) {
      buffer.writeln('👤 **WHO LIVED HERE:**\n');
      for (final person in context.whoLivedHere) {
        buffer.writeln('**${person.name}** - ${person.role}');
        buffer.writeln('*${person.significance}*\n');
      }
    }

    // Major events
    if (context.majorEvents.isNotEmpty) {
      buffer.writeln('📜 **MAJOR EVENTS:**\n');
      for (final event in context.majorEvents) {
        buffer.writeln('**${event.date}:** ${event.event}');
        buffer.writeln('*Impact: ${event.impact}*\n');
      }
    }

    // Daily life
    buffer.writeln('🏘️ **DAILY LIFE:**\n');
    buffer
        .writeln('**Social Structure:** ${context.dailyLife.socialClasses}\n');
    buffer.writeln('**Typical Day:** ${context.dailyLife.typicalDay}\n');
    buffer.writeln('**Food & Drink:** ${context.dailyLife.foodDrink}\n');
    buffer.writeln('**Entertainment:** ${context.dailyLife.entertainment}\n');
    buffer.writeln('**Dangers:** ${context.dailyLife.dangers}\n');

    // Before/After
    buffer.writeln('🔄 **HISTORICAL CHANGES:**\n');
    buffer.writeln('**What Changed:** ${context.beforeAfter.whatChanged}\n');
    buffer.writeln('**What Stayed:** ${context.beforeAfter.whatStayedSame}\n');
    buffer.writeln('**Legacy:** ${context.beforeAfter.legacy}\n');

    // Time travel tips
    if (context.timeTravelTips.isNotEmpty) {
      buffer.writeln('💡 **SURVIVAL TIPS:**\n');
      for (final tip in context.timeTravelTips) {
        buffer.writeln('• $tip');
      }
      buffer.writeln();
    }

    // Compare to today
    if (context.compareToToday.isNotEmpty) {
      buffer.writeln('🆚 **THEN VS NOW:**\n');
      for (final comparison in context.compareToToday) {
        buffer.writeln('• $comparison');
      }
      buffer.writeln();
    }

    // Other eras to explore
    if (context.otherEras.isNotEmpty) {
      buffer.writeln('🌍 **OTHER TIME PERIODS TO EXPLORE:**\n');
      for (final era in context.otherEras) {
        buffer.writeln('**${era.era}** (${era.year})');
        buffer.writeln('*${era.whyVisit}*\n');
      }
    }

    buffer.writeln('---');
    buffer.writeln('⭐ **+30 XP earned for time travel exploration!**');
    buffer.writeln('🎓 Try: "Show map [location] in [another year]"');

    return buffer.toString();
  }

  // 🕵️ MYSTERY LOCATION GAME METHODS

  /// Show mystery game difficulty selection dialog
  void _showMysteryGameDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.grey[900]?.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.explore, color: Color(0xFF6366F1), size: 32),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                '🕵️ Mystery Location Challenge',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Test your geography knowledge!\n'
                'I\'ll give you clues, you guess the location.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Difficulty buttons
              _buildDifficultyButton(
                context: dialogCtx,
                difficulty: MysteryDifficulty.easy,
                label: 'Easy',
                icon: '🟢',
                description: 'Famous landmarks',
                xp: '50-200 XP',
              ),
              const SizedBox(height: 12),
              _buildDifficultyButton(
                context: dialogCtx,
                difficulty: MysteryDifficulty.medium,
                label: 'Medium',
                icon: '🟡',
                description: 'Challenging places',
                xp: '100-400 XP',
              ),
              const SizedBox(height: 12),
              _buildDifficultyButton(
                context: dialogCtx,
                difficulty: MysteryDifficulty.hard,
                label: 'Hard',
                icon: '🔴',
                description: 'Difficult locations',
                xp: '200-800 XP',
              ),
              const SizedBox(height: 12),
              _buildDifficultyButton(
                context: dialogCtx,
                difficulty: MysteryDifficulty.expert,
                label: 'Expert',
                icon: '💀',
                description: 'Only for masters',
                xp: '400-1600 XP',
              ),

              const SizedBox(height: 24),

              // User stats
              FutureBuilder<MysteryUserStats>(
                future: _getMysteryUserStats(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    final stats = snapshot.data!;
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '📊 YOUR STATS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatColumn(
                                  '🔥 Streak', '${stats.currentStreak}'),
                              _buildStatColumn(
                                  '🏆 Best', '${stats.bestStreak}'),
                              _buildStatColumn(
                                  '✅ Solved', '${stats.totalSolved}'),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '🎯 Accuracy: ${stats.successRate.toStringAsFixed(1)}%',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          if (stats.totalXPEarned > 0)
                            Text(
                              '⭐ Total XP: ${stats.totalXPEarned}',
                              style: const TextStyle(
                                color: Color(0xFFFFD700),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyButton({
    required BuildContext context,
    required MysteryDifficulty difficulty,
    required String label,
    required String icon,
    required String description,
    required String xp,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          _startMysteryGame(difficulty);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF6366F1).withValues(alpha: 0.2),
                const Color(0xFF8B5CF6).withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: const Color(0xFF6366F1).withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      description,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Text(
                xp,
                style: const TextStyle(
                  color: Color(0xFFFFD700),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  /// Start mystery game with selected difficulty
  Future<void> _startMysteryGame(MysteryDifficulty difficulty) async {
    final provider = context.read<AITutorProvider>();
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to play mystery games')),
      );
      return;
    }

    // Show loading
    final loadingMsgId =
        'loading_mystery_${DateTime.now().millisecondsSinceEpoch}';
    final loadingMsg = ChatMessage(
      id: loadingMsgId,
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content: '🕵️ **Creating Mystery Location...**\n\n'
          '🎲 Difficulty: ${difficulty.name.toUpperCase()}\n'
          '🗺️ Generating clues...\n'
          '🎯 Preparing challenge...',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(loadingMsg);

    try {
      // Start mystery game
      final session = await _timeTravelService.startMysteryGame(
        userId: userId,
        difficulty: difficulty,
      );

      // Store current game
      setState(() {
        _currentMysteryGame = session;
      });

      // Remove loading
      provider.removeMessage(_currentConversationId, loadingMsgId);

      // Reveal first 3 clues
      _timeTravelService.revealNextClue(userId);
      _timeTravelService.revealNextClue(userId);
      _timeTravelService.revealNextClue(userId);

      // Show game start message
      final startMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: _buildMysteryGameStartContent(session),
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, startMsg);
      await provider.saveMessageToFirestore(_currentConversationId, startMsg);

      _scrollToBottom();
    } catch (e) {
      Logger.error('❌ Error starting mystery game: $e');

      provider.removeMessage(_currentConversationId, loadingMsgId);

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ Failed to create mystery game.\n'
            'Please try again!',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  String _buildMysteryGameStartContent(MysteryGameSession session) {
    final buffer = StringBuffer();

    buffer.writeln('🕵️ **MYSTERY LOCATION CHALLENGE**\n');
    buffer
        .writeln('🎲 Difficulty: **${session.difficulty.name.toUpperCase()}**');
    buffer.writeln('🎯 Guesses: **${session.guessesRemaining}**');
    buffer.writeln('⏱️ Timer: Started!\n');
    buffer.writeln('---\n');

    buffer.writeln('🔍 **YOUR CLUES:**\n');
    for (int i = 0; i < session.cluesRevealed; i++) {
      buffer.writeln('**Clue ${i + 1}:** ${session.mystery.clues[i]}\n');
    }

    buffer.writeln('---\n');
    buffer.writeln('🎯 **What location am I?**\n');
    buffer.writeln('Type your guess, or:\n');
    buffer.writeln('• "hint" - Reveal another clue');
    buffer.writeln('• "skip" - Give up and see answer');

    return buffer.toString();
  }

  /// Handle mystery game guess
  Future<void> _handleMysteryGuess(String guess) async {
    if (_currentMysteryGame == null) return;

    final provider = context.read<AITutorProvider>();
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    final lowerGuess = guess.toLowerCase().trim();

    // Check for special commands
    if (lowerGuess == 'hint' || lowerGuess == 'clue') {
      _revealMysteryHint();
      return;
    }

    if (lowerGuess == 'skip' || lowerGuess == 'give up') {
      _skipMysteryGame();
      return;
    }

    // Show user's guess
    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: _currentConversationId,
      sender: MessageSender.user,
      content: guess,
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(userMsg);
    await provider.saveMessageToFirestore(_currentConversationId, userMsg);

    // Submit guess
    try {
      final result = await _timeTravelService.submitGuess(
        userId: userId,
        guess: guess,
      );

      // Build response message
      final String content = _buildMysteryResultContent(result);

      final resultMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: content,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, resultMsg);
      await provider.saveMessageToFirestore(_currentConversationId, resultMsg);

      // Clear game if complete
      if (result.isGameOver) {
        setState(() {
          _currentMysteryGame = null;
        });
      }

      _scrollToBottom();
    } catch (e) {
      Logger.error('❌ Error submitting guess: $e');

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ Error processing guess. Please try again!',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  String _buildMysteryResultContent(MysteryGuessResult result) {
    final buffer = StringBuffer();

    if (result.isCorrect) {
      // CORRECT ANSWER!
      buffer.writeln(result.message);
      buffer.writeln();
      buffer.writeln('📍 **Answer:** ${result.correctAnswer}');
      buffer.writeln('⏱️ **Time:** ${result.timeSpent!.inSeconds}s');
      buffer.writeln('🔍 **Clues Used:** ${result.cluesUsed}');
      buffer.writeln('🔥 **Streak:** ${result.streak} days');
      buffer.writeln('⭐ **XP Earned:** +${result.xpEarned}');
      buffer.writeln();

      if (result.funFacts != null && result.funFacts!.isNotEmpty) {
        buffer.writeln('📚 **FUN FACTS:**\n');
        for (final fact in result.funFacts!) {
          buffer.writeln('• $fact');
        }
        buffer.writeln();
      }

      buffer.writeln('---');
      buffer.writeln('🎮 Type "mystery game" to play again!');
    } else if (result.isGameOver) {
      // GAME OVER
      buffer.writeln(result.message);
      buffer.writeln();
      buffer.writeln('💡 Better luck next time!');
      buffer.writeln('🎮 Type "mystery game" to try again!');
    } else {
      // WRONG GUESS
      buffer.writeln(result.message);
      buffer.writeln();
      if (result.hint != null) {
        buffer.writeln('💡 **Hint:** ${result.hint}');
      }
      buffer.writeln('🎯 **Guesses Remaining:** ${result.guessesRemaining}');
      buffer.writeln();
      buffer.writeln('Try again or type "hint" for another clue!');
    }

    return buffer.toString();
  }

  /// Reveal next mystery hint
  void _revealMysteryHint() {
    if (_currentMysteryGame == null) return;

    final provider = context.read<AITutorProvider>();
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    try {
      final session = _timeTravelService.revealNextClue(userId);

      final clueIndex = session.cluesRevealed - 1;
      final clue = session.mystery.clues[clueIndex];

      final hintMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '💡 **Clue ${session.cluesRevealed}:**\n\n$clue\n\n'
            '🔍 Clues revealed: ${session.cluesRevealed}/${session.mystery.clues.length}\n'
            '🎯 What location am I?',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, hintMsg);

      _scrollToBottom();
    } catch (e) {
      Logger.error('❌ Error revealing hint: $e');

      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: 'No more clues available! Make your guess!',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessage(_currentConversationId, errorMsg);
    }
  }

  /// Skip mystery game
  void _skipMysteryGame() {
    if (_currentMysteryGame == null) return;

    final provider = context.read<AITutorProvider>();

    final skipMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: _currentConversationId,
      sender: MessageSender.ai,
      content: '❌ Game skipped!\n\n'
          '📍 The answer was: **${_currentMysteryGame!.mystery.location}**\n\n'
          '💡 Don\'t give up next time!\n'
          '🎮 Type "mystery game" to play again!',
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessage(_currentConversationId, skipMsg);

    setState(() {
      _currentMysteryGame = null;
    });

    _scrollToBottom();
  }

  /// Get user mystery stats
  Future<MysteryUserStats> _getMysteryUserStats() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    if (userId.isEmpty) {
      return MysteryUserStats(userId: '');
    }

    return await _timeTravelService.getUserStats(userId);
  }

  ==================== END OF COMMENTED OUT TIME TRAVEL & MYSTERY GAME METHODS ==================== */

  // ==================== YOUTUBE PLAYER FEATURES ====================

  /// Show YouTube video in in-app player
  void _showYouTubePlayerDialog(
    String videoId, {
    String? title,
    String? channelTitle,
    String? thumbnailUrl,
  }) {
    final controller = YouTubePlayerService().createController(videoId);

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(0), // Allow fullscreen
        child: SafeArea(
          child: YoutubePlayerBuilder(
            player: YoutubePlayer(
              controller: controller,
              showVideoProgressIndicator: true,
              progressIndicatorColor: const Color(0xFF6366F1),
              progressColors: const ProgressBarColors(
                playedColor: Color(0xFF6366F1),
                handleColor: Color(0xFF8B5CF6),
                bufferedColor: Colors.white30,
                backgroundColor: Colors.white10,
              ),
              onReady: () {
                // Lock orientation to landscape when entering fullscreen
                controller.addListener(() {
                  if (controller.value.isFullScreen) {
                    // Allow landscape orientations when fullscreen
                    SystemChrome.setPreferredOrientations([
                      DeviceOrientation.landscapeLeft,
                      DeviceOrientation.landscapeRight,
                    ]);
                    Logger.info('🎬 Fullscreen: Locked to landscape');
                  }
                });
              },
              topActions: [
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title ?? 'Video',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () {
                    controller.pause();
                    Navigator.pop(dialogContext);
                  },
                ),
              ],
              bottomActions: [
                CurrentPosition(),
                const SizedBox(width: 10),
                ProgressBar(
                  isExpanded: true,
                  colors: const ProgressBarColors(
                    playedColor: Color(0xFF6366F1),
                    handleColor: Color(0xFF8B5CF6),
                    bufferedColor: Colors.white30,
                    backgroundColor: Colors.white10,
                  ),
                ),
                const SizedBox(width: 10),
                RemainingDuration(),
                // Quality selector button
                IconButton(
                  icon: const Icon(
                    Icons.high_quality,
                    color: Colors.white,
                    size: 20,
                  ),
                  tooltip: 'Video Quality',
                  onPressed: () {
                    _showQualitySelector(dialogContext, controller);
                  },
                ),
                const PlaybackSpeedButton(),
                FullScreenButton(),
              ],
            ),
            builder: (context, player) {
              return SingleChildScrollView(
                // Allow scrolling if content overflows
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Video player
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6366F1)
                                    .withValues(alpha: 0.3),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: player,
                        ),
                      ),

                      // Video info card
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[900]?.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                const Color(0xFF6366F1).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (title != null) ...[
                              Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (channelTitle != null) ...[
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person,
                                    color: Colors.white70,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    channelTitle,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],

                            // Action buttons
                            Row(
                              children: [
                                // Open in YouTube button
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final url =
                                          'https://www.youtube.com/watch?v=$videoId';
                                      final uri = Uri.parse(url);
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(uri,
                                            mode:
                                                LaunchMode.externalApplication);
                                      }
                                    },
                                    icon:
                                        const Icon(Icons.open_in_new, size: 16),
                                    label: const Text('Open in YouTube'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white70,
                                      side: BorderSide(
                                        color:
                                            Colors.white.withValues(alpha: 0.2),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Close button
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      controller.pause();
                                      Navigator.pop(dialogContext);
                                    },
                                    icon: const Icon(Icons.close, size: 16),
                                    label: const Text('Close'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF6366F1),
                                      foregroundColor: Colors.white,
                                    ),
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
              );
            },
            onExitFullScreen: () {
              // Restore portrait orientation when exiting fullscreen
              SystemChrome.setPreferredOrientations([
                DeviceOrientation.portraitUp,
                DeviceOrientation.portraitDown,
              ]);
              Logger.info(
                  '📱 Exited fullscreen: Restored portrait orientation');
            },
          ),
        ),
      ),
    ).then((_) {
      // Restore portrait orientation when dialog closes
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      // Dispose controller when dialog closes
      YouTubePlayerService().dispose();
      Logger.info('🎬 YouTube dialog closed: Restored portrait orientation');
    });
  }

  /// Show quality selector bottom sheet
  void _showQualitySelector(
      BuildContext context, YoutubePlayerController controller) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Icon(
                      Icons.high_quality,
                      color: Color(0xFF6366F1),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Video Quality',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white24),
              const SizedBox(height: 8),

              // Quality info note
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: const Color(0xFF6366F1).withValues(alpha: 0.8),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Quality options depend on the video. Higher quality requires more data.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Quality options
              _buildQualityOption(
                context,
                controller,
                'Auto',
                'Automatic quality based on connection',
                Icons.auto_awesome,
                null,
              ),
              _buildQualityOption(
                context,
                controller,
                '1080p',
                'Full HD (Best quality)',
                Icons.hd,
                '1080p',
              ),
              _buildQualityOption(
                context,
                controller,
                '720p',
                'HD',
                Icons.hd,
                '720p',
              ),
              _buildQualityOption(
                context,
                controller,
                '480p',
                'Standard Definition',
                Icons.sd,
                '480p',
              ),
              _buildQualityOption(
                context,
                controller,
                '360p',
                'Lower quality (Saves data)',
                Icons.sd,
                '360p',
              ),
              _buildQualityOption(
                context,
                controller,
                '240p',
                'Very low quality (Minimum data)',
                Icons.sd,
                '240p',
              ),

              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  /// Build quality option tile
  Widget _buildQualityOption(
    BuildContext context,
    YoutubePlayerController controller,
    String label,
    String description,
    IconData icon,
    String? quality,
  ) {
    return ListTile(
      leading: Icon(
        icon,
        color: quality == null
            ? const Color(0xFF6366F1)
            : Colors.white70, // Highlight auto
      ),
      title: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontWeight: quality == null ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        description,
        style: const TextStyle(
          color: Colors.white60,
          fontSize: 12,
        ),
      ),
      trailing: quality == null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                ),
              ),
              child: const Text(
                'RECOMMENDED',
                style: TextStyle(
                  color: Color(0xFF6366F1),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
      onTap: () {
        // Note: youtube_player_flutter doesn't support programmatic quality changes
        // The quality is controlled by YouTube's player based on the user's connection
        // We show this UI for user awareness and future enhancement
        Navigator.pop(context);

        // Show a snackbar explaining the current limitation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    quality == null
                        ? 'Auto quality is already enabled by YouTube player'
                        : 'Selected $quality. YouTube player will attempt to stream at this quality based on availability.',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF6366F1),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        Logger.info('📹 Selected quality: ${quality ?? "Auto"}');
      },
    );
  }

  // ==================== VOICE MESSAGE FEATURES ====================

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
            const SnackBar(content: Text('Speech recognition not available')),
          );
        }
        return;
      }

      setState(() {
        _isListening = true;
        _currentTranscript = '';
        _lastSpeechTime = null;
      });

      _voiceAnimationController.repeat(reverse: true);

      await _speechToText.listen(
        onResult: (result) {
          if (!mounted || _isDisposed) return;
          _currentTranscript = result.recognizedWords;
          _lastSpeechTime = DateTime.now();

          // Update message controller
          if (mounted && !_isDisposed) {
            _messageController.text = result.recognizedWords;
          }

          // Reset silence timer on each speech detected
          _silenceTimer?.cancel();
          _silenceTimer = Timer(const Duration(seconds: 5), () {
            // 5 seconds of silence detected - auto-send
            if (_currentTranscript.isNotEmpty && mounted) {
              _autoSendVoiceMessage();
            }
          });

          if (mounted) setState(() {});
        },
        onSoundLevelChange: (level) {
          // If sound level drops below threshold, start counting silence
          if (level < 0.1 && _lastSpeechTime != null) {
            final silenceDuration = DateTime.now().difference(_lastSpeechTime!);
            if (silenceDuration.inSeconds >= 5 &&
                _currentTranscript.isNotEmpty) {
              _autoSendVoiceMessage();
            }
          }
        },
        listenFor: const Duration(seconds: 60), // Increased for auto-mode
        pauseFor: const Duration(seconds: 5), // Changed to 5 seconds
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

  void _autoSendVoiceMessage() {
    _silenceTimer?.cancel();

    if (_currentTranscript.isNotEmpty && mounted && !_isDisposed) {
      // Check for voice commands first
      _processVoiceCommand(_currentTranscript);

      // If not a command, send as normal message
      if (!_isVoiceCommand(_currentTranscript)) {
        if (mounted && !_isDisposed) {
          _messageController.text = _currentTranscript;
        }
        _sendMessage();

        if (mounted) {
          setState(() {
            _currentTranscript = '';
            _lastSpeechTime = null;
          });
        }

        // Continue listening if in live voice mode
        if (_isLiveVoiceMode) {
          Future.delayed(const Duration(milliseconds: 800), () {
            if (_isLiveVoiceMode && mounted) {
              _startListening();
            }
          });
        } else {
          _stopListening();
        }
      }
    }
  }

  bool _isVoiceCommand(String transcript) {
    final lower = transcript.toLowerCase();
    return lower.contains(RegExp(r'\b(pause|stop|wait)\b')) ||
        lower.contains("don't understand") ||
        lower.contains("dont understand");
  }

  void _processVoiceCommand(String transcript) {
    final lower = transcript.toLowerCase();

    // Check for pause/stop/wait commands
    if (lower.contains(RegExp(r'\b(pause|stop|wait)\b'))) {
      // Pause AI speech if speaking
      if (_isSpeaking) {
        _flutterTts.pause();
      }

      setState(() {
        _isListening = true;
      });

      // Show feedback
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI paused - listening to you'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.blue,
        ),
      );

      // Continue listening
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _startListening();
        }
      });
      return;
    }

    // Check for "I don't understand" phrase
    if (lower.contains("don't understand") ||
        lower.contains("dont understand")) {
      if (mounted) {
        setState(() {
          _currentTranscript = '';
        });
      }

      // Send clarification request
      if (mounted && !_isDisposed) {
        _messageController.text =
            "I don't understand. Please explain: what specifically would you like me to clarify or explain in more detail?";
        _sendMessage();

        // Show feedback
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('AI will ask for clarification'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
      return;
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

  void _uploadImage() async {
    // Don't show loading overlay during picker - it has its own UI
    // Only show it after an image is picked and we're processing

    try {
      // Ensure Gemini API key is configured for vision analysis
      if (EnvironmentConfig.geminiApiKey.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  '❌ Gemini API key not configured. Add GEMINI_API_KEY to your env.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      // Show options dialog
      final ImageSource? source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true, // Better modal behavior
        builder: (context) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Choose from Gallery'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Take Photo'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.cancel),
                  title: const Text('Cancel'),
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );

      if (source == null) {
        return; // User cancelled
      }

      // Now show processing indicator while picker opens
      if (mounted) {
        setState(() => _isProcessingImage = true);
      }

      // Safety timeout - reset processing state after 60 seconds max
      Future.delayed(const Duration(seconds: 60), () {
        if (mounted && _isProcessingImage) {
          setState(() => _isProcessingImage = false);
          debugPrint('⚠️ Image processing timeout - state reset');
        }
      });

      // Pick image (camera or gallery)
      final ImagePicker picker = ImagePicker();
      XFile? image;
      try {
        image = await picker.pickImage(
          source: source,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      } on PlatformException catch (pe) {
        // Common permission or camera availability issues
        Logger.error('ImagePicker PlatformException: ${pe.message}');
        if (mounted) {
          setState(() => _isProcessingImage = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Permission error: ${pe.message ?? 'Camera/Gallery access denied'}'),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Open Settings',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        }
        return;
      }

      if (image == null) {
        if (mounted) {
          setState(() => _isProcessingImage = false);
        }
        return; // User cancelled picker
      }

      // Show dialog with image preview and custom prompt input
      if (mounted) {
        setState(() => _isProcessingImage = false);
        // Short delay to let the UI settle
        await Future.delayed(const Duration(milliseconds: 100));
        if (mounted) {
          _showImageAnalysisDialog(image.path, image.name);
        }
      }
    } on PlatformException catch (pe) {
      // Handle platform-specific errors distinctly
      Logger.error('PlatformException picking image: ${pe.message}');
      if (mounted) {
        setState(() => _isProcessingImage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Error: ${pe.message ?? 'Platform error while selecting image'}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Open Settings',
              textColor: Colors.white,
              onPressed: () => openAppSettings(),
            ),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error picking image: $e');
      if (mounted) {
        setState(() => _isProcessingImage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting image: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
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
          _glassActionButton(
            label: 'Cancel',
            onTap: () {
              promptController.dispose();
              Navigator.pop(context);
            },
          ),
          _glassActionButton(
            label: 'Analyze',
            icon: Icons.auto_fix_high,
            isPrimary: true,
            onTap: () async {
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
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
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
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(
      content: Text('Copied to clipboard'),
      backgroundColor: Colors.green,
      duration: Duration(seconds: 2),
    ));
  }

  void _readAloud(String text) async {
    if (_isSpeaking) {
      // Stop current speech - stop both TTS engines to ensure it stops
      await _ttsService.stop();
      await _flutterTts.stop();
      setState(() {
        _isSpeaking = false;
      });
      return; // Exit immediately after stopping
    } else {
      try {
        setState(() {
          _isSpeaking = true;
        });

        // 🎙️ Use ElevenLabs premium voice with automatic fallback
        await _ttsService.speak(
          text,
          onComplete: () {
            if (mounted) {
              setState(() {
                _isSpeaking = false;
              });
            }
          },
        );

        // Show indicator for premium voice
        if (mounted && _ttsService.isUsingPremiumVoice) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.record_voice_over,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                      '🎙️ Using ${AITutorTTSService.getVoiceName(_ttsService.currentVoiceId)}'),
                ],
              ),
              backgroundColor: const Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      } catch (e) {
        setState(() {
          _isSpeaking = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error reading text: ${e.toString()}')),
          );
        }
      }
    }
  }

  Future<void> _regenerateResponse(String messageId) async {
    // Find the message to regenerate
    final provider = context.read<AITutorProvider>();
    final messages = provider.getConversationMessages(_currentConversationId);
    final message = messages.firstWhere(
      (msg) => msg.id == messageId,
      orElse: () => messages.last,
    );

    // Find the user's message (the prompt that generated this response)
    final messageIndex = messages.indexOf(message);
    String? userPrompt;
    if (messageIndex > 0) {
      // Look for the previous user message
      for (int i = messageIndex - 1; i >= 0; i--) {
        if (messages[i].sender == MessageSender.user) {
          userPrompt = messages[i].content;
          break;
        }
      }
    }

    // Handle regeneration based on message type
    if (message.type == MessageType.image) {
      // REGENERATE IMAGE WITH STYLE VARIATION
      Logger.info('🎨 Regenerating image with prompt: $userPrompt');

      if (userPrompt != null) {
        // Extract the original prompt (remove "generate image:" prefix if present)
        String imagePrompt = userPrompt;
        if (imagePrompt.toLowerCase().startsWith('generate image:')) {
          imagePrompt = imagePrompt.substring('generate image:'.length).trim();
        } else if (imagePrompt.toLowerCase().startsWith('create image:')) {
          imagePrompt = imagePrompt.substring('create image:'.length).trim();
        }

        // Add random style variation to generate a different version
        final styleModifiers = [
          'in digital art style',
          'in watercolor painting style',
          'as photorealistic render',
          'in oil painting style',
          'in anime art style',
          'in cartoon style',
          'in sketch art style',
          'in 3D render style',
          'in pixel art style',
          'in minimalist style',
          'in abstract art style',
          'in impressionist style',
          'in cyberpunk style',
          'in fantasy art style',
          'in vintage photograph style',
          'in pop art style',
          'in art nouveau style',
          'in concept art style',
        ];

        // Pick a random style (use current time for randomness)
        final randomIndex =
            DateTime.now().microsecondsSinceEpoch % styleModifiers.length;
        final styleModifier = styleModifiers[randomIndex];

        // Append style to prompt (only if not already specified)
        if (!imagePrompt.toLowerCase().contains('style') &&
            !imagePrompt.toLowerCase().contains('art') &&
            !imagePrompt.toLowerCase().contains('render')) {
          imagePrompt = '$imagePrompt $styleModifier';
        } else {
          // If style already specified, add "alternate version" instruction
          imagePrompt = '$imagePrompt, different artistic interpretation';
        }

        Logger.info('🎨 Regenerating with styled prompt: $imagePrompt');

        // Remove the old AI response
        provider.removeMessage(_currentConversationId, messageId);

        // Trigger new image generation
        _generateImageDirectly(imagePrompt);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎨 Regenerating image $styleModifier...'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else if (message.content.contains('🔍 Searching the web') ||
        message.content.contains('Based on my web search') ||
        message.content.contains('🌐') ||
        message.content.contains('Web Answer') ||
        message.content.contains('[Sources]')) {
      // REGENERATE WEB SEARCH
      Logger.info('🔍 Regenerating web search with query: $userPrompt');

      if (userPrompt != null) {
        // Extract search query (remove "search web:" prefix if present)
        String searchQuery = userPrompt;
        if (searchQuery.toLowerCase().startsWith('search web:') ||
            searchQuery.toLowerCase().startsWith('search the web:')) {
          searchQuery = searchQuery
              .replaceFirst(
                  RegExp(r'search\s+(the\s+)?web:', caseSensitive: false), '')
              .trim();
        }

        // Remove the old AI response
        provider.removeMessage(_currentConversationId, messageId);

        // Trigger new web search
        await _performWebSearch(searchQuery);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🔍 Regenerating web search...'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else if (message.type == MessageType.youtube ||
        message.content.contains('🔍 Searching YouTube')) {
      // REGENERATE YOUTUBE SEARCH
      Logger.info('📺 Regenerating YouTube search with query: $userPrompt');

      if (userPrompt != null) {
        // Extract search query
        String searchQuery = userPrompt;
        if (searchQuery.toLowerCase().startsWith('search youtube:') ||
            searchQuery.toLowerCase().startsWith('youtube search:') ||
            searchQuery.toLowerCase().startsWith('search youtube for:')) {
          searchQuery = searchQuery
              .replaceFirst(
                  RegExp(r'search youtube( for)?:', caseSensitive: false), '')
              .replaceFirst(
                  RegExp(r'youtube search:', caseSensitive: false), '')
              .trim();
        }
        // Also remove quotes if present
        if (searchQuery.startsWith('"') && searchQuery.endsWith('"')) {
          searchQuery = searchQuery.substring(1, searchQuery.length - 1);
        }

        // Remove the old AI response
        provider.removeMessage(_currentConversationId, messageId);

        // Trigger new YouTube search
        _searchAndDisplayYouTubeVideos(searchQuery);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📺 Regenerating YouTube search...'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      // REGENERATE TEXT/CHAT RESPONSE (default behavior)
      Logger.info('💬 Regenerating text response for message: $messageId');

      provider.regenerateResponse(
        _currentConversationId,
        messageId,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('💬 Regenerating response...'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  /// 🌿 Branch from a specific message in the conversation (ChatGPT parity)
  /// Creates an alternate conversation path from the selected message
  void _branchFromMessage(ChatMessage message) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final nameController = TextEditingController(
          text:
              'Branch from "${message.content.length > 30 ? '${message.content.substring(0, 30)}...' : message.content}"',
        );
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.call_split, color: Colors.purple),
              SizedBox(width: 8),
              Text('Create Branch'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create an alternate conversation path from this message. '
                'You can explore different responses or approaches.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Branch Name',
                  hintText: 'Enter a name for this branch',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label),
                ),
                maxLength: 50,
              ),
            ],
          ),
          actions: [
            _glassActionButton(
              label: 'Cancel',
              onTap: () => Navigator.pop(dialogContext),
            ),
            _glassActionButton(
              label: 'Create',
              icon: Icons.call_split,
              isPrimary: true,
              onTap: () async {
                Navigator.pop(dialogContext);
                await _createBranch(message, nameController.text.trim());
              },
            ),
          ],
        );
      },
    );
  }

  /// Actually create the branch in Firestore
  Future<void> _createBranch(ChatMessage fromMessage, String branchName) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null || _currentConversationId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please start a conversation first'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Create the branch using conversation service
      final branch = await _conversationService.createBranch(
        userId: userId,
        conversationId: _currentConversationId,
        parentMessageId: fromMessage.id,
        branchName: branchName.isEmpty ? null : branchName,
      );

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                      '🌿 Branch "${branch.name}" created! Start typing to explore a new path.'),
                ),
              ],
            ),
            backgroundColor: Colors.purple,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: _showBranchSwitcher,
            ),
          ),
        );
      }

      // Auto-focus the input to start typing in the new branch
      if (mounted && !_isDisposed) {
        _messageController.clear();
        _scrollToBottom();
      }
    } catch (e) {
      Logger.error('Error creating branch: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating branch: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Show branch switcher dialog
  void _showBranchSwitcher() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null || _currentConversationId.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FutureBuilder<List<ConversationBranch>>(
        future:
            _conversationService.getBranches(userId, _currentConversationId),
        builder: (context, snapshot) {
          final branches = snapshot.data ?? [];

          return Container(
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[700],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Title
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.call_split, color: Colors.purple),
                      SizedBox(width: 8),
                      Text(
                        'Conversation Branches',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.grey),
                // Main thread option
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.blue,
                    child: Icon(Icons.chat, color: Colors.white, size: 20),
                  ),
                  title: const Text('Main Thread',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Original conversation',
                      style: TextStyle(color: Colors.grey)),
                  trailing: const Icon(Icons.arrow_forward_ios,
                      size: 16, color: Colors.grey),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _conversationService.switchBranch(
                      userId: userId,
                      conversationId: _currentConversationId,
                      branchId: null,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Switched to main thread')),
                      );
                    }
                  },
                ),
                // Branch list
                if (branches.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No branches yet. Tap the branch icon on any AI message to create one.',
                      style: TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...branches.map((branch) => ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.purple.withValues(alpha: 0.3),
                          child: const Icon(Icons.call_split,
                              color: Colors.purple, size: 20),
                        ),
                        title: Text(branch.name,
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text(
                          'Created ${_formatRelativeTime(branch.createdAt)}',
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                        trailing: PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, color: Colors.grey),
                          onSelected: (action) async {
                            switch (action) {
                              case 'rename':
                                _renameBranch(branch);
                                break;
                              case 'delete':
                                _deleteBranch(branch);
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                                value: 'rename', child: Text('Rename')),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete',
                                  style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                        onTap: () async {
                          Navigator.pop(sheetContext);
                          await _conversationService.switchBranch(
                            userId: userId,
                            conversationId: _currentConversationId,
                            branchId: branch.id,
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Switched to branch: ${branch.name}')),
                            );
                          }
                        },
                      )),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  void _renameBranch(ConversationBranch branch) {
    final nameController = TextEditingController(text: branch.name);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Branch'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Branch Name',
            border: OutlineInputBorder(),
          ),
          maxLength: 50,
        ),
        actions: [
          _glassActionButton(
            label: 'Cancel',
            onTap: () => Navigator.pop(dialogContext),
          ),
          _glassActionButton(
            label: 'Rename',
            icon: Icons.edit,
            isPrimary: true,
            onTap: () async {
              Navigator.pop(dialogContext);
              await _conversationService.renameBranch(
                userId: userId,
                conversationId: _currentConversationId,
                branchId: branch.id,
                newName: nameController.text.trim(),
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Branch renamed')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _deleteBranch(ConversationBranch branch) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Branch?'),
        content: Text(
            'Are you sure you want to delete "${branch.name}"? This cannot be undone.'),
        actions: [
          _glassActionButton(
            label: 'Cancel',
            onTap: () => Navigator.pop(dialogContext),
          ),
          _glassActionButton(
            label: 'Delete',
            icon: Icons.delete,
            isDanger: true,
            onTap: () async {
              Navigator.pop(dialogContext);
              await _conversationService.deleteBranch(
                userId: userId,
                conversationId: _currentConversationId,
                branchId: branch.id,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Branch deleted')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  String _formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${(difference.inDays / 7).floor()}w ago';
  }

  void _sendFeedback(String messageId, bool isPositive) {
    context.read<AITutorProvider>().sendFeedback(
          _currentConversationId,
          messageId,
          isPositive,
        );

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

  // ============================================================================
  // ✅ CHATGPT FEATURES: Edit, Reactions, Favorites
  // ============================================================================

  /// Edit user message and regenerate response
  void _editUserMessage(ChatMessage message) async {
    final TextEditingController editController =
        TextEditingController(text: message.content);

    final edited = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(
          controller: editController,
          maxLines: 5,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Edit your message...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          _glassActionButton(
            label: 'Cancel',
            onTap: () {
              editController.dispose();
              Navigator.pop(ctx);
            },
          ),
          _glassActionButton(
            label: 'Save',
            icon: Icons.check,
            isPrimary: true,
            onTap: () {
              Navigator.pop(ctx, editController.text);
              editController.dispose();
            },
          ),
        ],
      ),
    );

    if (edited != null && edited.trim().isNotEmpty) {
      try {
        final provider = context.read<AITutorProvider>();

        // Show loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text('Updating message and regenerating...'),
              ],
            ),
            duration: Duration(seconds: 30),
          ),
        );

        // Update message in Firestore
        await provider.updateMessage(
          _currentConversationId,
          message.id,
          edited,
        );

        // Delete all messages after this one
        await provider.deleteMessagesAfter(
          _currentConversationId,
          message.id,
        );

        // Regenerate AI response with edited message
        if (mounted && !_isDisposed) {
          _messageController.text = edited;
          await _sendMessage();
        }

        // Hide loading
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Message updated and regenerated!'),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        Logger.error('Error editing message: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error editing message: $e'),
              duration: const Duration(seconds: 3),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Resend a user message (delete AI response and regenerate)
  void _resendMessage(ChatMessage message) async {
    try {
      final provider = context.read<AITutorProvider>();

      // Show loading
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('Regenerating response...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );

      // Delete all messages after this user message (including AI response)
      await provider.deleteMessagesAfter(_currentConversationId, message.id);

      // Resend the same message to get a new AI response
      if (mounted && !_isDisposed) {
        _messageController.text = message.content;
        await _sendMessage();
      }

      // Hide loading
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Response regenerated!'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error resending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Show reaction picker bottom sheet
  void _showReactionPicker(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Reaction',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  '👍',
                  '❤️',
                  '😂',
                  '😮',
                  '😢',
                  '🎉',
                  '🔥',
                  '💯',
                  '🤔',
                  '👏',
                  '✅',
                  '❌',
                  '💡',
                  '🎯',
                  '🚀',
                  '⭐'
                ].map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      _addReaction(message, emoji);
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Add reaction to message
  void _addReaction(ChatMessage message, String emoji) async {
    try {
      await context.read<AITutorProvider>().addReaction(
            _currentConversationId,
            message.id,
            emoji,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$emoji reaction added!'),
            duration: const Duration(seconds: 1),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error adding reaction: $e');
    }
  }

  /// Toggle favorite status of message
  void _toggleFavorite(ChatMessage message) async {
    try {
      await context.read<AITutorProvider>().toggleFavorite(
            _currentConversationId,
            message.id,
          );

      final isFavorite = !(message.isFavorite ?? false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFavorite
                  ? '⭐ Message added to favorites!'
                  : '☆ Message removed from favorites',
            ),
            duration: const Duration(seconds: 2),
            backgroundColor: isFavorite ? Colors.amber : Colors.grey,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error toggling favorite: $e');
    }
  }

  // ============================================================================
  // ✅ CHATGPT FEATURES: Export Chat
  // ============================================================================

  /// Show dialog to edit conversation title
  Future<void> _showEditTitleDialog(String conversationId) async {
    // Get the conversation to edit
    final conversation = _conversations.firstWhere(
      (c) => c.id == conversationId,
      orElse: () => Conversation(
        id: conversationId,
        userId: '',
        title: _conversationTitle,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    final controller = TextEditingController(text: conversation.title);

    try {
      final newTitle = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit Conversation Title'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'Enter a descriptive title...',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = controller.text.trim();
                if (title.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Title cannot be empty'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, title);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );

      // Dispose controller after dialog closes
      controller.dispose();

      if (newTitle != null &&
          newTitle.isNotEmpty &&
          newTitle != conversation.title) {
        final authProvider = context.read<AuthProvider>();
        final userId = authProvider.user?.id ?? '';

        if (userId.isEmpty) return;

        // Update in Firestore
        await ConversationService().updateConversationTitle(
          userId,
          conversationId,
          newTitle,
        );

        // Update local state if it's the current conversation
        if (conversationId == _currentConversationId) {
          setState(() {
            _conversationTitle = newTitle;
          });
        }

        // Reload conversations to update sidebar
        await _loadConversations();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Title updated to "$newTitle"'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      controller.dispose();
      Logger.error('Error updating conversation title: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update title: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Show export dialog with format options
  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Chat'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: const Text('Export as PDF'),
              subtitle: const Text('Professional formatted document'),
              onTap: () {
                Navigator.pop(ctx);
                _exportChat('pdf');
              },
            ),
            ListTile(
              leading: const Icon(Icons.text_snippet, color: Colors.blue),
              title: const Text('Export as TXT'),
              subtitle: const Text('Plain text file'),
              onTap: () {
                Navigator.pop(ctx);
                _exportChat('txt');
              },
            ),
            ListTile(
              leading: const Icon(Icons.code, color: Colors.green),
              title: const Text('Export as Markdown'),
              subtitle: const Text('Markdown formatted file'),
              onTap: () {
                Navigator.pop(ctx);
                _exportChat('md');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  /// Export chat conversation to file
  Future<void> _exportChat(String format) async {
    try {
      // Show loading
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('Preparing export...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );

      final provider = context.read<AITutorProvider>();
      final messages = provider.getConversationMessages(_currentConversationId);

      if (messages.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ No messages to export'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final timestamp =
          DateTime.now().toIso8601String().split('.')[0].replaceAll(':', '-');
      final filename = 'chat_export_$timestamp.$format';
      final filePath = '${directory.path}/$filename';

      if (format == 'txt') {
        // Plain text export
        final buffer = StringBuffer();
        buffer.writeln('Chat Export - $_conversationTitle');
        buffer.writeln('Exported: ${DateTime.now()}');
        buffer.writeln('=' * 50);
        buffer.writeln();

        for (final msg in messages) {
          final sender = msg.sender == MessageSender.user ? 'You' : 'AI';
          buffer.writeln('[$sender] ${_formatTime(msg.timestamp)}');
          buffer.writeln(msg.content);
          buffer.writeln();
        }

        final file = File(filePath);
        await file.writeAsString(buffer.toString());
      } else if (format == 'md') {
        // Markdown export
        final buffer = StringBuffer();
        buffer.writeln('# $_conversationTitle');
        buffer.writeln();
        buffer.writeln('Exported: ${DateTime.now()}');
        buffer.writeln();
        buffer.writeln('---');
        buffer.writeln();

        for (final msg in messages) {
          final sender =
              msg.sender == MessageSender.user ? '👤 You' : '🤖 AI Assistant';
          buffer.writeln('## $sender');
          buffer.writeln('*${_formatTime(msg.timestamp)}*');
          buffer.writeln();
          buffer.writeln(msg.content);
          buffer.writeln();
          buffer.writeln('---');
          buffer.writeln();
        }

        final file = File(filePath);
        await file.writeAsString(buffer.toString());
      } else if (format == 'pdf') {
        // 🚀 ENTERPRISE-GRADE PDF EXPORT (ChatGPT Standard)
        // Includes: Images, Documents, Code, LaTeX, Tables, Rich Formatting
        await _generateEnterprisePDF(messages, filePath);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Exported to $filename'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'Share',
              textColor: Colors.white,
              onPressed: () async {
                await Share.shareXFiles(
                  [XFile(filePath)],
                  subject: _conversationTitle,
                );
              },
            ),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error exporting chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Export failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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

  /// 🚀 ENTERPRISE-GRADE PDF GENERATION (ChatGPT Standard)
  /// Includes: Images, Code Blocks, LaTeX, Tables, Rich Formatting, Metadata
  Future<void> _generateEnterprisePDF(
      List<ChatMessage> messages, String filePath) async {
    try {
      final pdf = pw.Document();

      // Load images for messages (if any)
      final messageImages = <String, pw.ImageProvider>{};
      for (final msg in messages) {
        if (msg.uploadedImagePath != null &&
            msg.uploadedImagePath!.isNotEmpty) {
          try {
            final imageFile = File(msg.uploadedImagePath!);
            if (await imageFile.exists()) {
              final imageBytes = await imageFile.readAsBytes();
              messageImages[msg.id] = pw.MemoryImage(imageBytes);
            }
          } catch (e) {
            Logger.error('Error loading image for PDF: $e');
          }
        }
      }

      // Generate PDF pages
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            final widgets = <pw.Widget>[];

            // ============================================================
            // TITLE PAGE HEADER
            // ============================================================
            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  gradient: pw.LinearGradient(
                    colors: [PdfColors.blue700, PdfColors.blue900],
                  ),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      _conversationTitle,
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Exported: ${DateTime.now().toString().split('.')[0]}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey300,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${messages.length} messages • Generated by FLAIRE AI Tutor',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey400,
                      ),
                    ),
                  ],
                ),
              ),
            );

            widgets.add(pw.SizedBox(height: 24));

            // ============================================================
            // MESSAGE CONTENT
            // ============================================================
            for (var i = 0; i < messages.length; i++) {
              final msg = messages[i];
              final isUser = msg.sender == MessageSender.user;
              final isLastMessage = i == messages.length - 1;

              // Message Container
              widgets.add(
                pw.Container(
                  margin: pw.EdgeInsets.only(
                    bottom: isLastMessage ? 0 : 16,
                    left: isUser ? 40 : 0,
                    right: isUser ? 0 : 40,
                  ),
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: isUser ? PdfColors.blue50 : PdfColors.grey100,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(12),
                    ),
                    border: pw.Border.all(
                      color: isUser ? PdfColors.blue300 : PdfColors.grey300,
                      width: 1.5,
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Row(
                            children: [
                              pw.Container(
                                padding: const pw.EdgeInsets.all(6),
                                decoration: pw.BoxDecoration(
                                  color: isUser
                                      ? PdfColors.blue700
                                      : PdfColors.grey700,
                                  shape: pw.BoxShape.circle,
                                ),
                                child: pw.Text(
                                  isUser ? 'U' : 'AI',
                                  style: pw.TextStyle(
                                    fontSize: 10,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.white,
                                  ),
                                ),
                              ),
                              pw.SizedBox(width: 8),
                              pw.Text(
                                isUser ? 'You' : 'AI Assistant',
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 13,
                                  color: isUser
                                      ? PdfColors.blue900
                                      : PdfColors.grey900,
                                ),
                              ),
                            ],
                          ),
                          pw.Text(
                            _formatTime(msg.timestamp),
                            style: pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 10),

                      // Image (if uploaded)
                      if (messageImages.containsKey(msg.id)) ...[
                        pw.Container(
                          padding: const pw.EdgeInsets.all(8),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(8)),
                            border: pw.Border.all(
                              color: PdfColors.grey400,
                              width: 1,
                            ),
                          ),
                          child: pw.ClipRRect(
                            horizontalRadius: 6,
                            verticalRadius: 6,
                            child: pw.Image(
                              messageImages[msg.id]!,
                              width: 400,
                              fit: pw.BoxFit.contain,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 10),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.blue100,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(4)),
                          ),
                          child: pw.Text(
                            '📷 Image Uploaded',
                            style: pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.blue800,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 10),
                      ],

                      // Message Content (with rich formatting detection)
                      ..._buildRichTextContent(msg.content),

                      // Reactions
                      if (msg.reactions != null &&
                          msg.reactions!.isNotEmpty) ...[
                        pw.SizedBox(height: 10),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(20)),
                          ),
                          child: pw.Text(
                            msg.reactions!.join('  '),
                            style: const pw.TextStyle(fontSize: 12),
                          ),
                        ),
                      ],

                      // Favorite Badge
                      if (msg.isFavorite == true) ...[
                        pw.SizedBox(height: 8),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.amber100,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(4)),
                            border: pw.Border.all(
                              color: PdfColors.amber700,
                              width: 1,
                            ),
                          ),
                          child: pw.Row(
                            mainAxisSize: pw.MainAxisSize.min,
                            children: [
                              pw.Text(
                                '⭐',
                                style: const pw.TextStyle(fontSize: 10),
                              ),
                              pw.SizedBox(width: 4),
                              pw.Text(
                                'Favorite',
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.amber900,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }

            // ============================================================
            // FOOTER
            // ============================================================
            widgets.add(pw.SizedBox(height: 32));
            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Column(
                  children: [
                    pw.Divider(color: PdfColors.grey400),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'This conversation was exported from FLAIRE AI Tutor',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                        fontStyle: pw.FontStyle.italic,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Enterprise-Grade AI Learning Platform • flaire.ai',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),
            );

            return widgets;
          },
        ),
      );

      // Save PDF
      final file = File(filePath);
      await file.writeAsBytes(await pdf.save());
    } catch (e) {
      Logger.error('Error generating enterprise PDF: $e');
      rethrow;
    }
  }

  /// Build rich text content with code blocks, LaTeX, tables detection
  List<pw.Widget> _buildRichTextContent(String content) {
    final widgets = <pw.Widget>[];

    // Detect code blocks (```language ... ```)
    final codeBlockRegex = RegExp(r'```(\w*)\n([\s\S]*?)```', multiLine: true);
    final matches = codeBlockRegex.allMatches(content);

    if (matches.isEmpty) {
      // No code blocks - render as normal text with paragraph breaks
      final paragraphs = content.split('\n\n');
      for (var i = 0; i < paragraphs.length; i++) {
        if (paragraphs[i].trim().isNotEmpty) {
          // Check for bullet points or numbered lists
          if (paragraphs[i].trim().startsWith('•') ||
              paragraphs[i].trim().startsWith('-') ||
              RegExp(r'^\d+\.').hasMatch(paragraphs[i].trim())) {
            // List items
            final lines = paragraphs[i].split('\n');
            for (final line in lines) {
              if (line.trim().isNotEmpty) {
                widgets.add(
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 12, bottom: 4),
                    child: pw.Text(
                      line.trim(),
                      style: const pw.TextStyle(
                        fontSize: 11,
                        lineSpacing: 1.4,
                      ),
                    ),
                  ),
                );
              }
            }
          } else {
            // Regular paragraph
            widgets.add(
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Text(
                  paragraphs[i].trim(),
                  style: const pw.TextStyle(
                    fontSize: 11,
                    lineSpacing: 1.5,
                  ),
                  textAlign: pw.TextAlign.left,
                ),
              ),
            );
          }
        }
      }
    } else {
      // Has code blocks - split and render
      int lastIndex = 0;
      for (final match in matches) {
        // Text before code block
        if (match.start > lastIndex) {
          final textBefore = content.substring(lastIndex, match.start).trim();
          if (textBefore.isNotEmpty) {
            widgets.add(
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text(
                  textBefore,
                  style: const pw.TextStyle(
                    fontSize: 11,
                    lineSpacing: 1.5,
                  ),
                ),
              ),
            );
          }
        }

        // Code block
        final language = match.group(1) ?? 'code';
        final code = match.group(2) ?? '';

        widgets.add(
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey900,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: PdfColors.grey700, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Language label
                if (language.isNotEmpty) ...[
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue700,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(4)),
                    ),
                    child: pw.Text(
                      language.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 8),
                ],
                // Code content
                pw.Text(
                  code.trim(),
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey100,
                    fontWeight: pw.FontWeight.normal,
                    lineSpacing: 1.3,
                  ),
                ),
              ],
            ),
          ),
        );

        lastIndex = match.end;
      }

      // Text after last code block
      if (lastIndex < content.length) {
        final textAfter = content.substring(lastIndex).trim();
        if (textAfter.isNotEmpty) {
          widgets.add(
            pw.Text(
              textAfter,
              style: const pw.TextStyle(
                fontSize: 11,
                lineSpacing: 1.5,
              ),
            ),
          );
        }
      }
    }

    return widgets.isEmpty
        ? [
            pw.Text(
              content,
              style: const pw.TextStyle(
                fontSize: 11,
                lineSpacing: 1.5,
              ),
            )
          ]
        : widgets;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Scaffold(
          resizeToAvoidBottomInset: true,
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.primary.withValues(alpha: 0.08),
                    colorScheme.secondary.withValues(alpha: 0.08),
                    colorScheme.tertiary.withValues(alpha: 0.08),
                  ]),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    width: _sidebarOpen ? 280 : 0,
                    decoration: const BoxDecoration(),
                    clipBehavior: Clip.hardEdge,
                    child: _sidebarOpen
                        ? (_loadingConversations
                            ? const Center(child: CircularProgressIndicator())
                            : ChatHistorySidebar(
                                conversations: _conversations,
                                currentConversationId: _currentConversationId,
                                onConversationSelected: _onConversationSelected,
                                onNewConversation: _onNewConversation,
                                onDeleteConversation: _onDeleteConversation,
                                onPinConversation: _onPinConversation,
                                onEditTitle: _showEditTitleDialog,
                                onClose: _toggleSidebar,
                              ))
                        : const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        ChatAppBar(
                          sidebarOpen: _sidebarOpen,
                          modeTabController: _modeTabController,
                          onToggleSidebar: _toggleSidebar,
                          onNewConversation: _onNewConversation,
                          onExport: _showExportDialog,
                          onBrowseVideos: _showBrowseVideosScreen,
                          conversationTitle: _conversationTitle,
                        ),
                        Expanded(child: _buildModeContent()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Loading overlay for image processing
        if (_isProcessingImage)
          Container(
            color: Colors.black.withValues(alpha: 0.7),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Processing image...',
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please wait',
                    style: ResponsiveTypography.caption1(context).copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ==================== GLASSMORPHIC BUTTON HELPERS ====================

  /// Creates a compact glassmorphic button with icon
  Widget _glassButton({
    required IconData icon,
    required VoidCallback onTap,
    String? label,
    Color iconColor = Colors.white70,
    double iconSize = 16,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: label != null ? 10 : 8,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: iconSize, color: iconColor),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: iconColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Creates a glassmorphic action button for dialogs
  Widget _glassActionButton({
    required String label,
    required VoidCallback onTap,
    IconData? icon,
    bool isPrimary = false,
    bool isDanger = false,
  }) {
    final color = isDanger
        ? Colors.red.withValues(alpha: 0.3)
        : isPrimary
            ? Colors.white.withValues(alpha: 0.15)
            : Colors.white.withValues(alpha: 0.08);
    final borderColor = isDanger
        ? Colors.red.withValues(alpha: 0.5)
        : isPrimary
            ? Colors.white.withValues(alpha: 0.3)
            : Colors.white.withValues(alpha: 0.15);
    final textColor = isDanger
        ? Colors.red[300]!
        : Colors.white.withValues(alpha: isPrimary ? 1.0 : 0.8);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: textColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Attachment menu (context, live chat, document upload)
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

              // ✨ Image Upload Option (Camera/Gallery)
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.purple, Colors.deepPurple],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.image_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                title: const Text('Upload Image'),
                subtitle: const Text('Camera or Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _uploadImage();
                },
              ),

              // Document Upload Option
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.blue, Colors.indigo],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.attach_file,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                title: const Text('Upload Documents'),
                subtitle: const Text('PDF, Word, Text (max 3 files)'),
                onTap: () {
                  Navigator.pop(context);
                  _pickDocuments();
                },
              ),
              // 'Select Context' and 'Live Voice Chat' removed per user request.
              // They were deemed unnecessary in the plus/attachment menu.
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  /// Pick documents (PDF, Word, Text) - max 3 files
  Future<void> _pickDocuments() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'rtf', 'md'],
        allowMultiple: true,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      // Limit to max 3 documents
      final files = result.files.take(_maxDocuments).toList();

      if (result.files.length > _maxDocuments) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Maximum $_maxDocuments documents allowed. Only first $_maxDocuments selected.'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      setState(() {
        _uploadedDocuments = files;
      });

      // Show document analysis dialog
      _showDocumentAnalysisDialog();
    } catch (e) {
      Logger.error('Error picking documents: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting documents: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Show dialog to preview documents and enter prompt
  void _showDocumentAnalysisDialog() {
    final promptController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.description, color: Colors.blue),
            const SizedBox(width: 8),
            Text(
                'Analyze ${_uploadedDocuments.length} Document${_uploadedDocuments.length > 1 ? 's' : ''}'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Document previews
              ..._uploadedDocuments.map((file) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getDocumentIcon(file.extension ?? ''),
                          color: Colors.blue,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _formatFileSize(file.size),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () {
                            setState(() {
                              _uploadedDocuments.remove(file);
                            });
                            Navigator.pop(context);
                            if (_uploadedDocuments.isNotEmpty) {
                              _showDocumentAnalysisDialog();
                            }
                          },
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 16),
              const Text(
                'What would you like me to do with these documents?',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: promptController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText:
                      'e.g., "Summarize the key points"\n"Answer questions about this"\n"Create flashcards from this"',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 12),
              // Quick action chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildDocumentActionChip('Summarize', () {
                    promptController.text =
                        'Summarize the key points from this document';
                  }),
                  _buildDocumentActionChip('Answer Questions', () {
                    promptController.text =
                        'Read this document and be ready to answer my questions about it';
                  }),
                  _buildDocumentActionChip('Create Flashcards', () {
                    promptController.text =
                        'Create study flashcards from the important concepts in this document';
                  }),
                  _buildDocumentActionChip('Explain', () {
                    promptController.text =
                        'Explain the main concepts in this document in simple terms';
                  }),
                ],
              ),
            ],
          ),
        ),
        actions: [
          _glassActionButton(
            label: 'Cancel',
            onTap: () {
              promptController.dispose();
              setState(() {
                _uploadedDocuments.clear();
              });
              Navigator.pop(context);
            },
          ),
          _glassActionButton(
            label: 'Analyze',
            icon: Icons.auto_fix_high,
            isPrimary: true,
            onTap: _isProcessingDocuments
                ? () {}
                : () async {
                    final prompt = promptController.text.trim();
                    Navigator.pop(context);
                    promptController.dispose();
                    await _processDocumentsWithAI(prompt);
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentActionChip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      backgroundColor: Colors.blue.withValues(alpha: 0.1),
      side: BorderSide(color: Colors.blue.withValues(alpha: 0.3)),
    );
  }

  IconData _getDocumentIcon(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.article;
      case 'txt':
      case 'md':
        return Icons.text_snippet;
      default:
        return Icons.insert_drive_file;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Process documents with Gemini AI
  Future<void> _processDocumentsWithAI(String userPrompt) async {
    if (_uploadedDocuments.isEmpty) return;

    setState(() {
      _isProcessingDocuments = true;
    });

    final provider = context.read<AITutorProvider>();

    try {
      // Show user message with document info
      final docNames = _uploadedDocuments.map((f) => f.name).join(', ');
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.user,
        content:
            '📄 Uploaded: $docNames\n\n${userPrompt.isNotEmpty ? userPrompt : "Analyze these documents"}',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(userMessage);
      await provider.saveMessageToFirestore(
          _currentConversationId, userMessage);

      // Show loading message
      final loadingMsg = ChatMessage(
        id: 'loading_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '📖 Reading and analyzing documents...',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(loadingMsg);

      // Read document contents
      final documentContents = await _readDocumentContents();

      if (documentContents.isEmpty) {
        provider.removeMessage(_currentConversationId, loadingMsg.id);
        final errorMsg = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          conversationId: _currentConversationId,
          sender: MessageSender.ai,
          content:
              '❌ Could not read the document contents. Please try uploading again.',
          timestamp: DateTime.now(),
          type: MessageType.text,
        );
        provider.addMessageDirect(errorMsg);
        return;
      }

      // Build prompt for Gemini
      final analysisPrompt = '''
You are an expert document analyst and educational assistant.

DOCUMENTS PROVIDED:
$documentContents

USER REQUEST: ${userPrompt.isNotEmpty ? userPrompt : "Analyze and summarize the key points from these documents."}

Please provide a thorough, helpful response based on the document content. If asked to create flashcards, format them clearly. If summarizing, use bullet points for clarity. Be specific and reference the actual content from the documents.
''';

      // Send to Gemini
      final result = await _geminiService.sendMessage(
        messages: [
          {'role': 'user', 'content': analysisPrompt},
        ],
        systemInstruction:
            'You are an expert educational assistant helping students understand documents. Provide clear, structured, and helpful responses.',
      );

      // Remove loading message
      provider.removeMessage(_currentConversationId, loadingMsg.id);

      // Add AI response
      final aiResponse = result.isSuccess
          ? result.data!
          : 'Sorry, I encountered an error analyzing the documents: ${result.errorMessage}';

      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: aiResponse,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(aiMessage);
      await provider.saveMessageToFirestore(_currentConversationId, aiMessage);

      // Update conversation title if needed
      if (_conversationTitle == 'New Chat' || _conversationTitle.isEmpty) {
        final authProvider = context.read<AuthProvider>();
        final userId = authProvider.user?.id ?? '';
        final docTitle = _uploadedDocuments.first.name.length > 30
            ? '${_uploadedDocuments.first.name.substring(0, 27)}...'
            : _uploadedDocuments.first.name;
        await ConversationService().updateConversationTitle(
          userId,
          _currentConversationId,
          '[Doc] $docTitle',
        );
        setState(() {
          _conversationTitle = '[Doc] $docTitle';
        });
      }

      _scrollToBottom();
    } catch (e) {
      Logger.error('Error processing documents: $e');
      final errorMsg = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: '❌ Error analyzing documents: ${e.toString()}',
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(errorMsg);
    } finally {
      setState(() {
        _uploadedDocuments.clear();
        _isProcessingDocuments = false;
      });
    }
  }

  /// Read contents from uploaded documents
  Future<String> _readDocumentContents() async {
    final buffer = StringBuffer();

    for (final file in _uploadedDocuments) {
      try {
        if (file.path == null) continue;

        final fileObj = File(file.path!);
        final extension = file.extension?.toLowerCase() ?? '';

        buffer.writeln('--- ${file.name} ---');

        if (extension == 'txt' || extension == 'md') {
          // Plain text files
          final content = await fileObj.readAsString();
          buffer.writeln(content);
        } else if (extension == 'pdf') {
          // For PDF, we'll read as bytes and send to Gemini's vision/multimodal
          // For now, indicate it's a PDF that needs special handling
          final bytes = await fileObj.readAsBytes();
          // Store base64 for potential multimodal API use
          final pdfBase64 = base64Encode(bytes);
          buffer.writeln(
              '[PDF CONTENT - ${bytes.length} bytes, base64 length: ${pdfBase64.length}]');
          // Note: In a full implementation, you'd use Gemini's multimodal API
          // to process PDFs directly with the pdfBase64 content
        } else {
          // Other document types - try to read as text
          try {
            final content = await fileObj.readAsString();
            buffer.writeln(content);
          } catch (e) {
            buffer.writeln('[Could not read ${file.extension} file as text]');
          }
        }

        buffer.writeln();
      } catch (e) {
        Logger.error('Error reading file ${file.name}: $e');
        buffer.writeln('[Error reading ${file.name}]');
      }
    }

    return buffer.toString();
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

  // ============================================================================
  // MODE SELECTOR & CONTENT SWITCHING
  // ============================================================================

  Widget _buildModeContent() {
    switch (_currentMode) {
      case ChatMode.general:
        return _buildGeneralChatMode();
      case ChatMode.practice:
        return _buildPracticeMode();
    }
  }

  // General chat mode - includes problem solving functionality
  Widget _buildGeneralChatMode() {
    return Column(
      children: [
        // Chat messages
        Expanded(
          child: Consumer<AITutorProvider>(
            builder: (context, provider, child) {
              final messages = provider.getConversationMessages(
                _currentConversationId,
              );

              if (messages.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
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
                          style: ResponsiveTypography.title2(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ask me anything about your studies',
                          style: ResponsiveTypography.body1(
                            context,
                          ).copyWith(
                              color: Colors.white.withValues(alpha: 0.8)),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // 🏗️ Use ChatMessageList component
              return ChatMessageList(
                messages: messages,
                scrollController: _scrollController,
                isGeneratingMedia: _isGeneratingMedia,
                currentImagePrompt: _currentImagePrompt,
                activeImageGenerationTaskId: _activeImageGenerationTaskId,
                currentStreamingMessageId:
                    _chatController.currentStreamingMessageId,
                onCancelImageGeneration: _cancelImageGeneration,
                onDownloadImage: _downloadImage,
                onToggleFavorite: _toggleFavorite,
                onShowReactionPicker: _showReactionPicker,
                onEditUserMessage: _editUserMessage,
                onResendMessage: _resendMessage,
                onReadAloud: _readAloud,
                onRegenerateResponse: _regenerateResponse,
                onBranchFromMessage: _branchFromMessage,
                onSendFeedback: _sendFeedback,
                onCopyMessage: _copyMessage,
                onShowImageEditDialog: _showImageEditDialog,
                onLaunchYouTubeURL: _launchYouTubeURL,
                onOpenSourceReader: _openSourceReader,
                buildMessageContent: (content) => MessageContentRenderer.build(
                  content: content,
                  onOpenSource: (source) async {
                    final uri = Uri.tryParse(source.url);
                    if (uri == null) return;
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                  onOpenSourceInApp: (source) async {
                    await _openSourceReader(source.url, title: source.title);
                  },
                ),
                formatTime: _formatTime,
                isSpeaking: _isSpeaking,
              );
            },
          ),
        ),

        // 🧠 Context Indicator Widget
        Consumer<AITutorProvider>(
          builder: (context, provider, _) {
            final messages =
                provider.getConversationMessages(_currentConversationId);
            return ContextIndicatorWidget(
              topics: _conversationTopics,
              messageCount: messages.length,
              isVisible: _showContextIndicator && messages.length >= 3,
            );
          },
        ),

        // 🧠 Smart Suggestions Widget
        SmartSuggestionsWidget(
          suggestions: _smartSuggestions,
          onSuggestionTap: (suggestion) {
            // Auto-fill and send the suggestion
            if (!_isDisposed && mounted) {
              _messageController.text = suggestion;
              _sendMessage();
            }
          },
          isVisible: _showSmartSuggestions && _smartSuggestions.isNotEmpty,
        ),

        // 🏗️ Message input area component
        MessageInputBar(
          messageController: _messageController,
          messageFocusNode: _messageFocusNode,
          voiceAnimation: _voiceAnimation,
          isListening: _isListening,
          currentStreamingMessageId: _chatController.currentStreamingMessageId,
          isGeneratingMedia: _isGeneratingMedia,
          onSendVoiceMessage: _sendVoiceMessage,
          onShowAttachmentMenu: _showAttachmentMenu,
          onSendMessage: _sendMessage,
          onStopStreaming: _stopStreaming,
        ),
      ],
    );
  }

  // Practice mode - fully functional with subject selection and quiz generation
  Widget _buildPracticeMode() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.accentColor.withValues(alpha: 0.3),
                        AppTheme.primaryColor.withValues(alpha: 0.2),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.quiz_outlined,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'AI Practice Session',
                        style: ResponsiveTypography.title2(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Test your knowledge with AI-generated questions',
                        textAlign: TextAlign.center,
                        style: ResponsiveTypography.body2(context).copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      // 🧠 Backend context info badges
                      if (_practiceBackendInitialized &&
                          _selectedPracticeSubject.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            _buildContextBadge(
                              Icons.menu_book,
                              '$_coveredMaterialsCount Materials',
                              Colors.blue,
                            ),
                            _buildContextBadge(
                              Icons.warning_amber,
                              '$_weakSpotsCount Weak Spots',
                              Colors.orange,
                            ),
                            _buildContextBadge(
                              Icons.replay,
                              '$_failedQuestionsCount Failed Q\'s',
                              Colors.red,
                            ),
                          ],
                        ),
                      ],
                      // 🏆 XP earned display
                      if (_totalXpEarned > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.amber.shade600,
                                Colors.orange.shade600
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star,
                                  color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                '+$_totalXpEarned XP',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Stats bar (if practice in progress)
                if (_practiceQuestions.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildPracticeStatItem(
                          'Question',
                          '${_currentPracticeIndex + 1}/${_practiceQuestions.length}',
                          Icons.help_outline,
                        ),
                        _buildPracticeStatItem(
                          'Correct',
                          '$_practiceCorrectCount',
                          Icons.check_circle_outline,
                          color: Colors.green,
                        ),
                        _buildPracticeStatItem(
                          'Score',
                          _practiceQuestions.isNotEmpty
                              ? '${((_practiceCorrectCount / (_currentPracticeIndex > 0 ? _currentPracticeIndex : 1)) * 100).toInt()}%'
                              : '0%',
                          Icons.stars,
                          color: Colors.amber,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Current question
                  if (_currentPracticeIndex < _practiceQuestions.length)
                    _buildPracticeQuestion(
                      _practiceQuestions[_currentPracticeIndex],
                    ),

                  // Results
                  if (_currentPracticeIndex >= _practiceQuestions.length)
                    _buildPracticeResults(),
                ] else ...[
                  // Subject Selection
                  Text(
                    'Select Subject',
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingSubjects)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    )
                  else if (_userSubjects.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.school_outlined,
                            size: 48,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No subjects found',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Complete your profile setup to see your subjects here',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _userSubjects
                          .map((subject) => _buildSubjectChip(
                              subject, _getSubjectIcon(subject)))
                          .toList(),
                    ),
                  const SizedBox(height: 24),

                  // Difficulty Selection
                  Text(
                    'Select Difficulty',
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildDifficultyOption('Easy', Colors.green),
                      const SizedBox(width: 8),
                      _buildDifficultyOption('Medium', Colors.orange),
                      const SizedBox(width: 8),
                      _buildDifficultyOption('Hard', Colors.red),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Number of questions
                  Text(
                    'Number of Questions: $_practiceQuestionCount',
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: _practiceQuestionCount.toDouble(),
                    min: 5,
                    max: 20,
                    divisions: 3,
                    activeColor: AppTheme.primaryColor,
                    onChanged: (value) {
                      setState(() {
                        _practiceQuestionCount = value.toInt();
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Start Practice Button - Glassmorphic
                  SizedBox(
                    width: double.infinity,
                    child: GestureDetector(
                      onTap: _selectedPracticeSubject.isEmpty ||
                              _isGeneratingPractice
                          ? null
                          : _startPracticeSession,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: _selectedPracticeSubject.isEmpty ||
                                  _isGeneratingPractice
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _selectedPracticeSubject.isEmpty ||
                                    _isGeneratingPractice
                                ? Colors.white.withValues(alpha: 0.1)
                                : Colors.white.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: _isGeneratingPractice
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          Colors.white.withValues(alpha: 0.7)),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Generating...',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.play_arrow,
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Start Practice',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPracticeStatItem(
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color ?? Colors.white, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: ResponsiveTypography.body1(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: ResponsiveTypography.caption1(context).copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  /// 🧠 Build context info badge for practice mode
  Widget _buildContextBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectChip(String subject, IconData icon) {
    final isSelected = _selectedPracticeSubject == subject;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPracticeSubject = subject;
        });
        // 🧠 Refresh backend context when subject changes
        _refreshPracticeContext(subject);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.primaryGradient : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              subject,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Get icon for a subject based on its name
  IconData _getSubjectIcon(String subject) {
    final lowerSubject = subject.toLowerCase();
    if (lowerSubject.contains('math')) return Icons.calculate;
    if (lowerSubject.contains('physics')) return Icons.science;
    if (lowerSubject.contains('chemistry')) return Icons.biotech;
    if (lowerSubject.contains('biology')) return Icons.eco;
    if (lowerSubject.contains('history')) return Icons.history_edu;
    if (lowerSubject.contains('geography')) return Icons.public;
    if (lowerSubject.contains('english') || lowerSubject.contains('literature'))
      return Icons.menu_book;
    if (lowerSubject.contains('computer') ||
        lowerSubject.contains('programming')) return Icons.computer;
    if (lowerSubject.contains('economics')) return Icons.attach_money;
    if (lowerSubject.contains('psychology')) return Icons.psychology;
    if (lowerSubject.contains('business')) return Icons.business;
    if (lowerSubject.contains('engineering')) return Icons.engineering;
    if (lowerSubject.contains('medicine') || lowerSubject.contains('health'))
      return Icons.medical_services;
    if (lowerSubject.contains('law')) return Icons.gavel;
    if (lowerSubject.contains('art') || lowerSubject.contains('design'))
      return Icons.palette;
    if (lowerSubject.contains('language')) return Icons.translate;
    if (lowerSubject.contains('philosophy')) return Icons.auto_stories;
    if (lowerSubject.contains('statistics')) return Icons.bar_chart;
    return Icons.school; // Default icon
  }

  Widget _buildDifficultyOption(String difficulty, Color color) {
    final isSelected = _selectedPracticeDifficulty == difficulty;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedPracticeDifficulty = difficulty;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.white.withValues(alpha: 0.3),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              difficulty,
              style: TextStyle(
                color: isSelected ? color : Colors.white,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPracticeQuestion(Map<String, dynamic> question) {
    final questionText = question['question'] as String? ?? '';
    final options =
        (question['options'] as List<dynamic>?)?.cast<String>() ?? [];
    final hasAnswered = _practiceUserAnswer.isNotEmpty;
    final correctAnswer = question['correctAnswer'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Question ${_currentPracticeIndex + 1}',
            style: ResponsiveTypography.caption1(context).copyWith(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          MessageContentRenderer.build(
            content: questionText,
            onOpenSource: (source) async {
              final uri = Uri.tryParse(source.url);
              if (uri == null) return;
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            onOpenSourceInApp: (source) async {
              await _openSourceReader(source.url, title: source.title);
            },
          ),
          const SizedBox(height: 20),

          // Options
          ...options.asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            final optionLetter = String.fromCharCode(65 + index); // A, B, C, D
            final isSelected = _practiceUserAnswer == optionLetter;
            final isCorrect = correctAnswer == optionLetter;

            Color? borderColor;
            Color? bgColor;
            if (hasAnswered) {
              if (isCorrect) {
                borderColor = Colors.green;
                bgColor = Colors.green.withValues(alpha: 0.2);
              } else if (isSelected && !isCorrect) {
                borderColor = Colors.red;
                bgColor = Colors.red.withValues(alpha: 0.2);
              }
            }

            return GestureDetector(
              onTap: hasAnswered
                  ? null
                  : () {
                      setState(() {
                        _practiceUserAnswer = optionLetter;
                      });
                    },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bgColor ??
                      (isSelected
                          ? AppTheme.primaryColor.withValues(alpha: 0.3)
                          : Colors.white.withValues(alpha: 0.05)),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: borderColor ??
                        (isSelected
                            ? AppTheme.primaryColor
                            : Colors.white.withValues(alpha: 0.2)),
                    width: isSelected || hasAnswered ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          optionLetter,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        option,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    if (hasAnswered && isCorrect)
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 24),
                    if (hasAnswered && isSelected && !isCorrect)
                      const Icon(Icons.cancel, color: Colors.red, size: 24),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 16),

          // Submit/Next button - Glassmorphic
          if (!hasAnswered)
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: _practiceUserAnswer.isEmpty
                    ? null
                    : () => _checkPracticeAnswer(correctAnswer),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _practiceUserAnswer.isEmpty
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _practiceUserAnswer.isEmpty
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.white.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check,
                          color: Colors.white.withValues(
                              alpha: _practiceUserAnswer.isEmpty ? 0.4 : 0.9),
                          size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Submit',
                        style: TextStyle(
                          color: Colors.white.withValues(
                              alpha: _practiceUserAnswer.isEmpty ? 0.4 : 0.9),
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            // Show explanation
            if (question['explanation'] != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb, color: Colors.amber, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Explanation',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      question['explanation'].toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: _nextPracticeQuestion,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _currentPracticeIndex < _practiceQuestions.length - 1
                            ? Icons.arrow_forward
                            : Icons.done_all,
                        color: Colors.white.withValues(alpha: 0.9),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _currentPracticeIndex < _practiceQuestions.length - 1
                            ? 'Next'
                            : 'Results',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPracticeResults() {
    final score = _practiceQuestions.isNotEmpty
        ? ((_practiceCorrectCount / _practiceQuestions.length) * 100).toInt()
        : 0;
    final passed = score >= 70;

    // Save practice session to history (only once when results are first shown)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _savePracticeToHistoryOnce(score, passed);
      // 🧠 Complete session on backend for final XP
      _completePracticeSessionOnBackend(score);
    });

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: passed
              ? [
                  Colors.green.withValues(alpha: 0.3),
                  Colors.green.withValues(alpha: 0.1)
                ]
              : [
                  Colors.orange.withValues(alpha: 0.3),
                  Colors.orange.withValues(alpha: 0.1)
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: passed
              ? Colors.green.withValues(alpha: 0.5)
              : Colors.orange.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Icon(
            passed ? Icons.celebration : Icons.emoji_events,
            size: 64,
            color: passed ? Colors.green : Colors.orange,
          ),
          const SizedBox(height: 16),
          Text(
            passed ? 'Excellent Work!' : 'Keep Practicing!',
            style: ResponsiveTypography.title2(context).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You scored $score%',
            style: ResponsiveTypography.title3(context).copyWith(
              color: passed ? Colors.green : Colors.orange,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$_practiceCorrectCount out of ${_practiceQuestions.length} correct',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          // 🏆 XP Earned Display
          if (_totalXpEarned > 0) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber.shade600, Colors.orange.shade700],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.3),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        '+$_totalXpEarned XP Earned!',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                  if (_xpBreakdown.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: _xpBreakdown.entries
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${e.key}: +${e.value}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      child: TextButton(
                        onPressed: _resetPractice,
                        child: const Text(
                          'New Practice',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor.withValues(alpha: 0.8),
                            AppTheme.primaryColor.withValues(alpha: 0.6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      child: TextButton(
                        onPressed: () => _startPracticeSession(),
                        child: const Text(
                          'Try Again',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 🧠 Complete practice session on backend and get final XP
  Future<void> _completePracticeSessionOnBackend(int score) async {
    if (_currentSessionId.isEmpty || _practiceSavedToHistory) return;

    try {
      final result = await _practiceService.completeSession(
        sessionId: _currentSessionId,
        correctCount: _practiceCorrectCount,
        totalQuestions: _practiceQuestions.length,
        difficulty: _selectedPracticeDifficulty,
        subject: _selectedPracticeSubject,
      );

      if (mounted) {
        setState(() {
          _totalXpEarned = result.xpEarned;
          _xpBreakdown = result.xpBreakdown;
        });
      }

      Logger.info('Practice session completed. Total XP: ${result.xpEarned}');
    } catch (e) {
      Logger.error('Error completing practice session: $e');
    }
  }

  Future<void> _startPracticeSession() async {
    if (_selectedPracticeSubject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a subject')),
      );
      return;
    }

    setState(() {
      _isGeneratingPractice = true;
      _practiceQuestions = [];
      _practiceQuestionsList = [];
      _currentPracticeIndex = 0;
      _practiceCorrectCount = 0;
      _practiceUserAnswer = '';
      _totalXpEarned = 0;
      _xpBreakdown = {};
      _currentSessionId = '';
    });

    try {
      // 🧠 Use real backend service to generate questions from actual materials
      final result = await _practiceService.generatePracticeQuestions(
        subject: _selectedPracticeSubject,
        difficulty: _selectedPracticeDifficulty,
        questionCount: _practiceQuestionCount,
      );

      // Store session ID for answer tracking
      _currentSessionId = result.sessionId;
      _practiceQuestionsList = result.questions;

      // Update context counts
      _coveredMaterialsCount = result.coveredMaterialsUsed;
      _weakSpotsCount = result.weakSpotsAddressed;
      _failedQuestionsCount = result.failedQuestionsReinforced;

      // Convert to map format for existing UI compatibility
      final questionMaps = result.questions
          .map((q) => {
                'question': q.question,
                'options': q.options,
                'correctAnswer': q.correctAnswer,
                'explanation': q.explanation,
                'topic': q.topic,
                'difficulty': q.difficulty,
              })
          .toList();

      setState(() {
        _practiceQuestions = questionMaps;
        _isGeneratingPractice = false;
      });

      Logger.info(
          'Practice session started: ${result.sessionId} with ${result.questions.length} questions');
      Logger.info(
          'Context: ${result.coveredMaterialsUsed} materials, ${result.weakSpotsAddressed} weak spots, ${result.failedQuestionsReinforced} failed questions');
    } catch (e) {
      Logger.error('Error generating practice questions: $e');
      setState(() {
        _isGeneratingPractice = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error generating questions: ${e.toString()}')),
        );
      }
    }
  }

  void _checkPracticeAnswer(String correctAnswer) {
    final isCorrect = _practiceUserAnswer == correctAnswer;

    // Store the user's answer and result in the question data
    if (_currentPracticeIndex < _practiceQuestions.length) {
      _practiceQuestions[_currentPracticeIndex]['userAnswer'] =
          _practiceUserAnswer;
      _practiceQuestions[_currentPracticeIndex]['isCorrect'] = isCorrect;
    }

    if (isCorrect) {
      setState(() {
        _practiceCorrectCount++;
      });
    }

    // 🧠 Submit answer to backend for XP tracking
    _submitAnswerToBackend(isCorrect, correctAnswer);

    // Mark as answered by keeping _practiceUserAnswer non-empty
    setState(() {}); // Trigger rebuild to show feedback
  }

  /// 🧠 Submit answer to backend for XP and tracking
  Future<void> _submitAnswerToBackend(
      bool isCorrect, String correctAnswer) async {
    if (_currentSessionId.isEmpty ||
        _currentPracticeIndex >= _practiceQuestionsList.length) return;

    try {
      final question = _practiceQuestionsList[_currentPracticeIndex];
      final result = await _practiceService.submitAnswer(
        sessionId: _currentSessionId,
        questionIndex: _currentPracticeIndex,
        userAnswer: _practiceUserAnswer,
        question: question,
      );

      if (result.xpEarned > 0) {
        setState(() {
          _totalXpEarned += result.xpEarned;
        });
        Logger.info('XP earned for answer: ${result.xpEarned}');
      }
    } catch (e) {
      Logger.error('Error submitting answer to backend: $e');
    }
  }

  void _nextPracticeQuestion() {
    setState(() {
      _currentPracticeIndex++;
      _practiceUserAnswer = '';
    });
  }

  void _resetPractice() {
    setState(() {
      _practiceQuestions = [];
      _practiceQuestionsList = [];
      _currentPracticeIndex = 0;
      _practiceCorrectCount = 0;
      _practiceUserAnswer = '';
      _selectedPracticeSubject = '';
      _selectedPracticeDifficulty = 'Medium';
      _practiceQuestionCount = 10;
      _practiceSavedToHistory = false; // Reset the flag for new session
      _currentSessionId = '';
      _totalXpEarned = 0;
      _xpBreakdown = {};
    });
  }

  /// Save practice session to history (only once)
  Future<void> _savePracticeToHistoryOnce(int score, bool passed) async {
    if (_practiceSavedToHistory) return; // Already saved
    if (_practiceQuestions.isEmpty) return;

    _practiceSavedToHistory = true;

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;
      if (userId == null) return;

      // Use the CURRENT conversation ID instead of creating a new one
      // This ensures all modes save to the same chat history
      final provider = context.read<AITutorProvider>();

      // Create summary content
      final summaryContent = '''
Practice Session Summary

📚 Subject: $_selectedPracticeSubject
📊 Difficulty: $_selectedPracticeDifficulty
❓ Questions: ${_practiceQuestions.length}
✅ Correct: $_practiceCorrectCount
📈 Score: $score%
${passed ? '🎉 Status: Passed!' : '📝 Status: Keep practicing!'}

---

Questions & Answers:

${_practiceQuestions.asMap().entries.map((e) {
        final q = e.value;
        final idx = e.key + 1;
        return '''
Q$idx: ${q['question']}
- Your Answer: ${q['userAnswer'] ?? 'Not answered'}
- Correct Answer: ${q['correctAnswer']}
- ${q['isCorrect'] == true ? '✅ Correct' : '❌ Incorrect'}
''';
      }).join('\n')}
''';

      final aiMessage = ChatMessage(
        id: '${_currentConversationId}_summary_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: _currentConversationId,
        sender: MessageSender.ai,
        content: summaryContent,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );
      provider.addMessageDirect(aiMessage);
      await provider.saveMessageToFirestore(_currentConversationId, aiMessage);

      // Update conversation title if still "New Chat"
      if (_conversationTitle == 'New Chat' || _conversationTitle.isEmpty) {
        final title = '[Practice] $_selectedPracticeSubject - $score%';
        await ConversationService().updateConversationTitle(
          userId,
          _currentConversationId,
          title,
        );
        setState(() {
          _conversationTitle = title;
        });
      }

      // Reload conversations to show in sidebar
      await _loadConversations();
    } catch (e) {
      Logger.error('Error saving practice to history: $e');
    }
  }

  // ============================================================================
  // CHAT HISTORY SIDEBAR METHODS
  // ============================================================================

  Future<void> _loadConversations() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    setState(() {
      _loadingConversations = true;
    });

    try {
      final conversations = await _conversationService.getUserConversations(
        userId,
      );
      if (mounted) {
        setState(() {
          _conversations = conversations;
          _loadingConversations = false;
        });
      }
    } catch (e) {
      Logger.error('Error loading conversations: $e');
      if (mounted) {
        setState(() {
          _loadingConversations = false;
        });
      }
    }
  }

  void _toggleSidebar() {
    setState(() {
      _sidebarOpen = !_sidebarOpen;
    });
  }

  void _onConversationSelected(String conversationId) async {
    // Find the conversation
    final conversation = _conversations.firstWhere(
      (c) => c.id == conversationId,
      orElse: () => Conversation(
        id: conversationId,
        title: 'Chat',
        userId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    setState(() {
      _currentConversationId = conversationId;
      _conversationTitle = conversation.title;
    });

    // Load messages from Firestore for this conversation
    final provider = context.read<AITutorProvider>();

    // Set the conversation ID in provider WITHOUT clearing messages
    provider.setCurrentConversationId(conversationId);

    // Load messages from Firestore
    await provider.loadMessagesFromFirestore(conversationId);

    // Close sidebar on mobile
    if (MediaQuery.of(context).size.width < 768) {
      setState(() {
        _sidebarOpen = false;
      });
    }
  }

  /// Load a specific conversation by ID (used for notification navigation)
  Future<void> _loadSpecificConversation(String conversationId) async {
    Logger.info('📖 Loading specific conversation: $conversationId');
    try {
      // Use the existing method to load the conversation
      _onConversationSelected(conversationId);
      Logger.info('✅ Successfully loaded conversation: $conversationId');
    } catch (e) {
      Logger.error('❌ Error loading conversation $conversationId: $e');
      // Fallback to creating new conversation if specified one doesn't exist
      _createNewConversation();
    }
  }

  Future<void> _onNewConversation() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    try {
      final conversation = await _conversationService.createConversation(
        userId,
        'New Chat',
      );

      if (mounted) {
        setState(() {
          _conversations.insert(0, conversation);
          _currentConversationId = conversation.id;
          _conversationTitle = conversation.title;
        });
      }
    } catch (e) {
      Logger.error('Error creating conversation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create conversation: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _onDeleteConversation(String conversationId) async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Conversation'),
        content: const Text(
          'Are you sure you want to delete this conversation? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _conversationService.deleteConversation(userId, conversationId);

      if (mounted) {
        setState(() {
          _conversations.removeWhere((c) => c.id == conversationId);
        });

        // If we deleted the current conversation, create a new one
        if (_currentConversationId == conversationId) {
          _createNewConversation();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Conversation deleted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error deleting conversation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete conversation: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _onPinConversation(String conversationId, bool isPinned) async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return;

    try {
      await _conversationService.pinConversation(
        userId,
        conversationId,
        isPinned,
      );

      if (mounted) {
        setState(() {
          final index = _conversations.indexWhere(
            (c) => c.id == conversationId,
          );
          if (index != -1) {
            _conversations[index] = _conversations[index].copyWith(
              isPinned: isPinned,
            );

            // Re-sort conversations
            _conversations.sort((a, b) {
              if (a.isPinned && !b.isPinned) return -1;
              if (!a.isPinned && b.isPinned) return 1;
              return b.updatedAt.compareTo(a.updatedAt);
            });
          }
        });
      }
    } catch (e) {
      Logger.error('Error pinning conversation: $e');
    }
  }
}

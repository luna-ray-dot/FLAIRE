import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../config/environment_config.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';

class LiveVoiceChatScreen extends StatefulWidget {
  const LiveVoiceChatScreen({super.key});

  @override
  State<LiveVoiceChatScreen> createState() => _LiveVoiceChatScreenState();
}

class _LiveVoiceChatScreenState extends State<LiveVoiceChatScreen>
    with TickerProviderStateMixin {
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();

  late AnimationController _waveAnimationController;
  late Animation<double> _waveAnimation;
  late AnimationController _pulseAnimationController;
  late Animation<double> _pulseAnimation;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isProcessing = false;
  bool _isInitialized = false;
  bool _continuousMode = true;
  bool _isPaused = false;
  bool _showWelcomeTutorial = false;

  String _currentTranscript = '';
  String _lastAIResponse = '';
  List<Map<String, String>> _conversationHistory = [];
  String _conversationId = '';
  String _conversationTitle = '';

  Timer? _silenceTimer;

  // Sound level for visualization
  double _currentSoundLevel = 0.0;

  // Network retry
  int _retryCount = 0;
  final int _maxRetries = 3;
  bool _isOffline = false;

  // Voice control settings
  double _volume = 0.8;
  double _speechRate = 0.5;

  // Voice commands
  final List<String> _stopCommands = [
    'stop',
    'stop listening',
    'stop chat',
    'end chat'
  ];
  final List<String> _pauseCommands = ['pause', 'pause chat', 'hold on'];
  final List<String> _continueCommands = [
    'continue',
    'resume',
    'keep going',
    'go ahead'
  ];
  final List<String> _clearCommands = [
    'clear chat',
    'clear conversation',
    'start over',
    'new conversation'
  ];

  @override
  void initState() {
    super.initState();
    _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    _initializeAnimations();
    _initializeServices();
    _checkFirstTimeUser();
    _setupNetworkListener();
    _loadConversation();
  }

  @override
  void dispose() {
    _waveAnimationController.dispose();
    _pulseAnimationController.dispose();
    _speechToText.stop();
    _flutterTts.stop();
    _audioPlayer.dispose();
    _silenceTimer?.cancel();
    super.dispose();
  }

  void _initializeAnimations() {
    // Wave animation for listening state
    _waveAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _waveAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _waveAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Pulse animation for speaking state
    _pulseAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(
        parent: _pulseAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  Future<void> _initializeServices() async {
    try {
      // Initialize Speech-to-Text
      final sttAvailable = await _speechToText.initialize(
        onError: (error) {
          Logger.error('Speech recognition error: $error');
          _showError('Speech recognition error: ${error.errorMsg}');
        },
        onStatus: (status) {
          Logger.info('Speech recognition status: $status');
          if (status == 'done' && _continuousMode && !_isProcessing) {
            _processSpeech();
          }
        },
      );

      if (!sttAvailable) {
        throw Exception('Speech recognition not available on this device');
      }

      // Initialize Text-to-Speech
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(_speechRate);
      await _flutterTts.setVoice(
          {'name': EnvironmentConfig.liveChatVoiceType, 'locale': 'en-US'});
      await _flutterTts.setPitch(1.0);
      await _flutterTts.setVolume(_volume);

      // Set up TTS completion callback
      _flutterTts.setCompletionHandler(() {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
          });
          _pulseAnimationController.stop();
          _pulseAnimationController.reset();

          // Auto-start listening if continuous mode is enabled
          if (_continuousMode && EnvironmentConfig.liveChatAutoListen) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted && _continuousMode) {
                _startListening();
              }
            });
          }
        }
      });

      setState(() {
        _isInitialized = true;
      });

      // Check if first time and show tutorial
      if (_showWelcomeTutorial) {
        _showWelcomeTutorialDialog();
      } else {
        // Show welcome message
        _speakAIResponse(
          "Hi! I'm your AI tutor. I'm ready to help you learn. What would you like to study today?",
          isWelcome: true,
        );
      }
    } catch (e) {
      Logger.error('Error initializing live chat: $e');
      _showError('Failed to initialize: ${e.toString()}');
    }
  }

  Future<void> _checkFirstTimeUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeenTutorial =
          prefs.getBool('voice_chat_tutorial_seen') ?? false;
      setState(() {
        _showWelcomeTutorial = !hasSeenTutorial;
      });
    } catch (e) {
      Logger.error('Error checking first time user: $e');
    }
  }

  void _setupNetworkListener() {
    Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
      final isConnected = result != ConnectivityResult.none;
      setState(() {
        _isOffline = !isConnected;
      });

      if (isConnected && _isOffline) {
        _showSuccess('Back online! Reconnected to internet.');
      } else if (!isConnected) {
        _showError('No internet connection. Please check your network.');
      }
    });
  }

  Future<void> _loadConversation() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('voice_conversations')
          .doc(_conversationId)
          .get();

      if (snapshot.exists) {
        final data = snapshot.data()!;
        setState(() {
          _conversationTitle = data['title'] ?? 'Voice Chat';
          final messages = data['messages'] as List<dynamic>?;
          if (messages != null) {
            _conversationHistory = messages
                .map((m) => Map<String, String>.from(m as Map))
                .toList();
          }
        });
      }
    } catch (e) {
      Logger.error('Error loading conversation: $e');
    }
  }

  Future<void> _saveConversation() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('voice_conversations')
          .doc(_conversationId)
          .set({
        'title': _conversationTitle.isEmpty ? 'Voice Chat' : _conversationTitle,
        'messages': _conversationHistory,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      Logger.error('Error saving conversation: $e');
    }
  }

  void _showWelcomeTutorialDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.mic, color: context.onPrimaryColor, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Welcome to Voice Chat!',
                style: TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Control everything with your voice:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 16),
              _buildTutorialItem(
                  '🗣️', 'Say "pause"', 'Pause the conversation'),
              _buildTutorialItem(
                  '🗣️', 'Say "continue"', 'Resume conversation'),
              _buildTutorialItem('🗣️', 'Say "stop"', 'End voice chat'),
              _buildTutorialItem(
                  '🗣️', 'Say "clear chat"', 'Start new conversation'),
              const SizedBox(height: 16),
              const Text(
                'Or use the menu (⋮) for settings:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              _buildTutorialItem(
                  '⚙️', 'Voice Settings', 'Adjust volume & speed'),
              _buildTutorialItem('📤', 'Export Chat', 'Share conversation'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.tips_and_updates, color: AppTheme.primaryColor),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tap screen while AI speaks to interrupt!',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('voice_chat_tutorial_seen', true);
              setState(() {
                _showWelcomeTutorial = false;
              });
              Navigator.pop(context);
              _speakAIResponse(
                "Great! Now just start speaking, and I'll help you learn. What topic interests you?",
                isWelcome: true,
              );
            },
            child: const Text('Got it! Let\'s start'),
          ),
        ],
      ),
    );
  }

  Widget _buildTutorialItem(String emoji, String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startListening() async {
    if (!_isInitialized || _isListening || _isSpeaking) return;

    try {
      setState(() {
        _isListening = true;
        _currentTranscript = '';
      });

      _waveAnimationController.repeat(reverse: true);

      await _speechToText.listen(
        onResult: (result) {
          setState(() {
            _currentTranscript = result.recognizedWords;
          });

          // Reset silence timer on new speech
          _silenceTimer?.cancel();
          _silenceTimer = Timer(const Duration(seconds: 2), () {
            if (_isListening && _currentTranscript.isNotEmpty) {
              _processSpeech();
            }
          });
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 2),
        onSoundLevelChange: (level) {
          // Update sound level for visualization
          if (mounted) {
            setState(() {
              _currentSoundLevel = level.clamp(0.0, 1.0);
            });
          }
        },
      );
    } catch (e) {
      Logger.error('Error starting listening: $e');
      _showError('Error: ${e.toString()}');
      setState(() {
        _isListening = false;
      });
      _waveAnimationController.stop();
    }
  }

  Future<void> _stopListening() async {
    _silenceTimer?.cancel();
    await _speechToText.stop();
    setState(() {
      _isListening = false;
    });
    _waveAnimationController.stop();
    _waveAnimationController.reset();
  }

  Future<void> _processSpeech() async {
    if (_currentTranscript.trim().isEmpty) {
      _startListening(); // Restart listening
      return;
    }

    final userMessage = _currentTranscript.trim();

    // Check for voice commands
    final lowerMessage = userMessage.toLowerCase();

    if (_stopCommands.any((cmd) => lowerMessage.contains(cmd))) {
      await _stopListening();
      setState(() {
        _continuousMode = false;
        _isPaused = false;
      });
      _speakAIResponse(
          "Voice chat stopped. Tap the microphone to start again.");
      return;
    }

    if (_pauseCommands.any((cmd) => lowerMessage.contains(cmd))) {
      await _stopListening();
      setState(() {
        _isPaused = true;
      });
      _speakAIResponse("Chat paused. Say 'continue' when you're ready.");
      return;
    }

    if (_continueCommands.any((cmd) => lowerMessage.contains(cmd))) {
      if (_isPaused) {
        setState(() {
          _isPaused = false;
        });
        _speakAIResponse("Let's continue! What would you like to know?");
        return;
      }
    }

    if (_clearCommands.any((cmd) => lowerMessage.contains(cmd))) {
      _clearConversation();
      _speakAIResponse(
          "Starting a new conversation. What would you like to learn?");
      return;
    }

    await _stopListening();

    setState(() {
      _isProcessing = true;
      _conversationHistory.add({
        'role': 'user',
        'content': userMessage,
      });
    });

    try {
      // Check network status first
      if (_isOffline) {
        _showError(
            'No internet connection. Please check your network and try again.');
        setState(() {
          _isProcessing = false;
        });
        return;
      }

      // Get AI response with retry logic
      final aiProvider = Provider.of<AITutorProvider>(context, listen: false);

      // Build conversation context
      final messages = [
        {
          'role': 'system',
          'content': EnvironmentConfig.aiTutorSystemPrompt +
              ' You are in a voice conversation, so keep responses concise and natural for speaking. Aim for 2-3 sentences per response unless asked for detailed explanations.',
        },
        // Include recent conversation history
        ..._conversationHistory
            .take(EnvironmentConfig.aiMaxContextMessages)
            .toList(),
      ];

      String? response;
      _retryCount = 0;

      // Retry logic
      while (_retryCount <= _maxRetries) {
        try {
          response = await aiProvider.chatGPTService.sendChatMessage(
            messages: messages,
            model: EnvironmentConfig.aiTutorDefaultModel,
            temperature: EnvironmentConfig.aiTutorTemperature,
            maxTokens: 500, // Increased for better responses
          );
          break; // Success, exit retry loop
        } catch (e) {
          _retryCount++;
          if (_retryCount > _maxRetries) {
            throw Exception(
                'Failed after $_maxRetries attempts: ${e.toString()}');
          }
          Logger.warning('Retry attempt $_retryCount of $_maxRetries');
          await Future.delayed(
              Duration(seconds: _retryCount)); // Exponential backoff
        }
      }

      if (response != null) {
        setState(() {
          _conversationHistory.add({
            'role': 'assistant',
            'content': response!,
          });
          _lastAIResponse = response;
        });

        // Save conversation to Firestore
        await _saveConversation();

        // Speak the AI response
        await _speakAIResponse(response);
      }
    } catch (e) {
      Logger.error('Error processing speech: $e');

      final errorMessage = e.toString().toLowerCase();
      if (errorMessage.contains('network') ||
          errorMessage.contains('connection')) {
        _showError('Network error. Please check your internet connection.');
      } else if (errorMessage.contains('rate limit')) {
        _showError('Too many requests. Please wait a moment and try again.');
      } else {
        _showError('Sorry, I had trouble processing that. Please try again.');
      }

      if (_continuousMode) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _startListening();
        });
      }
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _speakAIResponse(String text, {bool isWelcome = false}) async {
    if (text.isEmpty) return;

    setState(() {
      _isSpeaking = true;
      if (!isWelcome) {
        _lastAIResponse = text;
      }
    });

    _pulseAnimationController.repeat(reverse: true);

    try {
      await _flutterTts.speak(text);
    } catch (e) {
      Logger.error('Error speaking: $e');
      setState(() {
        _isSpeaking = false;
      });
      _pulseAnimationController.stop();

      if (_continuousMode) {
        _startListening();
      }
    }
  }

  // Interrupt AI speaking - called when user taps screen or says stop
  Future<void> _interruptAI() async {
    if (!_isSpeaking) return;

    await _flutterTts.stop();
    setState(() {
      _isSpeaking = false;
    });
    _pulseAnimationController.stop();
    _pulseAnimationController.reset();

    // Provide haptic feedback
    HapticFeedback.mediumImpact();

    // Show visual confirmation
    _showSuccess('AI interrupted. Say something or wait to continue.');

    // Resume listening after a brief delay
    if (_continuousMode) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_isListening) {
          _startListening();
        }
      });
    }
  }

  void _toggleContinuousMode() {
    setState(() {
      _continuousMode = !_continuousMode;
    });

    if (_continuousMode && !_isListening && !_isSpeaking) {
      _startListening();
    } else if (!_continuousMode && _isListening) {
      _stopListening();
    }
  }

  void _clearConversation() {
    setState(() {
      _conversationHistory.clear();
      _currentTranscript = '';
      _lastAIResponse = '';
      // Generate new conversation ID for fresh start
      _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    });

    // Save the clear state
    _saveConversation();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Conversation cleared'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: context.overlayIconColor),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: context.successColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _exportConversation() async {
    if (_conversationHistory.isEmpty) {
      _showError('No conversation to export');
      return;
    }

    try {
      final buffer = StringBuffer();
      buffer.writeln('🎤 FLAIRE Live Voice Chat Export');
      buffer.writeln('═══════════════════════════════');
      buffer.writeln('📅 Date: ${DateTime.now().toString().split('.')[0]}');
      buffer.writeln('💬 Messages: ${_conversationHistory.length}');
      buffer.writeln('═══════════════════════════════\n');

      for (int i = 0; i < _conversationHistory.length; i++) {
        final msg = _conversationHistory[i];
        final role = msg['role'] == 'user' ? '👤 You' : '🤖 AI Tutor';
        final content = msg['content'] ?? '';

        buffer.writeln('$role:');
        buffer.writeln(content);
        buffer.writeln();
      }

      buffer.writeln('═══════════════════════════════');
      buffer.writeln('🎓 Powered by FLAIRE - Your AI Learning Companion');

      // Create temporary file
      final dir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/voice_chat_$timestamp.txt');
      await file.writeAsString(buffer.toString());

      // Share the file
      final result = await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'FLAIRE Voice Chat Export',
        text: 'Check out my AI voice conversation! 🎤',
      );

      // Clean up temp file after a delay
      Future.delayed(const Duration(seconds: 5), () {
        file.delete().catchError((e) {
          Logger.error('Error deleting temp file: $e');
          return file; // Return the file to satisfy the type requirement
        });
      });

      if (result.status == ShareResultStatus.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: context.overlayIconColor),
                  const SizedBox(width: 12),
                  const Text('Conversation exported successfully!'),
                ],
              ),
              backgroundColor: context.successColor,
            ),
          );
        }
      }
    } catch (e) {
      Logger.error('Error exporting conversation: $e');
      _showError('Failed to export conversation');
    }
  }

  void _showVolumeControl() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.volume_up, color: AppTheme.primaryColor),
            SizedBox(width: 12),
            Text('Voice Settings'),
          ],
        ),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Volume Control
              const Text('Volume',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                children: [
                  const Icon(Icons.volume_down, size: 20),
                  Expanded(
                    child: Slider(
                      value: _volume,
                      min: 0.0,
                      max: 1.0,
                      divisions: 10,
                      label: '${(_volume * 100).round()}%',
                      onChanged: (value) {
                        setState(() => _volume = value);
                        this.setState(() {});
                        _flutterTts.setVolume(value);
                      },
                    ),
                  ),
                  const Icon(Icons.volume_up, size: 20),
                ],
              ),
              const SizedBox(height: 20),
              // Speech Rate Control
              const Text('Speech Rate',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                children: [
                  const Icon(Icons.slow_motion_video, size: 20),
                  Expanded(
                    child: Slider(
                      value: _speechRate,
                      min: 0.1,
                      max: 1.0,
                      divisions: 9,
                      label: '${(_speechRate * 100).round()}%',
                      onChanged: (value) {
                        setState(() => _speechRate = value);
                        this.setState(() {});
                        _flutterTts.setSpeechRate(value);
                      },
                    ),
                  ),
                  const Icon(Icons.fast_forward, size: 20),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error, color: context.overlayIconColor),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: context.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),

              // Main Content
              Expanded(
                child: _buildMainContent(),
              ),

              // Controls
              _buildControls(),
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
        border: Border(
          bottom: BorderSide(
            color: context.overlayIconColor.withValues(alpha: 0.2),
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
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.mic, color: context.onPrimaryColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Live Voice Chat',
                      style: ResponsiveTypography.title2(context).copyWith(
                        color: context.overlayTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_isOffline) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: context.errorColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_off,
                                color: context.overlayIconColor, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              'Offline',
                              style: TextStyle(
                                color: context.overlayTextColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  _isListening
                      ? '🎤 Listening...'
                      : _isSpeaking
                          ? '🔊 Speaking...'
                          : _isProcessing
                              ? '🤔 Thinking...'
                              : _isOffline
                                  ? '📡 No Connection'
                                  : '✨ Ready',
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: context.overlayTextColor.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton(
            icon: Icon(Icons.more_vert, color: context.overlayIconColor),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'mode',
                child: Row(
                  children: [
                    Icon(
                      _continuousMode ? Icons.pause : Icons.play_arrow,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(_continuousMode ? 'Pause Mode' : 'Continuous Mode'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'volume',
                child: Row(
                  children: [
                    Icon(Icons.tune, size: 20),
                    SizedBox(width: 12),
                    Text('Voice Settings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.share, size: 20),
                    SizedBox(width: 12),
                    Text('Export Chat'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 20),
                    SizedBox(width: 12),
                    Text('Clear History'),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'mode') {
                _toggleContinuousMode();
              } else if (value == 'volume') {
                _showVolumeControl();
              } else if (value == 'export') {
                _exportConversation();
              } else if (value == 'clear') {
                _clearConversation();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated Wave Visualization
              _buildWaveVisualization(),

              const SizedBox(height: 40),

              // Current Transcript
              if (_currentTranscript.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.overlayIconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: context.overlayIconColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person,
                              color: context.overlayIconColor, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'You said:',
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: context.overlayTextColor
                                  .withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _currentTranscript,
                        style: ResponsiveTypography.body1(context).copyWith(
                          color: context.overlayTextColor,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Last AI Response - Enhanced Visibility
              if (_lastAIResponse.isNotEmpty) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.primaryColor.withValues(alpha: 0.4),
                        AppTheme.accentColor.withValues(alpha: 0.4),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: context.overlayIconColor.withValues(alpha: 0.5),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.auto_awesome,
                                color: context.onPrimaryColor, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Tutor Response',
                                  style: ResponsiveTypography.caption1(context)
                                      .copyWith(
                                    color: context.overlayTextColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                if (_isSpeaking)
                                  Text(
                                    '🔊 Speaking now...',
                                    style:
                                        ResponsiveTypography.caption2(context)
                                            .copyWith(
                                      color: context.overlayTextColor
                                          .withValues(alpha: 0.8),
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _lastAIResponse,
                        style: ResponsiveTypography.body1(context).copyWith(
                          color: context.overlayTextColor,
                          height: 1.6,
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              offset: const Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaveVisualization() {
    return GestureDetector(
      onTap: () {
        // Tap to interrupt AI speaking
        if (_isSpeaking) {
          _interruptAI();
        }
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_waveAnimation, _pulseAnimation]),
        builder: (context, child) {
          // Calculate dynamic size based on sound level
          final soundLevelMultiplier =
              _isListening ? (1.0 + _currentSoundLevel * 0.3) : 1.0;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Outer rings with sound-level responsiveness
              for (int i = 3; i > 0; i--)
                Container(
                  width: (200.0 + (i * 40.0)) * soundLevelMultiplier,
                  height: (200.0 + (i * 40.0)) * soundLevelMultiplier,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.overlayIconColor.withValues(
                        alpha: _isListening
                            ? (0.1 +
                                    _waveAnimation.value * 0.2 +
                                    _currentSoundLevel * 0.3) /
                                i
                            : _isSpeaking
                                ? (0.1 + _pulseAnimation.value * 0.15) / i
                                : 0.05,
                      ),
                      width: _isListening ? 2 + (_currentSoundLevel * 2) : 2,
                    ),
                  ),
                ),

              // Center circle
              Container(
                width: 200 * soundLevelMultiplier,
                height: 200 * soundLevelMultiplier,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _isListening
                          ? AppTheme.primaryColor
                              .withValues(alpha: 0.6 + _currentSoundLevel * 0.4)
                          : _isSpeaking
                              ? AppTheme.accentColor
                              : context.overlayIconColor.withValues(alpha: 0.3),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening || _isSpeaking)
                          ? AppTheme.primaryColor.withValues(
                              alpha: 0.5 +
                                  (_isListening ? _currentSoundLevel * 0.3 : 0))
                          : Colors.transparent,
                      blurRadius:
                          30 + (_isListening ? _currentSoundLevel * 20 : 0),
                      spreadRadius:
                          10 + (_isListening ? _currentSoundLevel * 10 : 0),
                    ),
                  ],
                ),
                child: Transform.scale(
                  scale:
                      _isListening || _isSpeaking ? _pulseAnimation.value : 1.0,
                  child: Icon(
                    _isListening
                        ? Icons.mic
                        : _isSpeaking
                            ? Icons.volume_up
                            : _isProcessing
                                ? Icons.psychology
                                : Icons.mic_none,
                    size: 80,
                    color: context.overlayIconColor,
                  ),
                ),
              ),

              // Tap hint when AI is speaking
              if (_isSpeaking)
                Positioned(
                  bottom: -60,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.touch_app,
                            color:
                                context.overlayIconColor.withValues(alpha: 0.8),
                            size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Tap to interrupt',
                          style: TextStyle(
                            color:
                                context.overlayTextColor.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: context.overlayIconColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Manual Listen Button
          if (!_continuousMode)
            FloatingActionButton(
              heroTag: 'listen',
              onPressed: _isListening ? _stopListening : _startListening,
              backgroundColor:
                  _isListening ? context.errorColor : AppTheme.primaryColor,
              child: Icon(
                _isListening ? Icons.stop : Icons.mic,
                color: context.onPrimaryColor,
              ),
            ),

          // Status Indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: context.overlayIconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _continuousMode ? Colors.green : Colors.orange,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _continuousMode ? 'Auto Mode' : 'Manual Mode',
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: context.overlayTextColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Conversation Count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.overlayIconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: context.overlayIconColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chat, color: context.overlayIconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  '${_conversationHistory.length ~/ 2}',
                  style: ResponsiveTypography.body1(context).copyWith(
                    color: context.overlayTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

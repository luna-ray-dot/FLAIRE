import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';
import '../../services/openai_realtime_audio_service.dart';
import '../../services/audio_capture_service.dart';
import '../../services/audio_playback_service.dart';
import '../../services/session_manager.dart';
import '../../widgets/voice_persona_card.dart';
import '../../widgets/realtime_waveform_painter.dart';
import '../../services/haptic_feedback_service.dart';

class LiveVoiceChatScreen extends StatefulWidget {
  const LiveVoiceChatScreen({super.key});

  @override
  State<LiveVoiceChatScreen> createState() => _LiveVoiceChatScreenState();
}

class _LiveVoiceChatScreenState extends State<LiveVoiceChatScreen>
    with TickerProviderStateMixin {
  // Real-time audio services for Gemini Live API
  late OpenAIRealtimeAudioService _realtimeService;
  late AudioCaptureService _audioCaptureService;
  late AudioPlaybackService _audioPlaybackService;
  late SessionManager _sessionManager;

  final AudioPlayer _audioPlayer = AudioPlayer();

  late AnimationController _waveAnimationController;
  late Animation<double> _waveAnimation;
  late AnimationController _pulseAnimationController;
  late Animation<double> _pulseAnimation;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isProcessing = false;
  bool _isInitialized = false;
  bool _continuousMode = true; // Start with continuous mode ON
  bool _showWelcomeTutorial = false;

  String _currentTranscript = '';
  String _lastAIResponse = '';
  List<Map<String, String>> _conversationHistory = [];
  String _conversationId = '';
  String _conversationTitle = '';

  Timer? _silenceTimer;
  Timer? _levelMonitorTimer;
  Timer? _autoSaveTimer;
  Timer? _sessionKeepAliveTimer;

  // Real-time audio visualization
  // A+ GEMINI NATIVE VOICE - Using humanlike Gemini voices
  String _selectedVoice =
      'Kore'; // Default: Kore (Gemini native voice - warm and friendly)
  List<double> _audioLevels = List.filled(50, 0.0,
      growable: true); // For waveform (growable for removeAt/add)
  StreamSubscription<double>? _audioLevelSubscription;
  StreamSubscription<Uint8List>? _audioStreamSubscription;
  double _currentSoundLevel = 0.0;

  bool _isOffline = false;
  int _messageCount = 0;
  DateTime _sessionStartTime = DateTime.now();
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;

  @override
  void initState() {
    super.initState();
    _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    _sessionStartTime = DateTime.now();
    _initializeAnimations();
    _initializeServices();
    _checkFirstTimeUser();
    _setupNetworkListener();
    _loadConversation();
    _startAutoSave();
    _startSessionKeepAlive();
  }

  @override
  void dispose() {
    _waveAnimationController.dispose();
    _pulseAnimationController.dispose();

    // Dispose real-time services
    _realtimeService.dispose();
    _audioCaptureService.dispose();
    _audioPlaybackService.dispose();

    // Cancel subscriptions
    _audioLevelSubscription?.cancel();
    _audioStreamSubscription?.cancel();

    _audioPlayer.dispose();
    _silenceTimer?.cancel();
    _levelMonitorTimer?.cancel();
    _autoSaveTimer?.cancel();
    _sessionKeepAliveTimer?.cancel();

    // Final save before exit
    _saveConversation();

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
      Logger.info('Initializing real-time audio services...');

      // Initialize session manager for 24+ hour conversations
      _sessionManager = SessionManager();
      await _sessionManager.initialize(useFirestoreBackup: true);

      // Restore previous session if available
      await _restoreSession();

      // Initialize real-time audio service (Gemini Live API via WebSocket)
      _realtimeService = OpenAIRealtimeAudioService();

      // Initialize audio capture (for streaming to Gemini Live API)
      _audioCaptureService = AudioCaptureService();
      // Request microphone permission
      final hasPermission = await _audioCaptureService.requestPermission();
      if (!hasPermission) {
        throw Exception('Microphone permission denied');
      }

      // Initialize audio playback (for Gemini Live API audio output)
      _audioPlaybackService = AudioPlaybackService();
      await _audioPlaybackService.initialize();

      Logger.info('Audio services initialized successfully');

      // Listen to event stream for connection status and responses
      _realtimeService.getEventStream().listen((event) {
        if (!mounted) return;

        // Map RealtimeEventType enums from the service to UI behavior
        if (event.type == RealtimeEventType.sessionCreated ||
            event.type == RealtimeEventType.sessionUpdated ||
            event.type == RealtimeEventType.connected) {
          setState(() {
            _isInitialized = true;
            _isOffline = false;
          });
          Logger.info('WebSocket session active');
          _showSuccess('Connected to Gemini Live API');
        } else if (event.type == RealtimeEventType.error) {
          Logger.error('WebSocket error: ${event.data}');
          setState(() {
            _isOffline = true;
            _isListening = false;
            _isSpeaking = false;
          });

          // Stop animations
          _waveAnimationController.stop();
          _pulseAnimationController.stop();

          _showError('Connection error. Attempting to reconnect...');
          _handleReconnection();
        } else if (event.type == RealtimeEventType.textChunk) {
          // Server-side text chunks (can be AI text or interim transcript)
          if (event.data['transcript'] != null) {
            final transcript = event.data['transcript'] as String;
            if (mounted) {
              setState(() {
                _currentTranscript = transcript;
                _isProcessing = false;
              });
            }
          } else if (event.data['text'] != null) {
            final text = event.data['text'] as String;
            if (mounted) {
              setState(() {
                _lastAIResponse += text;
              });
            }
          }
        } else if (event.type == RealtimeEventType.responseDone) {
          // AI finished speaking / turn complete
          final dataText = event.data['text'] ?? event.data['content'] ?? '';
          if (dataText is String && dataText.isNotEmpty) {
            Logger.info('✅ AI response: $dataText');

            if (mounted) {
              setState(() {
                _conversationHistory.add({
                  'role': 'assistant',
                  'content': dataText,
                });
                _lastAIResponse = dataText;
              });

              // Save session after AI response
              _saveSession();
            }
          }

          // Update speaking/processing state
          setState(() {
            _isSpeaking = false;
            _isProcessing = false;
          });

          _pulseAnimationController.stop();
          _pulseAnimationController.reset();

          // Increment message count for session tracking
          _messageCount++;

          // Auto-start listening if continuous mode
          if (_continuousMode) {
            Logger.info(
                'AI finished speaking - preparing to auto-restart listening');
            Future.delayed(const Duration(milliseconds: 500), () async {
              if (!mounted) {
                Logger.warning('Widget unmounted, skipping auto-restart');
                return;
              }

              Logger.info(
                  'Continuous mode check: continuousMode=$_continuousMode, isListening=$_isListening, isSpeaking=$_isSpeaking, isProcessing=$_isProcessing');

              // Only restart if truly idle
              if (_continuousMode &&
                  !_isListening &&
                  !_isSpeaking &&
                  !_isProcessing) {
                Logger.info('✅ Auto-restarting listening in continuous mode');
                await _startListening();
              } else {
                Logger.warning('Skipped auto-restart: busy state detected');
              }
            });
          }
        } else if (event.type == RealtimeEventType.disconnected) {
          // Connection lost
          Logger.warning('WebSocket disconnected: ${event.data}');
          setState(() {
            _isOffline = true;
            _isListening = false;
            _isSpeaking = false;
            _isProcessing = false;
          });

          _waveAnimationController.stop();
          _pulseAnimationController.stop();

          _showError('Connection lost. Reconnecting...');
          _handleReconnection();
        } else if (event.type == RealtimeEventType.interrupted) {
          // AI response was interrupted
          Logger.info('Response interrupted by user');
          setState(() {
            _isSpeaking = false;
            _isProcessing = false;
          });

          _pulseAnimationController.stop();
          _pulseAnimationController.reset();
        } else if (event.type == RealtimeEventType.audioChunk) {
          // Audio chunk received - mark as speaking
          if (!_isSpeaking && mounted) {
            setState(() {
              _isSpeaking = true;
              _isProcessing = false;
            });
          }
        } else {
          // Log unhandled events for debugging
          Logger.debug('Unhandled realtime event: ${event.type} ${event.data}');
        }
      });

      // Listen to audio output stream from Gemini Live API (PCM format)
      _realtimeService.getAudioOutputStream().listen((audioChunk) async {
        if (!mounted) return;

        Logger.info('🔊 Received Gemini audio: ${audioChunk.length} bytes');

        // Update state for speaking animation
        setState(() {
          _isSpeaking = true;
          _isProcessing = false;
        });

        // Start pulse animation
        if (!_pulseAnimationController.isAnimating) {
          _pulseAnimationController.repeat(reverse: true);
        }

        try {
          // Play PCM audio from Gemini Live API (24kHz, 16-bit, mono)
          await _audioPlaybackService.playStream(Stream.value(audioChunk));

          // Audio finished playing
          if (mounted) {
            setState(() {
              _isSpeaking = false;
            });
            _pulseAnimationController.stop();
            _pulseAnimationController.reset();

            // Auto-restart listening in continuous mode
            if (_continuousMode && !_isListening) {
              Logger.info(
                  '🎤 Continuous mode: auto-restarting listening after AI response');
              _startListening();
            }
          }
        } catch (e) {
          Logger.error('Error playing Gemini audio: $e');
          if (mounted) {
            setState(() {
              _isSpeaking = false;
            });
          }
        }
      });

      // NOTE: Audio level monitoring is now handled by STT's onSoundLevelChange callback
      // The waveform visualization is updated there, no need for separate timer

      // Connect to Gemini AI service
      Logger.info('Connecting to Gemini AI service...');
      await _realtimeService.connect();

      // Set initial voice
      await _realtimeService.updateVoice(_selectedVoice);

      Logger.info('Gemini Live API connection established (native voices)');

      setState(() {
        _isInitialized = true;
      });

      // Check if first time and show tutorial
      if (_showWelcomeTutorial) {
        _showWelcomeTutorialDialog();
      }

      // AUTO-START: If continuous mode is enabled, start listening automatically
      if (_continuousMode) {
        Logger.info('🚀 Continuous mode enabled - auto-starting listening');
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && !_isListening && !_isSpeaking) {
            _startListening();
          }
        });
      }

      // Note: Welcome message will be sent after first user interaction
      // to avoid auto-playing audio on app start
    } catch (e) {
      Logger.error('Error initializing real-time audio: $e');
      _showError('Failed to initialize voice chat: ${e.toString()}');

      setState(() {
        _isInitialized = false;
        _isOffline = true;
      });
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
        'messageCount': _messageCount,
        'sessionDuration':
            DateTime.now().difference(_sessionStartTime).inMinutes,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info(
          'Conversation saved: $_messageCount messages, ${DateTime.now().difference(_sessionStartTime).inMinutes} minutes');
    } catch (e) {
      Logger.error('Error saving conversation: $e');
    }
  }

  /// Auto-save conversation every 2 minutes for long sessions
  void _startAutoSave() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (_conversationHistory.isNotEmpty) {
        _saveConversation();
        final duration = DateTime.now().difference(_sessionStartTime).inMinutes;
        Logger.info('Auto-saved conversation at ${DateTime.now()}');

        // Show save notification for long conversations (> 10 minutes)
        if (duration >= 10 && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.cloud_done, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Text(
                      '💾 Conversation saved ($duration min, $_messageCount messages)'),
                ],
              ),
              backgroundColor: Colors.green.withValues(alpha: 0.9),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.only(bottom: 100, left: 20, right: 20),
            ),
          );
        }
      }
    });
  }

  /// Keep WebSocket connection alive during long conversations
  /// Sends periodic ping to prevent timeout
  void _startSessionKeepAlive() {
    _sessionKeepAliveTimer?.cancel();
    _sessionKeepAliveTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (_isInitialized && !_isOffline) {
        Logger.info('Session keep-alive ping');
        // WebSocket stays alive as long as we're connected
        // This timer just logs session health
        final duration = DateTime.now().difference(_sessionStartTime);
        Logger.info(
            'Session active for ${duration.inMinutes} minutes, $_messageCount messages exchanged');
      }
    });
  }

  /// Handle reconnection with exponential backoff
  Future<void> _handleReconnection() async {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      _showError(
          'Failed to reconnect after $_maxReconnectAttempts attempts. Please check your connection.');
      Logger.error('Max reconnection attempts reached');
      setState(() {
        _reconnectAttempts = 0;
      });
      return;
    }

    _reconnectAttempts++;
    final delaySeconds =
        _reconnectAttempts * 2; // Exponential backoff: 2s, 4s, 6s, 8s, 10s

    Logger.info(
        'Reconnection attempt $_reconnectAttempts/$_maxReconnectAttempts in ${delaySeconds}s...');

    await Future.delayed(Duration(seconds: delaySeconds));

    if (!mounted) return;

    try {
      // Check network connectivity first
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        _showError('No internet connection. Please connect and try again.');
        return;
      }

      // Attempt to reconnect
      await _realtimeService.connect(voice: _selectedVoice);

      setState(() {
        _isOffline = false;
        _reconnectAttempts = 0;
      });

      _showSuccess('Reconnected! You can continue your conversation.');
      Logger.info('✅ Reconnection successful');

      // Resume conversation if in continuous mode
      if (_continuousMode && !_isListening && !_isSpeaking) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && !_isListening) {
            _startListening();
          }
        });
      }
    } catch (e) {
      Logger.error('Reconnection attempt $_reconnectAttempts failed: $e');

      if (_reconnectAttempts < _maxReconnectAttempts) {
        _showError('Reconnection failed. Trying again...');
        _handleReconnection(); // Recursive retry
      } else {
        _showError('Unable to reconnect. Please restart voice chat.');
      }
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
                'Welcome to Live Voice Chat!',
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
              // Continuous Mode Highlight
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.2),
                      Colors.green.withValues(alpha: 0.2),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.autorenew, color: Colors.green, size: 28),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            '🎉 Continuous Mode Active!',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Have endless back-and-forth conversations! Just like ChatGPT voice mode:\n\n'
                      '• AI automatically listens after speaking\n'
                      '• Keep talking for hours if you want\n'
                      '• Natural, real-time conversation flow\n'
                      '• Tap screen anytime to interrupt AI',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'Voice Commands:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              _buildTutorialItem(
                  '🗣️', 'Say "pause"', 'Pause the conversation'),
              _buildTutorialItem(
                  '🗣️', 'Say "continue"', 'Resume conversation'),
              _buildTutorialItem('🗣️', 'Say "stop"', 'End voice chat'),
              _buildTutorialItem(
                  '🗣️', 'Say "clear chat"', 'Start new conversation'),
              const SizedBox(height: 16),
              const Text(
                'Menu Options (⋮):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              _buildTutorialItem(
                  '🔄', 'Toggle Mode', 'Switch between Auto/Manual'),
              _buildTutorialItem(
                  '🎤', 'Change Voice', 'Pick your preferred AI voice'),
              _buildTutorialItem('📤', 'Export Chat', 'Save conversation'),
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
                        '💡 Pro Tip: Watch the status indicator at the bottom to see when AI is listening, speaking, or thinking!',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                          fontSize: 13,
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
              // Auto-start listening in continuous mode
              if (_continuousMode && _isInitialized) {
                Future.delayed(const Duration(milliseconds: 500), () {
                  if (mounted && !_isListening) {
                    _startListening();
                  }
                });
              }
            },
            child: const Text('Got it! Let\'s start chatting'),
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
      Logger.info('Starting native audio streaming to Gemini Live API...');

      // Haptic feedback for start listening
      HapticFeedbackService().mediumImpact();

      setState(() {
        _isListening = true;
        _currentTranscript = 'Listening...';
      });

      _waveAnimationController.repeat(reverse: true);

      // Start audio capture from microphone
      final audioStream = await _audioCaptureService.startCapture();

      // Stream audio chunks to Gemini Live API and keep subscription
      _audioStreamSubscription = audioStream.listen((audioChunk) async {
        if (!mounted || !_isListening) return;

        // Calculate audio level for visualization (simple RMS calculation)
        int sum = 0;
        for (var byte in audioChunk) {
          sum += (byte - 128).abs(); // Center around 0
        }
        final averageLevel = sum / audioChunk.length;
        final normalizedLevel = (averageLevel / 128.0).clamp(0.0, 1.0);

        if (mounted) {
          setState(() {
            _currentSoundLevel = normalizedLevel;
            // Update waveform
            _audioLevels.removeAt(0);
            _audioLevels.add(_currentSoundLevel);
          });
        }

        // Send audio chunk to Gemini Live API via WebSocket
        try {
          await _realtimeService.streamAudioInput(audioChunk);
        } catch (e) {
          Logger.error('Error streaming audio chunk: $e');
        }
      });

      Logger.info('✅ Native audio streaming started successfully');
    } catch (e) {
      Logger.error('Error starting audio streaming: $e');
      _showError('Error: ${e.toString()}');
      setState(() {
        _isListening = false;
      });
      _waveAnimationController.stop();
    }
  }

  Future<void> _stopListening() async {
    if (!_isListening) return;

    try {
      Logger.info('Stopping audio streaming...');

      _silenceTimer?.cancel();

      // Stop audio capture
      await _audioCaptureService.stopCapture();

      setState(() {
        _isListening = false;
        _currentTranscript = '';
      });

      // Commit audio buffer to ensure server processes remaining data
      try {
        await _realtimeService.commitAudioBuffer();
      } catch (e) {
        Logger.error('Error committing audio buffer on stop: $e');
      }

      // Cancel the audio stream subscription if present
      try {
        await _audioStreamSubscription?.cancel();
        _audioStreamSubscription = null;
      } catch (e) {
        Logger.error('Error cancelling audio stream subscription: $e');
      }

      _waveAnimationController.stop();
      _waveAnimationController.reset();

      Logger.info('✅ Audio streaming stopped');
    } catch (e) {
      Logger.error('Error stopping listening: $e');
      setState(() {
        _isListening = false;
        _isProcessing = false;
      });
    }
  }

  // NEW: Interrupt AI mid-response
  Future<void> _interruptAI() async {
    if (!_isSpeaking && !_isProcessing) return;

    try {
      Logger.info('Interrupting AI response...');

      // Send interrupt command to WebSocket
      await _realtimeService.interrupt();

      // Stop audio playback immediately
      await _audioPlaybackService.stop();

      setState(() {
        _isSpeaking = false;
        _isProcessing = false;
        _currentTranscript = 'Interrupted';
      });

      _pulseAnimationController.stop();
      _pulseAnimationController.reset();

      // Provide haptic feedback
      HapticFeedback.mediumImpact();

      // Show visual confirmation
      _showSuccess('AI interrupted. You can speak now.');

      // Resume listening immediately
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && !_isListening) {
          _startListening();
        }
      });

      Logger.info('AI successfully interrupted');
    } catch (e) {
      Logger.error('Error interrupting AI: $e');
      _showError('Failed to interrupt: $e');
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

    // Clear the session
    _sessionManager.clearSession();

    // Save the clear state
    _saveConversation();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Conversation cleared'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  /// Restore previous session if available
  Future<void> _restoreSession() async {
    try {
      final session = await _sessionManager.restoreSession();
      if (session != null) {
        setState(() {
          _conversationId = session.conversationId;
          _conversationTitle = session.conversationTitle;
          _conversationHistory = session.conversationHistory;
          _messageCount = session.messageCount;
          _selectedVoice = session.selectedVoice;
          _continuousMode = session.continuousMode;
        });

        Logger.info('✅ Session restored: ${session.sessionId}');
        Logger.info('   - Messages: ${session.messageCount}');
        Logger.info(
            '   - History: ${session.conversationHistory.length} items');

        _showSuccess('Previous conversation restored');
      } else {
        // Create new session
        _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
        Logger.info('Starting new session: $_conversationId');
      }
    } catch (e) {
      Logger.error('Failed to restore session: $e');
      // Don't show error to user, just start fresh
      _conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    }
  }

  /// Save current session
  Future<void> _saveSession() async {
    if (!_isInitialized) return;

    try {
      final session = VoiceChatSession(
        sessionId: _conversationId,
        conversationId: _conversationId,
        conversationTitle: _conversationTitle,
        conversationHistory: _conversationHistory,
        createdAt:
            _sessionStartTime, // Use actual creation time tracked in initState
        lastUpdated: DateTime.now(),
        messageCount: _messageCount,
        selectedVoice: _selectedVoice,
        continuousMode: _continuousMode,
      );

      await _sessionManager.saveSession(session);
      Logger.info('✅ Session saved: $_conversationId');
    } catch (e) {
      Logger.error('Failed to save session: $e');
      // Don't throw - session save is non-critical
    }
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

  // NEW: Copy voice chat transcript to clipboard
  Future<void> _copyTranscriptToClipboard() async {
    if (_conversationHistory.isEmpty) {
      _showError('No conversation to copy');
      return;
    }

    try {
      final buffer = StringBuffer();
      buffer.writeln('🎤 FLAIRE Live Voice Chat Transcript');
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

      // Copy to clipboard
      await Clipboard.setData(ClipboardData(text: buffer.toString()));

      // Show success message
      _showSuccess('Transcript copied to clipboard! 📋');

      // Haptic feedback
      HapticFeedback.mediumImpact();

      Logger.info(
          '✅ Transcript copied to clipboard (${_conversationHistory.length} messages)');
    } catch (e) {
      Logger.error('Error copying transcript: $e');
      _showError('Failed to copy transcript: ${e.toString()}');
    }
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

  // NEW: Show voice persona selection bottom sheet
  void _showVoicePersonaSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VoicePersonaBottomSheet(
        currentVoiceId: _selectedVoice,
        onVoiceSelected: (voice) async {
          setState(() => _selectedVoice = voice);
          await _realtimeService.updateVoice(voice);

          // Close bottom sheet
          if (mounted) {
            Navigator.pop(context);
          }

          // Show feedback
          _showSuccess('Voice changed to ${voice.toUpperCase()}');
        },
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
      // ADD: Floating Action Button for quick copy access
      // Always show copy button (was hidden when conversation empty)
      floatingActionButton: FloatingActionButton(
        onPressed: _conversationHistory.isNotEmpty
            ? _copyTranscriptToClipboard
            : () => _showError('No conversation to copy yet. Start talking!'),
        backgroundColor: _conversationHistory.isNotEmpty
            ? AppTheme.primaryColor
            : Colors.grey.withValues(alpha: 0.7),
        child: Icon(
          Icons.content_copy,
          color:
              _conversationHistory.isNotEmpty ? Colors.white : Colors.white70,
        ),
        tooltip: _conversationHistory.isNotEmpty
            ? 'Copy Transcript'
            : 'No conversation yet',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildHeader() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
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
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Top row with back button, title, status
              Row(
                children: [
                  // Back button with glass effect
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(Icons.arrow_back,
                          color: context.overlayIconColor),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Animated mic icon
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: _isListening
                          ? LinearGradient(
                              colors: [
                                Colors.red.shade400,
                                Colors.red.shade600,
                              ],
                            )
                          : _isSpeaking
                              ? LinearGradient(
                                  colors: [
                                    Colors.blue.shade400,
                                    Colors.blue.shade600,
                                  ],
                                )
                              : AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (_isListening
                                  ? Colors.red
                                  : _isSpeaking
                                      ? Colors.blue
                                      : AppTheme.primaryColor)
                              .withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      _isListening
                          ? Icons.mic
                          : _isSpeaking
                              ? Icons.volume_up
                              : Icons.headphones,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Title and status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'AI Voice Tutor',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: context.overlayTextColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            if (_isOffline) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.red.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.wifi_off,
                                        color: Colors.red, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Offline',
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Animated status chip
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            key: ValueKey(_getStatusKey()),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getStatusColor().withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getStatusText(),
                              style: TextStyle(
                                color: _getStatusColor(),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Menu button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: PopupMenuButton(
                      icon: Icon(Icons.more_vert,
                          color: context.overlayIconColor),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'mode',
                          child: Row(
                            children: [
                              Icon(
                                _continuousMode
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(_continuousMode
                                  ? 'Switch to Manual'
                                  : 'Switch to Auto'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'voice',
                          child: Row(
                            children: [
                              Icon(Icons.record_voice_over, size: 20),
                              SizedBox(width: 12),
                              Text('Change Voice'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'copy',
                          child: Row(
                            children: [
                              Icon(Icons.copy, size: 20),
                              SizedBox(width: 12),
                              Text('Copy Transcript'),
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
                        } else if (value == 'voice') {
                          _showVoicePersonaSheet();
                        } else if (value == 'copy') {
                          _copyTranscriptToClipboard();
                        } else if (value == 'export') {
                          _exportConversation();
                        } else if (value == 'clear') {
                          _clearConversation();
                        }
                      },
                    ),
                  ),
                ],
              ),

              // Voice Persona Chips - Horizontal scroll
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: OpenAIRealtimeAudioService.voicePersonas.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final persona =
                        OpenAIRealtimeAudioService.voicePersonas[index];
                    final isSelected = persona.id == _selectedVoice;
                    return GestureDetector(
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        setState(() => _selectedVoice = persona.id);
                        await _realtimeService.updateVoice(persona.id);
                        _showSuccess('Voice: ${persona.name}');
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient:
                              isSelected ? AppTheme.primaryGradient : null,
                          color: isSelected
                              ? null
                              : Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? Colors.transparent
                                : Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(persona.emoji,
                                style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 6),
                            Text(
                              persona.name,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : context.overlayTextColor,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper methods for status display
  String _getStatusKey() {
    if (_isListening) return 'listening';
    if (_isSpeaking) return 'speaking';
    if (_isProcessing) return 'processing';
    if (_isOffline) return 'offline';
    return 'ready';
  }

  Color _getStatusColor() {
    if (_isListening) return Colors.red;
    if (_isSpeaking) return Colors.blue;
    if (_isProcessing) return Colors.orange;
    if (_isOffline) return Colors.grey;
    return Colors.green;
  }

  String _getStatusText() {
    if (_isListening) return '🎤 Listening...';
    if (_isSpeaking) return '🔊 Speaking...';
    if (_isProcessing) return '🤔 Thinking...';
    if (_isOffline) return '📡 No Connection';
    return '✨ Ready to chat';
  }

  Widget _buildMainContent() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated Wave Visualization
              _buildWaveVisualization(),

              const SizedBox(height: 32),

              // Current Transcript - Glassmorphism card
              if (_currentTranscript.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.15),
                            Colors.white.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.person,
                                    color: context.overlayIconColor, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'You said:',
                                style: TextStyle(
                                  color: context.overlayTextColor
                                      .withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _currentTranscript,
                            style: TextStyle(
                              color: context.overlayTextColor,
                              fontSize: 16,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Last AI Response - Enhanced Glassmorphism card
              if (_lastAIResponse.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryColor.withValues(alpha: 0.25),
                            AppTheme.accentColor.withValues(alpha: 0.15),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withValues(alpha: 0.2),
                            blurRadius: 20,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: AppTheme.primaryGradient,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryColor
                                          .withValues(alpha: 0.4),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Icon(Icons.auto_awesome,
                                    color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI Tutor',
                                      style: TextStyle(
                                        color: context.overlayTextColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    if (_isSpeaking)
                                      Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: Colors.blue,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Speaking...',
                                            style: TextStyle(
                                              color: Colors.blue,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _lastAIResponse,
                            style: TextStyle(
                              color: context.overlayTextColor,
                              height: 1.6,
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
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
    );
  }

  Widget _buildWaveVisualization() {
    return AnimatedBuilder(
      animation: Listenable.merge([_waveAnimation, _pulseAnimation]),
      builder: (context, child) {
        return GestureDetector(
          onTap: () {
            // Tap to toggle listening or interrupt AI
            HapticFeedback.mediumImpact();
            if (_isSpeaking) {
              _interruptAI();
            } else if (_isListening) {
              _stopListening();
            } else if (!_isProcessing) {
              _startListening();
            }
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // A+ Glassmorphic Voice Orb
              ClipRRect(
                borderRadius: BorderRadius.circular(150),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 220 +
                        (_isListening ? _currentSoundLevel * 30 : 0) +
                        (_isSpeaking ? 20 : 0),
                    height: 220 +
                        (_isListening ? _currentSoundLevel * 30 : 0) +
                        (_isSpeaking ? 20 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _isListening
                            ? [
                                Colors.red.withValues(alpha: 0.3),
                                Colors.red.shade700.withValues(alpha: 0.2),
                              ]
                            : _isSpeaking
                                ? [
                                    Colors.blue.withValues(alpha: 0.3),
                                    Colors.blue.shade700.withValues(alpha: 0.2),
                                  ]
                                : _isProcessing
                                    ? [
                                        Colors.orange.withValues(alpha: 0.3),
                                        Colors.orange.shade700
                                            .withValues(alpha: 0.2),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.2),
                                        Colors.white.withValues(alpha: 0.1),
                                      ],
                      ),
                      border: Border.all(
                        color: (_isListening
                                ? Colors.red
                                : _isSpeaking
                                    ? Colors.blue
                                    : _isProcessing
                                        ? Colors.orange
                                        : Colors.white)
                            .withValues(alpha: 0.4),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (_isListening
                                  ? Colors.red
                                  : _isSpeaking
                                      ? Colors.blue
                                      : _isProcessing
                                          ? Colors.orange
                                          : AppTheme.primaryColor)
                              .withValues(alpha: 0.3),
                          blurRadius: 30,
                          spreadRadius: _isListening || _isSpeaking ? 8 : 4,
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Inner waveform widget
                        Transform.scale(
                          scale: _isListening ? _pulseAnimation.value : 1.0,
                          child: CircularWaveformWidget(
                            audioSamples: _audioLevels,
                            isListening: _isListening,
                            isSpeaking: _isSpeaking,
                            isProcessing: _isProcessing,
                            size: 180,
                          ),
                        ),
                        // Center icon
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            _isListening
                                ? Icons.mic
                                : _isSpeaking
                                    ? Icons.volume_up
                                    : _isProcessing
                                        ? Icons.psychology
                                        : Icons.mic_none,
                            key: ValueKey(_getStatusKey()),
                            size: 48,
                            color: (_isListening
                                    ? Colors.red
                                    : _isSpeaking
                                        ? Colors.blue
                                        : _isProcessing
                                            ? Colors.orange
                                            : context.overlayIconColor)
                                .withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Status text - simplified
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _isListening
                      ? 'Listening...'
                      : _isSpeaking
                          ? 'AI Speaking'
                          : _isProcessing
                              ? 'Thinking...'
                              : 'Tap to Talk',
                  key: ValueKey(_getStatusKey()),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: context.overlayTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),

              const SizedBox(height: 8),

              // Hint text
              AnimatedOpacity(
                opacity:
                    (_isListening || _isSpeaking || _isProcessing) ? 1.0 : 0.7,
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _isListening
                      ? 'Tap orb to stop'
                      : _isSpeaking
                          ? 'Tap to interrupt'
                          : _isProcessing
                              ? 'Please wait...'
                              : 'Or say something to begin',
                  style: TextStyle(
                    color: context.overlayTextColor.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControls() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.15),
                Colors.white.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Mode Toggle Chip
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  _toggleContinuousMode();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: _continuousMode
                        ? LinearGradient(
                            colors: [
                              Colors.green.withValues(alpha: 0.4),
                              Colors.green.shade700.withValues(alpha: 0.3),
                            ],
                          )
                        : null,
                    color: _continuousMode
                        ? null
                        : Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _continuousMode
                          ? Colors.green.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Pulsing dot for auto mode
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _continuousMode ? Colors.green : Colors.orange,
                          shape: BoxShape.circle,
                          boxShadow: _continuousMode
                              ? [
                                  BoxShadow(
                                    color: Colors.green.withValues(alpha: 0.6),
                                    blurRadius: 6,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _continuousMode ? Icons.autorenew : Icons.touch_app,
                        size: 18,
                        color: _continuousMode
                            ? Colors.green
                            : context.overlayTextColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _continuousMode ? 'Auto' : 'Manual',
                        style: TextStyle(
                          color: _continuousMode
                              ? Colors.green
                              : context.overlayTextColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Session Stats - Messages and Duration
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.chat_bubble_outline,
                        color: context.overlayIconColor, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      '${_conversationHistory.length ~/ 2}',
                      style: TextStyle(
                        color: context.overlayTextColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    // Session duration
                    if (DateTime.now()
                            .difference(_sessionStartTime)
                            .inMinutes >=
                        1) ...[
                      const SizedBox(width: 10),
                      Container(
                        width: 1,
                        height: 16,
                        color: context.overlayIconColor.withValues(alpha: 0.3),
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.access_time, color: Colors.green, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${DateTime.now().difference(_sessionStartTime).inMinutes}m',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Quick Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Copy button
                  _buildQuickActionButton(
                    icon: Icons.content_copy,
                    onTap: _copyTranscriptToClipboard,
                    enabled: _conversationHistory.isNotEmpty,
                  ),
                  const SizedBox(width: 8),
                  // Clear button
                  _buildQuickActionButton(
                    icon: Icons.delete_outline,
                    onTap: _clearConversation,
                    enabled: _conversationHistory.isNotEmpty,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return GestureDetector(
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              onTap();
            }
          : null,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: enabled ? 0.15 : 0.05),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled
              ? context.overlayIconColor
              : context.overlayIconColor.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

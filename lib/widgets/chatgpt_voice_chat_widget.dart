import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import '../services/premium_ai_service.dart';
import '../utils/logger.dart';

/// ChatGPT Voice Chat Widget
///
/// Features:
/// - Real-time voice recording with OpenAI Whisper (Speech-to-Text)
/// - ChatGPT conversation processing
/// - Text-to-Speech with OpenAI TTS
/// - Beautiful waveform animation
/// - Pause/Resume/Stop controls
class ChatGPTVoiceChatWidget extends StatefulWidget {
  const ChatGPTVoiceChatWidget({super.key});

  @override
  State<ChatGPTVoiceChatWidget> createState() => _ChatGPTVoiceChatWidgetState();
}

class _ChatGPTVoiceChatWidgetState extends State<ChatGPTVoiceChatWidget>
    with SingleTickerProviderStateMixin {
  final PremiumAIService _aiService = PremiumAIService();
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();

  // State
  bool _isRecording = false;
  bool _isPaused = false;
  bool _isProcessing = false;
  bool _isPlaying = false;
  String _statusText = 'Tap mic to start';
  String? _currentTranscript;
  String? _currentResponse;

  // Animation
  late AnimationController _waveController;
  late Animation<double> _waveAnimation;
  Timer? _amplitudeTimer;
  double _currentAmplitude = 0.0;

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    _checkPermissions();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _amplitudeTimer?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _initializeAnimation() {
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _waveAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOut),
    );

    _waveController.repeat(reverse: true);
  }

  Future<void> _checkPermissions() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        setState(() => _statusText = 'Ready to chat');
      } else {
        setState(() => _statusText = 'Microphone permission required');
      }
    } catch (e) {
      Logger.error('Permission check failed: $e');
    }
  }

  Future<void> _startRecording() async {
    try {
      if (!await _audioRecorder.hasPermission()) {
        setState(() => _statusText = 'Microphone permission denied');
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final recordingsDir = Directory('${directory.path}/recordings');
      if (!await recordingsDir.exists()) {
        await recordingsDir.create(recursive: true);
      }

      final path =
          '${recordingsDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );

      setState(() {
        _isRecording = true;
        _isPaused = false;
        _statusText = 'Listening...';
        _currentTranscript = null;
        _currentResponse = null;
      });

      _startAmplitudeMonitoring();
      Logger.info('Recording started: $path');
    } catch (e) {
      Logger.error('Failed to start recording: $e');
      setState(() => _statusText = 'Recording failed');
    }
  }

  Future<void> _pauseRecording() async {
    try {
      await _audioRecorder.pause();
      setState(() {
        _isPaused = true;
        _statusText = 'Paused';
      });
      _amplitudeTimer?.cancel();
    } catch (e) {
      Logger.error('Failed to pause recording: $e');
    }
  }

  Future<void> _resumeRecording() async {
    try {
      await _audioRecorder.resume();
      setState(() {
        _isPaused = false;
        _statusText = 'Listening...';
      });
      _startAmplitudeMonitoring();
    } catch (e) {
      Logger.error('Failed to resume recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      _amplitudeTimer?.cancel();

      setState(() {
        _isRecording = false;
        _isPaused = false;
        _isProcessing = true;
        _statusText = 'Processing...';
        _currentAmplitude = 0.0;
      });

      if (path != null && path.isNotEmpty) {
        await _processRecording(path);
      }
    } catch (e) {
      Logger.error('Failed to stop recording: $e');
      setState(() {
        _isProcessing = false;
        _statusText = 'Error processing recording';
      });
    }
  }

  Future<void> _processRecording(String audioPath) async {
    try {
      // Step 1: Speech to Text (Whisper)
      setState(() => _statusText = 'Converting speech to text...');
      final transcript = await _aiService.speechToText(audioPath);

      setState(() {
        _currentTranscript = transcript;
        _statusText = 'Getting response from ChatGPT...';
      });

      // Step 2: Get ChatGPT response
      final response = await _aiService.chatWithGPT(transcript);

      setState(() {
        _currentResponse = response;
        _statusText = 'Generating speech...';
      });

      // Step 3: Text to Speech
      final speechPath = await _aiService.textToSpeech(response);

      // Step 4: Play response
      await _playResponse(speechPath);

      setState(() {
        _isProcessing = false;
        _statusText = 'Tap mic to ask again';
      });
    } catch (e) {
      Logger.error('Failed to process recording: $e');
      setState(() {
        _isProcessing = false;
        _statusText = 'Error: ${e.toString()}';
      });
    }
  }

  Future<void> _playResponse(String audioPath) async {
    try {
      setState(() {
        _isPlaying = true;
        _statusText = 'Playing response...';
      });

      await _audioPlayer.play(DeviceFileSource(audioPath));

      _audioPlayer.onPlayerComplete.listen((_) {
        setState(() {
          _isPlaying = false;
          _statusText = 'Tap mic to ask again';
        });
      });
    } catch (e) {
      Logger.error('Failed to play response: $e');
      setState(() => _isPlaying = false);
    }
  }

  void _startAmplitudeMonitoring() {
    _amplitudeTimer?.cancel();
    _amplitudeTimer =
        Timer.periodic(const Duration(milliseconds: 100), (_) async {
      try {
        final amplitude = await _audioRecorder.getAmplitude();
        setState(() {
          _currentAmplitude = (amplitude.current + 60) / 60; // Normalize
          _currentAmplitude = _currentAmplitude.clamp(0.0, 1.0);
        });
      } catch (e) {
        // Ignore amplitude errors
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFF1A1A2E),
            Color(0xFF16213E),
            Color(0xFF0F3460),
          ],
        ),
      ),
      child: Column(
        children: [
          // Header
          _buildHeader(),

          // Waveform
          Expanded(child: _buildWaveform()),

          // Transcript & Response
          if (_currentTranscript != null || _currentResponse != null)
            _buildTranscriptSection(),

          // Controls
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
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
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Voice Chat (ChatGPT)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _statusText,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveform() {
    return Center(
      child: AnimatedBuilder(
        animation: _waveAnimation,
        builder: (context, child) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Waveform bars
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (index) {
                  final baseHeight = 40.0;
                  final amplitude = _isRecording && !_isPaused
                      ? _currentAmplitude
                      : _isPlaying
                          ? 0.7
                          : 0.2;

                  final height = baseHeight +
                      (amplitude * 80 * (index % 2 == 0 ? 1 : 0.7)) *
                          _waveAnimation.value;

                  return Container(
                    width: 8,
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: const [
                          Color(0xFF6366F1),
                          Color(0xFF8B5CF6),
                          Color(0xFFA78BFA),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  );
                }),
              ),

              const SizedBox(height: 60),

              // Mic button
              _buildMicButton(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMicButton() {
    final isActive = _isRecording || _isProcessing || _isPlaying;

    return GestureDetector(
      onTap: () {
        if (_isRecording) {
          _stopRecording();
        } else if (!_isProcessing && !_isPlaying) {
          _startRecording();
        }
      },
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isActive
              ? const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFF87171)],
                )
              : const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                ),
          boxShadow: [
            BoxShadow(
              color:
                  (isActive ? const Color(0xFFEF4444) : const Color(0xFF6366F1))
                      .withValues(alpha: 0.6),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: _isProcessing
            ? const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              )
            : Icon(
                _isRecording ? Icons.stop : Icons.mic,
                color: Colors.white,
                size: 45,
              ),
      ),
    );
  }

  Widget _buildTranscriptSection() {
    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_currentTranscript != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'You said:',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _currentTranscript!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_currentResponse != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.smart_toy,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'AI responded:',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _currentResponse!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_isRecording) ...[
            _buildControlButton(
              icon: _isPaused ? Icons.play_arrow : Icons.pause,
              label: _isPaused ? 'Resume' : 'Pause',
              onTap: _isPaused ? _resumeRecording : _pauseRecording,
              color: const Color(0xFF3B82F6),
            ),
            const SizedBox(width: 20),
            _buildControlButton(
              icon: Icons.stop,
              label: 'Stop',
              onTap: _stopRecording,
              color: const Color(0xFFEF4444),
            ),
          ] else if (_isPlaying) ...[
            _buildControlButton(
              icon: Icons.stop,
              label: 'Stop Audio',
              onTap: () => _audioPlayer.stop(),
              color: const Color(0xFFEF4444),
            ),
          ] else if (!_isProcessing) ...[
            _buildControlButton(
              icon: Icons.mic,
              label: 'Start',
              onTap: _startRecording,
              color: const Color(0xFF10B981),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: color.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

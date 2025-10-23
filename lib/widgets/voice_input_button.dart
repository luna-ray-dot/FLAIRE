import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/voice_service.dart';

class VoiceInputButton extends StatefulWidget {
  final Function(String) onTranscriptionComplete;
  final VoidCallback? onStart;
  final VoidCallback? onCancel;

  const VoiceInputButton({
    super.key,
    required this.onTranscriptionComplete,
    this.onStart,
    this.onCancel,
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton>
    with TickerProviderStateMixin {
  final VoiceService _voiceService = VoiceService();
  late AnimationController _waveController;
  late AnimationController _pulseController;

  bool _isListening = false;
  String _transcribedText = '';

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pulseController.dispose();
    _voiceService.stopListening();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
    } else {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    final initialized = await _voiceService.initializeSTT();
    if (!initialized) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission denied'),
            backgroundColor: Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _isListening = true;
      _transcribedText = '';
    });

    _waveController.repeat();
    _pulseController.repeat();
    widget.onStart?.call();

    await _voiceService.startListening(
      onResult: (text) {
        setState(() => _transcribedText = text);
      },
    );
  }

  Future<void> _stopListening() async {
    await _voiceService.stopListening();
    _waveController.stop();
    _pulseController.stop();

    setState(() => _isListening = false);

    if (_transcribedText.isNotEmpty) {
      widget.onTranscriptionComplete(_transcribedText);
    }
  }

  void _cancelListening() {
    _voiceService.cancelListening();
    _waveController.stop();
    _pulseController.stop();
    setState(() {
      _isListening = false;
      _transcribedText = '';
    });
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isListening) {
      return IconButton(
        icon: const Icon(Icons.mic_none, color: Colors.white70),
        onPressed: _toggleListening,
        iconSize: 28,
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.red.withValues(alpha: 0.2),
            Colors.pink.withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Waveform animation
          SizedBox(
            height: 80,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(5, (index) {
                return AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) {
                    final offset = (index * 0.2);
                    final height = 20 +
                        (40 *
                            ((math.sin((_waveController.value * 2 * math.pi) +
                                    offset)) +
                                1) /
                            2);
                    return Container(
                      width: 4,
                      height: height,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFEF4444),
                            Color(0xFFEC4899),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  },
                );
              }),
            ),
          ),

          const SizedBox(height: 16),

          // Transcribed text
          if (_transcribedText.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _transcribedText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),

          if (_transcribedText.isNotEmpty) const SizedBox(height: 16),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Cancel button
              ElevatedButton.icon(
                onPressed: _cancelListening,
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Cancel'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Stop/Send button
              ElevatedButton.icon(
                onPressed: _stopListening,
                icon: Icon(
                  _transcribedText.isEmpty ? Icons.stop : Icons.send,
                  size: 18,
                ),
                label: Text(_transcribedText.isEmpty ? 'Stop' : 'Send'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ).animate(onPlay: (controller) => controller.repeat()).shimmer(
                  duration: 2000.ms,
                  color: Colors.white.withValues(alpha: 0.3)),
            ],
          ),

          const SizedBox(height: 8),

          // Listening indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red.withValues(
                        alpha: 0.5 + (_pulseController.value * 0.5),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.5),
                          blurRadius: 8 + (_pulseController.value * 8),
                          spreadRadius: _pulseController.value * 4,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              const Text(
                'Listening...',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

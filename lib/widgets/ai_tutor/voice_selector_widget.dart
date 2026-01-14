import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../services/ai_tutor_tts_service.dart';
import '../../models/podcast/podcast_enhanced.dart';

/// Voice selector widget for AI Tutor TTS
///
/// Allows users to select from premium ElevenLabs voices
/// optimized for educational content
class AITutorVoiceSelector extends StatefulWidget {
  const AITutorVoiceSelector({super.key});

  @override
  State<AITutorVoiceSelector> createState() => _AITutorVoiceSelectorState();
}

class _AITutorVoiceSelectorState extends State<AITutorVoiceSelector> {
  final AITutorTTSService _ttsService = AITutorTTSService();
  String? _previewingVoice;

  @override
  void dispose() {
    _ttsService.dispose();
    super.dispose();
  }

  Future<void> _previewVoice(String voiceId, String voiceName) async {
    setState(() => _previewingVoice = voiceId);

    try {
      // Set the voice temporarily
      _ttsService.setVoice(voiceId);

      // Play preview text
      await _ttsService.speak(
        "Hello! I'm $voiceName. This is how I sound when teaching you.",
        onComplete: () {
          if (mounted) {
            setState(() => _previewingVoice = null);
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _previewingVoice = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error previewing voice: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AITutorProvider>(context);
    final tutorVoices = AITutorTTSService.getTutorVoices();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI Tutor Voice',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          '🎙️ Premium human-like voices powered by ElevenLabs',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
        ),
        const SizedBox(height: 16),
        ...tutorVoices.map((voice) {
          final isSelected = provider.preferredTtsVoice == voice.id;

          return Card(
            elevation: isSelected ? 4 : 1,
            color: isSelected
                ? Theme.of(context).primaryColor.withValues(alpha: 0.1)
                : null,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.grey[300],
                child: Icon(
                  voice.gender == VoiceGender.female
                      ? Icons.person
                      : Icons.person_outline,
                  color: isSelected ? Colors.white : Colors.grey[700],
                ),
              ),
              title: Text(
                voice.name,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    voice.characteristics.map((c) => c.name).join(', '),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (voice.id == '21m00Tcm4TlvDq8ikWAM')
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '⭐ Recommended for Teaching',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Preview button
                  IconButton(
                    icon: _previewingVoice == voice.id
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.play_circle_outline,
                            color: Theme.of(context).primaryColor,
                          ),
                    tooltip: 'Preview voice',
                    onPressed: _previewingVoice == voice.id
                        ? null
                        : () => _previewVoice(voice.id, voice.name),
                  ),
                  // Selected indicator
                  if (isSelected)
                    Icon(
                      Icons.check_circle,
                      color: Theme.of(context).primaryColor,
                    ),
                ],
              ),
              onTap: () {
                provider.setPreferredTtsVoice(voice.id);

                // Show success feedback
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text('Voice changed to ${voice.name}'),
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
              },
            ),
          );
        }),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'How to use:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[900],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildHelpStep('1', '▶️ Tap play button to preview voice'),
              const SizedBox(height: 4),
              _buildHelpStep('2', '✅ Tap card to select as default'),
              const SizedBox(height: 4),
              _buildHelpStep(
                  '3', '🔊 Use speaker icon in chat to hear responses'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHelpStep(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 28),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Colors.blue[800],
        ),
      ),
    );
  }
}

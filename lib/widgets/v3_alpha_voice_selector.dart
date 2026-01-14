import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';
import 'dart:convert';
import '../services/podcast/voice_library.dart';
import '../models/podcast/podcast_enhanced.dart';

/// V3 Alpha Voice Selector Widget
///
/// Displays all V3 Alpha voices in beautiful cards with:
/// - V3 Alpha badge
/// - Voice characteristics (gender, age, accent)
/// - Preview button (30-second sample)
/// - Selection state
/// - Smooth animations
class V3AlphaVoiceSelector extends StatefulWidget {
  final String? selectedVoiceId;
  final Function(String voiceId) onVoiceSelected;
  final VoiceGender? filterGender;
  final bool showPreview;
  final bool compactMode;
  final int? maxSelection;

  const V3AlphaVoiceSelector({
    super.key,
    this.selectedVoiceId,
    required this.onVoiceSelected,
    this.filterGender,
    this.showPreview = true,
    this.compactMode = false,
    this.maxSelection,
  });

  @override
  State<V3AlphaVoiceSelector> createState() => _V3AlphaVoiceSelectorState();
}

class _V3AlphaVoiceSelectorState extends State<V3AlphaVoiceSelector>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingVoiceId;
  bool _isLoading = false;
  late AnimationController _animationController;

  static const String _elevenLabsBaseUrl = 'https://api.elevenlabs.io/v1';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animationController.forward();

    // Listen to player state
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed || state == PlayerState.stopped) {
        if (mounted) {
          setState(() => _playingVoiceId = null);
        }
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _animationController.dispose();
    super.dispose();
  }

  List<VoiceProfile> _getV3AlphaVoices() {
    final allVoices = VoiceLibrary.getAllVoices();

    // Filter V3 Alpha voices (those with ⭐ in name)
    var v3Voices = allVoices
        .where((v) => v.name.contains('⭐') || v.name.contains('V3 Alpha'))
        .toList();

    // Apply gender filter if specified
    if (widget.filterGender != null) {
      v3Voices =
          v3Voices.where((v) => v.gender == widget.filterGender).toList();
    }

    return v3Voices;
  }

  Future<void> _playPreview(String voiceId, String sampleUrl) async {
    if (_playingVoiceId == voiceId) {
      // Stop if already playing
      await _audioPlayer.stop();
      setState(() => _playingVoiceId = null);
      return;
    }

    try {
      setState(() {
        _isLoading = true;
        _playingVoiceId = voiceId;
      });

      // Stop any current playback
      await _audioPlayer.stop();

      // Validate URL first
      debugPrint(
          'Requested preview URL: ${sampleUrl.isEmpty ? "<empty>" : sampleUrl}');

      // Get API key from environment
      final apiKey = dotenv.env['ELEVENLABS_API_KEY'] ?? '';

      // Debug logging
      debugPrint(
          'API Key loaded: ${apiKey.isNotEmpty ? "YES (${apiKey.substring(0, 10)}...)" : "NO - EMPTY!"}');
      debugPrint('API Key length: ${apiKey.length}');

      if (apiKey.isEmpty || apiKey == 'your_elevenlabs_api_key_here') {
        throw Exception('ElevenLabs API key not configured');
      }

      // Most reliable "preview" approach: generate a short sample with TTS streaming.
      // This avoids /voices/{id} (requires voices_read) and avoids /preview issues.
      final ttsUrl = Uri.parse(
        '$_elevenLabsBaseUrl/text-to-speech/$voiceId/stream?output_format=mp3_44100_128',
      );
      const previewText =
          'Hey! This is a quick voice preview. If you like it, tap Select.';

      debugPrint('Generating TTS preview via: $ttsUrl');
      debugPrint(
          'Sending xi-api-key: ${apiKey.substring(0, 15)}... (len=${apiKey.length})');

      final response = await http
          .post(
        ttsUrl,
        headers: {
          'xi-api-key': apiKey,
          'Content-Type': 'application/json',
          'Accept': 'audio/mpeg',
        },
        body: jsonEncode({
          'text': previewText,
          'model_id': 'eleven_multilingual_v2',
          'voice_settings': {
            'stability': 0.5,
            'similarity_boost': 0.75,
          },
        }),
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Preview generation timed out');
        },
      );

      if (response.statusCode != 200) {
        debugPrint(
            'Preview generation failed: ${response.statusCode} - ${response.body}');
        throw Exception('Failed to generate preview: ${response.statusCode}');
      }

      if (response.bodyBytes.isEmpty) {
        throw Exception('Preview generation returned empty audio');
      }

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/voice_preview_$voiceId.mp3');
      await tempFile.writeAsBytes(response.bodyBytes);

      debugPrint(
          'Preview saved to: ${tempFile.path}, size: ${response.bodyBytes.length} bytes');

      // Play from local file
      await _audioPlayer.play(DeviceFileSource(tempFile.path));

      // Auto-stop after 15 seconds and cleanup
      Future.delayed(const Duration(seconds: 15), () async {
        if (_playingVoiceId == voiceId) {
          await _audioPlayer.stop();
          if (mounted) {
            setState(() => _playingVoiceId = null);
          }
          // Clean up temp file
          try {
            if (await tempFile.exists()) {
              await tempFile.delete();
            }
          } catch (e) {
            debugPrint('Failed to delete temp file: $e');
          }
        }
      });
    } catch (e) {
      debugPrint('Error playing voice preview: $e');
      if (mounted) {
        setState(() => _playingVoiceId = null);

        // Show more user-friendly error message
        String errorMsg = 'Could not play preview';
        if (e.toString().contains('timeout')) {
          errorMsg = 'Preview unavailable (slow network)';
        } else if (e.toString().contains('MEDIA_ERROR')) {
          errorMsg = 'Audio format not supported';
        } else if (e.toString().contains('401')) {
          errorMsg = 'Preview requires authentication (check API key)';
        } else if (e.toString().contains('403')) {
          errorMsg = 'Preview access denied';
        } else if (e.toString().contains('404')) {
          errorMsg = 'Preview not found';
        } else if (e.toString().contains('statusCode')) {
          errorMsg = 'Preview temporarily unavailable';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getVoiceDisplayName(String name) {
    // Remove V3 Alpha and ⭐ markers for cleaner display
    return name
        .replaceAll('⭐', '')
        .replaceAll('V3 Alpha', '')
        .replaceAll('()', '')
        .replaceAll('  ', ' ')
        .trim();
  }

  String _getAgeDisplay(VoiceAge age) {
    switch (age) {
      case VoiceAge.young:
        return 'Young Adult';
      case VoiceAge.middleAged:
        return 'Middle-Aged';
      case VoiceAge.mature:
        return 'Mature';
    }
  }

  String _getAccentDisplay(VoiceAccent accent) {
    switch (accent) {
      case VoiceAccent.american:
        return '🇺🇸 American';
      case VoiceAccent.british:
        return '🇬🇧 British';
      case VoiceAccent.australian:
        return '🇦🇺 Australian';
      case VoiceAccent.neutral:
        return '🌍 Neutral';
    }
  }

  IconData _getGenderIcon(VoiceGender gender) {
    return gender == VoiceGender.male ? Icons.man : Icons.woman;
  }

  @override
  Widget build(BuildContext context) {
    final voices = _getV3AlphaVoices();

    if (voices.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No V3 Alpha voices available',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return FadeTransition(
      opacity: _animationController,
      child: widget.compactMode
          ? _buildCompactView(voices)
          : _buildCardView(voices),
    );
  }

  Widget _buildCardView(List<VoiceProfile> voices) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: voices.length,
      itemBuilder: (context, index) {
        final voice = voices[index];
        final isSelected = voice.id == widget.selectedVoiceId;
        final isPlaying = _playingVoiceId == voice.id;

        return _buildVoiceCard(voice, isSelected, isPlaying);
      },
    );
  }

  Widget _buildCompactView(List<VoiceProfile> voices) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: voices.length,
      itemBuilder: (context, index) {
        final voice = voices[index];
        final isSelected = voice.id == widget.selectedVoiceId;
        final isPlaying = _playingVoiceId == voice.id;

        return _buildVoiceListTile(voice, isSelected, isPlaying);
      },
    );
  }

  Widget _buildVoiceCard(VoiceProfile voice, bool isSelected, bool isPlaying) {
    return GestureDetector(
      onTap: () => widget.onVoiceSelected(voice.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    Colors.purple.shade600,
                    Colors.purple.shade800,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Colors.purple.shade300
                : Colors.white.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.purple.shade300.withValues(alpha: 0.5),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Voice name + V3 badge
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _getVoiceDisplayName(voice.name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber.shade600, Colors.orange.shade600],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '⭐V3',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(color: Colors.white24, height: 1),
              const SizedBox(height: 6),

              // Voice characteristics - more compact
              _buildCharacteristic(
                _getGenderIcon(voice.gender),
                '${voice.gender == VoiceGender.male ? 'Male' : 'Female'} | ${_getAgeDisplay(voice.age)}',
              ),
              const SizedBox(height: 3),
              _buildCharacteristic(
                Icons.public,
                _getAccentDisplay(voice.accent),
              ),
              const SizedBox(height: 3),
              _buildCharacteristic(
                Icons.description,
                voice.characteristics.first.name.toUpperCase(),
              ),

              const Spacer(),

              // Preview button - more compact
              if (widget.showPreview) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading
                        ? null
                        : () => _playPreview(voice.id, voice.sampleUrl ?? ''),
                    icon: Icon(
                      isPlaying ? Icons.stop : Icons.play_arrow,
                      size: 14,
                    ),
                    label: Text(
                      isPlaying ? 'Stop' : 'Preview',
                      style: const TextStyle(fontSize: 11),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPlaying
                          ? Colors.orange.shade700
                          : Colors.blue.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],

              // Selected indicator
              if (isSelected) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'SELECTED',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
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

  Widget _buildVoiceListTile(
      VoiceProfile voice, bool isSelected, bool isPlaying) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isSelected
          ? Colors.purple.shade700.withValues(alpha: 0.3)
          : Colors.black.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? Colors.purple.shade300
              : Colors.white.withValues(alpha: 0.2),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: () => widget.onVoiceSelected(voice.id),
        leading: CircleAvatar(
          backgroundColor:
              isSelected ? Colors.purple.shade600 : Colors.grey.shade800,
          child: Icon(
            _getGenderIcon(voice.gender),
            color: Colors.white,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                _getVoiceDisplayName(voice.name),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber.shade600, Colors.orange.shade600],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '⭐ V3',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${voice.gender == VoiceGender.male ? 'Male' : 'Female'} • ${_getAccentDisplay(voice.accent)}',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        trailing: widget.showPreview
            ? IconButton(
                icon: Icon(
                  isPlaying ? Icons.stop_circle : Icons.play_circle,
                  color: isPlaying ? Colors.orange : Colors.blue,
                ),
                onPressed: _isLoading
                    ? null
                    : () => _playPreview(voice.id, voice.sampleUrl ?? ''),
              )
            : isSelected
                ? const Icon(Icons.check_circle, color: Colors.white)
                : null,
      ),
    );
  }

  Widget _buildCharacteristic(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

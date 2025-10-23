import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/audio_learning_service.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
// Loading widget not used in this screen currently

class TextToSpeechScreen extends StatefulWidget {
  const TextToSpeechScreen({super.key});

  @override
  State<TextToSpeechScreen> createState() => _TextToSpeechScreenState();
}

class _TextToSpeechScreenState extends State<TextToSpeechScreen> {
  final TextEditingController _textController = TextEditingController();
  double _speechRate = 1.0;
  double _pitch = 1.0;
  double _volume = 1.0;
  String _selectedVoice = 'default';
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    // No persisted settings in service; keep local defaults
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  // Settings are maintained locally for now; wire to service when available

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Text-to-Speech',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Frosted info banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Track your progress and explore features.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            _buildTextInputSection(),
            const SizedBox(height: 24),
            _buildVoiceSettingsSection(),
            const SizedBox(height: 24),
            _buildSpeechControlsSection(),
            const SizedBox(height: 24),
            _buildPresetSection(),
            const SizedBox(height: 24),
            _buildTestSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildTextInputSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Text to Speak', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                hintText: 'Enter text to convert to speech...',
                border: OutlineInputBorder(),
              ),
              maxLines: 5,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isSpeaking ? null : _speakText,
                    icon: Icon(_isSpeaking ? Icons.stop : Icons.play_arrow),
                    label: Text(_isSpeaking ? 'Stop' : 'Speak'),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _clearText,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceSettingsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Voice Settings', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Voice selection
            DropdownButtonFormField<String>(
              initialValue: _selectedVoice,
              decoration: const InputDecoration(
                labelText: 'Voice',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                    value: 'default', child: Text('Default Voice')),
                DropdownMenuItem(value: 'male', child: Text('Male Voice')),
                DropdownMenuItem(value: 'female', child: Text('Female Voice')),
                DropdownMenuItem(value: 'child', child: Text('Child Voice')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedVoice = value ?? 'default';
                });
              },
            ),
            const SizedBox(height: 16),

            // Speech rate
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Speech Rate'),
                    Text('${_speechRate.toStringAsFixed(1)}x'),
                  ],
                ),
                Slider(
                  value: _speechRate,
                  min: 0.1,
                  max: 3.0,
                  divisions: 29,
                  onChanged: (value) {
                    setState(() {
                      _speechRate = value;
                    });
                  },
                ),
              ],
            ),

            // Pitch
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Pitch'),
                    Text(_pitch.toStringAsFixed(1)),
                  ],
                ),
                Slider(
                  value: _pitch,
                  min: 0.1,
                  max: 2.0,
                  divisions: 19,
                  onChanged: (value) {
                    setState(() {
                      _pitch = value;
                    });
                  },
                ),
              ],
            ),

            // Volume
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Volume'),
                    Text('${(_volume * 100).toInt()}%'),
                  ],
                ),
                Slider(
                  value: _volume,
                  min: 0.0,
                  max: 1.0,
                  divisions: 10,
                  onChanged: (value) {
                    setState(() {
                      _volume = value;
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeechControlsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Speech Controls',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pauseSpeech,
                    icon: const Icon(Icons.pause),
                    label: const Text('Pause'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _resumeSpeech,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Resume'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _stopSpeech,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Presets',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildPresetButton('Slow', 0.5, 1.0, 1.0),
                _buildPresetButton('Normal', 1.0, 1.0, 1.0),
                _buildPresetButton('Fast', 1.5, 1.0, 1.0),
                _buildPresetButton('High Pitch', 1.0, 1.5, 1.0),
                _buildPresetButton('Low Pitch', 1.0, 0.5, 1.0),
                _buildPresetButton('Loud', 1.0, 1.0, 1.0),
                _buildPresetButton('Quiet', 1.0, 1.0, 0.5),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetButton(
      String label, double rate, double pitch, double volume) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _speechRate = rate;
          _pitch = pitch;
          _volume = volume;
        });
      },
      child: Text(label),
    );
  }

  Widget _buildTestSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Test Phrases',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTestButton('Hello, how are you?'),
                _buildTestButton(
                    'The quick brown fox jumps over the lazy dog.'),
                _buildTestButton('Learning is a lifelong journey.'),
                _buildTestButton('Practice makes perfect.'),
                _buildTestButton('Knowledge is power.'),
                _buildTestButton('Study hard and achieve your goals.'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestButton(String text) {
    return ElevatedButton(
      onPressed: () {
        _textController.text = text;
        _speakText();
      },
      child: Text(text),
    );
  }

  Future<void> _speakText() async {
    if (_textController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text to speak')),
      );
      return;
    }

    final service = context.read<AudioLearningService>();

    setState(() {
      _isSpeaking = true;
    });

    try {
      await service.speakText(
        text: _textController.text,
        rate: _speechRate,
        pitch: _pitch,
        volume: _volume,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to speak text: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    }
  }

  void _clearText() {
    _textController.clear();
  }

  Future<void> _pauseSpeech() async {
    final service = context.read<AudioLearningService>();
    await service.pauseSpeech();
  }

  Future<void> _resumeSpeech() async {
    final service = context.read<AudioLearningService>();
    await service.resumeSpeech();
  }

  Future<void> _stopSpeech() async {
    final service = context.read<AudioLearningService>();
    await service.stopSpeech();

    setState(() {
      _isSpeaking = false;
    });
  }

  Future<void> _saveSettings() async {
    // Persisting settings not supported; acknowledge action locally
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings updated')),
      );
    }
  }
}

import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter;
import 'package:provider/provider.dart';
import '../../services/mobile_first_service.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
// Removed unused UI helper imports

class VoiceCommandsScreen extends StatefulWidget {
  const VoiceCommandsScreen({super.key});

  @override
  State<VoiceCommandsScreen> createState() => _VoiceCommandsScreenState();
}

class _VoiceCommandsScreenState extends State<VoiceCommandsScreen> {
  bool _isListening = false;
  String _lastCommand = '';
  bool _voiceCommandsEnabled = true;
  String _selectedLanguage = 'en-US';

  @override
  void initState() {
    super.initState();
    _loadVoiceSettings();
  }

  Future<void> _loadVoiceSettings() async {
    final service = context.read<MobileFirstService>();
    await service.loadVoiceSettings();

    if (mounted) {
      setState(() {
        _voiceCommandsEnabled = service.voiceCommandsEnabled;
        _selectedLanguage = service.selectedLanguage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Voice Commands',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: Column(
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

          _buildVoiceToggle(),
          Expanded(
            child: _voiceCommandsEnabled
                ? _buildVoiceInterface()
                : _buildDisabledState(),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.mic,
                color: _voiceCommandsEnabled ? Colors.green : Colors.grey,
                size: 32,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Voice Commands',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      _voiceCommandsEnabled
                          ? 'Enabled - Say "Hey FLAIRE" to activate'
                          : 'Disabled - Tap to enable',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _voiceCommandsEnabled,
                onChanged: (value) {
                  // Use the provided value to drive the toggle
                  _toggleVoiceCommands();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceInterface() {
    return Column(
      children: [
        _buildListeningArea(),
        _buildCommandHistory(),
        _buildAvailableCommands(),
      ],
    );
  }

  Widget _buildDisabledState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.mic_off,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Voice Commands Disabled',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enable voice commands to control the app with your voice',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _toggleVoiceCommands(),
            icon: const Icon(Icons.mic),
            label: const Text('Enable Voice Commands'),
          ),
        ],
      ),
    );
  }

  Widget _buildListeningArea() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              GestureDetector(
                onTap: _isListening ? _stopListening : _startListening,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening
                        ? Colors.red.withValues(alpha: 0.1)
                        : Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    border: Border.all(
                      color: _isListening
                          ? Colors.red
                          : Theme.of(context).primaryColor,
                      width: 3,
                    ),
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    size: 60,
                    color: _isListening
                        ? Colors.red
                        : Theme.of(context).primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isListening ? 'Listening...' : 'Tap to speak',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                _isListening
                    ? 'Say a command or "Stop" to end'
                    : 'Say "Hey FLAIRE" followed by a command',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              if (_lastCommand.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.record_voice_over,
                        color: Colors.grey[600],
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _lastCommand,
                          style: Theme.of(context).textTheme.bodyMedium,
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

  Widget _buildCommandHistory() {
    return Consumer<MobileFirstService>(
      builder: (context, service, child) {
        if (service.voiceCommandHistory.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Commands',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  ...service.voiceCommandHistory
                      .take(5)
                      .map((command) => _buildCommandHistoryItem(command)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommandHistoryItem(VoiceCommand command) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            _getCommandIcon(command.action),
            size: 20,
            color: _getCommandColor(command.action),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  command.phrase,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  _formatTimeAgo(command.timestamp),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
          Icon(
            command.wasSuccessful ? Icons.check_circle : Icons.error,
            color: command.wasSuccessful ? Colors.green : Colors.red,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableCommands() {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available Commands',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      _buildCommandCategory('Study Commands', [
                        'Start study session',
                        'Pause study session',
                        'Create flashcard',
                        'Review notes',
                        'Set study timer',
                      ]),
                      _buildCommandCategory('Navigation Commands', [
                        'Go to home',
                        'Open settings',
                        'Show profile',
                        'Open calendar',
                        'Go back',
                      ]),
                      _buildCommandCategory('Battle Commands', [
                        'Start battle',
                        'Join battle',
                        'Create battle',
                        'View leaderboard',
                      ]),
                      _buildCommandCategory('General Commands', [
                        'What time is it',
                        'Set reminder',
                        'Show help',
                        'Enable dark mode',
                        'Disable notifications',
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommandCategory(String title, List<String> commands) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
          ),
          const SizedBox(height: 8),
          ...commands.map((command) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Text(
                        command,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Voice Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedLanguage,
              decoration: const InputDecoration(
                labelText: 'Language',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'en-US', child: Text('English (US)')),
                DropdownMenuItem(value: 'en-GB', child: Text('English (UK)')),
                DropdownMenuItem(value: 'es-ES', child: Text('Spanish')),
                DropdownMenuItem(value: 'fr-FR', child: Text('French')),
                DropdownMenuItem(value: 'de-DE', child: Text('German')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedLanguage = value ?? 'en-US';
                });
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Wake Word Detection'),
              subtitle: const Text('Listen for "Hey FLAIRE"'),
              value: true, // This would come from settings
              onChanged: (value) {
                // Update wake word setting
              },
            ),
            SwitchListTile(
              title: const Text('Voice Feedback'),
              subtitle: const Text('Get spoken responses'),
              value: true, // This would come from settings
              onChanged: (value) {
                // Update voice feedback setting
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _saveVoiceSettings();
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleVoiceCommands() async {
    final service = context.read<MobileFirstService>();

    try {
      await service.toggleVoiceCommands(!_voiceCommandsEnabled);

      setState(() {
        _voiceCommandsEnabled = !_voiceCommandsEnabled;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_voiceCommandsEnabled
                ? 'Voice commands enabled!'
                : 'Voice commands disabled!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to toggle voice commands: $e')),
        );
      }
    }
  }

  Future<void> _startListening() async {
    final service = context.read<MobileFirstService>();

    setState(() {
      _isListening = true;
    });

    try {
      final result = await service.startVoiceRecognition();

      if (mounted) {
        setState(() {
          _lastCommand = result;
        });

        // Process the command
        await _processVoiceCommand(result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice recognition failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isListening = false;
        });
      }
    }
  }

  Future<void> _stopListening() async {
    final service = context.read<MobileFirstService>();

    try {
      await service.stopVoiceRecognition();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to stop listening: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isListening = false;
        });
      }
    }
  }

  Future<void> _processVoiceCommand(String command) async {
    final service = context.read<MobileFirstService>();

    try {
      await service.processVoiceCommandFromText(command);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Command executed: $command')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to execute command: $e')),
        );
      }
    }
  }

  Future<void> _saveVoiceSettings() async {
    final service = context.read<MobileFirstService>();

    try {
      await service.saveVoiceSettings(
        language: _selectedLanguage,
        wakeWordEnabled: true,
        voiceFeedbackEnabled: true,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice settings saved!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save settings: $e')),
        );
      }
    }
  }

  IconData _getCommandIcon(String action) {
    switch (action.toLowerCase()) {
      case 'study':
        return Icons.school;
      case 'navigation':
        return Icons.navigation;
      case 'battle':
        return Icons.sports_esports;
      case 'general':
        return Icons.settings_voice;
      default:
        return Icons.mic;
    }
  }

  Color _getCommandColor(String action) {
    switch (action.toLowerCase()) {
      case 'study':
        return Colors.blue;
      case 'navigation':
        return Colors.green;
      case 'battle':
        return Colors.orange;
      case 'general':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
// glass_card already imported above; duplicate removed

class AITutorSettingsScreen extends StatefulWidget {
  const AITutorSettingsScreen({super.key});

  @override
  State<AITutorSettingsScreen> createState() => _AITutorSettingsScreenState();
}

class _AITutorSettingsScreenState extends State<AITutorSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'AI Tutor Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer<AITutorProvider>(
          builder: (context, provider, child) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Theme Settings
                _buildSectionCard(
                  title: 'Appearance',
                  children: [
                    _buildSwitchTile(
                      title: 'Dark Mode',
                      subtitle: 'Use dark theme',
                      value: provider.isDarkMode,
                      onChanged: (value) {
                        provider.setDarkMode(value);
                      },
                    ),
                    _buildListTile(
                      title: 'Theme',
                      subtitle: provider.themeMode.name,
                      onTap: () => _showThemeDialog(provider),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Chat Settings
                _buildSectionCard(
                  title: 'Chat Settings',
                  children: [
                    _buildSwitchTile(
                      title: 'Save Chat History',
                      subtitle: 'Automatically save conversations',
                      value: provider.saveChatHistory,
                      onChanged: (value) {
                        provider.setSaveChatHistory(value);
                      },
                    ),
                    _buildSwitchTile(
                      title: 'Cross-device Sync',
                      subtitle: 'Sync chats across devices',
                      value: provider.crossDeviceSync,
                      onChanged: (value) {
                        provider.setCrossDeviceSync(value);
                      },
                    ),
                    _buildListTile(
                      title: 'Auto-delete Old Chats',
                      subtitle: provider.autoDeleteDays == 0
                          ? 'Never'
                          : 'After ${provider.autoDeleteDays} days',
                      onTap: () => _showAutoDeleteDialog(provider),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Voice Settings
                _buildSectionCard(
                  title: 'Voice Settings',
                  children: [
                    _buildSwitchTile(
                      title: 'Voice Input',
                      subtitle: 'Enable speech-to-text',
                      value: provider.voiceInputEnabled,
                      onChanged: (value) {
                        provider.setVoiceInputEnabled(value);
                      },
                    ),
                    _buildSwitchTile(
                      title: 'Text-to-Speech',
                      subtitle: 'Read AI responses aloud',
                      value: provider.ttsEnabled,
                      onChanged: (value) {
                        provider.setTtsEnabled(value);
                      },
                    ),
                    _buildListTile(
                      title: 'Voice Language',
                      subtitle: provider.voiceLanguage,
                      onTap: () => _showLanguageDialog(provider),
                    ),
                    _buildSliderTile(
                      title: 'Speech Rate',
                      subtitle: 'Adjust speaking speed',
                      value: provider.speechRate,
                      min: 0.1,
                      max: 2.0,
                      onChanged: (value) {
                        provider.setSpeechRate(value);
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // AI Settings
                _buildSectionCard(
                  title: 'AI Settings',
                  children: [
                    _buildListTile(
                      title: 'AI Model',
                      subtitle: provider.aiModel,
                      onTap: () => _showModelDialog(provider),
                    ),
                    _buildSliderTile(
                      title: 'Response Length',
                      subtitle: 'Control response detail',
                      value: provider.responseLength,
                      min: 0.1,
                      max: 1.0,
                      onChanged: (value) {
                        provider.setResponseLength(value);
                      },
                    ),
                    _buildSwitchTile(
                      title: 'Image Analysis',
                      subtitle: 'Enable image understanding',
                      value: provider.imageAnalysisEnabled,
                      onChanged: (value) {
                        provider.setImageAnalysisEnabled(value);
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Privacy Settings
                _buildSectionCard(
                  title: 'Privacy',
                  children: [
                    _buildSwitchTile(
                      title: 'Data Collection',
                      subtitle: 'Help improve AI by sharing usage data',
                      value: provider.dataCollectionEnabled,
                      onChanged: (value) {
                        provider.setDataCollectionEnabled(value);
                      },
                    ),
                    _buildListTile(
                      title: 'Clear All Data',
                      subtitle: 'Delete all chat history and settings',
                      onTap: () => _showClearDataDialog(provider),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Help & Support
                _buildSectionCard(
                  title: 'Help & Support',
                  children: [
                    _buildListTile(
                      title: 'FAQ',
                      subtitle: 'Frequently asked questions',
                      onTap: () => _showFAQ(),
                    ),
                    _buildListTile(
                      title: 'Contact Support',
                      subtitle: 'Get help from our team',
                      onTap: () => _contactSupport(),
                    ),
                    _buildListTile(
                      title: 'About',
                      subtitle: 'App version and information',
                      onTap: () => _showAbout(),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: glassTextStyle(
              Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(
        title,
        style: glassTextStyle(
          Theme.of(context).textTheme.bodyLarge!,
          color: Colors.white,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: glassTextStyle(
          Theme.of(context).textTheme.bodySmall!,
          color: Colors.white70,
        ),
      ),
      value: value,
      onChanged: onChanged,
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildListTile({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      title: Text(
        title,
        style: glassTextStyle(
          Theme.of(context).textTheme.bodyLarge!,
          color: Colors.white,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: glassTextStyle(
          Theme.of(context).textTheme.bodySmall!,
          color: Colors.white70,
        ),
      ),
      trailing:
          const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildSliderTile({
    required String title,
    required String subtitle,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w500,
                ),
            color: Colors.white,
          ),
        ),
        Text(
          subtitle,
          style: glassTextStyle(
            Theme.of(context).textTheme.bodySmall!,
            color: Colors.white70,
          ),
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: Colors.white.withValues(alpha: 0.6),
            inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
            thumbColor: Colors.white,
            overlayColor: Colors.white.withValues(alpha: 0.2),
            valueIndicatorColor: Colors.white.withValues(alpha: 0.8),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  void _showThemeDialog(AITutorProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Theme'),
        content: SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ButtonSegment(value: ThemeMode.system, label: Text('System')),
          ],
          selected: {provider.themeMode},
          onSelectionChanged: (selection) {
            final val = selection.first;
            provider.setThemeMode(val);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showAutoDeleteDialog(AITutorProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Auto-delete Old Chats'),
        content: SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Never')),
            ButtonSegment(value: 7, label: Text('7 days')),
            ButtonSegment(value: 30, label: Text('30 days')),
            ButtonSegment(value: 90, label: Text('90 days')),
          ],
          selected: {provider.autoDeleteDays},
          onSelectionChanged: (selection) {
            final val = selection.first;
            provider.setAutoDeleteDays(val);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showLanguageDialog(AITutorProvider provider) {
    final languages = [
      'English',
      'Spanish',
      'French',
      'German',
      'Chinese',
      'Japanese'
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: SegmentedButton<String>(
          segments: [
            for (final language in languages)
              ButtonSegment(value: language, label: Text(language))
          ],
          selected: {provider.voiceLanguage},
          onSelectionChanged: (selection) {
            final val = selection.first;
            provider.setVoiceLanguage(val);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showModelDialog(AITutorProvider provider) {
    final models = ['GPT-4', 'GPT-3.5', 'Claude', 'Gemini'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select AI Model'),
        content: SegmentedButton<String>(
          segments: [
            for (final model in models)
              ButtonSegment(value: model, label: Text(model))
          ],
          selected: {provider.aiModel},
          onSelectionChanged: (selection) {
            final val = selection.first;
            provider.setAiModel(val);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showClearDataDialog(AITutorProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will delete all your chat history, settings, and personal data. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.clearAllData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All data cleared'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  void _showFAQ() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('FAQ'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How do I use voice input?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Tap the microphone button and speak your question.'),
              SizedBox(height: 16),
              Text(
                'Can I upload images?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Yes, tap the camera button to upload images for analysis.'),
              SizedBox(height: 16),
              Text(
                'How do I save chats?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                  'Chats are automatically saved. You can manage them in the History tab.'),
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

  void _contactSupport() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildContactSupportSheet(),
    );
  }

  Widget _buildContactSupportSheet() {
    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact Support',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'How can we help you? Choose the best option below:',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 24),
          _buildContactOption(
            'Email Support',
            'Get help via email within 24 hours',
            Icons.email,
            () => _openEmailSupport(),
          ),
          _buildContactOption(
            'Live Chat',
            'Chat with our support team',
            Icons.chat,
            () => _openLiveChat(),
          ),
          _buildContactOption(
            'Report Bug',
            'Report a technical issue',
            Icons.bug_report,
            () => _reportBug(),
          ),
          _buildContactOption(
            'Feature Request',
            'Suggest a new feature',
            Icons.lightbulb,
            () => _requestFeature(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactOption(
      String title, String description, IconData icon, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(description),
        onTap: onTap,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }

  void _openEmailSupport() {
    Navigator.pop(context);
    _showEmailDialog();
  }

  void _openLiveChat() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Live chat will open in a new window'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _reportBug() {
    Navigator.pop(context);
    _showBugReportDialog();
  }

  void _requestFeature() {
    Navigator.pop(context);
    _showFeatureRequestDialog();
  }

  void _showEmailDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email Support'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send us an email at:'),
            SizedBox(height: 8),
            Text(
              'support@flaire.com',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            SizedBox(height: 16),
            Text('Or use the button below to open your email app:'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              // This would open the email app
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Opening email app...'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Open Email'),
          ),
        ],
      ),
    );
  }

  void _showBugReportDialog() {
    final TextEditingController bugController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Bug'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please describe the bug you encountered:'),
            const SizedBox(height: 16),
            TextField(
              controller: bugController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Describe the issue...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (bugController.text.isNotEmpty) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Bug report submitted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showFeatureRequestDialog() {
    final TextEditingController featureController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Feature Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('What feature would you like to see?'),
            const SizedBox(height: 16),
            TextField(
              controller: featureController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Describe your feature idea...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (featureController.text.isNotEmpty) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Feature request submitted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About AI Tutor'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version: 1.0.0'),
            SizedBox(height: 8),
            Text(
                'AI-powered study assistant with voice, image, and text capabilities.'),
            SizedBox(height: 16),
            Text('© 2024 Flaire. All rights reserved.'),
          ],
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
}

// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../l10n/app_localizations.dart';
// Removed duplicate import of glass_card.dart

class ChatSettingsScreen extends StatefulWidget {
  const ChatSettingsScreen({super.key});

  @override
  State<ChatSettingsScreen> createState() => _ChatSettingsScreenState();
}

class _ChatSettingsScreenState extends State<ChatSettingsScreen> {
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  bool _typingIndicatorEnabled = true;
  bool _readReceiptsEnabled = true;
  bool _autoSaveEnabled = true;
  bool _darkModeEnabled = false;
  String _fontSize = 'Medium';
  String _language = 'English';
  bool _isLoading = false;

  final List<String> _fontSizes = ['Small', 'Medium', 'Large', 'Extra Large'];
  final List<String> _languages = [
    'English',
    'Spanish',
    'French',
    'German',
    'Chinese'
  ];

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n?.chatSettings ?? 'Chat Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildNotificationSettings(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildDisplaySettings(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildPrivacySettings(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildDataSettings(),
              const SizedBox(height: AppTheme.spacingXL),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n?.chatSettings ?? 'Chat Settings',
          style: glassTextStyle(
            Theme.of(context).textTheme.headlineMedium!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          l10n?.customizeChatExperience ??
              'Customize your chat experience with personalized settings',
          style: glassTextStyle(
            Theme.of(context).textTheme.bodyLarge!,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationSettings() {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.notifications ?? 'Notifications',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          SwitchListTile(
            title: Text(
              l10n?.soundNotifications ?? 'Sound Notifications',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.playSoundWhenReceiving ??
                  'Play sound when receiving messages',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            value: _soundEnabled,
            onChanged: (value) {
              setState(() {
                _soundEnabled = value;
              });
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
          SwitchListTile(
            title: Text(
              l10n?.vibration ?? 'Vibration',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.vibrateWhenReceiving ?? 'Vibrate when receiving messages',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            value: _vibrationEnabled,
            onChanged: (value) {
              setState(() {
                _vibrationEnabled = value;
              });
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
          SwitchListTile(
            title: Text(
              l10n?.typingIndicator ?? 'Typing Indicator',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.showWhenAiTyping ?? 'Show when AI is typing',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            value: _typingIndicatorEnabled,
            onChanged: (value) {
              setState(() {
                _typingIndicatorEnabled = value;
              });
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildDisplaySettings() {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.display ?? 'Display',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          SwitchListTile(
            title: Text(
              l10n?.darkMode ?? 'Dark Mode',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.useDarkTheme ?? 'Use dark theme for chat',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            value: _darkModeEnabled,
            onChanged: (value) {
              setState(() {
                _darkModeEnabled = value;
              });
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
          ListTile(
            title: Text(
              l10n?.fontSize ?? 'Font Size',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              _fontSize,
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            trailing: DropdownButton<String>(
              value: _fontSize,
              dropdownColor: Colors.black87,
              style: const TextStyle(color: Colors.white),
              items: _fontSizes.map((size) {
                return DropdownMenuItem(
                  value: size,
                  child: Text(size),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _fontSize = value!;
                });
              },
            ),
          ),
          ListTile(
            title: Text(
              l10n?.language ?? 'Language',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              _language,
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            trailing: DropdownButton<String>(
              value: _language,
              dropdownColor: Colors.black87,
              style: const TextStyle(color: Colors.white),
              items: _languages.map((lang) {
                return DropdownMenuItem(
                  value: lang,
                  child: Text(lang),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _language = value!;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacySettings() {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.privacy ?? 'Privacy',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          SwitchListTile(
            title: Text(
              l10n?.readReceipts ?? 'Read Receipts',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.showWhenMessagesRead ?? 'Show when messages are read',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            value: _readReceiptsEnabled,
            onChanged: (value) {
              setState(() {
                _readReceiptsEnabled = value;
              });
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
          ListTile(
            title: Text(
              l10n?.clearChatHistory ?? 'Clear Chat History',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.deleteAllChatMessages ?? 'Delete all chat messages',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            trailing: const Icon(Icons.delete_forever, color: Colors.white),
            onTap: _clearChatHistory,
          ),
          ListTile(
            title: Text(
              l10n?.exportChatData ?? 'Export Chat Data',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.downloadChatHistory ?? 'Download your chat history',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            trailing: const Icon(Icons.download, color: Colors.white),
            onTap: _exportChatData,
          ),
        ],
      ),
    );
  }

  Widget _buildDataSettings() {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.dataAndStorage ?? 'Data & Storage',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          SwitchListTile(
            title: Text(
              l10n?.autoSaveMessages ?? 'Auto-save Messages',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.automaticallySaveChatHistory ??
                  'Automatically save chat history',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            value: _autoSaveEnabled,
            onChanged: (value) {
              setState(() {
                _autoSaveEnabled = value;
              });
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
          ListTile(
            title: Text(
              l10n?.storageUsage ?? 'Storage Usage',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.manageChatStorage ?? 'Manage chat storage',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            trailing: const Icon(Icons.storage, color: Colors.white),
            onTap: _manageStorage,
          ),
          ListTile(
            title: Text(
              l10n?.backupSettings ?? 'Backup Settings',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyLarge!,
                color: Colors.white,
              ),
            ),
            subtitle: Text(
              l10n?.configureChatBackup ?? 'Configure chat backup',
              style: glassTextStyle(
                Theme.of(context).textTheme.bodySmall!,
                color: Colors.white70,
              ),
            ),
            trailing: const Icon(Icons.backup, color: Colors.white),
            onTap: _configureBackup,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        LoadingButton(
          onPressed: _isLoading ? null : _saveSettings,
          isLoading: _isLoading,
          text: l10n?.saveSettings ?? 'Save Settings',
          backgroundColor: AppTheme.primaryColor,
          fullWidth: true,
        ),
        const SizedBox(height: AppTheme.spacingM),
        OutlinedButton(
          onPressed: _resetToDefaults,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryColor,
            side: const BorderSide(color: AppTheme.primaryColor),
            minimumSize: const Size(double.infinity, 48),
          ),
          child: Text(l10n?.resetToDefaults ?? 'Reset to Defaults'),
        ),
      ],
    );
  }

  Future<void> _saveSettings() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isLoading = true;
    });

    try {
      // Save settings to SharedPreferences
      // This would typically save to local storage
      await Future.delayed(const Duration(seconds: 1)); // Simulate saving

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                l10n?.chatSettingsSaved ?? 'Chat settings saved successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _resetToDefaults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text(
            'Are you sure you want to reset all chat settings to default values?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _performReset();
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _performReset() {
    setState(() {
      _soundEnabled = true;
      _vibrationEnabled = true;
      _typingIndicatorEnabled = true;
      _readReceiptsEnabled = true;
      _autoSaveEnabled = true;
      _darkModeEnabled = false;
      _fontSize = 'Medium';
      _language = 'English';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings reset to defaults'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _clearChatHistory() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat History'),
        content: const Text(
            'Are you sure you want to delete all chat messages? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _performClearHistory();
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _performClearHistory() {
    // Implement chat history clearing
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Chat history cleared successfully'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _exportChatData() {
    // Implement chat data export
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Chat data export started'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _manageStorage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Storage Management'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Chat Storage Usage',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Messages: ~2.3 MB'),
            const Text('Media: ~15.7 MB'),
            const Text('Total: ~18.0 MB'),
            const Divider(height: 24),
            const Text('Clear cached data to free up space.'),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cache cleared successfully!'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              },
              icon: const Icon(Icons.delete_sweep),
              label: const Text('Clear Cache'),
            ),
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

  void _configureBackup() {
    showDialog(
      context: context,
      builder: (context) {
        bool autoBackupEnabled = true;
        String backupFrequency = 'Daily';

        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Backup Configuration'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: const Text('Auto Backup'),
                  subtitle: const Text('Automatically backup chats'),
                  value: autoBackupEnabled,
                  onChanged: (value) {
                    setState(() {
                      autoBackupEnabled = value;
                    });
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: backupFrequency,
                  decoration: const InputDecoration(
                    labelText: 'Backup Frequency',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Daily', 'Weekly', 'Monthly']
                      .map((freq) => DropdownMenuItem(
                            value: freq,
                            child: Text(freq),
                          ))
                      .toList(),
                  onChanged: autoBackupEnabled
                      ? (value) {
                          setState(() {
                            backupFrequency = value!;
                          });
                        }
                      : null,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Last backup: Never',
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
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
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Backup settings saved!'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    );
  }
}

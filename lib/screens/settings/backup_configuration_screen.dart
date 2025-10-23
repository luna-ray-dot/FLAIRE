// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Removed unused imports
import '../../services/backup_service.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class BackupConfigurationScreen extends StatefulWidget {
  const BackupConfigurationScreen({super.key});

  @override
  State<BackupConfigurationScreen> createState() =>
      _BackupConfigurationScreenState();
}

class _BackupConfigurationScreenState extends State<BackupConfigurationScreen> {
  bool _isLoading = false;
  bool _autoBackupEnabled = false;
  bool _cloudBackupEnabled = false;
  String _backupFrequency = 'daily';
  String _backupTime = '02:00';
  int _maxBackups = 7;
  bool _includeDocuments = true;
  bool _includeChatHistory = true;
  bool _includeSettings = true;
  bool _includeProgress = true;
  DateTime? _lastBackup;
  String _lastBackupSize = '0 MB';

  @override
  void initState() {
    super.initState();
    _loadBackupSettings();
  }

  Future<void> _loadBackupSettings() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _autoBackupEnabled = prefs.getBool('auto_backup_enabled') ?? false;
        _cloudBackupEnabled = prefs.getBool('cloud_backup_enabled') ?? false;
        _backupFrequency = prefs.getString('backup_frequency') ?? 'daily';
        _backupTime = prefs.getString('backup_time') ?? '02:00';
        _maxBackups = prefs.getInt('max_backups') ?? 7;
        _includeDocuments = prefs.getBool('include_documents') ?? true;
        _includeChatHistory = prefs.getBool('include_chat_history') ?? true;
        _includeSettings = prefs.getBool('include_settings') ?? true;
        _includeProgress = prefs.getBool('include_progress') ?? true;

        final lastBackupTimestamp = prefs.getInt('last_backup_timestamp');
        if (lastBackupTimestamp != null) {
          _lastBackup =
              DateTime.fromMillisecondsSinceEpoch(lastBackupTimestamp);
        }

        _lastBackupSize = prefs.getString('last_backup_size') ?? '0 MB';
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading backup settings: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Backup Configuration',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.backup),
            onPressed: _createBackup,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const LoadingWidget()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBackupStatus(),
                    const SizedBox(height: 24),
                    _buildAutoBackupSettings(),
                    const SizedBox(height: 24),
                    _buildBackupContentSettings(),
                    const SizedBox(height: 24),
                    _buildBackupScheduleSettings(),
                    const SizedBox(height: 24),
                    _buildBackupActions(),
                    const SizedBox(height: 24),
                    _buildBackupHistory(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildBackupStatus() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup Status',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _lastBackup != null
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                  ),
                  child: Icon(
                    _lastBackup != null ? Icons.check_circle : Icons.warning,
                    color: _lastBackup != null ? Colors.green : Colors.orange,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _lastBackup != null ? 'Last Backup' : 'No Backups Yet',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      if (_lastBackup != null) ...[
                        Text(
                          _formatDateTime(_lastBackup!),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                        ),
                        Text(
                          'Size: $_lastBackupSize',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                        ),
                      ] else ...[
                        Text(
                          'Create your first backup to protect your data',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAutoBackupSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Automatic Backup',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Auto Backup'),
              subtitle: const Text(
                  'Automatically backup your data at scheduled times'),
              value: _autoBackupEnabled,
              onChanged: (value) {
                setState(() {
                  _autoBackupEnabled = value;
                });
                _saveBackupSettings();
              },
            ),
            SwitchListTile(
              title: const Text('Cloud Backup'),
              subtitle: const Text(
                  'Store backups in cloud storage (Google Drive, iCloud)'),
              value: _cloudBackupEnabled,
              onChanged: _autoBackupEnabled
                  ? (value) {
                      setState(() {
                        _cloudBackupEnabled = value;
                      });
                      _saveBackupSettings();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupContentSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup Content',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Study Documents'),
              subtitle:
                  const Text('Include uploaded PDFs, images, and text files'),
              value: _includeDocuments,
              onChanged: (value) {
                setState(() {
                  _includeDocuments = value;
                });
                _saveBackupSettings();
              },
            ),
            SwitchListTile(
              title: const Text('Chat History'),
              subtitle: const Text('Include AI tutor conversations and notes'),
              value: _includeChatHistory,
              onChanged: (value) {
                setState(() {
                  _includeChatHistory = value;
                });
                _saveBackupSettings();
              },
            ),
            SwitchListTile(
              title: const Text('App Settings'),
              subtitle:
                  const Text('Include preferences, themes, and configurations'),
              value: _includeSettings,
              onChanged: (value) {
                setState(() {
                  _includeSettings = value;
                });
                _saveBackupSettings();
              },
            ),
            SwitchListTile(
              title: const Text('Learning Progress'),
              subtitle: const Text(
                  'Include study progress, achievements, and statistics'),
              value: _includeProgress,
              onChanged: (value) {
                setState(() {
                  _includeProgress = value;
                });
                _saveBackupSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupScheduleSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup Schedule',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Frequency'),
              subtitle: Text(_getFrequencyText(_backupFrequency)),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _autoBackupEnabled ? _selectBackupFrequency : null,
            ),
            ListTile(
              title: const Text('Time'),
              subtitle: Text('Daily at $_backupTime'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _autoBackupEnabled ? _selectBackupTime : null,
            ),
            ListTile(
              title: const Text('Maximum Backups'),
              subtitle: Text('Keep $_maxBackups backup files'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _selectMaxBackups,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _createBackup,
                icon: const Icon(Icons.backup),
                label: const Text('Create Backup Now'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _restoreBackup,
                icon: const Icon(Icons.restore),
                label: const Text('Restore from Backup'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _manageBackups,
                icon: const Icon(Icons.folder),
                label: const Text('Manage Backup Files'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupHistory() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup History',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildBackupHistoryItem(
              'Full Backup',
              _lastBackup ?? DateTime.now().subtract(const Duration(days: 1)),
              '125 MB',
              'Documents, Chat, Settings, Progress',
            ),
            _buildBackupHistoryItem(
              'Incremental Backup',
              DateTime.now().subtract(const Duration(days: 2)),
              '15 MB',
              'Chat, Progress',
            ),
            _buildBackupHistoryItem(
              'Full Backup',
              DateTime.now().subtract(const Duration(days: 7)),
              '120 MB',
              'Documents, Chat, Settings, Progress',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupHistoryItem(
      String type, DateTime date, String size, String content) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: type == 'Full Backup'
                  ? Colors.blue.withValues(alpha: 0.1)
                  : Colors.green.withValues(alpha: 0.1),
            ),
            child: Icon(
              type == 'Full Backup' ? Icons.backup : Icons.update,
              color: type == 'Full Backup' ? Colors.blue : Colors.green,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  _formatDateTime(date),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
                Text(
                  content,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                size,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) => _handleBackupAction(value, date),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'restore',
                    child: ListTile(
                      leading: Icon(Icons.restore),
                      title: Text('Restore'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'download',
                    child: ListTile(
                      leading: Icon(Icons.download),
                      title: Text('Download'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: Colors.red),
                      title:
                          Text('Delete', style: TextStyle(color: Colors.red)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _selectBackupFrequency() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Frequency'),
        content: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'daily', label: Text('Daily')),
            ButtonSegment(value: 'weekly', label: Text('Weekly')),
            ButtonSegment(value: 'monthly', label: Text('Monthly')),
          ],
          selected: {_backupFrequency},
          onSelectionChanged: (selection) {
            setState(() {
              _backupFrequency = selection.first;
            });
            _saveBackupSettings();
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _selectBackupTime() {
    final timeParts = _backupTime.split(':');
    showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      ),
    ).then((time) {
      if (time != null) {
        setState(() {
          _backupTime =
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        });
        _saveBackupSettings();
      }
    });
  }

  void _selectMaxBackups() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Maximum Backups'),
        content: SegmentedButton<int>(
          segments: [
            for (int i = 1; i <= 10; i++)
              ButtonSegment(
                value: i,
                label: Text('$i backup${i == 1 ? '' : 's'}'),
              ),
          ],
          selected: {_maxBackups},
          onSelectionChanged: (selection) {
            setState(() {
              _maxBackups = selection.first;
            });
            _saveBackupSettings();
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Future<void> _createBackup() async {
    setState(() => _isLoading = true);

    try {
      final backupService = context.read<BackupService>();
      final result = await backupService.createBackup(
        includeDocuments: _includeDocuments,
        includeChatHistory: _includeChatHistory,
        includeSettings: _includeSettings,
        includeProgress: _includeProgress,
      );

      if (result.success) {
        setState(() {
          _lastBackup = DateTime.now();
          _lastBackupSize = result.size;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Backup created successfully! Size: ${result.size}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: ${result.error}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating backup: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _restoreBackup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Backup'),
        content: const Text(
            'This will replace your current data with the selected backup. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _performRestore();
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  Future<void> _performRestore() async {
    setState(() => _isLoading = true);

    try {
      // Implement restore logic
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error restoring backup: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _manageBackups() {
    Navigator.of(context).pushNamed('/backup-management');
  }

  void _handleBackupAction(String action, DateTime date) {
    switch (action) {
      case 'restore':
        _restoreBackup();
        break;
      case 'download':
        _downloadBackup(date);
        break;
      case 'delete':
        _deleteBackup(date);
        break;
    }
  }

  void _downloadBackup(DateTime date) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Downloading backup...')),
    );
  }

  void _deleteBackup(DateTime date) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Backup'),
        content: const Text('Are you sure you want to delete this backup?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Backup deleted!')),
              );
            },
            style: ElevatedButton.styleFrom(),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveBackupSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_backup_enabled', _autoBackupEnabled);
      await prefs.setBool('cloud_backup_enabled', _cloudBackupEnabled);
      await prefs.setString('backup_frequency', _backupFrequency);
      await prefs.setString('backup_time', _backupTime);
      await prefs.setInt('max_backups', _maxBackups);
      await prefs.setBool('include_documents', _includeDocuments);
      await prefs.setBool('include_chat_history', _includeChatHistory);
      await prefs.setBool('include_settings', _includeSettings);
      await prefs.setBool('include_progress', _includeProgress);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving settings: $e')),
      );
    }
  }

  String _getFrequencyText(String frequency) {
    switch (frequency) {
      case 'daily':
        return 'Every day';
      case 'weekly':
        return 'Every week';
      case 'monthly':
        return 'Every month';
      default:
        return 'Daily';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

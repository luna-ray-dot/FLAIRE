// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/logger.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/offline_service.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/study_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';

class OfflineModeScreen extends StatefulWidget {
  const OfflineModeScreen({super.key});

  @override
  State<OfflineModeScreen> createState() => _OfflineModeScreenState();
}

class _OfflineModeScreenState extends State<OfflineModeScreen> {
  bool _isOfflineModeEnabled = false;
  bool _autoSyncEnabled = true;
  bool _downloadForOffline = true;
  int _maxOfflineStorage = 500; // MB
  bool _isLoading = false;
  bool _isOnline = true;
  List<String> _offlineContent = [];
  late OfflineService _offlineService;
  Map<String, dynamic> _offlineSummary = {};

  @override
  void initState() {
    super.initState();
    _offlineService = OfflineService();
    _loadOfflineSettings();
    _checkConnectivity();
    _loadOfflineContent();
  }

  Future<void> _loadOfflineSettings() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _isOfflineModeEnabled = prefs.getBool('offline_mode_enabled') ?? false;
        _autoSyncEnabled = prefs.getBool('auto_sync_enabled') ?? true;
        _downloadForOffline = prefs.getBool('download_for_offline') ?? true;
        _maxOfflineStorage = prefs.getInt('max_offline_storage') ?? 500;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading offline settings: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _checkConnectivity() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    setState(() {
      _isOnline = connectivityResult != ConnectivityResult.none;
    });
  }

  Future<void> _loadOfflineContent() async {
    try {
      final initResult = await _offlineService.initialize();
      if (initResult.isError) {
        throw Exception(initResult.errorMessage);
      }
      final summary = _offlineService.getOfflineContentSummary();

      setState(() {
        _offlineSummary = summary;
        _offlineContent = _buildOfflineContentList(summary);
      });
    } catch (e) {
      Logger.error('Error loading offline content: $e');
      setState(() {
        _offlineContent = [];
        _offlineSummary = {};
      });
    }
  }

  List<String> _buildOfflineContentList(Map<String, dynamic> summary) {
    final List<String> content = [];

    final subjects = summary['subjects'] as List<dynamic>? ?? [];

    for (final subjectId in subjects) {
      // Placeholder representation until detailed helpers are added
      content.add('$subjectId - offline items');
    }

    return content;
  }

  Future<void> _saveOfflineSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('offline_mode_enabled', _isOfflineModeEnabled);
      await prefs.setBool('auto_sync_enabled', _autoSyncEnabled);
      await prefs.setBool('download_for_offline', _downloadForOffline);
      await prefs.setInt('max_offline_storage', _maxOfflineStorage);

      // Update offline service settings
      await _offlineService.setOfflineModeEnabled(_isOfflineModeEnabled);
      await _offlineService.setAutoSyncEnabled(_autoSyncEnabled);
    } catch (e) {
      Logger.error('Error saving offline settings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Offline Mode',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: Icon(_isOnline ? Icons.wifi : Icons.wifi_off),
            onPressed: _checkConnectivity,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Connection Status
                    Card(
                      color: _isOnline
                          ? AppTheme.successColor.withValues(alpha: 0.1)
                          : Colors.orange.withValues(alpha: 0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              _isOnline ? Icons.wifi : Icons.wifi_off,
                              color: _isOnline
                                  ? AppTheme.successColor
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _isOnline
                                  ? 'Connected to Internet'
                                  : 'Offline Mode Active',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _isOnline
                                    ? AppTheme.successColor
                                    : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Offline Mode Settings
                    const Text(
                      'Offline Mode Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Enable Offline Mode
                    Card(
                      child: SwitchListTile(
                        title: const Text('Enable Offline Mode'),
                        subtitle: const Text(
                            'Allow app to work without internet connection'),
                        value: _isOfflineModeEnabled,
                        onChanged: (value) {
                          setState(() => _isOfflineModeEnabled = value);
                          _saveOfflineSettings();
                        },
                      ),
                    ),

                    // Auto Sync
                    Card(
                      child: SwitchListTile(
                        title: const Text('Auto Sync'),
                        subtitle:
                            const Text('Automatically sync data when online'),
                        value: _autoSyncEnabled,
                        onChanged: _isOfflineModeEnabled
                            ? (value) {
                                setState(() => _autoSyncEnabled = value);
                                _saveOfflineSettings();
                              }
                            : null,
                      ),
                    ),

                    // Download for Offline
                    Card(
                      child: SwitchListTile(
                        title: const Text('Download for Offline'),
                        subtitle: const Text(
                            'Automatically download content for offline use'),
                        value: _downloadForOffline,
                        onChanged: _isOfflineModeEnabled
                            ? (value) {
                                setState(() => _downloadForOffline = value);
                                _saveOfflineSettings();
                              }
                            : null,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Storage Settings
                    const Text(
                      'Storage Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Maximum Offline Storage: $_maxOfflineStorage MB',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Slider(
                              value: _maxOfflineStorage.toDouble(),
                              min: 100,
                              max: 2000,
                              divisions: 19,
                              label: '$_maxOfflineStorage MB',
                              onChanged: _isOfflineModeEnabled
                                  ? (value) {
                                      setState(() =>
                                          _maxOfflineStorage = value.round());
                                      _saveOfflineSettings();
                                    }
                                  : null,
                            ),
                            const Text(
                              'Adjust how much storage space to use for offline content',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Offline Content
                    const Text(
                      'Offline Content',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_offlineContent.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              Icon(
                                Icons.cloud_off,
                                size: 64,
                                color: context.textSecondary,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No offline content available',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: context.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Enable offline mode and download content to study without internet',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: context.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ..._offlineContent.map((content) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(Icons.download_done),
                              title: Text(content),
                              trailing: IconButton(
                                icon: Icon(Icons.delete,
                                    color: AppTheme.errorColor),
                                onPressed: () => _removeOfflineContent(content),
                              ),
                            ),
                          )),

                    const SizedBox(height: 24),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isOfflineModeEnabled
                                ? _downloadAllContent
                                : null,
                            icon: const Icon(Icons.download),
                            label: const Text('Download All'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _offlineContent.isNotEmpty
                                ? _clearAllOfflineContent
                                : null,
                            icon: const Icon(Icons.delete_sweep),
                            label: const Text('Clear All'),
                            style: ElevatedButton.styleFrom(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Storage Information
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Storage Information',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            FutureBuilder<int>(
                              future: _offlineService.getOfflineStorageSize(),
                              builder: (context, snapshot) {
                                final size = snapshot.data ?? 0;
                                final sizeMB =
                                    (size / 1024 / 1024).toStringAsFixed(2);
                                return Text('Offline storage used: $sizeMB MB');
                              },
                            ),
                            Text(
                                'Total items: ${_offlineSummary['totalItems'] ?? 0}'),
                            Text(
                                'Pending sync: ${_offlineSummary['pendingSync'] ?? 0} items'),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Sync Status
                    if (_isOfflineModeEnabled && _autoSyncEnabled)
                      Card(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sync Status',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              const Text('Last sync: 2 hours ago'),
                              Text(
                                  'Pending sync: ${_offlineSummary['pendingSync'] ?? 0} items'),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: _isOnline ? _manualSync : null,
                                child: const Text('Sync Now'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  void _removeOfflineContent(String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Offline Content'),
        content: Text(
            'Are you sure you want to remove "$content" from offline storage?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _offlineContent.remove(content);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Content removed from offline storage')),
              );
            },
            style: ElevatedButton.styleFrom(),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadAllContent() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);

      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      // Get all subject IDs from typed subjects
      final subjectIds = studyProvider.subjects.map((s) => s.id).toList();

      if (subjectIds.isEmpty) {
        throw Exception('No subjects available to download');
      }

      // Download content for offline use
      final result = await _offlineService.downloadContentForOffline(
        userId: authProvider.user!.id,
        subjectIds: subjectIds,
      );

      if (result['success'] == true) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
                content: Text(
                    'Downloaded ${result['totalFlashcards']} flashcards and ${result['totalDocuments']} documents for offline use')),
          );
          await _loadOfflineContent();
        }
      } else {
        throw Exception(result['error']);
      }
    } catch (e) {
      Logger.error('Error downloading content: $e');
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Error downloading content: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _clearAllOfflineContent() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Offline Content'),
        content: const Text(
          'This will remove all downloaded content from offline storage. You will need to download it again to use offline.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              nav.pop();
              setState(() => _isLoading = true);

              try {
                await _offlineService.clearOfflineData();
                setState(() {
                  _offlineContent.clear();
                  _offlineSummary = {};
                });

                if (mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                        content: Text('All offline content cleared')),
                  );
                }
              } catch (e) {
                Logger.error('Error clearing offline content: $e');
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                        content: Text(
                            'Error clearing offline content: ${e.toString()}')),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() => _isLoading = false);
                }
              }
            },
            style: ElevatedButton.styleFrom(),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  Future<void> _manualSync() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);

    try {
      final result = await _offlineService.syncOfflineData();

      if (result['success'] == true) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                  'Sync completed: ${result['syncedItems']} items synced, ${result['failedItems']} failed'),
              backgroundColor: result['failedItems'] > 0
                  ? Colors.orange
                  : AppTheme.successColor,
            ),
          );
          await _loadOfflineContent();
        }
      } else {
        throw Exception(result['error']);
      }
    } catch (e) {
      Logger.error('Error syncing: $e');
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Error syncing: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

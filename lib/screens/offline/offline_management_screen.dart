// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/offline_mode_service.dart';
import '../../models/offline_data.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class OfflineManagementScreen extends StatefulWidget {
  const OfflineManagementScreen({super.key});

  @override
  State<OfflineManagementScreen> createState() =>
      _OfflineManagementScreenState();
}

class _OfflineManagementScreenState extends State<OfflineManagementScreen> {
  late OfflineModeService _offlineService;
  OfflineModeStatus _status = OfflineModeStatus(
    isOfflineMode: false,
    sessionCount: 0,
    documentCount: 0,
    unsyncedSessions: 0,
    unsyncedDocuments: 0,
    lastSyncTime: DateTime.now(),
  );
  OfflineStorageUsage _storageUsage = OfflineStorageUsage.empty();
  List<OfflineStudySession> _offlineSessions = [];
  List<OfflineDocument> _offlineDocuments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _offlineService = context.read<OfflineModeService>();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final status = _offlineService.getOfflineModeStatus();
      final storageUsage = await _offlineService.getOfflineStorageUsage();
      final sessions = _offlineService.getOfflineStudySessions();
      final documents = _offlineService.getOfflineDocuments();

      setState(() {
        _status = status;
        _storageUsage = storageUsage;
        _offlineSessions = sessions;
        _offlineDocuments = documents;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Failed to load offline data');
    }
  }

  Future<void> _toggleOfflineMode() async {
    try {
      if (_status.isOfflineMode) {
        await _offlineService.disableOfflineMode();
      } else {
        await _offlineService.enableOfflineMode();
      }
      _loadData();
      _showSuccessSnackBar(_status.isOfflineMode
          ? 'Offline mode disabled'
          : 'Offline mode enabled');
    } catch (e) {
      _showErrorSnackBar('Failed to toggle offline mode');
    }
  }

  Future<void> _clearOfflineData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Offline Data'),
        content: const Text(
            'Are you sure you want to clear all offline data? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      try {
        await _offlineService.clearOfflineData();
        _loadData();
        _showSuccessSnackBar('Offline data cleared successfully');
      } catch (e) {
        _showErrorSnackBar('Failed to clear offline data');
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message)
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message)
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Offline Management',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh Data',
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

            _buildOfflineStatusCard(),
            const SizedBox(height: 16),
            _buildStorageUsageCard(),
            const SizedBox(height: 16),
            _buildOfflineSessionsCard(),
            const SizedBox(height: 16),
            _buildOfflineDocumentsCard(),
            const SizedBox(height: 16),
            _buildManagementActionsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineStatusCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Offline Mode Status',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Switch(
                    value: _status.isOfflineMode,
                    onChanged: (_) => _toggleOfflineMode(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatusItem(
                      'Sessions',
                      _status.sessionCount.toString(),
                      Icons.school,
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusItem(
                      'Documents',
                      _status.documentCount.toString(),
                      Icons.description,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatusItem(
                      'Unsynced Sessions',
                      _status.unsyncedSessions.toString(),
                      Icons.sync_problem,
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusItem(
                      'Unsynced Documents',
                      _status.unsyncedDocuments.toString(),
                      Icons.sync_problem,
                      Colors.red,
                    ),
                  ),
                ],
              ),
              if (_status.hasUnsyncedData) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning, color: Colors.orange),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You have unsynced data. Sync when online to avoid data loss.',
                          style: TextStyle(color: Colors.orange),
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

  Widget _buildStatusItem(
      String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: const TextStyle(fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStorageUsageCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Storage Usage',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatusItem(
                      'Total Size',
                      _storageUsage.formattedSize,
                      Icons.storage,
                      Colors.purple,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusItem(
                      'Sessions',
                      _storageUsage.sessionCount.toString(),
                      Icons.school,
                      Colors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatusItem(
                      'Documents',
                      _storageUsage.documentCount.toString(),
                      Icons.description,
                      Colors.green,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusItem(
                      'Last Updated',
                      _formatDate(_storageUsage.lastUpdated),
                      Icons.update,
                      Colors.orange,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfflineSessionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Offline Study Sessions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_offlineSessions.isEmpty)
                const Center(
                  child: Text('No offline study sessions yet.'),
                )
              else
                ..._offlineSessions.map(
                  (session) => ListTile(
                    title: Text(session.title ?? session.subject),
                    subtitle: Text(
                      'Started: ${formatDate(session.startTime)}\n'
                      'Questions: ${session.questionIds?.length ?? 0}\n'
                      'Completed: ${(session.isCompleted ?? false) ? 'Yes' : 'No'}\n'
                      'Synced: ${session.isSynced ? 'Yes' : 'No'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!session.isSynced)
                          const Icon(Icons.sync_problem, color: Colors.orange),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            try {
                              await _offlineService
                                  .deleteOfflineStudySession(session.id);
                              _showSuccessSnackBar('Session deleted');
                              _loadData();
                            } catch (e) {
                              _showErrorSnackBar('Failed to delete session');
                            }
                          },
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

  Widget _buildOfflineDocumentsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Offline Documents',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_offlineDocuments.isEmpty)
                const Center(
                  child: Text('No offline documents yet.'),
                )
              else
                ..._offlineDocuments.map(
                  (document) => ListTile(
                    title: Text(document.title),
                    subtitle: Text(
                      'Downloaded: ${formatDate(document.downloadedAt)}\n'
                      'Synced: ${document.isSynced ? 'Yes' : 'No'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!document.isSynced)
                          const Icon(Icons.sync_problem, color: Colors.orange),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            try {
                              await _offlineService
                                  .deleteOfflineDocument(document.id);
                              _showSuccessSnackBar('Document deleted');
                              _loadData();
                            } catch (e) {
                              _showErrorSnackBar('Failed to delete document');
                            }
                          },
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

  Widget _buildManagementActionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Management Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _offlineService.createOfflineStudySession(
                      userId: 'current_user',
                      title: 'Sample Offline Session',
                      questionIds: ['q1', 'q2', 'q3'],
                    );
                    _showSuccessSnackBar('Sample offline session created');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to create offline session');
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Create Sample Session'),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _offlineService.downloadDocumentForOffline(
                      documentId: 'sample_doc',
                      userId: 'current_user',
                      title: 'Sample Document',
                      content:
                          'This is a sample document content for offline access.',
                    );
                    _showSuccessSnackBar('Sample document downloaded');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to download document');
                  }
                },
                icon: const Icon(Icons.download),
                label: const Text('Download Sample Document'),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _clearOfflineData,
                icon: const Icon(Icons.clear_all),
                label: const Text('Clear All Offline Data'),
                style: ElevatedButton.styleFrom(
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

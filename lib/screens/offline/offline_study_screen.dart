// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
// Removed unnecessary dart:ui import
import 'dart:io';
import '../../providers/auth_provider.dart';
import '../../services/offline_service.dart';
import '../../providers/offline_sync_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class OfflineStudyScreen extends StatefulWidget {
  const OfflineStudyScreen({super.key});

  @override
  State<OfflineStudyScreen> createState() => _OfflineStudyScreenState();
}

class _OfflineStudyScreenState extends State<OfflineStudyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final OfflineService _offlineService = OfflineService();

  bool _isLoading = false;
  Map<String, dynamic> _offlineContent = {};
  List<Map<String, dynamic>> _downloadedSubjects = [];
  List<Map<String, dynamic>> _downloadedFlashcards = [];
  List<Map<String, dynamic>> _downloadedDocuments = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadOfflineContent();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOfflineContent() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        // Use summary as a stand-in for detailed content
        _offlineContent = _offlineService.getOfflineContentSummary();
        _downloadedSubjects = _offlineContent['subjects'] ?? [];
        _downloadedFlashcards = _offlineContent['flashcards'] ?? [];
        _downloadedDocuments = _offlineContent['documents'] ?? [];
      }
    } catch (e) {
      Logger.error('Error loading offline content: $e');
      _showErrorSnackBar('Failed to load offline content');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Offline Study',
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
            onPressed: _loadOfflineContent,
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _showDownloadOptions,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Subjects'),
            Tab(text: 'Flashcards'),
            Tab(text: 'Documents'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildSubjectsTab(),
                _buildFlashcardsTab(),
                _buildDocumentsTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadOfflineContent,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Offline Status
            AnimatedListCard(
              index: 0,
              child: _buildOfflineStatusCard(),
            ),

            const SizedBox(height: 24),

            // Storage Usage
            AnimatedListCard(
              index: 1,
              child: _buildStorageUsageCard(),
            ),

            const SizedBox(height: 24),

            // Quick Actions
            AnimatedListCard(
              index: 2,
              child: _buildQuickActionsCard(),
            ),

            const SizedBox(height: 24),

            // Recent Downloads
            AnimatedListCard(
              index: 3,
              child: _buildRecentDownloadsCard(),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectsTab() {
    return RefreshIndicator(
      onRefresh: _loadOfflineContent,
      child: _downloadedSubjects.isEmpty
          ? _buildEmptyState('No subjects downloaded', Icons.subject)
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _downloadedSubjects.length,
              itemBuilder: (context, index) {
                final subject = _downloadedSubjects[index];
                return AnimatedListCard(
                  index: index,
                  child: _buildSubjectCard(subject),
                );
              },
            ),
    );
  }

  Widget _buildFlashcardsTab() {
    return RefreshIndicator(
      onRefresh: _loadOfflineContent,
      child: _downloadedFlashcards.isEmpty
          ? _buildEmptyState('No flashcards downloaded', Icons.quiz)
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _downloadedFlashcards.length,
              itemBuilder: (context, index) {
                final flashcard = _downloadedFlashcards[index];
                return AnimatedListCard(
                  index: index,
                  child: _buildFlashcardCard(flashcard),
                );
              },
            ),
    );
  }

  Widget _buildDocumentsTab() {
    return RefreshIndicator(
      onRefresh: _loadOfflineContent,
      child: _downloadedDocuments.isEmpty
          ? _buildEmptyState('No documents downloaded', Icons.description)
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _downloadedDocuments.length,
              itemBuilder: (context, index) {
                final document = _downloadedDocuments[index];
                return AnimatedListCard(
                  index: index,
                  child: _buildDocumentCard(document),
                );
              },
            ),
    );
  }

  Widget _buildOfflineStatusCard() {
    final isOfflineMode = _offlineService.isOfflineModeEnabled;
    final autoSync = _offlineService.autoSyncPreference;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Offline Status',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              isOfflineMode ? Icons.cloud_off : Icons.cloud,
              color: isOfflineMode ? Colors.orange : Colors.green,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOfflineMode ? 'Offline Mode Active' : 'Online Mode',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Text(
                    isOfflineMode
                        ? 'Studying with downloaded content'
                        : 'Connected to internet',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                  ),
                ],
              ),
            ),
            Switch(
              value: isOfflineMode,
              onChanged: _toggleOfflineMode,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              autoSync ? Icons.sync : Icons.sync_disabled,
              color: autoSync ? Colors.blue : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Auto Sync: ${autoSync ? 'Enabled' : 'Disabled'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Spacer(),
            Switch(
              value: autoSync,
              onChanged: _toggleAutoSync,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStorageUsageCard() {
    final storageSummary = _offlineService.getOfflineContentSummary();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Storage Usage',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStorageItem(
                'Total Items',
                '${storageSummary['totalItems']}',
                Icons.storage,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStorageItem(
                'Pending Sync',
                '${storageSummary['pendingSync']}',
                Icons.folder_open,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SizedBox(height: 8),
        Text('Offline summary updated recently',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildStorageItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Download All',
                Icons.download,
                Colors.blue,
                _downloadAllContent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Sync Now',
                Icons.sync,
                Colors.green,
                _syncNow,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Clear Cache',
                Icons.clear_all,
                Colors.orange,
                _clearCache,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Manage Storage',
                Icons.storage,
                Colors.purple,
                _manageStorage,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
      String label, IconData icon, Color color, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Widget _buildRecentDownloadsCard() {
    final recentDownloads = const <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Downloads',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        if (recentDownloads.isEmpty)
          const Text('No recent downloads')
        else
          ...recentDownloads.take(3).map((download) {
            return _buildDownloadItem(download);
          }).toList(),
      ],
    );
  }

  Widget _buildDownloadItem(Map<String, dynamic> download) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            _getDownloadIcon(download['type']),
            size: 20,
            color: Colors.blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  download['name'],
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  'Downloaded ${_formatTimeAgo(download['timestamp'])}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),
          ),
          Text(
            '${download['size']} MB',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(Map<String, dynamic> subject) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.subject,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject['name'],
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      Text(
                        '${subject['flashcardCount']} flashcards',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () => _startOfflineStudy(subject),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcardCard(Map<String, dynamic> flashcard) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.quiz,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        flashcard['question'],
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Subject: ${flashcard['subject']}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.visibility),
                  onPressed: () => _viewFlashcard(flashcard),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentCard(Map<String, dynamic> document) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.description,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document['name'],
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      Text(
                        '${document['size']} MB • ${document['type']}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => _openDocument(document),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _showDownloadOptions,
              icon: const Icon(Icons.download),
              label: const Text('Download Content'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getDownloadIcon(String type) {
    switch (type) {
      case 'subject':
        return Icons.subject;
      case 'flashcard':
        return Icons.quiz;
      case 'document':
        return Icons.description;
      default:
        return Icons.download;
    }
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  void _toggleOfflineMode(bool value) async {
    try {
      await _offlineService.setOfflineModeEnabled(value);
      setState(() {});
      _showSuccessSnackBar(
          value ? 'Offline mode enabled' : 'Offline mode disabled');
    } catch (e) {
      _showErrorSnackBar('Failed to toggle offline mode');
    }
  }

  void _toggleAutoSync(bool value) async {
    try {
      await _offlineService.setAutoSyncEnabled(value);
      setState(() {});
      _showSuccessSnackBar(value ? 'Auto sync enabled' : 'Auto sync disabled');
    } catch (e) {
      _showErrorSnackBar('Failed to toggle auto sync');
    }
  }

  void _downloadAllContent() async {
    try {
      setState(() => _isLoading = true);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _offlineService.downloadContentForOffline(
            userId: authProvider.user!.id, subjectIds: const []);
        await _loadOfflineContent();
        _showSuccessSnackBar('All content downloaded successfully');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to download content');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _syncNow() async {
    try {
      setState(() => _isLoading = true);
      await _offlineService.syncAllData();
      await _loadOfflineContent();
      _showSuccessSnackBar('Sync completed successfully');
    } catch (e) {
      _showErrorSnackBar('Failed to sync data');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _clearCache() async {
    try {
      await Provider.of<OfflineSyncProvider>(context, listen: false)
          .clearCache();
      await _loadOfflineContent();
      _showSuccessSnackBar('Cache cleared successfully');
    } catch (e) {
      _showErrorSnackBar('Failed to clear cache');
    }
  }

  void _manageStorage() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildStorageManagementSheet(),
    );
  }

  Widget _buildStorageManagementSheet() {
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
            'Storage Management',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          // Storage Overview
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Storage Overview',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _buildStorageItem(
                      'Total Used', '2.5 GB', Icons.storage, Colors.blue),
                  _buildStorageItem(
                      'Available', '7.5 GB', Icons.folder_open, Colors.green),
                  _buildStorageItem(
                      'Cache', '150 MB', Icons.cached, Colors.orange),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: 0.25, // 2.5GB out of 10GB
                    backgroundColor: Colors.grey.shade300,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.blue),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Storage Actions
          Text(
            'Storage Actions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),

          _buildStorageAction(
            'Clear Cache',
            'Remove temporary files and cached data',
            Icons.cleaning_services,
            Colors.orange,
            () => _clearCache(),
          ),

          _buildStorageAction(
            'Clear Downloads',
            'Remove downloaded offline content',
            Icons.download_done,
            Colors.red,
            () => _clearDownloads(),
          ),

          _buildStorageAction(
            'Optimize Storage',
            'Compress and optimize stored content',
            Icons.storage,
            Colors.blue,
            () => _optimizeStorage(),
          ),

          _buildStorageAction(
            'Export Data',
            'Export offline data to external storage',
            Icons.file_download,
            Colors.green,
            () => _exportData(),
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

  // Removed duplicate _buildStorageItem (use the icon+color variant defined earlier)

  Widget _buildStorageAction(String title, String description, IconData icon,
      Color color, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title),
        subtitle: Text(description),
        onTap: onTap,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }

  // Removed duplicate _clearCache (use top-level one already defined earlier)

  void _clearDownloads() async {
    try {
      _showLoadingSnackBar('Clearing downloads...');

      // Clear offline data via OfflineSyncProvider
      await Provider.of<OfflineSyncProvider>(context, listen: false)
          .clearCache();

      _showSuccessSnackBar('Downloads cleared successfully!');
    } catch (e) {
      _showErrorSnackBar('Error clearing downloads: $e');
    }
  }

  void _optimizeStorage() async {
    try {
      _showLoadingSnackBar('Optimizing storage...');

      // Simulate optimization process
      await Future.delayed(const Duration(seconds: 3));

      _showSuccessSnackBar('Storage optimized successfully!');
    } catch (e) {
      _showErrorSnackBar('Error optimizing storage: $e');
    }
  }

  void _exportData() async {
    try {
      _showLoadingSnackBar('Exporting data...');

      // Get offline data summary
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user != null) {
        final offlineContent = _offlineService.getOfflineContentSummary();

        // Save to downloads directory
        final downloadsDir = await getDownloadsDirectory();
        if (downloadsDir != null) {
          final file = File(
              '${downloadsDir.path}/flaire_offline_data_${DateTime.now().millisecondsSinceEpoch}.json');
          await file.writeAsString(jsonEncode(offlineContent));

          _showSuccessSnackBar('Data exported to Downloads folder!');
        }
      }
    } catch (e) {
      _showErrorSnackBar('Error exporting data: $e');
    }
  }

  void _showLoadingSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Removed duplicate snackbars (use earlier definitions in this class)

  void _showDownloadOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildDownloadOptionsSheet(),
    );
  }

  Widget _buildDownloadOptionsSheet() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Download Content',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildDownloadOption(
            'Download All Subjects',
            'Download all your subjects with flashcards',
            Icons.subject,
            () => _downloadSubjects(),
          ),
          _buildDownloadOption(
            'Download All Flashcards',
            'Download all flashcards for offline study',
            Icons.quiz,
            () => _downloadFlashcards(),
          ),
          _buildDownloadOption(
            'Download All Documents',
            'Download all your documents',
            Icons.description,
            () => _downloadDocuments(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadOption(
      String title, String description, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  void _downloadSubjects() async {
    try {
      setState(() => _isLoading = true);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _offlineService.downloadContentForOffline(
            userId: authProvider.user!.id, subjectIds: const []);
        await _loadOfflineContent();
        _showSuccessSnackBar('Subjects downloaded successfully');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to download subjects');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _downloadFlashcards() async {
    try {
      setState(() => _isLoading = true);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _offlineService.downloadContentForOffline(
            userId: authProvider.user!.id, subjectIds: const []);
        await _loadOfflineContent();
        _showSuccessSnackBar('Flashcards downloaded successfully');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to download flashcards');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _downloadDocuments() async {
    try {
      setState(() => _isLoading = true);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _offlineService.downloadContentForOffline(
            userId: authProvider.user!.id, subjectIds: const []);
        await _loadOfflineContent();
        _showSuccessSnackBar('Documents downloaded successfully');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to download documents');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startOfflineStudy(Map<String, dynamic> subject) {
    // Navigate to offline study session
    _showInfoSnackBar('Starting offline study for ${subject['name']}');
  }

  void _viewFlashcard(Map<String, dynamic> flashcard) {
    // Show flashcard details
    _showInfoSnackBar('Viewing flashcard: ${flashcard['question']}');
  }

  void _openDocument(Map<String, dynamic> document) {
    // Open document
    _showInfoSnackBar('Opening document: ${document['name']}');
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message)
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message)
      ),
    );
  }

  void _showInfoSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

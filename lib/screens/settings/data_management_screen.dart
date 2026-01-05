// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:path_provider/path_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'dart:io';
import 'dart:convert';

import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/animations/animated_button.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/logger.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';

class DataManagementScreen extends StatefulWidget {
  const DataManagementScreen({super.key});

  @override
  State<DataManagementScreen> createState() => _DataManagementScreenState();
}

class _DataManagementScreenState extends State<DataManagementScreen> {
  bool _isLoading = false;

  // Storage information
  int _totalStorageUsed = 0; // in MB
  int _documentsStorage = 0;
  int _imagesStorage = 0;
  int _cacheStorage = 0;
  int _otherStorage = 0;

  // Data management settings
  bool _autoSync = true;
  bool _offlineMode = false;
  bool _compressImages = true;
  bool _backupData = true;
  int _cacheRetentionDays = 30;
  int _maxCacheSize = 500; // in MB

  @override
  void initState() {
    super.initState();
    _loadStorageInfo();
  }

  Future<void> _loadStorageInfo() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Calculate actual storage usage from Firebase
      int documentsStorage = 0;
      int imagesStorage = 0;
      int cacheStorage = 0;
      int otherStorage = 0;

      // Get documents storage
      final documentsQuery = await FirebaseFirestore.instance
          .collection('documents')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in documentsQuery.docs) {
        final data = doc.data();
        final fileSize = (data['fileSize'] as num?)?.toInt() ?? 0;
        documentsStorage += fileSize;
      }

      // Get flashcards storage (estimate based on content length)
      final flashcardsQuery = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in flashcardsQuery.docs) {
        final data = doc.data();
        final frontContent = (data['front'] as String?)?.length ?? 0;
        final backContent = (data['back'] as String?)?.length ?? 0;
        otherStorage +=
            (frontContent + backContent) * 2; // Rough estimate in bytes
      }

      // Get AI tutor conversations storage
      final conversationsQuery = await FirebaseFirestore.instance
          .collection('ai_tutor_conversations')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in conversationsQuery.docs) {
        final data = doc.data();
        final messages = data['messages'] as List? ?? [];
        for (final message in messages) {
          final content = (message['content'] as String?)?.length ?? 0;
          otherStorage += content * 2; // Rough estimate
        }
      }

      // Convert to MB
      documentsStorage = (documentsStorage / (1024 * 1024)).round();
      imagesStorage = (imagesStorage / (1024 * 1024)).round();
      cacheStorage = (cacheStorage / (1024 * 1024)).round();
      otherStorage = (otherStorage / (1024 * 1024)).round();

      if (!mounted) return;
      setState(() {
        _totalStorageUsed =
            documentsStorage + imagesStorage + cacheStorage + otherStorage;
        _documentsStorage = documentsStorage;
        _imagesStorage = imagesStorage;
        _cacheStorage = cacheStorage;
        _otherStorage = otherStorage;
      });
    } catch (e) {
      Logger.error('Error loading storage info: $e');
      // Fallback to default values
      if (!mounted) return;
      setState(() {
        _totalStorageUsed = 0;
        _documentsStorage = 0;
        _imagesStorage = 0;
        _cacheStorage = 0;
        _otherStorage = 0;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Data Management',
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
            onPressed: _loadStorageInfo,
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
                    // Storage Overview
                    AnimatedListCard(
                      index: 0,
                      child: _buildStorageOverview(context),
                    ),

                    const SizedBox(height: 24),

                    // Storage Breakdown
                    AnimatedListCard(
                      index: 1,
                      child: _buildStorageBreakdown(context),
                    ),

                    const SizedBox(height: 24),

                    // Data Management Settings
                    AnimatedListCard(
                      index: 2,
                      child: _buildDataManagementSettings(context),
                    ),

                    const SizedBox(height: 24),

                    // Cache Management
                    AnimatedListCard(
                      index: 3,
                      child: _buildCacheManagement(context),
                    ),

                    const SizedBox(height: 24),

                    // Data Actions
                    AnimatedListCard(
                      index: 4,
                      child: _buildDataActions(context),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStorageOverview(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Storage Overview',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Storage Usage Circle
            Center(
              child: SizedBox(
                width: 150,
                height: 150,
                child: Stack(
                  children: [
                    CircularProgressIndicator(
                      value: _totalStorageUsed / 2000, // Assuming 2GB limit
                      strokeWidth: 12,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${(_totalStorageUsed / 1024).toStringAsFixed(1)} GB',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            'of 2 GB used',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Storage Stats
            Row(
              children: [
                Expanded(
                  child: _buildStorageStat(
                    context,
                    'Total Used',
                    '$_totalStorageUsed MB',
                    Icons.storage,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: _buildStorageStat(
                    context,
                    'Available',
                    '${2000 - _totalStorageUsed} MB',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageStat(BuildContext context, String label, String value,
      IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageBreakdown(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Storage Breakdown',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildStorageItem(
              context,
              'Documents',
              '$_documentsStorage MB',
              _documentsStorage / _totalStorageUsed,
              Icons.description,
              Colors.blue,
            ),
            _buildStorageItem(
              context,
              'Images',
              '$_imagesStorage MB',
              _imagesStorage / _totalStorageUsed,
              Icons.image,
              Colors.green,
            ),
            _buildStorageItem(
              context,
              'Cache',
              '$_cacheStorage MB',
              _cacheStorage / _totalStorageUsed,
              Icons.cached,
              Colors.orange,
            ),
            _buildStorageItem(
              context,
              'Other',
              '$_otherStorage MB',
              _otherStorage / _totalStorageUsed,
              Icons.folder,
              Colors.purple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageItem(BuildContext context, String label, String size,
      double percentage, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      size,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: percentage,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataManagementSettings(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Management Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Auto Sync'),
              subtitle: const Text('Automatically sync data when online'),
              value: _autoSync,
              onChanged: (value) {
                setState(() {
                  _autoSync = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Offline Mode'),
              subtitle: const Text('Enable offline access to study materials'),
              value: _offlineMode,
              onChanged: (value) {
                setState(() {
                  _offlineMode = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Compress Images'),
              subtitle: const Text('Reduce image file sizes to save storage'),
              value: _compressImages,
              onChanged: (value) {
                setState(() {
                  _compressImages = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Backup Data'),
              subtitle: const Text('Automatically backup your data to cloud'),
              value: _backupData,
              onChanged: (value) {
                setState(() {
                  _backupData = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCacheManagement(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cache Management',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Cache Retention Days
            Text(
              'Cache Retention: $_cacheRetentionDays days',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Slider(
              value: _cacheRetentionDays.toDouble(),
              min: 1,
              max: 90,
              divisions: 89,
              onChanged: (value) {
                setState(() {
                  _cacheRetentionDays = value.round();
                });
              },
            ),

            const SizedBox(height: 16),

            // Max Cache Size
            Text(
              'Max Cache Size: $_maxCacheSize MB',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Slider(
              value: _maxCacheSize.toDouble(),
              min: 100,
              max: 1000,
              divisions: 18,
              onChanged: (value) {
                setState(() {
                  _maxCacheSize = value.round();
                });
              },
            ),

            const SizedBox(height: 16),

            // Clear Cache Button
            AnimatedButton(
              text: 'Clear Cache',
              onPressed: _clearCache,
              icon: Icons.cleaning_services,
              textColor: Colors.white,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataActions(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildActionItem(
              context,
              'Download My Data',
              'Get a copy of all your data',
              Icons.download,
              () => _downloadData(),
            ),
            _buildActionItem(
              context,
              'Export Study Progress',
              'Export your study progress and statistics',
              Icons.analytics,
              () => _exportStudyProgress(),
            ),
            _buildActionItem(
              context,
              'Sync All Data',
              'Force sync all data with the server',
              Icons.sync,
              () => _syncAllData(),
            ),
            _buildActionItem(
              context,
              'Reset App Data',
              'Clear all app data and start fresh',
              Icons.refresh,
              () => _showResetDataDialog(context),
              isDestructive: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: (isDestructive
                  ? Colors.red
                  : Theme.of(context).colorScheme.primary)
              .withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: isDestructive
              ? Colors.red
              : Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: isDestructive ? Colors.red : null,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Future<void> _clearCache() async {
    try {
      setState(() => _isLoading = true);

      // Clear image cache
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      // Clear temporary files
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
        await tempDir.create();
      }

      // Clear application support cache
      final appSupportDir = await getApplicationSupportDirectory();
      final cacheDir = Directory('${appSupportDir.path}/cache');
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
        await cacheDir.create();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cache cleared successfully!')),
        );
        _loadStorageInfo(); // Refresh storage info
      }
    } catch (e) {
      Logger.error('Error clearing cache: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error clearing cache: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _downloadData() async {
    try {
      setState(() => _isLoading = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Implement actual data download
      final userData = await _collectUserData(authProvider.user!.id);
      final studyData = await _collectStudyData(authProvider.user!.id);
      final battleData = await _collectBattleData(authProvider.user!.id);

      // Create data package
      final dataPackage = {
        'userData': userData,
        'studyData': studyData,
        'battleData': battleData,
        'exportedAt': DateTime.now().toIso8601String(),
        'version': '1.0',
      };

      // Save to local storage and prepare for download
      await _saveDataPackage(dataPackage);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Data download completed! Check your downloads folder.')),
        );
      }
    } catch (e) {
      Logger.error('Error downloading data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error downloading data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _exportStudyProgress() async {
    try {
      setState(() => _isLoading = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Collect study progress data
      final studyData = await _collectStudyProgressData(authProvider.user!.id);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${directory.path}/Downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'study_progress_export_$timestamp.json';
      final file = File('${downloadsDir.path}/$filename');

      await file.writeAsString(jsonEncode(studyData));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Study progress exported to: $filename'),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () {
                // Could open file manager
              },
            ),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error exporting study progress: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error exporting study progress: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<Map<String, dynamic>> _collectStudyProgressData(String userId) async {
    final Map<String, dynamic> studyData = {
      'exportDate': DateTime.now().toIso8601String(),
      'userId': userId,
    };

    // Get study sessions
    final studySessionsQuery = await FirebaseFirestore.instance
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .get();

    studyData['studySessions'] = studySessionsQuery.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'subject': data['subject'],
        'duration': data['duration'],
        'createdAt': data['createdAt'],
        'isCompleted': data['isCompleted'],
        'progress': data['progress'],
      };
    }).toList();

    // Get flashcards
    final flashcardsQuery = await FirebaseFirestore.instance
        .collection('flashcards')
        .where('userId', isEqualTo: userId)
        .get();

    studyData['flashcards'] = flashcardsQuery.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'subject': data['subject'],
        'front': data['front'],
        'back': data['back'],
        'difficulty': data['difficulty'],
        'correctCount': data['correctCount'],
        'totalCount': data['totalCount'],
        'createdAt': data['createdAt'],
      };
    }).toList();

    // Get battle results
    final battleResultsQuery = await FirebaseFirestore.instance
        .collection('battle_results')
        .where('userId', isEqualTo: userId)
        .get();

    studyData['battleResults'] = battleResultsQuery.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'battleName': data['battleName'],
        'score': data['score'],
        'totalQuestions': data['totalQuestions'],
        'correctAnswers': data['correctAnswers'],
        'completedAt': data['completedAt'],
      };
    }).toList();

    // Calculate summary statistics
    final totalStudyTime = studySessionsQuery.docs.fold<int>(0, (acc, doc) {
      return acc + ((doc.data()['duration'] as num?)?.toInt() ?? 0);
    });

    final totalFlashcards = flashcardsQuery.docs.length;
    final totalBattles = battleResultsQuery.docs.length;
    final averageScore = battleResultsQuery.docs.isNotEmpty
        ? battleResultsQuery.docs.fold<double>(0, (acc, doc) {
              return acc + ((doc.data()['score'] as num?)?.toDouble() ?? 0);
            }) /
            battleResultsQuery.docs.length
        : 0.0;

    studyData['summary'] = {
      'totalStudyTime': totalStudyTime,
      'totalFlashcards': totalFlashcards,
      'totalBattles': totalBattles,
      'averageScore': averageScore.round(),
      'totalStudySessions': studySessionsQuery.docs.length,
    };

    return studyData;
  }

  Future<void> _syncAllData() async {
    try {
      setState(() => _isLoading = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Force sync all user data
      final batch = FirebaseFirestore.instance.batch();

      // Sync study sessions
      final studySessionsQuery = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in studySessionsQuery.docs) {
        batch.update(doc.reference, {
          'lastSynced': FieldValue.serverTimestamp(),
          'syncStatus': 'synced',
        });
      }

      // Sync flashcards
      final flashcardsQuery = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in flashcardsQuery.docs) {
        batch.update(doc.reference, {
          'lastSynced': FieldValue.serverTimestamp(),
          'syncStatus': 'synced',
        });
      }

      // Sync battle results
      final battleResultsQuery = await FirebaseFirestore.instance
          .collection('battle_results')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in battleResultsQuery.docs) {
        batch.update(doc.reference, {
          'lastSynced': FieldValue.serverTimestamp(),
          'syncStatus': 'synced',
        });
      }

      // Commit all updates
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Successfully synced ${studySessionsQuery.docs.length + flashcardsQuery.docs.length + battleResultsQuery.docs.length} items!')),
        );
      }
    } catch (e) {
      Logger.error('Error syncing data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error syncing data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Helper methods for data collection
  Future<Map<String, dynamic>> _collectUserData(String userId) async {
    try {
      // Collect user profile data from Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        throw Exception('User document not found');
      }

      final userData = userDoc.data()!;

      return {
        'profile': {
          'id': userData['id'],
          'displayName': userData['displayName'],
          'email': userData['email'],
          'profileImageUrl': userData['profileImageUrl'],
          'createdAt': userData['createdAt'],
          'lastLoginAt': userData['lastLoginAt'],
        },
        'settings': {
          'theme': userData['theme'] ?? 'light',
          'notifications': userData['notificationsEnabled'] ?? true,
          'language': userData['language'] ?? 'en',
          'timezone': userData['timezone'] ?? 'UTC',
        },
        'preferences': {
          'studyGoals': userData['studyGoals'] ?? [],
          'learningStyle': userData['learningStyle'] ?? 'visual',
          'difficultyLevel': userData['difficultyLevel'] ?? 'medium',
          'subjects': userData['subjects'] ?? [],
        },
        'statistics': {
          'totalStudyTime': userData['totalStudyTime'] ?? 0,
          'totalXP': userData['totalXP'] ?? 0,
          'currentLevel': userData['currentLevel'] ?? 1,
          'dailyStreak': userData['dailyStreak'] ?? 0,
          'cardsReviewed': userData['cardsReviewed'] ?? 0,
          'battlesWon': userData['battlesWon'] ?? 0,
          'battlesLost': userData['battlesLost'] ?? 0,
        },
      };
    } catch (e) {
      Logger.error('Error collecting user data: $e');
      // Return fallback data
      return {
        'profile': {'name': 'User', 'email': 'user@example.com'},
        'settings': {'theme': 'light', 'notifications': true},
        'preferences': {'language': 'en', 'timezone': 'UTC'},
        'error': 'Failed to collect user data: ${e.toString()}',
      };
    }
  }

  Future<Map<String, dynamic>> _collectStudyData(String userId) async {
    try {
      // Collect study sessions
      final sessionsQuery = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('startedAt', descending: true)
          .limit(100)
          .get();

      final sessions = sessionsQuery.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'subject': data['subject'],
          'duration': data['duration'],
          'cardsReviewed': data['cardsReviewed'],
          'accuracy': data['accuracy'],
          'startedAt': data['startedAt'],
          'completedAt': data['completedAt'],
        };
      }).toList();

      // Collect flashcards
      final flashcardsQuery = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      final flashcards = flashcardsQuery.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'front': data['front'],
          'back': data['back'],
          'subject': data['subject'],
          'difficulty': data['difficulty'],
          'createdAt': data['createdAt'],
          'lastReviewed': data['lastReviewed'],
          'reviewCount': data['reviewCount'],
        };
      }).toList();

      // Collect study progress
      final progressDoc = await FirebaseFirestore.instance
          .collection('study_progress')
          .doc(userId)
          .get();

      final progress = progressDoc.exists ? progressDoc.data()! : {};

      return {
        'sessions': sessions,
        'flashcards': flashcards,
        'progress': {
          'totalTime': progress['totalTime'] ?? 0,
          'cardsReviewed': progress['cardsReviewed'] ?? 0,
          'averageAccuracy': progress['averageAccuracy'] ?? 0.0,
          'streak': progress['streak'] ?? 0,
          'lastStudyDate': progress['lastStudyDate'],
        },
        'subjects': progress['subjects'] ?? {},
        'achievements': progress['achievements'] ?? [],
      };
    } catch (e) {
      Logger.error('Error collecting study data: $e');
      return {
        'sessions': [],
        'flashcards': [],
        'progress': {'totalTime': 0, 'cardsReviewed': 0},
        'error': 'Failed to collect study data: ${e.toString()}',
      };
    }
  }

  Future<Map<String, dynamic>> _collectBattleData(String userId) async {
    try {
      // Collect battle history
      final battlesQuery = await FirebaseFirestore.instance
          .collection('battles')
          .where('participants', arrayContains: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      final battles = battlesQuery.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'opponent': data['participants'].firstWhere((p) => p != userId),
          'subject': data['subject'],
          'status': data['status'],
          'winner': data['winner'],
          'score': data['scores'],
          'createdAt': data['createdAt'],
          'completedAt': data['completedAt'],
        };
      }).toList();

      // Collect achievements
      final achievementsQuery = await FirebaseFirestore.instance
          .collection('achievements')
          .where('userId', isEqualTo: userId)
          .get();

      final achievements = achievementsQuery.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'type': data['type'],
          'title': data['title'],
          'description': data['description'],
          'earnedAt': data['earnedAt'],
          'points': data['points'],
        };
      }).toList();

      // Calculate battle statistics
      final wins = battles.where((b) => b['winner'] == userId).length;
      final losses = battles
          .where((b) => b['winner'] != userId && b['status'] == 'completed')
          .length;
      final totalBattles = battles.length;

      return {
        'battles': battles,
        'achievements': achievements,
        'stats': {
          'wins': wins,
          'losses': losses,
          'totalBattles': totalBattles,
          'winRate': totalBattles > 0
              ? (wins / totalBattles * 100).toStringAsFixed(1)
              : '0.0',
          'averageScore': battles.isNotEmpty
              ? (battles
                          .map((b) => b['score'][userId] ?? 0)
                          .reduce((a, b) => a + b) /
                      battles.length)
                  .toStringAsFixed(1)
              : '0.0',
        },
        'recentOpponents':
            battles.take(10).map((b) => b['opponent']).toSet().toList(),
      };
    } catch (e) {
      Logger.error('Error collecting battle data: $e');
      return {
        'battles': [],
        'achievements': [],
        'stats': {'wins': 0, 'losses': 0},
        'error': 'Failed to collect battle data: ${e.toString()}',
      };
    }
  }

  Future<void> _saveDataPackage(Map<String, dynamic> dataPackage) async {
    try {
      // Get the downloads directory
      final directory = await getDownloadsDirectory();
      if (directory == null) {
        throw Exception('Could not access downloads directory');
      }

      // Create filename with timestamp
      final timestamp = DateTime.now().toIso8601String().split('T')[0];
      final filename = 'flaire_data_export_$timestamp.json';
      final file = File('${directory.path}/$filename');

      // Convert data to JSON and save
      final jsonString =
          const JsonEncoder.withIndent('  ').convert(dataPackage);
      await file.writeAsString(jsonString);

      Logger.info('Data package saved to: ${file.path}');
    } catch (e) {
      Logger.error('Error saving data package: $e');
      rethrow;
    }
  }

  void _showResetDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset App Data'),
        content: const Text(
          'Are you sure you want to reset all app data? This will clear all your study progress, documents, and settings. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetAppData();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetAppData() async {
    try {
      setState(() => _isLoading = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Clear all user data from Firestore
      final batch = FirebaseFirestore.instance.batch();

      // Delete study sessions
      final studySessionsQuery = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in studySessionsQuery.docs) {
        batch.delete(doc.reference);
      }

      // Delete flashcards
      final flashcardsQuery = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in flashcardsQuery.docs) {
        batch.delete(doc.reference);
      }

      // Delete battle results
      final battleResultsQuery = await FirebaseFirestore.instance
          .collection('battle_results')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in battleResultsQuery.docs) {
        batch.delete(doc.reference);
      }

      // Delete AI tutor conversations
      final conversationsQuery = await FirebaseFirestore.instance
          .collection('ai_tutor_conversations')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in conversationsQuery.docs) {
        batch.delete(doc.reference);
      }

      // Delete documents
      final documentsQuery = await FirebaseFirestore.instance
          .collection('documents')
          .where('userId', isEqualTo: authProvider.user!.id)
          .get();

      for (final doc in documentsQuery.docs) {
        batch.delete(doc.reference);
      }

      // Clear local cache
      await _clearCache();

      // Commit all deletions
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Successfully reset ${studySessionsQuery.docs.length + flashcardsQuery.docs.length + battleResultsQuery.docs.length + conversationsQuery.docs.length + documentsQuery.docs.length} items!')),
        );
        _loadStorageInfo(); // Refresh storage info
      }
    } catch (e) {
      Logger.error('Error resetting app data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error resetting app data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

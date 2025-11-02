import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';

class CacheManagementDialog extends StatefulWidget {
  const CacheManagementDialog({super.key});

  @override
  State<CacheManagementDialog> createState() => _CacheManagementDialogState();
}

class _CacheManagementDialogState extends State<CacheManagementDialog> {
  bool _isLoading = false;
  Map<String, int> _cacheSizes = {};
  int _totalCacheSize = 0;

  @override
  void initState() {
    super.initState();
    _calculateCacheSizes();
  }

  Future<void> _calculateCacheSizes() async {
    setState(() => _isLoading = true);

    try {
      final cacheSizes = <String, int>{};
      int totalSize = 0;

      // Calculate app cache size
      final appCacheSize =
          await _getDirectorySize(await getTemporaryDirectory());
      cacheSizes['App Cache'] = appCacheSize;
      totalSize += appCacheSize;

      // Calculate documents cache size
      final documentsDir = await getApplicationDocumentsDirectory();
      final documentsCacheSize = await _getDirectorySize(documentsDir);
      cacheSizes['Documents Cache'] = documentsCacheSize;
      totalSize += documentsCacheSize;

      // Calculate external cache size (if available)
      try {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          final externalCacheSize = await _getDirectorySize(externalDir);
          cacheSizes['External Cache'] = externalCacheSize;
          totalSize += externalCacheSize;
        }
      } catch (e) {
        Logger.warning('Could not access external storage: $e');
      }

      // Calculate image cache size
      final imageCacheSize = await _getImageCacheSize();
      cacheSizes['Image Cache'] = imageCacheSize;
      totalSize += imageCacheSize;

      if (mounted) {
        setState(() {
          _cacheSizes = cacheSizes;
          _totalCacheSize = totalSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error calculating cache sizes: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error calculating cache sizes: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<int> _getDirectorySize(Directory directory) async {
    int size = 0;
    try {
      if (await directory.exists()) {
        await for (final entity in directory.list(recursive: true)) {
          if (entity is File) {
            size += await entity.length();
          }
        }
      }
    } catch (e) {
      Logger.warning(
          'Error calculating directory size for ${directory.path}: $e');
    }
    return size;
  }

  Future<int> _getImageCacheSize() async {
    try {
      final directory = await getTemporaryDirectory();
      final imageCacheDir = Directory('${directory.path}/image_cache');
      if (await imageCacheDir.exists()) {
        return await _getDirectorySize(imageCacheDir);
      }
    } catch (e) {
      Logger.warning('Error calculating image cache size: $e');
    }
    return 0;
  }

  Future<void> _clearImageCache() async {
    try {
      final directory = await getTemporaryDirectory();
      final imageCacheDir = Directory('${directory.path}/image_cache');
      if (await imageCacheDir.exists()) {
        await imageCacheDir.delete(recursive: true);
      }
    } catch (e) {
      Logger.warning('Error clearing image cache: $e');
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024)
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Cache Management',
          style: ResponsiveTypography.headline2(context)),
      content: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Total Cache Size
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Cache Size',
                          style: ResponsiveTypography.body1(context)
                              .copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _formatBytes(_totalCacheSize),
                          style: ResponsiveTypography.body1(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Cache Breakdown
                Text(
                  'Cache Breakdown',
                  style: ResponsiveTypography.body1(context)
                      .copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                ..._cacheSizes.entries.map((entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(entry.key,
                              style: ResponsiveTypography.body2(context)),
                          Text(_formatBytes(entry.value),
                              style: ResponsiveTypography.body2(context)),
                        ],
                      ),
                    )),

                const SizedBox(height: 16),

                // Clear Cache Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _totalCacheSize > 0 ? _clearAllCache : null,
                    icon: const Icon(Icons.delete_sweep),
                    label: const Text('Clear All Cache'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: context.onPrimaryColor,
                    ),
                  ),
                ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (!_isLoading)
          TextButton(
            onPressed: _calculateCacheSizes,
            child: const Text('Refresh'),
          ),
      ],
    );
  }

  Future<void> _clearAllCache() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clear All Cache',
            style: ResponsiveTypography.headline3(context)),
        content: Text(
          'This will clear all cached data including images, documents, and temporary files. This action cannot be undone.',
          style: ResponsiveTypography.body2(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _performCacheClear();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: context.onPrimaryColor,
            ),
            child: const Text('Clear Cache'),
          ),
        ],
      ),
    );
  }

  Future<void> _performCacheClear() async {
    setState(() => _isLoading = true);

    try {
      int clearedSize = 0;

      // Clear app cache
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        clearedSize += await _clearDirectory(tempDir);
      }

      // Clear documents cache (be careful not to delete user data)
      final documentsDir = await getApplicationDocumentsDirectory();
      if (await documentsDir.exists()) {
        // Only clear cache subdirectories, not user documents
        final cacheDir = Directory('${documentsDir.path}/cache');
        if (await cacheDir.exists()) {
          clearedSize += await _clearDirectory(cacheDir);
        }
      }

      // Clear external cache
      try {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null && await externalDir.exists()) {
          final cacheDir = Directory('${externalDir.path}/cache');
          if (await cacheDir.exists()) {
            clearedSize += await _clearDirectory(cacheDir);
          }
        }
      } catch (e) {
        Logger.warning('Could not clear external cache: $e');
      }

      // Clear image cache
      await _clearImageCache();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Cache cleared successfully! Freed ${_formatBytes(clearedSize)} of space.'),
            backgroundColor: AppTheme.successColor,
          ),
        );

        // Refresh cache sizes
        await _calculateCacheSizes();
      }
    } catch (e) {
      Logger.error('Error clearing cache: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error clearing cache: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<int> _clearDirectory(Directory directory) async {
    int clearedSize = 0;
    try {
      if (await directory.exists()) {
        await for (final entity in directory.list(recursive: true)) {
          if (entity is File) {
            final fileSize = await entity.length();
            await entity.delete();
            clearedSize += fileSize;
          }
        }
      }
    } catch (e) {
      Logger.warning('Error clearing directory ${directory.path}: $e');
    }
    return clearedSize;
  }
}

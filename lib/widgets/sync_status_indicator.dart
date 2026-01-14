import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/offline_flashcard_provider.dart';
import '../services/offline_flashcard_cache_service.dart';

/// Sync status indicator widget
///
/// Displays the current online/offline status and pending sync count.
/// Can be placed in app bar or as a floating widget.
class SyncStatusIndicator extends StatelessWidget {
  final bool compact;
  final VoidCallback? onTap;

  const SyncStatusIndicator({
    super.key,
    this.compact = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<OfflineFlashcardProvider>(
      builder: (context, offlineProvider, child) {
        if (!offlineProvider.isInitialized) {
          return const SizedBox.shrink();
        }

        final status = offlineProvider.syncStatus;
        final pendingChanges = offlineProvider.pendingChanges;

        if (compact) {
          return _buildCompactIndicator(
            context,
            status,
            pendingChanges,
            offlineProvider,
          );
        }

        return _buildFullIndicator(
          context,
          status,
          pendingChanges,
          offlineProvider,
        );
      },
    );
  }

  Widget _buildCompactIndicator(
    BuildContext context,
    SyncStatus status,
    int pendingChanges,
    OfflineFlashcardProvider provider,
  ) {
    return GestureDetector(
      onTap: onTap ?? () => _showSyncDialog(context, provider),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: provider.syncStatusColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: provider.syncStatusColor.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              provider.syncStatusIcon,
              size: 16,
              color: provider.syncStatusColor,
            ),
            if (pendingChanges > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: provider.syncStatusColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$pendingChanges',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFullIndicator(
    BuildContext context,
    SyncStatus status,
    int pendingChanges,
    OfflineFlashcardProvider provider,
  ) {
    return GestureDetector(
      onTap: onTap ?? () => _showSyncDialog(context, provider),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: provider.syncStatusColor.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              provider.syncStatusIcon,
              color: provider.syncStatusColor,
              size: 20,
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  provider.syncStatusText,
                  style: TextStyle(
                    color: provider.syncStatusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (pendingChanges > 0)
                  Text(
                    '$pendingChanges change${pendingChanges != 1 ? 's' : ''} pending',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                if (provider.lastSyncTime != null && pendingChanges == 0)
                  Text(
                    'Last sync: ${_formatSyncTime(provider.lastSyncTime!)}',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatSyncTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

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

  void _showSyncDialog(
      BuildContext context, OfflineFlashcardProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              provider.syncStatusIcon,
              color: provider.syncStatusColor,
            ),
            const SizedBox(width: 8),
            const Text('Sync Status'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusRow(
              'Status',
              provider.syncStatusText,
              provider.syncStatusColor,
            ),
            const SizedBox(height: 12),
            _buildStatusRow(
              'Pending Changes',
              '${provider.pendingChanges}',
              Theme.of(context).colorScheme.onSurface,
            ),
            if (provider.lastSyncTime != null) ...[
              const SizedBox(height: 12),
              _buildStatusRow(
                'Last Sync',
                _formatSyncTime(provider.lastSyncTime!),
                Theme.of(context).colorScheme.onSurface,
              ),
            ],
            if (provider.useCachedData) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange[700],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Using cached data. Changes will sync when online.',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (provider.syncStatus == SyncStatus.online &&
              provider.pendingChanges > 0)
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                final success = await provider.syncChanges();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? '✅ Sync completed successfully'
                            : '❌ Sync failed - will retry later',
                      ),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.sync, size: 18),
              label: const Text('Sync Now'),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

/// Floating sync status badge (for overlay on screens)
class FloatingSyncBadge extends StatelessWidget {
  final Alignment alignment;

  const FloatingSyncBadge({
    super.key,
    this.alignment = Alignment.bottomRight,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<OfflineFlashcardProvider>(
      builder: (context, offlineProvider, child) {
        if (!offlineProvider.isInitialized) {
          return const SizedBox.shrink();
        }

        // Only show if offline or has pending changes
        if (offlineProvider.syncStatus == SyncStatus.online &&
            offlineProvider.pendingChanges == 0) {
          return const SizedBox.shrink();
        }

        return Align(
          alignment: alignment,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(30),
              child: SyncStatusIndicator(
                compact: true,
                onTap: () => _showSyncDialog(context, offlineProvider),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSyncDialog(
      BuildContext context, OfflineFlashcardProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              provider.syncStatusIcon,
              color: provider.syncStatusColor,
            ),
            const SizedBox(width: 8),
            const Text('Sync Status'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              provider.syncStatusText,
              style: TextStyle(
                color: provider.syncStatusColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            if (provider.pendingChanges > 0) ...[
              Text(
                '${provider.pendingChanges} change${provider.pendingChanges != 1 ? 's' : ''} waiting to sync',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
            ],
            if (provider.syncStatus == SyncStatus.offline)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.orange[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your progress is saved locally and will sync automatically when you\'re back online.',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

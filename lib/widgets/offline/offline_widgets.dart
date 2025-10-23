import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/design/design_tokens.dart';
import '../../services/offline_storage_service.dart';
import '../haptic/haptic_widgets.dart';

/// Offline status and sync management widgets
///
/// Features:
/// - Offline status indicator
/// - Sync progress display
/// - Manual sync trigger
/// - Pending operations count
/// - Error handling UI

/// Offline status badge
class OfflineStatusBadge extends StatelessWidget {
  final bool showWhenOnline;

  const OfflineStatusBadge({
    super.key,
    this.showWhenOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final offlineService = Provider.of<OfflineStorageService>(context);

    if (offlineService.isOnline && !showWhenOnline) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: DesignTokens.space3,
        vertical: DesignTokens.space2,
      ),
      decoration: BoxDecoration(
        color: offlineService.isOnline
            ? DesignTokens.success
            : DesignTokens.warning,
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            offlineService.isOnline ? Icons.cloud_done : Icons.cloud_off,
            size: 16,
            color: DesignTokens.neutral0,
          ),
          SizedBox(width: DesignTokens.space2),
          Text(
            offlineService.isOnline ? 'Online' : 'Offline',
            style: DesignTokens.labelMedium.copyWith(
              color: DesignTokens.neutral0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sync status indicator with pending count
class SyncStatusIndicator extends StatelessWidget {
  final bool showWhenEmpty;

  const SyncStatusIndicator({
    super.key,
    this.showWhenEmpty = true,
  });

  @override
  Widget build(BuildContext context) {
    final offlineService = Provider.of<OfflineStorageService>(context);
    final pendingCount = offlineService.pendingOperationsCount;

    if (pendingCount == 0 && !showWhenEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: DesignTokens.space3,
        vertical: DesignTokens.space2,
      ),
      decoration: BoxDecoration(
        color: offlineService.isSyncing
            ? DesignTokens.info
            : (pendingCount > 0 ? DesignTokens.warning : DesignTokens.success),
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (offlineService.isSyncing)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  DesignTokens.neutral0,
                ),
              ),
            )
          else
            Icon(
              pendingCount > 0 ? Icons.sync_problem : Icons.check_circle,
              size: 16,
              color: DesignTokens.neutral0,
            ),
          SizedBox(width: DesignTokens.space2),
          Text(
            offlineService.isSyncing
                ? 'Syncing...'
                : (pendingCount > 0 ? '$pendingCount pending' : 'All synced'),
            style: DesignTokens.labelMedium.copyWith(
              color: DesignTokens.neutral0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Combined offline and sync status bar
class OfflineSyncStatusBar extends StatelessWidget {
  const OfflineSyncStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    final offlineService = Provider.of<OfflineStorageService>(context);

    if (offlineService.isOnline && offlineService.pendingOperationsCount == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(DesignTokens.space3),
      decoration: BoxDecoration(
        color: offlineService.isOnline
            ? DesignTokens.warning.withValues(alpha: 0.1)
            : DesignTokens.error.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: offlineService.isOnline
                ? DesignTokens.warning
                : DesignTokens.error,
            width: 2,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            offlineService.isOnline ? Icons.sync : Icons.cloud_off,
            color: offlineService.isOnline
                ? DesignTokens.warning
                : DesignTokens.error,
            size: 20,
          ),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  offlineService.isOnline
                      ? 'Pending changes'
                      : 'Working offline',
                  style: DesignTokens.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: offlineService.isOnline
                        ? DesignTokens.warning
                        : DesignTokens.error,
                  ),
                ),
                if (offlineService.pendingOperationsCount > 0)
                  Text(
                    '${offlineService.pendingOperationsCount} changes will sync when online',
                    style: DesignTokens.bodySmall.copyWith(
                      color: DesignTokens.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (offlineService.isOnline && !offlineService.isSyncing)
            HapticIconButton(
              icon: Icons.sync,
              onPressed: () => offlineService.syncPendingOperations(),
              tooltip: 'Sync now',
              color: DesignTokens.warning,
            ),
        ],
      ),
    );
  }
}

/// Sync management panel
class SyncManagementPanel extends StatelessWidget {
  const SyncManagementPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final offlineService = Provider.of<OfflineStorageService>(context);

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sync Status',
            style: DesignTokens.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: DesignTokens.space4),

          // Status row
          Row(
            children: [
              Expanded(
                child: _StatusCard(
                  icon: offlineService.isOnline
                      ? Icons.cloud_done
                      : Icons.cloud_off,
                  label: 'Connection',
                  value: offlineService.isOnline ? 'Online' : 'Offline',
                  color: offlineService.isOnline
                      ? DesignTokens.success
                      : DesignTokens.error,
                ),
              ),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: _StatusCard(
                  icon: Icons.pending_actions,
                  label: 'Pending',
                  value: '${offlineService.pendingOperationsCount}',
                  color: offlineService.pendingOperationsCount > 0
                      ? DesignTokens.warning
                      : DesignTokens.success,
                ),
              ),
            ],
          ),

          SizedBox(height: DesignTokens.space3),

          Row(
            children: [
              Expanded(
                child: _StatusCard(
                  icon: Icons.storage,
                  label: 'Cache Size',
                  value: '${offlineService.getCacheSize()}',
                  color: DesignTokens.info,
                ),
              ),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: _StatusCard(
                  icon: offlineService.isSyncing
                      ? Icons.sync
                      : Icons.check_circle,
                  label: 'Status',
                  value: offlineService.isSyncing ? 'Syncing' : 'Idle',
                  color: offlineService.isSyncing
                      ? DesignTokens.info
                      : DesignTokens.success,
                ),
              ),
            ],
          ),

          if (offlineService.pendingOperationsCount > 0 ||
              offlineService.getCacheSize() > 0) ...[
            SizedBox(height: DesignTokens.space4),
            Divider(height: 1, color: DesignTokens.neutral300),
            SizedBox(height: DesignTokens.space4),

            // Action buttons
            Row(
              children: [
                if (offlineService.isOnline &&
                    offlineService.pendingOperationsCount > 0)
                  Expanded(
                    child: HapticButton(
                      onTap: () => offlineService.syncPendingOperations(),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          vertical: DesignTokens.space3,
                        ),
                        decoration: BoxDecoration(
                          color: DesignTokens.primary,
                          borderRadius: BorderRadius.circular(
                            DesignTokens.radiusMD,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sync,
                              color: DesignTokens.neutral0,
                              size: 20,
                            ),
                            SizedBox(width: DesignTokens.space2),
                            Text(
                              'Sync Now',
                              style: DesignTokens.bodyMedium.copyWith(
                                color: DesignTokens.neutral0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (offlineService.getCacheSize() > 0) ...[
                  if (offlineService.pendingOperationsCount > 0)
                    SizedBox(width: DesignTokens.space3),
                  Expanded(
                    child: HapticButton(
                      onTap: () =>
                          _showClearCacheDialog(context, offlineService),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          vertical: DesignTokens.space3,
                        ),
                        decoration: BoxDecoration(
                          color: DesignTokens.neutral200,
                          borderRadius: BorderRadius.circular(
                            DesignTokens.radiusMD,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: DesignTokens.textPrimary,
                              size: 20,
                            ),
                            SizedBox(width: DesignTokens.space2),
                            Text(
                              'Clear Cache',
                              style: DesignTokens.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showClearCacheDialog(
    BuildContext context,
    OfflineStorageService service,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text(
          'Are you sure you want to clear all cached data? '
          'This will not affect pending sync operations.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              service.clearCache();
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatusCard({

    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: DesignTokens.space2),
          Text(
            label,
            style: DesignTokens.labelSmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
          SizedBox(height: DesignTokens.space1),
          Text(
            value,
            style: DesignTokens.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Offline mode snackbar
class OfflineModeSnackBar {
  static void show(BuildContext context, bool isOffline) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isOffline ? Icons.cloud_off : Icons.cloud_done,
              color: DesignTokens.neutral0,
            ),
            SizedBox(width: DesignTokens.space3),
            Expanded(
              child: Text(
                isOffline
                    ? 'You are offline. Changes will sync when online.'
                    : 'Back online! Syncing changes...',
                style: DesignTokens.bodyMedium.copyWith(
                  color: DesignTokens.neutral0,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isOffline ? DesignTokens.warning : DesignTokens.success,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

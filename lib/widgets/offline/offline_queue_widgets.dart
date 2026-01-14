import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/offline_queue_service.dart';
import '../../theme/design_tokens.dart';

/// Widget that displays offline queue status and sync controls
class OfflineQueueIndicator extends StatelessWidget {
  final bool showDetails;

  const OfflineQueueIndicator({
    super.key,
    this.showDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<OfflineQueueService>(
      builder: (context, queueService, child) {
        final pendingCount = queueService.pendingCount;
        final isOnline = queueService.isOnline;
        final isSyncing = queueService.isSyncing;

        // Don't show if online and no pending operations
        if (isOnline && pendingCount == 0 && !showDetails) {
          return const SizedBox.shrink();
        }

        return Card(
          margin: const EdgeInsets.all(8),
          color: isOnline
              ? DesignTokens.success.withValues(alpha: 0.1)
              : DesignTokens.error.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Status icon
                Icon(
                  isOnline ? Icons.cloud_done : Icons.cloud_off,
                  color: isOnline
                      ? DesignTokens.success
                      : DesignTokens.error,
                  size: 24,
                ),
                const SizedBox(width: 12),

                // Status text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          fontSize: DesignTokens.bodyLarge.fontSize!,
                          fontWeight: FontWeight.bold,
                          color: isOnline
                              ? DesignTokens.success
                              : DesignTokens.error,
                        ),
                      ),
                      if (pendingCount > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          '$pendingCount operation${pendingCount > 1 ? 's' : ''} pending',
                          style: TextStyle(
                            fontSize: DesignTokens.bodySmall.fontSize!,
                            color: DesignTokens.textSecondary,
                          ),
                        ),
                      ],
                      if (isSyncing) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                    DesignTokens.primary),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Syncing...',
                              style: TextStyle(
                                fontSize: DesignTokens.bodySmall.fontSize!,
                                color: DesignTokens.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Sync button
                if (isOnline && pendingCount > 0 && !isSyncing)
                  IconButton(
                    icon: Icon(Icons.sync, color: DesignTokens.primary),
                    onPressed: () => queueService.syncAll(),
                    tooltip: 'Sync now',
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Compact offline indicator for app bar
class CompactOfflineIndicator extends StatelessWidget {
  const CompactOfflineIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<OfflineQueueService>(
      builder: (context, queueService, child) {
        final pendingCount = queueService.pendingCount;
        final isOnline = queueService.isOnline;
        final isSyncing = queueService.isSyncing;

        if (isOnline && pendingCount == 0) {
          return const SizedBox.shrink();
        }

        return InkWell(
          onTap: () => _showQueueDetails(context, queueService),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isOnline
                  ? DesignTokens.success.withValues(alpha: 0.1)
                  : DesignTokens.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOnline
                      ? (isSyncing ? Icons.sync : Icons.cloud_queue)
                      : Icons.cloud_off,
                  size: 16,
                  color: isOnline
                      ? DesignTokens.success
                      : DesignTokens.error,
                ),
                if (pendingCount > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '$pendingCount',
                    style: TextStyle(
                      fontSize: DesignTokens.bodySmall.fontSize!,
                      fontWeight: FontWeight.bold,
                      color: isOnline
                          ? DesignTokens.success
                          : DesignTokens.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showQueueDetails(
      BuildContext context, OfflineQueueService queueService) {
    showDialog(
      context: context,
      builder: (context) => const OfflineQueueDialog(),
    );
  }
}

/// Dialog showing detailed offline queue information
class OfflineQueueDialog extends StatelessWidget {
  const OfflineQueueDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<OfflineQueueService>(
      builder: (context, queueService, child) {
        final pendingOps = queueService.pendingOperations;
        final isOnline = queueService.isOnline;
        final isSyncing = queueService.isSyncing;

        return AlertDialog(
          title: Row(
            children: [
              Icon(
                isOnline ? Icons.cloud_done : Icons.cloud_off,
                color: isOnline
                    ? DesignTokens.success
                    : DesignTokens.error,
              ),
              const SizedBox(width: 12),
              const Text('Offline Queue'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status summary
                _buildStatusCard(queueService, isOnline),

                const SizedBox(height: 16),

                // Pending operations list
                if (pendingOps.isNotEmpty) ...[
                  Text(
                    'Pending Operations',
                    style: TextStyle(
                      fontSize: DesignTokens.bodyLarge.fontSize!,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount:
                          pendingOps.length > 10 ? 10 : pendingOps.length,
                      itemBuilder: (context, index) {
                        final op = pendingOps[index];
                        return _buildOperationTile(op);
                      },
                    ),
                  ),
                  if (pendingOps.length > 10)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '+ ${pendingOps.length - 10} more...',
                        style: TextStyle(
                          fontSize: DesignTokens.bodySmall.fontSize!,
                          color: DesignTokens.textSecondary,
                        ),
                      ),
                    ),
                ] else ...[
                  Center(
                    child: Text(
                      'No pending operations',
                      style: TextStyle(
                        fontSize: DesignTokens.bodyLarge.fontSize!,
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (isOnline && pendingOps.isNotEmpty && !isSyncing)
              TextButton.icon(
                onPressed: () {
                  queueService.syncAll();
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.sync),
                label: const Text('Sync Now'),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusCard(OfflineQueueService queueService, bool isOnline) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundPrimary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DesignTokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatRow('Status', isOnline ? 'Online' : 'Offline',
              isOnline ? DesignTokens.success : DesignTokens.error),
          const SizedBox(height: 8),
          _buildStatRow('Pending', '${queueService.pendingCount}',
              DesignTokens.primary),
          const SizedBox(height: 8),
          _buildStatRow('Synced', '${queueService.successfullySynced}',
              DesignTokens.success),
          if (queueService.failedOperations > 0) ...[
            const SizedBox(height: 8),
            _buildStatRow('Failed', '${queueService.failedOperations}',
                DesignTokens.error),
          ],
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: DesignTokens.bodySmall.fontSize!,
            color: DesignTokens.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: DesignTokens.bodyLarge.fontSize!,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildOperationTile(QueuedOperation op) {
    return ListTile(
      dense: true,
      leading: Icon(
        _getOperationIcon(op.type),
        size: 20,
        color:
            op.priority ? DesignTokens.error : DesignTokens.primary,
      ),
      title: Text(
        _getOperationTitle(op.type),
        style: TextStyle(fontSize: DesignTokens.bodySmall.fontSize!),
      ),
      subtitle: Text(
        _formatTimestamp(op.timestamp),
        style: TextStyle(fontSize: 10),
      ),
      trailing: op.retryCount > 0
          ? Text(
              'Retry ${op.retryCount}',
              style: TextStyle(
                fontSize: 10,
                color: DesignTokens.warning,
              ),
            )
          : null,
    );
  }

  IconData _getOperationIcon(OfflineOperationType type) {
    switch (type) {
      case OfflineOperationType.firestoreWrite:
      case OfflineOperationType.firestoreUpdate:
        return Icons.upload;
      case OfflineOperationType.firestoreDelete:
        return Icons.delete;
      case OfflineOperationType.xpAward:
        return Icons.stars;
      case OfflineOperationType.questProgress:
        return Icons.task_alt;
      case OfflineOperationType.battleResult:
        return Icons.shield;
      case OfflineOperationType.studySession:
        return Icons.book;
      default:
        return Icons.sync;
    }
  }

  String _getOperationTitle(OfflineOperationType type) {
    switch (type) {
      case OfflineOperationType.firestoreWrite:
        return 'Write Data';
      case OfflineOperationType.firestoreUpdate:
        return 'Update Data';
      case OfflineOperationType.firestoreDelete:
        return 'Delete Data';
      case OfflineOperationType.xpAward:
        return 'Award XP';
      case OfflineOperationType.questProgress:
        return 'Quest Progress';
      case OfflineOperationType.battleResult:
        return 'Battle Result';
      case OfflineOperationType.studySession:
        return 'Study Session';
      default:
        return 'Custom Operation';
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s ago';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}

import 'package:flutter/material.dart';
import '../../models/message_status.dart';
import '../../services/message_status_service.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';

/// Dialog showing detailed read receipts for a message
///
/// Features:
/// - Tabs: Read / Delivered / All
/// - User list with avatars
/// - Timestamps for each receipt
/// - Real-time updates
class ReadReceiptsDialog extends StatefulWidget {
  final String groupId;
  final String messageId;

  const ReadReceiptsDialog({
    super.key,
    required this.groupId,
    required this.messageId,
  });

  @override
  State<ReadReceiptsDialog> createState() => _ReadReceiptsDialogState();
}

class _ReadReceiptsDialogState extends State<ReadReceiptsDialog>
    with SingleTickerProviderStateMixin {
  final MessageStatusService _statusService = MessageStatusService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 500,
          maxHeight: 600,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    'Message Receipts',
                    style: ResponsiveTypography.title1(context),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Tabs
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Read'),
                Tab(text: 'Delivered'),
                Tab(text: 'All'),
              ],
            ),

            // Tab content
            Expanded(
              child: StreamBuilder<List<MessageReceipt>>(
                stream: _statusService.streamMessageReceipts(
                  groupId: widget.groupId,
                  messageId: widget.messageId,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    Logger.error('Error loading receipts: ${snapshot.error}');
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red.shade300,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading receipts',
                            style: ResponsiveTypography.body1(context),
                          ),
                        ],
                      ),
                    );
                  }

                  final allReceipts = snapshot.data ?? [];
                  if (allReceipts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No receipts yet',
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      // Read tab
                      _buildReceiptsList(
                        allReceipts
                            .where((r) => r.type == ReceiptType.read)
                            .toList(),
                        'No one has read this message yet',
                      ),

                      // Delivered tab
                      _buildReceiptsList(
                        allReceipts
                            .where((r) =>
                                r.type == ReceiptType.delivered &&
                                !allReceipts.any((readReceipt) =>
                                    readReceipt.userId == r.userId &&
                                    readReceipt.type == ReceiptType.read))
                            .toList(),
                        'Message has been read by all recipients',
                      ),

                      // All tab
                      _buildReceiptsList(
                        allReceipts,
                        'No receipts yet',
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptsList(
      List<MessageReceipt> receipts, String emptyMessage) {
    if (receipts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: receipts.length,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) {
        final receipt = receipts[index];
        return _buildReceiptItem(receipt);
      },
    );
  }

  Widget _buildReceiptItem(MessageReceipt receipt) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Text(
          receipt.userName.isNotEmpty ? receipt.userName[0].toUpperCase() : '?',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        receipt.userName,
        style: ResponsiveTypography.body1(context).copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        _formatTimestamp(receipt.timestamp),
        style: ResponsiveTypography.caption1(context).copyWith(
          color: Colors.grey.shade600,
        ),
      ),
      trailing: Icon(
        receipt.type == ReceiptType.read ? Icons.done_all : Icons.check,
        size: 20,
        color: receipt.type == ReceiptType.read
            ? Colors.blue.shade600
            : Colors.grey.shade600,
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      // Format as date
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}

/// Compact read receipts summary widget
class ReadReceiptsSummary extends StatelessWidget {
  final String groupId;
  final String messageId;
  final int readCount;
  final int totalRecipients;

  const ReadReceiptsSummary({
    super.key,
    required this.groupId,
    required this.messageId,
    required this.readCount,
    required this.totalRecipients,
  });

  @override
  Widget build(BuildContext context) {
    if (readCount == 0) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => ReadReceiptsDialog(
            groupId: groupId,
            messageId: messageId,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.done_all,
              size: 12,
              color: Colors.blue.shade600,
            ),
            const SizedBox(width: 4),
            Text(
              readCount == totalRecipients
                  ? 'Seen by all'
                  : 'Seen by $readCount',
              style: TextStyle(
                fontSize: 11,
                color: Colors.blue.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/mention.dart';
import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../services/mention_service.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';
import 'group_chat_screen.dart';
import 'message_thread_screen.dart';

/// Screen to view all mention notifications
///
/// Features:
/// - List of all mentions
/// - Mark as read
/// - Navigate to message
/// - Delete notifications
class MentionNotificationsScreen extends StatefulWidget {
  const MentionNotificationsScreen({super.key});

  @override
  State<MentionNotificationsScreen> createState() =>
      _MentionNotificationsScreenState();
}

class _MentionNotificationsScreenState
    extends State<MentionNotificationsScreen> {
  final MentionService _mentionService = MentionService();
  bool _showUnreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mentions'),
        ),
        body: const Center(
          child: Text('Please log in to view mentions'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentions'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        actions: [
          IconButton(
            icon: Icon(
              _showUnreadOnly ? Icons.mark_email_read : Icons.filter_list,
            ),
            onPressed: () {
              setState(() {
                _showUnreadOnly = !_showUnreadOnly;
              });
            },
            tooltip: _showUnreadOnly ? 'Show All' : 'Show Unread Only',
          ),
          IconButton(
            icon: const Icon(Icons.done_all),
            onPressed: () => _markAllAsRead(user.id),
            tooltip: 'Mark All as Read',
          ),
        ],
      ),
      body: StreamBuilder<List<MentionNotification>>(
        stream: _mentionService.streamMentionNotifications(
          userId: user.id,
          unreadOnly: _showUnreadOnly,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading mentions',
                    style: ResponsiveTypography.body1(context),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      setState(() {}); // Rebuild to retry
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final mentions = snapshot.data ?? [];

          if (mentions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.alternate_email,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _showUnreadOnly ? 'No unread mentions' : 'No mentions yet',
                    style: ResponsiveTypography.headline2(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'When someone mentions you in a message,\nyou\'ll see it here',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: mentions.length,
            itemBuilder: (context, index) {
              final mention = mentions[index];
              return _buildMentionItem(mention, user.id);
            },
          );
        },
      ),
    );
  }

  Widget _buildMentionItem(MentionNotification mention, String userId) {
    return Dismissible(
      key: Key(mention.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(
          Icons.delete,
          color: Colors.white,
        ),
      ),
      onDismissed: (direction) {
        _deleteMention(userId, mention.id);
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        color: mention.isRead
            ? null
            : Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
        child: ListTile(
          leading: Stack(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  mention.senderName.isNotEmpty
                      ? mention.senderName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (!mention.isRead)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.surface,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  '${mention.senderName} mentioned you',
                  style: ResponsiveTypography.label1(context).copyWith(
                    fontWeight:
                        mention.isRead ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
              ),
              Text(
                _formatTime(mention.timestamp),
                style: ResponsiveTypography.caption2(context).copyWith(
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                'in ${mention.groupName}',
                style: ResponsiveTypography.caption1(context).copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                mention.messageContent,
                style: ResponsiveTypography.body2(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          trailing: PopupMenuButton(
            itemBuilder: (context) => [
              if (!mention.isRead)
                PopupMenuItem(
                  value: 'mark_read',
                  child: Row(
                    children: [
                      const Icon(Icons.mark_email_read, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Mark as read',
                        style: ResponsiveTypography.body2(context),
                      ),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    const Icon(Icons.delete, size: 20, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(
                      'Delete',
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              switch (value) {
                case 'mark_read':
                  _markAsRead(userId, mention.id);
                  break;
                case 'delete':
                  _deleteMention(userId, mention.id);
                  break;
              }
            },
          ),
          onTap: () => _navigateToMessage(mention),
        ),
      ),
    );
  }

  Future<void> _markAsRead(String userId, String notificationId) async {
    try {
      await _mentionService.markAsRead(
        userId: userId,
        notificationId: notificationId,
      );
    } catch (e) {
      Logger.error('Error marking mention as read: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to mark as read'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _markAllAsRead(String userId) async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Mark All as Read'),
          content: const Text(
            'Are you sure you want to mark all mentions as read?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Mark All'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      await _mentionService.markAllAsRead(userId: userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All mentions marked as read'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error marking all mentions as read: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to mark all as read'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteMention(String userId, String notificationId) async {
    try {
      await _mentionService.deleteMentionNotification(
        userId: userId,
        notificationId: notificationId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mention deleted'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error deleting mention: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete mention'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToMessage(MentionNotification mention) async {
    // Mark as read when navigating
    final user = context.read<AuthProvider>().user;
    if (user != null && !mention.isRead) {
      _markAsRead(user.id, mention.id);
    }

    try {
      // Fetch the group data
      final groupDoc = await FirebaseFirestore.instance
          .collection('groups')
          .doc(mention.groupId)
          .get();

      if (!groupDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Group not found'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Create Group object from Firestore data
      final group = Group.fromFirestore(groupDoc);

      if (!mounted) return;

      // Check if it's a thread reply or regular message
      if (mention.messageType == 'thread_reply' &&
          mention.threadId != null &&
          mention.parentMessageId != null) {
        // Navigate to thread view
        await _navigateToThread(
          group,
          mention.threadId!,
          mention.parentMessageId!,
          mention.messageId,
        );
      } else {
        // Navigate to regular message in chat
        await _navigateToGroupChat(
          group,
          mention.messageId,
        );
      }
    } catch (e) {
      Logger.error('Error navigating to message: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error opening message: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Navigate to group chat and highlight specific message
  Future<void> _navigateToGroupChat(Group group, String messageId) async {
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GroupChatScreen(
          group: group,
          highlightMessageId: messageId,
        ),
      ),
    );
  }

  /// Navigate to thread and highlight specific reply
  Future<void> _navigateToThread(
    Group group,
    String threadId,
    String parentMessageId,
    String replyId,
  ) async {
    if (!mounted) return;

    try {
      // Fetch the parent message
      final messageDoc = await FirebaseFirestore.instance
          .collection('groups')
          .doc(group.id)
          .collection('messages')
          .doc(parentMessageId)
          .get();

      if (!messageDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message not found'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Import GroupMessage model to create parent message object
      final messageData = messageDoc.data()!;
      final parentMessage =
          _createGroupMessageFromData(messageDoc.id, messageData);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MessageThreadScreen(
            groupId: group.id,
            threadId: threadId,
            parentMessage: parentMessage,
            highlightReplyId: replyId,
          ),
        ),
      );
    } catch (e) {
      Logger.error('Error navigating to thread: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error opening thread: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Helper to create GroupMessage from Firestore data
  dynamic _createGroupMessageFromData(String id, Map<String, dynamic> data) {
    // This is a simplified version - you may need to import GroupMessage
    // and use its fromFirestore method instead
    return {
      'id': id,
      'groupId': data['groupId'],
      'senderId': data['senderId'],
      'senderName': data['senderName'],
      'content': data['content'],
      'timestamp': (data['timestamp'] as Timestamp).toDate(),
      'type': data['type'],
      'reactions': data['reactions'] ?? [],
      'reactionsByType': data['reactionsByType'] ?? {},
    };
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}

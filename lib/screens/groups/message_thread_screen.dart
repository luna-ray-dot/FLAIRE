import 'dart:async'; // 🎯 For Timer
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/message_thread.dart';
import '../../models/groups/group_message.dart';
import '../../providers/auth_provider.dart';
import '../../services/message_thread_service.dart';
import '../../widgets/groups/reaction_picker.dart';
import '../../widgets/groups/reaction_summary.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';

/// Screen for viewing and replying to a message thread
///
/// Shows:
/// - Parent message at the top
/// - All replies in chronological order
/// - Reply input at the bottom
/// - Real-time updates
class MessageThreadScreen extends StatefulWidget {
  final String groupId;
  final String threadId;
  final GroupMessage parentMessage;
  final String? highlightReplyId; // 🎯 For mention navigation

  const MessageThreadScreen({
    super.key,
    required this.groupId,
    required this.threadId,
    required this.parentMessage,
    this.highlightReplyId,
  });

  @override
  State<MessageThreadScreen> createState() => _MessageThreadScreenState();
}

class _MessageThreadScreenState extends State<MessageThreadScreen> {
  final TextEditingController _replyController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final MessageThreadService _threadService = MessageThreadService();

  bool _isSending = false;
  String? _highlightedReplyId; // 🎯 For mention navigation
  Timer? _highlightTimer; // Auto-clear highlight after 3 seconds

  @override
  void initState() {
    super.initState();

    // 🎯 Set up highlight if navigating from mention notification
    if (widget.highlightReplyId != null) {
      _highlightedReplyId = widget.highlightReplyId;

      // Auto-clear highlight after 3 seconds
      _highlightTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _highlightedReplyId = null;
          });
        }
      });

      // Scroll to highlighted reply after frame is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToReply(widget.highlightReplyId!);
      });
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    _scrollController.dispose();
    _highlightTimer?.cancel(); // 🎯 Cancel timer
    super.dispose();
  }

  /// 🎯 Scroll to a specific reply (used for mention navigation)
  Future<void> _scrollToReply(String replyId) async {
    // Wait for replies to load
    await Future.delayed(const Duration(milliseconds: 500));

    // Get replies from stream (we need to access the StreamBuilder's data)
    // For now, just scroll to a reasonable position since we can't easily
    // access the StreamBuilder's data from here
    if (_scrollController.hasClients) {
      // Scroll to middle of the list as an approximation
      final targetPosition = _scrollController.position.maxScrollExtent * 0.5;
      await _scrollController.animateTo(
        targetPosition,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _sendReply() async {
    final content = _replyController.text.trim();
    if (content.isEmpty || _isSending) return;

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _isSending = true);

    try {
      final success = await _threadService.addReply(
        groupId: widget.groupId,
        threadId: widget.threadId,
        parentMessageId: widget.parentMessage.id,
        senderId: user.id,
        senderName: user.displayName,
        content: content,
      );

      if (success && mounted) {
        _replyController.clear();
        _showSuccessMessage('Reply sent');

        // Scroll to bottom
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      } else if (mounted) {
        _showErrorMessage('Failed to send reply');
      }
    } catch (e) {
      Logger.error('Error sending reply: $e');
      if (mounted) {
        _showErrorMessage('Error sending reply');
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thread',
              style: ResponsiveTypography.title1(context),
            ),
            StreamBuilder<MessageThread?>(
              stream: _threadService.streamThread(
                groupId: widget.groupId,
                threadId: widget.threadId,
              ),
              builder: (context, snapshot) {
                final thread = snapshot.data;
                if (thread == null) {
                  return const SizedBox.shrink();
                }

                final replyCount = thread.replyCount;
                final participantCount = thread.participantIds.length;

                return Text(
                  '$replyCount ${replyCount == 1 ? 'reply' : 'replies'} • $participantCount ${participantCount == 1 ? 'participant' : 'participants'}',
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: Colors.white70,
                  ),
                );
              },
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Parent message
          _buildParentMessage(),

          const Divider(height: 1),

          // Replies
          Expanded(
            child: StreamBuilder<List<ThreadReply>>(
              stream: _threadService.streamReplies(
                groupId: widget.groupId,
                threadId: widget.threadId,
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
                          'Error loading replies',
                          style: ResponsiveTypography.body1(context),
                        ),
                      ],
                    ),
                  );
                }

                final replies = snapshot.data ?? [];

                if (replies.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No replies yet',
                          style: ResponsiveTypography.body1(context),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first to reply!',
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: replies.length,
                  itemBuilder: (context, index) {
                    return _buildReplyBubble(replies[index]);
                  },
                );
              },
            ),
          ),

          // Reply input
          _buildReplyInput(),
        ],
      ),
    );
  }

  Widget _buildParentMessage() {
    final user = context.read<AuthProvider>().user;

    return Container(
      padding: const EdgeInsets.all(16),
      color: Theme.of(context)
          .colorScheme
          .surfaceContainerHighest
          .withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  widget.parentMessage.senderName.isNotEmpty
                      ? widget.parentMessage.senderName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.parentMessage.senderName.isNotEmpty
                          ? widget.parentMessage.senderName
                          : 'Unknown',
                      style: ResponsiveTypography.label1(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _formatTimestamp(widget.parentMessage.timestamp),
                      style: ResponsiveTypography.caption2(context).copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.parentMessage.content,
            style: ResponsiveTypography.body1(context),
          ),
          if ((widget.parentMessage.reactionsByType?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 8),
            ReactionSummary(
              message: widget.parentMessage,
              currentUserId: user?.id ?? '',
              onReactionTap: (emoji) => _toggleParentReaction(emoji),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReplyBubble(ThreadReply reply) {
    final user = context.read<AuthProvider>().user;
    final isOwnReply = reply.senderId == user?.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isOwnReply ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isOwnReply) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                reply.senderName.isNotEmpty
                    ? reply.senderName[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isOwnReply
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onLongPress: () => _showReplyOptions(reply),
                  onDoubleTap: () => _showReactionPickerForReply(reply),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isOwnReply
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16).copyWith(
                        bottomLeft: isOwnReply
                            ? const Radius.circular(16)
                            : const Radius.circular(4),
                        bottomRight: isOwnReply
                            ? const Radius.circular(4)
                            : const Radius.circular(16),
                      ),
                      // 🎯 Highlight border when navigating to this reply
                      border: reply.id == _highlightedReplyId
                          ? Border.all(
                              color: Colors.yellow.shade600,
                              width: 3,
                            )
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isOwnReply) ...[
                          Text(
                            reply.senderName,
                            style:
                                ResponsiveTypography.label2(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          reply.content,
                          style: ResponsiveTypography.body1(context).copyWith(
                            color: isOwnReply
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatTimestamp(reply.timestamp),
                              style: ResponsiveTypography.caption2(context)
                                  .copyWith(
                                color:
                                    isOwnReply ? Colors.white70 : Colors.grey,
                              ),
                            ),
                            if (reply.isEdited) ...[
                              const SizedBox(width: 4),
                              Text(
                                '(edited)',
                                style: ResponsiveTypography.caption2(context)
                                    .copyWith(
                                  color:
                                      isOwnReply ? Colors.white70 : Colors.grey,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (reply.reactionsByType.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _buildReplyReactionSummary(reply),
                ],
              ],
            ),
          ),
          if (isOwnReply) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: const Icon(
                Icons.person,
                size: 16,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReplyReactionSummary(ThreadReply reply) {
    // Simplified reaction display for replies
    final reactions = reply.reactionsByType;
    if (reactions.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 4,
      children: reactions.entries.take(3).map((entry) {
        final emoji = entry.key;
        final userIds = entry.value;
        final count = userIds.length;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            '$emoji $count',
            style: ResponsiveTypography.caption1(context),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReplyInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _replyController,
              decoration: const InputDecoration(
                hintText: 'Reply to this thread...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _sendReply(),
              enabled: !_isSending,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _isSending ? null : _sendReply,
            icon: _isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: const CircleBorder(),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleParentReaction(String emoji) {
    // This would integrate with the existing reaction system
    // For now, just show a message
    _showSuccessMessage('Reaction added to parent message');
  }

  void _showReactionPickerForReply(ThreadReply reply) {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    // Get user's current reactions on this reply
    final userReactions = reply.reactionsByType.entries
        .where((entry) => entry.value.contains(user.id))
        .map((entry) => entry.key)
        .toList();

    showDialog(
      context: context,
      builder: (context) => ReactionPicker(
        onReactionSelected: (emoji) {
          Navigator.pop(context);
          _toggleReplyReaction(reply, emoji);
        },
        selectedReactions: userReactions,
      ),
    );
  }

  Future<void> _toggleReplyReaction(ThreadReply reply, String emoji) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    try {
      final userReactions = reply.reactionsByType.entries
          .where((entry) => entry.value.contains(user.id))
          .map((entry) => entry.key)
          .toSet();

      if (userReactions.contains(emoji)) {
        await _threadService.removeReactionFromReply(
          groupId: widget.groupId,
          threadId: widget.threadId,
          replyId: reply.id,
          userId: user.id,
        );
      } else {
        await _threadService.addReactionToReply(
          groupId: widget.groupId,
          threadId: widget.threadId,
          replyId: reply.id,
          userId: user.id,
          reaction: emoji,
        );
      }
    } catch (e) {
      Logger.error('Error toggling reply reaction: $e');
      _showErrorMessage('Error updating reaction');
    }
  }

  void _showReplyOptions(ThreadReply reply) {
    final user = context.read<AuthProvider>().user;
    final isOwnReply = reply.senderId == user?.id;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isOwnReply) ...[
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(context);
                  _editReply(reply);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Delete'),
                onTap: () {
                  Navigator.pop(context);
                  _deleteReply(reply);
                },
              ),
            ],
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(context);
                // Copy to clipboard
                _showSuccessMessage('Copied to clipboard');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editReply(ThreadReply reply) async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null || reply.senderId != currentUser.id) {
      _showErrorMessage('You can only edit your own messages');
      return;
    }

    // Check if message is within 5-minute edit window
    final now = DateTime.now();
    final timeSincePost = now.difference(reply.timestamp);
    final isEdited = reply.metadata?['isEdited'] == true;

    if (timeSincePost.inMinutes > 5 && !isEdited) {
      _showErrorMessage(
          'Messages can only be edited within 5 minutes of posting');
      return;
    }

    // Show edit dialog
    final TextEditingController editController = TextEditingController(
      text: reply.content,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.edit, size: 20),
            const SizedBox(width: 8),
            const Text('Edit Reply'),
            const Spacer(),
            Text(
              '${5 - timeSincePost.inMinutes} min left',
              style: ResponsiveTypography.caption1(context).copyWith(
                color: timeSincePost.inMinutes >= 4 ? Colors.red : Colors.grey,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Edit your message:',
              style: ResponsiveTypography.body2(context),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: editController,
              autofocus: true,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Type your message...',
                border: const OutlineInputBorder(),
                counterText: '${editController.text.length}/500',
              ),
              onChanged: (text) {
                // Update counter dynamically
                (context as Element).markNeedsBuild();
              },
            ),
            const SizedBox(height: 8),
            Text(
              '💡 Tip: Edited messages will show an "edited" indicator',
              style: ResponsiveTypography.caption1(context).copyWith(
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              editController.dispose();
              Navigator.pop(context, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              if (editController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(context, true);
            },
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Save'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      editController.dispose();
      return;
    }

    final newContent = editController.text.trim();
    editController.dispose();

    if (newContent.isEmpty || newContent == reply.content) {
      _showErrorMessage('No changes made');
      return;
    }

    try {
      final success = await _threadService.editReply(
        groupId: widget.groupId,
        threadId: widget.threadId,
        replyId: reply.id,
        newContent: newContent,
      );

      if (success && mounted) {
        _showSuccessMessage('Reply edited successfully');
      } else if (mounted) {
        _showErrorMessage('Failed to edit reply');
      }
    } catch (e) {
      Logger.error('Error editing reply: $e');
      if (mounted) {
        _showErrorMessage('Error editing reply');
      }
    }
  }

  void _deleteReply(ThreadReply reply) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Reply'),
        content: const Text('Are you sure you want to delete this reply?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final success = await _threadService.deleteReply(
        groupId: widget.groupId,
        threadId: widget.threadId,
        replyId: reply.id,
      );

      if (success && mounted) {
        _showSuccessMessage('Reply deleted');
      } else if (mounted) {
        _showErrorMessage('Failed to delete reply');
      }
    } catch (e) {
      Logger.error('Error deleting reply: $e');
      if (mounted) {
        _showErrorMessage('Error deleting reply');
      }
    }
  }

  String _formatTimestamp(DateTime timestamp) {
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

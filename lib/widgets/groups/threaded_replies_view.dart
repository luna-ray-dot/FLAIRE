import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/groups/group_message.dart';
import '../../models/groups/group_member.dart';

/// Thread view showing a message and all its replies in a chain
/// Similar to Slack/Discord thread view
class ThreadedRepliesView extends StatefulWidget {
  final GroupMessage rootMessage;
  final List<GroupMessage> replies;
  final Map<String, GroupMember> members;
  final String currentUserId;
  final Function(String) onReply; // Reply to root message
  final Function(GroupMessage) onMessageTap;
  final Function(String, String)? onReaction;
  final VoidCallback onClose;
  final bool isLoading;

  const ThreadedRepliesView({
    super.key,
    required this.rootMessage,
    required this.replies,
    required this.members,
    required this.currentUserId,
    required this.onReply,
    required this.onMessageTap,
    this.onReaction,
    required this.onClose,
    this.isLoading = false,
  });

  @override
  State<ThreadedRepliesView> createState() => _ThreadedRepliesViewState();
}

class _ThreadedRepliesViewState extends State<ThreadedRepliesView> {
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _replyController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendReply() {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    widget.onReply(text);
    _replyController.clear();
    HapticFeedback.selectionClick();

    // Scroll to bottom after sending
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Header
            _buildHeader(),
            // Divider
            Container(
              height: 0.5,
              color: Colors.white.withValues(alpha: 0.1),
            ),
            // Thread content
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  // Root message
                  SliverToBoxAdapter(
                    child: _buildRootMessage(),
                  ),
                  // Reply count indicator
                  SliverToBoxAdapter(
                    child: _buildReplyCountIndicator(),
                  ),
                  // Replies list
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final reply = widget.replies[index];
                        return _buildReplyItem(reply, index);
                      },
                      childCount: widget.replies.length,
                    ),
                  ),
                  // Loading indicator
                  if (widget.isLoading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  // Bottom padding
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 20),
                  ),
                ],
              ),
            ),
            // Reply input
            _buildReplyInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Close button
          GestureDetector(
            onTap: widget.onClose,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thread',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${widget.replies.length} ${widget.replies.length == 1 ? 'reply' : 'replies'}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          // More options
          IconButton(
            onPressed: () {
              // Show thread options
            },
            icon: Icon(
              Icons.more_vert,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRootMessage() {
    final sender = widget.members[widget.rootMessage.senderId];
    final isCurrentUser = widget.rootMessage.senderId == widget.currentUserId;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        border: Border(
          left: BorderSide(
            color: isCurrentUser ? Colors.blue : Colors.purple,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sender info
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 18,
                backgroundImage: sender?.avatar != null
                    ? CachedNetworkImageProvider(sender!.avatar!)
                    : null,
                backgroundColor: Colors.grey.shade800,
                child: sender?.avatar == null
                    ? Text(
                        (sender?.displayNameOrNickname ?? 'U')[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              // Name and time
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sender?.displayNameOrNickname ??
                          widget.rootMessage.senderName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _formatTimestamp(widget.rootMessage.timestamp),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Content
          _buildMessageContent(widget.rootMessage),
          // Reactions
          if (widget.rootMessage.reactions.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildReactions(widget.rootMessage),
          ],
        ],
      ),
    );
  }

  Widget _buildReplyCountIndicator() {
    if (widget.replies.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Text(
            'No replies yet. Be the first to reply!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 1,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(width: 8),
          Text(
            '${widget.replies.length} ${widget.replies.length == 1 ? 'reply' : 'replies'}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 1,
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyItem(GroupMessage reply, int index) {
    final sender = widget.members[reply.senderId];
    final isCurrentUser = reply.senderId == widget.currentUserId;
    final showDate = index == 0 ||
        !_isSameDay(reply.timestamp, widget.replies[index - 1].timestamp);

    return Column(
      children: [
        // Date separator
        if (showDate)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _formatDate(reply.timestamp),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ),
        // Reply item
        GestureDetector(
          onTap: () => widget.onMessageTap(reply),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thread line indicator
                Container(
                  width: 2,
                  height: 40,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                // Avatar
                CircleAvatar(
                  radius: 14,
                  backgroundImage: sender?.avatar != null
                      ? CachedNetworkImageProvider(sender!.avatar!)
                      : null,
                  backgroundColor: Colors.grey.shade800,
                  child: sender?.avatar == null
                      ? Text(
                          (sender?.displayNameOrNickname ?? 'U')[0]
                              .toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Text(
                            sender?.displayNameOrNickname ?? reply.senderName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isCurrentUser
                                  ? Colors.blue.shade300
                                  : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _formatTime(reply.timestamp),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          if (reply.isEdited)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Text(
                                '(edited)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.white.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Message content
                      _buildMessageContent(reply),
                      // Reactions
                      if (reply.reactions.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _buildReactions(reply),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageContent(GroupMessage message) {
    switch (message.type) {
      case MessageType.image:
        return _buildImageContent(message);
      case MessageType.video:
        return _buildVideoContent(message);
      case MessageType.audio:
        return _buildAudioContent(message);
      default:
        return Text(
          message.content,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white,
            height: 1.4,
          ),
        );
    }
  }

  Widget _buildImageContent(GroupMessage message) {
    if (message.media.isEmpty) {
      return Text(
        message.content,
        style: const TextStyle(fontSize: 14, color: Colors.white),
      );
    }

    final media = message.media.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: media.url,
            width: 200,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: 200,
              height: 150,
              color: Colors.grey.shade800,
              child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            errorWidget: (context, url, error) => Container(
              width: 200,
              height: 150,
              color: Colors.grey.shade800,
              child: const Icon(Icons.broken_image, color: Colors.grey),
            ),
          ),
        ),
        if (message.content.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            message.content,
            style: const TextStyle(fontSize: 14, color: Colors.white),
          ),
        ],
      ],
    );
  }

  Widget _buildVideoContent(GroupMessage message) {
    if (message.media.isEmpty) {
      return Text(
        message.content,
        style: const TextStyle(fontSize: 14, color: Colors.white),
      );
    }

    final media = message.media.first;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          CachedNetworkImage(
            imageUrl: media.thumbnail ?? media.url,
            width: 200,
            height: 150,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: 200,
              height: 150,
              color: Colors.grey.shade800,
            ),
          ),
          Positioned.fill(
            child: Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioContent(GroupMessage message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow,
              color: Colors.blue,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          // Waveform placeholder
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(15, (i) {
              return Container(
                width: 2,
                height: 8 + (i % 3) * 6.0,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(1),
                ),
              );
            }),
          ),
          const SizedBox(width: 8),
          Text(
            _formatDuration(message.media.isNotEmpty
                ? message.media.first.duration ?? 0
                : 0),
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReactions(GroupMessage message) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: message.reactions.map((reaction) {
        final hasReacted = reaction.userIds.contains(widget.currentUserId);
        return GestureDetector(
          onTap: widget.onReaction != null
              ? () => widget.onReaction!(message.id, reaction.emoji)
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: hasReacted
                  ? Colors.blue.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasReacted
                    ? Colors.blue.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  reaction.emoji,
                  style: const TextStyle(fontSize: 14),
                ),
                if (reaction.count > 1) ...[
                  const SizedBox(width: 4),
                  Text(
                    '${reaction.count}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReplyInput() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Text input
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    // Emoji button
                    IconButton(
                      onPressed: () {
                        // Show emoji picker
                      },
                      icon: Icon(
                        Icons.emoji_emotions_outlined,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    // Text field
                    Expanded(
                      child: TextField(
                        controller: _replyController,
                        focusNode: _focusNode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Reply to thread...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                        ),
                        maxLines: 4,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => _sendReply(),
                      ),
                    ),
                    // Attachment button
                    IconButton(
                      onPressed: () {
                        // Show attachment options
                      },
                      icon: Icon(
                        Icons.attach_file,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Send button
            GestureDetector(
              onTap: _sendReply,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.blue, Colors.purple],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.send,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays == 0) {
      return 'Today at ${DateFormat('h:mm a').format(timestamp)}';
    } else if (difference.inDays == 1) {
      return 'Yesterday at ${DateFormat('h:mm a').format(timestamp)}';
    } else if (difference.inDays < 7) {
      return DateFormat('EEEE \'at\' h:mm a').format(timestamp);
    } else {
      return DateFormat('MMM d, y \'at\' h:mm a').format(timestamp);
    }
  }

  String _formatDate(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate =
        DateTime(timestamp.year, timestamp.month, timestamp.day);

    if (messageDate == today) {
      return 'Today';
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else if (now.difference(timestamp).inDays < 7) {
      return DateFormat('EEEE').format(timestamp);
    } else {
      return DateFormat('MMMM d, y').format(timestamp);
    }
  }

  String _formatTime(DateTime timestamp) {
    return DateFormat('h:mm a').format(timestamp);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}

/// Compact thread indicator showing reply count
class ThreadIndicator extends StatelessWidget {
  final int replyCount;
  final List<String>? participantAvatars;
  final VoidCallback onTap;

  const ThreadIndicator({
    super.key,
    required this.replyCount,
    this.participantAvatars,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Participant avatars
            if (participantAvatars != null && participantAvatars!.isNotEmpty)
              SizedBox(
                width: participantAvatars!.length * 14.0 + 6,
                height: 20,
                child: Stack(
                  children: participantAvatars!
                      .take(3)
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                    return Positioned(
                      left: entry.key * 14.0,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundImage:
                            CachedNetworkImageProvider(entry.value),
                      ),
                    );
                  }).toList(),
                ),
              ),
            // Reply count
            Text(
              '$replyCount ${replyCount == 1 ? 'reply' : 'replies'}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.blue.shade300,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: Colors.blue.shade300,
            ),
          ],
        ),
      ),
    );
  }
}

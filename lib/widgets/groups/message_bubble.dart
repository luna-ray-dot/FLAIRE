import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import '../../models/groups/group_message.dart';
import '../../models/groups/group_member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups/advanced_group_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/sounds/sound_manager.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'voice_message_player.dart';
import 'read_receipt_indicator.dart';
import 'full_screen_media_viewer.dart';
import 'message_interaction_overlay.dart';
import 'reply_preview_widget.dart';
import 'swipe_to_reply_widget.dart';
import '../common/verified_badge.dart';

class MessageBubble extends StatefulWidget {
  final GroupMessage message;
  final GroupMember? sender;
  final bool isCurrentUser;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onForward;
  final Function(String messageId)? onScrollToMessage;

  const MessageBubble({
    super.key,
    required this.message,
    this.sender,
    required this.isCurrentUser,
    this.onReply,
    this.onEdit,
    this.onDelete,
    this.onForward,
    this.onScrollToMessage,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with SingleTickerProviderStateMixin {
  bool _showActions = false;
  late AnimationController _actionsController;
  late Animation<double> _actionsAnimation;
  final GlobalKey _bubbleKey = GlobalKey();
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _actionsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _actionsAnimation = CurvedAnimation(
      parent: _actionsController,
      curve: Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    _actionsController.dispose();
    super.dispose();
  }

  void _toggleActions() {
    setState(() {
      _showActions = !_showActions;
      if (_showActions) {
        _actionsController.forward();
      } else {
        _actionsController.reverse();
      }
    });
  }

  void _showInteractionOverlay() {
    HapticFeedback.mediumImpact();

    // Get the position of the message bubble
    final RenderBox? renderBox =
        _bubbleKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    // Check if message can be edited (within 15 min window)
    final canEdit = widget.isCurrentUser &&
        DateTime.now().difference(widget.message.timestamp).inMinutes < 15;

    // Check if user already reacted
    final authProvider = context.read<AuthProvider>();
    final currentUserId = authProvider.user?.id ?? '';
    String? currentReaction;
    for (final reaction in widget.message.reactions) {
      if (reaction.userIds.contains(currentUserId)) {
        currentReaction = reaction.emoji;
        break;
      }
    }

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => MessageInteractionOverlay(
        anchorPosition: position,
        anchorSize: size,
        isCurrentUser: widget.isCurrentUser,
        canEdit: canEdit,
        canDelete: widget.isCurrentUser,
        isStarred: false, // Starred is per-user, stored separately
        currentUserReaction: currentReaction,
        onReactionSelected: _reactToMessage,
        onReply: widget.onReply,
        onForward: widget.onForward,
        onCopy: () {
          Clipboard.setData(ClipboardData(text: widget.message.content));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Message copied')),
          );
        },
        onEdit: canEdit ? widget.onEdit : null,
        onDelete: widget.isCurrentUser ? widget.onDelete : null,
        onStar: () => _handleStarMessage(),
        onInfo: () => _showMessageInfo(),
        onDismiss: _dismissOverlay,
        onShowFullEmojiPicker: _showEmojiPicker,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _dismissOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _handleStarMessage() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;
    if (userId == null) return;

    // For now, just show a snackbar - starred messages are per-user in a separate collection
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Message starred')),
    );
  }

  void _showMessageInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Message Info',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              'Sent',
              DateFormat('MMM d, y • h:mm a').format(widget.message.timestamp),
            ),
            if (widget.message.isEdited)
              _buildInfoRow(
                'Edited',
                widget.message.editedAt != null
                    ? DateFormat('MMM d, y • h:mm a')
                        .format(widget.message.editedAt!)
                    : 'Yes',
              ),
            _buildInfoRow(
              'Status',
              widget.message.deliveryStatus.name.toUpperCase(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade400),
          ),
          Text(
            value,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  void _reactToMessage(String emoji) async {
    final authProvider = context.read<AuthProvider>();
    final groupProvider = context.read<AdvancedGroupProvider>();
    final soundManager = context.read<SoundManager>();

    await groupProvider.reactToMessage(
      groupId: widget.message.groupId,
      messageId: widget.message.id,
      userId: authProvider.user?.id ?? '',
      emoji: emoji,
    );

    await soundManager.playSound(SoundEvent.reaction);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();
    final size = MediaQuery.of(context).size;

    return SwipeToReplyWrapper(
      onSwipeToReply: () {
        widget.onReply?.call();
      },
      enabled: widget.onReply != null,
      child: GestureDetector(
        onLongPress: _showInteractionOverlay,
        child: Padding(
          key: _bubbleKey,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: widget.isCurrentUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              // Sender name (if not current user)
              if (!widget.isCurrentUser && widget.sender != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.sender!.displayNameOrNickname,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (widget.sender!.isVerifiedCreator)
                        const VerifiedBadge.small(),
                    ],
                  ),
                ),

              // Message bubble with glassmorphic effect
              Row(
                mainAxisAlignment: widget.isCurrentUser
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                children: [
                  // Avatar (for other users)
                  if (!widget.isCurrentUser && widget.sender != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundImage: widget.sender!.avatar != null
                            ? CachedNetworkImageProvider(widget.sender!.avatar!)
                            : null,
                        child: widget.sender!.avatar == null
                            ? Text(
                                widget.sender!.displayNameOrNickname[0]
                                    .toUpperCase(),
                                style: const TextStyle(fontSize: 14),
                              )
                            : null,
                      ),
                    ),

                  // Message content container
                  Flexible(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: size.width * 0.7),
                      child: Stack(
                        children: [
                          // Glassmorphic container
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: widget.isCurrentUser
                                        ? [
                                            theme.currentGradient.colors.first
                                                .withValues(alpha: 0.3),
                                            theme.currentGradient.colors.last
                                                .withValues(alpha: 0.2),
                                          ]
                                        : [
                                            Colors.white.withValues(alpha: 0.15),
                                            Colors.white.withValues(alpha: 0.05),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Reply indicator (if replying to another message)
                                    if (widget.message.replyToMessageId != null)
                                      _buildReplyIndicator(),

                                    // Message content based on type
                                    _buildMessageContent(),

                                    const SizedBox(height: 4),

                                    // Timestamp and status
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (widget.message.isEdited)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(right: 4),
                                            child: Text(
                                              'edited',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.white
                                                    .withValues(alpha: 0.5),
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ),
                                        Text(
                                          DateFormat('HH:mm')
                                              .format(widget.message.timestamp),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color:
                                                Colors.white.withValues(alpha: 0.6),
                                          ),
                                        ),
                                        if (widget.isCurrentUser) ...[
                                          const SizedBox(width: 4),
                                          ReadReceiptIndicator(
                                            status: widget.message
                                                .effectiveDeliveryStatus,
                                            readCount:
                                                widget.message.readBy.length,
                                            deliveredCount: widget
                                                .message.deliveredTo.length,
                                            size: 14,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Priority indicator (if important or urgent)
                          if (widget.message.priority ==
                                  MessagePriority.important ||
                              widget.message.priority == MessagePriority.urgent)
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: widget.message.priority ==
                                          MessagePriority.urgent
                                      ? Colors.red
                                      : Colors.orange,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    bottomRight: Radius.circular(12),
                                  ),
                                ),
                                child: Icon(
                                  Icons.priority_high,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Reactions display
              if (widget.message.reactions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _buildReactions(),
                ),

              // Quick actions (when long-pressed)
              if (_showActions)
                ScaleTransition(
                  scale: _actionsAnimation,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _buildQuickActions(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReplyIndicator() {
    return ReplyPreviewWidget(
      replyToMessage: widget.message.replyToMessage,
      replyToMessageId: widget.message.replyToMessageId,
      isInBubble: true,
      accentColor:
          widget.isCurrentUser ? Colors.blue.shade300 : Colors.purple.shade300,
      onTap: () {
        // Scroll to original message
        final replyToId = widget.message.replyToMessageId;
        if (replyToId != null && widget.onScrollToMessage != null) {
          HapticFeedback.lightImpact();
          widget.onScrollToMessage!(replyToId);
        }
      },
    );
  }

  Widget _buildMessageContent() {
    switch (widget.message.type) {
      case MessageType.text:
        return _buildTextMessage();
      case MessageType.image:
        return _buildImageMessage();
      case MessageType.video:
        return _buildVideoMessage();
      case MessageType.audio:
        return _buildAudioMessage();
      case MessageType.document:
        return _buildFileMessage();
      case MessageType.poll:
        return _buildPollMessage();
      case MessageType.event:
        return _buildEventMessage();
      default:
        return _buildTextMessage();
    }
  }

  Widget _buildTextMessage() {
    return SelectableText(
      widget.message.content,
      style: const TextStyle(
        fontSize: 15,
        color: Colors.white,
        height: 1.4,
      ),
    );
  }

  Widget _buildImageMessage() {
    final imageMedia = widget.message.media.firstWhere(
      (m) => m.type == 'image',
      orElse: () => MessageMedia(url: '', type: 'image'),
    );

    if (imageMedia.url.isEmpty) {
      return _buildTextMessage();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.message.content.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.message.content,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        GestureDetector(
          onTap: () => _openMediaViewer(imageMedia),
          child: Hero(
            tag: widget.message.id,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: imageMedia.url,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 200,
                  color: Colors.white.withValues(alpha: 0.1),
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 200,
                  color: Colors.white.withValues(alpha: 0.1),
                  child: const Icon(Icons.error, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openMediaViewer(MessageMedia media) {
    final mediaItem = MediaItem.fromMessageMedia(
      id: widget.message.id,
      media: media,
      senderName: widget.sender?.displayName ?? widget.message.senderName,
      senderAvatar: widget.sender?.avatar,
      timestamp: widget.message.timestamp,
      caption: widget.message.content,
    );

    openMediaViewer(
      context: context,
      mediaItems: [mediaItem],
      initialIndex: 0,
    );
  }

  Widget _buildVideoMessage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.message.content.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.message.content,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 32,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAudioMessage() {
    // Get the audio URL from message media
    final audioUrl =
        widget.message.media.isNotEmpty ? widget.message.media.first.url : null;

    // Get the audio duration from message media (in seconds) or estimate
    final duration = widget.message.media.isNotEmpty
        ? widget.message.media.first.duration ?? 0
        : 0;

    if (audioUrl == null || audioUrl.isEmpty) {
      // Fallback for missing audio URL
      return Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Audio unavailable',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }

    // Use the professional VoiceMessagePlayer widget
    return VoiceMessagePlayer(
      audioUrl: audioUrl,
      durationInSeconds: duration,
      isCurrentUser: widget.isCurrentUser,
    );
  }

  Widget _buildFileMessage() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.insert_drive_file,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.message.content,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '1.2 MB', // File size
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.download,
          color: Colors.white,
          size: 20,
        ),
      ],
    );
  }

  Widget _buildPollMessage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.poll,
              color: Colors.white.withValues(alpha: 0.7),
              size: 18,
            ),
            const SizedBox(width: 8),
            const Text(
              'Poll',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          widget.message.content,
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 12),
        // Poll options would go here
        Text(
          'Tap to view and vote',
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.6),
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildEventMessage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.event,
              color: Colors.white.withValues(alpha: 0.7),
              size: 18,
            ),
            const SizedBox(width: 8),
            const Text(
              'Event',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          widget.message.content,
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap for more details',
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.6),
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildReactions() {
    return Wrap(
      spacing: 4,
      children: widget.message.reactions.map((reaction) {
        final emoji = reaction.emoji;
        final hasCurrentUserReacted = reaction.hasUserReacted(
          context.read<AuthProvider>().user?.id ?? '',
        );

        return GestureDetector(
          onTap: () => _reactToMessage(emoji),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: hasCurrentUserReacted
                  ? Colors.white.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    Colors.white.withValues(alpha: hasCurrentUserReacted ? 0.5 : 0.2),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  emoji,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(width: 4),
                Text(
                  '${reaction.count}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // React
          _buildActionButton(
            icon: Icons.add_reaction_outlined,
            label: 'React',
            onTap: () => _showEmojiPicker(),
          ),
          const SizedBox(width: 12),
          // Reply
          if (widget.onReply != null)
            _buildActionButton(
              icon: Icons.reply,
              label: 'Reply',
              onTap: () {
                widget.onReply!();
                _toggleActions();
              },
            ),
          if (widget.onReply != null) const SizedBox(width: 12),
          // Edit (only for current user)
          if (widget.isCurrentUser && widget.onEdit != null)
            _buildActionButton(
              icon: Icons.edit,
              label: 'Edit',
              onTap: () {
                widget.onEdit!();
                _toggleActions();
              },
            ),
          if (widget.isCurrentUser && widget.onEdit != null)
            const SizedBox(width: 12),
          // Forward
          if (widget.onForward != null)
            _buildActionButton(
              icon: Icons.forward,
              label: 'Forward',
              onTap: () {
                widget.onForward!();
                _toggleActions();
              },
            ),
          if (widget.onForward != null) const SizedBox(width: 12),
          // Delete (only for current user)
          if (widget.isCurrentUser && widget.onDelete != null)
            _buildActionButton(
              icon: Icons.delete,
              label: 'Delete',
              onTap: () {
                widget.onDelete!();
                _toggleActions();
              },
              color: Colors.red,
            ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color ?? Colors.white,
            size: 20,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color ?? Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showEmojiPicker() {
    final commonEmojis = ['👍', '❤️', '😂', '😮', '😢', '🙏', '🎉', '🔥'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'React with',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: commonEmojis.map((emoji) {
                return GestureDetector(
                  onTap: () {
                    _reactToMessage(emoji);
                    Navigator.pop(context);
                    _toggleActions();
                  },
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 32),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

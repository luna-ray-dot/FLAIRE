import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import '../../models/groups/group_message.dart';
import '../../models/groups/group_member.dart';

/// WhatsApp-style reply preview widget
/// Shows the original message being replied to with proper formatting
class ReplyPreviewWidget extends StatelessWidget {
  final GroupMessage? replyToMessage;
  final String? replyToMessageId;
  final GroupMember? originalSender;
  final bool isInBubble; // Whether shown inside message bubble or input area
  final VoidCallback? onTap; // Scroll to original message
  final VoidCallback? onDismiss; // Only for input area
  final Color? accentColor;

  const ReplyPreviewWidget({
    super.key,
    this.replyToMessage,
    this.replyToMessageId,
    this.originalSender,
    this.isInBubble = true,
    this.onTap,
    this.onDismiss,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    if (replyToMessage == null && replyToMessageId == null) {
      return const SizedBox.shrink();
    }

    final color = accentColor ?? Colors.blue;

    if (isInBubble) {
      return _buildBubbleReply(color);
    } else {
      return _buildInputAreaReply(color);
    }
  }

  /// Reply preview shown inside a message bubble
  Widget _buildBubbleReply(Color color) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: BorderSide(
              color: color.withValues(alpha: 0.8),
              width: 3,
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Sender name
                  Text(
                    _getSenderName(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Message content
                  _buildContentPreview(compact: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Reply preview shown in message input area (dismissible)
  Widget _buildInputAreaReply(Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: color,
            width: 4,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Reply icon + sender name
                  Row(
                    children: [
                      Icon(
                        Icons.reply,
                        size: 14,
                        color: color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Replying to ${_getSenderName()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Message content preview
                  _buildContentPreview(compact: false),
                ],
              ),
            ),
          ),
          // Media thumbnail (if applicable)
          if (_hasMedia())
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildMediaThumbnail(),
            ),
          // Dismiss button
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  Icons.close,
                  size: 20,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _getSenderName() {
    if (originalSender != null) {
      return originalSender!.displayNameOrNickname;
    }
    if (replyToMessage != null) {
      return replyToMessage!.senderName;
    }
    return 'Unknown';
  }

  bool _hasMedia() {
    if (replyToMessage == null) return false;
    return replyToMessage!.media.isNotEmpty ||
        replyToMessage!.type == MessageType.image ||
        replyToMessage!.type == MessageType.video ||
        replyToMessage!.type == MessageType.audio;
  }

  Widget _buildContentPreview({required bool compact}) {
    if (replyToMessage == null) {
      return Text(
        'Message',
        style: TextStyle(
          fontSize: compact ? 12 : 13,
          color: Colors.white.withValues(alpha: 0.7),
        ),
        maxLines: compact ? 1 : 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    final message = replyToMessage!;

    // Build content based on message type
    String contentText;
    IconData? contentIcon;

    switch (message.type) {
      case MessageType.image:
        contentText = '📷 Photo';
        contentIcon = Icons.image;
        break;
      case MessageType.video:
        contentText = '🎬 Video';
        contentIcon = Icons.videocam;
        break;
      case MessageType.audio:
        contentText = '🎵 Voice message';
        contentIcon = Icons.mic;
        break;
      case MessageType.document:
        contentText = '📄 Document';
        contentIcon = Icons.insert_drive_file;
        break;
      case MessageType.poll:
        contentText = '📊 Poll';
        contentIcon = Icons.poll;
        break;
      case MessageType.event:
        contentText = '📅 Event';
        contentIcon = Icons.event;
        break;
      case MessageType.code:
        contentText = '💻 Code';
        contentIcon = Icons.code;
        break;
      default:
        contentText = message.content;
        contentIcon = null;
    }

    if (contentIcon != null && message.type != MessageType.text) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            contentIcon,
            size: compact ? 12 : 14,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              contentText,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    return Text(
      contentText,
      style: TextStyle(
        fontSize: compact ? 12 : 13,
        color: Colors.white.withValues(alpha: 0.7),
      ),
      maxLines: compact ? 1 : 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildMediaThumbnail() {
    if (replyToMessage == null || replyToMessage!.media.isEmpty) {
      return const SizedBox.shrink();
    }

    final media = replyToMessage!.media.first;
    final isVideo = replyToMessage!.type == MessageType.video;

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: media.thumbnail ?? media.url,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.grey.shade800,
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey.shade800,
                child: const Icon(
                  Icons.broken_image,
                  color: Colors.grey,
                  size: 20,
                ),
              ),
            ),
            if (isVideo)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Animated reply indicator that shows when you start replying
class ReplyIndicatorAnimation extends StatefulWidget {
  final Widget child;
  final bool isVisible;
  final Duration duration;

  const ReplyIndicatorAnimation({
    super.key,
    required this.child,
    required this.isVisible,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  State<ReplyIndicatorAnimation> createState() =>
      _ReplyIndicatorAnimationState();
}

class _ReplyIndicatorAnimationState extends State<ReplyIndicatorAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    if (widget.isVisible) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(ReplyIndicatorAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible != oldWidget.isVisible) {
      if (widget.isVisible) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (!widget.isVisible && _controller.isDismissed) {
          return const SizedBox.shrink();
        }
        return ClipRect(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: _controller,
                curve: Curves.easeOutCubic,
              )),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

/// Compact reply preview for displaying in message lists
class CompactReplyPreview extends StatelessWidget {
  final String senderName;
  final String content;
  final MessageType type;
  final Color accentColor;
  final VoidCallback? onTap;

  const CompactReplyPreview({
    super.key,
    required this.senderName,
    required this.content,
    required this.type,
    this.accentColor = Colors.blue,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: accentColor,
              width: 2,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              senderName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_getTypeIcon() != null) ...[
                  Icon(
                    _getTypeIcon(),
                    size: 10,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 2),
                ],
                Flexible(
                  child: Text(
                    _getDisplayContent(),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData? _getTypeIcon() {
    switch (type) {
      case MessageType.image:
        return Icons.image;
      case MessageType.video:
        return Icons.videocam;
      case MessageType.audio:
        return Icons.mic;
      case MessageType.document:
        return Icons.insert_drive_file;
      case MessageType.poll:
        return Icons.poll;
      case MessageType.event:
        return Icons.event;
      case MessageType.code:
        return Icons.code;
      default:
        return null;
    }
  }

  String _getDisplayContent() {
    switch (type) {
      case MessageType.image:
        return 'Photo';
      case MessageType.video:
        return 'Video';
      case MessageType.audio:
        return 'Voice message';
      case MessageType.document:
        return 'Document';
      case MessageType.poll:
        return 'Poll';
      case MessageType.event:
        return 'Event';
      case MessageType.code:
        return 'Code snippet';
      default:
        return content;
    }
  }
}

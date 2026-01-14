import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import '../../models/groups/group_message.dart';

/// WhatsApp/Telegram-style pinned messages banner
/// Shows at top of chat with carousel for multiple pinned messages
class PinnedMessagesBanner extends StatefulWidget {
  final List<GroupMessage> pinnedMessages;
  final Function(GroupMessage) onTap; // Scroll to message
  final Function(GroupMessage)? onUnpin;
  final bool showUnpinOption;
  final bool isAdmin;

  const PinnedMessagesBanner({
    super.key,
    required this.pinnedMessages,
    required this.onTap,
    this.onUnpin,
    this.showUnpinOption = false,
    this.isAdmin = false,
  });

  @override
  State<PinnedMessagesBanner> createState() => _PinnedMessagesBannerState();
}

class _PinnedMessagesBannerState extends State<PinnedMessagesBanner>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _expandController;
  late Animation<double> _expandAnimation;
  int _currentIndex = 0;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _expandController.dispose();
    super.dispose();
  }

  void _toggleExpand() {
    HapticFeedback.selectionClick();
    setState(() => _isExpanded = !_isExpanded);
    if (_isExpanded) {
      _expandController.forward();
    } else {
      _expandController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pinnedMessages.isEmpty) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.1),
                width: 0.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Main banner
              _buildMainBanner(),
              // Expanded view with all pinned messages
              SizeTransition(
                sizeFactor: _expandAnimation,
                child: _buildExpandedList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainBanner() {
    final currentMessage = widget.pinnedMessages[_currentIndex];
    final hasMultiple = widget.pinnedMessages.length > 1;

    return GestureDetector(
      onTap: () => widget.onTap(currentMessage),
      onLongPress: hasMultiple ? _toggleExpand : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Pin icon
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.push_pin,
                color: Colors.blue,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            // Message content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with counter
                  Row(
                    children: [
                      Text(
                        'Pinned Message',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade300,
                        ),
                      ),
                      if (hasMultiple) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_currentIndex + 1}/${widget.pinnedMessages.length}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue.shade200,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  // Message preview
                  _buildMessagePreview(currentMessage),
                ],
              ),
            ),
            // Navigation arrows (if multiple)
            if (hasMultiple) ...[
              IconButton(
                onPressed: _currentIndex > 0
                    ? () {
                        setState(() => _currentIndex--);
                        HapticFeedback.selectionClick();
                      }
                    : null,
                icon: Icon(
                  Icons.chevron_left,
                  color: _currentIndex > 0
                      ? Colors.white.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.3),
                ),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: _currentIndex < widget.pinnedMessages.length - 1
                    ? () {
                        setState(() => _currentIndex++);
                        HapticFeedback.selectionClick();
                      }
                    : null,
                icon: Icon(
                  Icons.chevron_right,
                  color: _currentIndex < widget.pinnedMessages.length - 1
                      ? Colors.white.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.3),
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
            // Expand button
            if (hasMultiple)
              IconButton(
                onPressed: _toggleExpand,
                icon: AnimatedRotation(
                  turns: _isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.expand_more,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagePreview(GroupMessage message) {
    // Content based on type
    String preview;
    IconData? icon;

    switch (message.type) {
      case MessageType.image:
        preview = 'Photo';
        icon = Icons.image;
        break;
      case MessageType.video:
        preview = 'Video';
        icon = Icons.videocam;
        break;
      case MessageType.audio:
        preview = 'Voice message';
        icon = Icons.mic;
        break;
      case MessageType.document:
        preview = 'Document';
        icon = Icons.insert_drive_file;
        break;
      case MessageType.poll:
        preview = 'Poll';
        icon = Icons.poll;
        break;
      case MessageType.event:
        preview = 'Event';
        icon = Icons.event;
        break;
      default:
        preview = message.content;
        icon = null;
    }

    return Row(
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 14,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            preview,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.8),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedList() {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.4,
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: widget.pinnedMessages.length,
        itemBuilder: (context, index) {
          final message = widget.pinnedMessages[index];
          final isSelected = index == _currentIndex;

          return _PinnedMessageTile(
            message: message,
            isSelected: isSelected,
            index: index + 1,
            total: widget.pinnedMessages.length,
            onTap: () {
              setState(() => _currentIndex = index);
              widget.onTap(message);
              _toggleExpand();
            },
            onUnpin: widget.isAdmin && widget.onUnpin != null
                ? () => widget.onUnpin!(message)
                : null,
          );
        },
      ),
    );
  }
}

class _PinnedMessageTile extends StatelessWidget {
  final GroupMessage message;
  final bool isSelected;
  final int index;
  final int total;
  final VoidCallback onTap;
  final VoidCallback? onUnpin;

  const _PinnedMessageTile({
    required this.message,
    required this.isSelected,
    required this.index,
    required this.total,
    required this.onTap,
    this.onUnpin,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.withValues(alpha: 0.1) : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: Colors.white.withValues(alpha: 0.05),
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Index number
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                '$index',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color:
                      isSelected ? Colors.white : Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sender name
                  Text(
                    message.senderName,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Message preview
                  _buildContent(),
                ],
              ),
            ),
            // Media thumbnail
            if (_hasMedia()) _buildThumbnail(),
            // Unpin button
            if (onUnpin != null)
              IconButton(
                onPressed: onUnpin,
                icon: Icon(
                  Icons.push_pin_outlined,
                  size: 18,
                  color: Colors.red.withValues(alpha: 0.7),
                ),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }

  bool _hasMedia() {
    return message.media.isNotEmpty &&
        (message.type == MessageType.image ||
            message.type == MessageType.video);
  }

  Widget _buildContent() {
    IconData? icon;
    String text;

    switch (message.type) {
      case MessageType.image:
        icon = Icons.image;
        text = 'Photo';
        break;
      case MessageType.video:
        icon = Icons.videocam;
        text = 'Video';
        break;
      case MessageType.audio:
        icon = Icons.mic;
        text = 'Voice message';
        break;
      case MessageType.document:
        icon = Icons.insert_drive_file;
        text = 'Document';
        break;
      case MessageType.poll:
        icon = Icons.poll;
        text = 'Poll';
        break;
      case MessageType.event:
        icon = Icons.event;
        text = 'Event';
        break;
      default:
        icon = null;
        text = message.content;
    }

    return Row(
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 12,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.6),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildThumbnail() {
    if (message.media.isEmpty) return const SizedBox.shrink();

    final media = message.media.first;
    final isVideo = message.type == MessageType.video;

    return Container(
      margin: const EdgeInsets.only(left: 8),
      width: 40,
      height: 40,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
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
                  size: 16,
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
                    size: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact single pinned message indicator (for minimal UI)
class PinnedMessageIndicator extends StatelessWidget {
  final GroupMessage message;
  final VoidCallback onTap;
  final VoidCallback? onDismiss;

  const PinnedMessageIndicator({
    super.key,
    required this.message,
    required this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: const BorderSide(
              color: Colors.blue,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.push_pin,
              size: 16,
              color: Colors.blue,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message.content,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onDismiss != null)
              GestureDetector(
                onTap: onDismiss,
                child: Icon(
                  Icons.close,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pin animation overlay (shows when message is pinned)
class PinAnimationOverlay extends StatefulWidget {
  final Widget child;
  final bool showAnimation;
  final VoidCallback onComplete;

  const PinAnimationOverlay({
    super.key,
    required this.child,
    required this.showAnimation,
    required this.onComplete,
  });

  @override
  State<PinAnimationOverlay> createState() => _PinAnimationOverlayState();
}

class _PinAnimationOverlayState extends State<PinAnimationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.2),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 0.9),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.9, end: 1.0),
        weight: 40,
      ),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0),
        weight: 30,
      ),
    ]).animate(_controller);

    _rotateAnimation = Tween<double>(begin: -0.3, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });

    if (widget.showAnimation) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(PinAnimationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showAnimation && !oldWidget.showAnimation) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.showAnimation || _controller.isAnimating)
          Positioned.fill(
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Transform.rotate(
                        angle: _rotateAnimation.value,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withValues(alpha: 0.4),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.push_pin,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Quick Reaction Picker - iMessage/WhatsApp Parity Feature
///
/// A floating reaction bar that appears on long press like iMessage.
/// Features:
/// - 6 quick reaction emojis
/// - Smooth scale animations
/// - Hover/selection feedback
/// - Haptic feedback
/// - Plus button for more emojis
/// - Position-aware (avoids screen edges)
class QuickReactionPicker extends StatefulWidget {
  final Offset anchorPosition;
  final Size anchorSize;
  final Function(String) onReactionSelected;
  final VoidCallback onMorePressed;
  final VoidCallback onDismiss;
  final List<String> quickReactions;
  final String? currentUserReaction;

  const QuickReactionPicker({
    super.key,
    required this.anchorPosition,
    required this.anchorSize,
    required this.onReactionSelected,
    required this.onMorePressed,
    required this.onDismiss,
    this.quickReactions = const ['👍', '❤️', '😂', '😮', '😢', '🔥'],
    this.currentUserReaction,
  });

  @override
  State<QuickReactionPicker> createState() => _QuickReactionPickerState();
}

class _QuickReactionPickerState extends State<QuickReactionPicker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  int? _hoveredIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();

    // Haptic feedback on open
    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectReaction(String emoji) {
    HapticFeedback.selectionClick();
    widget.onReactionSelected(emoji);
    _dismiss();
  }

  void _dismiss() async {
    await _controller.reverse();
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final pickerWidth = (widget.quickReactions.length + 1) * 48.0 + 32;

    // Calculate position (above the anchor, centered)
    double left = widget.anchorPosition.dx +
        (widget.anchorSize.width / 2) -
        (pickerWidth / 2);
    double top = widget.anchorPosition.dy - 70;

    // Adjust if off screen
    if (left < 16) left = 16;
    if (left + pickerWidth > screenSize.width - 16) {
      left = screenSize.width - pickerWidth - 16;
    }
    if (top < MediaQuery.of(context).padding.top + 16) {
      // Show below instead
      top = widget.anchorPosition.dy + widget.anchorSize.height + 8;
    }

    return Stack(
      children: [
        // Dismiss overlay
        Positioned.fill(
          child: GestureDetector(
            onTap: _dismiss,
            child: AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return Container(
                  color: Colors.black.withValues(alpha: 0.3 * _fadeAnimation.value),
                );
              },
            ),
          ),
        ),

        // Reaction picker
        Positioned(
          left: left,
          top: top,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                alignment: Alignment.bottomCenter,
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: child,
                ),
              );
            },
            child: _buildReactionBar(),
          ),
        ),
      ],
    );
  }

  Widget _buildReactionBar() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Quick reactions
              ...widget.quickReactions.asMap().entries.map((entry) {
                final index = entry.key;
                final emoji = entry.value;
                final isSelected = widget.currentUserReaction == emoji;
                final isHovered = _hoveredIndex == index;

                return GestureDetector(
                  onTapDown: (_) => setState(() => _hoveredIndex = index),
                  onTapUp: (_) {
                    setState(() => _hoveredIndex = null);
                    _selectReaction(emoji);
                  },
                  onTapCancel: () => setState(() => _hoveredIndex = null),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    transform: Matrix4.identity()
                      ..scale(isHovered ? 1.4 : (isSelected ? 1.2 : 1.0)),
                    transformAlignment: Alignment.center,
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      emoji,
                      style: TextStyle(
                        fontSize: 24,
                        shadows: isSelected
                            ? [
                                Shadow(
                                  color: Colors.blue.withValues(alpha: 0.5),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                );
              }),

              // Divider
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: Colors.grey.shade300,
              ),

              // More button
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onMorePressed();
                  _dismiss();
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add,
                    size: 20,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Long Press Message Menu - WhatsApp/iMessage Parity
///
/// Context menu that appears on long press with actions:
/// - Reply, Forward, Copy, Delete, Star, etc.
class MessageContextMenu extends StatefulWidget {
  final Offset anchorPosition;
  final Size anchorSize;
  final bool isCurrentUser;
  final bool canEdit;
  final bool canDelete;
  final bool isStarred;
  final VoidCallback? onReply;
  final VoidCallback? onForward;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onStar;
  final VoidCallback? onPin;
  final VoidCallback? onInfo;
  final VoidCallback onDismiss;

  const MessageContextMenu({
    super.key,
    required this.anchorPosition,
    required this.anchorSize,
    this.isCurrentUser = false,
    this.canEdit = false,
    this.canDelete = false,
    this.isStarred = false,
    this.onReply,
    this.onForward,
    this.onCopy,
    this.onEdit,
    this.onDelete,
    this.onStar,
    this.onPin,
    this.onInfo,
    required this.onDismiss,
  });

  @override
  State<MessageContextMenu> createState() => _MessageContextMenuState();
}

class _MessageContextMenuState extends State<MessageContextMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() async {
    await _controller.reverse();
    widget.onDismiss();
  }

  void _handleAction(VoidCallback? action) {
    if (action != null) {
      action();
      _dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    const menuWidth = 200.0;

    // Calculate position
    double left = widget.isCurrentUser
        ? widget.anchorPosition.dx - menuWidth + widget.anchorSize.width
        : widget.anchorPosition.dx;
    double top = widget.anchorPosition.dy + widget.anchorSize.height + 8;

    // Adjust if off screen
    if (left < 16) left = 16;
    if (left + menuWidth > screenSize.width - 16) {
      left = screenSize.width - menuWidth - 16;
    }
    if (top + 300 > screenSize.height) {
      top = widget.anchorPosition.dy - 300 - 8;
    }

    return Stack(
      children: [
        // Dismiss overlay
        Positioned.fill(
          child: GestureDetector(
            onTap: _dismiss,
            child: AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return Container(
                  color: Colors.black.withValues(alpha: 0.3 * _fadeAnimation.value),
                );
              },
            ),
          ),
        ),

        // Context menu
        Positioned(
          left: left,
          top: top,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                alignment: widget.isCurrentUser
                    ? Alignment.topRight
                    : Alignment.topLeft,
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: child,
                ),
              );
            },
            child: _buildMenu(),
          ),
        ),
      ],
    );
  }

  Widget _buildMenu() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 200,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMenuItem(
                icon: Icons.reply,
                label: 'Reply',
                onTap: widget.onReply,
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.forward,
                label: 'Forward',
                onTap: widget.onForward,
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.copy,
                label: 'Copy',
                onTap: widget.onCopy,
              ),
              if (widget.canEdit) ...[
                _buildDivider(),
                _buildMenuItem(
                  icon: Icons.edit,
                  label: 'Edit',
                  onTap: widget.onEdit,
                ),
              ],
              _buildDivider(),
              _buildMenuItem(
                icon: widget.isStarred ? Icons.star : Icons.star_outline,
                label: widget.isStarred ? 'Unstar' : 'Star',
                onTap: widget.onStar,
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.push_pin_outlined,
                label: 'Pin',
                onTap: widget.onPin,
              ),
              _buildDivider(),
              _buildMenuItem(
                icon: Icons.info_outline,
                label: 'Info',
                onTap: widget.onInfo,
              ),
              if (widget.canDelete) ...[
                _buildDivider(),
                _buildMenuItem(
                  icon: Icons.delete_outline,
                  label: 'Delete',
                  onTap: widget.onDelete,
                  isDestructive: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    final color = onTap == null
        ? Colors.grey.shade400
        : (isDestructive ? Colors.red : Colors.black87);

    return InkWell(
      onTap: onTap != null ? () => _handleAction(onTap) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: color,
                fontWeight: isDestructive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 0.5,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: Colors.grey.shade300,
    );
  }
}

/// Combined reaction + context menu overlay
/// Shows reactions first, then context menu below
class MessageInteractionOverlay extends StatefulWidget {
  final Offset anchorPosition;
  final Size anchorSize;
  final bool isCurrentUser;
  final bool canEdit;
  final bool canDelete;
  final bool isStarred;
  final String? currentUserReaction;
  final Function(String) onReactionSelected;
  final VoidCallback? onReply;
  final VoidCallback? onForward;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onStar;
  final VoidCallback? onPin;
  final VoidCallback? onInfo;
  final VoidCallback onDismiss;
  final VoidCallback? onShowFullEmojiPicker;

  const MessageInteractionOverlay({
    super.key,
    required this.anchorPosition,
    required this.anchorSize,
    this.isCurrentUser = false,
    this.canEdit = false,
    this.canDelete = false,
    this.isStarred = false,
    this.currentUserReaction,
    required this.onReactionSelected,
    this.onReply,
    this.onForward,
    this.onCopy,
    this.onEdit,
    this.onDelete,
    this.onStar,
    this.onPin,
    this.onInfo,
    required this.onDismiss,
    this.onShowFullEmojiPicker,
  });

  @override
  State<MessageInteractionOverlay> createState() =>
      _MessageInteractionOverlayState();
}

class _MessageInteractionOverlayState extends State<MessageInteractionOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() async {
    await _controller.reverse();
    widget.onDismiss();
  }

  void _handleAction(VoidCallback? action) {
    if (action != null) {
      action();
      _dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;

    // Calculate menu position
    const menuWidth = 240.0;
    double left = widget.isCurrentUser
        ? widget.anchorPosition.dx - menuWidth + widget.anchorSize.width + 16
        : widget.anchorPosition.dx;

    if (left < 16) left = 16;
    if (left + menuWidth > screenSize.width - 16) {
      left = screenSize.width - menuWidth - 16;
    }

    // Position: reactions above message, menu below
    double reactionsTop = widget.anchorPosition.dy - 60;
    double menuTop = widget.anchorPosition.dy + widget.anchorSize.height + 8;

    if (reactionsTop < padding.top + 16) {
      reactionsTop = padding.top + 16;
    }
    if (menuTop + 400 > screenSize.height - padding.bottom) {
      menuTop = widget.anchorPosition.dy - 400 - 8;
    }

    return Stack(
      children: [
        // Dismiss overlay
        Positioned.fill(
          child: GestureDetector(
            onTap: _dismiss,
            child: AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return Container(
                  color: Colors.black.withValues(alpha: 0.4 * _fadeAnimation.value),
                );
              },
            ),
          ),
        ),

        // Reactions bar (above message)
        Positioned(
          left: left,
          top: reactionsTop,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                alignment: Alignment.bottomCenter,
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: child,
                ),
              );
            },
            child: _buildReactionsBar(),
          ),
        ),

        // Context menu (below message)
        Positioned(
          left: left,
          top: menuTop,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                alignment: Alignment.topCenter,
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: child,
                ),
              );
            },
            child: _buildContextMenu(),
          ),
        ),
      ],
    );
  }

  Widget _buildReactionsBar() {
    const quickReactions = ['👍', '❤️', '😂', '😮', '😢', '🔥'];

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...quickReactions.map((emoji) {
                final isSelected = widget.currentUserReaction == emoji;
                return _ReactionButton(
                  emoji: emoji,
                  isSelected: isSelected,
                  onTap: () {
                    widget.onReactionSelected(emoji);
                    _dismiss();
                  },
                );
              }),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  _dismiss();
                  // Show full emoji picker after dismissing overlay
                  widget.onShowFullEmojiPicker?.call();
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add,
                    size: 20,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContextMenu() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 240,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildContextItem(Icons.reply, 'Reply', widget.onReply),
              _buildContextItem(Icons.forward, 'Forward', widget.onForward),
              _buildContextItem(Icons.copy, 'Copy', widget.onCopy),
              if (widget.canEdit)
                _buildContextItem(Icons.edit, 'Edit', widget.onEdit),
              _buildContextItem(
                widget.isStarred ? Icons.star : Icons.star_outline,
                widget.isStarred ? 'Unstar' : 'Star',
                widget.onStar,
              ),
              _buildContextItem(Icons.push_pin_outlined, 'Pin', widget.onPin),
              _buildContextItem(Icons.info_outline, 'Info', widget.onInfo),
              if (widget.canDelete)
                _buildContextItem(
                  Icons.delete_outline,
                  'Delete',
                  widget.onDelete,
                  isDestructive: true,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContextItem(
    IconData icon,
    String label,
    VoidCallback? onTap, {
    bool isDestructive = false,
  }) {
    final color = isDestructive ? Colors.red : Colors.black87;

    return InkWell(
      onTap: onTap != null ? () => _handleAction(onTap) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.grey.shade200,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  color: color,
                  fontWeight:
                      isDestructive ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Individual reaction button with scale animation
class _ReactionButton extends StatefulWidget {
  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;

  const _ReactionButton({
    required this.emoji,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_ReactionButton> createState() => _ReactionButtonState();
}

class _ReactionButtonState extends State<_ReactionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        _controller.forward();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _controller.reverse();
      },
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _isPressed ? 0.7 : 1.0,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: widget.isSelected
                    ? BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      )
                    : null,
                child: Text(
                  widget.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Helper function to show the message interaction overlay
void showMessageInteractionOverlay({
  required BuildContext context,
  required Offset anchorPosition,
  required Size anchorSize,
  required bool isCurrentUser,
  bool canEdit = false,
  bool canDelete = false,
  bool isStarred = false,
  String? currentUserReaction,
  required Function(String) onReactionSelected,
  VoidCallback? onReply,
  VoidCallback? onForward,
  VoidCallback? onCopy,
  VoidCallback? onEdit,
  VoidCallback? onDelete,
  VoidCallback? onStar,
  VoidCallback? onPin,
  VoidCallback? onInfo,
}) {
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => MessageInteractionOverlay(
      anchorPosition: anchorPosition,
      anchorSize: anchorSize,
      isCurrentUser: isCurrentUser,
      canEdit: canEdit,
      canDelete: canDelete,
      isStarred: isStarred,
      currentUserReaction: currentUserReaction,
      onReactionSelected: onReactionSelected,
      onReply: onReply,
      onForward: onForward,
      onCopy: onCopy,
      onEdit: onEdit,
      onDelete: onDelete,
      onStar: onStar,
      onPin: onPin,
      onInfo: onInfo,
      onDismiss: () => entry.remove(),
    ),
  );

  Overlay.of(context).insert(entry);
}

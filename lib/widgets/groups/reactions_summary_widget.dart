import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';

/// WhatsApp-style message reactions summary sheet
/// Shows who reacted to a message with what emoji
class ReactionsSummarySheet extends StatefulWidget {
  final List<ReactionGroup> reactionGroups;
  final int totalReactions;
  final VoidCallback? onClose;
  final Function(String emoji, String userId)? onReactionTap;

  const ReactionsSummarySheet({
    super.key,
    required this.reactionGroups,
    required this.totalReactions,
    this.onClose,
    this.onReactionTap,
  });

  @override
  State<ReactionsSummarySheet> createState() => _ReactionsSummarySheetState();
}

class _ReactionsSummarySheetState extends State<ReactionsSummarySheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // +1 for "All" tab
    _tabController = TabController(
      length: widget.reactionGroups.length + 1,
      vsync: this,
    );
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0,
              MediaQuery.of(context).size.height * 0.5 * _slideAnimation.value),
          child: child,
        );
      },
      child: Container(
        height: MediaQuery.of(context).size.height * 0.5,
        decoration: BoxDecoration(
          color: Colors.grey.shade900.withValues(alpha: 0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Column(
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header
                _buildHeader(),

                // Tab bar
                _buildTabBar(),

                // Tab content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // All reactions tab
                      _buildAllReactionsTab(),
                      // Individual emoji tabs
                      ...widget.reactionGroups.map(
                        (group) => _buildEmojiTab(group),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            'Reactions',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              widget.totalReactions.toString(),
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          const Spacer(),
          if (widget.onClose != null)
            IconButton(
              onPressed: widget.onClose,
              icon: Icon(
                Icons.close,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: Colors.blue.shade400,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.5),
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('All'),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.totalReactions.toString(),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          ...widget.reactionGroups.map((group) => Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(group.emoji, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 4),
                    Text(group.reactions.length.toString()),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildAllReactionsTab() {
    final allReactions = <ReactionUser>[];
    for (final group in widget.reactionGroups) {
      allReactions.addAll(group.reactions);
    }

    // Sort by timestamp (most recent first)
    allReactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: allReactions.length,
      itemBuilder: (context, index) {
        final reaction = allReactions[index];
        final emoji = widget.reactionGroups
            .firstWhere((g) => g.reactions.contains(reaction))
            .emoji;
        return _buildReactionTile(reaction, emoji);
      },
    );
  }

  Widget _buildEmojiTab(ReactionGroup group) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: group.reactions.length,
      itemBuilder: (context, index) {
        return _buildReactionTile(group.reactions[index], group.emoji);
      },
    );
  }

  Widget _buildReactionTile(ReactionUser reaction, String emoji) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onReactionTap?.call(emoji, reaction.userId);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundImage: reaction.avatar != null
                      ? CachedNetworkImageProvider(reaction.avatar!)
                      : null,
                  backgroundColor: Colors.grey.shade800,
                  child: reaction.avatar == null
                      ? Text(
                          reaction.name[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                // Emoji badge
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade900,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            // Name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reaction.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    _formatTimestamp(reaction.timestamp),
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
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 1) {
      return 'just now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}';
    }
  }
}

/// Data classes
class ReactionGroup {
  final String emoji;
  final List<ReactionUser> reactions;

  ReactionGroup({
    required this.emoji,
    required this.reactions,
  });
}

class ReactionUser {
  final String userId;
  final String name;
  final String? avatar;
  final DateTime timestamp;

  ReactionUser({
    required this.userId,
    required this.name,
    this.avatar,
    required this.timestamp,
  });
}

/// Compact reactions bar that appears below messages
class ReactionsBar extends StatelessWidget {
  final Map<String, int> reactions;
  final Set<String> userReactions;
  final VoidCallback? onTap;
  final Function(String emoji)? onReactionTap;

  const ReactionsBar({
    super.key,
    required this.reactions,
    this.userReactions = const {},
    this.onTap,
    this.onReactionTap,
  });

  @override
  Widget build(BuildContext context) {
    if (reactions.isEmpty) return const SizedBox.shrink();

    final sortedReactions = reactions.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          children: sortedReactions.map((entry) {
            final isUserReaction = userReactions.contains(entry.key);
            return _buildReactionChip(
              entry.key,
              entry.value,
              isUserReaction,
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildReactionChip(String emoji, int count, bool isUserReaction) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onReactionTap?.call(emoji);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isUserReaction
              ? Colors.blue.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isUserReaction
                ? Colors.blue.shade400
                : Colors.white.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isUserReaction
                    ? Colors.blue.shade200
                    : Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating reaction picker for adding reactions
class FloatingReactionPicker extends StatefulWidget {
  final List<String> reactions;
  final Function(String emoji) onReactionSelected;
  final VoidCallback onDismiss;
  final VoidCallback? onMorePressed;

  const FloatingReactionPicker({
    super.key,
    this.reactions = const ['❤️', '😂', '😮', '😢', '😡', '👍'],
    required this.onReactionSelected,
    required this.onDismiss,
    this.onMorePressed,
  });

  @override
  State<FloatingReactionPicker> createState() => _FloatingReactionPickerState();
}

class _FloatingReactionPickerState extends State<FloatingReactionPicker>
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
      duration: const Duration(milliseconds: 250),
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade900,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...List.generate(widget.reactions.length, (index) {
                return _buildReactionButton(widget.reactions[index], index);
              }),
              if (widget.onMorePressed != null) ...[
                Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                _buildMoreButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReactionButton(String emoji, int index) {
    final isHovered = _hoveredIndex == index;

    return GestureDetector(
      onTapDown: (_) => setState(() => _hoveredIndex = index),
      onTapUp: (_) {
        setState(() => _hoveredIndex = null);
        HapticFeedback.lightImpact();
        widget.onReactionSelected(emoji);
      },
      onTapCancel: () => setState(() => _hoveredIndex = null),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(6),
        transform: Matrix4.identity()
          ..scale(isHovered ? 1.3 : 1.0)
          ..translate(0.0, isHovered ? -8.0 : 0.0),
        child: Text(
          emoji,
          style: TextStyle(
            fontSize: isHovered ? 28 : 24,
          ),
        ),
      ),
    );
  }

  Widget _buildMoreButton() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onMorePressed?.call();
      },
      child: Container(
        padding: const EdgeInsets.all(6),
        child: Icon(
          Icons.add_circle_outline,
          size: 24,
          color: Colors.white.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}

/// Animated reaction bubble that appears when someone reacts
class ReactionAnimation extends StatefulWidget {
  final String emoji;
  final VoidCallback? onComplete;

  const ReactionAnimation({
    super.key,
    required this.emoji,
    this.onComplete,
  });

  @override
  State<ReactionAnimation> createState() => _ReactionAnimationState();
}

class _ReactionAnimationState extends State<ReactionAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.5)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.5, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 60,
      ),
    ]).animate(_controller);

    _fadeAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0),
        weight: 30,
      ),
    ]).animate(_controller);

    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: -30.0),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -30.0, end: 0.0),
        weight: 70,
      ),
    ]).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward().then((_) {
      widget.onComplete?.call();
    });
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
        return Transform.translate(
          offset: Offset(0, _bounceAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: Text(
                widget.emoji,
                style: const TextStyle(fontSize: 48),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Multi-reaction count badge
class ReactionCountBadge extends StatelessWidget {
  final int count;
  final List<String> topEmojis;
  final VoidCallback? onTap;

  const ReactionCountBadge({
    super.key,
    required this.count,
    required this.topEmojis,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade800.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Stacked emojis
            SizedBox(
              width: topEmojis.length * 14.0 + 4,
              height: 20,
              child: Stack(
                children: [
                  for (var i = 0; i < topEmojis.take(3).length; i++)
                    Positioned(
                      left: i * 10.0,
                      child: Text(
                        topEmojis[i],
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                ],
              ),
            ),
            // Count
            Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

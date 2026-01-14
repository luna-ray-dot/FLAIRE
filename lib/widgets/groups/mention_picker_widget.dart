import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import '../../models/groups/group_member.dart';

/// WhatsApp-style @mention picker with autocomplete
/// Shows member list when user types @ in message input
class MentionPickerOverlay extends StatefulWidget {
  final List<GroupMember> members;
  final String searchQuery;
  final Function(GroupMember) onMemberSelected;
  final VoidCallback onDismiss;
  final double maxHeight;
  final String currentUserId;

  const MentionPickerOverlay({
    super.key,
    required this.members,
    required this.searchQuery,
    required this.onMemberSelected,
    required this.onDismiss,
    this.maxHeight = 250,
    required this.currentUserId,
  });

  @override
  State<MentionPickerOverlay> createState() => _MentionPickerOverlayState();
}

class _MentionPickerOverlayState extends State<MentionPickerOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  int _selectedIndex = 0;
  late List<GroupMember> _filteredMembers;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
    _updateFilteredMembers();
  }

  @override
  void didUpdateWidget(MentionPickerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != oldWidget.searchQuery) {
      _updateFilteredMembers();
    }
  }

  void _updateFilteredMembers() {
    final query = widget.searchQuery.toLowerCase();
    _filteredMembers = widget.members
        .where((m) =>
            m.userId != widget.currentUserId &&
            (m.displayName.toLowerCase().contains(query) ||
                (m.customNickname?.toLowerCase().contains(query) ?? false)))
        .toList();

    _selectedIndex = 0;
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectMember(GroupMember member) {
    HapticFeedback.selectionClick();
    widget.onMemberSelected(member);
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        setState(() {
          _selectedIndex =
              (_selectedIndex + 1).clamp(0, _filteredMembers.length);
        });
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _selectedIndex =
              (_selectedIndex - 1).clamp(0, _filteredMembers.length);
        });
      } else if (event.logicalKey == LogicalKeyboardKey.enter) {
        if (_selectedIndex == 0 && _showEveryoneOption()) {
          // Select everyone - create a placeholder member
          widget.onMemberSelected(_createEveryoneMember());
        } else {
          final adjustedIndex =
              _showEveryoneOption() ? _selectedIndex - 1 : _selectedIndex;
          if (adjustedIndex >= 0 && adjustedIndex < _filteredMembers.length) {
            _selectMember(_filteredMembers[adjustedIndex]);
          }
        }
      } else if (event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onDismiss();
      }
    }
  }

  GroupMember _createEveryoneMember() {
    return GroupMember(
      userId: 'everyone',
      displayName: 'Everyone',
      role: MemberRole.member,
      joinedAt: DateTime.now(),
      permissions: const GroupPermissions(),
      lastSeen: DateTime.now(),
    );
  }

  bool _showEveryoneOption() {
    final query = widget.searchQuery.toLowerCase();
    return query.isEmpty || 'everyone'.contains(query) || 'all'.contains(query);
  }

  @override
  Widget build(BuildContext context) {
    if (_filteredMembers.isEmpty && !_showEveryoneOption()) {
      return const SizedBox.shrink();
    }

    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: _handleKeyEvent,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          alignment: Alignment.bottomCenter,
          child: Container(
            constraints: BoxConstraints(maxHeight: widget.maxHeight),
            decoration: BoxDecoration(
              color: Colors.grey.shade900.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    _buildHeader(),
                    // Divider
                    Container(
                      height: 0.5,
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                    // Member list
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _filteredMembers.length +
                            (_showEveryoneOption() ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (_showEveryoneOption() && index == 0) {
                            return _buildEveryoneItem(index == _selectedIndex);
                          }
                          final adjustedIndex =
                              _showEveryoneOption() ? index - 1 : index;
                          return _buildMemberItem(
                            _filteredMembers[adjustedIndex],
                            index == _selectedIndex,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.alternate_email,
            size: 16,
            color: Colors.blue.shade300,
          ),
          const SizedBox(width: 8),
          Text(
            'Mention a member',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: widget.onDismiss,
            child: Icon(
              Icons.close,
              size: 18,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEveryoneItem(bool isSelected) {
    return GestureDetector(
      onTap: () {
        widget.onMemberSelected(_createEveryoneMember());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.withValues(alpha: 0.2) : Colors.transparent,
        ),
        child: Row(
          children: [
            // Everyone icon
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue.shade400, Colors.purple.shade400],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.groups,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '@everyone',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Notify all members',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            // Indicator
            if (isSelected)
              Icon(
                Icons.check_circle,
                size: 18,
                color: Colors.blue.shade300,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberItem(GroupMember member, bool isSelected) {
    return GestureDetector(
      onTap: () => _selectMember(member),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.withValues(alpha: 0.2) : Colors.transparent,
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 18,
              backgroundImage: member.avatar != null
                  ? CachedNetworkImageProvider(member.avatar!)
                  : null,
              backgroundColor: Colors.grey.shade800,
              child: member.avatar == null
                  ? Text(
                      member.displayNameOrNickname[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            // Name and role
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          member.displayNameOrNickname,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (member.role == MemberRole.admin ||
                          member.role == MemberRole.creator) ...[
                        const SizedBox(width: 6),
                        _buildRoleBadge(member.role),
                      ],
                    ],
                  ),
                  if (member.customNickname != null &&
                      member.customNickname != member.displayName)
                    Text(
                      '@${member.displayName}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                ],
              ),
            ),
            // Online indicator based on lastSeen
            if (_isOnline(member.lastSeen))
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withValues(alpha: 0.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            // Selection indicator
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.check_circle,
                  size: 18,
                  color: Colors.blue.shade300,
                ),
              ),
          ],
        ),
      ),
    );
  }

  bool _isOnline(DateTime lastSeen) {
    return DateTime.now().difference(lastSeen).inMinutes < 5;
  }

  Widget _buildRoleBadge(MemberRole role) {
    final isCreator = role == MemberRole.creator;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isCreator
            ? Colors.amber.withValues(alpha: 0.2)
            : Colors.blue.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isCreator ? 'Creator' : 'Admin',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isCreator ? Colors.amber : Colors.blue.shade300,
        ),
      ),
    );
  }
}

/// Text field with mention detection and rich text display
class MentionTextField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final List<GroupMember> members;
  final String currentUserId;
  final Function(List<String>) onMentionsChanged;
  final Function(String?) onSearchQueryChanged;
  final String hintText;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;

  const MentionTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.members,
    required this.currentUserId,
    required this.onMentionsChanged,
    required this.onSearchQueryChanged,
    this.hintText = 'Type a message...',
    this.maxLines = 4,
    this.onSubmitted,
  });

  @override
  State<MentionTextField> createState() => _MentionTextFieldState();
}

class _MentionTextFieldState extends State<MentionTextField> {
  String? _currentMentionQuery;
  int? _mentionStartIndex;
  final List<String> _mentions = [];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    final cursorPos = widget.controller.selection.baseOffset;

    if (cursorPos < 0) return;

    // Check if we're in a mention context
    final beforeCursor = text.substring(0, cursorPos);
    final lastAtIndex = beforeCursor.lastIndexOf('@');

    if (lastAtIndex != -1) {
      // Check if there's a space between @ and cursor
      final textAfterAt = beforeCursor.substring(lastAtIndex + 1);
      if (!textAfterAt.contains(' ') && !textAfterAt.contains('\n')) {
        // We're in a mention context
        _mentionStartIndex = lastAtIndex;
        _currentMentionQuery = textAfterAt;
        widget.onSearchQueryChanged(_currentMentionQuery);
        return;
      }
    }

    // Not in mention context
    _mentionStartIndex = null;
    _currentMentionQuery = null;
    widget.onSearchQueryChanged(null);
  }

  void insertMention(GroupMember member) {
    if (_mentionStartIndex == null) return;

    final text = widget.controller.text;
    final beforeMention = text.substring(0, _mentionStartIndex!);
    final afterMention = text.substring(
      widget.controller.selection.baseOffset,
    );

    final mentionText = '@${member.displayNameOrNickname} ';
    final newText = '$beforeMention$mentionText$afterMention';

    widget.controller.text = newText;
    widget.controller.selection = TextSelection.collapsed(
      offset: _mentionStartIndex! + mentionText.length,
    );

    // Track mention
    if (member.userId != 'everyone') {
      _mentions.add(member.userId);
    } else {
      // Add all member IDs for @everyone
      _mentions.addAll(widget.members
          .where((m) => m.userId != widget.currentUserId)
          .map((m) => m.userId));
    }
    widget.onMentionsChanged(_mentions);

    // Clear mention context
    _mentionStartIndex = null;
    _currentMentionQuery = null;
    widget.onSearchQueryChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.4),
        ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
      maxLines: widget.maxLines,
      minLines: 1,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: widget.onSubmitted,
    );
  }
}

/// Highlighted mention text widget
/// Renders mentions with special styling like WhatsApp
class MentionHighlightText extends StatelessWidget {
  final String text;
  final List<String> mentionedUserNames;
  final TextStyle baseStyle;
  final TextStyle mentionStyle;
  final VoidCallback? onMentionTap;

  const MentionHighlightText({
    super.key,
    required this.text,
    required this.mentionedUserNames,
    this.baseStyle = const TextStyle(color: Colors.white, fontSize: 15),
    this.mentionStyle = const TextStyle(
      color: Colors.blue,
      fontSize: 15,
      fontWeight: FontWeight.w500,
    ),
    this.onMentionTap,
  });

  @override
  Widget build(BuildContext context) {
    if (mentionedUserNames.isEmpty) {
      return Text(text, style: baseStyle);
    }

    // Build regex pattern from mentioned names
    final pattern =
        mentionedUserNames.map((name) => RegExp.escape('@$name')).join('|');
    final regex = RegExp(pattern, caseSensitive: false);

    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      // Add text before mention
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: baseStyle,
        ));
      }

      // Add mention with special style
      spans.add(TextSpan(
        text: match.group(0),
        style: mentionStyle,
        recognizer: onMentionTap != null
            ? (TapGestureRecognizer()..onTap = onMentionTap)
            : null,
      ));

      lastEnd = match.end;
    }

    // Add remaining text
    if (lastEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastEnd),
        style: baseStyle,
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }
}

/// Compact mention chip for displaying selected mentions
class MentionChip extends StatelessWidget {
  final String name;
  final String? avatar;
  final VoidCallback onRemove;

  const MentionChip({
    super.key,
    required this.name,
    this.avatar,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.blue.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (avatar != null)
            CircleAvatar(
              radius: 10,
              backgroundImage: CachedNetworkImageProvider(avatar!),
            )
          else
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 6),
          Text(
            '@$name',
            style: TextStyle(
              fontSize: 13,
              color: Colors.blue.shade200,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close,
              size: 14,
              color: Colors.blue.shade300,
            ),
          ),
        ],
      ),
    );
  }
}

/// Controller for managing mentions in a message
class MentionController {
  final List<MentionData> _mentions = [];
  final ValueNotifier<List<MentionData>> mentionsNotifier =
      ValueNotifier<List<MentionData>>([]);

  List<MentionData> get mentions => List.unmodifiable(_mentions);
  List<String> get mentionedUserIds => _mentions.map((m) => m.userId).toList();

  void addMention(MentionData mention) {
    if (!_mentions.any((m) => m.userId == mention.userId)) {
      _mentions.add(mention);
      mentionsNotifier.value = List.from(_mentions);
    }
  }

  void removeMention(String userId) {
    _mentions.removeWhere((m) => m.userId == userId);
    mentionsNotifier.value = List.from(_mentions);
  }

  void clear() {
    _mentions.clear();
    mentionsNotifier.value = [];
  }

  void dispose() {
    mentionsNotifier.dispose();
  }
}

/// Data class for a mention
class MentionData {
  final String userId;
  final String displayName;
  final String? avatar;
  final int startIndex;
  final int endIndex;

  MentionData({
    required this.userId,
    required this.displayName,
    this.avatar,
    required this.startIndex,
    required this.endIndex,
  });
}

/// Animated mention badge that appears when someone is mentioned
class MentionNotificationBadge extends StatefulWidget {
  final String mentionedBy;
  final String? mentionedByAvatar;
  final VoidCallback onTap;

  const MentionNotificationBadge({
    super.key,
    required this.mentionedBy,
    this.mentionedByAvatar,
    required this.onTap,
  });

  @override
  State<MentionNotificationBadge> createState() =>
      _MentionNotificationBadgeState();
}

class _MentionNotificationBadgeState extends State<MentionNotificationBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounceAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0, end: -4),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -4, end: 0),
        weight: 1,
      ),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _glowAnimation = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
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
          child: GestureDetector(
            onTap: widget.onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade700,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: _glowAnimation.value),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.alternate_email,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  if (widget.mentionedByAvatar != null)
                    CircleAvatar(
                      radius: 10,
                      backgroundImage:
                          CachedNetworkImageProvider(widget.mentionedByAvatar!),
                    )
                  else
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: Colors.white24,
                      child: Text(
                        widget.mentionedBy[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    '${widget.mentionedBy} mentioned you',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

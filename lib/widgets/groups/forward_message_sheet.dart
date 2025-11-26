import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import '../../models/groups/group_message.dart';

/// WhatsApp-style forward message sheet
/// Allows selecting multiple chats to forward messages to
class ForwardMessageSheet extends StatefulWidget {
  final List<GroupMessage> messagesToForward;
  final List<ForwardableChat> availableChats;
  final Function(List<String> chatIds, List<GroupMessage> messages) onForward;

  const ForwardMessageSheet({
    super.key,
    required this.messagesToForward,
    required this.availableChats,
    required this.onForward,
  });

  @override
  State<ForwardMessageSheet> createState() => _ForwardMessageSheetState();

  /// Show as bottom sheet
  static Future<void> show({
    required BuildContext context,
    required List<GroupMessage> messages,
    required List<ForwardableChat> chats,
    required Function(List<String> chatIds, List<GroupMessage> messages)
        onForward,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ForwardMessageSheet(
        messagesToForward: messages,
        availableChats: chats,
        onForward: onForward,
      ),
    );
  }
}

class _ForwardMessageSheetState extends State<ForwardMessageSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;

  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedChatIds = {};
  String _searchQuery = '';

  // Chat categories
  List<ForwardableChat> get _recentChats =>
      widget.availableChats.where((c) => c.lastMessageAt != null).toList()
        ..sort((a, b) => b.lastMessageAt!.compareTo(a.lastMessageAt!));

  List<ForwardableChat> get _frequentChats =>
      widget.availableChats.where((c) => c.messageCount > 10).toList()
        ..sort((a, b) => b.messageCount.compareTo(a.messageCount));

  List<ForwardableChat> get _filteredChats {
    if (_searchQuery.isEmpty) return widget.availableChats;
    final query = _searchQuery.toLowerCase();
    return widget.availableChats.where((chat) {
      return chat.name.toLowerCase().contains(query) ||
          (chat.participantNames
                  ?.any((name) => name.toLowerCase().contains(query)) ??
              false);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();

    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleChat(String chatId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedChatIds.contains(chatId)) {
        _selectedChatIds.remove(chatId);
      } else {
        _selectedChatIds.add(chatId);
      }
    });
  }

  void _forward() {
    if (_selectedChatIds.isEmpty) return;
    HapticFeedback.mediumImpact();
    widget.onForward(_selectedChatIds.toList(), widget.messagesToForward);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Transform.translate(
            offset: Offset(0, 400 * _slideAnimation.value),
            child: _buildContent(),
          ),
        );
      },
    );
  }

  Widget _buildContent() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            children: [
              // Handle
              _buildHandle(),
              // Header
              _buildHeader(),
              // Search
              _buildSearchBar(),
              // Selected chips
              if (_selectedChatIds.isNotEmpty) _buildSelectedChips(),
              // Chat list
              Expanded(
                child: _searchQuery.isEmpty
                    ? _buildCategorizedList()
                    : _buildSearchResults(),
              ),
              // Forward button
              _buildForwardButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.shade600,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(
              Icons.close,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Forward to...',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${widget.messagesToForward.length} ${widget.messagesToForward.length == 1 ? 'message' : 'messages'}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          // Message preview
          _buildMessagePreview(),
        ],
      ),
    );
  }

  Widget _buildMessagePreview() {
    final message = widget.messagesToForward.first;
    return Container(
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(maxWidth: 80),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.media.isNotEmpty)
            Icon(
              _getMediaIcon(message.media.first.type),
              size: 16,
              color: Colors.white.withValues(alpha: 0.7),
            )
          else
            Text(
              message.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          if (widget.messagesToForward.length > 1)
            Text(
              '+${widget.messagesToForward.length - 1} more',
              style: TextStyle(
                fontSize: 9,
                color: Colors.blue.shade300,
              ),
            ),
        ],
      ),
    );
  }

  IconData _getMediaIcon(String type) {
    switch (type) {
      case 'image':
        return Icons.image;
      case 'video':
        return Icons.videocam;
      case 'audio':
        return Icons.audiotrack;
      default:
        return Icons.insert_drive_file;
    }
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search chats...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
          prefixIcon: Icon(
            Icons.search,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () => _searchController.clear(),
                  icon: Icon(
                    Icons.close,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedChips() {
    final selectedChats = widget.availableChats
        .where((c) => _selectedChatIds.contains(c.id))
        .toList();

    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: selectedChats.length,
        itemBuilder: (context, index) {
          final chat = selectedChats[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _buildSelectedChip(chat),
          );
        },
      ),
    );
  }

  Widget _buildSelectedChip(ForwardableChat chat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.blue.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundImage: chat.avatar != null
                ? CachedNetworkImageProvider(chat.avatar!)
                : null,
            backgroundColor: Colors.grey.shade700,
            child: chat.avatar == null
                ? Text(
                    chat.name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Text(
            chat.name,
            style: TextStyle(
              fontSize: 13,
              color: Colors.blue.shade200,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => _toggleChat(chat.id),
            child: Icon(
              Icons.close,
              size: 16,
              color: Colors.blue.shade300,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorizedList() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // Recent
        if (_recentChats.isNotEmpty) ...[
          _buildSectionHeader('Recent'),
          ..._recentChats.take(5).map(_buildChatTile),
        ],
        // Frequent
        if (_frequentChats.isNotEmpty) ...[
          _buildSectionHeader('Frequently contacted'),
          ..._frequentChats.take(5).map(_buildChatTile),
        ],
        // All chats
        _buildSectionHeader('All Chats'),
        ...widget.availableChats.map(_buildChatTile),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_filteredChats.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No chats found',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _filteredChats.length,
      itemBuilder: (context, index) => _buildChatTile(_filteredChats[index]),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.5),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildChatTile(ForwardableChat chat) {
    final isSelected = _selectedChatIds.contains(chat.id);

    return GestureDetector(
      onTap: () => _toggleChat(chat.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: chat.avatar != null
                      ? CachedNetworkImageProvider(chat.avatar!)
                      : null,
                  backgroundColor: Colors.grey.shade800,
                  child: chat.avatar == null
                      ? Text(
                          chat.name[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                // Group indicator
                if (chat.isGroup)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade900,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.group,
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (chat.participantCount != null || chat.lastMessage != null)
                    Text(
                      chat.isGroup
                          ? '${chat.participantCount} members'
                          : chat.lastMessage ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            // Selection indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Colors.blue
                      : Colors.white.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForwardButton() {
    final isEnabled = _selectedChatIds.isNotEmpty;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            // Selected count
            if (_selectedChatIds.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${_selectedChatIds.length} selected',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.blue.shade200,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const Spacer(),
            // Forward button
            ElevatedButton.icon(
              onPressed: isEnabled ? _forward : null,
              icon: const Icon(Icons.send, size: 18),
              label: const Text('Forward'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                disabledBackgroundColor: Colors.grey.shade800,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Model for a chat that can receive forwarded messages
class ForwardableChat {
  final String id;
  final String name;
  final String? avatar;
  final bool isGroup;
  final int? participantCount;
  final List<String>? participantNames;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int messageCount;

  ForwardableChat({
    required this.id,
    required this.name,
    this.avatar,
    this.isGroup = false,
    this.participantCount,
    this.participantNames,
    this.lastMessage,
    this.lastMessageAt,
    this.messageCount = 0,
  });

  factory ForwardableChat.fromGroup({
    required String id,
    required String name,
    String? avatar,
    required int memberCount,
    String? lastMessage,
    DateTime? lastMessageAt,
    int messageCount = 0,
  }) {
    return ForwardableChat(
      id: id,
      name: name,
      avatar: avatar,
      isGroup: true,
      participantCount: memberCount,
      lastMessage: lastMessage,
      lastMessageAt: lastMessageAt,
      messageCount: messageCount,
    );
  }

  factory ForwardableChat.fromUser({
    required String id,
    required String name,
    String? avatar,
    String? lastMessage,
    DateTime? lastMessageAt,
    int messageCount = 0,
  }) {
    return ForwardableChat(
      id: id,
      name: name,
      avatar: avatar,
      isGroup: false,
      lastMessage: lastMessage,
      lastMessageAt: lastMessageAt,
      messageCount: messageCount,
    );
  }
}

/// Quick forward FAB that appears when messages are selected
class QuickForwardFAB extends StatefulWidget {
  final int selectedCount;
  final VoidCallback onPressed;

  const QuickForwardFAB({
    super.key,
    required this.selectedCount,
    required this.onPressed,
  });

  @override
  State<QuickForwardFAB> createState() => _QuickForwardFABState();
}

class _QuickForwardFABState extends State<QuickForwardFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    if (widget.selectedCount > 0) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(QuickForwardFAB oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedCount > 0 && oldWidget.selectedCount == 0) {
      _controller.forward();
    } else if (widget.selectedCount == 0 && oldWidget.selectedCount > 0) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: FloatingActionButton.extended(
        onPressed: widget.onPressed,
        backgroundColor: Colors.blue.shade600,
        icon: const Icon(Icons.forward),
        label: Text('Forward (${widget.selectedCount})'),
      ),
    );
  }
}

/// Forward confirmation dialog
class ForwardConfirmationDialog extends StatelessWidget {
  final List<ForwardableChat> selectedChats;
  final int messageCount;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const ForwardConfirmationDialog({
    super.key,
    required this.selectedChats,
    required this.messageCount,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey.shade900,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.forward,
                size: 32,
                color: Colors.blue.shade300,
              ),
            ),
            const SizedBox(height: 16),
            // Title
            const Text(
              'Forward Messages',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            // Description
            Text(
              'Forward $messageCount ${messageCount == 1 ? 'message' : 'messages'} to ${selectedChats.length} ${selectedChats.length == 1 ? 'chat' : 'chats'}?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 16),
            // Chat previews
            if (selectedChats.length <= 3)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: selectedChats.map((chat) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 10,
                          backgroundImage: chat.avatar != null
                              ? CachedNetworkImageProvider(chat.avatar!)
                              : null,
                          backgroundColor: Colors.grey.shade700,
                          child: chat.avatar == null
                              ? Text(
                                  chat.name[0],
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: Colors.white,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          chat.name,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 24),
            // Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Forward'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

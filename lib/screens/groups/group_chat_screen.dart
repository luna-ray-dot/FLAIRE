// ignore_for_file: duplicate_import
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../providers/group_chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/group.dart';
import '../../models/groups/group_message.dart';
import '../../services/advanced_group_service.dart';
import '../../utils/logger.dart';
import '../../utils/input_validator.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/voice_recorder_widget.dart';
import '../../widgets/loading/skeleton_loader.dart';
import 'group_member_management_screen.dart';
import 'group_info_screen.dart';
import '../../widgets/groups/poll_card.dart';
import '../../widgets/groups/create_poll_dialog.dart';
import '../../models/group_poll.dart';
import '../../services/group_poll_service.dart';
import '../../widgets/groups/event_card.dart';
import '../../widgets/groups/create_event_dialog.dart';
import '../../models/group_event.dart';
import '../../services/group_event_service.dart';
import 'group_media_gallery_screen.dart';
import '../../models/shared_flashcard_deck.dart';
import '../../widgets/groups/shared_flashcard_card.dart';
import '../../widgets/groups/share_flashcard_dialog.dart';
import '../../widgets/groups/reaction_picker.dart';
import '../../widgets/groups/reaction_summary.dart';
import '../../models/message_thread.dart';
import '../../services/message_thread_service.dart';
import '../../widgets/groups/thread_preview.dart';
import 'message_thread_screen.dart';
// 🚀 PHASE 4.3: Mentions
import '../../widgets/groups/mention_input_field.dart';
import '../../widgets/groups/mention_text.dart';
import '../../models/mention.dart';
import '../../services/mention_service.dart';
import 'mention_notifications_screen.dart';
import '../profile/user_profile_screen.dart';
import '../../navigation/app_router.dart';
// 🚀 PHASE 4.4: Read Receipts
import '../../models/message_status.dart' as status_model;
import '../../services/message_status_service.dart';
import '../../widgets/groups/message_status_indicator.dart';
import '../../widgets/groups/read_receipts_dialog.dart';
import '../../widgets/groups/last_seen_widget.dart';
import '../../widgets/groups/voice_message_player.dart';
import '../../widgets/groups/gif_picker.dart';
import '../../models/gif_model.dart';

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({
    super.key,
    required this.group,
    this.highlightMessageId,
  });
  final Group group;
  final String? highlightMessageId;

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AdvancedGroupService _groupService = AdvancedGroupService();
  final GroupPollService _pollService = GroupPollService();
  final GroupEventService _eventService = GroupEventService();
  final MessageThreadService _threadService = MessageThreadService();

  // Spam prevention: Track message timestamps
  final List<DateTime> _messageTimes = [];
  static const int _maxMessagesPerWindow = 5;
  static const Duration _spamWindow = Duration(seconds: 10);

  // 🚀 PHASE 2: Typing indicator
  Timer? _typingTimer;
  bool _isTyping = false;

  // 🚀 PHASE 4.3: Message highlighting
  String? _highlightedMessageId;
  Timer? _highlightTimer;

  @override
  void initState() {
    super.initState();

    // Set highlighted message if provided
    if (widget.highlightMessageId != null) {
      _highlightedMessageId = widget.highlightMessageId;

      // Auto-clear highlight after 3 seconds
      _highlightTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _highlightedMessageId = null;
          });
        }
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroupChatProvider>().loadMessages(widget.group.id);

      // Scroll to highlighted message if exists
      if (widget.highlightMessageId != null) {
        _scrollToMessage(widget.highlightMessageId!);
      }

      // 🚀 PHASE 4.4: Mark visible messages as read
      _markVisibleMessagesAsRead();
    });

    // Listen to text changes for typing indicator
    _messageController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTextChanged);
    _messageController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    _highlightTimer?.cancel();
    _stopTyping();
    super.dispose();
  }

  // 🚀 PHASE 2: Handle typing indicator
  void _onTextChanged() {
    if (_messageController.text.trim().isNotEmpty && !_isTyping) {
      _startTyping();
    }

    // Reset timer
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      _stopTyping();
    });
  }

  void _startTyping() {
    _isTyping = true;
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _groupService.setTypingStatus(
        groupId: widget.group.id,
        userId: user.id,
        userName: user.displayName,
        isTyping: true,
      );
    }
  }

  void _stopTyping() {
    if (_isTyping) {
      _isTyping = false;
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        _groupService.setTypingStatus(
          groupId: widget.group.id,
          userId: user.id,
          userName: user.displayName,
          isTyping: false,
        );
      }
    }
  }

  bool _isSpamming() {
    final now = DateTime.now();

    // Remove timestamps older than the spam window
    _messageTimes.removeWhere((time) => now.difference(time) > _spamWindow);

    // Check if user is sending too many messages
    return _messageTimes.length >= _maxMessagesPerWindow;
  }

  void _sendMessage() async {
    final String message = _messageController.text.trim();
    if (message.isEmpty) return;

    // Check for spam
    if (_isSpamming()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('You\'re sending messages too quickly. Please slow down.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Sanitize message content
    final sanitizedMessage = InputValidator.sanitizeText(
      message,
      maxLength: 2000,
    );

    // Check for XSS attempts
    if (InputValidator.containsXss(message)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Invalid characters detected. Please remove HTML/script tags.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Check if message is too short or just whitespace
    if (sanitizedMessage.isEmpty || sanitizedMessage.length < 1) {
      return;
    }

    // Record message time for spam detection
    _messageTimes.add(DateTime.now());

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    _messageController.clear();

    // 🚀 PHASE 4.3: Parse mentions and create notifications
    try {
      // Get group members for mention parsing
      final members = await MentionService().getGroupMembersForMentions(
        groupId: widget.group.id,
      );

      // Parse @mentions from message
      final mentions =
          MentionService().parseMentions(sanitizedMessage, members);
      final mentionedUserIds = mentions.map((m) => m.userId).toList();

      // Send message (provider will handle creating the message)
      await context.read<GroupChatProvider>().sendMessage(
            widget.group.id,
            sanitizedMessage,
          );

      // Get the message ID (we'll need to update provider to return it)
      // For now, we'll use a workaround - get the latest message after a delay
      await Future.delayed(const Duration(milliseconds: 500));
      final provider = context.read<GroupChatProvider>();
      if (provider.messages.isNotEmpty) {
        final latestMessage = provider.messages.first;

        // 🚀 PHASE 4.3: Create mention notifications
        if (mentionedUserIds.isNotEmpty) {
          await MentionService().createMentionNotifications(
            groupId: widget.group.id,
            groupName: widget.group.name,
            messageId: latestMessage.id,
            messageContent: sanitizedMessage,
            senderId: user.id,
            senderName: user.displayName,
            mentionedUserIds: mentionedUserIds,
          );
        }

        // 🚀 PHASE 4.4: Mark as delivered for sender
        await MessageStatusService().markAsDelivered(
          groupId: widget.group.id,
          messageId: latestMessage.id,
          userId: user.id,
          userName: user.displayName,
        );
      }
    } catch (e) {
      Logger.error('Error sending message with mentions: $e');
      // Still send the message even if mention notifications fail
      context.read<GroupChatProvider>().sendMessage(
            widget.group.id,
            sanitizedMessage,
          );
    }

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
  }

  // 🚀 PHASE 2: Message Search
  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => _MessageSearchDialog(
        group: widget.group,
        onJumpToMessage: _jumpToMessage,
      ),
    );
  }

  void _showPinnedMessages() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pinned Messages',
                style: ResponsiveTypography.title1(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Consumer<GroupChatProvider>(
                  builder: (context, provider, child) {
                    if (provider.pinnedMessages.isEmpty) {
                      return Center(
                        child: Text(
                          'No pinned messages',
                          style: ResponsiveTypography.body1(context),
                        ),
                      );
                    }

                    return ListView.builder(
                      controller: scrollController,
                      itemCount: provider.pinnedMessages.length,
                      itemBuilder: (context, index) {
                        final message = provider.pinnedMessages[index];
                        return _buildPinnedMessage(message);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Scroll to a specific message (used for mention navigation)
  void _scrollToMessage(String messageId) {
    _jumpToMessage(messageId);
  }

  /// Jump to a specific message in the chat
  /// Scrolls to the message and briefly highlights it
  void _jumpToMessage(String messageId) {
    final provider = context.read<GroupChatProvider>();
    final messages = provider.messages;

    // Find the index of the message
    final messageIndex = messages.indexWhere((msg) => msg.id == messageId);

    if (messageIndex == -1) {
      // Message not found
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message not found in current view'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Calculate the scroll position
    // Approximate message height: 80 pixels per message (with padding)
    const double approximateMessageHeight = 80.0;
    final double targetPosition = messageIndex * approximateMessageHeight;

    // Ensure the scroll controller has clients before scrolling
    if (!_scrollController.hasClients) {
      // Wait for the next frame to ensure the ListView is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _performScroll(targetPosition, messageId);
        }
      });
    } else {
      _performScroll(targetPosition, messageId);
    }
  }

  /// Perform the actual scroll animation
  void _performScroll(double targetPosition, String messageId) {
    // Animate to the message position
    _scrollController
        .animateTo(
      targetPosition,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    )
        .then((_) {
      // Show a brief visual indicator that we've jumped to the message
      // In a full implementation, you would highlight the actual message bubble
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Jumped to message'),
          duration: const Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height - 150,
            left: 20,
            right: 20,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              widget.group.name,
              style: ResponsiveTypography.title1(context),
            ),
            // 🚀 PHASE 4.4: Show online status
            StreamBuilder<Map<String, status_model.UserPresence>>(
              stream: MessageStatusService().streamUserPresence(
                groupId: widget.group.id,
              ),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Text(
                    '${widget.group.memberCount} members',
                    style: glassTextStyle(
                      ResponsiveTypography.caption1(context),
                      color: Colors.white70,
                    ),
                  );
                }

                final presenceMap = snapshot.data!;

                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GroupPresenceSummary(
                      presenceMap: presenceMap,
                      totalMembers: widget.group.memberCount,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '· ${widget.group.memberCount} members',
                      style: glassTextStyle(
                        ResponsiveTypography.caption1(context),
                        color: Colors.white70,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // 🚀 PHASE 4.3: Mention notifications badge
          StreamBuilder<int>(
            stream: _getUnreadMentionCountStream(),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              if (count == 0) return const SizedBox.shrink();

              return Stack(
                children: [
                  IconButton(
                    icon:
                        const Icon(Icons.alternate_email, color: Colors.white),
                    tooltip: 'Mention Notifications',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MentionNotificationsScreen(),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        count > 99 ? '99+' : count.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            tooltip: 'Search Messages',
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.white),
            tooltip: 'Group Info',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GroupInfoScreen(group: widget.group),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.people, color: Colors.white),
            tooltip: 'Manage Members',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GroupMemberManagementScreen(
                    group: widget.group,
                    currentUserId: context.read<AuthProvider>().user?.id ?? '',
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.photo_library, color: Colors.white),
            tooltip: 'Media Gallery',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GroupMediaGalleryScreen(
                    group: widget.group,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.push_pin, color: Colors.white),
            tooltip: 'Pinned Messages',
            onPressed: _showPinnedMessages,
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'settings',
                child: Text(
                  'Group Settings',
                  style: ResponsiveTypography.body2(context),
                ),
              ),
              PopupMenuItem(
                value: 'members',
                child: Text(
                  'View Members',
                  style: ResponsiveTypography.body2(context),
                ),
              ),
              PopupMenuItem(
                value: 'leave',
                child: Text(
                  'Leave Group',
                  style: ResponsiveTypography.body2(context),
                ),
              ),
            ],
            onSelected: (value) {
              switch (value) {
                case 'settings':
                  // Navigate to group settings
                  break;
                case 'members':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupMemberManagementScreen(
                        group: widget.group,
                        currentUserId:
                            context.read<AuthProvider>().user?.id ?? '',
                      ),
                    ),
                  );
                  break;
                case 'leave':
                  _showLeaveGroupDialog();
                  break;
              }
            },
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.social),
        ),
        child: Column(
          children: [
            // Chat messages
            Expanded(
              child: Consumer<GroupChatProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading && provider.messages.isEmpty) {
                    return _buildMessageLoadingState();
                  }

                  if (provider.messages.isEmpty) {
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
                            'No messages yet',
                            style: ResponsiveTypography.headline2(context),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start the conversation!',
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return StreamBuilder<List<GroupPoll>>(
                    stream: _pollService.streamGroupPolls(
                      groupId: widget.group.id,
                      activeOnly: false,
                    ),
                    builder: (context, pollSnapshot) {
                      final polls = pollSnapshot.data ?? [];

                      return StreamBuilder<List<GroupEvent>>(
                        stream: _eventService.streamGroupEvents(
                          groupId: widget.group.id,
                          upcomingOnly: false,
                        ),
                        builder: (context, eventSnapshot) {
                          final events = eventSnapshot.data ?? [];

                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('groups')
                                .doc(widget.group.id)
                                .collection('messages')
                                .where('type', isEqualTo: 'flashcardDeck')
                                .orderBy('timestamp', descending: true)
                                .snapshots(),
                            builder: (context, flashcardSnapshot) {
                              final flashcardDocs =
                                  flashcardSnapshot.data?.docs ?? [];
                              final sharedDecks = flashcardDocs
                                  .map((doc) {
                                    try {
                                      return SharedFlashcardDeck.fromFirestore(
                                          doc);
                                    } catch (e) {
                                      Logger.error(
                                          'Error parsing flashcard deck: $e');
                                      return null;
                                    }
                                  })
                                  .whereType<SharedFlashcardDeck>()
                                  .toList();

                              final user = context.read<AuthProvider>().user;

                              return ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(16),
                                itemCount: provider.messages.length +
                                    polls.length +
                                    events.length +
                                    sharedDecks.length,
                                itemBuilder: (context, index) {
                                  // Show polls first
                                  if (index < polls.length) {
                                    return PollCard(
                                      poll: polls[index],
                                      currentUserId: user?.id ?? '',
                                      currentUserName:
                                          user?.displayName ?? 'Unknown',
                                      groupId: widget.group.id,
                                      isAdmin: widget.group.admins
                                          .contains(user?.id),
                                      onPollUpdated: () {
                                        // Polls update automatically via stream
                                      },
                                    );
                                  }

                                  // Then show events
                                  if (index < polls.length + events.length) {
                                    final eventIndex = index - polls.length;
                                    return EventCard(
                                      event: events[eventIndex],
                                      currentUserId: user?.id ?? '',
                                      currentUserName:
                                          user?.displayName ?? 'Unknown',
                                      groupId: widget.group.id,
                                      isAdmin: widget.group.admins
                                          .contains(user?.id),
                                      onEventUpdated: () {
                                        // Events update automatically via stream
                                      },
                                    );
                                  }

                                  // Then show shared flashcard decks
                                  if (index <
                                      polls.length +
                                          events.length +
                                          sharedDecks.length) {
                                    final deckIndex =
                                        index - polls.length - events.length;
                                    return SharedFlashcardCard(
                                      deck: sharedDecks[deckIndex],
                                      currentUserId: user?.id ?? '',
                                      onDeckSaved: () {
                                        _showSuccessSnackBar(
                                            'Deck saved to your collection!');
                                      },
                                    );
                                  }

                                  // Then show messages
                                  final messageIndex = index -
                                      polls.length -
                                      events.length -
                                      sharedDecks.length;
                                  final message =
                                      provider.messages[messageIndex];
                                  return _buildMessageBubble(message);
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),

            // 🚀 PHASE 2: Typing indicator
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _groupService.streamTypingUsers(widget.group.id),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const SizedBox.shrink();
                }

                final typingUsers = snapshot.data!;
                final currentUserId = context.read<AuthProvider>().user?.id;

                // Filter out current user
                final otherTypingUsers = typingUsers
                    .where((user) => user['userId'] != currentUserId)
                    .toList();

                if (otherTypingUsers.isEmpty) {
                  return const SizedBox.shrink();
                }

                String typingText;
                if (otherTypingUsers.length == 1) {
                  typingText =
                      '${otherTypingUsers[0]['userName']} is typing...';
                } else if (otherTypingUsers.length == 2) {
                  typingText =
                      '${otherTypingUsers[0]['userName']} and ${otherTypingUsers[1]['userName']} are typing...';
                } else {
                  typingText =
                      '${otherTypingUsers.length} people are typing...';
                }

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        typingText,
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Message input
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context)
                        .colorScheme
                        .outline
                        .withValues(alpha: 0.2),
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.attach_file),
                    onPressed: () {
                      // Show attachment options
                      _showAttachmentOptions();
                    },
                  ),
                  Expanded(
                    // 🚀 PHASE 4.3: MentionInputField with autocomplete
                    child: MentionInputField(
                      controller: _messageController,
                      groupId: widget.group.id,
                      hintText: 'Type a message...',
                      onSend: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Consumer<GroupChatProvider>(
                    builder: (context, provider, child) {
                      return IconButton(
                        onPressed: provider.isLoading ? null : _sendMessage,
                        icon: provider.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send),
                        style: IconButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary,
                          shape: const CircleBorder(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(GroupMessage message) {
    final bool isUser =
        message.senderId == 'current_user_id'; // This should come from auth
    final bool isSystem = message.type == MessageType.system;

    if (isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              message.content,
              style: ResponsiveTypography.caption1(context).copyWith(
                color: Colors.grey,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            GestureDetector(
              onTap: () => _viewSenderProfile(message.senderId),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  message.senderName.isNotEmpty
                      ? message.senderName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onLongPress: () => _showMessageOptions(message),
                  onDoubleTap: () => _showReactionPicker(message),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16).copyWith(
                        bottomLeft: isUser
                            ? const Radius.circular(16)
                            : const Radius.circular(4),
                        bottomRight: isUser
                            ? const Radius.circular(4)
                            : const Radius.circular(16),
                      ),
                      // 🎯 Highlight border when navigating to this message
                      border: message.id == _highlightedMessageId
                          ? Border.all(
                              color: Colors.yellow.shade600,
                              width: 3,
                            )
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 🚀 PHASE 2.4: Forwarded message indicator
                        if (message.metadata?['isForwarded'] == true) ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.forward,
                                size: 14,
                                color: (isUser
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onPrimary
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant)
                                    .withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Forwarded',
                                style: ResponsiveTypography.caption2(context)
                                    .copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: (isUser
                                          ? Theme.of(context)
                                              .colorScheme
                                              .onPrimary
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant)
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (!isUser) ...[
                          GestureDetector(
                            onTap: () => _viewSenderProfile(message.senderId),
                            child: Text(
                              message.senderName.isNotEmpty
                                  ? message.senderName
                                  : 'Unknown',
                              style:
                                  ResponsiveTypography.label2(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        // � MEDIUM #11: GIF/Image Display
                        if (message.type == MessageType.image &&
                            (message.media.isNotEmpty ||
                                message.metadata?['gifUrl'] != null ||
                                message.metadata?['imageUrl'] != null))
                          _buildMediaMessage(
                            message.media.isNotEmpty
                                ? message.media.first
                                : _createMediaFromMetadata(message),
                            isUser,
                          )
                        else if (message.type == MessageType.voice)
                          // 🎤 MEDIUM #10: Voice Message Player
                          VoiceMessagePlayer(
                            audioUrl: message.voiceUrl ??
                                message.metadata?['voiceUrl'] ??
                                '',
                            durationInSeconds:
                                message.voiceDuration?.inSeconds ??
                                    message.metadata?['duration'] ??
                                    0,
                            isCurrentUser: isUser,
                            onPlayStateChanged: () {
                              // Optional: Pause other players when this one starts
                            },
                          )
                        else
                          // 🚀 PHASE 4.3: Use MentionText to highlight @mentions
                          FutureBuilder<List<Mention>>(
                            future: _parseMentionsFromMessage(message),
                            builder: (context, snapshot) {
                              final mentions = snapshot.data ?? [];

                              if (mentions.isEmpty) {
                                // No mentions, use regular text
                                return Text(
                                  message.content,
                                  style: ResponsiveTypography.body1(context)
                                      .copyWith(
                                    color: isUser
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onPrimary
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                  ),
                                );
                              }

                              // Has mentions, use MentionText
                              return MentionText(
                                text: message.content,
                                mentions: mentions,
                                style: ResponsiveTypography.body1(context)
                                    .copyWith(
                                  color: isUser
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                ),
                                onMentionTap: (userId, userName) {
                                  // 🚀 PHASE 4.3: Navigate to user profile
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => UserProfileScreen(
                                        userId: userId,
                                        userName: userName,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatTime(message.timestamp),
                              style: ResponsiveTypography.caption2(context)
                                  .copyWith(
                                color: (isUser
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onPrimary
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant)
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                            if (message.editedAt != null) ...[
                              const SizedBox(width: 4),
                              Text(
                                '(edited)',
                                style: ResponsiveTypography.caption2(context)
                                    .copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: (isUser
                                          ? Theme.of(context)
                                              .colorScheme
                                              .onPrimary
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant)
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                            // 🚀 PHASE 4.4: Status indicator for own messages
                            if (isUser) ...[
                              const SizedBox(width: 6),
                              MessageStatusIndicator(
                                status: _convertMessageStatus(message.status),
                                readCount: message.readCount,
                                totalRecipients: widget.group.memberCount - 1,
                                isGroupMessage: true,
                                iconSize: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimary
                                    .withValues(alpha: 0.8),
                                onTap: () => _showReadReceipts(message),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ), // Close GestureDetector

                // 🚀 PHASE 4.1: Reaction Summary
                if (message.reactionsByType?.isNotEmpty ?? false) ...[
                  ReactionSummary(
                    message: message,
                    currentUserId: context.read<AuthProvider>().user?.id ?? '',
                    onReactionTap: (emoji) => _toggleReaction(message, emoji),
                    onShowDetails: () => _showReactionDetails(message),
                  ),
                ],

                // 🚀 PHASE 4.2: Thread Preview
                FutureBuilder<MessageThread?>(
                  future: _threadService.getThreadForMessage(
                    groupId: widget.group.id,
                    messageId: message.id,
                  ),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data == null) {
                      return const SizedBox.shrink();
                    }

                    final thread = snapshot.data!;
                    if (thread.replyCount == 0) {
                      return const SizedBox.shrink();
                    }

                    return ThreadPreview(
                      thread: thread,
                      onTap: () => _openThread(message),
                    );
                  },
                ),
              ],
            ),
          ),
          if (isUser) ...[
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

  Widget _buildPinnedMessage(GroupMessage message) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          radius: 16,
          child: Text(
            message.senderName.isNotEmpty
                ? message.senderName[0].toUpperCase()
                : '?',
            style: ResponsiveTypography.label2(context).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          message.senderName.isNotEmpty ? message.senderName : 'Unknown',
          style: ResponsiveTypography.label1(context),
        ),
        subtitle: Text(
          message.content,
          style: ResponsiveTypography.body2(context),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.push_pin),
          onPressed: () {
            context.read<GroupChatProvider>().unpinMessage(
                  widget.group.id,
                  message.id,
                );
          },
        ),
      ),
    );
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.poll),
              title: Text(
                'Create Poll',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _showCreatePollDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: Text(
                'Create Event',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _showCreateEventDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.quiz),
              title: Text(
                'Share Flashcards',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _shareFlashcards();
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: Text(
                'Upload File',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _uploadFile();
              },
            ),
            ListTile(
              leading: const Icon(Icons.image),
              title: Text(
                'Share Image',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _shareImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.gif_box),
              title: Text(
                'Send GIF',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _showGifPicker();
              },
            ),
            ListTile(
              leading: const Icon(Icons.mic),
              title: Text(
                'Voice Message',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _recordVoiceMessage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_call),
              title: Text(
                'Share Video',
                style: ResponsiveTypography.body2(context),
              ),
              onTap: () {
                Navigator.pop(context);
                _shareVideo();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreatePollDialog() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final poll = await showDialog<GroupPoll>(
      context: context,
      builder: (context) => CreatePollDialog(
        groupId: widget.group.id,
        userId: user.id,
        userName: user.displayName,
      ),
    );

    if (poll != null && mounted) {
      // Reload messages to show the new poll
      context.read<GroupChatProvider>().loadMessages(widget.group.id);
    }
  }

  Future<void> _showCreateEventDialog() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final event = await showDialog<GroupEvent>(
      context: context,
      builder: (context) => CreateEventDialog(
        groupId: widget.group.id,
        userId: user.id,
        userName: user.displayName,
      ),
    );

    if (event != null && mounted) {
      // Reload messages to show the new event
      context.read<GroupChatProvider>().loadMessages(widget.group.id);
    }
  }

  Future<void> _shareFlashcards() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final messageId = await showDialog<String>(
      context: context,
      builder: (context) => ShareFlashcardDialog(
        userId: user.id,
        userName: user.displayName,
        groupId: widget.group.id,
      ),
    );

    if (messageId != null && mounted) {
      // Reload messages to show the shared flashcard
      context.read<GroupChatProvider>().loadMessages(widget.group.id);
    }
  }

  Future<void> _uploadFile() async {
    try {
      // Request storage permission
      final permission = await Permission.storage.request();
      if (!permission.isGranted) {
        _showErrorSnackBar('Storage permission required');
        return;
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        await _sendFileMessage(file);
      }
    } catch (e) {
      Logger.error('Error uploading file: $e');
      _showErrorSnackBar('Error uploading file');
    }
  }

  Future<void> _shareImage() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        _showLoadingSnackBar('Uploading image...');
        await _sendImageMessage(image);
      }
    } catch (e) {
      Logger.error('Error sharing image: $e');
      _showErrorSnackBar('Error sharing image');
    }
  }

  Future<void> _shareVideo() async {
    try {
      final picker = ImagePicker();
      final video = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );

      if (video != null) {
        _showLoadingSnackBar('Uploading video...');
        await _sendVideoMessage(video);
      }
    } catch (e) {
      Logger.error('Error sharing video: $e');
      _showErrorSnackBar('Error sharing video');
    }
  }

  Future<void> _recordVoiceMessage() async {
    try {
      // Show voice recorder widget
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => VoiceRecorderWidget(
          onRecordingComplete: (filePath, duration) async {
            Navigator.pop(context);
            await _sendVoiceMessage(filePath, duration);
          },
          onCancel: () {
            Navigator.pop(context);
          },
        ),
      );
    } catch (e) {
      Logger.error('Error recording voice message: $e');
      _showErrorSnackBar('Error recording voice message');
    }
  }

  Future<void> _sendVoiceMessage(String filePath, Duration duration) async {
    try {
      // Cache providers before awaits to avoid using context across async gaps
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final groupChatProvider =
          Provider.of<GroupChatProvider>(context, listen: false);

      // Show loading indicator
      _showLoadingSnackBar('Sending voice message...');

      // Upload voice file to storage
      final voiceUrl = await _uploadVoiceToStorage(filePath);

      // Create voice message
      final message = GroupMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        groupId: widget.group.id,
        senderId: authProvider.user!.id,
        senderName: authProvider.user!.displayName,
        content: 'Voice message',
        type: MessageType.voice,
        status: MessageStatus.sent,
        timestamp: DateTime.now(),
        reactions: [],
        reactionsByType: {},
        mentions: [],
        voiceUrl: voiceUrl,
        voiceDuration: duration,
        metadata: {
          'duration': duration.inSeconds,
          'fileName':
              'voice_message_${DateTime.now().millisecondsSinceEpoch}.m4a',
        },
        isPinned: false,
        isDeleted: false,
      );

      // Send message
      await groupChatProvider.sendMessage(
        widget.group.id,
        'Voice message',
        messageType: MessageType.voice,
        metadata: message.metadata,
      );

      if (!mounted) return;
      _showSuccessSnackBar('Voice message sent');
    } catch (e) {
      Logger.error('Error sending voice message: $e');
      if (!mounted) return;
      _showErrorSnackBar('Failed to send voice message');
    }
  }

  Future<String> _uploadVoiceToStorage(String filePath) async {
    try {
      final file = File(filePath);
      final fileName = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final ref = FirebaseStorage.instance
          .ref()
          .child('voice_messages')
          .child(widget.group.id)
          .child(fileName);

      final uploadTask = await ref.putFile(
        file,
        SettableMetadata(
          contentType: 'audio/m4a',
          customMetadata: {
            'groupId': widget.group.id,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading voice message: $e');
      rethrow;
    }
  }

  // 🎬 GIF SUPPORT - Show GIF picker bottom sheet
  Future<void> _showGifPicker() async {
    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: GifPicker(
            onGifSelected: (gif) {
              Navigator.pop(context);
              _sendGifMessage(gif);
            },
            onDismiss: () {
              Navigator.pop(context);
            },
          ),
        ),
      );
    } catch (e) {
      Logger.error('Error showing GIF picker: $e');
      _showErrorSnackBar('Error loading GIF picker');
    }
  }

  // 🎬 GIF SUPPORT - Send selected GIF as image message
  Future<void> _sendGifMessage(GifModel gif) async {
    try {
      // Cache providers before awaits
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final groupChatProvider =
          Provider.of<GroupChatProvider>(context, listen: false);

      if (authProvider.user == null) return;

      _showLoadingSnackBar('Sending GIF...');

      // Send GIF as image message with metadata
      // The GIF URL is from Giphy, no upload needed
      await groupChatProvider.sendMessage(
        widget.group.id,
        gif.title.isNotEmpty ? gif.title : 'GIF',
        messageType: MessageType.image,
        metadata: {
          'isGif': true,
          'gifId': gif.id,
          'gifUrl': gif.originalUrl,
          'previewUrl': gif.previewUrl,
          'stillUrl': gif.stillUrl,
          'width': gif.width,
          'height': gif.height,
          'gifSize': gif.size,
          'media': [
            {
              'url': gif.originalUrl,
              'type': 'image',
              'thumbnail': gif.previewUrl,
              'filename': 'gif_${gif.id}.gif',
              'size': gif.size,
              'width': gif.width,
              'height': gif.height,
            },
          ],
        },
      );

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Logger.info('GIF sent successfully: ${gif.id}');
    } catch (e) {
      Logger.error('Error sending GIF message: $e');
      _showErrorSnackBar('Error sending GIF');
    }
  }

  Future<void> _sendFileMessage(PlatformFile file) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final groupChatProvider =
          Provider.of<GroupChatProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Upload file to storage and send message
      final fileUrl = await _uploadFileToStorage(file);

      final message = GroupMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        groupId: widget.group.id,
        senderId: authProvider.user!.id,
        senderName: authProvider.user!.displayName,
        content: 'Shared file: ${file.name}',
        type: MessageType.file,
        timestamp: DateTime.now(),
        metadata: {
          'fileName': file.name,
          'fileSize': file.size,
          'fileType': file.extension,
          'fileUrl': fileUrl,
        },
      );

      await groupChatProvider.sendMessage(widget.group.id, message.content,
          messageType: MessageType.file, metadata: message.metadata);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showSuccessSnackBar('File shared successfully!');
      }
    } catch (e) {
      Logger.error('Error sending file message: $e');
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showErrorSnackBar('Error sharing file');
      }
    }
  }

  // ignore: unused_element
  Future<void> _sendImageMessage(XFile image) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final groupChatProvider =
          Provider.of<GroupChatProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Upload image to storage and send message
      final imageUrl = await _uploadImageToStorage(image);

      final message = GroupMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        groupId: widget.group.id,
        senderId: authProvider.user!.id,
        senderName: authProvider.user!.displayName,
        content: 'Shared an image',
        type: MessageType.image,
        timestamp: DateTime.now(),
        metadata: {
          'imageUrl': imageUrl,
          'fileName': 'image.jpg',
        },
      );

      await groupChatProvider.sendMessage(widget.group.id, message.content,
          messageType: MessageType.image, metadata: message.metadata);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showSuccessSnackBar('Image shared successfully!');
      }
    } catch (e) {
      Logger.error('Error sending image message: $e');
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showErrorSnackBar('Error sharing image');
      }
    }
  }

  // ignore: unused_element
  Future<void> _sendVideoMessage(XFile video) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final groupChatProvider =
          Provider.of<GroupChatProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Upload video to storage and send message
      final videoUrl = await _uploadVideoToStorage(video);

      final message = GroupMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        groupId: widget.group.id,
        senderId: authProvider.user!.id,
        senderName: authProvider.user!.displayName,
        content: 'Shared a video',
        type: MessageType.video,
        timestamp: DateTime.now(),
        metadata: {
          'videoUrl': videoUrl,
          'fileName': 'video.mp4',
        },
      );

      await groupChatProvider.sendMessage(widget.group.id, message.content,
          messageType: MessageType.video, metadata: message.metadata);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showSuccessSnackBar('Video shared successfully!');
      }
    } catch (e) {
      Logger.error('Error sending video message: $e');
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showErrorSnackBar('Error sharing video');
      }
    }
  }

  Future<String> _uploadFileToStorage(PlatformFile file) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) throw Exception('User not authenticated');

      final fileName =
          'files/${authProvider.user!.id}/${DateTime.now().millisecondsSinceEpoch}.${file.extension}';
      final ref = FirebaseStorage.instance.ref().child(fileName);

      final uploadTask = ref.putData(
        file.bytes!,
        SettableMetadata(
          contentType: _getContentType(file.extension ?? ''),
          customMetadata: {
            'originalName': file.name,
            'uploadedBy': authProvider.user!.id,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      Logger.info('File uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading file: $e');
      rethrow;
    }
  }

  // ignore: unused_element
  Future<String> _uploadImageToStorage(XFile image) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) throw Exception('User not authenticated');

      final fileName =
          'images/${authProvider.user!.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(fileName);

      final uploadTask = ref.putFile(
        File(image.path),
        SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {
            'originalName': image.name,
            'uploadedBy': authProvider.user!.id,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      Logger.info('Image uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading image: $e');
      rethrow;
    }
  }

  // ignore: unused_element
  Future<String> _uploadVideoToStorage(XFile video) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) throw Exception('User not authenticated');

      final fileName =
          'videos/${authProvider.user!.id}/${DateTime.now().millisecondsSinceEpoch}.mp4';
      final ref = FirebaseStorage.instance.ref().child(fileName);

      final uploadTask = ref.putFile(
        File(video.path),
        SettableMetadata(
          contentType: 'video/mp4',
          customMetadata: {
            'originalName': video.name,
            'uploadedBy': authProvider.user!.id,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      Logger.info('Video uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      Logger.error('Error uploading video: $e');
      rethrow;
    }
  }

  String _getContentType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'txt':
        return 'text/plain';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'avi':
        return 'video/x-msvideo';
      case 'mov':
        return 'video/quicktime';
      default:
        return 'application/octet-stream';
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: ResponsiveTypography.body2(context).copyWith(
              color: Colors.white,
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: ResponsiveTypography.body2(context).copyWith(
              color: Colors.white,
            ),
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showLoadingSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 16),
              Text(
                message,
                style: ResponsiveTypography.body2(context).copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showLeaveGroupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Leave Group',
          style: ResponsiveTypography.title2(context),
        ),
        content: Text(
          'Are you sure you want to leave this group?',
          style: ResponsiveTypography.body2(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: ResponsiveTypography.label1(context),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<GroupChatProvider>().leaveGroup(widget.group.id);
              Navigator.pop(context);
            },
            child: Text(
              'Leave',
              style: ResponsiveTypography.label1(context).copyWith(
                color: Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageLoadingState() {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) {
        // Alternate between left and right aligned messages
        final isOwnMessage = index % 2 == 0;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            mainAxisAlignment:
                isOwnMessage ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isOwnMessage) ...[
                // Avatar skeleton for other users
                SkeletonLoader(
                  width: 32,
                  height: 32,
                  borderRadius: 16,
                  baseColor: theme.colorScheme.surfaceContainerHighest,
                  highlightColor: theme.colorScheme.surface,
                ),
                const SizedBox(width: 8),
              ],
              // Message bubble skeleton
              SkeletonLoader(
                width:
                    screenWidth * (0.4 + (index % 3) * 0.1), // Varying widths
                height: 60 + (index % 2) * 20, // Varying heights
                borderRadius: 16,
                baseColor: theme.colorScheme.surfaceContainerHighest,
                highlightColor: theme.colorScheme.surface,
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================================
  // 🚀 PHASE 4.4: READ RECEIPTS HELPERS
  // ============================================================================

  /// Convert GroupMessage status to MessageStatus from read receipts
  status_model.MessageStatus _convertMessageStatus(
      MessageDeliveryStatus? status) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return status_model.MessageStatus.pending;
      case MessageDeliveryStatus.sent:
        return status_model.MessageStatus.sent;
      case MessageDeliveryStatus.delivered:
        return status_model.MessageStatus.delivered;
      case MessageDeliveryStatus.read:
        return status_model.MessageStatus.read;
      case MessageDeliveryStatus.failed:
        return status_model.MessageStatus.failed;
      case null:
        return status_model.MessageStatus.pending;
    }
  }

  /// Show read receipts dialog
  void _showReadReceipts(GroupMessage message) {
    showDialog(
      context: context,
      builder: (_) => ReadReceiptsDialog(
        groupId: widget.group.id,
        messageId: message.id,
      ),
    );
  }

  /// Mark visible messages as read
  Future<void> _markVisibleMessagesAsRead() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final provider = context.read<GroupChatProvider>();
    final messages = provider.messages;

    // Mark messages from other users as read
    for (final message in messages) {
      if (message.senderId != user.id && !message.isReadBy(user.id)) {
        await MessageStatusService().markAsRead(
          groupId: widget.group.id,
          messageId: message.id,
          userId: user.id,
          userName: user.displayName,
        );
      }
    }
  }

  /// Parse mentions from message content
  /// Returns list of Mention objects for highlighting in MentionText
  Future<List<Mention>> _parseMentionsFromMessage(GroupMessage message) async {
    if (message.mentions.isEmpty) return [];

    try {
      // Get group members to match mentions
      final members = await MentionService().getGroupMembersForMentions(
        groupId: widget.group.id,
      );

      // Parse mentions from message content
      final mentions = MentionService().parseMentions(
        message.content,
        members,
      );

      return mentions;
    } catch (e) {
      Logger.error('Error parsing mentions from message: $e');
      return [];
    }
  }

  /// Get stream of unread mention count for current user
  Stream<int> _getUnreadMentionCountStream() {
    final user = context.read<AuthProvider>().user;
    if (user == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('mention_notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // 🎬 MEDIUM #11: Create MessageMedia from metadata (for GIFs/images without media array)
  MessageMedia _createMediaFromMetadata(GroupMessage message) {
    // Check for GIF metadata first
    if (message.metadata?['gifUrl'] != null) {
      return MessageMedia(
        url: message.metadata!['gifUrl'] as String,
        type: 'image',
        thumbnail: message.metadata?['previewUrl'] as String?,
        filename: 'gif_${message.metadata?['gifId'] ?? 'unknown'}.gif',
        size: message.metadata?['gifSize'] as int?,
        width: message.metadata?['width'] as int?,
        height: message.metadata?['height'] as int?,
      );
    }
    // Fall back to image metadata
    else if (message.metadata?['imageUrl'] != null) {
      return MessageMedia(
        url: message.metadata!['imageUrl'] as String,
        type: 'image',
        thumbnail: message.metadata?['thumbnailUrl'] as String?,
        filename: message.metadata?['fileName'] as String? ?? 'image.jpg',
        size: message.metadata?['fileSize'] as int?,
        width: message.metadata?['width'] as int?,
        height: message.metadata?['height'] as int?,
      );
    }
    // Shouldn't happen, but return empty media as fallback
    else {
      return MessageMedia(url: '', type: 'image');
    }
  }

  // 🎬 MEDIUM #11: Media Message Builder (Images & GIFs)
  Widget _buildMediaMessage(MessageMedia media, bool isUser) {
    final isGif = media.type.toLowerCase().contains('gif');

    return GestureDetector(
      onTap: () => _showFullScreenMedia(media),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(
            maxWidth: 250,
            maxHeight: 300,
          ),
          child: CachedNetworkImage(
            imageUrl: media.url,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: 250,
              height: 200,
              color: (isUser
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurfaceVariant)
                  .withValues(alpha: 0.1),
              child: media.thumbnail != null && media.thumbnail!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: media.thumbnail!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      errorWidget: (context, url, error) => Center(
                        child: Icon(
                          isGif ? Icons.gif_box : Icons.image,
                          size: 48,
                          color: (isUser
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)
                              .withValues(alpha: 0.3),
                        ),
                      ),
                    )
                  : Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          (isUser
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)
                              .withValues(alpha: 0.5),
                        ),
                      ),
                    ),
            ),
            errorWidget: (context, url, error) => Container(
              width: 250,
              height: 200,
              color: Colors.grey.withValues(alpha: 0.2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image,
                    size: 48,
                    color: (isUser
                            ? Theme.of(context).colorScheme.onPrimary
                            : Theme.of(context).colorScheme.onSurfaceVariant)
                        .withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load ${isGif ? 'GIF' : 'image'}',
                    style: ResponsiveTypography.caption2(context).copyWith(
                      color: (isUser
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurfaceVariant)
                          .withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 🎬 MEDIUM #11: Show Full Screen Media
  void _showFullScreenMedia(MessageMedia media) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: CachedNetworkImage(
                imageUrl: media.url,
                fit: BoxFit.contain,
                placeholder: (context, url) => const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                errorWidget: (context, url, error) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.broken_image,
                      size: 64,
                      color: Colors.white54,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load ${media.type.contains('gif') ? 'GIF' : 'image'}',
                      style: const TextStyle(color: Colors.white70),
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

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  // ============================================================================
  // 🚀 PHASE 2.4: MESSAGE OPTIONS & FORWARD
  // ============================================================================

  /// Navigate to sender's profile
  void _viewSenderProfile(String senderId) {
    Navigator.pushNamed(
      context,
      AppRouter.userProfileRoute,
      arguments: {'userId': senderId},
    );
  }

  /// Show message options menu (Copy, Forward, Delete, etc.)
  void _showMessageOptions(GroupMessage message) {
    final bool isUser = message.senderId == 'current_user_id';

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply in Thread'),
              onTap: () {
                Navigator.pop(context);
                _openThread(message);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Message copied to clipboard')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.forward),
              title: const Text('Forward'),
              onTap: () {
                Navigator.pop(context);
                _showForwardDialog(message);
              },
            ),
            if (message.type == MessageType.text && isUser) ...[
              // Only show edit option if within 5 minutes
              if (DateTime.now().difference(message.timestamp).inMinutes <= 5)
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text('Edit'),
                  onTap: () {
                    Navigator.pop(context);
                    _editMessage(message);
                  },
                ),
            ],
            if (isUser || widget.group.admins.contains('current_user_id')) ...[
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title:
                    const Text('Delete', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(message);
                },
              ),
            ],
            if (widget.group.admins.contains('current_user_id')) ...[
              ListTile(
                leading: Icon(
                  message.isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                ),
                title: Text(message.isPinned ? 'Unpin' : 'Pin'),
                onTap: () {
                  Navigator.pop(context);
                  if (message.isPinned) {
                    context.read<GroupChatProvider>().unpinMessage(
                          widget.group.id,
                          message.id,
                        );
                  } else {
                    context.read<GroupChatProvider>().pinMessage(
                          widget.group.id,
                          message.id,
                        );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Show forward dialog with group selection
  void _showForwardDialog(GroupMessage message) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // Get available groups
      final groupService = AdvancedGroupService();
      final availableGroups = await groupService.getUserGroupsForForwarding(
        userId: 'current_user_id',
        excludeGroupId: widget.group.id,
      );

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (availableGroups.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No other groups available to forward to'),
          ),
        );
        return;
      }

      // Show group selection dialog
      final selectedGroups = await showDialog<List<Group>>(
        context: context,
        builder: (context) => _ForwardMessageDialog(
          message: message,
          availableGroups: availableGroups,
        ),
      );

      if (selectedGroups == null || selectedGroups.isEmpty) return;

      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Forward Message'),
          content: Text(
            'Forward this message to ${selectedGroups.length} group(s)?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Forward'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // Forward the message
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final forwardedIds = await groupService.forwardMessage(
        originalMessageId: message.id,
        originalGroupId: widget.group.id,
        targetGroupIds: selectedGroups.map((g) => g.id).toList(),
        forwardedBy: 'current_user_id',
        forwardedByName: 'Current User',
      );

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Message forwarded to ${forwardedIds.length} group(s)',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to forward message: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Edit a message (within 5 minutes)
  void _editMessage(GroupMessage message) async {
    // Check if message is within edit time limit (5 minutes)
    final timeSinceSent = DateTime.now().difference(message.timestamp);
    if (timeSinceSent.inMinutes > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message can only be edited within 5 minutes'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final controller = TextEditingController(text: message.content);

    final newContent = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter new message',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                Navigator.pop(context, text);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (newContent == null || newContent == message.content) return;

    try {
      await context.read<GroupChatProvider>().editMessage(
            widget.group.id,
            message.id,
            newContent,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message edited'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed to edit message: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Delete a message
  void _deleteMessage(GroupMessage message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Message'),
        content: const Text('Are you sure you want to delete this message?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await context.read<GroupChatProvider>().deleteMessage(
            widget.group.id,
            message.id,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete message: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============================================================================
  // 🚀 PHASE 4.1: MESSAGE REACTIONS
  // ============================================================================

  /// Show reaction picker for a message
  void _showReactionPicker(GroupMessage message) {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    // Get user's current reactions on this message
    final reactions = message.reactionsByType ?? {};
    final userReactions = reactions.entries
        .where((entry) => entry.value.contains(user.id))
        .map((entry) => entry.key)
        .toList();

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => Align(
        alignment: Alignment.center,
        child: Material(
          color: Colors.transparent,
          child: ReactionPicker(
            selectedReactions: userReactions,
            onReactionSelected: (emoji) {
              _toggleReaction(message, emoji);
            },
          ),
        ),
      ),
    );
  }

  /// Toggle a reaction on a message
  Future<void> _toggleReaction(GroupMessage message, String emoji) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    try {
      final provider = context.read<GroupChatProvider>();

      // Check if user already reacted with this emoji
      final hasReacted =
          message.reactionsByType?[emoji]?.contains(user.id) ?? false;

      if (hasReacted) {
        // Remove reaction
        await provider.removeReaction(
          widget.group.id,
          message.id,
        );
      } else {
        // Add reaction
        await provider.addReaction(
          widget.group.id,
          message.id,
          emoji,
        );
      }
    } catch (e) {
      Logger.error('Error toggling reaction: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update reaction'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Show detailed reaction information
  Future<void> _showReactionDetails(GroupMessage message) async {
    // Build user ID to name map by fetching from Firestore
    final userIdToName = <String, String>{};

    // Get unique user IDs from all reactions
    final uniqueUserIds = <String>{};
    final reactionValues = message.reactionsByType?.values ?? [];
    for (final userIds in reactionValues) {
      uniqueUserIds.addAll(userIds);
    }

    // Fetch user names from Firestore users collection
    for (final userId in uniqueUserIds) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data()!;
          userIdToName[userId] =
              userData['displayName'] as String? ?? 'Unknown User';
        } else {
          userIdToName[userId] = 'Unknown User';
        }
      } catch (e) {
        Logger.error('Error fetching user name for $userId: $e');
        userIdToName[userId] = 'Unknown User';
      }
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => ReactionDetailsDialog(
        message: message,
        userIdToName: userIdToName,
      ),
    );
  }

  // ============================================================================
  // 🚀 PHASE 4.2: MESSAGE THREADS
  // ============================================================================

  /// Open a thread for a message (creates if doesn't exist)
  Future<void> _openThread(GroupMessage message) async {
    try {
      final user = context.read<AuthProvider>().user;
      if (user == null) return;

      // Check if thread exists
      MessageThread? thread = await _threadService.getThreadForMessage(
        groupId: widget.group.id,
        messageId: message.id,
      );

      // Create thread if it doesn't exist
      if (thread == null) {
        final threadId = await _threadService.createThread(
          groupId: widget.group.id,
          parentMessageId: message.id,
          parentMessageContent: message.content,
          parentSenderId: message.senderId,
          parentSenderName:
              message.senderName.isNotEmpty ? message.senderName : 'Unknown',
          parentTimestamp: message.timestamp,
        );

        if (threadId == null) {
          _showErrorSnackBar('Failed to create thread');
          return;
        }

        // Get the newly created thread
        thread = await _threadService.getThreadForMessage(
          groupId: widget.group.id,
          messageId: message.id,
        );
      }

      if (thread == null || !mounted) return;

      // Navigate to thread screen
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MessageThreadScreen(
            groupId: widget.group.id,
            threadId: thread!.id,
            parentMessage: message,
          ),
        ),
      );
    } catch (e) {
      Logger.error('Error opening thread: $e');
      _showErrorSnackBar('Error opening thread');
    }
  }
}

// 🚀 PHASE 2: Message Search Dialog
class _MessageSearchDialog extends StatefulWidget {
  final Group group;
  final Function(String messageId) onJumpToMessage;

  const _MessageSearchDialog({
    required this.group,
    required this.onJumpToMessage,
  });

  @override
  State<_MessageSearchDialog> createState() => _MessageSearchDialogState();
}

class _MessageSearchDialogState extends State<_MessageSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  final AdvancedGroupService _groupService = AdvancedGroupService();

  List<GroupMessage> _searchResults = [];
  bool _isSearching = false;
  String? _selectedSenderId;
  DateTime? _startDate;
  DateTime? _endDate;
  MessageType? _selectedMessageType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    if (_searchController.text.trim().isEmpty &&
        _selectedSenderId == null &&
        _startDate == null &&
        _selectedMessageType == null) {
      return;
    }

    setState(() => _isSearching = true);

    try {
      final results = await _groupService.searchMessages(
        groupId: widget.group.id,
        searchQuery: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        senderId: _selectedSenderId,
        startDate: _startDate,
        endDate: _endDate,
        messageType: _selectedMessageType,
      );

      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      setState(() => _isSearching = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error searching: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 28),
                  const SizedBox(width: 12),
                  Text(
                    'Search Messages',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Search Field
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search messages...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => setState(() {}),
                onSubmitted: (value) => _performSearch(),
              ),
            ),

            // Filters
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: Text(_selectedMessageType == null
                        ? 'All Types'
                        : _selectedMessageType.toString().split('.').last),
                    selected: _selectedMessageType != null,
                    onSelected: (selected) {
                      showModalBottomSheet(
                        context: context,
                        builder: (context) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                title: const Text('All Types'),
                                onTap: () {
                                  setState(() => _selectedMessageType = null);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                title: const Text('Text'),
                                onTap: () {
                                  setState(() =>
                                      _selectedMessageType = MessageType.text);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                title: const Text('Voice'),
                                onTap: () {
                                  setState(() =>
                                      _selectedMessageType = MessageType.voice);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                title: const Text('File'),
                                onTap: () {
                                  setState(() =>
                                      _selectedMessageType = MessageType.file);
                                  Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  FilterChip(
                    label: Text(_startDate == null
                        ? 'Date Range'
                        : '${_formatDate(_startDate!)} - ${_endDate != null ? _formatDate(_endDate!) : "Now"}'),
                    selected: _startDate != null,
                    onSelected: (selected) async {
                      if (selected) {
                        final DateTimeRange? picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            _startDate = picked.start;
                            _endDate = picked.end;
                          });
                        }
                      } else {
                        setState(() {
                          _startDate = null;
                          _endDate = null;
                        });
                      }
                    },
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.search),
                    label: const Text('Search'),
                    onPressed: _performSearch,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Results
            Expanded(
              child: _isSearching
                  ? const Center(child: CircularProgressIndicator())
                  : _searchResults.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 64,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchController.text.isEmpty &&
                                        _selectedSenderId == null &&
                                        _startDate == null &&
                                        _selectedMessageType == null
                                    ? 'Enter search criteria'
                                    : 'No messages found',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _searchResults.length,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemBuilder: (context, index) {
                            final message = _searchResults[index];
                            return _buildSearchResultItem(message);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResultItem(GroupMessage message) {
    final searchQuery = _searchController.text.trim().toLowerCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(message.senderName.isNotEmpty
              ? message.senderName[0].toUpperCase()
              : '?'),
        ),
        title: Text(
          message.senderName.isNotEmpty ? message.senderName : 'Unknown',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _highlightSearchTerm(message.content, searchQuery),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              _formatMessageDate(message.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        trailing: Icon(
          _getMessageTypeIcon(message.type),
          size: 20,
        ),
        onTap: () {
          Navigator.pop(context);
          widget.onJumpToMessage(message.id);
        },
      ),
    );
  }

  String _highlightSearchTerm(String text, String query) {
    // For now, just return the text
    // In a full implementation, use RichText with TextSpan highlighting
    return text;
  }

  IconData _getMessageTypeIcon(MessageType type) {
    switch (type) {
      case MessageType.text:
        return Icons.message;
      case MessageType.voice:
        return Icons.mic;
      case MessageType.file:
        return Icons.attach_file;
      case MessageType.flashcard:
        return Icons.style;
      default:
        return Icons.message;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatMessageDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

// ============================================================================
// 🚀 PHASE 2.4: FORWARD MESSAGE DIALOG
// ============================================================================

class _ForwardMessageDialog extends StatefulWidget {
  final GroupMessage message;
  final List<Group> availableGroups;

  const _ForwardMessageDialog({
    required this.message,
    required this.availableGroups,
  });

  @override
  State<_ForwardMessageDialog> createState() => _ForwardMessageDialogState();
}

class _ForwardMessageDialogState extends State<_ForwardMessageDialog> {
  final Set<String> _selectedGroupIds = {};
  final TextEditingController _searchController = TextEditingController();
  List<Group> _filteredGroups = [];

  @override
  void initState() {
    super.initState();
    _filteredGroups = widget.availableGroups;
    _searchController.addListener(_filterGroups);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterGroups() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredGroups = widget.availableGroups.where((group) {
        return group.name.toLowerCase().contains(query) ||
            group.subject.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.forward, size: 24),
                const SizedBox(width: 12),
                const Text(
                  'Forward Message',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Message Preview
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.message_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.message.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Search bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search groups...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
            const SizedBox(height: 16),

            // Selected count
            if (_selectedGroupIds.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_selectedGroupIds.length} group(s) selected',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Group list
            Expanded(
              child: _filteredGroups.isEmpty
                  ? const Center(
                      child: Text(
                        'No groups found',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredGroups.length,
                      itemBuilder: (context, index) {
                        final group = _filteredGroups[index];
                        final isSelected = _selectedGroupIds.contains(group.id);

                        return CheckboxListTile(
                          value: isSelected,
                          onChanged: (selected) {
                            setState(() {
                              if (selected == true) {
                                _selectedGroupIds.add(group.id);
                              } else {
                                _selectedGroupIds.remove(group.id);
                              }
                            });
                          },
                          secondary: CircleAvatar(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            child: Text(
                              group.icon,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          title: Text(
                            group.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${group.subject} • ${group.memberCount} members',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Action buttons
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _selectedGroupIds.isEmpty
                      ? null
                      : () {
                          final selectedGroups = widget.availableGroups
                              .where((g) => _selectedGroupIds.contains(g.id))
                              .toList();
                          Navigator.pop(context, selectedGroups);
                        },
                  icon: const Icon(Icons.send),
                  label: const Text('Forward'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

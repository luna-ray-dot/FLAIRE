// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../providers/group_chat_provider.dart';
import '../../models/group_message.dart';
import '../../models/group.dart';
import '../../services/advanced_group_service.dart';
import '../../widgets/ui/glass_card.dart';

class AdvancedGroupChatScreen extends StatefulWidget {
  const AdvancedGroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });
  final String groupId;
  final String groupName;

  @override
  State<AdvancedGroupChatScreen> createState() =>
      _AdvancedGroupChatScreenState();
}

class _AdvancedGroupChatScreenState extends State<AdvancedGroupChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  // AdvancedGroupService is available for future extensions; not used directly here.
  // ignore: unused_field
  final AdvancedGroupService _groupService = AdvancedGroupService();
  final AudioRecorder _audioRecorder = AudioRecorder();

  late AnimationController _voiceAnimationController;
  late Animation<double> _voiceAnimation;

  bool _isRecording = false;
  bool _isReplying = false;
  GroupMessage? _replyToMessage;
  Timer? _recordingTimer;
  int _recordingDuration = 0;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _voiceAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _voiceAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
          parent: _voiceAnimationController, curve: Curves.easeInOut),
    );
    _loadMuteStatus();
  }

  Future<void> _loadMuteStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final muteKey = 'mute_group_${widget.groupId}';
    setState(() {
      _isMuted = prefs.getBool(muteKey) ?? false;
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _voiceAnimationController.dispose();
    _recordingTimer?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _sendTextMessage() {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    _messageController.clear();
    setState(() {
      _isReplying = false;
      _replyToMessage = null;
    });

    context.read<GroupChatProvider>().sendTextMessage(widget.groupId, content);
  }

  Future<void> _startVoiceRecording() async {
    // Check for microphone permission
    final permissionStatus = await Permission.microphone.request();

    if (!permissionStatus.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone permission is required to record audio'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Check if recorder is available
    if (!await _audioRecorder.hasPermission()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio recording permission denied'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isRecording = true;
      _recordingDuration = 0;
    });

    _voiceAnimationController.repeat(reverse: true);

    try {
      // Get temporary directory for recording
      final Directory tempDir = await getTemporaryDirectory();
      final String filePath =
          '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      // Start recording with high-quality settings
      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );

      // Duration tracking timer
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          _recordingDuration++;
        });

        // Auto-stop after 60 seconds
        if (_recordingDuration >= 60) {
          _stopVoiceRecording();
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start recording: $e'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isRecording = false;
      });
      _voiceAnimationController.stop();
      _voiceAnimationController.reset();
    }
  }

  Future<void> _stopVoiceRecording() async {
    if (!_isRecording) return;

    setState(() {
      _isRecording = false;
    });

    _voiceAnimationController.stop();
    _voiceAnimationController.reset();
    _recordingTimer?.cancel();

    try {
      // Stop the recording and get the file path
      final String? path = await _audioRecorder.stop();

      // Only send if recording duration is at least 1 second and path is valid
      if (_recordingDuration > 0 && path != null && path.isNotEmpty) {
        if (!mounted) return;

        // Verify file exists
        final file = File(path);
        if (await file.exists()) {
          // Show success confirmation
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Voice message recorded (${_recordingDuration}s)'),
              duration: const Duration(seconds: 2),
              backgroundColor: Colors.green,
            ),
          );

          // Send the voice message
          context
              .read<GroupChatProvider>()
              .sendVoiceMessage(widget.groupId, path);
        } else {
          throw Exception('Recording file not found');
        }
      } else if (_recordingDuration == 0) {
        // Recording was too short
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recording too short. Hold to record.'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save recording: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      // Reset recording state
      _recordingDuration = 0;
    }
  }

  void _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );

    if (!mounted) return;

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      context
          .read<GroupChatProvider>()
          .sendFileMessage(widget.groupId, file.path!);
    }
  }

  void _shareFlashcardDeck() {
    // Navigate to flashcard deck selection
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Flashcard Deck'),
        content: const Text('Select a flashcard deck to share with the group'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement deck sharing
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  void _addReaction(GroupMessage message, String emoji) {
    context
        .read<GroupChatProvider>()
        .addReaction(widget.groupId, message.id, emoji);
  }

  // ignore: unused_element
  void _setReplyToMessage(GroupMessage message) {
    setState(() {
      _isReplying = true;
      _replyToMessage = message;
    });
    _messageController.text = '@${message.senderName} ';
  }

  void _cancelReply() {
    setState(() {
      _isReplying = false;
      _replyToMessage = null;
    });
  }

  // ignore: unused_element
  void _showReactionPicker(GroupMessage message) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add Reaction',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              children: ['👍', '👎', '❤️', '😂', '😮', '😢', '😡', '🎉']
                  .map((emoji) => GestureDetector(
                        onTap: () {
                          _addReaction(message, emoji);
                          Navigator.pop(context);
                        },
                        child:
                            Text(emoji, style: const TextStyle(fontSize: 32)),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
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
              widget.groupName,
              style: ResponsiveTypography.headline2(context),
            ),
            Consumer<GroupChatProvider>(
              builder: (context, provider, child) {
                return FutureBuilder<Group?>(
                  future: provider.getGroup(widget.groupId),
                  builder: (context, snapshot) {
                    final group = snapshot.data;
                    return Text(
                      '${group?.memberCount ?? 0} members',
                      style: glassTextStyle(
                        Theme.of(context).textTheme.bodySmall!,
                        color: Colors.white70,
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.white),
            onPressed: _showGroupInfo,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            // Pinned messages section
            Consumer<GroupChatProvider>(
              builder: (context, provider, child) {
                return FutureBuilder<List<GroupMessage>>(
                  future: provider.getPinnedMessages(widget.groupId),
                  builder: (context, snapshot) {
                    final pinnedMessages = snapshot.data ?? [];
                    if (pinnedMessages.isEmpty) return const SizedBox.shrink();

                    return Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: pinnedMessages.length,
                        itemBuilder: (context, index) {
                          final message = pinnedMessages[index];
                          return Container(
                            margin: const EdgeInsets.only(right: 8),
                            child: Chip(
                              label: Text(
                                message.content.length > 20
                                    ? '${message.content.substring(0, 20)}...'
                                    : message.content,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onDeleted: () {
                                provider.unpinMessage(
                                    widget.groupId, message.id);
                              },
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),

            // Messages list
            Expanded(
              child: Consumer<GroupChatProvider>(
                builder: (context, provider, child) {
                  return FutureBuilder<List<GroupMessage>>(
                    future: provider.getGroupMessages(widget.groupId),
                    builder: (context, snapshot) {
                      final messages = snapshot.data ?? [];

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          return _buildMessageBubble(message);
                        },
                      );
                    },
                  );
                },
              ),
            ),

            // Reply preview
            if (_isReplying && _replyToMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Replying to ${_replyToMessage!.senderName}',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                          ),
                          Text(
                            _replyToMessage!.content,
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _cancelReply,
                    ),
                  ],
                ),
              ),

            // Input area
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
                  // Voice recording button
                  GestureDetector(
                    onTapDown: (_) => _startVoiceRecording(),
                    onTapUp: (_) => _stopVoiceRecording(),
                    onTapCancel: () => _stopVoiceRecording(),
                    child: AnimatedBuilder(
                      animation: _voiceAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _isRecording ? _voiceAnimation.value : 1.0,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _isRecording
                                  ? Colors.red
                                  : Theme.of(context).colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _isRecording ? Icons.stop : Icons.mic,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Text input
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendTextMessage(),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Action buttons
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.attach_file),
                        onPressed: _pickFile,
                      ),
                      IconButton(
                        icon: const Icon(Icons.quiz),
                        onPressed: _shareFlashcardDeck,
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: _sendTextMessage,
                      ),
                    ],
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
    final isMe =
        message.senderId == 'current_user_id'; // Replace with actual user ID
    final isSystem = message.type == MessageType.system;

    if (isSystem) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              message.content,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                (message.senderName?.isNotEmpty ?? false)
                    ? message.senderName![0].toUpperCase()
                    : 'U',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomLeft: isMe
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: isMe
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Text(
                      message.senderName ?? 'Unknown',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if ((message.metadata?['replyToMessageId']) != null) ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          left: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Text(
                        'Replying to: ${message.metadata?['replyToContent'] ?? ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  _buildMessageContent(message),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTimestamp(message.timestamp),
                        style: TextStyle(
                          fontSize: 10,
                          color: (isMe
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)
                              .withValues(alpha: 0.7),
                        ),
                      ),
                      if (message.metadata?['editedAt'] != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          'edited',
                          style: TextStyle(
                            fontSize: 10,
                            color: (isMe
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant)
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (message.reactionsByType.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      children: message.reactionsByType.entries.map((entry) {
                        return GestureDetector(
                          onTap: () => _addReaction(message, entry.key),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .outline
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${entry.key} ${entry.value.length}',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: const Icon(Icons.person, size: 16, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageContent(GroupMessage message) {
    switch (message.type) {
      case MessageType.text:
        return Text(
          message.content,
          style: TextStyle(
            color: message.senderId == 'current_user_id'
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        );

      case MessageType.voice:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.play_circle_outline,
              size: 20,
              color: message.senderId == 'current_user_id'
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              '${message.voiceDuration}s',
              style: TextStyle(
                color: message.senderId == 'current_user_id'
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );

      case MessageType.file:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.attach_file,
              size: 20,
              color: message.senderId == 'current_user_id'
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              message.content.isNotEmpty ? message.content : 'File',
              style: TextStyle(
                color: message.senderId == 'current_user_id'
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );

      case MessageType.flashcard:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.quiz,
              size: 20,
              color: message.senderId == 'current_user_id'
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              message.metadata?['deckName'] ?? 'Flashcard Deck',
              style: TextStyle(
                color: message.senderId == 'current_user_id'
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );

      default:
        return Text(message.content);
    }
  }

  String _formatTimestamp(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Show group information dialog
  void _showGroupInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Consumer<GroupChatProvider>(
        builder: (context, provider, child) {
          return FutureBuilder<Group?>(
            future: provider.getGroup(widget.groupId),
            builder: (context, snapshot) {
              final group = snapshot.data;

              return DraggableScrollableSheet(
                initialChildSize: 0.7,
                minChildSize: 0.5,
                maxChildSize: 0.95,
                builder: (context, scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Handle bar
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),

                        // Group avatar and name
                        Center(
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                child: Text(
                                  widget.groupName[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 36,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                widget.groupName,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${group?.memberCount ?? 0} members',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Colors.grey,
                                    ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Group description
                        if (group != null && group.description.isNotEmpty) ...[
                          Text(
                            'Description',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            group.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Group actions
                        Text(
                          'Group Actions',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 12),

                        _buildGroupActionTile(
                          icon: Icons.people,
                          title: 'View Members',
                          onTap: () {
                            Navigator.pop(context);
                            _showMembersList();
                          },
                        ),

                        _buildGroupActionTile(
                          icon: Icons.image,
                          title: 'Media & Files',
                          onTap: () {
                            Navigator.pop(context);
                            _showMediaGallery();
                          },
                        ),

                        _buildGroupActionTile(
                          icon: Icons.push_pin,
                          title: 'Pinned Messages',
                          onTap: () {
                            Navigator.pop(context);
                            _showPinnedMessages();
                          },
                        ),

                        _buildGroupActionTile(
                          icon: Icons.search,
                          title: 'Search in Conversation',
                          onTap: () {
                            Navigator.pop(context);
                            _searchInConversation();
                          },
                        ),

                        const SizedBox(height: 24),

                        // Danger zone
                        _buildGroupActionTile(
                          icon: Icons.notifications_off,
                          title: 'Mute Notifications',
                          onTap: () {
                            Navigator.pop(context);
                            _toggleMuteNotifications();
                          },
                        ),

                        _buildGroupActionTile(
                          icon: Icons.exit_to_app,
                          title: 'Leave Group',
                          color: Colors.red,
                          onTap: () {
                            Navigator.pop(context);
                            _confirmLeaveGroup();
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildGroupActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading:
          Icon(icon, color: color ?? Theme.of(context).colorScheme.primary),
      title: Text(
        title,
        style: TextStyle(color: color),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _showMembersList() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Group Members'),
        content: Consumer<GroupChatProvider>(
          builder: (context, provider, child) {
            return FutureBuilder<Group?>(
              future: provider.getGroup(widget.groupId),
              builder: (context, snapshot) {
                final group = snapshot.data;
                final memberIds = group?.members ?? [];
                final adminIds = group?.admins ?? [];

                if (memberIds.isEmpty) {
                  return const Text('No members found');
                }

                return SizedBox(
                  width: double.maxFinite,
                  height: 300,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: memberIds.length,
                    itemBuilder: (context, index) {
                      final memberId = memberIds[index];
                      final isAdmin = adminIds.contains(memberId);

                      // In a real implementation, fetch user details from UserService
                      // For now, display the member ID
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          child: Text(
                            memberId.isNotEmpty
                                ? memberId[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(memberId),
                        subtitle: Text(isAdmin ? 'Admin' : 'Member'),
                        trailing: isAdmin
                            ? const Icon(Icons.admin_panel_settings, size: 20)
                            : null,
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showMediaGallery() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Media & Files'),
        content: Consumer<GroupChatProvider>(
          builder: (context, provider, child) {
            return FutureBuilder<List<GroupMessage>>(
              future: provider.getGroupMessages(widget.groupId),
              builder: (context, snapshot) {
                final allMessages = snapshot.data ?? [];
                final mediaMessages = allMessages
                    .where((msg) =>
                        msg.type == MessageType.file ||
                        msg.type == MessageType.voice)
                    .toList();

                if (mediaMessages.isEmpty) {
                  return const Text('No media or files shared yet');
                }

                return SizedBox(
                  width: double.maxFinite,
                  height: 400,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: mediaMessages.length,
                    itemBuilder: (context, index) {
                      final message = mediaMessages[index];
                      final isVoice = message.type == MessageType.voice;

                      return ListTile(
                        leading: Icon(
                          isVoice ? Icons.mic : Icons.attach_file,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(
                          isVoice
                              ? 'Voice message (${message.voiceDuration}s)'
                              : message.content.isNotEmpty
                                  ? message.content
                                  : 'File',
                        ),
                        subtitle: Text(
                          '${message.senderName} • ${_formatTimestamp(message.timestamp)}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.download),
                          onPressed: () {
                            // Implement download functionality
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Download started'),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPinnedMessages() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pinned Messages'),
        content: Consumer<GroupChatProvider>(
          builder: (context, provider, child) {
            return FutureBuilder<List<GroupMessage>>(
              future: provider.getPinnedMessages(widget.groupId),
              builder: (context, snapshot) {
                final messages = snapshot.data ?? [];
                if (messages.isEmpty) {
                  return const Text('No pinned messages');
                }
                return SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return ListTile(
                        title: Text(message.content),
                        subtitle: Text(message.senderName ?? 'Unknown'),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _searchInConversation() {
    final TextEditingController searchController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Search Messages'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                children: [
                  TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search for messages...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Consumer<GroupChatProvider>(
                      builder: (context, provider, child) {
                        return FutureBuilder<List<GroupMessage>>(
                          future: provider.getGroupMessages(widget.groupId),
                          builder: (context, snapshot) {
                            final allMessages = snapshot.data ?? [];
                            final query = searchController.text.toLowerCase();

                            final searchResults = query.isEmpty
                                ? <GroupMessage>[]
                                : allMessages
                                    .where((msg) => msg.content
                                        .toLowerCase()
                                        .contains(query))
                                    .toList();

                            if (query.isEmpty) {
                              return const Center(
                                child: Text('Enter search term above'),
                              );
                            }

                            if (searchResults.isEmpty) {
                              return const Center(
                                child: Text('No messages found'),
                              );
                            }

                            return ListView.builder(
                              itemCount: searchResults.length,
                              itemBuilder: (context, index) {
                                final message = searchResults[index];
                                return ListTile(
                                  title: Text(
                                    message.content,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${message.senderName} • ${_formatTimestamp(message.timestamp)}',
                                  ),
                                  onTap: () {
                                    Navigator.pop(context);
                                    // Scroll to message (optional implementation)
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  searchController.dispose();
                  Navigator.pop(context);
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _toggleMuteNotifications() async {
    if (!mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final muteKey = 'mute_group_${widget.groupId}';

      // Toggle mute state
      final newMuteState = !_isMuted;
      await prefs.setBool(muteKey, newMuteState);

      setState(() {
        _isMuted = newMuteState;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isMuted
              ? 'Notifications muted for this group'
              : 'Notifications enabled for this group'),
          duration: const Duration(seconds: 2),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _toggleMuteNotifications(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update notification settings: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmLeaveGroup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Group?'),
        content: Text(
          'Are you sure you want to leave "${widget.groupName}"? You will no longer receive messages from this group.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              // Leave the group via provider
              await context
                  .read<GroupChatProvider>()
                  .leaveGroup(widget.groupId);

              if (!mounted) return;
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close chat screen

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Left group "${widget.groupName}"'),
                  duration: const Duration(seconds: 2),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }
}

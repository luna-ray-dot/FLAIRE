// ignore_for_file: duplicate_import
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../providers/group_chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/group.dart';
import '../../models/group_message.dart';
import '../../utils/logger.dart';
import '../../utils/input_validator.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/voice_recorder_widget.dart';
import '../../widgets/loading/skeleton_loader.dart';
import 'group_member_management_screen.dart';

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({
    super.key,
    required this.group,
  });
  final Group group;

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Spam prevention: Track message timestamps
  final List<DateTime> _messageTimes = [];
  static const int _maxMessagesPerWindow = 5;
  static const Duration _spamWindow = Duration(seconds: 10);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroupChatProvider>().loadMessages(widget.group.id);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _isSpamming() {
    final now = DateTime.now();

    // Remove timestamps older than the spam window
    _messageTimes.removeWhere((time) => now.difference(time) > _spamWindow);

    // Check if user is sending too many messages
    return _messageTimes.length >= _maxMessagesPerWindow;
  }

  void _sendMessage() {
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

    _messageController.clear();
    context.read<GroupChatProvider>().sendMessage(
          widget.group.id,
          sanitizedMessage,
        );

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
            Text(
              '${widget.group.memberCount} members',
              style: glassTextStyle(
                ResponsiveTypography.caption1(context),
                color: Colors.white70,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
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

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: provider.messages.length,
                    itemBuilder: (context, index) {
                      final message = provider.messages[index];
                      return _buildMessageBubble(message);
                    },
                  );
                },
              ),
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
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(24)),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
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
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                (message.senderName?.isNotEmpty ?? false)
                    ? message.senderName![0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isUser
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomLeft: isUser
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isUser) ...[
                    Text(
                      message.senderName ?? 'Unknown',
                      style: ResponsiveTypography.label2(context).copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    message.content,
                    style: ResponsiveTypography.body1(context).copyWith(
                      color: isUser
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message.timestamp),
                        style: ResponsiveTypography.caption2(context).copyWith(
                          color: (isUser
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
                          '(edited)',
                          style:
                              ResponsiveTypography.caption2(context).copyWith(
                            color: (isUser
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
                ],
              ),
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
            (message.senderName?.isNotEmpty ?? false)
                ? message.senderName![0].toUpperCase()
                : '?',
            style: ResponsiveTypography.label2(context).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          message.senderName ?? 'Unknown',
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

  Future<void> _shareFlashcards() async {
    try {
      // This would typically show a dialog to select flashcards to share
      // For now, we'll show a placeholder
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Share Flashcards',
            style: ResponsiveTypography.title2(context),
          ),
          content: Text(
            'Select flashcards to share with the group',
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
                _sendFlashcardMessage();
              },
              child: Text(
                'Share',
                style: ResponsiveTypography.label1(context),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      Logger.error('Error sharing flashcards: $e');
      _showErrorSnackBar('Error sharing flashcards');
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
        voiceDuration: duration.inSeconds,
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
    // This would upload to Firebase Storage
    // For now, return a placeholder URL
    return 'https://storage.googleapis.com/flaire-voice-messages/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
  }

  Future<void> _sendFlashcardMessage() async {
    try {
      // Cache providers before awaits
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final groupChatProvider =
          Provider.of<GroupChatProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Create a flashcard sharing message
      final message = GroupMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        groupId: widget.group.id,
        senderId: authProvider.user!.id,
        senderName: authProvider.user!.displayName,
        content: 'Shared flashcards: Mathematics - Derivatives',
        type: MessageType.flashcard,
        timestamp: DateTime.now(),
        metadata: {
          'flashcardSet': 'Mathematics - Derivatives',
          'cardCount': 15,
          'difficulty': 'medium',
        },
      );

      await groupChatProvider.sendMessage(widget.group.id, message.content,
          messageType: MessageType.flashcard, metadata: message.metadata);

      if (!mounted) return;
      _showSuccessSnackBar('Flashcards shared successfully!');
    } catch (e) {
      Logger.error('Error sending flashcard message: $e');
      if (!mounted) return;
      _showErrorSnackBar('Error sharing flashcards');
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
}

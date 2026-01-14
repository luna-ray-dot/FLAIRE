import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../models/groups/group_message.dart';
import '../../models/groups/group_member.dart';
import '../../models/gif_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/groups/advanced_group_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/sounds/sound_manager.dart';
import 'gif_picker.dart';

class MessageInput extends StatefulWidget {
  final String groupId;
  final String channelId;
  final GroupMessage? replyingTo;
  final GroupMessage? editing;
  final VoidCallback? onCancelReply;
  final VoidCallback? onCancelEdit;

  const MessageInput({
    super.key,
    required this.groupId,
    required this.channelId,
    this.replyingTo,
    this.editing,
    this.onCancelReply,
    this.onCancelEdit,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();

  bool _isRecording = false;
  bool _isUploading = false;
  bool _showMentionSuggestions = false;
  bool _showHashtagSuggestions = false;
  List<GroupMember> _mentionSuggestions = [];
  List<String> _hashtagSuggestions = [];
  String _currentMention = '';
  String _currentHashtag = '';

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);

    if (widget.editing != null) {
      _textController.text = widget.editing!.content;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _textController.text;
    final cursorPos = _textController.selection.baseOffset;

    if (cursorPos < 0) return;

    // Check for @ mentions
    if (text.isNotEmpty && cursorPos > 0 && text[cursorPos - 1] == '@') {
      _showMentionSuggestions = true;
      _currentMention = '';
      _loadMentionSuggestions();
      setState(() {});
    } else if (_showMentionSuggestions) {
      // Get text after @
      final beforeCursor = text.substring(0, cursorPos);
      final atIndex = beforeCursor.lastIndexOf('@');
      if (atIndex != -1) {
        _currentMention = beforeCursor.substring(atIndex + 1);
        _loadMentionSuggestions();
      } else {
        _showMentionSuggestions = false;
      }
      setState(() {});
    }

    // Check for # hashtags
    if (text.isNotEmpty && cursorPos > 0 && text[cursorPos - 1] == '#') {
      _showHashtagSuggestions = true;
      _currentHashtag = '';
      _loadHashtagSuggestions();
      setState(() {});
    } else if (_showHashtagSuggestions) {
      final beforeCursor = text.substring(0, cursorPos);
      final hashIndex = beforeCursor.lastIndexOf('#');
      if (hashIndex != -1) {
        _currentHashtag = beforeCursor.substring(hashIndex + 1);
        _loadHashtagSuggestions();
      } else {
        _showHashtagSuggestions = false;
      }
      setState(() {});
    }
  }

  void _loadMentionSuggestions() {
    final groupProvider = context.read<AdvancedGroupProvider>();
    final currentGroup = groupProvider.currentGroup;

    if (currentGroup != null) {
      _mentionSuggestions = currentGroup.members.where((member) {
        final name = member.displayNameOrNickname;
        return name.toLowerCase().contains(_currentMention.toLowerCase());
      }).toList();
    }
  }

  void _loadHashtagSuggestions() {
    // Common hashtags for study groups
    final commonHashtags = [
      'study',
      'exam',
      'homework',
      'question',
      'resource',
      'important',
      'announcement',
      'help',
      'solved',
      'discussion',
    ];

    _hashtagSuggestions = commonHashtags
        .where((tag) => tag.contains(_currentHashtag.toLowerCase()))
        .toList();
  }

  void _insertMention(GroupMember member) {
    final text = _textController.text;
    final cursorPos = _textController.selection.baseOffset;
    final beforeCursor = text.substring(0, cursorPos);
    final atIndex = beforeCursor.lastIndexOf('@');

    final memberName = member.displayNameOrNickname;
    final newText =
        '${text.substring(0, atIndex + 1)}$memberName ${text.substring(cursorPos)}';

    _textController.text = newText;
    _textController.selection = TextSelection.collapsed(
      offset: atIndex + memberName.length + 2,
    );

    setState(() {
      _showMentionSuggestions = false;
    });
  }

  void _insertHashtag(String hashtag) {
    final text = _textController.text;
    final cursorPos = _textController.selection.baseOffset;
    final beforeCursor = text.substring(0, cursorPos);
    final hashIndex = beforeCursor.lastIndexOf('#');

    final newText =
        '${text.substring(0, hashIndex + 1)}$hashtag ${text.substring(cursorPos)}';

    _textController.text = newText;
    _textController.selection = TextSelection.collapsed(
      offset: hashIndex + hashtag.length + 2,
    );

    setState(() {
      _showHashtagSuggestions = false;
    });
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isUploading) return;

    final authProvider = context.read<AuthProvider>();
    final groupProvider = context.read<AdvancedGroupProvider>();
    final soundManager = context.read<SoundManager>();

    if (widget.editing != null) {
      // Edit existing message
      await groupProvider.editMessage(
        groupId: widget.groupId,
        messageId: widget.editing!.id,
        userId: authProvider.user?.id ?? '',
        newContent: text,
      );

      widget.onCancelEdit?.call();
      await soundManager.playSound(SoundEvent.messageEdited);
    } else {
      // Send new message
      await groupProvider.sendMessage(
        groupId: widget.groupId,
        channelId: widget.channelId,
        senderId: authProvider.user?.id ?? '',
        senderName: authProvider.user?.displayName ?? 'Anonymous',
        content: text,
        type: MessageType.text,
        replyToMessageId: widget.replyingTo?.id,
      );

      widget.onCancelReply?.call();
      await soundManager.playSound(SoundEvent.messageSent);
    }

    _textController.clear();
    _focusNode.unfocus();
  }

  Future<void> _pickImage() async {
    final source = await _showImageSourceDialog();
    if (source == null) return;

    setState(() => _isUploading = true);

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        await _uploadAndSendMedia(
          File(image.path),
          MessageType.image,
          'image',
        );
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickVideo() async {
    setState(() => _isUploading = true);

    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );

      if (video != null) {
        await _uploadAndSendMedia(
          File(video.path),
          MessageType.video,
          'video',
        );
      }
    } catch (e) {
      _showError('Failed to pick video: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickFile() async {
    setState(() => _isUploading = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        await _uploadAndSendMedia(
          File(result.files.single.path!),
          MessageType.document,
          'document',
          fileName: result.files.single.name,
        );
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  // 🎬 MEDIUM #11: GIF Picker Integration
  void _showGifPicker() {
    final soundManager = context.read<SoundManager>();
    soundManager.playSound(SoundEvent.buttonPress);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => GifPicker(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
        onGifSelected: (gif) {
          Navigator.pop(context);
          _sendGifMessage(gif);
        },
        onDismiss: () => Navigator.pop(context),
      ),
    );
  }

  // 🎬 MEDIUM #11: Send GIF Message
  Future<void> _sendGifMessage(GifModel gif) async {
    final authProvider = context.read<AuthProvider>();
    final groupChatService = context.read<AdvancedGroupProvider>();
    final soundManager = context.read<SoundManager>();

    try {
      await groupChatService.sendMessage(
        groupId: widget.groupId,
        channelId: widget.channelId,
        senderId: authProvider.user?.id ?? '',
        senderName: authProvider.user?.displayName ?? 'Anonymous',
        content: gif.title,
        type: MessageType.image,
        media: [
          MessageMedia(
            url: gif.originalUrl,
            type: 'image/gif',
            thumbnail: gif.stillUrl,
            width: gif.width,
            height: gif.height,
            size: gif.size,
            filename: '${gif.id}.gif',
          ),
        ],
      );

      if (mounted) {
        await soundManager.playSound(SoundEvent.messageSent);
      }
    } catch (e) {
      _showError('Failed to send GIF: $e');
    }
  }

  Future<void> _startRecording() async {
    if (await _audioRecorder.hasPermission()) {
      final tempDir = await getTemporaryDirectory();
      final audioPath =
          '${tempDir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(
        const RecordConfig(),
        path: audioPath,
      );
      if (!mounted) return;
      setState(() => _isRecording = true);

      final soundManager = context.read<SoundManager>();
      await soundManager.playSound(SoundEvent.buttonPress);
    }
  }

  Future<void> _stopRecording() async {
    final path = await _audioRecorder.stop();
    setState(() => _isRecording = false);

    if (path != null) {
      setState(() => _isUploading = true);
      await _uploadAndSendMedia(
        File(path),
        MessageType.audio,
        'audio',
      );
      setState(() => _isUploading = false);
    }
  }

  Future<void> _uploadAndSendMedia(
    File file,
    MessageType type,
    String mediaType, {
    String? fileName,
  }) async {
    final authProvider = context.read<AuthProvider>();
    final groupProvider = context.read<AdvancedGroupProvider>();
    final soundManager = context.read<SoundManager>();

    try {
      // Upload to Firebase Storage
      final userId = authProvider.user?.id ?? 'unknown';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension =
          fileName?.split('.').last ?? _getExtensionFromType(mediaType);
      final storagePath =
          '$mediaType/${widget.groupId}/$userId/$timestamp.$fileExtension';

      final storageRef = FirebaseStorage.instance.ref().child(storagePath);

      // Set appropriate content type based on media type
      final contentType = _getContentType(mediaType, fileExtension);
      final metadata = SettableMetadata(
        contentType: contentType,
        customMetadata: {
          'originalName': fileName ?? 'file.$fileExtension',
          'uploadedBy': userId,
          'groupId': widget.groupId,
          'channelId': widget.channelId,
        },
      );

      // Upload the file
      final uploadTask = storageRef.putFile(File(file.path), metadata);

      // Show upload progress (optional)
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        debugPrint('Upload progress: ${(progress * 100).toStringAsFixed(1)}%');
      });

      // Wait for upload to complete
      final taskSnapshot = await uploadTask;
      final mediaUrl = await taskSnapshot.ref.getDownloadURL();

      final mediaItem = MessageMedia(
        url: mediaUrl,
        type: mediaType,
        filename: fileName,
      );

      await groupProvider.sendMessage(
        groupId: widget.groupId,
        channelId: widget.channelId,
        senderId: authProvider.user?.id ?? '',
        senderName: authProvider.user?.displayName ?? 'Anonymous',
        content: fileName ?? 'Media file',
        type: type,
        media: [mediaItem],
      );

      await soundManager.playSound(SoundEvent.messageSent);
    } on FirebaseException catch (e) {
      debugPrint('Firebase Storage upload error: ${e.code} - ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload file: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      rethrow;
    } catch (e) {
      debugPrint('Upload error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload file. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      rethrow;
    }
  }

  /// Get file extension from media type
  String _getExtensionFromType(String mediaType) {
    switch (mediaType) {
      case 'image':
        return 'jpg';
      case 'video':
        return 'mp4';
      case 'audio':
        return 'm4a';
      case 'document':
        return 'pdf';
      default:
        return 'bin';
    }
  }

  /// Get MIME content type from media type and extension
  String _getContentType(String mediaType, String extension) {
    switch (mediaType) {
      case 'image':
        switch (extension.toLowerCase()) {
          case 'jpg':
          case 'jpeg':
            return 'image/jpeg';
          case 'png':
            return 'image/png';
          case 'gif':
            return 'image/gif';
          case 'webp':
            return 'image/webp';
          default:
            return 'image/jpeg';
        }
      case 'video':
        switch (extension.toLowerCase()) {
          case 'mp4':
            return 'video/mp4';
          case 'mov':
            return 'video/quicktime';
          case 'avi':
            return 'video/x-msvideo';
          default:
            return 'video/mp4';
        }
      case 'audio':
        switch (extension.toLowerCase()) {
          case 'm4a':
            return 'audio/mp4';
          case 'mp3':
            return 'audio/mpeg';
          case 'wav':
            return 'audio/wav';
          case 'ogg':
            return 'audio/ogg';
          default:
            return 'audio/mp4';
        }
      case 'document':
        switch (extension.toLowerCase()) {
          case 'pdf':
            return 'application/pdf';
          case 'doc':
            return 'application/msword';
          case 'docx':
            return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
          case 'txt':
            return 'text/plain';
          default:
            return 'application/octet-stream';
        }
      default:
        return 'application/octet-stream';
    }
  }

  Future<ImageSource?> _showImageSourceDialog() async {
    return await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black87,
        title: const Text(
          'Select Image Source',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.white),
              title:
                  const Text('Camera', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.white),
              title:
                  const Text('Gallery', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mention suggestions
        if (_showMentionSuggestions && _mentionSuggestions.isNotEmpty)
          _buildMentionSuggestions(theme),

        // Hashtag suggestions
        if (_showHashtagSuggestions && _hashtagSuggestions.isNotEmpty)
          _buildHashtagSuggestions(theme),

        // Reply/Edit indicator
        if (widget.replyingTo != null || widget.editing != null)
          _buildReplyEditIndicator(theme),

        // Main input area
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.6),
                    Colors.black.withValues(alpha: 0.4),
                  ],
                ),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
              ),
              child: _isUploading
                  ? _buildUploadingIndicator()
                  : Row(
                      children: [
                        // Attachment button
                        if (!_isRecording)
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline,
                                color: Colors.white),
                            onPressed: _showAttachmentOptions,
                          ),

                        // Text input
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: TextField(
                              controller: _textController,
                              focusNode: _focusNode,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: widget.editing != null
                                    ? 'Edit message...'
                                    : 'Type a message...',
                                hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              maxLines: 4,
                              minLines: 1,
                              textInputAction: TextInputAction.newline,
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Voice record or send button
                        if (_textController.text.trim().isEmpty &&
                            !_isRecording)
                          GestureDetector(
                            onLongPressStart: (_) => _startRecording(),
                            onLongPressEnd: (_) => _stopRecording(),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    theme.currentGradient.colors.first,
                                    theme.currentGradient.colors.last,
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.mic,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          )
                        else if (_isRecording)
                          GestureDetector(
                            onTap: _stopRecording,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.stop,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          )
                        else
                          GestureDetector(
                            onTap: _sendMessage,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    theme.currentGradient.colors.first,
                                    theme.currentGradient.colors.last,
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.send,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMentionSuggestions(GradientThemeProvider theme) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.9),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _mentionSuggestions.length,
        itemBuilder: (context, index) {
          final member = _mentionSuggestions[index];
          return ListTile(
            leading: CircleAvatar(
              child: Text(member.displayNameOrNickname[0].toUpperCase()),
            ),
            title: Text(
              member.displayNameOrNickname,
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              _getRoleName(member.role),
              style:
                  TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
            ),
            onTap: () => _insertMention(member),
          );
        },
      ),
    );
  }

  Widget _buildHashtagSuggestions(GradientThemeProvider theme) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 150),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.9),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _hashtagSuggestions.length,
        itemBuilder: (context, index) {
          final hashtag = _hashtagSuggestions[index];
          return ListTile(
            leading: const Icon(Icons.tag, color: Colors.blue, size: 20),
            title: Text(
              '#$hashtag',
              style: const TextStyle(color: Colors.white),
            ),
            onTap: () => _insertHashtag(hashtag),
          );
        },
      ),
    );
  }

  Widget _buildReplyEditIndicator(GradientThemeProvider theme) {
    final message = widget.replyingTo ?? widget.editing;
    final isEdit = widget.editing != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.currentGradient.colors.first.withValues(alpha: 0.2),
            theme.currentGradient.colors.last.withValues(alpha: 0.1),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
          left: BorderSide(
            color: isEdit ? Colors.orange : Colors.blue,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isEdit ? Icons.edit : Icons.reply,
            color: isEdit ? Colors.orange : Colors.blue,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Editing message' : 'Replying to message',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
                Text(
                  message?.content ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: isEdit ? widget.onCancelEdit : widget.onCancelReply,
          ),
        ],
      ),
    );
  }

  Widget _buildUploadingIndicator() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(color: Colors.white),
        SizedBox(width: 16),
        Text(
          'Uploading...',
          style: TextStyle(color: Colors.white),
        ),
      ],
    );
  }

  void _showAttachmentOptions() {
    final soundManager = context.read<SoundManager>();
    soundManager.playSound(SoundEvent.buttonPress);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.9),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Attach',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAttachmentOption(
                  icon: Icons.image,
                  label: 'Image',
                  color: Colors.purple,
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage();
                  },
                ),
                _buildAttachmentOption(
                  icon: Icons.videocam,
                  label: 'Video',
                  color: Colors.red,
                  onTap: () {
                    Navigator.pop(context);
                    _pickVideo();
                  },
                ),
                _buildAttachmentOption(
                  icon: Icons.gif_box,
                  label: 'GIF',
                  color: Colors.orange,
                  onTap: () {
                    Navigator.pop(context);
                    _showGifPicker();
                  },
                ),
                _buildAttachmentOption(
                  icon: Icons.insert_drive_file,
                  label: 'File',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.pop(context);
                    _pickFile();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  String _getRoleName(MemberRole role) {
    switch (role) {
      case MemberRole.creator:
        return 'Creator';
      case MemberRole.admin:
        return 'Admin';
      case MemberRole.moderator:
        return 'Moderator';
      case MemberRole.contributor:
        return 'Contributor';
      case MemberRole.member:
        return 'Member';
      case MemberRole.restricted:
        return 'Restricted';
    }
  }
}

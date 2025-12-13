// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import 'package:image_picker/image_picker.dart' as ip;
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart' as xfile;
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'dart:io';
import 'dart:async';
import '../../providers/chat_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chat/chat_message_widget.dart';
import '../../widgets/chat/chat_input_widget.dart';
import 'chat_settings_screen.dart';
import '../../widgets/chat/chat_header_widget.dart';
import '../../widgets/chat/typing_indicator_widget.dart';
import '../../widgets/chat/chat_suggestions_widget.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../l10n/app_localizations.dart';

/// AI Tutor Chat Screen
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadChatHistory() async {
    await context.read<ChatProvider>().loadChatHistory();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: gradientProvider.currentGradient,
            ),
            child: Column(
              children: [
                // Chat Header
                ChatHeaderWidget(
                  onClearChat: _clearChat,
                  onExportChat: _exportChat,
                  onSettings: _openSettings,
                ),

                // Chat Messages
                Expanded(
                  child: Consumer<ChatProvider>(
                    builder: (context, chatProvider, child) {
                      if (chatProvider.isLoading &&
                          chatProvider.messages.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      return Column(
                        children: [
                          // Chat Suggestions (if no messages)
                          if (chatProvider.messages.isEmpty)
                            Expanded(
                              child: ChatSuggestionsWidget(
                                onSuggestionTap: _sendMessage,
                              ),
                            )
                          else
                            // Messages List
                            Expanded(
                              child: ListView.builder(
                                controller: _scrollController,
                                padding:
                                    const EdgeInsets.all(AppTheme.spacingM),
                                itemCount: chatProvider.messages.length +
                                    (chatProvider.isTyping ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index == chatProvider.messages.length &&
                                      chatProvider.isTyping) {
                                    return const TypingIndicatorWidget();
                                  }

                                  final message = chatProvider.messages[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: AppTheme.spacingM),
                                    child: ChatMessageWidget(
                                      message: message,
                                      onRetry: () => _retryMessage(message),
                                      onCopy: () => _copyMessage(message),
                                    ),
                                  );
                                },
                              ),
                            ),

                          // Chat Input
                          ChatInputWidget(
                            controller: _messageController,
                            onSendMessage: _sendMessage,
                            onAttachFile: _attachFile,
                            isTyping: chatProvider.isTyping,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.chatRoute,
          ),
        ),
      ],
    );
  }

  void _sendMessage(String message) {
    if (message.trim().isEmpty) return;

    final chatProvider = context.read<ChatProvider>();
    chatProvider.sendMessage(message);

    _messageController.clear();
    _scrollToBottom();
  }

  void _retryMessage(dynamic message) {
    final chatProvider = context.read<ChatProvider>();
    chatProvider.retryMessage(message);
    _scrollToBottom();
  }

  void _copyMessage(dynamic message) {
    final l10n = AppLocalizations.of(context);
    // Implement copy functionality
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.messageCopied ?? 'Message copied to clipboard'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _attachFile() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildAttachmentOptions(),
    );
  }

  void _clearChat() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.clearChat ?? 'Clear Chat'),
        content: Text(l10n?.clearChatConfirm ??
            'Are you sure you want to clear all messages? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<ChatProvider>().clearChat();
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: Text(l10n?.clear ?? 'Clear'),
          ),
        ],
      ),
    );
  }

  void _exportChat() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildExportOptions(),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatSettingsScreen(),
      ),
    );
  }

  void _scrollToBottom() {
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

  Widget _buildAttachmentOptions() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n?.attachFile ?? 'Attach File',
            style: ResponsiveTypography.headline2(context)
                .copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppTheme.spacingL),
          Row(
            children: [
              Expanded(
                child: _buildAttachmentOption(
                  icon: Icons.photo_library,
                  label: l10n?.gallery ?? 'Gallery',
                  onTap: _pickImageFromGallery,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildAttachmentOption(
                  icon: Icons.camera_alt,
                  label: l10n?.camera ?? 'Camera',
                  onTap: _pickImageFromCamera,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildAttachmentOption(
                  icon: Icons.attach_file,
                  label: l10n?.document ?? 'Document',
                  onTap: _pickDocument,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildAttachmentOption(
                  icon: Icons.mic,
                  label: l10n?.voiceNote ?? 'Voice Note',
                  onTap: _recordVoiceNote,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusM),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: AppTheme.primaryColor,
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportOptions() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n?.exportChat ?? 'Export Chat',
            style: ResponsiveTypography.headline2(context)
                .copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppTheme.spacingL),
          ListTile(
            leading: const Icon(Icons.text_snippet),
            title: Text(l10n?.exportAsText ?? 'Export as Text'),
            subtitle: Text(l10n?.saveAsText ?? 'Save chat as plain text file'),
            onTap: _exportAsText,
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: Text(l10n?.exportAsPDF ?? 'Export as PDF'),
            subtitle: Text(l10n?.saveAsPDF ?? 'Save chat as PDF document'),
            onTap: _exportAsPDF,
          ),
          ListTile(
            leading: const Icon(Icons.share),
            title: Text(l10n?.shareChat ?? 'Share Chat'),
            subtitle: Text(l10n?.shareViaOther ?? 'Share chat via other apps'),
            onTap: _shareChat,
          ),
        ],
      ),
    );
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final ip.ImagePicker picker = ip.ImagePicker();
      final ip.XFile? image =
          await picker.pickImage(source: ip.ImageSource.gallery);

      if (image != null) {
        // Handle image attachment
        _handleImageAttachment(File(image.path));
      }
    } catch (e) {
      _showErrorSnackBar('Error picking image: $e');
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final ip.ImagePicker picker = ip.ImagePicker();
      final ip.XFile? image =
          await picker.pickImage(source: ip.ImageSource.camera);

      if (image != null) {
        // Handle image attachment
        _handleImageAttachment(File(image.path));
      }
    } catch (e) {
      _showErrorSnackBar('Error taking photo: $e');
    }
  }

  Future<void> _pickDocument() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null) {
        final File file = File(result.files.single.path!);
        _handleDocumentAttachment(file);
      }
    } catch (e) {
      _showErrorSnackBar('Error picking document: $e');
    }
  }

  Future<void> _recordVoiceNote() async {
    final l10n = AppLocalizations.of(context);
    try {
      // Check if recording permission is granted
      final status = await Permission.microphone.request();
      if (status != PermissionStatus.granted) {
        _showErrorSnackBar(l10n?.microphonePermissionRequired ??
            'Microphone permission is required for voice recording');
        return;
      }

      // Show recording dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _VoiceRecordingDialog(
          onRecordingComplete: (audioPath) async {
            if (audioPath != null) {
              // Send voice message as a text placeholder for now
              final chatProvider = dialogContext.read<ChatProvider>();
              await chatProvider.sendMessage('[Voice message]: $audioPath');

              if (dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content:
                        Text(l10n?.voiceMessageSent ?? 'Voice message sent!'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            }
          },
        ),
      );
    } catch (e) {
      _showErrorSnackBar('Error recording voice: $e');
    }
  }

  void _handleImageAttachment(File imageFile) {
    // Implement image attachment logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Image attached: ${imageFile.path.split('/').last}'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _handleDocumentAttachment(File documentFile) {
    // Implement document attachment logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('Document attached: ${documentFile.path.split('/').last}'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  Future<void> _exportAsText() async {
    try {
      final chatProvider = context.read<ChatProvider>();
      final messages = chatProvider.messages;

      String chatText = 'Chat Export\n';
      chatText += 'Generated on: ${DateTime.now().toString()}\n\n';

      for (final message in messages) {
        final m = message as Map;
        final ts = m['timestamp']?.toString() ?? '';
        final sender = m['sender']?.toString() ?? 'User';
        final content = m['content']?.toString() ?? message.toString();
        chatText += '[$ts] $sender: $content\n';
      }

      // Save to file or share
      await Share.share(chatText, subject: 'Chat Export');
    } catch (e) {
      _showErrorSnackBar('Error exporting chat: $e');
    }
  }

  Future<void> _exportAsPDF() async {
    final l10n = AppLocalizations.of(context);
    try {
      final chatProvider = context.read<ChatProvider>();
      final messages = chatProvider.messages;

      if (messages.isEmpty) {
        _showErrorSnackBar(l10n?.noMessagesToExport ?? 'No messages to export');
        return;
      }

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Create PDF document
      final pdf = pw.Document();

      // Add content to PDF
      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Chat Export',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Generated on: ${DateTime.now().toString()}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 20),
                ...messages.map((message) {
                  final m = message as Map;
                  final ts = m['timestamp']?.toString() ?? '';
                  final sender = m['sender']?.toString() ?? 'User';
                  final content =
                      m['content']?.toString() ?? message.toString();
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 10),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '[$ts] $sender:',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          content,
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
        ),
      );

      // Save PDF to temporary directory
      final directory = await getTemporaryDirectory();
      final file = File(
          '${directory.path}/chat_export_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      // Close loading dialog
      Navigator.of(context).pop();

      // Share the PDF file
      await Share.shareXFiles(
        [xfile.XFile(file.path)],
        text: 'Chat Export from FLAIRE',
        subject: 'Chat Export',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(l10n?.pdfExportedSuccess ?? 'PDF exported successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      // Close loading dialog if it's still open
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      _showErrorSnackBar('Error exporting PDF: $e');
    }
  }

  Future<void> _shareChat() async {
    try {
      final chatProvider = context.read<ChatProvider>();
      final messages = chatProvider.messages;

      String chatText = 'Check out this chat from FLAIRE!\n\n';
      for (final message in messages.take(5)) {
        final m = message as Map;
        final sender = m['sender']?.toString() ?? 'User';
        final content = m['content']?.toString() ?? message.toString();
        chatText += '$sender: $content\n';
      }

      if (messages.length > 5) {
        chatText += '\n... and ${messages.length - 5} more messages';
      }

      await Share.share(chatText, subject: 'FLAIRE Chat');
    } catch (e) {
      _showErrorSnackBar('Error sharing chat: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }
}

class _VoiceRecordingDialog extends StatefulWidget {
  const _VoiceRecordingDialog({required this.onRecordingComplete});
  final Function(String?) onRecordingComplete;

  @override
  State<_VoiceRecordingDialog> createState() => _VoiceRecordingDialogState();
}

class _VoiceRecordingDialogState extends State<_VoiceRecordingDialog> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isPaused = false;
  Duration _recordingDuration = Duration.zero;
  Timer? _timer;
  String? _audioPath;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Voice Recording'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isRecording ? Icons.mic : Icons.mic_none,
            size: 64,
            color: _isRecording ? Colors.red : Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            _isRecording
                ? (_isPaused ? 'Recording Paused' : 'Recording...')
                : 'Tap to start recording',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            _formatDuration(_recordingDuration),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
          ),
        ],
      ),
      actions: [
        if (_isRecording) ...[
          IconButton(
            onPressed: _pauseResumeRecording,
            icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
            tooltip: _isPaused ? 'Resume' : 'Pause',
          ),
          IconButton(
            onPressed: _stopRecording,
            icon: const Icon(Icons.stop),
            tooltip: 'Stop',
          ),
        ] else ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _startRecording,
            child: const Text('Start Recording'),
          ),
        ],
        if (_audioPath != null) ...[
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onRecordingComplete(_audioPath);
            },
            child: const Text('Send'),
          ),
        ],
      ],
    );
  }

  void _startRecording() async {
    try {
      // Request permission via plugin as well (parent already asked OS permission)
      if (!await _recorder.hasPermission()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No recording permission granted')),
          );
        }
        return;
      }

      final dir = await getTemporaryDirectory();
      final filePath =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );

      setState(() {
        _isRecording = true;
        _isPaused = false;
        _recordingDuration = Duration.zero;
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!_isPaused) {
          setState(() {
            _recordingDuration = Duration(seconds: timer.tick);
          });
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting recording: $e')),
      );
    }
  }

  void _pauseResumeRecording() {
    () async {
      try {
        if (_isPaused) {
          await _recorder.resume();
        } else {
          await _recorder.pause();
        }
        if (mounted) {
          setState(() {
            _isPaused = !_isPaused;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error toggling pause/resume: $e')),
          );
        }
      }
    }();
  }

  void _stopRecording() async {
    try {
      final path = await _recorder.stop();

      setState(() {
        _isRecording = false;
        _isPaused = false;
        _audioPath = path;
      });

      _timer?.cancel();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error stopping recording: $e')),
      );
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}

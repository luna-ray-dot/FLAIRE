import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// WhatsApp-style attachment picker
/// Supports photos, videos, documents, camera, contacts, location
class AttachmentPicker extends StatefulWidget {
  final Function(List<AttachmentItem>) onAttachmentsSelected;
  final VoidCallback? onDismiss;
  final bool allowMultiple;
  final int maxAttachments;
  final List<AttachmentType> allowedTypes;

  const AttachmentPicker({
    super.key,
    required this.onAttachmentsSelected,
    this.onDismiss,
    this.allowMultiple = true,
    this.maxAttachments = 10,
    this.allowedTypes = const [
      AttachmentType.photo,
      AttachmentType.video,
      AttachmentType.document,
      AttachmentType.camera,
      AttachmentType.audio,
    ],
  });

  @override
  State<AttachmentPicker> createState() => _AttachmentPickerState();
}

class _AttachmentPickerState extends State<AttachmentPicker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;

  final List<AttachmentItem> _selectedItems = [];
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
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

  void _dismiss() async {
    await _controller.reverse();
    widget.onDismiss?.call();
  }

  Future<void> _pickFromGallery({required bool isVideo}) async {
    HapticFeedback.selectionClick();

    try {
      final picker = ImagePicker();

      if (widget.allowMultiple) {
        if (isVideo) {
          final video = await picker.pickVideo(source: ImageSource.gallery);
          if (video != null) {
            _addAttachment(AttachmentItem(
              file: File(video.path),
              type: AttachmentType.video,
              name: video.name,
            ));
          }
        } else {
          final images = await picker.pickMultiImage(
            maxWidth: 1920,
            maxHeight: 1920,
            imageQuality: 85,
          );

          for (final image in images) {
            if (_selectedItems.length >= widget.maxAttachments) break;
            _addAttachment(AttachmentItem(
              file: File(image.path),
              type: AttachmentType.photo,
              name: image.name,
            ));
          }
        }
      } else {
        final result = isVideo
            ? await picker.pickVideo(source: ImageSource.gallery)
            : await picker.pickImage(
                source: ImageSource.gallery,
                maxWidth: 1920,
                maxHeight: 1920,
                imageQuality: 85,
              );

        if (result != null) {
          _addAttachment(AttachmentItem(
            file: File(result.path),
            type: isVideo ? AttachmentType.video : AttachmentType.photo,
            name: result.name,
          ));
        }
      }
    } catch (e) {
      _showError('Failed to pick from gallery');
    }
  }

  Future<void> _pickFromCamera({required bool isVideo}) async {
    HapticFeedback.selectionClick();

    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        _showError('Camera permission required');
        return;
      }

      final picker = ImagePicker();
      final result = isVideo
          ? await picker.pickVideo(source: ImageSource.camera)
          : await picker.pickImage(
              source: ImageSource.camera,
              maxWidth: 1920,
              maxHeight: 1920,
              imageQuality: 85,
            );

      if (result != null) {
        _addAttachment(AttachmentItem(
          file: File(result.path),
          type: isVideo ? AttachmentType.video : AttachmentType.photo,
          name: result.name,
        ));
      }
    } catch (e) {
      _showError('Failed to capture');
    }
  }

  Future<void> _pickDocument() async {
    HapticFeedback.selectionClick();

    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: widget.allowMultiple,
        type: FileType.any,
        withData: false,
        withReadStream: false,
      );

      if (result != null) {
        for (final file in result.files) {
          if (_selectedItems.length >= widget.maxAttachments) break;
          if (file.path != null) {
            _addAttachment(AttachmentItem(
              file: File(file.path!),
              type: AttachmentType.document,
              name: file.name,
              size: file.size,
              extension: file.extension,
            ));
          }
        }
      }
    } catch (e) {
      _showError('Failed to pick document');
    }
  }

  Future<void> _pickAudio() async {
    HapticFeedback.selectionClick();

    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: widget.allowMultiple,
        type: FileType.audio,
      );

      if (result != null) {
        for (final file in result.files) {
          if (_selectedItems.length >= widget.maxAttachments) break;
          if (file.path != null) {
            _addAttachment(AttachmentItem(
              file: File(file.path!),
              type: AttachmentType.audio,
              name: file.name,
              size: file.size,
              extension: file.extension,
            ));
          }
        }
      }
    } catch (e) {
      _showError('Failed to pick audio');
    }
  }

  void _addAttachment(AttachmentItem item) {
    if (_selectedItems.length >= widget.maxAttachments) {
      _showError('Maximum ${widget.maxAttachments} attachments allowed');
      return;
    }

    setState(() {
      _selectedItems.add(item);
    });

    if (!widget.allowMultiple && _selectedItems.isNotEmpty) {
      _sendAttachments();
    }
  }

  void _removeAttachment(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedItems.removeAt(index);
    });
  }

  void _sendAttachments() {
    if (_selectedItems.isEmpty) return;

    HapticFeedback.mediumImpact();
    widget.onAttachmentsSelected(_selectedItems);
    _dismiss();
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            // Backdrop
            GestureDetector(
              onTap: _dismiss,
              child: Container(
                color: Colors.black.withValues(alpha: 0.5 * _fadeAnimation.value),
              ),
            ),

            // Bottom sheet
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Transform.translate(
                offset: Offset(
                    0,
                    MediaQuery.of(context).size.height *
                        0.4 *
                        _slideAnimation.value),
                child: _buildContent(),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContent() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade900.withValues(alpha: 0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Share',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_selectedItems.isNotEmpty)
                        Text(
                          '${_selectedItems.length}/${widget.maxAttachments}',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                ),

                // Attachment options grid
                _buildOptionsGrid(),

                // Selected items preview
                if (_selectedItems.isNotEmpty) ...[
                  const Divider(color: Colors.grey, height: 1),
                  _buildSelectedPreview(),
                ],

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Wrap(
        spacing: 24,
        runSpacing: 20,
        alignment: WrapAlignment.center,
        children: [
          if (widget.allowedTypes.contains(AttachmentType.photo))
            _buildOption(
              icon: Icons.photo_library,
              label: 'Gallery',
              color: Colors.purple,
              onTap: () => _pickFromGallery(isVideo: false),
            ),
          if (widget.allowedTypes.contains(AttachmentType.video))
            _buildOption(
              icon: Icons.videocam,
              label: 'Video',
              color: Colors.pink,
              onTap: () => _pickFromGallery(isVideo: true),
            ),
          if (widget.allowedTypes.contains(AttachmentType.camera))
            _buildOption(
              icon: Icons.camera_alt,
              label: 'Camera',
              color: Colors.red,
              onTap: () => _showCameraOptions(),
            ),
          if (widget.allowedTypes.contains(AttachmentType.document))
            _buildOption(
              icon: Icons.insert_drive_file,
              label: 'Document',
              color: Colors.blue,
              onTap: _pickDocument,
            ),
          if (widget.allowedTypes.contains(AttachmentType.audio))
            _buildOption(
              icon: Icons.headphones,
              label: 'Audio',
              color: Colors.orange,
              onTap: _pickAudio,
            ),
        ],
      ),
    );
  }

  Widget _buildOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.withValues(alpha: 0.8),
                    color,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showCameraOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt, color: Colors.red),
              ),
              title: const Text(
                'Take Photo',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickFromCamera(isVideo: false);
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.pink.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.videocam, color: Colors.pink),
              ),
              title: const Text(
                'Record Video',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickFromCamera(isVideo: true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedPreview() {
    return Container(
      height: 100,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _selectedItems.length + 1, // +1 for send button
        itemBuilder: (context, index) {
          if (index == _selectedItems.length) {
            return _buildSendButton();
          }
          return _buildPreviewItem(index);
        },
      ),
    );
  }

  Widget _buildPreviewItem(int index) {
    final item = _selectedItems[index];

    return Container(
      width: 76,
      margin: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          // Preview
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade700),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: _buildItemPreview(item),
            ),
          ),

          // Remove button
          Positioned(
            top: -4,
            right: -4,
            child: GestureDetector(
              onTap: () => _removeAttachment(index),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade900, width: 2),
                ),
                child: const Icon(
                  Icons.close,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),

          // Type indicator
          if (item.type == AttachmentType.video)
            Positioned(
              bottom: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemPreview(AttachmentItem item) {
    switch (item.type) {
      case AttachmentType.photo:
      case AttachmentType.video:
        return Image.file(
          item.file,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPlaceholder(item),
        );
      case AttachmentType.document:
      case AttachmentType.audio:
      default:
        return _buildPlaceholder(item);
    }
  }

  Widget _buildPlaceholder(AttachmentItem item) {
    IconData icon;
    Color color;

    switch (item.type) {
      case AttachmentType.document:
        icon = _getDocumentIcon(item.extension);
        color = _getDocumentColor(item.extension);
        break;
      case AttachmentType.audio:
        icon = Icons.headphones;
        color = Colors.orange;
        break;
      default:
        icon = Icons.insert_drive_file;
        color = Colors.grey;
    }

    return Container(
      color: color.withValues(alpha: 0.2),
      child: Center(
        child: Icon(icon, color: color, size: 32),
      ),
    );
  }

  IconData _getDocumentIcon(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      case 'zip':
      case 'rar':
        return Icons.folder_zip;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color _getDocumentColor(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'xls':
      case 'xlsx':
        return Colors.green;
      case 'ppt':
      case 'pptx':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _buildSendButton() {
    return GestureDetector(
      onTap: _sendAttachments,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF128C7E),
              Color(0xFF075E54),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF128C7E).withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.send, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              '${_selectedItems.length}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Attachment types
enum AttachmentType {
  photo,
  video,
  document,
  audio,
  camera,
  location,
  contact,
}

/// Attachment item model
class AttachmentItem {
  final File file;
  final AttachmentType type;
  final String name;
  final int? size;
  final String? extension;
  final String? caption;
  final Duration? duration;

  AttachmentItem({
    required this.file,
    required this.type,
    required this.name,
    this.size,
    this.extension,
    this.caption,
    this.duration,
  });

  String get sizeFormatted {
    if (size == null) return '';
    if (size! < 1024) return '$size B';
    if (size! < 1024 * 1024) return '${(size! / 1024).toStringAsFixed(1)} KB';
    return '${(size! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Helper function to show attachment picker
void showAttachmentPicker({
  required BuildContext context,
  required Function(List<AttachmentItem>) onAttachmentsSelected,
  bool allowMultiple = true,
  int maxAttachments = 10,
  List<AttachmentType> allowedTypes = const [
    AttachmentType.photo,
    AttachmentType.video,
    AttachmentType.document,
    AttachmentType.camera,
    AttachmentType.audio,
  ],
}) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Attachment Picker',
    barrierColor: Colors.transparent,
    pageBuilder: (context, animation, secondaryAnimation) {
      return AttachmentPicker(
        onAttachmentsSelected: onAttachmentsSelected,
        onDismiss: () => Navigator.pop(context),
        allowMultiple: allowMultiple,
        maxAttachments: maxAttachments,
        allowedTypes: allowedTypes,
      );
    },
  );
}

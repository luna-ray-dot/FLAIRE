// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../providers/voice_notes_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../models/voice_note.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import 'package:share_plus/share_plus.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/logger.dart';

class VoiceNotePlayerScreen extends StatefulWidget {
  const VoiceNotePlayerScreen({super.key, required this.voiceNote});
  final VoiceNote voiceNote;

  @override
  State<VoiceNotePlayerScreen> createState() => _VoiceNotePlayerScreenState();
}

class _VoiceNotePlayerScreenState extends State<VoiceNotePlayerScreen>
    with TickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  double _playbackSpeed = 1.0;

  late AnimationController _waveController;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeAudioPlayer();
  }

  void _initializeAnimations() {
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _waveAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _waveController,
      curve: Curves.easeInOut,
    ));
  }

  void _initializeAudioPlayer() {
    _totalDuration = widget.voiceNote.duration;

    _audioPlayer.onPlayerStateChanged.listen((state) {
      setState(() {
        _isPlaying = state == PlayerState.playing;
      });

      if (_isPlaying) {
        _waveController.repeat();
      } else {
        _waveController.stop();
      }
    });

    _audioPlayer.onPositionChanged.listen((position) {
      setState(() {
        _currentPosition = position;
      });
    });

    _audioPlayer.onDurationChanged.listen((duration) {
      setState(() {
        _totalDuration = duration;
      });
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          widget.voiceNote.title,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: context.onPrimaryColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.onPrimaryColor),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          IconButton(
            icon: Icon(
              widget.voiceNote.isBookmarked
                  ? Icons.bookmark
                  : Icons.bookmark_border,
            ),
            onPressed: _toggleBookmark,
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(value),
            itemBuilder: (context) {
              final l10n = AppLocalizations.of(context);
              return [
                PopupMenuItem(
                  value: 'share',
                  child: Row(
                    children: [
                      const Icon(Icons.share),
                      const SizedBox(width: 8),
                      Text(l10n?.share ?? 'Share'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      const Icon(Icons.edit),
                      const SizedBox(width: 8),
                      Text(l10n?.edit ?? 'Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete, color: AppTheme.errorColor),
                      const SizedBox(width: 8),
                      Text(l10n?.delete ?? 'Delete',
                          style: const TextStyle(color: AppTheme.errorColor)),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Frosted info banner (uses dart:ui ImageFilter.blur)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.dividerColor,
                  ),
                ),
                child: Text(
                  'Track your progress and explore features.',
                  style: glassTextStyle(
                    ResponsiveTypography.body1(context),
                    color: context.overlayTextColor,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Voice Note Info
          _buildVoiceNoteInfo(),

          // Audio Visualizer
          _buildAudioVisualizer(),

          // Progress Bar
          _buildProgressBar(),

          // Controls
          _buildControls(),

          // Speed Control
          _buildSpeedControl(),

          // Voice Note Details
          Expanded(
            child: _buildVoiceNoteDetails(),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceNoteInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Type Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:
                  _getTypeColor(widget.voiceNote.type).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                    _getTypeColor(widget.voiceNote.type).withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              _getTypeLabel(widget.voiceNote.type),
              style: TextStyle(
                color: _getTypeColor(widget.voiceNote.type),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Title
          Text(
            widget.voiceNote.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),

          if (widget.voiceNote.description != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.voiceNote.description!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              textAlign: TextAlign.center,
            ),
          ],

          const SizedBox(height: 16),

          // Duration and Play Count
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildInfoChip(
                Icons.access_time,
                _formatDuration(_totalDuration),
                AppTheme.primaryColor,
              ),
              const SizedBox(width: 16),
              _buildInfoChip(
                Icons.play_arrow,
                '${widget.voiceNote.playCount} plays',
                AppTheme.accentColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioVisualizer() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      child: Center(
        child: AnimatedBuilder(
          animation: _waveAnimation,
          builder: (context, child) {
            return Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isPlaying
                    ? AppTheme.primaryColor.withValues(alpha: 0.1)
                    : context.surfaceColor.withValues(alpha: 0.1),
                border: Border.all(
                  color:
                      _isPlaying ? AppTheme.primaryColor : context.dividerColor,
                  width: 2,
                ),
              ),
              child: Center(
                child: Icon(
                  _isPlaying ? Icons.equalizer : Icons.music_note,
                  color: _isPlaying
                      ? AppTheme.primaryColor
                      : context.iconSecondary,
                  size: 40,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Progress Slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.primaryColor,
              inactiveTrackColor: context.dividerColor.withValues(alpha: 0.3),
              thumbColor: AppTheme.primaryColor,
              overlayColor: AppTheme.primaryColor.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: _totalDuration.inMilliseconds > 0
                  ? _currentPosition.inMilliseconds /
                      _totalDuration.inMilliseconds
                  : 0.0,
              onChanged: (value) {
                final position = Duration(
                  milliseconds: (value * _totalDuration.inMilliseconds).round(),
                );
                _audioPlayer.seek(position);
              },
            ),
          ),

          // Time Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(_currentPosition),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              ),
              Text(
                _formatDuration(_totalDuration),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Rewind 10s
          _buildControlButton(
            icon: Icons.replay_10,
            onPressed: _rewind10,
            size: 40,
          ),

          // Previous
          _buildControlButton(
            icon: Icons.skip_previous,
            onPressed: _playPrevious,
            size: 50,
          ),

          // Play/Pause
          _buildControlButton(
            icon: _isPlaying ? Icons.pause : Icons.play_arrow,
            onPressed: _togglePlayPause,
            size: 70,
            isPrimary: true,
          ),

          // Next
          _buildControlButton(
            icon: Icons.skip_next,
            onPressed: _playNext,
            size: 50,
          ),

          // Forward 10s
          _buildControlButton(
            icon: Icons.forward_10,
            onPressed: _forward10,
            size: 40,
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedControl() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Icon(Icons.speed),
          const SizedBox(width: 8),
          Text(
            'Speed: ${_playbackSpeed}x',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Slider(
              value: _playbackSpeed,
              min: 0.5,
              max: 2.0,
              divisions: 6,
              label: '${_playbackSpeed}x',
              onChanged: (value) {
                setState(() {
                  _playbackSpeed = value;
                });
                _audioPlayer.setPlaybackRate(_playbackSpeed);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceNoteDetails() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tags
          if (widget.voiceNote.tags.isNotEmpty) ...[
            Text(
              'Tags',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: widget.voiceNote.tags.map((tag) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Metadata
          Text(
            'Details',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),

          _buildDetailRow('Created', _formatDate(widget.voiceNote.createdAt)),
          if (widget.voiceNote.lastPlayedAt != null)
            _buildDetailRow(
                'Last Played', _formatDate(widget.voiceNote.lastPlayedAt!)),
          _buildDetailRow(
              'File Size', _formatFileSize(widget.voiceNote.fileSizeBytes)),
          _buildDetailRow('Type', _getTypeLabel(widget.voiceNote.type)),
          _buildDetailRow(
              'Visibility', widget.voiceNote.isPublic ? 'Public' : 'Private'),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required double size,
    bool isPrimary = false,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onPressed != null
              ? (isPrimary
                  ? AppTheme.primaryColor
                  : context.surfaceColor.withValues(alpha: 0.2))
              : context.surfaceColor.withValues(alpha: 0.1),
          boxShadow: onPressed != null && isPrimary
              ? [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          color: onPressed != null
              ? (isPrimary ? context.onPrimaryColor : context.iconPrimary)
              : context.iconSecondary,
          size: size * 0.5,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  String _getTypeLabel(VoiceNoteType type) {
    switch (type) {
      case VoiceNoteType.studyNote:
        return 'Study Note';
      case VoiceNoteType.reminder:
        return 'Reminder';
      case VoiceNoteType.lecture:
        return 'Lecture';
      case VoiceNoteType.practice:
        return 'Practice';
      case VoiceNoteType.summary:
        return 'Summary';
    }
  }

  Color _getTypeColor(VoiceNoteType type) {
    switch (type) {
      case VoiceNoteType.studyNote:
        return AppTheme.primaryColor;
      case VoiceNoteType.reminder:
        return context.warningColor;
      case VoiceNoteType.lecture:
        return AppTheme.successColor;
      case VoiceNoteType.practice:
        return context.infoColor;
      case VoiceNoteType.summary:
        return AppTheme.errorColor;
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _togglePlayPause() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play(UrlSource(widget.voiceNote.audioUrl));
      // Update play count
      context.read<VoiceNotesProvider>().updatePlayCount(widget.voiceNote.id);
    }
  }

  void _rewind10() async {
    final newPosition = _currentPosition - const Duration(seconds: 10);
    await _audioPlayer
        .seek(newPosition < Duration.zero ? Duration.zero : newPosition);
  }

  void _forward10() async {
    final newPosition = _currentPosition + const Duration(seconds: 10);
    await _audioPlayer
        .seek(newPosition > _totalDuration ? _totalDuration : newPosition);
  }

  void _toggleBookmark() async {
    try {
      await context
          .read<VoiceNotesProvider>()
          .toggleBookmark(widget.voiceNote.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.voiceNote.isBookmarked
              ? 'Removed from bookmarks'
              : 'Added to bookmarks'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                '${l10n?.errorUpdatingBookmark ?? 'Error updating bookmark'}: $e')),
      );
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'share':
        _shareVoiceNote();
        break;
      case 'edit':
        _editVoiceNote();
        break;
      case 'delete':
        _deleteVoiceNote();
        break;
    }
  }

  void _shareVoiceNote() {
    final text =
        'Check out this voice note: ${widget.voiceNote.title}\n${widget.voiceNote.audioUrl}';
    Share.share(text, subject: 'Voice note: ${widget.voiceNote.title}');
  }

  void _editVoiceNote() {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: widget.voiceNote.title);
    final descController =
        TextEditingController(text: widget.voiceNote.description ?? '');
    final tagsController =
        TextEditingController(text: widget.voiceNote.tags.join(', '));
    bool isPublic = widget.voiceNote.isPublic;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.editVoiceNote ?? 'Edit Voice Note'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              TextField(
                controller: tagsController,
                decoration:
                    const InputDecoration(labelText: 'Tags (comma-separated)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(l10n?.publicLabel ?? 'Public'),
                  const SizedBox(width: 8),
                  Switch(
                    value: isPublic,
                    onChanged: (v) {
                      isPublic = v;
                      // Rebuild dialog
                      (context as Element).markNeedsBuild();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final updates = <String, dynamic>{
                  'title': titleController.text.trim(),
                  'description': descController.text.trim().isEmpty
                      ? null
                      : descController.text.trim(),
                  'tags': tagsController.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList(),
                  'isPublic': isPublic,
                };

                await context
                    .read<VoiceNotesProvider>()
                    .updateVoiceNote(widget.voiceNote.id, updates);

                // Refresh this screen with updated note
                final updated = context
                    .read<VoiceNotesProvider>()
                    .voiceNotes
                    .firstWhere((n) => n.id == widget.voiceNote.id,
                        orElse: () => widget.voiceNote);

                if (mounted) {
                  Navigator.pop(context); // close dialog
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VoiceNotePlayerScreen(voiceNote: updated),
                    ),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          '${l10n?.errorSavingChanges ?? 'Error saving changes'}: $e')),
                );
              }
            },
            child: Text(l10n?.save ?? 'Save'),
          ),
        ],
      ),
    );
  }

  void _deleteVoiceNote() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.deleteVoiceNote ?? 'Delete Voice Note'),
        content: Text(
            'Are you sure you want to delete "${widget.voiceNote.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close player screen
              try {
                await context
                    .read<VoiceNotesProvider>()
                    .deleteVoiceNote(widget.voiceNote.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n?.voiceNoteDeletedSuccessfully ??
                        'Voice note deleted successfully'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          '${l10n?.errorDeletingVoiceNote ?? 'Error deleting voice note'}: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(),
            child: Text(l10n?.delete ?? 'Delete'),
          ),
        ],
      ),
    );
  }

  // Navigation helpers
  void _playNext() {
    final l10n = AppLocalizations.of(context);
    final list = context.read<VoiceNotesProvider>().voiceNotes;
    final idx = list.indexWhere((n) => n.id == widget.voiceNote.id);
    if (idx != -1 && idx < list.length - 1) {
      _navigateTo(list[idx + 1]);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n?.noNextVoiceNote ?? 'No next voice note')),
      );
    }
  }

  void _playPrevious() {
    final l10n = AppLocalizations.of(context);
    final list = context.read<VoiceNotesProvider>().voiceNotes;
    final idx = list.indexWhere((n) => n.id == widget.voiceNote.id);
    if (idx > 0) {
      _navigateTo(list[idx - 1]);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(l10n?.noPreviousVoiceNote ?? 'No previous voice note')),
      );
    }
  }

  Future<void> _navigateTo(VoiceNote note) async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      Logger.debug('Failed to stop audio player during navigation: $e');
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => VoiceNotePlayerScreen(voiceNote: note),
      ),
    );
  }
}

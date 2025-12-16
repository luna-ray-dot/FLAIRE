// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/voice_notes_provider.dart';
import '../../models/voice_note.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import 'create_voice_note_screen.dart';
import 'voice_note_player_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

class VoiceNotesScreen extends StatefulWidget {
  const VoiceNotesScreen({super.key});

  @override
  State<VoiceNotesScreen> createState() => _VoiceNotesScreenState();
}

class _VoiceNotesScreenState extends State<VoiceNotesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final VoiceNotesProvider _voiceNotesProvider = VoiceNotesProvider();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadVoiceNotes();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadVoiceNotes() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      await _voiceNotesProvider.loadVoiceNotes(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n?.voiceNotes ?? 'Voice Notes',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.mic),
            onPressed: _createVoiceNote,
            tooltip: 'Record Voice Note',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.library_music), text: 'All Notes'),
            Tab(icon: Icon(Icons.bookmark), text: 'Bookmarked'),
            Tab(icon: Icon(Icons.public), text: 'Public'),
            Tab(icon: Icon(Icons.upload), text: 'Upload Audio'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAllNotesTab(),
          _buildBookmarkedTab(),
          _buildPublicTab(),
          _buildUploadTab(),
        ],
      ),
    );
  }

  Widget _buildAllNotesTab() {
    final l10n = AppLocalizations.of(context);
    return Consumer<VoiceNotesProvider>(
      builder: (context, voiceNotesProvider, child) {
        if (voiceNotesProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (voiceNotesProvider.voiceNotes.isEmpty) {
          return _buildEmptyState(
            l10n?.noVoiceNotesYet ?? 'No Voice Notes Yet',
            l10n?.recordFirstVoiceNote ??
                'Record your first voice note to get started with audio learning',
            Icons.mic_none,
            () => _createVoiceNote(),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadVoiceNotes,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: voiceNotesProvider.voiceNotes.length,
            itemBuilder: (context, index) {
              final voiceNote = voiceNotesProvider.voiceNotes[index];
              return AnimatedListCard(
                index: index,
                child: _buildVoiceNoteCard(voiceNote),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBookmarkedTab() {
    final l10n = AppLocalizations.of(context);
    return Consumer<VoiceNotesProvider>(
      builder: (context, voiceNotesProvider, child) {
        if (voiceNotesProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final bookmarkedNotes = voiceNotesProvider.voiceNotes
            .where((note) => note.isBookmarked)
            .toList();

        if (bookmarkedNotes.isEmpty) {
          return _buildEmptyState(
            l10n?.noBookmarkedNotes ?? 'No Bookmarked Notes',
            l10n?.bookmarkFavoriteNotes ??
                'Bookmark your favorite voice notes to access them quickly',
            Icons.bookmark_border,
            null,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadVoiceNotes,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookmarkedNotes.length,
            itemBuilder: (context, index) {
              final voiceNote = bookmarkedNotes[index];
              return AnimatedListCard(
                index: index,
                child: _buildVoiceNoteCard(voiceNote),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPublicTab() {
    final l10n = AppLocalizations.of(context);
    return Consumer<VoiceNotesProvider>(
      builder: (context, voiceNotesProvider, child) {
        if (voiceNotesProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final publicNotes = voiceNotesProvider.voiceNotes
            .where((note) => note.isPublic)
            .toList();

        if (publicNotes.isEmpty) {
          return _buildEmptyState(
            l10n?.noPublicNotes ?? 'No Public Notes',
            l10n?.shareVoiceNotesPublicly ??
                'Share your voice notes publicly to help other students learn',
            Icons.public_off,
            null,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadVoiceNotes,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: publicNotes.length,
            itemBuilder: (context, index) {
              final voiceNote = publicNotes[index];
              return AnimatedListCard(
                index: index,
                child: _buildVoiceNoteCard(voiceNote),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildUploadTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildUploadCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildAudioLibraryCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceNoteCard(VoiceNote voiceNote) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Play Button
                GestureDetector(
                  onTap: () => _playVoiceNote(voiceNote),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow,
                      color: context.onPrimaryColor,
                      size: 24,
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Voice Note Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        voiceNote.title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getVoiceNoteTypeLabel(voiceNote.type),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: _getVoiceNoteTypeColor(voiceNote.type),
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatDuration(voiceNote.duration)} • ${voiceNote.playCount} plays',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                      ),
                    ],
                  ),
                ),

                // Action Menu
                PopupMenuButton<String>(
                  onSelected: (value) =>
                      _handleVoiceNoteAction(value, voiceNote),
                  itemBuilder: (context) {
                    final l10n = AppLocalizations.of(context);
                    return [
                      PopupMenuItem(
                        value: 'play',
                        child: ListTile(
                          leading: const Icon(Icons.play_arrow),
                          title: Text(l10n?.play ?? 'Play'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'bookmark',
                        child: ListTile(
                          leading: const Icon(Icons.bookmark),
                          title: Text(l10n?.bookmark ?? 'Bookmark'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'share',
                        child: ListTile(
                          leading: const Icon(Icons.share),
                          title: Text(l10n?.share ?? 'Share'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          leading: const Icon(Icons.edit),
                          title: Text(l10n?.edit ?? 'Edit'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          leading: const Icon(Icons.delete,
                              color: AppTheme.errorColor),
                          title: Text(l10n?.delete ?? 'Delete',
                              style:
                                  const TextStyle(color: AppTheme.errorColor)),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ];
                  },
                ),
              ],
            ),

            if (voiceNote.description != null) ...[
              const SizedBox(height: 12),
              Text(
                voiceNote.description!,
                style: Theme.of(context).textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            if (voiceNote.tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: voiceNote.tags.map((tag) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 12),

            // Progress Bar (if playing)
            if (voiceNote.lastPlayedAt != null)
              LinearProgressIndicator(
                value: 0.7, // This would be actual progress
                backgroundColor: context.dividerColor,
                valueColor:
                    AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadCard() {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.uploadAudioFile ?? 'Upload Audio File',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              l10n?.uploadAudioFileDescription ??
                  'Upload audio files from your device to create voice notes',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _uploadAudioFile,
                    icon: const Icon(Icons.upload_file),
                    label: Text(l10n?.chooseFile ?? 'Choose File'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _uploadFromLibrary,
                    icon: const Icon(Icons.library_music),
                    label: Text(l10n?.fromLibrary ?? 'From Library'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioLibraryCard() {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.audioLibrary ?? 'Audio Library',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              l10n?.accessPreRecordedLectures ??
                  'Access pre-recorded lectures and study materials',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 20),
            _buildLibraryItem(
                l10n?.mathematicsLectures ?? 'Mathematics Lectures',
                l10n?.audioLectures ?? '50+ audio lectures',
                Icons.calculate),
            _buildLibraryItem(
                l10n?.physicsConcepts ?? 'Physics Concepts',
                l10n?.conceptExplanations ?? '30+ concept explanations',
                Icons.science),
            _buildLibraryItem(
                l10n?.chemistryReactions ?? 'Chemistry Reactions',
                l10n?.reactionExplanations ?? '25+ reaction explanations',
                Icons.biotech),
            _buildLibraryItem(l10n?.biologyTopics ?? 'Biology Topics',
                l10n?.topicDiscussions ?? '40+ topic discussions', Icons.eco),
          ],
        ),
      ),
    );
  }

  Widget _buildLibraryItem(String title, String description, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.dividerColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _downloadFromLibrary(title),
            tooltip: AppLocalizations.of(context)?.download ?? 'Download',
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
      String title, String subtitle, IconData icon, VoidCallback? onAction) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: context.textSecondary),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.mic),
              label: Text(l10n?.recordVoiceNote ?? 'Record Voice Note'),
            ),
          ],
        ],
      ),
    );
  }

  String _getVoiceNoteTypeLabel(VoiceNoteType type) {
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

  Color _getVoiceNoteTypeColor(VoiceNoteType type) {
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

  void _createVoiceNote() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateVoiceNoteScreen(),
      ),
    );
  }

  void _playVoiceNote(VoiceNote voiceNote) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VoiceNotePlayerScreen(voiceNote: voiceNote),
      ),
    );
  }

  void _handleVoiceNoteAction(String action, VoiceNote voiceNote) {
    switch (action) {
      case 'play':
        _playVoiceNote(voiceNote);
        break;
      case 'bookmark':
        _toggleBookmark(voiceNote);
        break;
      case 'share':
        _shareVoiceNote(voiceNote);
        break;
      case 'edit':
        _editVoiceNote(voiceNote);
        break;
      case 'delete':
        _deleteVoiceNote(voiceNote);
        break;
    }
  }

  Future<void> _toggleBookmark(VoiceNote voiceNote) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _voiceNotesProvider.toggleBookmark(voiceNote.id);
      await _loadVoiceNotes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(voiceNote.isBookmarked
              ? (l10n?.removedFromBookmarks ?? 'Removed from bookmarks')
              : (l10n?.addedToBookmarks ?? 'Added to bookmarks')),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${l10n?.errorUpdatingBookmark ?? 'Error updating bookmark'}: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _shareVoiceNote(VoiceNote voiceNote) {
    final l10n = AppLocalizations.of(context);
    // Implement sharing functionality
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.sharingTitle(voiceNote.title) ??
            'Sharing ${voiceNote.title}'),
      ),
    );
  }

  void _editVoiceNote(VoiceNote voiceNote) {
    final l10n = AppLocalizations.of(context);
    // Navigate to edit screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.editingTitle(voiceNote.title) ??
            'Editing ${voiceNote.title}'),
      ),
    );
  }

  void _deleteVoiceNote(VoiceNote voiceNote) {
    final l10n = AppLocalizations.of(context);
    final parentContext = context; // Capture parent context
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n?.deleteVoiceNote ?? 'Delete Voice Note'),
        content: Text(l10n?.deleteVoiceNoteConfirmation(voiceNote.title) ??
            'Are you sure you want to delete "${voiceNote.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await _voiceNotesProvider.deleteVoiceNote(voiceNote.id);
                await _loadVoiceNotes();
                if (!mounted) return;
                ScaffoldMessenger.of(parentContext).showSnackBar(
                  SnackBar(
                    content: Text(l10n?.voiceNoteDeleted ??
                        'Voice note deleted successfully'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(parentContext).showSnackBar(
                  SnackBar(
                    content: Text(
                        '${l10n?.errorDeletingVoiceNoteGeneric ?? 'Error deleting voice note'}: $e'),
                    backgroundColor: AppTheme.errorColor,
                  ),
                );
              }
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: Text(l10n?.delete ?? 'Delete'),
          ),
        ],
      ),
    );
  }

  void _uploadAudioFile() async {
    final l10n = AppLocalizations.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          // Navigate to create voice note screen with pre-selected file
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateVoiceNoteScreen(),
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${l10n?.errorPickingAudioFile ?? 'Error picking audio file'}: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _uploadFromLibrary() {
    final l10n = AppLocalizations.of(context);
    // Show library selection dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.audioLibrary ?? 'Audio Library'),
        content: Text(l10n?.selectAudioCategoryDescription ??
            'Select an audio category to browse available content:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _browseLibraryCategory(l10n?.mathematics ?? 'Mathematics');
            },
            child: Text(l10n?.mathematics ?? 'Mathematics'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _browseLibraryCategory(l10n?.physics ?? 'Physics');
            },
            child: Text(l10n?.physics ?? 'Physics'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _browseLibraryCategory(l10n?.chemistry ?? 'Chemistry');
            },
            child: Text(l10n?.chemistry ?? 'Chemistry'),
          ),
        ],
      ),
    );
  }

  void _downloadFromLibrary(String title) {
    // Implement library download
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)?.downloading(title) ??
            'Downloading $title...'),
      ),
    );
  }

  void _browseLibraryCategory(String category) {
    // Show library content for the selected category
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.libraryTitle(category) ?? '$category Library'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n?.availableAudioContent ?? 'Available audio content:'),
            const SizedBox(height: 16),
            _buildLibraryItem(
                l10n?.basicConcepts ?? 'Basic Concepts',
                l10n?.introductionTo(category) ?? 'Introduction to $category',
                Icons.play_circle),
            _buildLibraryItem(
                l10n?.advancedTopics ?? 'Advanced Topics',
                l10n?.complexConcepts(category) ?? 'Complex $category concepts',
                Icons.play_circle),
            _buildLibraryItem(
                l10n?.problemSolving ?? 'Problem Solving',
                l10n?.problemExamples(category) ?? '$category problem examples',
                Icons.play_circle),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.close ?? 'Close'),
          ),
        ],
      ),
    );
  }
}

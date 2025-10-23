// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../services/enhanced_social_service.dart';
import '../../models/social_learning.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';

class CollaborativeNotesScreen extends StatefulWidget {
  const CollaborativeNotesScreen({super.key});

  @override
  State<CollaborativeNotesScreen> createState() =>
      _CollaborativeNotesScreenState();
}

class _CollaborativeNotesScreenState extends State<CollaborativeNotesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadCollaborativeNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCollaborativeNotes() async {
    final service = context.read<EnhancedSocialService>();
    await service.getCollaborativeNotes();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Collaborative Notes',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _showCreateNoteDialog,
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
            _buildSearchAndFilter(),
            Expanded(
              child: Consumer<EnhancedSocialService>(
                builder: (context, service, child) {
                  if (service.isLoading) {
                    return const LoadingWidget();
                  }

                  if (service.hasError) {
                    return ErrorDisplay(
                      message: service.errorMessage ?? 'Failed to load notes',
                      onRetry: _loadCollaborativeNotes,
                    );
                  }

                  final notes = _filterNotes(service.collaborativeNotes);

                  if (notes.isEmpty) {
                    return _buildEmptyState();
                  }

                  return RefreshIndicator(
                    onRefresh: _loadCollaborativeNotes,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: notes.length,
                      itemBuilder: (context, index) {
                        final note = notes[index];
                        return _buildNoteCard(note);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search notes...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (value) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('all', 'All Notes'),
                const SizedBox(width: 8),
                _buildFilterChip('my', 'My Notes'),
                const SizedBox(width: 8),
                _buildFilterChip('shared', 'Shared with Me'),
                const SizedBox(width: 8),
                _buildFilterChip('public', 'Public Notes'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      selectedColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
      checkmarkColor: Theme.of(context).primaryColor,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.note_add_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Collaborative Notes',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start collaborating by creating or joining a shared note',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateNoteDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Note'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(CollaborativeNote note) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openNote(note),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _getNoteColor(_getVisibility(note)),
                    child: Icon(
                      _getNoteIcon(_getVisibility(note)),
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          '${note.collaborators.length} collaborator${note.collaborators.length == 1 ? '' : 's'}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                        ),
                      ],
                    ),
                  ),
                  if (_isActive(note))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Active',
                        style: TextStyle(
                          color: Colors.green[800],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              if (note.content.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  note.content.length > 150
                      ? '${note.content.substring(0, 150)}...'
                      : note.content,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Created by ${_creatorLabel(note)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(note.updatedAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                ],
              ),
              if (note.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  children: note.tags
                      .take(3)
                      .map((tag) => Chip(
                            label: Text(
                              tag,
                              style: const TextStyle(fontSize: 10),
                            ),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateNoteDialog() {
    // Navigate directly to the note editor for creating a new note
    Navigator.of(context)
        .pushNamed('/collaborative-note-editor')
        .then((result) {
      if (result == true) {
        // Refresh the notes list if a note was created
        _loadCollaborativeNotes();
      }
    });
  }

  Future<void> _openNote(CollaborativeNote note) async {
    // Navigate to note editor screen
    final result = await Navigator.of(context).pushNamed(
      '/collaborative-note-editor',
      arguments: note,
    );

    if (result == true) {
      // Refresh the notes list if the note was updated
      _loadCollaborativeNotes();
    }
  }

  List<CollaborativeNote> _filterNotes(List<CollaborativeNote> notes) {
    var filteredNotes = notes;

    // Filter by search query
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filteredNotes = filteredNotes
          .where((note) =>
              note.title.toLowerCase().contains(query) ||
              note.content.toLowerCase().contains(query) ||
              note.tags.any((tag) => tag.toLowerCase().contains(query)))
          .toList();
    }

    // Filter by visibility
    switch (_selectedFilter) {
      case 'my':
        // Show only notes created by current user
        filteredNotes =
            filteredNotes.where((note) => _isCreator(note)).toList();
        break;
      case 'shared':
        // Show only notes shared with current user
        filteredNotes = filteredNotes
            .where(
                (note) => !_isCreator(note) && _getVisibility(note) == 'shared')
            .toList();
        break;
      case 'public':
        // Show only public notes
        filteredNotes = filteredNotes
            .where((note) => _getVisibility(note) == 'public')
            .toList();
        break;
      case 'all':
      default:
        // Show all notes
        break;
    }

    return filteredNotes;
  }

  // Helpers derived from model and auth
  bool _isCreator(CollaborativeNote note) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid != null && uid == note.ownerId;
  }

  String _getVisibility(CollaborativeNote note) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (note.isPublic) return 'public';
    if (uid != null &&
        note.ownerId != uid &&
        note.collaborators.contains(uid)) {
      return 'shared';
    }
    return 'private';
  }

  bool _isActive(CollaborativeNote note) {
    // Consider notes edited in last 48 hours as active
    return DateTime.now().difference(note.lastEditedAt).inHours < 48;
  }

  String _creatorLabel(CollaborativeNote note) {
    if (note.authorName.isNotEmpty) return note.authorName;
    return note.ownerId.isNotEmpty ? note.ownerId : 'Unknown';
  }

  Color _getNoteColor(String visibility) {
    switch (visibility) {
      case 'public':
        return Colors.green;
      case 'shared':
        return Colors.blue;
      case 'private':
      default:
        return Colors.grey;
    }
  }

  IconData _getNoteIcon(String visibility) {
    switch (visibility) {
      case 'public':
        return Icons.public;
      case 'shared':
        return Icons.share;
      case 'private':
      default:
        return Icons.lock;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/review/review_flashcard.dart';
import '../../models/note_snippet.dart';

/// Beautiful flashcard screen for study notes
/// Shows each note as an interactive flashcard with:
/// - Summary on front
/// - Full content on back
/// - Swipe or tap to flip
/// - Filter by tags and types
class NotesFlashcardScreen extends StatefulWidget {
  const NotesFlashcardScreen({
    super.key,
    required this.subject,
    this.topic,
  });

  final String subject;
  final String? topic;

  @override
  State<NotesFlashcardScreen> createState() => _NotesFlashcardScreenState();
}

class _NotesFlashcardScreenState extends State<NotesFlashcardScreen> {
  final PageController _pageController = PageController();
  List<NoteSnippet> _notes = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      var query = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('study_notes')
          .where('subject', isEqualTo: widget.subject);

      if (widget.topic != null) {
        query = query.where('topic', isEqualTo: widget.topic);
      }

      final snapshot = await query.orderBy('createdAt', descending: true).get();

      final notes =
          snapshot.docs.map((doc) => NoteSnippet.fromFirestore(doc)).toList();

      setState(() {
        _notes = notes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading notes: $e')),
        );
      }
    }
  }

  List<NoteSnippet> get _filteredNotes {
    if (_selectedFilter == 'all') return _notes;
    return _notes.where((note) => note.noteType == _selectedFilter).toList();
  }

  void _nextCard() {
    final filtered = _filteredNotes;
    if (_currentIndex < filtered.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredNotes;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildFilterChips(),
              if (_isLoading)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (filtered.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.note_add,
                          size: 80,
                          color: Colors.white38,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Notes Found',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedFilter == 'all'
                              ? 'Create your first note for ${widget.topic ?? widget.subject}'
                              : 'No ${_selectedFilter} notes found',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    children: [
                      _buildProgressIndicator(),
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: filtered.length,
                          onPageChanged: (index) {
                            setState(() => _currentIndex = index);
                          },
                          itemBuilder: (context, index) {
                            return _buildFlashcard(filtered[index]);
                          },
                        ),
                      ),
                      _buildNavigationControls(),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.topic ?? widget.subject,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (widget.topic != null)
                  Text(
                    widget.subject,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
          ),
          if (!_isLoading && _notes.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_notes.length} Notes',
                style: const TextStyle(
                  color: Colors.lightBlueAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = ['all', 'summary', 'key_concept', 'tip', 'example'];
    final labels = {
      'all': 'All',
      'summary': 'Summary',
      'key_concept': 'Key Concepts',
      'tip': 'Tips',
      'example': 'Examples',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(labels[filter] ?? filter),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedFilter = filter;
                  _currentIndex = 0;
                  _pageController.jumpToPage(0);
                });
              },
              selectedColor: Colors.blue,
              backgroundColor: Colors.white24,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final filtered = _filteredNotes;
    if (filtered.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: filtered.isEmpty
                    ? 0
                    : (_currentIndex + 1) / filtered.length,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${_currentIndex + 1}/${filtered.length}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlashcard(NoteSnippet note) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ReviewFlashcard(
        title: note.topic,
        subtitle: note.noteType.replaceAll('_', ' ').toUpperCase(),
        color: _getNoteColor(note.noteType),
        subject: note.subject,
        tags: note.tags,
        frontContent: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (note.source == 'ai_generated')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.purple),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, size: 12, color: Colors.purple),
                    SizedBox(width: 4),
                    Text(
                      'AI Generated',
                      style: TextStyle(
                        color: Colors.purple,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            // DIAGRAM DISPLAY - Imagen 3 generated educational diagrams
            if (note.diagramData != null && note.diagramData!.isNotEmpty) ...[
              _buildDiagramDisplay(note.diagramData!, note.diagramPrompt),
              const SizedBox(height: 16),
            ],
            Text(
              note.preview,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.5,
              ),
            ),
            if (note.content.length > 150) ...[
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.flip_to_back, color: Colors.white60, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Tap to see full content',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        backContent: note.content.length > 150
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FULL CONTENT',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    note.content,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                ],
              )
            : null,
        actionButtons: [
          FlashcardActionButton(
            label: 'Edit Note',
            icon: Icons.edit,
            color: Colors.orange,
            onPressed: () => _editNote(note),
          ),
          FlashcardActionButton(
            label: 'Delete',
            icon: Icons.delete,
            color: Colors.red,
            onPressed: () => _deleteNote(note),
          ),
        ],
      ),
    );
  }

  // DIAGRAM DISPLAY - Imagen 3 generated educational diagrams
  Widget _buildDiagramDisplay(String diagramData, String? diagramPrompt) {
    try {
      final imageBytes = base64Decode(diagramData);
      return Container(
        constraints: const BoxConstraints(
          maxHeight: 150,
          maxWidth: double.infinity,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            imageBytes,
            fit: BoxFit.contain,
            semanticLabel: diagramPrompt ?? 'Educational diagram for notes',
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error decoding diagram: $e');
      return const SizedBox.shrink();
    }
  }

  Widget _buildNavigationControls() {
    final filtered = _filteredNotes;
    if (filtered.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ElevatedButton.icon(
            onPressed: _currentIndex > 0 ? _previousCard : null,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Previous'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white24,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _currentIndex < filtered.length - 1 ? _nextCard : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Color _getNoteColor(String noteType) {
    switch (noteType) {
      case 'summary':
        return Colors.blue;
      case 'key_concept':
        return Colors.orange;
      case 'tip':
        return Colors.purple;
      case 'example':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Future<void> _editNote(NoteSnippet note) async {
    final TextEditingController contentController =
        TextEditingController(text: note.content);
    final TextEditingController tagsController =
        TextEditingController(text: note.tags.join(', '));

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Note'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Content',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: contentController,
                maxLines: 8,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter note content...',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tags (comma-separated)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: tagsController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'e.g., algorithms, sorting, binary-tree',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, {
                'content': contentController.text.trim(),
                'tags': tagsController.text
                    .split(',')
                    .map((t) => t.trim())
                    .where((t) => t.isNotEmpty)
                    .toList(),
              });
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    contentController.dispose();
    tagsController.dispose();

    if (result != null && result['content'].isNotEmpty) {
      try {
        final userId = FirebaseAuth.instance.currentUser?.uid;
        if (userId != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('study_notes')
              .doc(note.id)
              .update({
            'content': result['content'],
            'tags': result['tags'],
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Reload notes to show updated content
          await _loadNotes();

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Note updated successfully!'),
                  ],
                ),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating note: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteNote(NoteSnippet note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final userId = FirebaseAuth.instance.currentUser?.uid;
        if (userId != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('study_notes')
              .doc(note.id)
              .delete();

          setState(() {
            _notes.remove(note);
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Note deleted successfully'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting note: $e')),
          );
        }
      }
    }
  }
}

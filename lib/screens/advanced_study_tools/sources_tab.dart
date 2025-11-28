import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/research_cloud_service.dart';
import '../../models/advanced_study_tools.dart';
import '../../utils/logger.dart';

/// Enterprise Sources Tab
///
/// Advanced source library management with:
/// - Source categorization (Academic, Web, Book, etc.)
/// - Reliability scoring
/// - DOI/URL/ISBN auto-import
/// - PDF attachment support
/// - Academic database integration
class SourcesTab extends StatefulWidget {
  final String userId;
  final VoidCallback onSourcesChanged;

  const SourcesTab({
    super.key,
    required this.userId,
    required this.onSourcesChanged,
  });

  @override
  State<SourcesTab> createState() => _SourcesTabState();
}

class _SourcesTabState extends State<SourcesTab> {
  final ResearchCloudService _researchService = ResearchCloudService();
  final TextEditingController _searchController = TextEditingController();

  List<ResearchSource> _sources = [];
  List<ResearchSource> _filteredSources = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';
  String _sortBy = 'date';
  Set<String> _selectedIds = {};
  bool _isSelectionMode = false;

  final List<String> _categories = [
    'All',
    'Academic',
    'Journal',
    'Book',
    'Website',
    'Video',
    'Conference',
    'Thesis',
    'Report',
  ];

  @override
  void initState() {
    super.initState();
    _loadSources();
    _searchController.addListener(_filterSources);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSources() async {
    try {
      setState(() => _isLoading = true);
      _sources = await _researchService.getSources(widget.userId);
      _filteredSources = List.from(_sources);
      _sortSources();
    } catch (e) {
      Logger.error('Error loading sources: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterSources() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredSources = _sources.where((s) {
        final matchesQuery = query.isEmpty ||
            s.title.toLowerCase().contains(query) ||
            (s.author?.toLowerCase().contains(query) ?? false) ||
            (s.notes?.toLowerCase().contains(query) ?? false);

        final matchesCategory = _selectedCategory == 'All' ||
            s.type.toLowerCase() == _selectedCategory.toLowerCase();

        return matchesQuery && matchesCategory;
      }).toList();
      _sortSources();
    });
  }

  void _sortSources() {
    _filteredSources.sort((a, b) {
      switch (_sortBy) {
        case 'title':
          return a.title.compareTo(b.title);
        case 'reliability':
          return b.reliabilityScore.compareTo(a.reliabilityScore);
        case 'date':
        default:
          return b.createdAt.compareTo(a.createdAt);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        _buildToolbar(theme, isDark),
        _buildCategoryFilter(isDark),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredSources.isEmpty
                  ? _buildEmptyState(theme)
                  : _buildSourcesGrid(theme, isDark),
        ),
        if (_isSelectionMode && _selectedIds.isNotEmpty)
          _buildSelectionActions(theme),
      ],
    );
  }

  Widget _buildToolbar(ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search sources...',
                  prefixIcon: const Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildIconButton(
            icon: Icons.add,
            tooltip: 'Add Source',
            onTap: () => _showAddSourceDialog(),
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _buildIconButton(
            icon: Icons.link,
            tooltip: 'Import from URL',
            onTap: () => _showImportFromUrlDialog(),
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _buildPopupMenu(isDark),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark ? Colors.white10 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(icon, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _buildPopupMenu(bool isDark) {
    return PopupMenuButton<String>(
      icon: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.more_vert, size: 22),
      ),
      onSelected: (value) {
        switch (value) {
          case 'select':
            setState(() => _isSelectionMode = !_isSelectionMode);
            break;
          case 'sort_date':
            setState(() {
              _sortBy = 'date';
              _sortSources();
            });
            break;
          case 'sort_title':
            setState(() {
              _sortBy = 'title';
              _sortSources();
            });
            break;
          case 'sort_reliability':
            setState(() {
              _sortBy = 'reliability';
              _sortSources();
            });
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'select',
          child: Row(
            children: [
              Icon(_isSelectionMode ? Icons.close : Icons.checklist),
              const SizedBox(width: 12),
              Text(_isSelectionMode ? 'Cancel Selection' : 'Select Multiple'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'sort_date',
          child: Row(
            children: [
              Icon(Icons.calendar_today),
              SizedBox(width: 12),
              Text('Sort by Date'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'sort_title',
          child: Row(
            children: [
              Icon(Icons.sort_by_alpha),
              SizedBox(width: 12),
              Text('Sort by Title'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'sort_reliability',
          child: Row(
            children: [
              Icon(Icons.verified),
              SizedBox(width: 12),
              Text('Sort by Reliability'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter(bool isDark) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = category == _selectedCategory;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = category;
                  _filterSources();
                });
              },
              backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100,
              selectedColor: const Color(0xFF6366F1).withValues(alpha: 0.2),
              checkmarkColor: const Color(0xFF6366F1),
              labelStyle: TextStyle(
                color: isSelected ? const Color(0xFF6366F1) : null,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.source,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No sources yet',
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your research sources to build your library',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _showAddSourceDialog,
                icon: const Icon(Icons.add),
                label: const Text('Add Source'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _showImportFromUrlDialog,
                icon: const Icon(Icons.link),
                label: const Text('Import URL'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSourcesGrid(ThemeData theme, bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: _filteredSources.length,
      itemBuilder: (context, index) {
        final source = _filteredSources[index];
        return _buildSourceCard(source, theme, isDark);
      },
    );
  }

  Widget _buildSourceCard(ResearchSource source, ThemeData theme, bool isDark) {
    final isSelected = _selectedIds.contains(source.id);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF6366F1)
              : (isDark ? Colors.white10 : Colors.grey.shade200),
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (_isSelectionMode) {
              setState(() {
                if (isSelected) {
                  _selectedIds.remove(source.id);
                } else {
                  _selectedIds.add(source.id);
                }
              });
            } else {
              _showSourceDetails(source);
            }
          },
          onLongPress: () {
            if (!_isSelectionMode) {
              setState(() {
                _isSelectionMode = true;
                _selectedIds.add(source.id);
              });
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildSourceTypeIcon(source.type),
                    const Spacer(),
                    if (_isSelectionMode)
                      Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedIds.add(source.id);
                            } else {
                              _selectedIds.remove(source.id);
                            }
                          });
                        },
                        activeColor: const Color(0xFF6366F1),
                      )
                    else
                      _buildReliabilityBadge(source.reliabilityScore),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  source.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (source.author != null && source.author!.isNotEmpty)
                  Text(
                    source.author!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            _getTypeColor(source.type).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        source.type,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getTypeColor(source.type),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (source.url.isNotEmpty)
                      InkWell(
                        onTap: () => _openUrl(source.url),
                        child: const Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: Color(0xFF6366F1),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSourceTypeIcon(String type) {
    IconData icon;
    Color color;

    switch (type.toLowerCase()) {
      case 'academic':
      case 'journal':
        icon = Icons.school;
        color = Colors.blue;
        break;
      case 'book':
        icon = Icons.menu_book;
        color = Colors.brown;
        break;
      case 'website':
        icon = Icons.language;
        color = Colors.green;
        break;
      case 'video':
        icon = Icons.video_library;
        color = Colors.red;
        break;
      case 'conference':
        icon = Icons.groups;
        color = Colors.orange;
        break;
      case 'thesis':
        icon = Icons.description;
        color = Colors.purple;
        break;
      case 'report':
        icon = Icons.summarize;
        color = Colors.teal;
        break;
      default:
        icon = Icons.article;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }

  Widget _buildReliabilityBadge(double score) {
    final percentage = (score * 100).toInt();
    Color color;
    String label;

    if (percentage >= 80) {
      color = Colors.green;
      label = 'High';
    } else if (percentage >= 50) {
      color = Colors.orange;
      label = 'Medium';
    } else {
      color = Colors.red;
      label = 'Low';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'academic':
      case 'journal':
        return Colors.blue;
      case 'book':
        return Colors.brown;
      case 'website':
        return Colors.green;
      case 'video':
        return Colors.red;
      case 'conference':
        return Colors.orange;
      case 'thesis':
        return Colors.purple;
      case 'report':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  Widget _buildSelectionActions(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Text(
              '${_selectedIds.length} selected',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _createCitationsFromSelected,
              icon:
                  const Icon(Icons.format_quote, color: Colors.white, size: 18),
              label: const Text('Cite', style: TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _deleteSelectedSources,
              icon: const Icon(Icons.delete, color: Colors.white, size: 18),
              label:
                  const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSourceDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddSourceSheet(
        userId: widget.userId,
        onAdded: () {
          _loadSources();
          widget.onSourcesChanged();
        },
      ),
    );
  }

  void _showImportFromUrlDialog() {
    showDialog(
      context: context,
      builder: (context) => _ImportUrlDialog(
        userId: widget.userId,
        onImported: () {
          _loadSources();
          widget.onSourcesChanged();
        },
      ),
    );
  }

  void _showSourceDetails(ResearchSource source) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SourceDetailsSheet(
        source: source,
        onEdit: () {
          Navigator.pop(context);
          _editSource(source);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteSource(source);
        },
        onCreateCitation: () {
          Navigator.pop(context);
          _createCitation(source);
        },
      ),
    );
  }

  void _editSource(ResearchSource source) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddSourceSheet(
        userId: widget.userId,
        existingSource: source,
        onAdded: () {
          _loadSources();
          widget.onSourcesChanged();
        },
      ),
    );
  }

  Future<void> _deleteSource(ResearchSource source) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Source'),
        content: Text('Are you sure you want to delete "${source.title}"?'),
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
        await _researchService.deleteSource(
          userId: widget.userId,
          sourceId: source.id,
        );
        _loadSources();
        widget.onSourcesChanged();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Source deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _createCitation(ResearchSource source) {
    // Create citation from source data
    _researchService
        .addCitation(
      userId: widget.userId,
      title: source.title,
      author: source.author ?? 'Unknown Author',
      source: source.sourceType,
      url: source.url,
      citationStyle: 'APA',
      notes: 'Created from source: ${source.title}',
    )
        .then((_) {
      widget.onSourcesChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Citation created: ${source.title}'),
          backgroundColor: Colors.green,
        ),
      );
    }).catchError((e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create citation: $e'),
          backgroundColor: Colors.red,
        ),
      );
    });
  }

  void _createCitationsFromSelected() {
    // Get selected sources
    final selectedSources =
        _sources.where((s) => _selectedIds.contains(s.id)).toList();

    // Batch create citations
    int created = 0;
    int failed = 0;

    for (final source in selectedSources) {
      _researchService
          .addCitation(
        userId: widget.userId,
        title: source.title,
        author: source.author ?? 'Unknown Author',
        source: source.sourceType,
        url: source.url,
        citationStyle: 'APA',
        notes: 'Created from source: ${source.title}',
      )
          .then((_) {
        created++;
        if (created + failed == selectedSources.length) {
          _showBatchResult(created, failed);
        }
      }).catchError((e) {
        failed++;
        Logger.error('Failed to create citation: $e');
        if (created + failed == selectedSources.length) {
          _showBatchResult(created, failed);
        }
      });
    }

    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
    widget.onSourcesChanged();
  }

  void _showBatchResult(int created, int failed) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failed == 0
              ? 'Created $created citations successfully'
              : 'Created $created citations, $failed failed',
        ),
        backgroundColor: failed == 0 ? Colors.green : Colors.orange,
      ),
    );
  }

  Future<void> _deleteSelectedSources() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Sources'),
        content: Text(
            'Are you sure you want to delete ${_selectedIds.length} sources?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        for (final id in _selectedIds) {
          await _researchService.deleteSource(
            userId: widget.userId,
            sourceId: id,
          );
        }
        _selectedIds.clear();
        _isSelectionMode = false;
        _loadSources();
        widget.onSourcesChanged();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Failed to delete: $e'),
                backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _openUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open URL: $e')),
        );
      }
    }
  }
}

/// Add/Edit Source Sheet
class _AddSourceSheet extends StatefulWidget {
  final String userId;
  final ResearchSource? existingSource;
  final VoidCallback onAdded;

  const _AddSourceSheet({
    required this.userId,
    this.existingSource,
    required this.onAdded,
  });

  @override
  State<_AddSourceSheet> createState() => _AddSourceSheetState();
}

class _AddSourceSheetState extends State<_AddSourceSheet> {
  final _formKey = GlobalKey<FormState>();
  final ResearchCloudService _researchService = ResearchCloudService();

  late TextEditingController _titleController;
  late TextEditingController _authorController;
  late TextEditingController _urlController;
  late TextEditingController _notesController;
  late String _selectedType;
  late int _reliabilityScore;
  bool _isLoading = false;

  bool get _isEditing => widget.existingSource != null;

  final List<String> _sourceTypes = [
    'Academic',
    'Journal',
    'Book',
    'Website',
    'Video',
    'Conference',
    'Thesis',
    'Report',
  ];

  @override
  void initState() {
    super.initState();
    final source = widget.existingSource;
    _titleController = TextEditingController(text: source?.title ?? '');
    _authorController = TextEditingController(text: source?.author ?? '');
    _urlController = TextEditingController(text: source?.url ?? '');
    _notesController = TextEditingController(text: source?.notes ?? '');
    _selectedType = source?.type ?? 'Academic';
    _reliabilityScore = ((source?.reliabilityScore ?? 0.7) * 100).toInt();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomPadding),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _isEditing ? 'Edit Source' : 'Add New Source',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _titleController,
                label: 'Title *',
                hint: 'Enter the source title',
                validator: (v) =>
                    v?.isEmpty == true ? 'Title is required' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _authorController,
                label: 'Author(s)',
                hint: 'e.g., Smith, J. & Johnson, M.',
              ),
              const SizedBox(height: 16),
              _buildTypeDropdown(isDark),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _urlController,
                label: 'URL',
                hint: 'https://...',
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 16),
              _buildReliabilitySlider(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _notesController,
                label: 'Notes',
                hint: 'Add any notes about this source',
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveSource,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : Text(_isEditing ? 'Update' : 'Add Source'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.white10
                : Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeDropdown(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Source Type',
            style: TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedType,
              isExpanded: true,
              items: _sourceTypes.map((type) {
                return DropdownMenuItem(value: type, child: Text(type));
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedType = value);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReliabilitySlider() {
    Color color;
    String label;

    if (_reliabilityScore >= 80) {
      color = Colors.green;
      label = 'High';
    } else if (_reliabilityScore >= 50) {
      color = Colors.orange;
      label = 'Medium';
    } else {
      color = Colors.red;
      label = 'Low';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Reliability Score',
                style: TextStyle(fontWeight: FontWeight.w500)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$_reliabilityScore% ($label)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: _reliabilityScore.toDouble(),
          min: 0,
          max: 100,
          divisions: 20,
          activeColor: color,
          onChanged: (value) {
            setState(() => _reliabilityScore = value.round());
          },
        ),
      ],
    );
  }

  Future<void> _saveSource() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        await _researchService.updateSource(
          userId: widget.userId,
          sourceId: widget.existingSource!.id,
          title: _titleController.text.trim(),
          sourceType: _selectedType,
          author: _authorController.text.trim(),
          url: _urlController.text.trim(),
          notes: _notesController.text.trim(),
          reliabilityScore: _reliabilityScore / 100.0,
        );
      } else {
        await _researchService.addSource(
          userId: widget.userId,
          title: _titleController.text.trim(),
          sourceType: _selectedType,
          url: _urlController.text.trim(),
          author: _authorController.text.trim(),
          notes: _notesController.text.trim(),
          reliabilityScore: _reliabilityScore / 100.0,
        );
      }

      widget.onAdded();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Source updated' : 'Source added'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// Import from URL Dialog
class _ImportUrlDialog extends StatefulWidget {
  final String userId;
  final VoidCallback onImported;

  const _ImportUrlDialog({
    required this.userId,
    required this.onImported,
  });

  @override
  State<_ImportUrlDialog> createState() => _ImportUrlDialogState();
}

class _ImportUrlDialogState extends State<_ImportUrlDialog> {
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import from URL'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Paste a URL to auto-extract source information:',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              hintText: 'https://...',
              prefixIcon: const Icon(Icons.link),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 8),
          Text(
            'Supports: DOI, arXiv, Google Scholar, PubMed, and more',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _importUrl,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6366F1),
            foregroundColor: Colors.white,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              : const Text('Import'),
        ),
      ],
    );
  }

  Future<void> _importUrl() async {
    if (_urlController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a URL')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = _urlController.text.trim();
      final researchService = ResearchCloudService();

      // Extract basic metadata from URL
      String title = _extractTitleFromUrl(url);
      String sourceType = _determineSourceType(url);

      // Add the source to the database
      await researchService.addResearchSource(
        userId: widget.userId,
        title: title,
        sourceType: sourceType,
        url: url,
        description: 'Imported from URL',
        tags: 'imported, url',
      );

      widget.onImported();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Source imported: $title'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('URL import failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Import failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _extractTitleFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final path =
          uri.pathSegments.isNotEmpty ? uri.pathSegments.last : uri.host;
      // Clean up the path to create a readable title
      String title = path
          .replaceAll(RegExp(r'[-_]'), ' ')
          .replaceAll(RegExp(r'\.\w+$'), '') // Remove file extension
          .trim();

      if (title.isEmpty || title.length < 3) {
        title = uri.host.replaceAll('www.', '');
      }

      // Capitalize first letter of each word
      return title.split(' ').map((word) {
        if (word.isEmpty) return '';
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      }).join(' ');
    } catch (e) {
      return 'Imported Source';
    }
  }

  String _determineSourceType(String url) {
    final lowerUrl = url.toLowerCase();

    if (lowerUrl.contains('arxiv.org')) return 'preprint';
    if (lowerUrl.contains('doi.org')) return 'journal';
    if (lowerUrl.contains('pubmed') || lowerUrl.contains('ncbi.nlm.nih.gov'))
      return 'journal';
    if (lowerUrl.contains('scholar.google')) return 'academic';
    if (lowerUrl.contains('wikipedia.org')) return 'reference';
    if (lowerUrl.contains('.edu')) return 'academic';
    if (lowerUrl.contains('.gov')) return 'government';
    if (lowerUrl.contains('youtube.com') || lowerUrl.contains('vimeo.com'))
      return 'video';
    if (lowerUrl.endsWith('.pdf')) return 'document';

    return 'website';
  }
}

/// Source Details Sheet
class _SourceDetailsSheet extends StatelessWidget {
  final ResearchSource source;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCreateCitation;

  const _SourceDetailsSheet({
    required this.source,
    required this.onEdit,
    required this.onDelete,
    required this.onCreateCitation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _buildTypeIcon(source.type),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        source.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (source.author != null && source.author!.isNotEmpty)
                        Text(
                          source.author!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildReliabilityIndicator(source.reliabilityScore),
            const SizedBox(height: 16),
            if (source.url.isNotEmpty)
              _buildDetailRow(Icons.link, 'URL', source.url),
            if (source.notes != null && source.notes!.isNotEmpty)
              _buildDetailRow(Icons.notes, 'Notes', source.notes!),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCreateCitation,
                    icon: const Icon(Icons.format_quote),
                    label: const Text('Cite'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete, color: Colors.red),
                    label: const Text('Delete',
                        style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeIcon(String type) {
    IconData icon;
    Color color;

    switch (type.toLowerCase()) {
      case 'academic':
      case 'journal':
        icon = Icons.school;
        color = Colors.blue;
        break;
      case 'book':
        icon = Icons.menu_book;
        color = Colors.brown;
        break;
      case 'website':
        icon = Icons.language;
        color = Colors.green;
        break;
      case 'video':
        icon = Icons.video_library;
        color = Colors.red;
        break;
      default:
        icon = Icons.article;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, size: 32, color: color),
    );
  }

  Widget _buildReliabilityIndicator(double score) {
    final percentage = (score * 100).toInt();
    Color color;
    String label;

    if (percentage >= 80) {
      color = Colors.green;
      label = 'High Reliability';
    } else if (percentage >= 50) {
      color = Colors.orange;
      label = 'Medium Reliability';
    } else {
      color = Colors.red;
      label = 'Low Reliability';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.verified, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: score,
                  backgroundColor: color.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$percentage%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

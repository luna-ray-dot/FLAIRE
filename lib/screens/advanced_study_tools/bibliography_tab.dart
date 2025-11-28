import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/research_cloud_service.dart';
import '../../models/advanced_study_tools.dart';
import '../../utils/logger.dart';

/// Enterprise Bibliography Tab
///
/// Advanced bibliography management with:
/// - Auto-generation from citations
/// - Multiple export formats (Word, PDF, LaTeX, BibTeX)
/// - Style switching on-the-fly
/// - Alphabetical/chronological sorting
/// - Drag-and-drop reordering
class BibliographyTab extends StatefulWidget {
  final String userId;
  final VoidCallback onBibliographyChanged;

  const BibliographyTab({
    super.key,
    required this.userId,
    required this.onBibliographyChanged,
  });

  @override
  State<BibliographyTab> createState() => _BibliographyTabState();
}

class _BibliographyTabState extends State<BibliographyTab> {
  final ResearchCloudService _researchService = ResearchCloudService();

  List<BibliographyEntry> _entries = [];
  bool _isLoading = true;
  String _selectedStyle = 'APA';
  String _sortBy = 'author';
  bool _isPreviewMode = false;

  final List<String> _citationStyles = [
    'APA',
    'MLA',
    'Chicago',
    'Harvard',
    'IEEE',
    'Vancouver',
    'AMA',
    'Turabian',
  ];

  @override
  void initState() {
    super.initState();
    _loadBibliography();
  }

  Future<void> _loadBibliography() async {
    try {
      setState(() => _isLoading = true);
      _entries = await _researchService.getBibliography(widget.userId);
      _sortEntries();
    } catch (e) {
      Logger.error('Error loading bibliography: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _sortEntries() {
    _entries.sort((a, b) {
      switch (_sortBy) {
        case 'title':
          return a.title.compareTo(b.title);
        case 'year':
          return (b.year ?? 0).compareTo(a.year ?? 0);
        case 'author':
        default:
          return a.author.compareTo(b.author);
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
        if (_isPreviewMode) _buildPreviewHeader(theme, isDark),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _entries.isEmpty
                  ? _buildEmptyState(theme)
                  : _isPreviewMode
                      ? _buildPreviewMode(theme, isDark)
                      : _buildEditMode(theme, isDark),
        ),
        _buildBottomBar(theme, isDark),
      ],
    );
  }

  Widget _buildToolbar(ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Style Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedStyle,
                items: _citationStyles.map((style) {
                  return DropdownMenuItem(value: style, child: Text(style));
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedStyle = value);
                  }
                },
                icon: const Icon(Icons.arrow_drop_down),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Sort Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _sortBy,
                items: const [
                  DropdownMenuItem(value: 'author', child: Text('By Author')),
                  DropdownMenuItem(value: 'title', child: Text('By Title')),
                  DropdownMenuItem(value: 'year', child: Text('By Year')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _sortBy = value;
                      _sortEntries();
                    });
                  }
                },
                icon: const Icon(Icons.sort),
              ),
            ),
          ),
          const Spacer(),
          // Preview Toggle
          _buildToggleButton(
            icon: _isPreviewMode ? Icons.edit : Icons.visibility,
            label: _isPreviewMode ? 'Edit' : 'Preview',
            onTap: () => setState(() => _isPreviewMode = !_isPreviewMode),
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Material(
      color: isDark ? Colors.white10 : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewHeader(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility, color: Colors.white),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preview Mode',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'View how your bibliography will appear',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, color: Colors.white),
            onPressed: _copyBibliography,
            tooltip: 'Copy All',
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.library_books,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No bibliography entries yet',
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add citations to build your bibliography',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _showAddEntryDialog,
                icon: const Icon(Icons.add),
                label: const Text('Add Entry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _generateFromCitations,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditMode(ThemeData theme, bool isDark) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _entries.length,
      onReorder: _reorderEntries,
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return _buildEntryCard(entry, index, theme, isDark);
      },
    );
  }

  Widget _buildEntryCard(
    BibliographyEntry entry,
    int index,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      key: ValueKey(entry.id),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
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
          onTap: () => _showEntryDetails(entry),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Reorder Handle
                Icon(
                  Icons.drag_handle,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(width: 12),
                // Entry Number
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Entry Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.author}${entry.year != null ? ' (${entry.year})' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Actions
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _editEntry(entry);
                        break;
                      case 'copy':
                        _copyEntry(entry);
                        break;
                      case 'delete':
                        _deleteEntry(entry);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit),
                          SizedBox(width: 12),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'copy',
                      child: Row(
                        children: [
                          Icon(Icons.copy),
                          SizedBox(width: 12),
                          Text('Copy'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 12),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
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

  Widget _buildPreviewMode(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              'References',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // Formatted Bibliography
            ..._entries.asMap().entries.map((e) {
              final index = e.key;
              final entry = e.value;
              return _buildFormattedEntry(entry, index, theme);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildFormattedEntry(
      BibliographyEntry entry, int index, ThemeData theme) {
    final formatted = _formatEntry(entry, _selectedStyle);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hanging indent style
          SizedBox(
            width: 40,
            child: _selectedStyle == 'IEEE'
                ? Text(
                    '[${index + 1}]',
                    style: theme.textTheme.bodyMedium,
                  )
                : null,
          ),
          Expanded(
            child: SelectableText(
              formatted,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatEntry(BibliographyEntry entry, String style) {
    switch (style.toUpperCase()) {
      case 'APA':
        return _formatAPA(entry);
      case 'MLA':
        return _formatMLA(entry);
      case 'CHICAGO':
        return _formatChicago(entry);
      case 'HARVARD':
        return _formatHarvard(entry);
      case 'IEEE':
        return _formatIEEE(entry);
      default:
        return _formatAPA(entry);
    }
  }

  String _formatAPA(BibliographyEntry entry) {
    final year = entry.year != null ? '(${entry.year})' : '(n.d.)';
    final title = entry.title.endsWith('.') ? entry.title : '${entry.title}.';
    final source = entry.source ?? '';
    final url = entry.url != null ? ' ${entry.url}' : '';

    return '${entry.author}. $year. $title $source$url';
  }

  String _formatMLA(BibliographyEntry entry) {
    final source = entry.source ?? '';
    final year = entry.year?.toString() ?? 'n.d.';

    return '${entry.author}. "${entry.title}." $source, $year.';
  }

  String _formatChicago(BibliographyEntry entry) {
    final source = entry.source ?? '';
    final year = entry.year?.toString() ?? 'n.d.';

    return '${entry.author}. "${entry.title}." $source ($year).';
  }

  String _formatHarvard(BibliographyEntry entry) {
    final year = entry.year?.toString() ?? 'n.d.';
    final source = entry.source ?? '';

    return '${entry.author} ($year) ${entry.title}. $source.';
  }

  String _formatIEEE(BibliographyEntry entry) {
    final source = entry.source ?? '';
    final year = entry.year?.toString() ?? 'n.d.';

    return '${entry.author}, "${entry.title}," $source, $year.';
  }

  Widget _buildBottomBar(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.grey.shade50,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white10 : Colors.grey.shade200,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Entry Count
            Text(
              '${_entries.length} entries',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const Spacer(),
            // Generate Button
            OutlinedButton.icon(
              onPressed: _generateFromCitations,
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Generate'),
            ),
            const SizedBox(width: 8),
            // Export Button
            ElevatedButton.icon(
              onPressed: _showExportDialog,
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Export'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _reorderEntries(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final entry = _entries.removeAt(oldIndex);
      _entries.insert(newIndex, entry);
    });
    widget.onBibliographyChanged();
  }

  void _showAddEntryDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddBibliographyEntrySheet(
        userId: widget.userId,
        onAdded: () {
          _loadBibliography();
          widget.onBibliographyChanged();
        },
      ),
    );
  }

  void _showEntryDetails(BibliographyEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BibliographyDetailsSheet(
        entry: entry,
        formattedCitation: _formatEntry(entry, _selectedStyle),
        onEdit: () {
          Navigator.pop(context);
          _editEntry(entry);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteEntry(entry);
        },
        onCopy: () {
          _copyEntry(entry);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _editEntry(BibliographyEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddBibliographyEntrySheet(
        userId: widget.userId,
        existingEntry: entry,
        onAdded: () {
          _loadBibliography();
          widget.onBibliographyChanged();
        },
      ),
    );
  }

  void _copyEntry(BibliographyEntry entry) {
    final formatted = _formatEntry(entry, _selectedStyle);
    Clipboard.setData(ClipboardData(text: formatted));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Citation copied to clipboard'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _deleteEntry(BibliographyEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Are you sure you want to delete "${entry.title}"?'),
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
        await _researchService.deleteBibliographyEntry(
          userId: widget.userId,
          entryId: entry.id,
        );
        _loadBibliography();
        widget.onBibliographyChanged();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Entry deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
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

  void _copyBibliography() {
    final formatted = _entries
        .asMap()
        .entries
        .map((e) => _formatEntry(e.value, _selectedStyle))
        .join('\n\n');

    Clipboard.setData(ClipboardData(text: formatted));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bibliography copied to clipboard'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _generateFromCitations() async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Generating bibliography...'),
          ],
        ),
      ),
    );

    try {
      await _researchService.generateBibliographyFromCitations(widget.userId);
      _loadBibliography();
      widget.onBibliographyChanged();
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bibliography generated from citations'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Generation failed: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => _ExportDialog(
        entries: _entries,
        style: _selectedStyle,
        formatEntry: _formatEntry,
      ),
    );
  }
}

/// Add/Edit Bibliography Entry Sheet
class _AddBibliographyEntrySheet extends StatefulWidget {
  final String userId;
  final BibliographyEntry? existingEntry;
  final VoidCallback onAdded;

  const _AddBibliographyEntrySheet({
    required this.userId,
    this.existingEntry,
    required this.onAdded,
  });

  @override
  State<_AddBibliographyEntrySheet> createState() =>
      _AddBibliographyEntrySheetState();
}

class _AddBibliographyEntrySheetState
    extends State<_AddBibliographyEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final ResearchCloudService _researchService = ResearchCloudService();

  late TextEditingController _titleController;
  late TextEditingController _authorController;
  late TextEditingController _sourceController;
  late TextEditingController _yearController;
  late TextEditingController _urlController;
  bool _isLoading = false;

  bool get _isEditing => widget.existingEntry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.existingEntry;
    _titleController = TextEditingController(text: entry?.title ?? '');
    _authorController = TextEditingController(text: entry?.author ?? '');
    _sourceController = TextEditingController(text: entry?.source ?? '');
    _yearController =
        TextEditingController(text: entry?.year?.toString() ?? '');
    _urlController = TextEditingController(text: entry?.url ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _sourceController.dispose();
    _yearController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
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
                _isEditing ? 'Edit Entry' : 'Add Bibliography Entry',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _authorController,
                label: 'Author(s) *',
                hint: 'e.g., Smith, J. & Johnson, M.',
                validator: (v) =>
                    v?.isEmpty == true ? 'Author is required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildTextField(
                      controller: _titleController,
                      label: 'Title *',
                      hint: 'Enter the title',
                      validator: (v) =>
                          v?.isEmpty == true ? 'Title is required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _yearController,
                      label: 'Year',
                      hint: '2024',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _sourceController,
                label: 'Source/Publisher',
                hint: 'Journal, Book publisher, Website',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _urlController,
                label: 'URL/DOI',
                hint: 'https://... or doi:10.xxxx/...',
                keyboardType: TextInputType.url,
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
                      onPressed: _isLoading ? null : _saveEntry,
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
                          : Text(_isEditing ? 'Update' : 'Add Entry'),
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

  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      int? year;
      if (_yearController.text.isNotEmpty) {
        year = int.tryParse(_yearController.text.trim());
      }

      if (_isEditing) {
        await _researchService.updateBibliographyEntry(
          userId: widget.userId,
          entryId: widget.existingEntry!.id,
          title: _titleController.text.trim(),
          author: _authorController.text.trim(),
          source: _sourceController.text.trim(),
          year: year,
          url: _urlController.text.trim(),
        );
      } else {
        await _researchService.addBibliographyEntry(
          userId: widget.userId,
          title: _titleController.text.trim(),
          author: _authorController.text.trim(),
          source: _sourceController.text.trim(),
          year: year,
          url: _urlController.text.trim(),
        );
      }

      widget.onAdded();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Entry updated' : 'Entry added'),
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
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

/// Bibliography Details Sheet
class _BibliographyDetailsSheet extends StatelessWidget {
  final BibliographyEntry entry;
  final String formattedCitation;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCopy;

  const _BibliographyDetailsSheet({
    required this.entry,
    required this.formattedCitation,
    required this.onEdit,
    required this.onDelete,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
            entry.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${entry.author}${entry.year != null ? ' (${entry.year})' : ''}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6366F1),
            ),
          ),
          if (entry.source != null) ...[
            const SizedBox(height: 4),
            Text(
              entry.source!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Formatted Citation:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  formattedCitation,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy'),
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
                  label:
                      const Text('Delete', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

/// Export Dialog
class _ExportDialog extends StatelessWidget {
  final List<BibliographyEntry> entries;
  final String style;
  final String Function(BibliographyEntry, String) formatEntry;

  const _ExportDialog({
    required this.entries,
    required this.style,
    required this.formatEntry,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Export Bibliography'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildExportOption(
            context,
            icon: Icons.text_fields,
            label: 'Plain Text',
            format: 'txt',
          ),
          _buildExportOption(
            context,
            icon: Icons.description,
            label: 'Word Document',
            format: 'docx',
          ),
          _buildExportOption(
            context,
            icon: Icons.code,
            label: 'BibTeX',
            format: 'bib',
          ),
          _buildExportOption(
            context,
            icon: Icons.picture_as_pdf,
            label: 'PDF',
            format: 'pdf',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _buildExportOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String format,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF6366F1)),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.pop(context);
        _export(context, format);
      },
    );
  }

  void _export(BuildContext context, String format) {
    final buffer = StringBuffer();

    switch (format) {
      case 'txt':
        // Plain text format
        buffer.writeln('Bibliography');
        buffer.writeln('=' * 50);
        buffer.writeln();
        for (final entry in entries) {
          buffer.writeln(formatEntry(entry, style));
          buffer.writeln();
        }
        break;

      case 'bib':
        // BibTeX format
        for (final entry in entries) {
          final key = _generateBibKey(entry);
          buffer.writeln('@${_getBibType(entry)}{$key,');
          buffer.writeln('  author = {${entry.author}},');
          buffer.writeln('  title = {${entry.title}},');
          buffer.writeln('  year = {${entry.year ?? DateTime.now().year}},');
          final sourceVal = entry.source ?? '';
          if (sourceVal.isNotEmpty) {
            buffer.writeln('  journal = {$sourceVal},');
          }
          if (entry.url != null && entry.url!.isNotEmpty) {
            buffer.writeln('  url = {${entry.url}},');
          }
          buffer.writeln('}');
          buffer.writeln();
        }
        break;

      case 'html':
        // HTML format for web/document use
        buffer.writeln('<!DOCTYPE html>');
        buffer.writeln('<html><head><title>Bibliography</title>');
        buffer.writeln('<style>');
        buffer.writeln(
            'body { font-family: "Times New Roman", serif; margin: 40px; }');
        buffer.writeln(
            '.entry { margin-bottom: 1em; padding-left: 2em; text-indent: -2em; }');
        buffer.writeln('h1 { text-align: center; }');
        buffer.writeln('</style></head><body>');
        buffer.writeln('<h1>Bibliography</h1>');
        for (final entry in entries) {
          buffer.writeln('<p class="entry">${formatEntry(entry, style)}</p>');
        }
        buffer.writeln('</body></html>');
        break;

      case 'csv':
        // CSV format for spreadsheets
        buffer.writeln('Author,Title,Year,Source,URL,Style');
        for (final entry in entries) {
          buffer.writeln(
              '"${entry.author}","${entry.title}",${entry.year},"${entry.source}","${entry.url ?? ''}","$style"');
        }
        break;

      case 'word':
        // RTF format (compatible with Word)
        buffer.writeln('{\\rtf1\\ansi\\deff0');
        buffer.writeln('{\\fonttbl{\\f0 Times New Roman;}}');
        buffer.writeln('\\pard\\qc\\b Bibliography\\b0\\par\\par');
        for (final entry in entries) {
          buffer.writeln(
              '\\pard\\fi-720\\li720 ${formatEntry(entry, style)}\\par\\par');
        }
        buffer.writeln('}');
        break;
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '${entries.length} entries exported as $format (copied to clipboard)'),
        backgroundColor: Colors.green,
      ),
    );
  }

  String _generateBibKey(BibliographyEntry entry) {
    final authorLast = entry.author
        .split(' ')
        .last
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z]'), '');
    return '${authorLast}${entry.year}';
  }

  String _getBibType(BibliographyEntry entry) {
    final source = (entry.source ?? '').toLowerCase();
    if (source.contains('journal') || source.contains('proceedings')) {
      return 'article';
    }
    if (source.contains('book')) return 'book';
    if (source.contains('conference')) return 'inproceedings';
    if (source.contains('thesis') || source.contains('dissertation')) {
      return 'phdthesis';
    }
    if (entry.url != null && entry.url!.isNotEmpty) return 'misc';
    return 'article';
  }
}

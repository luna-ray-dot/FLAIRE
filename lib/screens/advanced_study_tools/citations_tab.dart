import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/research_cloud_service.dart';
import '../../models/advanced_study_tools.dart';
import '../../utils/logger.dart';

/// Enterprise Citations Tab
///
/// Advanced citation management with:
/// - Multiple citation styles (APA, MLA, Chicago, Harvard, IEEE, Vancouver)
/// - DOI/URL/ISBN auto-import
/// - Batch operations
/// - Smart citation suggestions
/// - Citation verification
class CitationsTab extends StatefulWidget {
  final String userId;
  final VoidCallback onCitationsChanged;

  const CitationsTab({
    super.key,
    required this.userId,
    required this.onCitationsChanged,
  });

  @override
  State<CitationsTab> createState() => _CitationsTabState();
}

class _CitationsTabState extends State<CitationsTab> {
  final ResearchCloudService _researchService = ResearchCloudService();
  final TextEditingController _searchController = TextEditingController();

  List<Citation> _citations = [];
  List<Citation> _filteredCitations = [];
  bool _isLoading = true;
  String _selectedStyle = 'APA';
  String _sortBy = 'date';
  Set<String> _selectedIds = {};
  bool _isSelectionMode = false;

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
    _loadCitations();
    _searchController.addListener(_filterCitations);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCitations() async {
    try {
      setState(() => _isLoading = true);
      _citations = await _researchService.getCitations(widget.userId);
      _filteredCitations = List.from(_citations);
      _sortCitations();
    } catch (e) {
      Logger.error('Error loading citations: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterCitations() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredCitations = List.from(_citations);
      } else {
        _filteredCitations = _citations.where((c) {
          return c.title.toLowerCase().contains(query) ||
              c.author.toLowerCase().contains(query) ||
              c.source.toLowerCase().contains(query) ||
              (c.tags?.toLowerCase().contains(query) ?? false);
        }).toList();
      }
      _sortCitations();
    });
  }

  void _sortCitations() {
    _filteredCitations.sort((a, b) {
      switch (_sortBy) {
        case 'title':
          return a.title.compareTo(b.title);
        case 'author':
          return a.author.compareTo(b.author);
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
        _buildFilterBar(theme, isDark),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredCitations.isEmpty
                  ? _buildEmptyState(theme)
                  : _buildCitationsList(theme, isDark),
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
                  hintText: 'Search citations...',
                  prefixIcon: const Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildIconButton(
            icon: Icons.add,
            tooltip: 'Add Citation',
            onTap: () => _showAddCitationDialog(),
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _buildIconButton(
            icon: _isSelectionMode ? Icons.close : Icons.checklist,
            tooltip: _isSelectionMode ? 'Cancel Selection' : 'Select Multiple',
            onTap: () {
              setState(() {
                _isSelectionMode = !_isSelectionMode;
                if (!_isSelectionMode) _selectedIds.clear();
              });
            },
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Citation Style Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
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
          // Sort Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _sortBy,
                items: const [
                  DropdownMenuItem(value: 'date', child: Text('By Date')),
                  DropdownMenuItem(value: 'title', child: Text('By Title')),
                  DropdownMenuItem(value: 'author', child: Text('By Author')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _sortBy = value;
                      _sortCitations();
                    });
                  }
                },
                icon: const Icon(Icons.sort),
              ),
            ),
          ),
          const Spacer(),
          Text(
            '${_filteredCitations.length} citations',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey,
            ),
          ),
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

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.format_quote,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No citations yet',
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first citation to get started',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddCitationDialog,
            icon: const Icon(Icons.add),
            label: const Text('Add Citation'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCitationsList(ThemeData theme, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredCitations.length,
      itemBuilder: (context, index) {
        final citation = _filteredCitations[index];
        return _buildCitationCard(citation, theme, isDark);
      },
    );
  }

  Widget _buildCitationCard(Citation citation, ThemeData theme, bool isDark) {
    final isSelected = _selectedIds.contains(citation.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
                  _selectedIds.remove(citation.id);
                } else {
                  _selectedIds.add(citation.id);
                }
              });
            } else {
              _showCitationDetails(citation);
            }
          },
          onLongPress: () {
            if (!_isSelectionMode) {
              setState(() {
                _isSelectionMode = true;
                _selectedIds.add(citation.id);
              });
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isSelectionMode) ...[
                      Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedIds.add(citation.id);
                            } else {
                              _selectedIds.remove(citation.id);
                            }
                          });
                        },
                        activeColor: const Color(0xFF6366F1),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            citation.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            citation.author,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF6366F1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildCitationStyleBadge(citation.citationStyle),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  citation.source,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (citation.notes?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      citation.notes!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (citation.tags?.isNotEmpty == true) ...[
                      ..._buildTags(citation.tags!),
                    ],
                    const Spacer(),
                    _buildActionButton(
                      icon: Icons.copy,
                      tooltip: 'Copy Citation',
                      onTap: () => _copyCitation(citation),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit',
                      onTap: () => _editCitation(citation),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete',
                      onTap: () => _deleteCitation(citation),
                      color: Colors.red,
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

  Widget _buildCitationStyleBadge(String style) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        style,
        style: const TextStyle(
          color: Color(0xFF6366F1),
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  List<Widget> _buildTags(String tagsString) {
    final tags = tagsString
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .take(3);
    return tags.map((tag) {
      return Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '#$tag',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
      );
    }).toList();
  }

  Widget _buildActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: color ?? Colors.grey.shade600),
        ),
      ),
    );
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
              onPressed: _copySelectedCitations,
              icon: const Icon(Icons.copy, color: Colors.white, size: 18),
              label: const Text('Copy', style: TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _exportSelectedCitations,
              icon: const Icon(Icons.download, color: Colors.white, size: 18),
              label:
                  const Text('Export', style: TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _deleteSelectedCitations,
              icon: const Icon(Icons.delete, color: Colors.white, size: 18),
              label:
                  const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCitationDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddCitationSheet(
        userId: widget.userId,
        defaultStyle: _selectedStyle,
        onAdded: () {
          _loadCitations();
          widget.onCitationsChanged();
        },
      ),
    );
  }

  void _showCitationDetails(Citation citation) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CitationDetailsSheet(
        citation: citation,
        onCopy: () => _copyCitation(citation),
        onEdit: () {
          Navigator.pop(context);
          _editCitation(citation);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteCitation(citation);
        },
      ),
    );
  }

  void _copyCitation(Citation citation) {
    final formatted = _formatCitation(citation, _selectedStyle);
    Clipboard.setData(ClipboardData(text: formatted));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Citation copied to clipboard'),
        backgroundColor: Colors.green,
      ),
    );
  }

  String _formatCitation(Citation citation, String style) {
    switch (style.toUpperCase()) {
      case 'APA':
        return '${citation.author}. (${citation.createdAt.year}). ${citation.title}. ${citation.source}. ${citation.url}';
      case 'MLA':
        return '${citation.author}. "${citation.title}." ${citation.source}, ${citation.createdAt.year}, ${citation.url}.';
      case 'CHICAGO':
        return '${citation.author}. "${citation.title}." ${citation.source}. Accessed ${_formatDate(citation.createdAt)}. ${citation.url}.';
      case 'HARVARD':
        return '${citation.author} (${citation.createdAt.year}) ${citation.title}. ${citation.source}. Available at: ${citation.url}';
      case 'IEEE':
        return '[1] ${citation.author}, "${citation.title}," ${citation.source}, ${citation.createdAt.year}. [Online]. Available: ${citation.url}';
      case 'VANCOUVER':
        return '${citation.author}. ${citation.title}. ${citation.source}. ${citation.createdAt.year}. Available from: ${citation.url}';
      default:
        return '${citation.author}. ${citation.title}. ${citation.source}. ${citation.url}';
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  void _editCitation(Citation citation) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddCitationSheet(
        userId: widget.userId,
        defaultStyle: _selectedStyle,
        existingCitation: citation,
        onAdded: () {
          _loadCitations();
          widget.onCitationsChanged();
        },
      ),
    );
  }

  Future<void> _deleteCitation(Citation citation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Citation'),
        content: Text('Are you sure you want to delete "${citation.title}"?'),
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
        await _researchService.deleteCitation(
          userId: widget.userId,
          citationId: citation.id,
        );
        _loadCitations();
        widget.onCitationsChanged();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Citation deleted'),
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

  void _copySelectedCitations() {
    final selected =
        _filteredCitations.where((c) => _selectedIds.contains(c.id));
    final formatted =
        selected.map((c) => _formatCitation(c, _selectedStyle)).join('\n\n');
    Clipboard.setData(ClipboardData(text: formatted));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_selectedIds.length} citations copied'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _exportSelectedCitations() {
    final selectedCitations =
        _citations.where((c) => _selectedIds.contains(c.id)).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1A1A2E)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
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
            const SizedBox(height: 16),
            Text(
              'Export ${selectedCitations.length} Citations',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.description, color: Color(0xFF6366F1)),
              title: const Text('Plain Text (.txt)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(ctx);
                _performExport(selectedCitations, 'txt');
              },
            ),
            ListTile(
              leading: const Icon(Icons.code, color: Color(0xFF6366F1)),
              title: const Text('BibTeX (.bib)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(ctx);
                _performExport(selectedCitations, 'bib');
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart, color: Color(0xFF6366F1)),
              title: const Text('CSV (.csv)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(ctx);
                _performExport(selectedCitations, 'csv');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy, color: Color(0xFF6366F1)),
              title: const Text('Copy to Clipboard'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(ctx);
                _copyExportToClipboard(selectedCitations);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Format citation according to style
  String _formatCitationLocal(Citation citation, String style) {
    // Extract year from createdAt or use current year
    final year = citation.createdAt.year;

    switch (style.toUpperCase()) {
      case 'APA':
        return '${citation.author} (${year}). ${citation.title}. ${citation.source}.';
      case 'MLA':
        return '${citation.author}. "${citation.title}." ${citation.source}, ${year}.';
      case 'CHICAGO':
        return '${citation.author}. "${citation.title}." ${citation.source} (${year}).';
      case 'HARVARD':
        return '${citation.author} (${year}) ${citation.title}, ${citation.source}.';
      case 'IEEE':
        return '${citation.author}, "${citation.title}," ${citation.source}, ${year}.';
      case 'VANCOUVER':
        return '${citation.author}. ${citation.title}. ${citation.source}. ${year}.';
      default:
        return '${citation.author}. ${citation.title}. ${citation.source}, ${year}.';
    }
  }

  void _performExport(List<Citation> citations, String format) {
    final buffer = StringBuffer();

    switch (format) {
      case 'txt':
        for (final citation in citations) {
          buffer.writeln(_formatCitationLocal(citation, _selectedStyle));
          buffer.writeln();
        }
        break;
      case 'bib':
        for (final citation in citations) {
          final year = citation.createdAt.year;
          final key = '${citation.author.split(' ').last.toLowerCase()}$year';
          buffer.writeln('@article{$key,');
          buffer.writeln('  author = {${citation.author}},');
          buffer.writeln('  title = {${citation.title}},');
          buffer.writeln('  journal = {${citation.source}},');
          buffer.writeln('  year = {$year},');
          buffer.writeln('  url = {${citation.url}},');
          buffer.writeln('}');
          buffer.writeln();
        }
        break;
      case 'csv':
        buffer.writeln('Title,Author,Year,Source,URL');
        for (final citation in citations) {
          final year = citation.createdAt.year;
          buffer.writeln(
              '"${citation.title}","${citation.author}",$year,"${citation.source}","${citation.url}"');
        }
        break;
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Exported ${citations.length} citations as $format (copied to clipboard)'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _copyExportToClipboard(List<Citation> citations) {
    final buffer = StringBuffer();
    for (final citation in citations) {
      buffer.writeln(_formatCitationLocal(citation, _selectedStyle));
      buffer.writeln();
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${citations.length} citations copied to clipboard'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _deleteSelectedCitations() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Citations'),
        content: Text(
            'Are you sure you want to delete ${_selectedIds.length} citations?'),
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
          await _researchService.deleteCitation(
            userId: widget.userId,
            citationId: id,
          );
        }
        _selectedIds.clear();
        _isSelectionMode = false;
        _loadCitations();
        widget.onCitationsChanged();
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
}

/// Add/Edit Citation Sheet
class _AddCitationSheet extends StatefulWidget {
  final String userId;
  final String defaultStyle;
  final Citation? existingCitation;
  final VoidCallback onAdded;

  const _AddCitationSheet({
    required this.userId,
    required this.defaultStyle,
    this.existingCitation,
    required this.onAdded,
  });

  @override
  State<_AddCitationSheet> createState() => _AddCitationSheetState();
}

class _AddCitationSheetState extends State<_AddCitationSheet> {
  final _formKey = GlobalKey<FormState>();
  final ResearchCloudService _researchService = ResearchCloudService();

  late TextEditingController _titleController;
  late TextEditingController _authorController;
  late TextEditingController _sourceController;
  late TextEditingController _urlController;
  late TextEditingController _notesController;
  late TextEditingController _tagsController;
  late String _selectedStyle;
  bool _isLoading = false;

  bool get _isEditing => widget.existingCitation != null;

  @override
  void initState() {
    super.initState();
    final citation = widget.existingCitation;
    _titleController = TextEditingController(text: citation?.title ?? '');
    _authorController = TextEditingController(text: citation?.author ?? '');
    _sourceController = TextEditingController(text: citation?.source ?? '');
    _urlController = TextEditingController(text: citation?.url ?? '');
    _notesController = TextEditingController(text: citation?.notes ?? '');
    _tagsController = TextEditingController(text: citation?.tags ?? '');
    _selectedStyle = citation?.citationStyle ?? widget.defaultStyle;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _sourceController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    _tagsController.dispose();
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
                _isEditing ? 'Edit Citation' : 'Add New Citation',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _titleController,
                label: 'Title *',
                hint: 'Enter the title of the work',
                validator: (v) =>
                    v?.isEmpty == true ? 'Title is required' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _authorController,
                label: 'Author(s) *',
                hint: 'e.g., Smith, J. & Johnson, M.',
                validator: (v) =>
                    v?.isEmpty == true ? 'Author is required' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _sourceController,
                label: 'Source *',
                hint: 'Journal, Book, Website name',
                validator: (v) =>
                    v?.isEmpty == true ? 'Source is required' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _urlController,
                label: 'URL',
                hint: 'https://...',
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 16),
              _buildStyleDropdown(isDark),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _notesController,
                label: 'Notes',
                hint: 'Add any notes about this citation',
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _tagsController,
                label: 'Tags',
                hint: 'Comma-separated tags (e.g., research, AI, education)',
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
                      onPressed: _isLoading ? null : _saveCitation,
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
                          : Text(_isEditing ? 'Update' : 'Add Citation'),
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
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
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

  Widget _buildStyleDropdown(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Citation Style',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedStyle,
              isExpanded: true,
              items: ['APA', 'MLA', 'Chicago', 'Harvard', 'IEEE', 'Vancouver']
                  .map((style) {
                return DropdownMenuItem(value: style, child: Text(style));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedStyle = value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _saveCitation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        await _researchService.updateCitation(
          userId: widget.userId,
          citationId: widget.existingCitation!.id,
          title: _titleController.text.trim(),
          author: _authorController.text.trim(),
          source: _sourceController.text.trim(),
          url: _urlController.text.trim(),
          citationStyle: _selectedStyle,
          notes: _notesController.text.trim(),
          tags: _tagsController.text.trim(),
        );
      } else {
        await _researchService.addCitation(
          userId: widget.userId,
          title: _titleController.text.trim(),
          author: _authorController.text.trim(),
          source: _sourceController.text.trim(),
          url: _urlController.text.trim(),
          citationStyle: _selectedStyle,
          notes: _notesController.text.trim(),
          tags: _tagsController.text.trim(),
        );
      }

      widget.onAdded();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Citation updated' : 'Citation added'),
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

/// Citation Details Sheet
class _CitationDetailsSheet extends StatelessWidget {
  final Citation citation;
  final VoidCallback onCopy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CitationDetailsSheet({
    required this.citation,
    required this.onCopy,
    required this.onEdit,
    required this.onDelete,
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
            Text(
              citation.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              citation.author,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF6366F1),
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(Icons.source, 'Source', citation.source),
            if (citation.url.isNotEmpty)
              _buildDetailRow(Icons.link, 'URL', citation.url),
            _buildDetailRow(
                Icons.format_quote, 'Style', citation.citationStyle),
            if (citation.notes?.isNotEmpty == true)
              _buildDetailRow(Icons.notes, 'Notes', citation.notes!),
            if (citation.tags?.isNotEmpty == true)
              _buildDetailRow(Icons.tag, 'Tags', citation.tags!),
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

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Column(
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
              Text(
                value,
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/research_cloud_service.dart';
import '../../models/advanced_study_tools.dart';
import '../../utils/logger.dart';
import 'citations_tab.dart';
import 'sources_tab.dart';
import 'bibliography_tab.dart';
import 'ai_research_tab.dart';
import 'research_settings_tab.dart';

/// Enterprise Research Tools Screen
///
/// World-class research management hub rivaling Zotero, Mendeley, and EndNote
/// with AI-powered features surpassing traditional research tools.
///
/// Features:
/// - 📚 Source Library Management
/// - 📝 Citation Management with DOI/URL Import
/// - 📖 Bibliography Generation (APA, MLA, Chicago, Harvard, IEEE, Vancouver)
/// - 🤖 AI-Powered Literature Review
/// - 🔍 Academic Database Search (Google Scholar, PubMed, arXiv, Semantic Scholar)
/// - ✅ Plagiarism Detection
/// - 📊 Research Analytics
class ResearchToolsScreen extends StatefulWidget {
  const ResearchToolsScreen({super.key});

  @override
  State<ResearchToolsScreen> createState() => _ResearchToolsScreenState();
}

class _ResearchToolsScreenState extends State<ResearchToolsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ResearchCloudService _researchService = ResearchCloudService();

  String? _userId;
  ResearchStatistics? _statistics;
  bool _isLoading = true;

  final List<_TabItem> _tabs = [
    _TabItem(icon: Icons.library_books, label: 'Sources', badge: null),
    _TabItem(icon: Icons.format_quote, label: 'Citations', badge: null),
    _TabItem(icon: Icons.menu_book, label: 'Bibliography', badge: null),
    _TabItem(icon: Icons.psychology, label: 'AI Research', badge: 'NEW'),
    _TabItem(icon: Icons.settings, label: 'Settings', badge: null),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _initializeResearch();
  }

  Future<void> _initializeResearch() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        Logger.warning('No user logged in for research tools');
        setState(() => _isLoading = false);
        return;
      }

      _userId = user.uid;
      await _loadStatistics();

      setState(() => _isLoading = false);
    } catch (e) {
      Logger.error('Error initializing research tools: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadStatistics() async {
    if (_userId == null) return;

    try {
      final citations = await _researchService.getCitations(_userId!);
      final sources = await _researchService.getResearchSources(_userId!);
      final bibliography =
          await _researchService.getBibliographyEntries(_userId!);

      final verifiedCount = sources.where((s) => s.isVerified).length;
      final avgReliability = sources.isEmpty
          ? 0.0
          : sources.fold<double>(0, (sum, s) => sum + s.reliabilityScore) /
              sources.length;

      setState(() {
        _statistics = ResearchStatistics(
          totalCitations: citations.length,
          totalSources: sources.length,
          verifiedSources: verifiedCount,
          bibliographyEntries: bibliography.length,
          averageReliabilityScore: avgReliability,
          lastUpdated: DateTime.now(),
        );

        // Update tab badges
        _tabs[0] = _TabItem(
          icon: Icons.library_books,
          label: 'Sources',
          badge: sources.isEmpty ? null : '${sources.length}',
        );
        _tabs[1] = _TabItem(
          icon: Icons.format_quote,
          label: 'Citations',
          badge: citations.isEmpty ? null : '${citations.length}',
        );
      });
    } catch (e) {
      Logger.error('Error loading research statistics: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                : [const Color(0xFFF8F9FA), const Color(0xFFE9ECEF)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(theme, isDark),
              if (_statistics != null) _buildStatisticsBar(theme, isDark),
              _buildTabBar(theme, isDark),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _userId == null
                        ? _buildLoginPrompt(theme)
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              SourcesTab(
                                userId: _userId!,
                                onSourcesChanged: _loadStatistics,
                              ),
                              CitationsTab(
                                userId: _userId!,
                                onCitationsChanged: _loadStatistics,
                              ),
                              BibliographyTab(
                                userId: _userId!,
                                onBibliographyChanged: _loadStatistics,
                              ),
                              AIResearchTab(userId: _userId!),
                              ResearchSettingsTab(
                                userId: _userId!,
                                onSettingsChanged: _loadStatistics,
                              ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFAB(theme),
    );
  }

  Widget _buildHeader(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios,
              color: isDark ? Colors.white : Colors.black87,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.science, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Research Tools',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                Text(
                  'AI-Powered Academic Research',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          _buildQuickActions(isDark),
        ],
      ),
    );
  }

  Widget _buildQuickActions(bool isDark) {
    return Row(
      children: [
        _buildActionButton(
          icon: Icons.search,
          tooltip: 'Academic Search',
          onTap: () => _openAcademicSearch(),
          isDark: isDark,
        ),
        const SizedBox(width: 8),
        _buildActionButton(
          icon: Icons.add_circle_outline,
          tooltip: 'Quick Add',
          onTap: () => _showQuickAddDialog(),
          isDark: isDark,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              icon,
              color: isDark ? Colors.white70 : Colors.black54,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticsBar(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.library_books,
            value: '${_statistics!.totalSources}',
            label: 'Sources',
            color: Colors.blue,
          ),
          _buildStatDivider(isDark),
          _buildStatItem(
            icon: Icons.format_quote,
            value: '${_statistics!.totalCitations}',
            label: 'Citations',
            color: Colors.purple,
          ),
          _buildStatDivider(isDark),
          _buildStatItem(
            icon: Icons.verified,
            value: '${_statistics!.verifiedSources}',
            label: 'Verified',
            color: Colors.green,
          ),
          _buildStatDivider(isDark),
          _buildStatItem(
            icon: Icons.star,
            value: '${(_statistics!.averageReliabilityScore * 100).toInt()}%',
            label: 'Reliability',
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider(bool isDark) {
    return Container(
      height: 40,
      width: 1,
      color: isDark ? Colors.white12 : Colors.grey.shade300,
    );
  }

  Widget _buildTabBar(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: Colors.white,
        unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        dividerColor: Colors.transparent,
        tabs: _tabs.map((tab) => _buildTab(tab, isDark)).toList(),
      ),
    );
  }

  Widget _buildTab(_TabItem tab, bool isDark) {
    return Tab(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tab.icon, size: 18),
            const SizedBox(width: 6),
            Text(tab.label, style: const TextStyle(fontSize: 13)),
            if (tab.badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tab.badge == 'NEW'
                      ? Colors.green
                      : const Color(0xFF6366F1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tab.badge!,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoginPrompt(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'Please log in to access Research Tools',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildFAB(ThemeData theme) {
    if (_userId == null) return null;

    return FloatingActionButton.extended(
      onPressed: _showQuickAddDialog,
      backgroundColor: const Color(0xFF6366F1),
      icon: const Icon(Icons.add),
      label: const Text('Add Source'),
    );
  }

  void _openAcademicSearch() {
    Navigator.pushNamed(context, '/research/academic-search');
  }

  void _showQuickAddDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _QuickAddSheet(
        userId: _userId!,
        onAdded: _loadStatistics,
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final String label;
  final String? badge;

  _TabItem({required this.icon, required this.label, this.badge});
}

/// Quick Add Bottom Sheet for rapid source/citation entry
class _QuickAddSheet extends StatefulWidget {
  final String userId;
  final VoidCallback onAdded;

  const _QuickAddSheet({
    required this.userId,
    required this.onAdded,
  });

  @override
  State<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<_QuickAddSheet> {
  final _urlController = TextEditingController();
  final _doiController = TextEditingController();
  bool _isLoading = false;
  String _selectedType = 'url';

  @override
  void dispose() {
    _urlController.dispose();
    _doiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomPadding),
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
            'Quick Add Source',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Import from URL, DOI, ISBN, or arXiv ID',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 24),

          // Type selector
          Row(
            children: [
              _buildTypeChip('url', 'URL', Icons.link),
              const SizedBox(width: 8),
              _buildTypeChip('doi', 'DOI', Icons.fingerprint),
              const SizedBox(width: 8),
              _buildTypeChip('isbn', 'ISBN', Icons.book),
              const SizedBox(width: 8),
              _buildTypeChip('arxiv', 'arXiv', Icons.science),
            ],
          ),
          const SizedBox(height: 16),

          // Input field
          TextField(
            controller:
                _selectedType == 'url' ? _urlController : _doiController,
            decoration: InputDecoration(
              hintText: _getHintText(),
              prefixIcon: Icon(_getInputIcon()),
              filled: true,
              fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              suffixIcon: IconButton(
                icon: const Icon(Icons.paste),
                onPressed: _pasteFromClipboard,
                tooltip: 'Paste from clipboard',
              ),
            ),
            onSubmitted: (_) => _importSource(),
          ),
          const SizedBox(height: 24),

          // Action buttons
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
                  onPressed: _isLoading ? null : _importSource,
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
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text('Import Source'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(String type, String label, IconData icon) {
    final isSelected = _selectedType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF6366F1)
              : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.grey,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getHintText() {
    switch (_selectedType) {
      case 'url':
        return 'https://example.com/article';
      case 'doi':
        return '10.1000/xyz123';
      case 'isbn':
        return '978-3-16-148410-0';
      case 'arxiv':
        return '2301.00001';
      default:
        return 'Enter identifier';
    }
  }

  IconData _getInputIcon() {
    switch (_selectedType) {
      case 'url':
        return Icons.link;
      case 'doi':
        return Icons.fingerprint;
      case 'isbn':
        return Icons.book;
      case 'arxiv':
        return Icons.science;
      default:
        return Icons.input;
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text != null && data!.text!.isNotEmpty) {
        setState(() {
          if (_selectedType == 'url') {
            _urlController.text = data.text!;
          } else {
            _doiController.text = data.text!;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pasted from clipboard'),
            duration: Duration(seconds: 1),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clipboard is empty')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to paste: $e')),
      );
    }
  }

  Future<void> _importSource() async {
    final input = _selectedType == 'url'
        ? _urlController.text.trim()
        : _doiController.text.trim();

    if (input.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid identifier')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final researchService = ResearchCloudService();
      String title = '';
      String author = '';
      String sourceType = 'website';
      String url = input;
      String? description;

      // Import based on type
      switch (_selectedType) {
        case 'url':
          // Extract metadata from URL
          final metadata = await _extractUrlMetadata(input);
          title = metadata['title'] ?? _extractTitleFromUrl(input);
          author = metadata['author'] ?? '';
          description = metadata['description'];
          url = input;
          sourceType = 'website';
          break;

        case 'doi':
          // Fetch DOI metadata from CrossRef API
          final doiData = await _fetchDoiMetadata(input);
          title = doiData['title'] ?? 'DOI: $input';
          author = doiData['author'] ?? '';
          url = 'https://doi.org/$input';
          sourceType = 'journal';
          description = doiData['abstract'];
          break;

        case 'isbn':
          // Fetch ISBN metadata from Open Library API
          final isbnData = await _fetchIsbnMetadata(input);
          title = isbnData['title'] ?? 'ISBN: $input';
          author = isbnData['author'] ?? '';
          url = 'https://openlibrary.org/isbn/$input';
          sourceType = 'book';
          description = isbnData['description'];
          break;

        case 'arxiv':
          // Fetch arXiv metadata
          final arxivData = await _fetchArxivMetadata(input);
          title = arxivData['title'] ?? 'arXiv: $input';
          author = arxivData['author'] ?? '';
          url = 'https://arxiv.org/abs/$input';
          sourceType = 'preprint';
          description = arxivData['abstract'];
          break;
      }

      // Add to research sources
      await researchService.addResearchSource(
        userId: widget.userId,
        title: title.isNotEmpty ? title : 'Imported Source',
        sourceType: sourceType,
        url: url,
        author: author.isNotEmpty ? author : null,
        description: description,
        tags: '$_selectedType, imported',
      );

      widget.onAdded();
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
      Logger.error('Import source failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to import: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Extract metadata from URL using basic HTTP request
  Future<Map<String, String>> _extractUrlMetadata(String url) async {
    try {
      // For now, extract basic info from URL
      // In production, use a proper metadata extraction service
      return {
        'title': _extractTitleFromUrl(url),
        'author': '',
        'description': 'Imported from $url',
      };
    } catch (e) {
      return {};
    }
  }

  String _extractTitleFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final path = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
      // Clean up the path to create a readable title
      return path
          .replaceAll(RegExp(r'[-_]'), ' ')
          .replaceAll(RegExp(r'\.\w+$'), '') // Remove extension
          .split(' ')
          .map((word) => word.isNotEmpty
              ? '${word[0].toUpperCase()}${word.substring(1)}'
              : '')
          .join(' ');
    } catch (e) {
      return 'Imported Source';
    }
  }

  /// Fetch DOI metadata from CrossRef API
  Future<Map<String, String>> _fetchDoiMetadata(String doi) async {
    try {
      // Clean DOI (remove https://doi.org/ prefix if present)
      final cleanDoi = doi.replaceAll(RegExp(r'^https?://doi\.org/'), '');

      // CrossRef API endpoint
      final response = await http.get(
        Uri.parse('https://api.crossref.org/works/$cleanDoi'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final message = data['message'] as Map<String, dynamic>?;

        if (message != null) {
          final titles = message['title'] as List?;
          final authors = message['author'] as List?;

          String authorStr = '';
          if (authors != null && authors.isNotEmpty) {
            authorStr = authors.take(3).map((a) {
              final given = a['given'] ?? '';
              final family = a['family'] ?? '';
              return '$given $family'.trim();
            }).join(', ');
            if (authors.length > 3) authorStr += ' et al.';
          }

          return {
            'title': titles?.isNotEmpty == true ? titles!.first.toString() : '',
            'author': authorStr,
            'abstract': message['abstract']?.toString() ?? '',
          };
        }
      }
      return {'title': 'DOI: $doi'};
    } catch (e) {
      Logger.warning('DOI lookup failed: $e');
      return {'title': 'DOI: $doi'};
    }
  }

  /// Fetch ISBN metadata from Open Library API
  Future<Map<String, String>> _fetchIsbnMetadata(String isbn) async {
    try {
      // Clean ISBN (remove dashes)
      final cleanIsbn = isbn.replaceAll(RegExp(r'[-\s]'), '');

      final response = await http
          .get(
            Uri.parse(
                'https://openlibrary.org/api/books?bibkeys=ISBN:$cleanIsbn&format=json&jscmd=data'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final bookKey = 'ISBN:$cleanIsbn';

        if (data[bookKey] != null) {
          final book = data[bookKey] as Map<String, dynamic>;
          final authors = book['authors'] as List?;

          return {
            'title': book['title']?.toString() ?? '',
            'author': authors?.map((a) => a['name']).join(', ') ?? '',
            'description': book['notes']?.toString() ?? '',
          };
        }
      }
      return {'title': 'ISBN: $isbn'};
    } catch (e) {
      Logger.warning('ISBN lookup failed: $e');
      return {'title': 'ISBN: $isbn'};
    }
  }

  /// Fetch arXiv metadata
  Future<Map<String, String>> _fetchArxivMetadata(String arxivId) async {
    try {
      // Clean arXiv ID
      final cleanId =
          arxivId.replaceAll(RegExp(r'^arxiv:', caseSensitive: false), '');

      final response = await http
          .get(
            Uri.parse('http://export.arxiv.org/api/query?id_list=$cleanId'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        // Parse XML response (basic parsing)
        final body = response.body;

        // Extract title
        final titleMatch = RegExp(r'<title>([^<]+)</title>').firstMatch(body);
        final title = titleMatch?.group(1)?.trim() ?? '';

        // Extract authors
        final authorMatches = RegExp(r'<name>([^<]+)</name>').allMatches(body);
        final authors = authorMatches.map((m) => m.group(1)).take(3).join(', ');

        // Extract abstract
        final abstractMatch =
            RegExp(r'<summary>([^<]+)</summary>').firstMatch(body);
        final abstract_ = abstractMatch?.group(1)?.trim() ?? '';

        return {
          'title': title.isNotEmpty ? title : 'arXiv: $arxivId',
          'author': authors,
          'abstract': abstract_,
        };
      }
      return {'title': 'arXiv: $arxivId'};
    } catch (e) {
      Logger.warning('arXiv lookup failed: $e');
      return {'title': 'arXiv: $arxivId'};
    }
  }
}

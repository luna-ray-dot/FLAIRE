// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/global_search_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final GlobalSearchProvider _searchProvider = GlobalSearchProvider();
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query != _currentQuery) {
      _currentQuery = query;
      if (query.isNotEmpty) {
        _performSearch(query);
      }
    }
  }

  Future<void> _performSearch(String query) async {
    try {
      await _searchProvider.search(query);
    } catch (e) {
      Logger.error('Error performing search: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Search',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilters,
            tooltip: 'Filters',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search across all content...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _searchProvider.clearResults();
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                  autofocus: true,
                ),
              ),

              // Search Tabs
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: const [
                  Tab(icon: Icon(Icons.all_inclusive), text: 'All'),
                  Tab(icon: Icon(Icons.school), text: 'Study'),
                  Tab(icon: Icon(Icons.description), text: 'Documents'),
                  Tab(icon: Icon(Icons.people), text: 'People'),
                  Tab(icon: Icon(Icons.chat), text: 'Chats'),
                  Tab(icon: Icon(Icons.quiz), text: 'Exams'),
                ],
              ),
            ],
          ),
        ),
      ),
      body: _currentQuery.isEmpty
          ? _buildEmptyState()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildAllResultsTab(),
                _buildStudyResultsTab(),
                _buildDocumentsResultsTab(),
                _buildPeopleResultsTab(),
                _buildChatsResultsTab(),
                _buildExamsResultsTab(),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildRecentSearchesCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildPopularSearchesCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 2,
            child: _buildSearchTipsCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildAllResultsTab() {
    return Consumer<GlobalSearchProvider>(
      builder: (context, searchProvider, child) {
        if (searchProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = searchProvider.allResults;

        if (results.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            return AnimatedListCard(
              index: index,
              child: _buildSearchResultItem(result),
            );
          },
        );
      },
    );
  }

  Widget _buildStudyResultsTab() {
    return Consumer<GlobalSearchProvider>(
      builder: (context, searchProvider, child) {
        if (searchProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = searchProvider.studyResults;

        if (results.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            return AnimatedListCard(
              index: index,
              child: _buildSearchResultItem(result),
            );
          },
        );
      },
    );
  }

  Widget _buildDocumentsResultsTab() {
    return Consumer<GlobalSearchProvider>(
      builder: (context, searchProvider, child) {
        if (searchProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = searchProvider.documentResults;

        if (results.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            return AnimatedListCard(
              index: index,
              child: _buildSearchResultItem(result),
            );
          },
        );
      },
    );
  }

  Widget _buildPeopleResultsTab() {
    return Consumer<GlobalSearchProvider>(
      builder: (context, searchProvider, child) {
        if (searchProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = searchProvider.peopleResults;

        if (results.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            return AnimatedListCard(
              index: index,
              child: _buildSearchResultItem(result),
            );
          },
        );
      },
    );
  }

  Widget _buildChatsResultsTab() {
    return Consumer<GlobalSearchProvider>(
      builder: (context, searchProvider, child) {
        if (searchProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = searchProvider.chatResults;

        if (results.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            return AnimatedListCard(
              index: index,
              child: _buildSearchResultItem(result),
            );
          },
        );
      },
    );
  }

  Widget _buildExamsResultsTab() {
    return Consumer<GlobalSearchProvider>(
      builder: (context, searchProvider, child) {
        if (searchProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = searchProvider.examResults;

        if (results.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            return AnimatedListCard(
              index: index,
              child: _buildSearchResultItem(result),
            );
          },
        );
      },
    );
  }

  Widget _buildRecentSearchesCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Searches',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildRecentSearchItem('Calculus integration', '2 hours ago'),
            _buildRecentSearchItem('Physics kinematics', '1 day ago'),
            _buildRecentSearchItem('Chemistry formulas', '3 days ago'),
            _buildRecentSearchItem('Biology cell structure', '1 week ago'),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularSearchesCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Popular Searches',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildPopularSearchChip('Mathematics'),
                _buildPopularSearchChip('Physics'),
                _buildPopularSearchChip('Chemistry'),
                _buildPopularSearchChip('Biology'),
                _buildPopularSearchChip('Study Groups'),
                _buildPopularSearchChip('Flashcards'),
                _buildPopularSearchChip('Exams'),
                _buildPopularSearchChip('Notes'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchTipsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Search Tips',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSearchTipItem(
                'Use quotes for exact phrases', Icons.format_quote),
            _buildSearchTipItem('Add + to require terms', Icons.add),
            _buildSearchTipItem('Use - to exclude terms', Icons.remove),
            _buildSearchTipItem('Search by content type', Icons.category),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResultItem(Map<String, dynamic> result) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Type Icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getTypeColor(result['type']).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getTypeIcon(result['type']),
                    color: _getTypeColor(result['type']),
                    size: 20,
                  ),
                ),

                const SizedBox(width: 12),

                // Title and Type
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result['title'],
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      Text(
                        _getTypeLabel(result['type']),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: _getTypeColor(result['type']),
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),

                // Score
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${(result['score'] * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Description
            if (result['description'] != null)
              Text(
                result['description'],
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

            const SizedBox(height: 12),

            // Metadata
            Row(
              children: [
                if (result['subject'] != null) ...[
                  Icon(
                    Icons.school,
                    size: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    result['subject'],
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                  ),
                  const SizedBox(width: 16),
                ],
                if (result['date'] != null) ...[
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    result['date'],
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 12),

            // Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openResult(result),
                icon: Icon(_getActionIcon(result['type'])),
                label: Text(_getActionLabel(result['type'])),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSearchItem(String query, String time) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: Colors.grey, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              query,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            time,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () => _searchQuery(query),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularSearchChip(String query) {
    return ActionChip(
      label: Text(query),
      onPressed: () => _searchQuery(query),
      backgroundColor: Colors.blue.withValues(alpha: 0.1),
      labelStyle: const TextStyle(color: Colors.blue),
    );
  }

  Widget _buildSearchTipItem(String tip, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tip,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.search_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            'No results found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try different keywords or check your spelling',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'study':
        return Colors.blue;
      case 'document':
        return Colors.green;
      case 'person':
        return Colors.purple;
      case 'chat':
        return Colors.orange;
      case 'exam':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'study':
        return Icons.school;
      case 'document':
        return Icons.description;
      case 'person':
        return Icons.person;
      case 'chat':
        return Icons.chat;
      case 'exam':
        return Icons.quiz;
      default:
        return Icons.file_present;
    }
  }

  String _getTypeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'study':
        return 'Study Material';
      case 'document':
        return 'Document';
      case 'person':
        return 'Person';
      case 'chat':
        return 'Chat Message';
      case 'exam':
        return 'Exam';
      default:
        return 'Content';
    }
  }

  IconData _getActionIcon(String type) {
    switch (type.toLowerCase()) {
      case 'study':
        return Icons.open_in_new;
      case 'document':
        return Icons.visibility;
      case 'person':
        return Icons.person_add;
      case 'chat':
        return Icons.chat;
      case 'exam':
        return Icons.quiz;
      default:
        return Icons.arrow_forward;
    }
  }

  String _getActionLabel(String type) {
    switch (type.toLowerCase()) {
      case 'study':
        return 'Open Study Material';
      case 'document':
        return 'View Document';
      case 'person':
        return 'View Profile';
      case 'chat':
        return 'Open Chat';
      case 'exam':
        return 'Take Exam';
      default:
        return 'Open';
    }
  }

  void _searchQuery(String query) {
    _searchController.text = query;
    _performSearch(query);
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildFiltersSheet(),
    );
  }

  Widget _buildFiltersSheet() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Search Filters',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildFilterItem('Content Type', 'All Types', Icons.category),
          _buildFilterItem('Date Range', 'Any Time', Icons.date_range),
          _buildFilterItem('Subject', 'All Subjects', Icons.school),
          _buildFilterItem('File Type', 'All Files', Icons.file_present),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterItem(String title, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios, size: 16),
        ],
      ),
    );
  }

  void _openResult(Map<String, dynamic> result) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening: ${result['title']}'),
      ),
    );
  }
}

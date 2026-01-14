import 'package:flutter/material.dart';
import '../services/flashcard_queue_service.dart';

/// MEDIUM #2: Flashcard Queue Search Widget
///
/// Provides search and filter capabilities for flashcard queues.
/// Features:
/// - Real-time search across subject, topic, question, answer
/// - Filter by subject/course
/// - Filter by status (locked, unlocked, answered)
/// - Debounced search (300ms) for performance
class FlashcardQueueSearchBar extends StatefulWidget {
  final String userId;
  final FlashcardQueueService queueService;
  final Function(List<FlashcardQueueItem>) onSearchResults;
  final Function()? onClearSearch;
  final String? initialQuery;

  const FlashcardQueueSearchBar({
    super.key,
    required this.userId,
    required this.queueService,
    required this.onSearchResults,
    this.onClearSearch,
    this.initialQuery,
  });

  @override
  State<FlashcardQueueSearchBar> createState() =>
      _FlashcardQueueSearchBarState();
}

class _FlashcardQueueSearchBarState extends State<FlashcardQueueSearchBar> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _isSearching = false;
  String? _selectedSubjectFilter;
  FlashcardLockStatus? _selectedStatusFilter;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      _searchController.text = widget.initialQuery!;
      _performSearch(widget.initialQuery!);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (!mounted) return;

    setState(() => _isSearching = true);

    try {
      // Get base results from search
      var results = await widget.queueService.searchQueue(
        userId: widget.userId,
        query: query,
      );

      // Apply additional filters if set
      if (_selectedSubjectFilter != null) {
        results = results
            .where((item) => item.subjectId == _selectedSubjectFilter)
            .toList();
      }

      if (_selectedStatusFilter != null) {
        results = results
            .where((item) => item.lockStatus == _selectedStatusFilter)
            .toList();
      }

      if (mounted) {
        widget.onSearchResults(results);
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _selectedSubjectFilter = null;
    _selectedStatusFilter = null;
    _performSearch('');
    widget.onClearSearch?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Search bar
        TextField(
          controller: _searchController,
          focusNode: _searchFocus,
          decoration: InputDecoration(
            hintText: 'Search flashcards...',
            prefixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: _clearSearch,
                  )
                : IconButton(
                    icon: const Icon(Icons.filter_list),
                    onPressed: () => _showFilterDialog(context),
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: theme.colorScheme.surface,
          ),
          onChanged: (query) {
            // Debounce search (wait 300ms after user stops typing)
            Future.delayed(const Duration(milliseconds: 300), () {
              if (_searchController.text == query && mounted) {
                _performSearch(query);
              }
            });
          },
          onSubmitted: _performSearch,
        ),

        // Active filters chips
        if (_selectedSubjectFilter != null ||
            _selectedStatusFilter != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              if (_selectedSubjectFilter != null)
                Chip(
                  label: Text('Subject: $_selectedSubjectFilter'),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () {
                    setState(() => _selectedSubjectFilter = null);
                    _performSearch(_searchController.text);
                  },
                ),
              if (_selectedStatusFilter != null)
                Chip(
                  label: Text('Status: ${_selectedStatusFilter!.name}'),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () {
                    setState(() => _selectedStatusFilter = null);
                    _performSearch(_searchController.text);
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _showFilterDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Flashcards'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Filter by Status:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: FlashcardLockStatus.values.map((status) {
                return FilterChip(
                  label: Text(_getStatusLabel(status)),
                  selected: _selectedStatusFilter == status,
                  onSelected: (selected) {
                    setState(() {
                      _selectedStatusFilter = selected ? status : null;
                    });
                    Navigator.pop(context);
                    _performSearch(_searchController.text);
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedSubjectFilter = null;
                _selectedStatusFilter = null;
              });
              Navigator.pop(context);
              _performSearch(_searchController.text);
            },
            child: const Text('Clear Filters'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _getStatusLabel(FlashcardLockStatus status) {
    switch (status) {
      case FlashcardLockStatus.locked:
        return '🔒 Locked';
      case FlashcardLockStatus.unlocked:
        return '🔓 Unlocked';
      case FlashcardLockStatus.answered:
        return '✅ Answered';
      case FlashcardLockStatus.skipped:
        return '⏭️ Skipped';
    }
  }
}

/// Compact inline search for queue screens
class FlashcardQueueQuickSearch extends StatelessWidget {
  final String userId;
  final FlashcardQueueService queueService;
  final Function(List<FlashcardQueueItem>) onSearchResults;
  final String hintText;

  const FlashcardQueueQuickSearch({
    super.key,
    required this.userId,
    required this.queueService,
    required this.onSearchResults,
    this.hintText = 'Quick search...',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: hintText,
                border: InputBorder.none,
                isDense: true,
              ),
              onChanged: (query) async {
                final results = await queueService.searchQueue(
                  userId: userId,
                  query: query,
                );
                onSearchResults(results);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Search results summary widget
class FlashcardSearchResultsSummary extends StatelessWidget {
  final int totalCards;
  final int filteredCards;
  final String? searchQuery;
  final VoidCallback? onClearSearch;

  const FlashcardSearchResultsSummary({
    super.key,
    required this.totalCards,
    required this.filteredCards,
    this.searchQuery,
    this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFiltered = filteredCards < totalCards;

    if (!isFiltered) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.filter_list,
            size: 20,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              searchQuery != null && searchQuery!.isNotEmpty
                  ? 'Showing $filteredCards of $totalCards cards matching "$searchQuery"'
                  : 'Showing $filteredCards of $totalCards cards',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          if (onClearSearch != null)
            TextButton(
              onPressed: onClearSearch,
              child: const Text('Clear'),
            ),
        ],
      ),
    );
  }
}

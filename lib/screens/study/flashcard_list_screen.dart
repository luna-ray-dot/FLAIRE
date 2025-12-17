import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/flashcards_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../models/flashcard.dart' as srs;
import '../../services/study_data_export_service.dart';
import '../../widgets/common/infinite_scroll_list.dart';
import '../../widgets/ui/skeleton_loaders.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../utils/input_validator.dart';

/// Modern flashcard list screen with pagination and skeleton loaders
///
/// This demonstrates the Day 2 improvements:
/// - Pagination with InfiniteScrollList
/// - Skeleton loading states
/// - Pull-to-refresh
/// - Filtering (all, due for review, mastered, learning)
class FlashcardListScreen extends StatefulWidget {
  const FlashcardListScreen({super.key});

  @override
  State<FlashcardListScreen> createState() => _FlashcardListScreenState();
}

class _FlashcardListScreenState extends State<FlashcardListScreen> {
  FlashcardFilterType _currentFilter = FlashcardFilterType.all;
  bool _isInitialized = false;
  bool _groupByTopic = false; // Toggle for topic grouping
  final Set<String> _expandedTopics = {}; // Track expanded topic sections

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _loadFlashcards();
      _isInitialized = true;
    }
  }

  Future<void> _loadFlashcards() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;
    if (userId == null) return;

    final provider = context.read<FlashcardsProvider>();
    await provider.loadInitial(userId);
  }

  Future<void> _changeFilter(FlashcardFilterType newFilter) async {
    if (_currentFilter == newFilter) return;

    setState(() {
      _currentFilter = newFilter;
    });

    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;
    if (userId == null) return;

    final provider = context.read<FlashcardsProvider>();
    await provider.setFilterType(newFilter, userId);
  }

  Future<void> _exportFlashcardsToCSV() async {
    final flashcardsProvider = context.read<FlashcardsProvider>();
    final flashcards = flashcardsProvider.items;

    if (flashcards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No flashcards to export'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final exportService = StudyDataExportService();
      final csv = await exportService.exportFlashcardData(
        flashcards: flashcards,
        filterTopic: null,
      );

      if (mounted) {
        // Show export dialog with options
        await showDialog<bool>(
          context: context,
          builder: (context) {
            final totalCards = flashcards.length;
            final dueCards = flashcards.where((f) => f.isDueForReview).length;
            final masteredCards = flashcards
                .where((f) => f.repetition >= 3 && f.easeFactor >= 2.5)
                .length;

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.file_download, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Export Flashcards'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your flashcard data is ready to export.'),
                  const SizedBox(height: 16),
                  Text(
                    'Total Cards: $totalCards',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    'Due for Review: $dueCards',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    'Mastered: $masteredCards',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    'Filter: ${_currentFilter.name}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy to Clipboard'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: csv));
                    if (context.mounted) {
                      Navigator.pop(context, true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ CSV copied to clipboard'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.share),
                  label: const Text('Share File'),
                  onPressed: () async {
                    Navigator.pop(context, true);

                    // Save to temporary file and share
                    final tempDir = await getTemporaryDirectory();
                    final timestamp = DateTime.now().millisecondsSinceEpoch;
                    final filename = 'flaire_flashcards_$timestamp.csv';
                    final file = File('${tempDir.path}/$filename');
                    await file.writeAsString(csv);

                    if (context.mounted) {
                      await Share.shareXFiles(
                        [XFile(file.path)],
                        text: 'FLAIRE Flashcard Data Export',
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();
    final flashcardsProvider = context.watch<FlashcardsProvider>();
    final authProvider = context.watch<AuthProvider>();
    final userId = authProvider.user?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Flashcards',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download, color: Colors.white),
            onPressed: _exportFlashcardsToCSV,
            tooltip: 'Export to CSV',
          ),
          IconButton(
            icon: Icon(
              _groupByTopic ? Icons.view_list : Icons.folder_outlined,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _groupByTopic = !_groupByTopic;
              });
            },
            tooltip: _groupByTopic ? 'List View' : 'Group by Topic',
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _showCreateFlashcardDialog(),
            tooltip: 'Create Flashcard',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            // Filter chips
            _buildFilterChips(),

            // Statistics card
            _buildStatisticsCard(flashcardsProvider),

            // Flashcard list
            Expanded(
              child: _buildFlashcardList(flashcardsProvider, userId),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip(
              label: 'All',
              filter: FlashcardFilterType.all,
              icon: Icons.grid_view,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              label: 'Due for Review',
              filter: FlashcardFilterType.dueForReview,
              icon: Icons.schedule,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              label: 'Mastered',
              filter: FlashcardFilterType.mastered,
              icon: Icons.star,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              label: 'Learning',
              filter: FlashcardFilterType.learning,
              icon: Icons.school,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required FlashcardFilterType filter,
    required IconData icon,
  }) {
    final isSelected = _currentFilter == filter;

    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 16, color: isSelected ? Colors.white : Colors.black54),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (_) => _changeFilter(filter),
      selectedColor: Colors.blue.shade700,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildStatisticsCard(FlashcardsProvider provider) {
    final stats = provider.getStatistics();

    return Container(
      margin: const EdgeInsets.all(16),
      child: GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                label: 'Total',
                value: stats['total'].toString(),
                icon: Icons.grid_view,
                color: Colors.blue,
              ),
              _buildStatItem(
                label: 'Due',
                value: stats['dueForReview'].toString(),
                icon: Icons.schedule,
                color: Colors.orange,
              ),
              _buildStatItem(
                label: 'Mastered',
                value: stats['mastered'].toString(),
                icon: Icons.star,
                color: Colors.green,
              ),
              _buildStatItem(
                label: 'Learning',
                value: stats['learning'].toString(),
                icon: Icons.school,
                color: Colors.purple,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: ResponsiveTypography.headline2(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: ResponsiveTypography.body1(context).copyWith(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildFlashcardList(FlashcardsProvider provider, String? userId) {
    if (userId == null) {
      return const Center(
        child: Text(
          'Please sign in to view flashcards',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    // Show skeleton loader on initial load
    if (provider.isEmpty && provider.isLoading) {
      return SkeletonLoaders.cardList(itemCount: 5);
    }

    // Show grouped view if enabled
    if (_groupByTopic) {
      return _buildGroupedFlashcardList(provider, userId);
    }

    // Use InfiniteScrollList for pagination
    return InfiniteScrollList<srs.Flashcard>(
      items: provider.items,
      isLoading: provider.isLoading,
      hasMore: provider.hasMore,
      onLoadMore: () => provider.loadMore(userId),
      onRefresh: () => provider.refresh(userId),
      itemBuilder: (context, flashcard) => _buildFlashcardCard(flashcard),
      emptyWidget: _buildEmptyState(),
    );
  }

  /// Build grouped flashcard list organized by topic
  Widget _buildGroupedFlashcardList(
      FlashcardsProvider provider, String userId) {
    if (provider.items.isEmpty) {
      return _buildEmptyState();
    }

    // Group flashcards by topic
    final Map<String, List<srs.Flashcard>> groupedFlashcards = {};
    for (final flashcard in provider.items) {
      final topic = flashcard.topic.isEmpty ? 'Uncategorized' : flashcard.topic;
      groupedFlashcards.putIfAbsent(topic, () => []).add(flashcard);
    }

    // Sort topics alphabetically
    final sortedTopics = groupedFlashcards.keys.toList()..sort();

    return RefreshIndicator(
      onRefresh: () => provider.refresh(userId),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: sortedTopics.length + (provider.isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          // Show loading indicator at bottom
          if (index == sortedTopics.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }

          final topic = sortedTopics[index];
          final flashcards = groupedFlashcards[topic]!;
          final isExpanded = _expandedTopics.contains(topic);

          return _buildTopicSection(topic, flashcards, isExpanded);
        },
      ),
    );
  }

  /// Build a collapsible topic section
  Widget _buildTopicSection(
    String topic,
    List<srs.Flashcard> flashcards,
    bool isExpanded,
  ) {
    // Calculate statistics for this topic
    final dueCount = flashcards.where((f) => f.isDueForReview).length;
    final masteredCount = flashcards
        .where((f) => f.repetition >= 3 && f.easeFactor >= 2.5)
        .length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          children: [
            // Topic header (collapsible)
            InkWell(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedTopics.remove(topic);
                  } else {
                    _expandedTopics.add(topic);
                  }
                });
              },
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Expand/collapse icon
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 12),
                    // Topic icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.folder_outlined,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Topic info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic,
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _buildTopicBadge(
                                '${flashcards.length} cards',
                                Icons.style,
                                Colors.blue,
                              ),
                              if (dueCount > 0) ...[
                                const SizedBox(width: 8),
                                _buildTopicBadge(
                                  '$dueCount due',
                                  Icons.access_time,
                                  Colors.orange,
                                ),
                              ],
                              if (masteredCount > 0) ...[
                                const SizedBox(width: 8),
                                _buildTopicBadge(
                                  '$masteredCount mastered',
                                  Icons.check_circle,
                                  Colors.green,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Flashcards list (shown when expanded)
            if (isExpanded)
              ...flashcards.map((flashcard) => Padding(
                    padding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 12,
                    ),
                    child: _buildFlashcardCard(flashcard),
                  )),
          ],
        ),
      ),
    );
  }

  /// Build a small badge for topic statistics
  Widget _buildTopicBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlashcardCard(srs.Flashcard flashcard) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: InkWell(
          onTap: () => _openFlashcardDetails(flashcard),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row with topic and difficulty
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        flashcard.topic,
                        style: ResponsiveTypography.body1(context).copyWith(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    _buildDifficultyBadge(flashcard.difficulty),
                  ],
                ),
                const SizedBox(height: 12),

                // Front (Question)
                Text(
                  flashcard.front,
                  style: ResponsiveTypography.headline3(context).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Tags
                if (flashcard.tags.isNotEmpty)
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: flashcard.tags
                        .take(3)
                        .map((tag) => _buildTag(tag))
                        .toList(),
                  ),
                const SizedBox(height: 12),

                // Footer with stats
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 14,
                      color: flashcard.nextReviewDate.isBefore(DateTime.now())
                          ? Colors.orange
                          : Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatReviewDate(flashcard.nextReviewDate),
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: flashcard.nextReviewDate.isBefore(DateTime.now())
                            ? Colors.orange
                            : Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.repeat, size: 14, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text(
                      '${flashcard.reviewCount} reviews',
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: Colors.white70,
                        fontSize: 12,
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

  Widget _buildDifficultyBadge(int difficulty) {
    final color = difficulty <= 2
        ? Colors.green
        : difficulty <= 3
            ? Colors.orange
            : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.signal_cellular_alt, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            'L$difficulty',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white30, width: 1),
      ),
      child: Text(
        tag,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 80,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No flashcards found',
            style: ResponsiveTypography.headline2(context).copyWith(
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first flashcard to get started',
            style: ResponsiveTypography.body1(context).copyWith(
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateFlashcardDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Flashcard'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _formatReviewDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);

    if (difference.isNegative) {
      final daysPast = difference.abs().inDays;
      if (daysPast == 0) return 'Due today';
      if (daysPast == 1) return 'Due yesterday';
      return 'Due $daysPast days ago';
    }

    final daysUntil = difference.inDays;
    if (daysUntil == 0) return 'Due today';
    if (daysUntil == 1) return 'Due tomorrow';
    return 'Due in $daysUntil days';
  }

  void _openFlashcardDetails(srs.Flashcard flashcard) {
    // Navigate to flashcard detail/review screen
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(flashcard.topic),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Question:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(flashcard.front),
            const SizedBox(height: 16),
            const Text('Answer:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(flashcard.back),
            const SizedBox(height: 16),
            // Additional info
            Row(
              children: [
                Icon(Icons.signal_cellular_alt, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text('Difficulty: ${flashcard.difficulty}',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.repeat, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text('Reviews: ${flashcard.reviewCount}',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _startReviewSession(flashcard);
            },
            child: const Text('Review Now'),
          ),
        ],
      ),
    );
  }

  void _startReviewSession(srs.Flashcard flashcard) async {
    // Start a review session for the flashcard
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;
    if (userId == null) return;

    final flashcardsProvider = context.read<FlashcardsProvider>();

    // Show review dialog
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ReviewDialog(flashcard: flashcard),
    );

    if (result == true) {
      // Refresh the flashcards list after review
      await flashcardsProvider.refresh(userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review completed successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _showCreateFlashcardDialog() {
    final topicController = TextEditingController();
    final frontController = TextEditingController();
    final backController = TextEditingController();
    final tagsController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Flashcard'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: topicController,
                decoration: const InputDecoration(
                  labelText: 'Topic',
                  hintText: 'e.g., Mathematics, History',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: frontController,
                decoration: const InputDecoration(
                  labelText: 'Question (Front)',
                  hintText: 'Enter your question',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: backController,
                decoration: const InputDecoration(
                  labelText: 'Answer (Back)',
                  hintText: 'Enter the answer',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma-separated)',
                  hintText: 'e.g., algebra, equations',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              topicController.dispose();
              frontController.dispose();
              backController.dispose();
              tagsController.dispose();
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Validate and sanitize inputs
              final topicResult = InputValidator.sanitizeText(
                topicController.text,
                maxLength: 100,
              );
              final frontResult = InputValidator.sanitizeFlashcard(
                frontController.text,
                maxLength: 500,
              );
              final backResult = InputValidator.sanitizeFlashcard(
                backController.text,
                maxLength: 500,
              );

              // Check for empty required fields
              if (topicResult.isEmpty ||
                  frontResult.isEmpty ||
                  backResult.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill in all required fields'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              // Check for XSS attempts
              if (InputValidator.containsXss(topicController.text) ||
                  InputValidator.containsXss(frontController.text) ||
                  InputValidator.containsXss(backController.text)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Invalid characters detected. Please remove HTML/script tags.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              final authProvider = context.read<AuthProvider>();
              final userId = authProvider.user?.id;
              if (userId == null) return;

              // Sanitize and parse tags
              final tagsInput = InputValidator.sanitizeText(
                tagsController.text,
                maxLength: 200,
              );
              final tags = tagsInput
                  .split(',')
                  .map((tag) => tag.trim())
                  .where((tag) => tag.isNotEmpty && tag.length <= 30)
                  .take(10) // Limit to 10 tags
                  .toList();

              final flashcardsProvider = context.read<FlashcardsProvider>();
              await flashcardsProvider.createFlashcard(
                userId: userId,
                front: frontResult,
                back: backResult,
                topic: topicResult,
                subjectId: 'general', // Default subject
                documentId: '', // Empty for now
                deckId: 'default', // Default deck
                tags: tags,
              );

              topicController.dispose();
              frontController.dispose();
              backController.dispose();
              tagsController.dispose();

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Flashcard created successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

/// Review dialog widget for flashcard review sessions
class _ReviewDialog extends StatefulWidget {
  final srs.Flashcard flashcard;

  const _ReviewDialog({required this.flashcard});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  bool _showAnswer = false;
  int? _selectedQuality;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.flashcard.topic),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Question:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              widget.flashcard.front,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 24),
            if (!_showAnswer)
              Center(
                child: ElevatedButton(
                  onPressed: () => setState(() => _showAnswer = true),
                  child: const Text('Show Answer'),
                ),
              )
            else ...[
              const Text(
                'Answer:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                widget.flashcard.back,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 24),
              const Text(
                'How well did you know it?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 12),
              _buildQualityButton(1, 'Again', 'Complete blackout', Colors.red),
              _buildQualityButton(
                  2, 'Hard', 'Incorrect but remembered', Colors.orange),
              _buildQualityButton(
                  3, 'Good', 'Correct with difficulty', Colors.blue),
              _buildQualityButton(4, 'Easy', 'Perfect recall', Colors.green),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        if (_showAnswer && _selectedQuality != null)
          ElevatedButton(
            onPressed: () async {
              final flashcardsProvider = context.read<FlashcardsProvider>();

              await flashcardsProvider.updateFlashcardAfterReview(
                flashcard: widget.flashcard,
                quality: _selectedQuality!,
              );

              if (context.mounted) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Submit'),
          ),
      ],
    );
  }

  Widget _buildQualityButton(
      int quality, String label, String description, Color color) {
    final isSelected = _selectedQuality == quality;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => setState(() => _selectedQuality = quality),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.2)
                : Colors.grey.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? color : Colors.grey.withValues(alpha: 0.3),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected ? color : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? color : Colors.black87,
                      ),
                    ),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

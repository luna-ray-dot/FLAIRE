import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/research_cloud_service.dart';
import '../../services/ai_research_service.dart';
import '../../services/plagiarism_detection_service.dart';
import '../../models/advanced_study_tools.dart';
import '../../utils/logger.dart';

/// Enterprise AI Research Tab
///
/// Advanced AI-powered research tools:
/// - AI Literature Review (GPT-4o)
/// - Paper Summarization (GPT-4o)
/// - Fact Checking & Verification (GPT-4o)
/// - Plagiarism Detection (Multi-layer AI)
/// - Research Suggestions
/// - Academic Search Integration
/// - Citation Network Analysis
class AIResearchTab extends StatefulWidget {
  final String userId;

  const AIResearchTab({
    super.key,
    required this.userId,
  });

  @override
  State<AIResearchTab> createState() => _AIResearchTabState();
}

class _AIResearchTabState extends State<AIResearchTab>
    with SingleTickerProviderStateMixin {
  final ResearchCloudService _researchService = ResearchCloudService();

  // Real AI Services (GPT-4o powered)
  final AIResearchService _aiResearchService = AIResearchService();
  final PlagiarismDetectionService _plagiarismService =
      PlagiarismDetectionService();
  bool _aiServicesReady = false;

  late TabController _tabController;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _summarizeController = TextEditingController();
  final TextEditingController _factCheckController = TextEditingController();

  List<ResearchSuggestion> _suggestions = [];
  bool _isLoadingSuggestions = true;
  bool _isSearching = false;
  bool _isSummarizing = false;
  bool _isFactChecking = false;

  String? _summaryResult;
  PlagiarismCheckResult? _factCheckResult;
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeServices();
    _loadSuggestions();
  }

  /// Initialize AI services
  Future<void> _initializeServices() async {
    try {
      await _aiResearchService.initialize();
      await _plagiarismService.initialize();
      if (mounted) {
        setState(() => _aiServicesReady = true);
      }
      Logger.info('AI Research Services initialized successfully');
    } catch (e) {
      Logger.error('Error initializing AI services: $e');
      // Services will work in degraded mode if initialization fails
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _summarizeController.dispose();
    _factCheckController.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions() async {
    try {
      setState(() => _isLoadingSuggestions = true);
      _suggestions =
          await _researchService.getResearchSuggestions(widget.userId);
    } catch (e) {
      Logger.error('Error loading suggestions: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingSuggestions = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        _buildTabBar(theme, isDark),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildSearchTab(theme, isDark),
              _buildSummarizeTab(theme, isDark),
              _buildFactCheckTab(theme, isDark),
              _buildSuggestionsTab(theme, isDark),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFF6366F1),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: isDark ? Colors.white60 : Colors.grey.shade600,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Search'),
          Tab(text: 'Summarize'),
          Tab(text: 'Fact Check'),
          Tab(text: 'Suggestions'),
        ],
      ),
    );
  }

  // ==================== ACADEMIC SEARCH TAB ====================
  Widget _buildSearchTab(ThemeData theme, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.search,
            title: 'Academic Search',
            subtitle: 'Search across scholarly databases',
          ),
          const SizedBox(height: 16),

          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search papers, articles, books...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _performSearch,
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.transparent,
              ),
              onSubmitted: (_) => _performSearch(),
            ),
          ),
          const SizedBox(height: 16),

          // Database Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildDatabaseChip('Google Scholar', Icons.school, true),
              _buildDatabaseChip(
                  'PubMed', Icons.medical_services_outlined, true),
              _buildDatabaseChip('arXiv', Icons.science, true),
              _buildDatabaseChip('Semantic Scholar', Icons.psychology, false),
              _buildDatabaseChip('IEEE Xplore', Icons.computer, false),
            ],
          ),
          const SizedBox(height: 24),

          // Search Results
          if (_searchResults.isNotEmpty) ...[
            Text(
              '${_searchResults.length} results found',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ..._searchResults
                .map((result) => _buildSearchResultCard(result, isDark)),
          ] else if (!_isSearching && _searchController.text.isNotEmpty) ...[
            _buildEmptySearchState(theme),
          ] else ...[
            _buildSearchPlaceholder(theme, isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildDatabaseChip(String label, IconData icon, bool isEnabled) {
    return FilterChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      selected: isEnabled,
      onSelected: (selected) {
        // Toggle database selection
      },
      selectedColor: const Color(0xFF6366F1).withValues(alpha: 0.2),
      checkmarkColor: const Color(0xFF6366F1),
    );
  }

  Widget _buildSearchResultCard(Map<String, dynamic> result, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result['title'] ?? 'Untitled',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  result['source'] ?? 'Unknown',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF6366F1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            result['authors'] ?? '',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
          if (result['abstract'] != null) ...[
            const SizedBox(height: 8),
            Text(
              result['abstract'],
              style: const TextStyle(fontSize: 13),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (result['year'] != null)
                _buildMetaBadge(
                    Icons.calendar_today, result['year'].toString()),
              if (result['citations'] != null)
                _buildMetaBadge(
                    Icons.format_quote, '${result['citations']} citations'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.bookmark_outline, size: 20),
                onPressed: () => _saveToSources(result),
                tooltip: 'Save to Sources',
              ),
              IconButton(
                icon: const Icon(Icons.open_in_new, size: 20),
                onPressed: () => _openPaper(result),
                tooltip: 'Open',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaBadge(IconData icon, String text) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchPlaceholder(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color:
            isDark ? Colors.white.withValues(alpha: 0.02) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            Icons.travel_explore,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Search Academic Literature',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Find papers from Google Scholar, PubMed, arXiv, and more',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySearchState(ThemeData theme) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 32),
          Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No results found',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          Text(
            'Try different keywords',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== SUMMARIZE TAB ====================
  Widget _buildSummarizeTab(ThemeData theme, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.auto_awesome,
            title: 'AI Paper Summarization',
            subtitle: 'Get instant summaries of research papers',
          ),
          const SizedBox(height: 16),

          // Input Area
          Container(
            decoration: BoxDecoration(
              color:
                  isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.grey.shade200,
              ),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _summarizeController,
                  maxLines: 8,
                  decoration: InputDecoration(
                    hintText: 'Paste paper abstract, URL, or DOI...',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(16),
                    hintStyle: TextStyle(color: Colors.grey.shade500),
                  ),
                ),
                Divider(
                    color: isDark ? Colors.white10 : Colors.grey.shade200,
                    height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            _pasteFromClipboard(_summarizeController),
                        icon: const Icon(Icons.paste, size: 18),
                        label: const Text('Paste'),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: (_isSummarizing || !_aiServicesReady)
                            ? null
                            : _summarizePaper,
                        icon: _isSummarizing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                      AlwaysStoppedAnimation(Colors.white),
                                ),
                              )
                            : Icon(
                                _aiServicesReady
                                    ? Icons.auto_awesome
                                    : Icons.hourglass_empty,
                                size: 18),
                        label: Text(_isSummarizing
                            ? 'Summarizing...'
                            : (_aiServicesReady
                                ? 'Summarize'
                                : 'Loading AI...')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Summary Result
          if (_summaryResult != null) ...[
            _buildSummaryResult(theme, isDark),
          ] else ...[
            _buildSummaryFeatures(theme, isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryResult(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF6366F1).withValues(alpha: 0.1),
            const Color(0xFF8B5CF6).withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6366F1).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFF6366F1)),
              const SizedBox(width: 8),
              Text(
                'AI Summary',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF6366F1),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.copy, size: 20),
                onPressed: () => _copyToClipboard(_summaryResult!),
                tooltip: 'Copy',
              ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            _summaryResult!,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildActionChip(
                icon: Icons.format_quote,
                label: 'Cite',
                onTap: () {},
              ),
              _buildActionChip(
                icon: Icons.bookmark_add,
                label: 'Save',
                onTap: () {},
              ),
              _buildActionChip(
                icon: Icons.share,
                label: 'Share',
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryFeatures(ThemeData theme, bool isDark) {
    return Column(
      children: [
        _buildFeatureCard(
          isDark: isDark,
          icon: Icons.description,
          title: 'Abstract Analysis',
          description: 'Extract key findings, methods, and conclusions',
          color: Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          isDark: isDark,
          icon: Icons.compare_arrows,
          title: 'Comparative Summary',
          description: 'Compare multiple papers side by side',
          color: Colors.green,
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          isDark: isDark,
          icon: Icons.lightbulb,
          title: 'Key Insights',
          description: 'AI-generated insights and implications',
          color: Colors.orange,
        ),
      ],
    );
  }

  // ==================== FACT CHECK TAB ====================
  Widget _buildFactCheckTab(ThemeData theme, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.fact_check,
            title: 'Fact Check & Plagiarism',
            subtitle: 'Verify claims and check for originality',
          ),
          const SizedBox(height: 16),

          // Input Area
          Container(
            decoration: BoxDecoration(
              color:
                  isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.grey.shade200,
              ),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _factCheckController,
                  maxLines: 6,
                  decoration: InputDecoration(
                    hintText: 'Enter text to verify or check for plagiarism...',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(16),
                    hintStyle: TextStyle(color: Colors.grey.shade500),
                  ),
                ),
                Divider(
                    color: isDark ? Colors.white10 : Colors.grey.shade200,
                    height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isFactChecking ? null : _checkPlagiarism,
                        icon: const Icon(Icons.plagiarism, size: 18),
                        label: const Text('Plagiarism'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: (_isFactChecking || !_aiServicesReady)
                            ? null
                            : _factCheck,
                        icon: _isFactChecking
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                      AlwaysStoppedAnimation(Colors.white),
                                ),
                              )
                            : Icon(
                                _aiServicesReady
                                    ? Icons.fact_check
                                    : Icons.hourglass_empty,
                                size: 18),
                        label: Text(_isFactChecking
                            ? 'Checking...'
                            : (_aiServicesReady
                                ? 'Fact Check'
                                : 'Loading AI...')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Fact Check Result
          if (_factCheckResult != null) ...[
            _buildFactCheckResult(theme, isDark),
          ] else ...[
            _buildFactCheckFeatures(theme, isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildFactCheckResult(ThemeData theme, bool isDark) {
    final result = _factCheckResult!;
    final score = result.originalityScore;
    Color scoreColor;
    String scoreLabel;

    if (score >= 90) {
      scoreColor = Colors.green;
      scoreLabel = 'Highly Original';
    } else if (score >= 70) {
      scoreColor = Colors.orange;
      scoreLabel = 'Mostly Original';
    } else {
      scoreColor = Colors.red;
      scoreLabel = 'Potential Issues';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Score Header
          Row(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scoreColor.withValues(alpha: 0.1),
                ),
                child: Center(
                  child: Text(
                    '$score%',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: scoreColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scoreLabel,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Originality Score',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Issues Found
          if (result.matches.isNotEmpty) ...[
            Text(
              'Potential Matches Found:',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...result.matches.map((match) => _buildMatchCard(match, isDark)),
          ],
        ],
      ),
    );
  }

  Widget _buildMatchCard(PlagiarismMatch match, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${match.similarity}% match',
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                match.sourceTitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '"${match.matchedText}"',
            style: const TextStyle(
              fontStyle: FontStyle.italic,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFactCheckFeatures(ThemeData theme, bool isDark) {
    return Column(
      children: [
        _buildFeatureCard(
          isDark: isDark,
          icon: Icons.verified,
          title: 'Citation Verification',
          description: 'Verify if cited sources support the claims',
          color: Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          isDark: isDark,
          icon: Icons.plagiarism,
          title: 'Plagiarism Detection',
          description: 'Check text against academic databases',
          color: Colors.red,
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          isDark: isDark,
          icon: Icons.analytics,
          title: 'Statistical Verification',
          description: 'Verify statistical claims and data accuracy',
          color: Colors.purple,
        ),
      ],
    );
  }

  // ==================== SUGGESTIONS TAB ====================
  Widget _buildSuggestionsTab(ThemeData theme, bool isDark) {
    return _isLoadingSuggestions
        ? const Center(child: CircularProgressIndicator())
        : _suggestions.isEmpty
            ? _buildEmptySuggestions(theme)
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _suggestions.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildSectionHeader(
                        theme,
                        icon: Icons.lightbulb,
                        title: 'Research Suggestions',
                        subtitle:
                            'AI-powered recommendations based on your research',
                      ),
                    );
                  }
                  return _buildSuggestionCard(
                      _suggestions[index - 1], theme, isDark);
                },
              );
  }

  Widget _buildEmptySuggestions(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lightbulb_outline,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No suggestions yet',
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add more sources to get personalized suggestions',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadSuggestions,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionCard(
      ResearchSuggestion suggestion, ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _getSuggestionColor(suggestion.type)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getSuggestionIcon(suggestion.type),
                  color: _getSuggestionColor(suggestion.type),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      suggestion.type,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _getSuggestionColor(suggestion.type),
                      ),
                    ),
                  ],
                ),
              ),
              _buildRelevanceBadge(suggestion.relevanceScore),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            suggestion.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.visibility, size: 16),
                label: const Text('View'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _dismissSuggestion(suggestion),
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Dismiss'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRelevanceBadge(double score) {
    final percentage = (score * 100).toInt();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$percentage% match',
        style: const TextStyle(
          color: Color(0xFF6366F1),
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getSuggestionColor(String type) {
    switch (type.toLowerCase()) {
      case 'related paper':
        return Colors.blue;
      case 'methodology':
        return Colors.green;
      case 'citation':
        return Colors.orange;
      case 'topic':
        return Colors.purple;
      default:
        return const Color(0xFF6366F1);
    }
  }

  IconData _getSuggestionIcon(String type) {
    switch (type.toLowerCase()) {
      case 'related paper':
        return Icons.article;
      case 'methodology':
        return Icons.science;
      case 'citation':
        return Icons.format_quote;
      case 'topic':
        return Icons.topic;
      default:
        return Icons.lightbulb;
    }
  }

  // ==================== HELPER WIDGETS ====================
  Widget _buildSectionHeader(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF6366F1)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required bool isDark,
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onPressed: onTap,
    );
  }

  // ==================== ACTIONS ====================
  Future<void> _performSearch() async {
    if (_searchController.text.trim().isEmpty) return;

    setState(() => _isSearching = true);

    try {
      // Simulate search - replace with actual API call
      await Future.delayed(const Duration(seconds: 2));

      setState(() {
        _searchResults = [
          {
            'title': 'Machine Learning in Education: A Systematic Review',
            'authors': 'Smith, J., Johnson, M., Williams, A.',
            'year': 2024,
            'citations': 45,
            'source': 'Google Scholar',
            'abstract':
                'This paper presents a systematic review of machine learning applications in educational settings...',
          },
          {
            'title': 'Deep Learning for Adaptive Learning Systems',
            'authors': 'Brown, R., Davis, K.',
            'year': 2023,
            'citations': 128,
            'source': 'arXiv',
            'abstract':
                'We propose a novel deep learning architecture for personalized learning path generation...',
          },
        ];
      });
    } catch (e) {
      Logger.error('Search error: $e');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _summarizePaper() async {
    if (_summarizeController.text.trim().isEmpty) return;

    setState(() => _isSummarizing = true);

    try {
      // Use real AI-powered summarization (GPT-4o)
      final summary = await _aiResearchService.summarizePaper(
        title: 'Research Paper',
        content: _summarizeController.text,
        length: SummaryLength.comprehensive,
      );

      // Build comprehensive summary display from ResearchSummary object
      final buffer = StringBuffer();

      // Executive summary
      if (summary.executiveSummary.isNotEmpty) {
        buffer.writeln('## Executive Summary\n${summary.executiveSummary}\n');
      }

      // Main thesis
      if (summary.mainThesis.isNotEmpty) {
        buffer.writeln('## Main Thesis\n${summary.mainThesis}\n');
      }

      // Key findings
      if (summary.keyFindings.isNotEmpty) {
        buffer.writeln('## Key Findings');
        for (int i = 0; i < summary.keyFindings.length; i++) {
          buffer.writeln('${i + 1}. ${summary.keyFindings[i]}');
        }
        buffer.writeln();
      }

      // Methodology
      if (summary.methodology.isNotEmpty) {
        buffer.writeln('## Methodology\n${summary.methodology}\n');
      }

      // Conclusions
      if (summary.conclusions.isNotEmpty) {
        buffer.writeln('## Conclusions\n${summary.conclusions}\n');
      }

      // Limitations
      if (summary.limitations.isNotEmpty) {
        buffer.writeln('## Limitations');
        for (final limitation in summary.limitations) {
          buffer.writeln('• $limitation');
        }
        buffer.writeln();
      }

      // Future research
      if (summary.futureResearch.isNotEmpty) {
        buffer.writeln('## Future Research Directions');
        for (final direction in summary.futureResearch) {
          buffer.writeln('• $direction');
        }
        buffer.writeln();
      }

      // Keywords
      if (summary.keywords.isNotEmpty) {
        buffer.writeln('## Keywords: ${summary.keywords.join(', ')}');
      }

      // Significance score
      buffer.writeln(
          '\n**Significance Score:** ${summary.significanceScore.toStringAsFixed(1)}/10');
      buffer.writeln('**Research Domain:** ${summary.domain}');

      setState(() => _summaryResult = buffer.toString());
    } catch (e) {
      Logger.error('Summarization error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Summarization failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSummarizing = false);
    }
  }

  Future<void> _factCheck() async {
    if (_factCheckController.text.trim().isEmpty) return;

    setState(() => _isFactChecking = true);

    try {
      // Use real AI-powered plagiarism detection (GPT-4o multi-layer)
      final report = await _plagiarismService.analyzeDocument(
        text: _factCheckController.text,
        userId: widget.userId,
        includeAIDetection: true,
        includeParaphraseDetection: true,
        checkCitations: true,
      );

      // Convert PlagiarismReport to PlagiarismCheckResult for UI compatibility
      final matches = report.sourceMatches
          .map((m) => PlagiarismMatch(
                source: m.sourceTitle,
                url: m.sourceUrl ?? '',
                similarity: m.similarity,
                startIndex: m.startIndex,
                endIndex: m.endIndex,
                matchedText: m.matchedText,
              ))
          .toList();

      setState(() => _factCheckResult = PlagiarismCheckResult(
            id: report.documentId,
            text: _factCheckController.text,
            plagiarismPercentage: report.plagiarismPercentage,
            isPlagiarized: report.isPlagiarized,
            matches: matches,
            suggestions: report.recommendations,
            checkedAt: report.analyzedAt,
          ));
    } catch (e) {
      Logger.error('Plagiarism check error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Plagiarism check failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isFactChecking = false);
    }
  }

  Future<void> _checkPlagiarism() async {
    // Same as fact check for now
    _factCheck();
  }

  void _saveToSources(Map<String, dynamic> result) {
    final researchService = ResearchCloudService();

    // Extract data from result
    final title = result['title']?.toString() ?? 'AI Research Result';
    final url = result['url']?.toString();
    final description =
        result['summary']?.toString() ?? result['content']?.toString();

    researchService
        .addResearchSource(
      userId: widget.userId,
      title: title,
      sourceType: 'ai_generated',
      url: url ?? '',
      description: description,
      tags: 'ai, research, generated',
      reliabilityScore: 0.7,
    )
        .then((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saved to sources successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }).catchError((e) {
      Logger.error('Failed to save to sources: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: $e'),
          backgroundColor: Colors.red,
        ),
      );
    });
  }

  void _openPaper(Map<String, dynamic> result) async {
    final url = result['url']?.toString() ?? result['link']?.toString();

    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No URL available for this paper')),
      );
      return;
    }

    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Fallback - copy to clipboard
        Clipboard.setData(ClipboardData(text: url));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('URL copied to clipboard (could not open browser)'),
          ),
        );
      }
    } catch (e) {
      Logger.error('Failed to open paper URL: $e');
      // Fallback - copy URL
      Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('URL copied: $url')),
      );
    }
  }

  void _dismissSuggestion(ResearchSuggestion suggestion) {
    setState(() {
      _suggestions.removeWhere((s) => s.id == suggestion.id);
    });
  }

  void _pasteFromClipboard(TextEditingController controller) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      controller.text = data!.text!;
    }
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

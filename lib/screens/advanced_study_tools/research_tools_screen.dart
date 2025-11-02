// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/advanced_study_tools_service.dart';
import '../../models/advanced_study_tools.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class ResearchToolsScreen extends StatefulWidget {
  const ResearchToolsScreen({super.key});

  @override
  State<ResearchToolsScreen> createState() => _ResearchToolsScreenState();
}

class _ResearchToolsScreenState extends State<ResearchToolsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late AdvancedStudyToolsService _researchService;
  List<Citation> _citations = [];
  List<ResearchSource> _researchSources = [];
  List<BibliographyEntry> _bibliographyEntries = [];
  ResearchSettings _settings = ResearchSettings.defaultSettings();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _researchService = context.read<AdvancedStudyToolsService>();
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final citations = _researchService.getCitations();
      final sources = _researchService.getResearchSources();
      final bibliography = _researchService.getBibliographyEntries();
      final settings = _researchService.getResearchSettings();

      setState(() {
        _citations = citations;
        _researchSources = sources;
        _bibliographyEntries = bibliography;
        _settings = settings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Failed to load research tools data');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Research Tools',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.format_quote), text: 'Citations'),
            Tab(icon: Icon(Icons.source), text: 'Sources'),
            Tab(icon: Icon(Icons.library_books), text: 'Bibliography'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCitationsTab(),
          _buildSourcesTab(),
          _buildBibliographyTab(),
          _buildSettingsTab(),
        ],
      ),
    );
  }

  Widget _buildCitationsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCitationsStatsCard(),
          const SizedBox(height: 16),
          _buildAddCitationCard(),
          const SizedBox(height: 16),
          _buildCitationsListCard(),
        ],
      ),
    );
  }

  Widget _buildSourcesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSourcesStatsCard(),
          const SizedBox(height: 16),
          _buildAddSourceCard(),
          const SizedBox(height: 16),
          _buildSourcesListCard(),
        ],
      ),
    );
  }

  Widget _buildBibliographyTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBibliographyStatsCard(),
          const SizedBox(height: 16),
          _buildGenerateBibliographyCard(),
          const SizedBox(height: 16),
          _buildBibliographyListCard(),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResearchSettingsCard(),
          const SizedBox(height: 16),
          _buildPlagiarismCheckCard(),
          const SizedBox(height: 16),
          _buildResearchSuggestionsCard(),
        ],
      ),
    );
  }

  Widget _buildCitationsStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Citations Statistics',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Total Citations',
                      _citations.length.toString(),
                      Icons.format_quote,
                      AppTheme.primaryColor,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'APA Style',
                      _citations
                          .where((c) => c.citationStyle == 'APA')
                          .length
                          .toString(),
                      Icons.style,
                      AppTheme.successColor,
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

  Widget _buildStatItem(
      String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: const TextStyle(fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAddCitationCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Citation',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _researchService.addCitation(
                      title: 'Sample Research Paper',
                      author: 'John Doe',
                      source: 'Journal of Education',
                      url: 'https://example.com/paper',
                      citationStyle: 'APA',
                      notes: 'Important findings about learning',
                    );
                    _showSuccessSnackBar('Citation added successfully');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to add citation');
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Sample Citation'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCitationsListCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Citations List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_citations.isEmpty)
                const Center(
                  child: Text('No citations yet. Add some to get started!'),
                )
              else
                ..._citations.map(
                  (citation) => ListTile(
                    title: Text(citation.title),
                    subtitle:
                        Text('${citation.author} - ${citation.citationStyle}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () async {
                        try {
                          await _researchService.deleteCitation(citation.id);
                          _showSuccessSnackBar('Citation deleted');
                          _loadData();
                        } catch (e) {
                          _showErrorSnackBar('Failed to delete citation');
                        }
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourcesStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Research Sources Statistics',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Total Sources',
                      _researchSources.length.toString(),
                      Icons.source,
                      AppTheme.primaryColor,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Verified',
                      _researchSources
                          .where((s) => s.isVerified)
                          .length
                          .toString(),
                      Icons.verified,
                      AppTheme.successColor,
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

  Widget _buildAddSourceCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Research Source',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _researchService.addResearchSource(
                      title: 'Sample Research Source',
                      url: 'https://example.com/source',
                      sourceType: 'academic',
                      author: 'Jane Smith',
                      description: 'A comprehensive study on learning methods',
                    );
                    _showSuccessSnackBar('Research source added successfully');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to add research source');
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Sample Source'),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final sources = _researchSources;
                    if (sources.isNotEmpty) {
                      await _researchService
                          .verifyResearchSource(sources.first.id);
                      _showSuccessSnackBar('Source verified');
                      _loadData();
                    } else {
                      _showErrorSnackBar('No sources to verify');
                    }
                  } catch (e) {
                    _showErrorSnackBar('Failed to verify source');
                  }
                },
                icon: const Icon(Icons.verified),
                label: const Text('Verify Source'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourcesListCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Research Sources List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_researchSources.isEmpty)
                const Center(
                  child:
                      Text('No research sources yet. Add some to get started!'),
                )
              else
                ..._researchSources.map(
                  (source) => ListTile(
                    title: Text(source.title),
                    subtitle: Text(
                        '${source.sourceType} - ${source.author ?? 'Unknown'}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (source.isVerified)
                          Icon(Icons.verified, color: AppTheme.successColor)
                        else
                          Icon(Icons.verified_user,
                              color: context.textSecondary),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            try {
                              await _researchService
                                  .deleteResearchSource(source.id);
                              _showSuccessSnackBar('Source deleted');
                              _loadData();
                            } catch (e) {
                              _showErrorSnackBar('Failed to delete source');
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBibliographyStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bibliography Statistics',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Bibliography Entries',
                      _bibliographyEntries.length.toString(),
                      Icons.library_books,
                      AppTheme.primaryColor,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'APA Style',
                      _bibliographyEntries
                          .where((b) => b.citationStyle == 'APA')
                          .length
                          .toString(),
                      Icons.style,
                      AppTheme.successColor,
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

  Widget _buildGenerateBibliographyCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Generate Bibliography',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final bibliography =
                        await _researchService.generateBibliography(
                      citationStyle: 'APA',
                    );
                    _showSuccessSnackBar(
                        'Bibliography generated with ${bibliography.length} entries');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to generate bibliography');
                  }
                },
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate Bibliography'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBibliographyListCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bibliography List',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_bibliographyEntries.isEmpty)
                const Center(
                  child: Text(
                      'No bibliography entries yet. Generate one to get started!'),
                )
              else
                ..._bibliographyEntries.map(
                  (entry) => ListTile(
                    title: Text(entry.citationStyle),
                    subtitle: Text(entry.formattedCitation),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () async {
                        try {
                          await _researchService
                              .deleteBibliographyEntry(entry.id);
                          _showSuccessSnackBar('Bibliography entry deleted');
                          _loadData();
                        } catch (e) {
                          _showErrorSnackBar(
                              'Failed to delete bibliography entry');
                        }
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResearchSettingsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Research Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Citation Style',
                  border: OutlineInputBorder(),
                ),
                initialValue: _settings.citationStyle,
                items: const [
                  DropdownMenuItem(value: 'APA', child: Text('APA')),
                  DropdownMenuItem(value: 'MLA', child: Text('MLA')),
                  DropdownMenuItem(value: 'Chicago', child: Text('Chicago')),
                  DropdownMenuItem(value: 'Harvard', child: Text('Harvard')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _settings = ResearchSettings(
                        citationStyle: value,
                        autoSave: _settings.autoSave,
                        enableSourceVerification:
                            _settings.enableSourceVerification,
                        enablePlagiarismCheck: _settings.enablePlagiarismCheck,
                        enableAutoCitation: _settings.enableAutoCitation,
                        enableResearchSuggestions:
                            _settings.enableResearchSuggestions,
                        enableSourceTracking: _settings.enableSourceTracking,
                        enableNoteTaking: _settings.enableNoteTaking,
                        enableHighlighting: _settings.enableHighlighting,
                        enableBookmarking: _settings.enableBookmarking,
                        lastUpdated: DateTime.now(),
                      );
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Auto Save'),
                subtitle: const Text('Automatically save research data'),
                value: _settings.autoSave,
                onChanged: (value) {
                  setState(() {
                    _settings = ResearchSettings(
                      citationStyle: _settings.citationStyle,
                      autoSave: value,
                      enableSourceVerification:
                          _settings.enableSourceVerification,
                      enablePlagiarismCheck: _settings.enablePlagiarismCheck,
                      enableAutoCitation: _settings.enableAutoCitation,
                      enableResearchSuggestions:
                          _settings.enableResearchSuggestions,
                      enableSourceTracking: _settings.enableSourceTracking,
                      enableNoteTaking: _settings.enableNoteTaking,
                      enableHighlighting: _settings.enableHighlighting,
                      enableBookmarking: _settings.enableBookmarking,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Source Verification'),
                subtitle: const Text('Verify research sources automatically'),
                value: _settings.enableSourceVerification,
                onChanged: (value) {
                  setState(() {
                    _settings = ResearchSettings(
                      citationStyle: _settings.citationStyle,
                      autoSave: _settings.autoSave,
                      enableSourceVerification: value,
                      enablePlagiarismCheck: _settings.enablePlagiarismCheck,
                      enableAutoCitation: _settings.enableAutoCitation,
                      enableResearchSuggestions:
                          _settings.enableResearchSuggestions,
                      enableSourceTracking: _settings.enableSourceTracking,
                      enableNoteTaking: _settings.enableNoteTaking,
                      enableHighlighting: _settings.enableHighlighting,
                      enableBookmarking: _settings.enableBookmarking,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Plagiarism Check'),
                subtitle: const Text('Check for plagiarism in content'),
                value: _settings.enablePlagiarismCheck,
                onChanged: (value) {
                  setState(() {
                    _settings = ResearchSettings(
                      citationStyle: _settings.citationStyle,
                      autoSave: _settings.autoSave,
                      enableSourceVerification:
                          _settings.enableSourceVerification,
                      enablePlagiarismCheck: value,
                      enableAutoCitation: _settings.enableAutoCitation,
                      enableResearchSuggestions:
                          _settings.enableResearchSuggestions,
                      enableSourceTracking: _settings.enableSourceTracking,
                      enableNoteTaking: _settings.enableNoteTaking,
                      enableHighlighting: _settings.enableHighlighting,
                      enableBookmarking: _settings.enableBookmarking,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlagiarismCheckCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Plagiarism Check',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Text to Check',
                  border: OutlineInputBorder(),
                  hintText: 'Enter text to check for plagiarism...',
                ),
                maxLines: 3,
                onSubmitted: (text) async {
                  if (text.isNotEmpty) {
                    final result = await _researchService.checkPlagiarism(text);
                    _showPlagiarismResult(result);
                  }
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  const sampleText =
                      'This is a sample text to check for plagiarism.';
                  final result =
                      await _researchService.checkPlagiarism(sampleText);
                  _showPlagiarismResult(result);
                },
                icon: const Icon(Icons.search),
                label: const Text('Check Sample Text'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResearchSuggestionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Research Suggestions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Research Topic',
                  border: OutlineInputBorder(),
                  hintText: 'Enter a topic to get research suggestions...',
                ),
                onSubmitted: (topic) async {
                  if (topic.isNotEmpty) {
                    final suggestions = await _researchService
                        .getResearchSuggestions(topic: topic);
                    _showResearchSuggestions(suggestions);
                  }
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  const sampleTopic = 'artificial intelligence in education';
                  final suggestions = await _researchService
                      .getResearchSuggestions(topic: sampleTopic);
                  _showResearchSuggestions(suggestions);
                },
                icon: const Icon(Icons.lightbulb),
                label: const Text('Get Sample Suggestions'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPlagiarismResult(PlagiarismCheckResult result) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Plagiarism Check Result'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Plagiarism Percentage: ${(result.plagiarismPercentage * 100).toStringAsFixed(1)}%'),
            Text('Is Plagiarized: ${result.isPlagiarized ? 'Yes' : 'No'}'),
            if (result.suggestions.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Suggestions:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              ...result.suggestions.map((suggestion) => Text('• $suggestion')),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showResearchSuggestions(List<ResearchSuggestion> suggestions) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Research Suggestions'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: suggestions.length,
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              return ListTile(
                title: Text(suggestion.title),
                subtitle: Text(suggestion.description),
                trailing: Text(
                    '${(suggestion.relevanceScore * 100).toStringAsFixed(0)}%'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

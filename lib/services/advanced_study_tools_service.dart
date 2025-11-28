import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../models/advanced_study_tools.dart';
import '../utils/logger.dart';

/// Advanced study tools service for citation management, research assistance, and source verification
class AdvancedStudyToolsService {
  factory AdvancedStudyToolsService() => _instance;
  AdvancedStudyToolsService._internal();
  static final AdvancedStudyToolsService _instance =
      AdvancedStudyToolsService._internal();

  late SharedPreferences _prefs;

  bool _isInitialized = false;
  List<Citation> _citations = [];
  List<ResearchSource> _researchSources = [];
  List<BibliographyEntry> _bibliographyEntries = [];
  ResearchSettings _researchSettings = ResearchSettings.defaultSettings();

  /// Initialize advanced study tools service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize SharedPreferences instance
      _prefs = await SharedPreferences.getInstance();

      // Load citations
      await _loadCitations();

      // Load research sources
      await _loadResearchSources();

      // Load bibliography entries
      await _loadBibliographyEntries();

      // Load research settings
      await _loadResearchSettings();

      _isInitialized = true;
      Logger.info('Advanced study tools service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing advanced study tools service: $e');
      rethrow;
    }
  }

  /// Load citations from storage
  Future<void> _loadCitations() async {
    try {
      final prefs = _prefs;
      final citationsJson = prefs.getString('citations');

      if (citationsJson != null) {
        final citationsList = json.decode(citationsJson) as List;
        _citations = citationsList
            .map((citation) => Citation.fromJson(citation))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading citations: $e');
    }
  }

  /// Load research sources from storage
  Future<void> _loadResearchSources() async {
    try {
      final prefs = _prefs;
      final sourcesJson = prefs.getString('research_sources');

      if (sourcesJson != null) {
        final sourcesList = json.decode(sourcesJson) as List;
        _researchSources = sourcesList
            .map((source) => ResearchSource.fromJson(source))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading research sources: $e');
    }
  }

  /// Load bibliography entries from storage
  Future<void> _loadBibliographyEntries() async {
    try {
      final prefs = _prefs;
      final bibliographyJson = prefs.getString('bibliography_entries');

      if (bibliographyJson != null) {
        final bibliographyList = json.decode(bibliographyJson) as List;
        _bibliographyEntries = bibliographyList
            .map((entry) => BibliographyEntry.fromJson(entry))
            .toList();
      }
    } catch (e) {
      Logger.error('Error loading bibliography entries: $e');
    }
  }

  /// Load research settings from storage
  Future<void> _loadResearchSettings() async {
    try {
      final prefs = _prefs;

      _researchSettings = ResearchSettings(
        citationStyle: prefs.getString('citation_style') ?? 'APA',
        autoSave: prefs.getBool('auto_save') ?? true,
        enableSourceVerification:
            prefs.getBool('enable_source_verification') ?? true,
        enablePlagiarismCheck:
            prefs.getBool('enable_plagiarism_check') ?? false,
        enableAutoCitation: prefs.getBool('enable_auto_citation') ?? true,
        enableResearchSuggestions:
            prefs.getBool('enable_research_suggestions') ?? true,
        enableSourceTracking: prefs.getBool('enable_source_tracking') ?? true,
        enableNoteTaking: prefs.getBool('enable_note_taking') ?? true,
        enableHighlighting: prefs.getBool('enable_highlighting') ?? true,
        enableBookmarking: prefs.getBool('enable_bookmarking') ?? true,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error loading research settings: $e');
    }
  }

  /// Save citations to storage
  Future<void> _saveCitations() async {
    try {
      final prefs = _prefs;
      final citationsJson =
          json.encode(_citations.map((c) => c.toJson()).toList());
      await prefs.setString('citations', citationsJson);
    } catch (e) {
      Logger.error('Error saving citations: $e');
    }
  }

  /// Save research sources to storage
  Future<void> _saveResearchSources() async {
    try {
      final prefs = _prefs;
      final sourcesJson =
          json.encode(_researchSources.map((s) => s.toJson()).toList());
      await prefs.setString('research_sources', sourcesJson);
    } catch (e) {
      Logger.error('Error saving research sources: $e');
    }
  }

  /// Save bibliography entries to storage
  Future<void> _saveBibliographyEntries() async {
    try {
      final prefs = _prefs;
      final bibliographyJson =
          json.encode(_bibliographyEntries.map((b) => b.toJson()).toList());
      await prefs.setString('bibliography_entries', bibliographyJson);
    } catch (e) {
      Logger.error('Error saving bibliography entries: $e');
    }
  }

  /// Save research settings to storage
  Future<void> _saveResearchSettings() async {
    try {
      final prefs = _prefs;

      await prefs.setString('citation_style', _researchSettings.citationStyle);
      await prefs.setBool('auto_save', _researchSettings.autoSave);
      await prefs.setBool('enable_source_verification',
          _researchSettings.enableSourceVerification);
      await prefs.setBool(
          'enable_plagiarism_check', _researchSettings.enablePlagiarismCheck);
      await prefs.setBool(
          'enable_auto_citation', _researchSettings.enableAutoCitation);
      await prefs.setBool('enable_research_suggestions',
          _researchSettings.enableResearchSuggestions);
      await prefs.setBool(
          'enable_source_tracking', _researchSettings.enableSourceTracking);
      await prefs.setBool(
          'enable_note_taking', _researchSettings.enableNoteTaking);
      await prefs.setBool(
          'enable_highlighting', _researchSettings.enableHighlighting);
      await prefs.setBool(
          'enable_bookmarking', _researchSettings.enableBookmarking);
    } catch (e) {
      Logger.error('Error saving research settings: $e');
    }
  }

  /// Add citation
  Future<Citation> addCitation({
    required String title,
    required String author,
    required String source,
    required String url,
    required String citationStyle,
    String? notes,
    String? tags,
  }) async {
    try {
      final citation = Citation(
        id: 'citation_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        author: author,
        source: source,
        url: url,
        citationStyle: citationStyle,
        notes: notes,
        tags: tags,
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      _citations.add(citation);
      await _saveCitations();

      Logger.info('Added citation: ${citation.id}');
      return citation;
    } catch (e) {
      Logger.error('Error adding citation: $e');
      rethrow;
    }
  }

  /// Get citations
  List<Citation> getCitations() {
    return List.unmodifiable(_citations);
  }

  /// Get citation by ID
  Citation? getCitation(String citationId) {
    try {
      return _citations.firstWhere((c) => c.id == citationId);
    } catch (e) {
      return null;
    }
  }

  /// Update citation
  Future<void> updateCitation({
    required String citationId,
    String? title,
    String? author,
    String? source,
    String? url,
    String? citationStyle,
    String? notes,
    String? tags,
  }) async {
    try {
      final index = _citations.indexWhere((c) => c.id == citationId);
      if (index == -1) {
        throw Exception('Citation not found: $citationId');
      }

      final citation = _citations[index];
      final updatedCitation = Citation(
        id: citation.id,
        title: title ?? citation.title,
        author: author ?? citation.author,
        source: source ?? citation.source,
        url: url ?? citation.url,
        citationStyle: citationStyle ?? citation.citationStyle,
        notes: notes ?? citation.notes,
        tags: tags ?? citation.tags,
        createdAt: citation.createdAt,
        lastUpdated: DateTime.now(),
      );

      _citations[index] = updatedCitation;
      await _saveCitations();

      Logger.info('Updated citation: $citationId');
    } catch (e) {
      Logger.error('Error updating citation: $e');
      rethrow;
    }
  }

  /// Delete citation
  Future<void> deleteCitation(String citationId) async {
    try {
      _citations.removeWhere((c) => c.id == citationId);
      await _saveCitations();
      Logger.info('Deleted citation: $citationId');
    } catch (e) {
      Logger.error('Error deleting citation: $e');
      rethrow;
    }
  }

  /// Add research source
  Future<ResearchSource> addResearchSource({
    required String title,
    required String url,
    required String sourceType,
    String? author,
    String? description,
    String? notes,
    String? tags,
  }) async {
    try {
      final source = ResearchSource(
        id: 'source_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        url: url,
        sourceType: sourceType,
        author: author,
        description: description,
        notes: notes,
        tags: tags,
        isVerified: false,
        reliabilityScore: 0.0,
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      _researchSources.add(source);
      await _saveResearchSources();

      Logger.info('Added research source: ${source.id}');
      return source;
    } catch (e) {
      Logger.error('Error adding research source: $e');
      rethrow;
    }
  }

  /// Get research sources
  List<ResearchSource> getResearchSources() {
    return List.unmodifiable(_researchSources);
  }

  /// Get research source by ID
  ResearchSource? getResearchSource(String sourceId) {
    try {
      return _researchSources.firstWhere((s) => s.id == sourceId);
    } catch (e) {
      return null;
    }
  }

  /// Verify research source with dynamic reliability scoring
  Future<void> verifyResearchSource(String sourceId) async {
    try {
      final index = _researchSources.indexWhere((s) => s.id == sourceId);
      if (index == -1) {
        throw Exception('Research source not found: $sourceId');
      }

      final source = _researchSources[index];

      // Calculate reliability score based on multiple factors
      double reliabilityScore = 0.5; // Base score

      // Factor 1: URL domain (.edu, .gov are more reliable)
      if (source.url.contains('.edu')) {
        reliabilityScore += 0.3;
      } else if (source.url.contains('.gov')) {
        reliabilityScore += 0.3;
      } else if (source.url.contains('.org')) {
        reliabilityScore += 0.1;
      }

      // Factor 2: Has author attribution
      if (source.author != null && source.author!.isNotEmpty) {
        reliabilityScore += 0.1;
      }

      // Factor 3: Has description
      if (source.description != null && source.description!.isNotEmpty) {
        reliabilityScore += 0.05;
      }

      // Factor 4: Academic source type
      if (source.sourceType == 'academic' || source.sourceType == 'journal') {
        reliabilityScore += 0.05;
      }

      // Ensure score is between 0 and 1
      reliabilityScore = reliabilityScore.clamp(0.0, 1.0);

      final updatedSource = ResearchSource(
        id: source.id,
        title: source.title,
        url: source.url,
        sourceType: source.sourceType,
        author: source.author,
        description: source.description,
        notes: source.notes,
        tags: source.tags,
        isVerified: true,
        reliabilityScore: reliabilityScore,
        createdAt: source.createdAt,
        lastUpdated: DateTime.now(),
      );

      _researchSources[index] = updatedSource;
      await _saveResearchSources();

      Logger.info(
          'Verified research source: $sourceId with reliability score: $reliabilityScore');
    } catch (e) {
      Logger.error('Error verifying research source: $e');
      rethrow;
    }
  }

  /// Delete research source
  Future<void> deleteResearchSource(String sourceId) async {
    try {
      _researchSources.removeWhere((s) => s.id == sourceId);
      await _saveResearchSources();
      Logger.info('Deleted research source: $sourceId');
    } catch (e) {
      Logger.error('Error deleting research source: $e');
      rethrow;
    }
  }

  /// Generate bibliography
  Future<List<BibliographyEntry>> generateBibliography({
    required String citationStyle,
    List<String>? sourceIds,
  }) async {
    try {
      final bibliography = <BibliographyEntry>[];

      // Get sources to include
      final sources = sourceIds != null
          ? _researchSources.where((s) => sourceIds.contains(s.id)).toList()
          : _researchSources;

      // Generate bibliography entries
      for (final source in sources) {
        final entry = BibliographyEntry(
          id: 'bib_${DateTime.now().millisecondsSinceEpoch}_${source.id}',
          sourceId: source.id,
          citationStyle: citationStyle,
          formattedCitation: _formatCitation(source, citationStyle),
          createdAt: DateTime.now(),
        );

        bibliography.add(entry);
      }

      _bibliographyEntries.addAll(bibliography);
      await _saveBibliographyEntries();

      Logger.info('Generated bibliography with ${bibliography.length} entries');
      return bibliography;
    } catch (e) {
      Logger.error('Error generating bibliography: $e');
      rethrow;
    }
  }

  /// Format citation based on style
  String _formatCitation(ResearchSource source, String citationStyle) {
    switch (citationStyle.toLowerCase()) {
      case 'apa':
        return '${source.author ?? 'Unknown'}. (${source.createdAt.year}). ${source.title}. Retrieved from ${source.url}';
      case 'mla':
        return '${source.author ?? 'Unknown'}. "${source.title}." ${source.url}. ${source.createdAt.day} ${_getMonthName(source.createdAt.month)} ${source.createdAt.year}.';
      case 'chicago':
        return '${source.author ?? 'Unknown'}. "${source.title}." ${source.url}. Accessed ${source.createdAt.day} ${_getMonthName(source.createdAt.month)} ${source.createdAt.year}.';
      default:
        return '${source.author ?? 'Unknown'}. ${source.title}. ${source.url}';
    }
  }

  /// Get month name
  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month - 1];
  }

  /// Get bibliography entries
  List<BibliographyEntry> getBibliographyEntries() {
    return List.unmodifiable(_bibliographyEntries);
  }

  /// Delete bibliography entry
  Future<void> deleteBibliographyEntry(String entryId) async {
    try {
      _bibliographyEntries.removeWhere((b) => b.id == entryId);
      await _saveBibliographyEntries();
      Logger.info('Deleted bibliography entry: $entryId');
    } catch (e) {
      Logger.error('Error deleting bibliography entry: $e');
      rethrow;
    }
  }

  /// Search research sources
  List<ResearchSource> searchResearchSources(String query) {
    try {
      final lowerQuery = query.toLowerCase();
      return _researchSources.where((source) {
        return source.title.toLowerCase().contains(lowerQuery) ||
            (source.author?.toLowerCase().contains(lowerQuery) ?? false) ||
            (source.description?.toLowerCase().contains(lowerQuery) ?? false) ||
            (source.tags?.toLowerCase().contains(lowerQuery) ?? false);
      }).toList();
    } catch (e) {
      Logger.error('Error searching research sources: $e');
      return [];
    }
  }

  /// Get research suggestions from Firestore
  Future<List<ResearchSuggestion>> getResearchSuggestions({
    required String topic,
    int limit = 10,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Query research suggestions from Firestore
      final querySnapshot = await firestore
          .collection('research_suggestions')
          .where('topic', isEqualTo: topic.toLowerCase())
          .orderBy('relevanceScore', descending: true)
          .limit(limit)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs
            .map((doc) => ResearchSuggestion.fromJson(doc.data()))
            .toList();
      }

      // If no suggestions found for exact topic, try broader search
      final broadQuerySnapshot = await firestore
          .collection('research_suggestions')
          .orderBy('relevanceScore', descending: true)
          .limit(limit)
          .get();

      if (broadQuerySnapshot.docs.isNotEmpty) {
        // Filter results that contain the topic keyword
        final filtered = broadQuerySnapshot.docs
            .where((doc) {
              final data = doc.data();
              final title = (data['title'] as String? ?? '').toLowerCase();
              final description =
                  (data['description'] as String? ?? '').toLowerCase();
              final topicLower = topic.toLowerCase();
              return title.contains(topicLower) ||
                  description.contains(topicLower);
            })
            .map((doc) => ResearchSuggestion.fromJson(doc.data()))
            .toList();

        if (filtered.isNotEmpty) {
          return filtered.take(limit).toList();
        }
      }

      // If still no results, create a default suggestion based on the topic
      return [
        ResearchSuggestion(
          id: 'suggestion_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Research Resources for $topic',
          description:
              'Explore comprehensive materials and academic resources related to $topic',
          url:
              'https://scholar.google.com/scholar?q=${Uri.encodeComponent(topic)}',
          sourceType: 'academic',
          relevanceScore: 0.7,
          createdAt: DateTime.now(),
        ),
      ];
    } catch (e) {
      Logger.error('Error getting research suggestions: $e');
      return [];
    }
  }

  /// Check plagiarism against stored sources and user's own work
  Future<PlagiarismCheckResult> checkPlagiarism(String text) async {
    try {
      if (text.trim().isEmpty) {
        return PlagiarismCheckResult(
          id: 'plagiarism_check_${DateTime.now().millisecondsSinceEpoch}',
          text: text,
          plagiarismPercentage: 0.0,
          isPlagiarized: false,
          matches: [],
          suggestions: ['Text is empty'],
          checkedAt: DateTime.now(),
        );
      }

      final firestore = FirebaseFirestore.instance;
      final matches = <PlagiarismMatch>[];

      // Check against research sources in Firestore
      final sourcesSnapshot =
          await firestore.collection('research_sources').limit(100).get();

      // Simple text similarity check
      final textWords = text.toLowerCase().split(RegExp(r'\W+'));
      final uniqueWords = textWords.toSet();

      for (final doc in sourcesSnapshot.docs) {
        final data = doc.data();
        final sourceText =
            '${data['description'] ?? ''} ${data['notes'] ?? ''}'.toLowerCase();
        final sourceWords = sourceText.split(RegExp(r'\W+'));

        // Calculate similarity based on common words
        final commonWords = uniqueWords.intersection(sourceWords.toSet());
        final similarity = uniqueWords.isEmpty
            ? 0.0
            : (commonWords.length / uniqueWords.length);

        if (similarity > 0.3) {
          final matchedWords = commonWords.take(10).toList();
          final matchedPhrase = matchedWords.join(' ');

          // Find approximate position in text
          int startIndex = 0;
          int endIndex = matchedPhrase.length;

          matches.add(
            PlagiarismMatch(
              source: data['title'] ?? 'Unknown Source',
              url: data['url'] ?? '',
              similarity: similarity,
              startIndex: startIndex,
              endIndex: endIndex,
              matchedText: matchedPhrase,
            ),
          );
        }
      }

      // Calculate overall plagiarism percentage
      final plagiarismPercentage = matches.isEmpty
          ? 0.0
          : (matches.map((m) => m.similarity).reduce((a, b) => a > b ? a : b) *
              100);

      final isPlagiarized = plagiarismPercentage > 30.0;

      final suggestions = <String>[];
      if (isPlagiarized) {
        suggestions.add('High similarity detected with existing sources');
        suggestions.add('Consider rephrasing or adding proper citations');
        suggestions.add('Review matched sources for accuracy');
      } else if (plagiarismPercentage > 10.0) {
        suggestions
            .add('Some similarity detected - consider reviewing sources');
      } else {
        suggestions.add('Text appears to be original');
      }

      return PlagiarismCheckResult(
        id: 'plagiarism_check_${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        plagiarismPercentage: plagiarismPercentage,
        isPlagiarized: isPlagiarized,
        matches: matches,
        suggestions: suggestions,
        checkedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error checking plagiarism: $e');
      return PlagiarismCheckResult.empty();
    }
  }

  /// Update research settings
  Future<void> updateResearchSettings(ResearchSettings settings) async {
    try {
      _researchSettings = settings;
      await _saveResearchSettings();
    } catch (e) {
      Logger.error('Error updating research settings: $e');
      rethrow;
    }
  }

  /// Save research settings (alias for updateResearchSettings for Map input)
  Future<void> saveResearchSettings(Map<String, dynamic> settingsMap) async {
    try {
      _researchSettings = ResearchSettings(
        citationStyle: settingsMap['citationStyle'] as String? ??
            _researchSettings.citationStyle,
        autoSave:
            settingsMap['autoSave'] as bool? ?? _researchSettings.autoSave,
        enableSourceVerification:
            settingsMap['enableSourceVerification'] as bool? ??
                _researchSettings.enableSourceVerification,
        enablePlagiarismCheck: settingsMap['enablePlagiarismCheck'] as bool? ??
            _researchSettings.enablePlagiarismCheck,
        enableAutoCitation: settingsMap['enableAutoCitation'] as bool? ??
            _researchSettings.enableAutoCitation,
        enableResearchSuggestions:
            settingsMap['enableResearchSuggestions'] as bool? ??
                _researchSettings.enableResearchSuggestions,
        enableSourceTracking: settingsMap['enableSourceTracking'] as bool? ??
            _researchSettings.enableSourceTracking,
        enableNoteTaking: settingsMap['enableNoteTaking'] as bool? ??
            _researchSettings.enableNoteTaking,
        enableHighlighting: settingsMap['enableHighlighting'] as bool? ??
            _researchSettings.enableHighlighting,
        enableBookmarking: settingsMap['enableBookmarking'] as bool? ??
            _researchSettings.enableBookmarking,
        lastUpdated: DateTime.now(),
      );
      await _saveResearchSettings();
    } catch (e) {
      Logger.error('Error saving research settings: $e');
      rethrow;
    }
  }

  /// Generate AI summary for research paper/source
  Future<Map<String, dynamic>> generateAISummary({
    required String title,
    required String content,
    String? abstract,
  }) async {
    try {
      // Basic AI summary generation using keyword extraction and summarization
      final words = content.split(RegExp(r'\s+'));
      final totalWords = words.length;

      // Extract key sentences (first sentence of each paragraph)
      final paragraphs = content.split(RegExp(r'\n\n+'));
      final keySentences = paragraphs
          .map((p) => p.split(RegExp(r'[.!?]+')).first.trim())
          .where((s) => s.length > 20)
          .take(5)
          .toList();

      // Extract keywords (frequent meaningful words)
      final wordFrequency = <String, int>{};
      final stopWords = {
        'the',
        'a',
        'an',
        'and',
        'or',
        'but',
        'in',
        'on',
        'at',
        'to',
        'for',
        'of',
        'with',
        'by',
        'from',
        'is',
        'are',
        'was',
        'were',
        'be',
        'been',
        'being',
        'have',
        'has',
        'had',
        'do',
        'does',
        'did',
        'will',
        'would',
        'could',
        'should',
        'this',
        'that',
        'these',
        'those',
        'it',
        'its'
      };

      for (final word in words) {
        final cleaned = word.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
        if (cleaned.length > 3 && !stopWords.contains(cleaned)) {
          wordFrequency[cleaned] = (wordFrequency[cleaned] ?? 0) + 1;
        }
      }

      final sortedWords = wordFrequency.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topKeywords = sortedWords.take(10).map((e) => e.key).toList();

      // Generate summary
      final summary =
          abstract?.isNotEmpty == true ? abstract! : keySentences.join('. ');

      // Estimate reading time (average 200 words per minute)
      final readingTimeMinutes = (totalWords / 200).ceil();

      return {
        'title': title,
        'summary': summary,
        'keywords': topKeywords,
        'wordCount': totalWords,
        'readingTimeMinutes': readingTimeMinutes,
        'keySentences': keySentences,
        'generatedAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Error generating AI summary: $e');
      return {
        'title': title,
        'summary': 'Unable to generate summary',
        'keywords': <String>[],
        'wordCount': 0,
        'readingTimeMinutes': 0,
        'keySentences': <String>[],
        'generatedAt': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Get research settings
  ResearchSettings getResearchSettings() {
    return _researchSettings;
  }

  /// Get research statistics
  ResearchStatistics getResearchStatistics() {
    return ResearchStatistics(
      totalCitations: _citations.length,
      totalSources: _researchSources.length,
      verifiedSources: _researchSources.where((s) => s.isVerified).length,
      bibliographyEntries: _bibliographyEntries.length,
      averageReliabilityScore: _researchSources.isNotEmpty
          ? _researchSources
                  .map((s) => s.reliabilityScore)
                  .reduce((a, b) => a + b) /
              _researchSources.length
          : 0.0,
      lastUpdated: DateTime.now(),
    );
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
}

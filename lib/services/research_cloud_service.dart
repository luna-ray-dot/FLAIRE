import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/advanced_study_tools.dart';
import '../utils/logger.dart';
import '../utils/research_validator.dart';

/// Enterprise Cloud-based Research Service using Firebase Firestore
///
/// Production-grade features:
/// - Input validation and sanitization
/// - XSS/injection prevention
/// - Rate limiting protection
/// - Comprehensive error handling
/// - Real-time synchronization
/// - Offline support ready
class ResearchCloudService {
  factory ResearchCloudService() => _instance;
  ResearchCloudService._internal();
  static final ResearchCloudService _instance =
      ResearchCloudService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ResearchValidator _validator = ResearchValidator();

  // Rate limiting: track operations per user
  final Map<String, List<DateTime>> _operationTimestamps = {};
  static const int _maxOperationsPerMinute = 60;

  /// Check rate limit for user
  bool _checkRateLimit(String userId) {
    final now = DateTime.now();
    final oneMinuteAgo = now.subtract(const Duration(minutes: 1));

    // Clean old timestamps
    _operationTimestamps[userId] = (_operationTimestamps[userId] ?? [])
        .where((t) => t.isAfter(oneMinuteAgo))
        .toList();

    // Check limit
    if ((_operationTimestamps[userId]?.length ?? 0) >=
        _maxOperationsPerMinute) {
      Logger.warning('Rate limit exceeded for user: $userId');
      return false;
    }

    // Record this operation
    _operationTimestamps[userId] = [
      ...(_operationTimestamps[userId] ?? []),
      now,
    ];

    return true;
  }

  /// Validate user ID
  bool _isValidUserId(String userId) {
    return userId.isNotEmpty &&
        userId.length <= 128 &&
        RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(userId);
  }

  /// ========== CITATIONS ==========

  /// Add citation to cloud with validation
  Future<Citation> addCitation({
    required String userId,
    required String title,
    required String author,
    required String source,
    required String url,
    required String citationStyle,
    String? notes,
    String? tags,
  }) async {
    // Validate user ID
    if (!_isValidUserId(userId)) {
      throw ArgumentError('Invalid user ID');
    }

    // Check rate limit
    if (!_checkRateLimit(userId)) {
      throw StateError('Rate limit exceeded. Please try again later.');
    }

    // Validate all inputs
    final validation = _validator.validateCitation(
      title: title,
      author: author,
      source: source,
      url: url,
      citationStyle: citationStyle,
      notes: notes,
      tags: tags,
    );

    if (!_validator.allValid(validation)) {
      final error = _validator.getFirstError(validation);
      throw ArgumentError('Validation failed: $error');
    }

    // Get sanitized values
    final sanitized = _validator.getSanitizedValues(validation);

    try {
      final citation = Citation(
        id: '', // Firestore will generate
        title: sanitized['title'] ?? title,
        author: sanitized['author'] ?? author,
        source: sanitized['source'] ?? source,
        url: sanitized['url'] ?? url,
        citationStyle: sanitized['citationStyle'] ?? citationStyle,
        notes: sanitized['notes'],
        tags: sanitized['tags'],
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('user_citations')
          .doc(userId)
          .collection('citations')
          .add(citation.toJson());

      final savedCitation = citation.copyWith(id: docRef.id);

      Logger.info('Citation added to cloud: ${docRef.id}');
      return savedCitation;
    } catch (e) {
      Logger.error('Error adding citation to cloud: $e');
      rethrow;
    }
  }

  /// Get citations stream (real-time updates)
  Stream<List<Citation>> watchCitations(String userId) {
    return _firestore
        .collection('user_citations')
        .doc(userId)
        .collection('citations')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Citation.fromJson({...data, 'id': doc.id});
      }).toList();
    });
  }

  /// Get citations (one-time fetch)
  Future<List<Citation>> getCitations(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_citations')
          .doc(userId)
          .collection('citations')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Citation.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      Logger.error('Error getting citations: $e');
      return [];
    }
  }

  /// Update citation
  Future<void> updateCitation({
    required String userId,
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
      final updateData = <String, dynamic>{
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      if (title != null) updateData['title'] = title;
      if (author != null) updateData['author'] = author;
      if (source != null) updateData['source'] = source;
      if (url != null) updateData['url'] = url;
      if (citationStyle != null) updateData['citationStyle'] = citationStyle;
      if (notes != null) updateData['notes'] = notes;
      if (tags != null) updateData['tags'] = tags;

      await _firestore
          .collection('user_citations')
          .doc(userId)
          .collection('citations')
          .doc(citationId)
          .update(updateData);

      Logger.info('Citation updated: $citationId');
    } catch (e) {
      Logger.error('Error updating citation: $e');
      rethrow;
    }
  }

  /// Delete citation
  Future<void> deleteCitation({
    required String userId,
    required String citationId,
  }) async {
    try {
      await _firestore
          .collection('user_citations')
          .doc(userId)
          .collection('citations')
          .doc(citationId)
          .delete();

      Logger.info('Citation deleted: $citationId');
    } catch (e) {
      Logger.error('Error deleting citation: $e');
      rethrow;
    }
  }

  /// ========== RESEARCH SOURCES ==========

  /// Add research source
  Future<ResearchSource> addResearchSource({
    required String userId,
    required String title,
    required String url,
    required String sourceType,
    String? author,
    String? description,
    String? notes,
    String? tags,
    bool? isVerified,
    double? reliabilityScore,
  }) async {
    try {
      final source = ResearchSource(
        id: '',
        title: title,
        url: url,
        sourceType: sourceType,
        author: author,
        description: description,
        notes: notes,
        tags: tags,
        isVerified: isVerified ?? false,
        reliabilityScore: reliabilityScore ?? 0.5,
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('user_research_sources')
          .doc(userId)
          .collection('sources')
          .add(source.toJson());

      final savedSource = source.copyWith(id: docRef.id);

      Logger.info('Research source added to cloud: ${docRef.id}');
      return savedSource;
    } catch (e) {
      Logger.error('Error adding research source to cloud: $e');
      rethrow;
    }
  }

  /// Get research sources stream
  Stream<List<ResearchSource>> watchResearchSources(String userId) {
    return _firestore
        .collection('user_research_sources')
        .doc(userId)
        .collection('sources')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ResearchSource.fromJson({...data, 'id': doc.id});
      }).toList();
    });
  }

  /// Get research sources
  Future<List<ResearchSource>> getResearchSources(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_research_sources')
          .doc(userId)
          .collection('sources')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ResearchSource.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      Logger.error('Error getting research sources: $e');
      return [];
    }
  }

  /// Get sources (alias for getResearchSources)
  Future<List<ResearchSource>> getSources(String userId) async {
    return getResearchSources(userId);
  }

  /// Update research source
  Future<void> updateResearchSource({
    required String userId,
    required String sourceId,
    String? title,
    String? url,
    String? sourceType,
    String? author,
    String? description,
    String? notes,
    String? tags,
    bool? isVerified,
    double? reliabilityScore,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      if (title != null) updateData['title'] = title;
      if (url != null) updateData['url'] = url;
      if (sourceType != null) updateData['sourceType'] = sourceType;
      if (author != null) updateData['author'] = author;
      if (description != null) updateData['description'] = description;
      if (notes != null) updateData['notes'] = notes;
      if (tags != null) updateData['tags'] = tags;
      if (isVerified != null) updateData['isVerified'] = isVerified;
      if (reliabilityScore != null) {
        updateData['reliabilityScore'] = reliabilityScore;
      }

      await _firestore
          .collection('user_research_sources')
          .doc(userId)
          .collection('sources')
          .doc(sourceId)
          .update(updateData);

      Logger.info('Research source updated: $sourceId');
    } catch (e) {
      Logger.error('Error updating research source: $e');
      rethrow;
    }
  }

  /// Delete research source
  Future<void> deleteResearchSource({
    required String userId,
    required String sourceId,
  }) async {
    try {
      await _firestore
          .collection('user_research_sources')
          .doc(userId)
          .collection('sources')
          .doc(sourceId)
          .delete();

      Logger.info('Research source deleted: $sourceId');
    } catch (e) {
      Logger.error('Error deleting research source: $e');
      rethrow;
    }
  }

  /// Delete source (alias for deleteResearchSource)
  Future<void> deleteSource({
    required String userId,
    required String sourceId,
  }) async {
    return deleteResearchSource(userId: userId, sourceId: sourceId);
  }

  /// Update source (alias for updateResearchSource)
  Future<void> updateSource({
    required String userId,
    required String sourceId,
    String? title,
    String? url,
    String? sourceType,
    String? author,
    String? description,
    String? notes,
    String? tags,
    bool? isVerified,
    double? reliabilityScore,
  }) async {
    return updateResearchSource(
      userId: userId,
      sourceId: sourceId,
      title: title,
      url: url,
      sourceType: sourceType,
      author: author,
      description: description,
      notes: notes,
      tags: tags,
      isVerified: isVerified,
      reliabilityScore: reliabilityScore,
    );
  }

  /// Add source (alias for addResearchSource)
  Future<ResearchSource> addSource({
    required String userId,
    required String title,
    required String url,
    required String sourceType,
    String? author,
    String? description,
    String? notes,
    String? tags,
    bool? isVerified,
    double? reliabilityScore,
  }) async {
    return addResearchSource(
      userId: userId,
      title: title,
      url: url,
      sourceType: sourceType,
      author: author,
      description: description,
      notes: notes,
      tags: tags,
      isVerified: isVerified,
      reliabilityScore: reliabilityScore,
    );
  }

  /// ========== BIBLIOGRAPHY ==========

  /// Add bibliography entry
  Future<BibliographyEntry> addBibliographyEntry({
    required String userId,
    String? sourceId,
    String? formattedCitation,
    String? citationStyle,
    String? title,
    String? author,
    String? source,
    int? year,
    String? url,
  }) async {
    try {
      // Generate formatted citation if not provided
      final formatted = formattedCitation ??
          _formatBibliographyEntry(
            title: title ?? '',
            author: author ?? '',
            source: source,
            year: year,
            url: url,
            style: citationStyle ?? 'APA',
          );

      final entry = BibliographyEntry(
        id: '',
        sourceId: sourceId ?? '',
        formattedCitation: formatted,
        citationStyle: citationStyle ?? 'APA',
        title: title ?? '',
        author: author ?? '',
        source: source,
        year: year,
        url: url,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('user_bibliography')
          .doc(userId)
          .collection('entries')
          .add(entry.toJson());

      final savedEntry = entry.copyWith(id: docRef.id);

      Logger.info('Bibliography entry added to cloud: ${docRef.id}');
      return savedEntry;
    } catch (e) {
      Logger.error('Error adding bibliography entry to cloud: $e');
      rethrow;
    }
  }

  /// Format bibliography entry based on style
  String _formatBibliographyEntry({
    required String title,
    required String author,
    String? source,
    int? year,
    String? url,
    required String style,
  }) {
    final yearStr = year?.toString() ?? DateTime.now().year.toString();
    final sourceStr = source ?? '';
    final urlStr = url ?? '';

    switch (style.toUpperCase()) {
      case 'APA':
        return '$author ($yearStr). $title. $sourceStr. $urlStr';
      case 'MLA':
        return '$author. "$title." $sourceStr, $yearStr. $urlStr.';
      case 'CHICAGO':
        return '$author. "$title." $sourceStr. Accessed ${DateTime.now().year}. $urlStr.';
      case 'HARVARD':
        return '$author ($yearStr). $title. $sourceStr. Available at: $urlStr.';
      case 'IEEE':
        return '[$yearStr] $author, "$title," $sourceStr. $urlStr';
      default:
        return '$author. $title. $sourceStr. $urlStr';
    }
  }

  /// Get bibliography entries stream
  Stream<List<BibliographyEntry>> watchBibliographyEntries(String userId) {
    return _firestore
        .collection('user_bibliography')
        .doc(userId)
        .collection('entries')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return BibliographyEntry.fromJson({...data, 'id': doc.id});
      }).toList();
    });
  }

  /// Get bibliography entries
  Future<List<BibliographyEntry>> getBibliographyEntries(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_bibliography')
          .doc(userId)
          .collection('entries')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return BibliographyEntry.fromJson({...data, 'id': doc.id});
      }).toList();
    } catch (e) {
      Logger.error('Error getting bibliography entries: $e');
      return [];
    }
  }

  /// Get bibliography (alias for getBibliographyEntries)
  Future<List<BibliographyEntry>> getBibliography(String userId) async {
    return getBibliographyEntries(userId);
  }

  /// Update bibliography entry
  Future<void> updateBibliographyEntry({
    required String userId,
    required String entryId,
    String? formattedCitation,
    String? citationStyle,
    String? title,
    String? author,
    String? source,
    int? year,
    String? url,
  }) async {
    try {
      final updateData = <String, dynamic>{};

      if (formattedCitation != null) {
        updateData['formattedCitation'] = formattedCitation;
      }
      if (citationStyle != null) updateData['citationStyle'] = citationStyle;
      if (title != null) updateData['title'] = title;
      if (author != null) updateData['author'] = author;
      if (source != null) updateData['source'] = source;
      if (year != null) updateData['year'] = year;
      if (url != null) updateData['url'] = url;

      await _firestore
          .collection('user_bibliography')
          .doc(userId)
          .collection('entries')
          .doc(entryId)
          .update(updateData);

      Logger.info('Bibliography entry updated: $entryId');
    } catch (e) {
      Logger.error('Error updating bibliography entry: $e');
      rethrow;
    }
  }

  /// Generate bibliography from all citations
  Future<List<BibliographyEntry>> generateBibliographyFromCitations(
      String userId) async {
    try {
      // Get all citations
      final citations = await getCitations(userId);
      if (citations.isEmpty) return [];

      final entries = <BibliographyEntry>[];
      final settings = await getResearchSettings(userId);

      for (final citation in citations) {
        final formatted = _formatCitation(citation, settings.citationStyle);

        final entry = await addBibliographyEntry(
          userId: userId,
          sourceId: citation.id,
          formattedCitation: formatted,
          citationStyle: settings.citationStyle,
        );

        entries.add(entry);
      }

      Logger.info(
          'Generated ${entries.length} bibliography entries from citations');
      return entries;
    } catch (e) {
      Logger.error('Error generating bibliography from citations: $e');
      return [];
    }
  }

  /// Get research suggestions based on user's research history
  Future<List<ResearchSuggestion>> getResearchSuggestions(String userId) async {
    try {
      // Get user's citations and sources to find common topics
      final citations = await getCitations(userId);
      final sources = await getResearchSources(userId);

      // Extract topics from user's research
      final topics = <String>{};
      for (final citation in citations) {
        topics.addAll(_extractKeywords(citation.title));
      }
      for (final source in sources) {
        topics.addAll(_extractKeywords(source.title));
      }

      // Query global suggestions based on topics
      final suggestions = <ResearchSuggestion>[];

      // Get from global research suggestions collection
      final globalSnapshot = await _firestore
          .collection('research_suggestions')
          .orderBy('relevanceScore', descending: true)
          .limit(20)
          .get();

      for (final doc in globalSnapshot.docs) {
        final data = doc.data();
        final title = (data['title'] as String? ?? '').toLowerCase();
        final description =
            (data['description'] as String? ?? '').toLowerCase();

        // Check if suggestion matches any user topic
        final isRelevant = topics.any((topic) =>
            title.contains(topic.toLowerCase()) ||
            description.contains(topic.toLowerCase()));

        if (isRelevant || suggestions.length < 5) {
          suggestions.add(ResearchSuggestion.fromJson({...data, 'id': doc.id}));
        }
      }

      // If no suggestions found, create default ones
      if (suggestions.isEmpty) {
        suggestions.addAll([
          ResearchSuggestion(
            id: 'default_1',
            title: 'Academic Research Best Practices',
            description:
                'Learn about effective research methodologies and academic writing',
            url: 'https://scholar.google.com',
            sourceType: 'academic',
            relevanceScore: 0.8,
            createdAt: DateTime.now(),
          ),
          ResearchSuggestion(
            id: 'default_2',
            title: 'Citation Management Guide',
            description:
                'Master different citation styles including APA, MLA, and Chicago',
            url: 'https://www.citationmachine.net',
            sourceType: 'guide',
            relevanceScore: 0.7,
            createdAt: DateTime.now(),
          ),
        ]);
      }

      return suggestions;
    } catch (e) {
      Logger.error('Error getting research suggestions: $e');
      return [];
    }
  }

  /// Extract keywords from text for suggestion matching
  Set<String> _extractKeywords(String text) {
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
      'should'
    };

    return text
        .toLowerCase()
        .split(RegExp(r'\W+'))
        .where((word) => word.length > 3 && !stopWords.contains(word))
        .toSet();
  }

  /// Delete bibliography entry
  Future<void> deleteBibliographyEntry({
    required String userId,
    required String entryId,
  }) async {
    try {
      await _firestore
          .collection('user_bibliography')
          .doc(userId)
          .collection('entries')
          .doc(entryId)
          .delete();

      Logger.info('Bibliography entry deleted: $entryId');
    } catch (e) {
      Logger.error('Error deleting bibliography entry: $e');
      rethrow;
    }
  }

  /// Generate bibliography from citations
  Future<List<BibliographyEntry>> generateBibliography({
    required String userId,
    required List<String> citationIds,
    required String citationStyle,
  }) async {
    try {
      final entries = <BibliographyEntry>[];

      for (final citationId in citationIds) {
        // Get citation
        final citationDoc = await _firestore
            .collection('user_citations')
            .doc(userId)
            .collection('citations')
            .doc(citationId)
            .get();

        if (!citationDoc.exists) continue;

        final citation =
            Citation.fromJson({...citationDoc.data()!, 'id': citationDoc.id});

        // Format citation based on style
        final formatted = _formatCitation(citation, citationStyle);

        // Create bibliography entry
        final entry = await addBibliographyEntry(
          userId: userId,
          sourceId: citationId,
          formattedCitation: formatted,
          citationStyle: citationStyle,
        );

        entries.add(entry);
      }

      Logger.info('Generated ${entries.length} bibliography entries');
      return entries;
    } catch (e) {
      Logger.error('Error generating bibliography: $e');
      return [];
    }
  }

  /// Format citation based on style
  String _formatCitation(Citation citation, String style) {
    switch (style.toUpperCase()) {
      case 'APA':
        return '${citation.author}. ${citation.title}. ${citation.source}. Retrieved from ${citation.url}';
      case 'MLA':
        return '${citation.author}. "${citation.title}." ${citation.source}, ${citation.url}.';
      case 'CHICAGO':
        return '${citation.author}. "${citation.title}." ${citation.source}. Accessed ${DateTime.now().year}. ${citation.url}.';
      case 'HARVARD':
        return '${citation.author} (${DateTime.now().year}). ${citation.title}. ${citation.source}. Available at: ${citation.url}.';
      default:
        return '${citation.author}. ${citation.title}. ${citation.source}. ${citation.url}';
    }
  }

  /// ========== RESEARCH SETTINGS ==========

  /// Save research settings
  Future<void> saveResearchSettings({
    required String userId,
    required ResearchSettings settings,
  }) async {
    try {
      await _firestore
          .collection('user_research_settings')
          .doc(userId)
          .set(settings.toJson(), SetOptions(merge: true));

      Logger.info('Research settings saved to cloud');
    } catch (e) {
      Logger.error('Error saving research settings: $e');
      rethrow;
    }
  }

  /// Get research settings
  Future<ResearchSettings> getResearchSettings(String userId) async {
    try {
      final doc = await _firestore
          .collection('user_research_settings')
          .doc(userId)
          .get();

      if (doc.exists) {
        return ResearchSettings.fromJson(doc.data()!);
      }

      return ResearchSettings.defaultSettings();
    } catch (e) {
      Logger.error('Error getting research settings: $e');
      return ResearchSettings.defaultSettings();
    }
  }

  /// Watch research settings stream
  Stream<ResearchSettings> watchResearchSettings(String userId) {
    return _firestore
        .collection('user_research_settings')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return ResearchSettings.fromJson(doc.data()!);
      }
      return ResearchSettings.defaultSettings();
    });
  }

  /// ========== MIGRATION ==========

  /// Migrate local data to cloud
  Future<void> migrateLocalToCloud({
    required String userId,
    required List<Citation> localCitations,
    required List<ResearchSource> localSources,
    required List<BibliographyEntry> localEntries,
    required ResearchSettings localSettings,
  }) async {
    try {
      Logger.info('Starting migration to cloud...');

      // Migrate citations
      for (final citation in localCitations) {
        await addCitation(
          userId: userId,
          title: citation.title,
          author: citation.author,
          source: citation.source,
          url: citation.url,
          citationStyle: citation.citationStyle,
          notes: citation.notes,
          tags: citation.tags,
        );
      }

      // Migrate research sources
      for (final source in localSources) {
        await addResearchSource(
          userId: userId,
          title: source.title,
          url: source.url,
          sourceType: source.sourceType,
          author: source.author,
          description: source.description,
          notes: source.notes,
          tags: source.tags,
          isVerified: source.isVerified,
          reliabilityScore: source.reliabilityScore,
        );
      }

      // Migrate bibliography entries
      for (final entry in localEntries) {
        await addBibliographyEntry(
          userId: userId,
          sourceId: entry.sourceId,
          formattedCitation: entry.formattedCitation,
          citationStyle: entry.citationStyle,
        );
      }

      // Migrate settings
      await saveResearchSettings(userId: userId, settings: localSettings);

      Logger.info('Migration to cloud completed successfully');
      Logger.info(
          'Migrated: ${localCitations.length} citations, ${localSources.length} sources, ${localEntries.length} entries');
    } catch (e) {
      Logger.error('Error during migration: $e');
      rethrow;
    }
  }

  /// ========== PLAGIARISM CHECK (CLOUD-BASED) ==========

  /// Check for plagiarism by comparing against all user's citations and sources
  Future<Map<String, dynamic>> checkPlagiarism({
    required String userId,
    required String text,
  }) async {
    try {
      // Get all citations and sources
      final citations = await getCitations(userId);
      final sources = await getResearchSources(userId);

      // Simple similarity check (can be enhanced with AI)
      double maxSimilarity = 0.0;
      String? matchedSource;

      for (final citation in citations) {
        final similarity = _calculateSimilarity(text, citation.title);
        if (similarity > maxSimilarity) {
          maxSimilarity = similarity;
          matchedSource = citation.title;
        }
      }

      for (final source in sources) {
        final similarity = _calculateSimilarity(text, source.title);
        if (similarity > maxSimilarity) {
          maxSimilarity = similarity;
          matchedSource = source.title;
        }
      }

      return {
        'similarity': maxSimilarity,
        'isPlagiarized': maxSimilarity > 0.8,
        'isSuspicious': maxSimilarity > 0.5,
        'matchedSource': matchedSource,
      };
    } catch (e) {
      Logger.error('Error checking plagiarism: $e');
      return {
        'similarity': 0.0,
        'isPlagiarized': false,
        'isSuspicious': false,
      };
    }
  }

  /// Simple similarity calculation (Jaccard similarity)
  double _calculateSimilarity(String text1, String text2) {
    final words1 = text1.toLowerCase().split(' ').toSet();
    final words2 = text2.toLowerCase().split(' ').toSet();

    final intersection = words1.intersection(words2).length;
    final union = words1.union(words2).length;

    return union > 0 ? intersection / union : 0.0;
  }
}

/// Extension to add copyWith to Citation
extension CitationExtension on Citation {
  Citation copyWith({String? id}) {
    return Citation(
      id: id ?? this.id,
      title: title,
      author: author,
      source: source,
      url: url,
      citationStyle: citationStyle,
      notes: notes,
      tags: tags,
      createdAt: createdAt,
      lastUpdated: lastUpdated,
    );
  }
}

/// Extension to add copyWith to ResearchSource
extension ResearchSourceExtension on ResearchSource {
  ResearchSource copyWith({String? id}) {
    return ResearchSource(
      id: id ?? this.id,
      title: title,
      url: url,
      sourceType: sourceType,
      author: author,
      description: description,
      notes: notes,
      tags: tags,
      isVerified: isVerified,
      reliabilityScore: reliabilityScore,
      createdAt: createdAt,
      lastUpdated: lastUpdated,
    );
  }
}

/// Extension to add copyWith to BibliographyEntry
extension BibliographyEntryExtension on BibliographyEntry {
  BibliographyEntry copyWith({String? id}) {
    return BibliographyEntry(
      id: id ?? this.id,
      sourceId: sourceId,
      formattedCitation: formattedCitation,
      citationStyle: citationStyle,
      createdAt: createdAt,
    );
  }
}

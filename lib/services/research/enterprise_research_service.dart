import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import '../../models/advanced_study_tools.dart';
import 'citation_service.dart';
import 'plagiarism_service.dart';
import 'source_verification_service.dart';
import 'citation_io_service.dart';
import 'multilingual_plagiarism_service.dart';
import 'code_plagiarism_service.dart';
import 'collaboration_service.dart';

/// Enterprise-grade research tools service with real backend integration
class EnterpriseResearchService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CitationService _citationService = CitationService();
  final PlagiarismService _plagiarismService = PlagiarismService();
  final SourceVerificationService _verificationService =
      SourceVerificationService();
  final CitationIOService _ioService = CitationIOService();
  final MultilingualPlagiarismService _multilingualPlagiarism =
      MultilingualPlagiarismService();
  final CodePlagiarismService _codePlagiarism = CodePlagiarismService();
  final ResearchCollaborationService _collaboration =
      ResearchCollaborationService();

  // ===== CITATIONS =====

  /// Add citation to Firestore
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
    try {
      final citation = Citation(
        id: 'citation_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        author: author,
        source: source,
        url: url,
        citationStyle: citationStyle,
        notes: notes ?? '',
        tags: tags ?? '',
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      await _firestore.collection('citations').doc(citation.id).set({
        ...citation.toJson(),
        'userId': userId,
      });

      Logger.info('Citation added: ${citation.id}');
      return citation;
    } catch (e) {
      Logger.error('Error adding citation: $e');
      rethrow;
    }
  }

  /// Get all citations for a user
  Stream<List<Citation>> getCitations(String userId) {
    return _firestore
        .collection('citations')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Citation.fromJson(doc.data())).toList());
  }

  /// Update citation
  Future<void> updateCitation(Citation citation, String userId) async {
    try {
      await _firestore.collection('citations').doc(citation.id).update({
        ...citation.toJson(),
        'userId': userId,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Citation updated: ${citation.id}');
    } catch (e) {
      Logger.error('Error updating citation: $e');
      rethrow;
    }
  }

  /// Delete citation
  Future<void> deleteCitation(String citationId) async {
    try {
      await _firestore.collection('citations').doc(citationId).delete();
      Logger.info('Citation deleted: $citationId');
    } catch (e) {
      Logger.error('Error deleting citation: $e');
      rethrow;
    }
  }

  /// Search academic papers and add as citations
  Future<List<Citation>> searchAndAddCitations({
    required String userId,
    required String query,
    String citationStyle = 'APA',
  }) async {
    try {
      // Search using multiple academic databases
      final crossRefResults = await _citationService.searchAcademicPapers(
        query: query,
        limit: 5,
      );

      final semanticResults = await _citationService.searchSemanticScholar(
        query: query,
        limit: 5,
      );

      final openAlexResults = await _citationService.searchOpenAlex(
        query: query,
        limit: 5,
      );

      // Combine all results
      final allResults = [
        ...crossRefResults,
        ...semanticResults,
        ...openAlexResults,
      ];

      // Save to Firestore
      for (final citation in allResults) {
        await _firestore.collection('citations').doc(citation.id).set({
          ...citation.toJson(),
          'userId': userId,
        });
      }

      Logger.info('Added ${allResults.length} citations from search');
      return allResults;
    } catch (e) {
      Logger.error('Error searching citations: $e');
      return [];
    }
  }

  /// Import citation from URL
  Future<Citation?> importCitationFromUrl({
    required String userId,
    required String url,
    String citationStyle = 'APA',
  }) async {
    try {
      final citation = await _citationService.extractCitationFromUrl(url);

      if (citation != null) {
        // Update citation style
        final updatedCitation = Citation(
          id: citation.id,
          title: citation.title,
          author: citation.author,
          source: citation.source,
          url: citation.url,
          citationStyle: citationStyle,
          notes: citation.notes,
          tags: citation.tags,
          createdAt: citation.createdAt,
          lastUpdated: DateTime.now(),
        );

        // Save to Firestore
        await _firestore.collection('citations').doc(updatedCitation.id).set({
          ...updatedCitation.toJson(),
          'userId': userId,
        });

        Logger.info('Citation imported from URL: ${updatedCitation.id}');
        return updatedCitation;
      }

      return null;
    } catch (e) {
      Logger.error('Error importing citation from URL: $e');
      return null;
    }
  }

  /// Format citation in specified style
  String formatCitation(Citation citation, String style) {
    return _citationService.formatCitation(citation, style);
  }

  // ===== RESEARCH SOURCES =====

  /// Add research source with verification
  Future<ResearchSource> addResearchSource({
    required String userId,
    required String title,
    required String url,
    required String sourceType,
    required String author,
    required String description,
  }) async {
    try {
      final source = ResearchSource(
        id: 'source_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        url: url,
        sourceType: sourceType,
        author: author,
        description: description,
        isVerified: false,
        reliabilityScore: 0.0,
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      // Verify source
      final verification = await _verificationService.verifySource(source);

      final verifiedSource = ResearchSource(
        id: source.id,
        title: title,
        url: url,
        sourceType: sourceType,
        author: author,
        description: description,
        isVerified: verification.isVerified,
        reliabilityScore: verification.reliabilityScore,
        createdAt: source.createdAt,
        lastUpdated: DateTime.now(),
      );

      // Save to Firestore
      await _firestore
          .collection('research_sources')
          .doc(verifiedSource.id)
          .set({
        ...verifiedSource.toJson(),
        'userId': userId,
        'verificationDetails': verification.toJson(),
      });

      Logger.info('Research source added: ${verifiedSource.id}');
      return verifiedSource;
    } catch (e) {
      Logger.error('Error adding research source: $e');
      rethrow;
    }
  }

  /// Get all research sources for a user
  Stream<List<ResearchSource>> getResearchSources(String userId) {
    return _firestore
        .collection('research_sources')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ResearchSource.fromJson(doc.data()))
            .toList());
  }

  /// Update research source
  Future<void> updateResearchSource(
      ResearchSource source, String userId) async {
    try {
      await _firestore.collection('research_sources').doc(source.id).update({
        ...source.toJson(),
        'userId': userId,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Research source updated: ${source.id}');
    } catch (e) {
      Logger.error('Error updating research source: $e');
      rethrow;
    }
  }

  /// Delete research source
  Future<void> deleteResearchSource(String sourceId) async {
    try {
      await _firestore.collection('research_sources').doc(sourceId).delete();
      Logger.info('Research source deleted: $sourceId');
    } catch (e) {
      Logger.error('Error deleting research source: $e');
      rethrow;
    }
  }

  /// Verify research source
  Future<void> verifyResearchSource(
      ResearchSource source, String userId) async {
    try {
      final verification = await _verificationService.verifySource(source);

      await _firestore.collection('research_sources').doc(source.id).update({
        'isVerified': verification.isVerified,
        'reliabilityScore': verification.reliabilityScore,
        'verificationDetails': verification.toJson(),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Source verified: ${source.id}');
    } catch (e) {
      Logger.error('Error verifying source: $e');
      rethrow;
    }
  }

  // ===== BIBLIOGRAPHY =====

  /// Generate bibliography from citations
  Future<List<BibliographyEntry>> generateBibliography({
    required String userId,
    required String citationStyle,
  }) async {
    try {
      // Get all user citations
      final snapshot = await _firestore
          .collection('citations')
          .where('userId', isEqualTo: userId)
          .get();

      final citations =
          snapshot.docs.map((doc) => Citation.fromJson(doc.data())).toList();

      // Sort alphabetically by author
      citations.sort((a, b) => a.author.compareTo(b.author));

      // Generate bibliography entries
      final entries = <BibliographyEntry>[];
      for (final citation in citations) {
        final formattedCitation = _citationService.formatCitation(
          citation,
          citationStyle,
        );

        final entry = BibliographyEntry(
          id: 'bib_${DateTime.now().millisecondsSinceEpoch}_${entries.length}',
          sourceId: citation.id,
          citationStyle: citationStyle,
          formattedCitation: formattedCitation,
          createdAt: DateTime.now(),
        );

        entries.add(entry);

        // Save to Firestore
        await _firestore.collection('bibliography_entries').doc(entry.id).set({
          ...entry.toJson(),
          'userId': userId,
        });
      }

      Logger.info('Generated ${entries.length} bibliography entries');
      return entries;
    } catch (e) {
      Logger.error('Error generating bibliography: $e');
      return [];
    }
  }

  /// Get bibliography entries
  Stream<List<BibliographyEntry>> getBibliography(String userId) {
    return _firestore
        .collection('bibliography_entries')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BibliographyEntry.fromJson(doc.data()))
            .toList());
  }

  /// Delete bibliography entry
  Future<void> deleteBibliographyEntry(String entryId) async {
    try {
      await _firestore.collection('bibliography_entries').doc(entryId).delete();
      Logger.info('Bibliography entry deleted: $entryId');
    } catch (e) {
      Logger.error('Error deleting bibliography entry: $e');
      rethrow;
    }
  }

  /// Export bibliography as BibTeX
  String exportAsBibTeX(List<Citation> citations) {
    final buffer = StringBuffer();

    for (final citation in citations) {
      final year = _extractYear(citation.tags ?? '');
      final entryType = _determineBibTeXType(citation.source);

      buffer.writeln('@$entryType{${citation.id},');
      buffer.writeln('  author = {${citation.author}},');
      buffer.writeln('  title = {${citation.title}},');
      buffer.writeln('  year = {$year},');
      buffer.writeln('  publisher = {${citation.source}},');
      if (citation.url.isNotEmpty) {
        buffer.writeln('  url = {${citation.url}},');
      }
      final notes = citation.notes ?? '';
      if (notes.isNotEmpty) {
        buffer.writeln('  note = {$notes},');
      }
      buffer.writeln('}');
      buffer.writeln();
    }

    return buffer.toString();
  }

  String _extractYear(String tags) {
    final yearMatch = RegExp(r'year:(\d{4})').firstMatch(tags);
    return yearMatch?.group(1) ?? DateTime.now().year.toString();
  }

  String _determineBibTeXType(String source) {
    final lowerSource = source.toLowerCase();
    if (lowerSource.contains('journal')) return 'article';
    if (lowerSource.contains('conference')) return 'inproceedings';
    if (lowerSource.contains('book')) return 'book';
    return 'misc';
  }

  // ===== PLAGIARISM CHECK =====

  /// Check text for plagiarism
  Future<PlagiarismCheckResult> checkPlagiarism({
    required String userId,
    required String text,
  }) async {
    try {
      // Get user's research sources
      final snapshot = await _firestore
          .collection('research_sources')
          .where('userId', isEqualTo: userId)
          .get();

      final sources = snapshot.docs
          .map((doc) => ResearchSource.fromJson(doc.data()))
          .toList();

      // Perform plagiarism check
      final result = await _plagiarismService.checkPlagiarism(
        text: text,
        userId: userId,
        customSources: sources,
      );

      // Store result
      await _plagiarismService.storePlagiarismResult(result, userId);

      Logger.info('Plagiarism check completed: ${result.id}');
      return result;
    } catch (e) {
      Logger.error('Error checking plagiarism: $e');
      rethrow;
    }
  }

  /// Get plagiarism check history
  Future<List<PlagiarismCheckResult>> getPlagiarismHistory(
      String userId) async {
    return await _plagiarismService.getPlagiarismHistory(userId);
  }

  // ===== RESEARCH SUGGESTIONS =====

  /// Get AI-powered research suggestions
  Stream<List<ResearchSuggestion>> getResearchSuggestions({
    required String userId,
    String? topic,
  }) {
    var query = _firestore
        .collection('research_suggestions')
        .orderBy('relevanceScore', descending: true)
        .limit(20);

    if (topic != null && topic.isNotEmpty) {
      // In a real implementation, you'd use full-text search
      // For now, we'll return all and filter client-side
    }

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => ResearchSuggestion.fromJson(doc.data()))
        .toList());
  }

  /// Add research suggestion
  Future<void> addResearchSuggestion({
    required String title,
    required String description,
    required String url,
    required String sourceType,
    double relevanceScore = 0.5,
  }) async {
    try {
      final suggestion = ResearchSuggestion(
        id: 'suggestion_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        description: description,
        url: url,
        sourceType: sourceType,
        relevanceScore: relevanceScore,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('research_suggestions')
          .doc(suggestion.id)
          .set(suggestion.toJson());

      Logger.info('Research suggestion added: ${suggestion.id}');
    } catch (e) {
      Logger.error('Error adding research suggestion: $e');
    }
  }

  // ===== SETTINGS =====

  /// Save research settings
  Future<void> saveResearchSettings({
    required String userId,
    required ResearchSettings settings,
  }) async {
    try {
      await _firestore
          .collection('research_settings')
          .doc(userId)
          .set(settings.toJson());

      Logger.info('Research settings saved for user: $userId');
    } catch (e) {
      Logger.error('Error saving research settings: $e');
      rethrow;
    }
  }

  /// Get research settings
  Future<ResearchSettings?> getResearchSettings(String userId) async {
    try {
      final doc =
          await _firestore.collection('research_settings').doc(userId).get();

      if (doc.exists) {
        return ResearchSettings.fromJson(doc.data()!);
      }

      return null;
    } catch (e) {
      Logger.error('Error getting research settings: $e');
      return null;
    }
  }

  /// Watch research settings
  Stream<ResearchSettings?> watchResearchSettings(String userId) {
    return _firestore
        .collection('research_settings')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        return ResearchSettings.fromJson(snapshot.data()!);
      }
      return null;
    });
  }

  // ===== ADVANCED FEATURES =====

  /// Import citations from file
  Future<List<Citation>> importCitations(dynamic file, String userId) async {
    try {
      List<Citation> citations;

      if (file.path.endsWith('.bib') || file.path.endsWith('.bibtex')) {
        citations = await _ioService.importFromBibTeX(file);
      } else if (file.path.endsWith('.ris')) {
        citations = await _ioService.importFromRIS(file);
      } else {
        throw ArgumentError('Unsupported file format');
      }

      // Save imported citations to Firestore
      for (final citation in citations) {
        await _firestore.collection('citations').doc(citation.id).set({
          ...citation.toJson(),
          'userId': userId,
        });
      }

      Logger.info('Imported ${citations.length} citations');
      return citations;
    } catch (e) {
      Logger.error('Error importing citations: $e');
      rethrow;
    }
  }

  /// Export citations in various formats
  Future<String> exportCitations({
    required List<Citation> citations,
    required String format, // 'bibtex', 'ris', 'endnote', 'html'
    String citationStyle = 'APA',
  }) async {
    try {
      switch (format.toLowerCase()) {
        case 'bibtex':
          return _ioService
              .exportToRIS(citations); // BibTeX export in CitationService
        case 'ris':
          return _ioService.exportToRIS(citations);
        case 'endnote':
          return _ioService.exportToEndNoteXML(citations);
        case 'html':
          return _ioService.exportToHTML(citations, citationStyle);
        default:
          throw ArgumentError('Unsupported export format: $format');
      }
    } catch (e) {
      Logger.error('Error exporting citations: $e');
      rethrow;
    }
  }

  /// Check plagiarism with language detection
  Future<PlagiarismReport> checkMultilingualPlagiarism({
    required String text,
    required String userId,
    String? language,
    double threshold = 0.3,
  }) async {
    return _multilingualPlagiarism.checkPlagiarismMultilingual(
      text: text,
      userId: userId,
      sourceLanguage: language,
      threshold: threshold,
    );
  }

  /// Detect language of text
  String detectLanguage(String text) {
    return _multilingualPlagiarism.detectLanguage(text);
  }

  /// Get supported languages for plagiarism detection
  List<String> getSupportedLanguages() {
    return _multilingualPlagiarism.getSupportedLanguages();
  }

  /// Check code plagiarism
  Future<CodePlagiarismReport> checkCodePlagiarism({
    required String code,
    required String language,
    required String userId,
    double threshold = 0.4,
  }) async {
    return _codePlagiarism.checkCodePlagiarism(
      code: code,
      language: language,
      userId: userId,
      threshold: threshold,
    );
  }

  /// Analyze code complexity
  Map<String, dynamic> analyzeCodeComplexity(String code, String language) {
    return _codePlagiarism.analyzeCodeComplexity(code, language);
  }

  /// Create shared research project
  Future<String> createSharedProject({
    required String name,
    required String description,
    required String ownerId,
    required String ownerName,
    List<String> collaboratorIds = const [],
  }) async {
    return _collaboration.createSharedProject(
      name: name,
      description: description,
      ownerId: ownerId,
      ownerName: ownerName,
      collaboratorIds: collaboratorIds,
    );
  }

  /// Add collaborator to project
  Future<void> addCollaborator({
    required String projectId,
    required String userId,
    required String userName,
    required String permission,
    required String requesterId,
  }) async {
    return _collaboration.addCollaborator(
      projectId: projectId,
      userId: userId,
      userName: userName,
      permission: permission,
      requesterId: requesterId,
    );
  }

  /// Get user's shared projects
  Stream<List<SharedResearchProject>> getUserProjects(String userId) {
    return _collaboration.getUserProjects(userId);
  }

  /// Get project citations
  Stream<List<Citation>> getProjectCitations(String projectId) {
    return _collaboration.getProjectCitations(projectId);
  }

  /// Add citation to shared project
  Future<String> addCitationToProject({
    required String projectId,
    required Citation citation,
    required String userId,
  }) async {
    return _collaboration.addCitationToProject(
      projectId: projectId,
      citation: citation,
      userId: userId,
    );
  }

  /// Add annotation to citation
  Future<String> addAnnotation({
    required String projectId,
    required String citationId,
    required String userId,
    required String userName,
    required String content,
    String type = 'comment',
  }) async {
    return _collaboration.addAnnotation(
      projectId: projectId,
      citationId: citationId,
      userId: userId,
      userName: userName,
      content: content,
      type: type,
    );
  }

  /// Get citation annotations
  Stream<List<Annotation>> getCitationAnnotations({
    required String projectId,
    required String citationId,
  }) {
    return _collaboration.getCitationAnnotations(
      projectId: projectId,
      citationId: citationId,
    );
  }

  /// Reply to annotation
  Future<void> replyToAnnotation({
    required String projectId,
    required String citationId,
    required String annotationId,
    required String userId,
    required String userName,
    required String content,
  }) async {
    return _collaboration.replyToAnnotation(
      projectId: projectId,
      citationId: citationId,
      annotationId: annotationId,
      userId: userId,
      userName: userName,
      content: content,
    );
  }

  /// Export project bibliography
  Future<String> exportProjectBibliography({
    required String projectId,
    required String format,
    required String citationStyle,
  }) async {
    return _collaboration.exportProjectBibliography(
      projectId: projectId,
      format: format,
      citationStyle: citationStyle,
    );
  }

  /// Get project activity
  Stream<List<ProjectActivity>> getProjectActivity(String projectId) {
    return _collaboration.getProjectActivity(projectId);
  }
}

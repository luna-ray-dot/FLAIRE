import 'dart:math';
import '../utils/logger.dart';

/// 📄 Document Chunking Service for Flashcard RAG
///
/// Splits documents into semantic chunks optimized for:
/// - Vector embeddings (500-1000 tokens per chunk)
/// - Educational content extraction
/// - Flashcard generation with proper context
///
/// Features:
/// - Semantic boundary detection (headers, paragraphs, sentences)
/// - Overlap for context continuity
/// - Metadata preservation (page, section, heading)
/// - Educational concept extraction
/// - Production-ready performance
class DocumentChunkingService {
  // Singleton pattern
  static final DocumentChunkingService _instance =
      DocumentChunkingService._internal();
  factory DocumentChunkingService() => _instance;
  DocumentChunkingService._internal();

  // Configuration
  static const int defaultChunkSize = 500; // tokens
  static const int defaultChunkOverlap = 100; // tokens
  static const int minChunkSize = 100; // tokens
  static const double charsPerToken = 4.0;

  // Computed character limits
  static int get defaultChunkChars =>
      (defaultChunkSize * charsPerToken).toInt();
  static int get defaultOverlapChars =>
      (defaultChunkOverlap * charsPerToken).toInt();
  static int get minChunkChars => (minChunkSize * charsPerToken).toInt();

  // Separator hierarchy (priority order)
  static const List<String> separators = [
    '\n## ', // H2 headers
    '\n### ', // H3 headers
    '\n#### ', // H4 headers
    '\n\n\n', // Multiple blank lines
    '\n\n', // Paragraphs
    '\n', // Lines
    '. ', // Sentences
    '! ',
    '? ',
    '; ',
    ': ',
    ', ',
    ' ',
    '',
  ];

  /// Chunk a document for RAG pipeline
  ///
  /// Returns a list of [DocumentChunk] with text, metadata, and boundaries
  Future<List<DocumentChunk>> chunkDocument({
    required String content,
    required String documentId,
    required String documentName,
    int? chunkSize,
    int? chunkOverlap,
  }) async {
    if (content.isEmpty) {
      Logger.warning('Empty document: $documentName');
      return [];
    }

    final targetChunkChars =
        ((chunkSize ?? defaultChunkSize) * charsPerToken).toInt();
    final overlapChars =
        ((chunkOverlap ?? defaultChunkOverlap) * charsPerToken).toInt();

    Logger.info('📄 Chunking document: $documentName');
    Logger.info(
        '   Length: ${content.length} chars (~${(content.length / charsPerToken).round()} tokens)');
    Logger.info('   Chunk size: ${chunkSize ?? defaultChunkSize} tokens');

    final startTime = DateTime.now();

    try {
      // Step 1: Extract document structure
      final structure = _extractStructure(content, documentName);
      Logger.debug('   Found ${structure.sections.length} sections');

      // Step 2: Chunk each section
      final allChunks = <DocumentChunk>[];
      var globalIndex = 0;

      for (final section in structure.sections) {
        final sectionChunks = _chunkSection(
          section: section,
          documentId: documentId,
          documentName: documentName,
          globalIndex: globalIndex,
          targetChunkChars: targetChunkChars,
          overlapChars: overlapChars,
        );

        allChunks.addAll(sectionChunks);
        globalIndex += sectionChunks.length;
      }

      final duration = DateTime.now().difference(startTime);
      Logger.info(
          '   ✅ Created ${allChunks.length} chunks in ${duration.inMilliseconds}ms');

      return allChunks;
    } catch (e, stackTrace) {
      Logger.error('❌ Chunking failed: $e');
      Logger.debug('Stack trace: $stackTrace');
      return _fallbackChunking(content, documentId, documentName);
    }
  }

  /// Chunk content for a specific topic/concept
  ///
  /// Creates chunks focused on a specific topic for more targeted flashcard generation
  Future<List<DocumentChunk>> chunkForTopic({
    required String content,
    required String topic,
    required String documentId,
    int? maxChunks,
  }) async {
    final allChunks = await chunkDocument(
      content: content,
      documentId: documentId,
      documentName: topic,
    );

    // Filter chunks that are relevant to the topic
    final topicLower = topic.toLowerCase();
    final topicWords =
        topicLower.split(RegExp(r'\s+')).where((w) => w.length > 3).toSet();

    final relevantChunks = allChunks.where((chunk) {
      final chunkLower = chunk.text.toLowerCase();
      var matchCount = 0;
      for (final word in topicWords) {
        if (chunkLower.contains(word)) matchCount++;
      }
      return matchCount >= (topicWords.length * 0.5).ceil();
    }).toList();

    // Sort by relevance
    relevantChunks.sort((a, b) {
      final aScore = _calculateTopicRelevance(a.text, topicWords);
      final bScore = _calculateTopicRelevance(b.text, topicWords);
      return bScore.compareTo(aScore);
    });

    if (maxChunks != null && relevantChunks.length > maxChunks) {
      return relevantChunks.take(maxChunks).toList();
    }

    return relevantChunks.isNotEmpty
        ? relevantChunks
        : allChunks.take(10).toList();
  }

  /// Extract key concepts from chunks for flashcard focus
  List<String> extractKeyConcepts(List<DocumentChunk> chunks,
      {int maxConcepts = 20}) {
    final conceptCounts = <String, int>{};

    for (final chunk in chunks) {
      // Extract potential concepts (capitalized phrases, technical terms)
      final conceptPattern = RegExp(
        r'\b[A-Z][a-z]+(?:\s+[A-Z][a-z]+)*\b|' // Capitalized phrases
        r'\b[a-z]+(?:tion|sion|ment|ity|ness|ism)\b|' // Abstract nouns
        r'\b[A-Z]{2,}\b', // Acronyms
        caseSensitive: true,
      );

      final matches = conceptPattern.allMatches(chunk.text);
      for (final match in matches) {
        final concept = match.group(0)!.trim();
        if (concept.length >= 3 && concept.length <= 50) {
          conceptCounts[concept] = (conceptCounts[concept] ?? 0) + 1;
        }
      }
    }

    // Sort by frequency and return top concepts
    final sortedConcepts = conceptCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedConcepts.take(maxConcepts).map((e) => e.key).toList();
  }

  // =========================================================================
  // PRIVATE METHODS
  // =========================================================================

  double _calculateTopicRelevance(String text, Set<String> topicWords) {
    final textLower = text.toLowerCase();
    var score = 0.0;
    for (final word in topicWords) {
      if (textLower.contains(word)) {
        score += 1.0;
        // Bonus for word appearing multiple times
        score += RegExp(word).allMatches(textLower).length * 0.1;
      }
    }
    return score / topicWords.length;
  }

  DocumentStructure _extractStructure(String text, String documentName) {
    final sections = <DocumentSection>[];

    // Detect section breaks (headers, separators)
    final sectionPattern = RegExp(
      r'\n\s*#{1,6}\s+([^\n]+)|' // Markdown headers
      r'\n\s*\n\s*([A-Z][^\n]{10,80})\s*\n\s*\n|' // Title-like lines
      r'\n\s*={3,}\s*\n|' // === separators
      r'\n\s*-{3,}\s*\n|' // --- separators
      r'\f', // Form feed (page break)
      multiLine: true,
    );

    final matches = sectionPattern.allMatches(text).toList();

    if (matches.isEmpty) {
      // No structure - treat as single section
      return DocumentStructure(
        documentName: documentName,
        sections: [
          DocumentSection(
            heading: documentName,
            text: text,
            pageNumber: 1,
            sectionIndex: 0,
          ),
        ],
      );
    }

    var lastEnd = 0;
    var sectionIndex = 0;
    var currentPage = 1;

    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final heading =
          match.group(1) ?? match.group(2) ?? 'Section ${sectionIndex + 1}';

      // Text before this marker
      if (match.start > lastEnd) {
        final sectionText = text.substring(lastEnd, match.start).trim();
        if (sectionText.length >= minChunkChars) {
          sections.add(DocumentSection(
            heading: i == 0 ? documentName : 'Section $sectionIndex',
            text: sectionText,
            pageNumber: currentPage,
            sectionIndex: sectionIndex++,
          ));
        }
      }

      // Text for this section (until next marker or end)
      final nextStart =
          i < matches.length - 1 ? matches[i + 1].start : text.length;
      final sectionText = text.substring(match.end, nextStart).trim();

      if (sectionText.length >= minChunkChars) {
        sections.add(DocumentSection(
          heading: heading.trim(),
          text: sectionText,
          pageNumber: currentPage,
          sectionIndex: sectionIndex++,
        ));
      }

      // Estimate page number
      currentPage = 1 + (match.end / 3000).floor();
      lastEnd = nextStart;
    }

    return DocumentStructure(documentName: documentName, sections: sections);
  }

  List<DocumentChunk> _chunkSection({
    required DocumentSection section,
    required String documentId,
    required String documentName,
    required int globalIndex,
    required int targetChunkChars,
    required int overlapChars,
  }) {
    final textChunks = _recursiveSplit(
      text: section.text,
      chunkSize: targetChunkChars,
      chunkOverlap: overlapChars,
    );

    return textChunks.asMap().entries.map((entry) {
      final idx = entry.key;
      final text = entry.value;

      return DocumentChunk(
        id: '${documentId}_chunk_${globalIndex + idx}',
        text: text,
        documentId: documentId,
        documentName: documentName,
        sectionHeading: section.heading,
        pageNumber: section.pageNumber,
        chunkIndex: globalIndex + idx,
        startOffset: _estimateOffset(section.text, text),
        endOffset: _estimateOffset(section.text, text) + text.length,
      );
    }).toList();
  }

  List<String> _recursiveSplit({
    required String text,
    required int chunkSize,
    required int chunkOverlap,
    int separatorIndex = 0,
  }) {
    if (text.isEmpty) return [];

    // Base case: text is small enough
    if (text.length <= chunkSize) {
      return [text];
    }

    // Find best separator
    String? bestSeparator;
    for (var i = separatorIndex; i < separators.length; i++) {
      if (text.contains(separators[i])) {
        bestSeparator = separators[i];
        break;
      }
    }

    if (bestSeparator == null || bestSeparator.isEmpty) {
      // Last resort: split by characters
      return _splitBySize(text, chunkSize, chunkOverlap);
    }

    // Split by separator
    final parts = text.split(bestSeparator);
    final chunks = <String>[];
    var currentChunk = StringBuffer();

    for (final part in parts) {
      if (currentChunk.isEmpty) {
        currentChunk.write(part);
      } else if (currentChunk.length + bestSeparator.length + part.length <=
          chunkSize) {
        currentChunk.write(bestSeparator);
        currentChunk.write(part);
      } else {
        // Current chunk is full
        if (currentChunk.length >= minChunkChars) {
          chunks.add(currentChunk.toString());
        }

        // Start new chunk with overlap
        final overlap = _getOverlap(currentChunk.toString(), chunkOverlap);
        currentChunk = StringBuffer();
        if (overlap.isNotEmpty) {
          currentChunk.write(overlap);
          currentChunk.write(bestSeparator);
        }
        currentChunk.write(part);
      }
    }

    // Add remaining chunk
    if (currentChunk.length >= minChunkChars) {
      chunks.add(currentChunk.toString());
    }

    return chunks;
  }

  List<String> _splitBySize(String text, int chunkSize, int chunkOverlap) {
    final chunks = <String>[];
    var start = 0;

    while (start < text.length) {
      final end = min(start + chunkSize, text.length);
      chunks.add(text.substring(start, end));
      start = end - chunkOverlap;
      if (start < 0) start = 0;
      if (start >= end) break;
    }

    return chunks;
  }

  String _getOverlap(String text, int overlapChars) {
    if (text.length <= overlapChars) return text;

    // Try to break at a sentence/word boundary
    final start = text.length - overlapChars;
    final overlap = text.substring(start);

    // Find first space for clean break
    final spaceIndex = overlap.indexOf(' ');
    if (spaceIndex > 0 && spaceIndex < overlap.length ~/ 2) {
      return overlap.substring(spaceIndex + 1);
    }

    return overlap;
  }

  int _estimateOffset(String fullText, String chunk) {
    final index = fullText.indexOf(chunk);
    return index >= 0 ? index : 0;
  }

  List<DocumentChunk> _fallbackChunking(
      String content, String documentId, String documentName) {
    Logger.debug('   Using fallback chunking');

    // Simple paragraph-based chunking
    final paragraphs = content.split(RegExp(r'\n\n+'));
    final chunks = <DocumentChunk>[];
    var currentChunk = StringBuffer();
    var chunkIndex = 0;

    for (final para in paragraphs) {
      if (currentChunk.length + para.length > defaultChunkChars) {
        if (currentChunk.length >= minChunkChars) {
          chunks.add(DocumentChunk(
            id: '${documentId}_chunk_$chunkIndex',
            text: currentChunk.toString().trim(),
            documentId: documentId,
            documentName: documentName,
            sectionHeading: '',
            pageNumber: 1,
            chunkIndex: chunkIndex++,
            startOffset: 0,
            endOffset: currentChunk.length,
          ));
        }
        currentChunk = StringBuffer();
      }
      currentChunk.writeln(para);
    }

    // Add remaining
    if (currentChunk.length >= minChunkChars) {
      chunks.add(DocumentChunk(
        id: '${documentId}_chunk_$chunkIndex',
        text: currentChunk.toString().trim(),
        documentId: documentId,
        documentName: documentName,
        sectionHeading: '',
        pageNumber: 1,
        chunkIndex: chunkIndex,
        startOffset: 0,
        endOffset: currentChunk.length,
      ));
    }

    return chunks;
  }
}

// =========================================================================
// DATA CLASSES
// =========================================================================

/// A single chunk of document content
class DocumentChunk {
  final String id;
  final String text;
  final String documentId;
  final String documentName;
  final String sectionHeading;
  final int pageNumber;
  final int chunkIndex;
  final int startOffset;
  final int endOffset;

  DocumentChunk({
    required this.id,
    required this.text,
    required this.documentId,
    required this.documentName,
    required this.sectionHeading,
    required this.pageNumber,
    required this.chunkIndex,
    required this.startOffset,
    required this.endOffset,
  });

  /// Estimated token count
  int get tokenCount => (text.length / 4.0).round();

  /// Convert to metadata map for vector storage
  Map<String, dynamic> toMetadata() => {
        'text': text.length > 500 ? text.substring(0, 500) : text,
        'fullText': text,
        'documentId': documentId,
        'documentName': documentName,
        'sectionHeading': sectionHeading,
        'pageNumber': pageNumber,
        'chunkIndex': chunkIndex,
        'startOffset': startOffset,
        'endOffset': endOffset,
      };

  @override
  String toString() => 'DocumentChunk(id: $id, tokens: $tokenCount)';
}

/// Document section for structure extraction
class DocumentSection {
  final String heading;
  final String text;
  final int pageNumber;
  final int sectionIndex;

  DocumentSection({
    required this.heading,
    required this.text,
    required this.pageNumber,
    required this.sectionIndex,
  });
}

/// Document structure holder
class DocumentStructure {
  final String documentName;
  final List<DocumentSection> sections;

  DocumentStructure({
    required this.documentName,
    required this.sections,
  });
}

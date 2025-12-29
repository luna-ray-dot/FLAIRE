import 'dart:math';

/// Enterprise-grade Document Chunking Service
///
/// Features:
/// - Recursive character splitting with semantic boundaries
/// - Metadata preservation (page numbers, headings, sections)
/// - Optimal chunk size (300 tokens) for semantic search
/// - Smart overlap (75 tokens) for context continuity
/// - Multiple separator hierarchies (headers → paragraphs → sentences)
/// - Section-aware chunking
/// - Production-ready error handling
class EnhancedChunkingService {
  // Optimal chunk configuration (NotebookLM standard)
  static const int optimalChunkSize = 300; // tokens
  static const int chunkOverlap = 75; // tokens
  static const int minChunkSize = 50; // tokens

  // Character-to-token ratio (approximate)
  static const double charsPerToken = 4.0;
  static final int optimalChunkChars =
      (optimalChunkSize * charsPerToken).toInt();
  static final int overlapChars = (chunkOverlap * charsPerToken).toInt();
  static final int minChunkChars = (minChunkSize * charsPerToken).toInt();

  // Separator hierarchy (from highest to lowest priority)
  static const List<String> separators = [
    '\n## ', // H2 headers (Markdown)
    '\n### ', // H3 headers (Markdown)
    '\n#### ', // H4 headers (Markdown)
    '\n\n\n', // Multiple blank lines (section breaks)
    '\n\n', // Paragraphs
    '\n', // Lines
    '. ', // Sentences
    '! ', // Exclamations
    '? ', // Questions
    '; ', // Semicolons
    ': ', // Colons
    ', ', // Commas
    ' ', // Words
    '', // Characters (last resort)
  ];

  /// Chunk document with metadata preservation
  ///
  /// This is the main entry point for document chunking.
  /// Uses recursive splitting with semantic boundaries.
  Future<List<DocumentChunk>> chunkDocument({
    required String text,
    required String documentName,
    String? documentId,
    int startPage = 1,
  }) async {
    if (text.isEmpty) {
      print('⚠️  Empty document: $documentName');
      return [];
    }

    print('\n📄 Chunking document: $documentName');
    print(
        '   Length: ${text.length} chars (~${(text.length / charsPerToken).round()} tokens)');
    print('   Chunk size: $optimalChunkSize tokens ($optimalChunkChars chars)');
    print('   Overlap: $chunkOverlap tokens ($overlapChars chars)');

    final startTime = DateTime.now();

    try {
      // Step 1: Extract document structure
      final structure = await _extractDocumentStructure(text, documentName);
      print('   Found ${structure.sections.length} sections');

      // Step 2: Chunk each section
      final allChunks = <DocumentChunk>[];
      var globalChunkIndex = 0;

      for (final section in structure.sections) {
        final sectionChunks = await _chunkSection(
          section: section,
          documentName: documentName,
          documentId: documentId,
          globalChunkIndex: globalChunkIndex,
        );

        allChunks.addAll(sectionChunks);
        globalChunkIndex += sectionChunks.length;
      }

      final duration = DateTime.now().difference(startTime);

      print(
          '   ✅ Created ${allChunks.length} chunks in ${duration.inMilliseconds}ms');
      print(
          '   Average chunk size: ${(allChunks.fold<int>(0, (sum, c) => sum + c.text.length) / allChunks.length).round()} chars');

      return allChunks;
    } catch (e, stackTrace) {
      print('❌ Chunking failed for $documentName: $e');
      print('   Stack trace: $stackTrace');

      // Fallback: Simple paragraph chunking
      return _fallbackChunking(text, documentName, documentId);
    }
  }

  /// Extract document structure (sections, headings, page breaks)
  Future<DocumentStructure> _extractDocumentStructure(
    String text,
    String documentName,
  ) async {
    final sections = <DocumentSection>[];

    // Detect section breaks (multiple newlines or headers)
    final sectionPattern = RegExp(
      r'\n\s*#{1,6}\s+([^\n]+)|' // Markdown headers
      r'\n\s*\n\s*([A-Z][^\n]{10,100})\s*\n\s*\n|' // Title-like lines
      r'\n\s*={3,}\s*\n|' // === separators
      r'\n\s*-{3,}\s*\n|' // --- separators
      r'\f', // Form feed (page break)
      multiLine: true,
    );

    final matches = sectionPattern.allMatches(text).toList();

    if (matches.isEmpty) {
      // No structure detected - treat as single section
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

    // Split by structure markers
    var lastEnd = 0;
    var sectionIndex = 0;
    var currentPage = 1;

    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final heading =
          match.group(1) ?? match.group(2) ?? 'Section ${sectionIndex + 1}';

      // Get text before this marker (if any)
      if (match.start > lastEnd) {
        final sectionText = text.substring(lastEnd, match.start).trim();
        if (sectionText.isNotEmpty) {
          sections.add(DocumentSection(
            heading: i == 0 ? documentName : 'Section $sectionIndex',
            text: sectionText,
            pageNumber: currentPage,
            sectionIndex: sectionIndex++,
          ));
        }
      }

      // Get text for this section (until next marker or end)
      final nextStart =
          i < matches.length - 1 ? matches[i + 1].start : text.length;
      final sectionText = text.substring(match.end, nextStart).trim();

      if (sectionText.isNotEmpty) {
        sections.add(DocumentSection(
          heading: heading.trim(),
          text: sectionText,
          pageNumber: currentPage,
          sectionIndex: sectionIndex++,
        ));
      }

      // Update page number (rough estimate: 3000 chars per page)
      currentPage = 1 + (match.end / 3000).floor();
      lastEnd = nextStart;
    }

    return DocumentStructure(
      documentName: documentName,
      sections: sections,
    );
  }

  /// Chunk a single section using recursive splitting
  Future<List<DocumentChunk>> _chunkSection({
    required DocumentSection section,
    required String documentName,
    String? documentId,
    required int globalChunkIndex,
  }) async {
    // Use recursive character splitter
    final textChunks = _recursiveCharacterSplit(
      text: section.text,
      chunkSize: optimalChunkChars,
      chunkOverlap: overlapChars,
    );

    // Convert to DocumentChunk with metadata
    final chunks = <DocumentChunk>[];

    for (var i = 0; i < textChunks.length; i++) {
      chunks.add(DocumentChunk(
        id: documentId != null
            ? '$documentId-section${section.sectionIndex}-chunk$i'
            : 'chunk-${globalChunkIndex + i}',
        text: textChunks[i],
        documentName: documentName,
        documentId: documentId,
        chunkIndex: globalChunkIndex + i,
        metadata: ChunkMetadata(
          sectionHeading: section.heading,
          pageNumber: section.pageNumber,
          sectionIndex: section.sectionIndex,
          chunkIndexInSection: i,
          totalChunksInSection: textChunks.length,
          estimatedTokens: (textChunks[i].length / charsPerToken).round(),
        ),
      ));
    }

    return chunks;
  }

  /// Recursive character splitting (core algorithm)
  ///
  /// This implements the LangChain-style recursive splitting
  /// with semantic boundaries.
  List<String> _recursiveCharacterSplit({
    required String text,
    required int chunkSize,
    required int chunkOverlap,
  }) {
    if (text.length <= chunkSize) {
      return [text];
    }

    final chunks = <String>[];

    // Try each separator in order
    for (final separator in separators) {
      if (separator.isEmpty) {
        // Last resort: split by characters
        return _splitByCharacters(
          text: text,
          chunkSize: chunkSize,
          chunkOverlap: chunkOverlap,
        );
      }

      if (!text.contains(separator)) {
        continue; // Try next separator
      }

      // Split by this separator
      final splits = text.split(separator);

      // Rebuild text with separator (preserve it)
      final goodSplits = <String>[];
      for (var i = 0; i < splits.length; i++) {
        var split = splits[i];
        if (i < splits.length - 1) {
          split += separator; // Add separator back
        }

        if (split.trim().isNotEmpty) {
          goodSplits.add(split);
        }
      }

      // Merge splits into chunks
      return _mergeSplits(
        splits: goodSplits,
        chunkSize: chunkSize,
        chunkOverlap: chunkOverlap,
        separator: separator,
      );
    }

    return chunks;
  }

  /// Merge splits into optimal-sized chunks
  List<String> _mergeSplits({
    required List<String> splits,
    required int chunkSize,
    required int chunkOverlap,
    required String separator,
  }) {
    final chunks = <String>[];
    final currentChunk = StringBuffer();

    for (var i = 0; i < splits.length; i++) {
      final split = splits[i];

      if (currentChunk.length + split.length > chunkSize &&
          currentChunk.isNotEmpty) {
        // Current chunk is full - save it
        chunks.add(currentChunk.toString().trim());

        // Start new chunk with overlap
        currentChunk.clear();

        // Add overlap from previous chunk
        if (chunks.isNotEmpty && chunkOverlap > 0) {
          final previousChunk = chunks.last;
          final overlapText = previousChunk.substring(
            max(0, previousChunk.length - chunkOverlap),
          );
          currentChunk.write(overlapText);

          // Add separator if needed
          if (!overlapText.endsWith(separator)) {
            currentChunk.write(separator);
          }
        }
      }

      currentChunk.write(split);
    }

    // Add remaining text
    if (currentChunk.isNotEmpty) {
      chunks.add(currentChunk.toString().trim());
    }

    return chunks;
  }

  /// Split by characters (last resort)
  List<String> _splitByCharacters({
    required String text,
    required int chunkSize,
    required int chunkOverlap,
  }) {
    final chunks = <String>[];
    var start = 0;

    while (start < text.length) {
      final end = min(start + chunkSize, text.length);
      chunks.add(text.substring(start, end));
      start = end - chunkOverlap;

      if (start >= text.length - chunkOverlap) {
        break;
      }
    }

    return chunks;
  }

  /// Fallback chunking (simple paragraph-based)
  List<DocumentChunk> _fallbackChunking(
    String text,
    String documentName,
    String? documentId,
  ) {
    print('   ⚠️  Using fallback chunking');

    final paragraphs = text.split(RegExp(r'\n\s*\n'));
    final chunks = <DocumentChunk>[];
    final buffer = StringBuffer();
    var chunkIndex = 0;

    for (final paragraph in paragraphs) {
      if (paragraph.trim().isEmpty) continue;

      if (buffer.length + paragraph.length > optimalChunkChars &&
          buffer.isNotEmpty) {
        // Save current chunk
        chunks.add(DocumentChunk(
          id: documentId != null
              ? '$documentId-chunk$chunkIndex'
              : 'chunk-$chunkIndex',
          text: buffer.toString().trim(),
          documentName: documentName,
          documentId: documentId,
          chunkIndex: chunkIndex++,
          metadata: ChunkMetadata(
            sectionHeading: documentName,
            pageNumber: 1,
            sectionIndex: 0,
            chunkIndexInSection: chunkIndex,
            totalChunksInSection: 1,
            estimatedTokens: (buffer.length / charsPerToken).round(),
          ),
        ));

        buffer.clear();
      }

      buffer.write(paragraph);
      buffer.write('\n\n');
    }

    // Add remaining text
    if (buffer.isNotEmpty) {
      chunks.add(DocumentChunk(
        id: documentId != null
            ? '$documentId-chunk$chunkIndex'
            : 'chunk-$chunkIndex',
        text: buffer.toString().trim(),
        documentName: documentName,
        documentId: documentId,
        chunkIndex: chunkIndex,
        metadata: ChunkMetadata(
          sectionHeading: documentName,
          pageNumber: 1,
          sectionIndex: 0,
          chunkIndexInSection: chunkIndex,
          totalChunksInSection: 1,
          estimatedTokens: (buffer.length / charsPerToken).round(),
        ),
      ));
    }

    print('   Created ${chunks.length} chunks (fallback)');
    return chunks;
  }
}

/// Document structure (sections and headings)
class DocumentStructure {
  final String documentName;
  final List<DocumentSection> sections;

  const DocumentStructure({
    required this.documentName,
    required this.sections,
  });
}

/// Document section
class DocumentSection {
  final String heading;
  final String text;
  final int pageNumber;
  final int sectionIndex;

  const DocumentSection({
    required this.heading,
    required this.text,
    required this.pageNumber,
    required this.sectionIndex,
  });
}

/// Document chunk with metadata (enhanced)
class DocumentChunk {
  final String id;
  final String text;
  final String documentName;
  final String? documentId;
  final int chunkIndex;
  final ChunkMetadata metadata;

  const DocumentChunk({
    required this.id,
    required this.text,
    required this.documentName,
    this.documentId,
    required this.chunkIndex,
    required this.metadata,
  });

  /// Convert to JSON for storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'documentName': documentName,
        'documentId': documentId,
        'chunkIndex': chunkIndex,
        'metadata': metadata.toJson(),
      };

  /// Create from JSON
  factory DocumentChunk.fromJson(Map<String, dynamic> json) {
    return DocumentChunk(
      id: json['id'] as String,
      text: json['text'] as String,
      documentName: json['documentName'] as String,
      documentId: json['documentId'] as String?,
      chunkIndex: json['chunkIndex'] as int,
      metadata:
          ChunkMetadata.fromJson(json['metadata'] as Map<String, dynamic>),
    );
  }

  @override
  String toString() {
    return 'DocumentChunk(id: $id, '
        'document: $documentName, '
        'section: ${metadata.sectionHeading}, '
        'page: ${metadata.pageNumber}, '
        'tokens: ~${metadata.estimatedTokens})';
  }
}

/// Chunk metadata (comprehensive)
class ChunkMetadata {
  final String sectionHeading;
  final int pageNumber;
  final int sectionIndex;
  final int chunkIndexInSection;
  final int totalChunksInSection;
  final int estimatedTokens;

  const ChunkMetadata({
    required this.sectionHeading,
    required this.pageNumber,
    required this.sectionIndex,
    required this.chunkIndexInSection,
    required this.totalChunksInSection,
    required this.estimatedTokens,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
        'sectionHeading': sectionHeading,
        'pageNumber': pageNumber,
        'sectionIndex': sectionIndex,
        'chunkIndexInSection': chunkIndexInSection,
        'totalChunksInSection': totalChunksInSection,
        'estimatedTokens': estimatedTokens,
      };

  /// Create from JSON
  factory ChunkMetadata.fromJson(Map<String, dynamic> json) {
    return ChunkMetadata(
      sectionHeading: json['sectionHeading'] as String,
      pageNumber: json['pageNumber'] as int,
      sectionIndex: json['sectionIndex'] as int,
      chunkIndexInSection: json['chunkIndexInSection'] as int,
      totalChunksInSection: json['totalChunksInSection'] as int,
      estimatedTokens: json['estimatedTokens'] as int,
    );
  }

  @override
  String toString() {
    return 'Metadata(section: $sectionHeading, '
        'page: $pageNumber, '
        'chunk: $chunkIndexInSection/$totalChunksInSection, '
        'tokens: ~$estimatedTokens)';
  }
}

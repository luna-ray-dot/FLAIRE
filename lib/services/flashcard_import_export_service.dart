import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../models/flashcard.dart' as models;
import '../core/result/result.dart';

/// Service for importing and exporting flashcards
///
/// Supports:
/// - Anki (.apkg) - SQLite-based package format
/// - Quizlet (JSON export format)
/// - CSV/TSV - Universal spreadsheet format
/// - SuperMemo Q&A format
/// - Mnemosyne format
class FlashcardImportExportService {
  // ============================================================================
  // CSV/TSV IMPORT/EXPORT
  // ============================================================================

  /// Import flashcards from CSV content
  ///
  /// Expected columns: front,back,tags,topic (headers optional)
  /// Auto-detects: comma, tab, semicolon delimiters
  Future<Result<List<ImportedCard>>> importFromCSV(
    String csvContent, {
    bool hasHeader = true,
    String? customDelimiter,
  }) async {
    try {
      final lines = csvContent
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      if (lines.isEmpty) {
        return Result.error('CSV file is empty');
      }

      // Detect delimiter if not specified
      final delimiter = customDelimiter ?? _detectDelimiter(lines.first);

      // Parse header if present
      int startIndex = 0;
      Map<String, int>? columnMap;

      if (hasHeader) {
        columnMap = _parseCSVHeader(lines.first, delimiter);
        startIndex = 1;
      }

      final flashcards = <ImportedCard>[];

      for (int i = startIndex; i < lines.length; i++) {
        final fields = _parseCSVLine(lines[i], delimiter);

        if (fields.length < 2) continue; // Need at least front and back

        String front, back;
        String? tags, topic, hint;

        if (columnMap != null) {
          front = _getFieldByColumn(fields, columnMap, 'front') ??
              _getFieldByColumn(fields, columnMap, 'question') ??
              (fields.isNotEmpty ? fields[0] : '');
          back = _getFieldByColumn(fields, columnMap, 'back') ??
              _getFieldByColumn(fields, columnMap, 'answer') ??
              (fields.length > 1 ? fields[1] : '');
          tags = _getFieldByColumn(fields, columnMap, 'tags');
          topic = _getFieldByColumn(fields, columnMap, 'topic') ??
              _getFieldByColumn(fields, columnMap, 'deck');
          hint = _getFieldByColumn(fields, columnMap, 'hint');
        } else {
          front = fields[0];
          back = fields[1];
          tags = fields.length > 2 ? fields[2] : null;
          topic = fields.length > 3 ? fields[3] : null;
        }

        if (front.isEmpty || back.isEmpty) continue;

        flashcards.add(ImportedCard(
          front: front,
          back: back,
          tags:
              tags?.split(RegExp(r'[,;|]')).map((t) => t.trim()).toList() ?? [],
          topic: topic ?? 'Imported',
          hint: hint,
        ));
      }

      return Result.success(flashcards);
    } catch (e) {
      return Result.error('Failed to import CSV: $e');
    }
  }

  /// Export flashcards to CSV format
  String exportToCSV(
    List<models.Flashcard> flashcards, {
    String delimiter = ',',
    bool includeHeader = true,
    bool includeMetadata = false,
  }) {
    final buffer = StringBuffer();

    if (includeHeader) {
      final headers = ['front', 'back', 'tags', 'topic'];
      if (includeMetadata) {
        headers.addAll([
          'difficulty',
          'interval',
          'ease_factor',
          'review_count',
          'last_reviewed'
        ]);
      }
      buffer.writeln(headers.join(delimiter));
    }

    for (final card in flashcards) {
      final fields = [
        _escapeCSVField(card.displayContent, delimiter),
        _escapeCSVField(card.testContent, delimiter),
        _escapeCSVField(card.tags.join(', '), delimiter),
        _escapeCSVField(card.topic, delimiter),
      ];

      if (includeMetadata) {
        fields.addAll([
          card.difficulty.toString(),
          card.interval.toString(),
          card.easeFactor.toString(),
          card.reviewCount.toString(),
          card.lastReviewedAt?.toIso8601String() ?? '',
        ]);
      }

      buffer.writeln(fields.join(delimiter));
    }

    return buffer.toString();
  }

  // ============================================================================
  // QUIZLET IMPORT/EXPORT
  // ============================================================================

  /// Import flashcards from Quizlet JSON export
  Future<Result<List<ImportedCard>>> importFromQuizlet(
      String jsonContent) async {
    try {
      final data = jsonDecode(jsonContent);
      final flashcards = <ImportedCard>[];

      // Quizlet export format: { "terms": [{ "term": "...", "definition": "..." }] }
      // Or: [{ "front": "...", "back": "..." }]

      List<dynamic> terms;
      if (data is Map && data.containsKey('terms')) {
        terms = data['terms'] as List;
      } else if (data is List) {
        terms = data;
      } else {
        return Result.error('Unrecognized Quizlet format');
      }

      for (int i = 0; i < terms.length; i++) {
        final term = terms[i] as Map<String, dynamic>;

        final front = term['term'] ?? term['front'] ?? term['question'] ?? '';
        final back = term['definition'] ?? term['back'] ?? term['answer'] ?? '';

        if (front.toString().isEmpty || back.toString().isEmpty) continue;

        flashcards.add(ImportedCard(
          front: front.toString(),
          back: back.toString(),
          tags: term['labels'] != null ? List<String>.from(term['labels']) : [],
          topic: 'Quizlet Import',
          imageUrl: term['image']?['url'],
        ));
      }

      return Result.success(flashcards);
    } catch (e) {
      return Result.error('Failed to import Quizlet data: $e');
    }
  }

  /// Export flashcards to Quizlet JSON format
  String exportToQuizlet(List<models.Flashcard> flashcards,
      {String? setTitle}) {
    final terms = flashcards
        .map((card) => {
              'term': card.displayContent,
              'definition': card.testContent,
              if (card.imageUrl != null) 'image': {'url': card.imageUrl},
              'labels': card.tags,
            })
        .toList();

    return jsonEncode({
      'title': setTitle ?? 'Flashcard Export',
      'terms': terms,
      'exported_at': DateTime.now().toIso8601String(),
    });
  }

  // ============================================================================
  // ANKI IMPORT (Partial - Full .apkg requires SQLite)
  // ============================================================================

  /// Import flashcards from Anki text export (Tab-separated)
  ///
  /// Note: Full .apkg import requires SQLite which isn't available in pure Dart.
  /// This handles the text export format from Anki.
  Future<Result<List<ImportedCard>>> importFromAnkiText(
      String textContent) async {
    // Anki text export is tab-separated: front\tback\ttags
    return importFromCSV(textContent, customDelimiter: '\t', hasHeader: false);
  }

  /// Parse Anki .apkg file structure (ZIP with SQLite DB)
  ///
  /// Note: This extracts metadata but actual card import needs SQLite.
  /// Returns media files and basic structure info.
  Future<Result<AnkiPackageInfo>> parseAnkiPackage(Uint8List apkgBytes) async {
    try {
      final archive = ZipDecoder().decodeBytes(apkgBytes);

      String? collectionJson;
      final mediaFiles = <String, Uint8List>{};
      bool hasSqlite = false;

      for (final file in archive) {
        if (file.isFile) {
          if (file.name == 'collection.anki2' ||
              file.name == 'collection.anki21') {
            hasSqlite = true;
          } else if (file.name == 'media') {
            // Media manifest is JSON mapping numbers to filenames
            collectionJson = utf8.decode(file.content as List<int>);
          } else if (RegExp(r'^\d+$').hasMatch(file.name)) {
            // Numbered files are media
            mediaFiles[file.name] =
                Uint8List.fromList(file.content as List<int>);
          }
        }
      }

      Map<String, String>? mediaManifest;
      if (collectionJson != null) {
        try {
          mediaManifest = Map<String, String>.from(jsonDecode(collectionJson));
        } catch (_) {}
      }

      return Result.success(AnkiPackageInfo(
        hasSqliteCollection: hasSqlite,
        mediaCount: mediaFiles.length,
        mediaManifest: mediaManifest,
        mediaFiles: mediaFiles,
      ));
    } catch (e) {
      return Result.error('Failed to parse Anki package: $e');
    }
  }

  /// Export flashcards to Anki-compatible text format
  String exportToAnkiText(
    List<models.Flashcard> flashcards, {
    bool includeTags = true,
    String separator = '\t',
  }) {
    final buffer = StringBuffer();

    // Anki import format: front<tab>back<tab>tags
    for (final card in flashcards) {
      buffer.write(_escapeAnkiField(card.displayContent));
      buffer.write(separator);
      buffer.write(_escapeAnkiField(card.testContent));

      if (includeTags && card.tags.isNotEmpty) {
        buffer.write(separator);
        buffer.write(card.tags.join(' '));
      }

      buffer.writeln();
    }

    return buffer.toString();
  }

  // ============================================================================
  // SUPERMEMO Q&A FORMAT
  // ============================================================================

  /// Import from SuperMemo Q&A format
  Future<Result<List<ImportedCard>>> importFromSuperMemo(String content) async {
    try {
      final flashcards = <ImportedCard>[];

      // SuperMemo Q&A format:
      // Q: Question text
      // A: Answer text

      final qaPattern = RegExp(
        r'Q:\s*(.*?)\s*A:\s*(.*?)(?=Q:|$)',
        dotAll: true,
      );

      final matches = qaPattern.allMatches(content);

      for (int i = 0; i < matches.length; i++) {
        final match = matches.elementAt(i);
        final front = match.group(1)?.trim() ?? '';
        final back = match.group(2)?.trim() ?? '';

        if (front.isNotEmpty && back.isNotEmpty) {
          flashcards.add(ImportedCard(
            front: front,
            back: back,
            tags: [],
            topic: 'SuperMemo Import',
          ));
        }
      }

      return Result.success(flashcards);
    } catch (e) {
      return Result.error('Failed to import SuperMemo format: $e');
    }
  }

  /// Export to SuperMemo Q&A format
  String exportToSuperMemo(List<models.Flashcard> flashcards) {
    final buffer = StringBuffer();

    for (final card in flashcards) {
      buffer.writeln('Q: ${card.displayContent}');
      buffer.writeln('A: ${card.testContent}');
      buffer.writeln();
    }

    return buffer.toString();
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  String _detectDelimiter(String line) {
    // Count potential delimiters
    final commaCount = ','.allMatches(line).length;
    final tabCount = '\t'.allMatches(line).length;
    final semicolonCount = ';'.allMatches(line).length;

    if (tabCount > 0 && tabCount >= commaCount && tabCount >= semicolonCount) {
      return '\t';
    } else if (semicolonCount > 0 && semicolonCount >= commaCount) {
      return ';';
    }
    return ',';
  }

  Map<String, int> _parseCSVHeader(String headerLine, String delimiter) {
    final columns = _parseCSVLine(headerLine, delimiter);
    final map = <String, int>{};

    for (int i = 0; i < columns.length; i++) {
      map[columns[i].toLowerCase().trim()] = i;
    }

    return map;
  }

  List<String> _parseCSVLine(String line, String delimiter) {
    final fields = <String>[];
    var field = StringBuffer();
    var inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          // Escaped quote
          field.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == delimiter && !inQuotes) {
        fields.add(field.toString());
        field = StringBuffer();
      } else {
        field.write(char);
      }
    }

    fields.add(field.toString());
    return fields;
  }

  String? _getFieldByColumn(
      List<String> fields, Map<String, int> columnMap, String columnName) {
    final index = columnMap[columnName.toLowerCase()];
    if (index != null && index < fields.length) {
      return fields[index];
    }
    return null;
  }

  String _escapeCSVField(String field, String delimiter) {
    if (field.contains(delimiter) ||
        field.contains('"') ||
        field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  String _escapeAnkiField(String field) {
    // Anki uses HTML in fields
    return field.replaceAll('\t', '    ').replaceAll('\n', '<br>');
  }
}

/// Intermediate representation of an imported flashcard
/// Used before converting to the full Flashcard model
class ImportedCard {
  final String front;
  final String back;
  final List<String> tags;
  final String topic;
  final String? hint;
  final String? imageUrl;

  ImportedCard({
    required this.front,
    required this.back,
    required this.tags,
    required this.topic,
    this.hint,
    this.imageUrl,
  });

  /// Convert to full Flashcard model with required fields
  models.Flashcard toFlashcard({
    required String userId,
    required String subjectId,
    required String documentId,
    required String deckId,
  }) {
    return models.Flashcard(
      id: 'import_${DateTime.now().millisecondsSinceEpoch}_${front.hashCode}',
      userId: userId,
      subjectId: subjectId,
      documentId: documentId,
      deckId: deckId,
      front: front,
      back: back,
      topic: topic,
      tags: tags,
      difficulty: 1,
      createdAt: DateTime.now(),
      nextReviewDate: DateTime.now(),
      reviewCount: 0,
      easeFactor: 2.5,
      interval: 1,
      repetition: 0,
      totalReviews: 0,
      correctReviews: 0,
      consecutiveCorrect: 0,
      hint: hint,
      imageUrl: imageUrl,
    );
  }
}

/// Information extracted from an Anki package
class AnkiPackageInfo {
  final bool hasSqliteCollection;
  final int mediaCount;
  final Map<String, String>? mediaManifest;
  final Map<String, Uint8List> mediaFiles;

  AnkiPackageInfo({
    required this.hasSqliteCollection,
    required this.mediaCount,
    this.mediaManifest,
    required this.mediaFiles,
  });
}

/// Supported import/export formats
enum FlashcardFormat {
  csv('CSV', '.csv', 'text/csv'),
  tsv('TSV (Tab-separated)', '.tsv', 'text/tab-separated-values'),
  ankiText('Anki Text Export', '.txt', 'text/plain'),
  quizletJson('Quizlet JSON', '.json', 'application/json'),
  superMemoQA('SuperMemo Q&A', '.txt', 'text/plain');

  final String displayName;
  final String extension;
  final String mimeType;

  const FlashcardFormat(this.displayName, this.extension, this.mimeType);
}

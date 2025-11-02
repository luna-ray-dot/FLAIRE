import 'dart:io';
import '../../utils/logger.dart';
import '../../models/advanced_study_tools.dart';

/// Advanced citation import/export service supporting multiple formats
class CitationIOService {
  /// Import citations from BibTeX file
  Future<List<Citation>> importFromBibTeX(File file) async {
    try {
      final content = await file.readAsString();
      return _parseBibTeX(content);
    } catch (e) {
      Logger.error('Error importing BibTeX: $e');
      return [];
    }
  }

  /// Parse BibTeX content into Citation objects
  List<Citation> _parseBibTeX(String content) {
    final citations = <Citation>[];

    // Match BibTeX entries: @type{key, field = {value}, ...}
    final entryPattern = RegExp(
      r'@(\w+)\s*\{\s*([^,]+)\s*,\s*((?:[^{}]|\{[^{}]*\})*)\}',
      multiLine: true,
      caseSensitive: false,
    );

    final matches = entryPattern.allMatches(content);

    for (final match in matches) {
      final type = match.group(1)?.toLowerCase() ?? '';
      final key = match.group(2)?.trim() ?? '';
      final fields = match.group(3) ?? '';

      final citation = _parseBibTeXFields(key, type, fields);
      if (citation != null) {
        citations.add(citation);
      }
    }

    Logger.info('Imported ${citations.length} citations from BibTeX');
    return citations;
  }

  /// Parse individual BibTeX fields
  Citation? _parseBibTeXFields(String key, String type, String fieldsContent) {
    final fieldPattern = RegExp(
      r'(\w+)\s*=\s*\{([^{}]*)\}',
      multiLine: true,
    );

    final fields = <String, String>{};
    final matches = fieldPattern.allMatches(fieldsContent);

    for (final match in matches) {
      final fieldName = match.group(1)?.toLowerCase() ?? '';
      final fieldValue = match.group(2)?.trim() ?? '';
      fields[fieldName] = fieldValue;
    }

    final title = fields['title'] ?? 'Untitled';
    final author = fields['author'] ?? fields['editor'] ?? 'Unknown Author';
    final year = fields['year'] ?? DateTime.now().year.toString();
    final source = fields['journal'] ??
        fields['booktitle'] ??
        fields['publisher'] ??
        fields['school'] ??
        'Unknown Source';
    final url = fields['url'] ?? fields['doi'] ?? '';
    final note = fields['note'] ?? fields['abstract'] ?? '';

    return Citation(
      id: 'bibtex_import_${DateTime.now().millisecondsSinceEpoch}_${key.hashCode}',
      title: title,
      author: author.replaceAll(' and ', ', '),
      source: source,
      url: url,
      citationStyle: 'BibTeX',
      notes: note,
      tags: 'imported, bibtex, type:$type, year:$year',
      createdAt: DateTime.now(),
      lastUpdated: DateTime.now(),
    );
  }

  /// Export citations to RIS format
  String exportToRIS(List<Citation> citations) {
    final buffer = StringBuffer();

    for (final citation in citations) {
      final year = _extractYear(citation.tags ?? '');

      // RIS format uses specific type codes
      buffer.writeln('TY  - JOUR'); // Journal article (default)
      buffer.writeln('AU  - ${citation.author}');
      buffer.writeln('TI  - ${citation.title}');
      buffer.writeln('JO  - ${citation.source}');
      buffer.writeln('PY  - $year');

      if (citation.url.isNotEmpty) {
        buffer.writeln('UR  - ${citation.url}');
      }

      final notes = citation.notes ?? '';
      if (notes.isNotEmpty) {
        buffer.writeln('AB  - $notes');
      }

      buffer.writeln('ER  - '); // End of reference
      buffer.writeln();
    }

    return buffer.toString();
  }

  /// Export citations to EndNote XML format
  String exportToEndNoteXML(List<Citation> citations) {
    final buffer = StringBuffer();

    buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buffer.writeln('<xml>');
    buffer.writeln('  <records>');

    for (final citation in citations) {
      final year = _extractYear(citation.tags ?? '');
      final notes = citation.notes ?? '';

      buffer.writeln('    <record>');
      buffer.writeln(
          '      <database name="Research Tools" path="FLAIRE">FLAIRE.enl</database>');
      buffer
          .writeln('      <source-type name="Journal Article">0</source-type>');
      buffer.writeln(
          '      <rec-number>${citation.id.hashCode.abs()}</rec-number>');
      buffer.writeln('      <ref-type name="Journal Article">17</ref-type>');

      buffer.writeln('      <contributors>');
      buffer.writeln('        <authors>');
      for (final author in citation.author.split(',')) {
        buffer
            .writeln('          <author>${_escapeXML(author.trim())}</author>');
      }
      buffer.writeln('        </authors>');
      buffer.writeln('      </contributors>');

      buffer.writeln('      <titles>');
      buffer.writeln('        <title>${_escapeXML(citation.title)}</title>');
      buffer.writeln(
          '        <secondary-title>${_escapeXML(citation.source)}</secondary-title>');
      buffer.writeln('      </titles>');

      buffer.writeln('      <dates>');
      buffer.writeln('        <year>$year</year>');
      buffer.writeln('      </dates>');

      if (citation.url.isNotEmpty) {
        buffer.writeln('      <urls>');
        buffer.writeln('        <related-urls>');
        buffer.writeln('          <url>${_escapeXML(citation.url)}</url>');
        buffer.writeln('        </related-urls>');
        buffer.writeln('      </urls>');
      }

      if (notes.isNotEmpty) {
        buffer.writeln('      <abstract>${_escapeXML(notes)}</abstract>');
      }

      buffer.writeln('    </record>');
    }

    buffer.writeln('  </records>');
    buffer.writeln('</xml>');

    return buffer.toString();
  }

  /// Import citations from RIS file
  Future<List<Citation>> importFromRIS(File file) async {
    try {
      final content = await file.readAsString();
      return _parseRIS(content);
    } catch (e) {
      Logger.error('Error importing RIS: $e');
      return [];
    }
  }

  /// Parse RIS content into Citation objects
  List<Citation> _parseRIS(String content) {
    final citations = <Citation>[];
    final lines = content.split('\n');

    Map<String, String> currentEntry = {};

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed.startsWith('TY  -')) {
        currentEntry = {};
      } else if (trimmed.startsWith('ER  -')) {
        // End of entry - create citation
        final citation = _createCitationFromRIS(currentEntry);
        if (citation != null) {
          citations.add(citation);
        }
        currentEntry = {};
      } else {
        // Parse field
        final parts = trimmed.split('  - ');
        if (parts.length == 2) {
          final tag = parts[0].trim();
          final value = parts[1].trim();

          if (currentEntry.containsKey(tag)) {
            currentEntry[tag] = '${currentEntry[tag]}, $value';
          } else {
            currentEntry[tag] = value;
          }
        }
      }
    }

    Logger.info('Imported ${citations.length} citations from RIS');
    return citations;
  }

  /// Create Citation from RIS fields
  Citation? _createCitationFromRIS(Map<String, String> fields) {
    if (fields.isEmpty) return null;

    final title = fields['TI'] ?? fields['T1'] ?? 'Untitled';
    final author = fields['AU'] ?? fields['A1'] ?? 'Unknown Author';
    final journal =
        fields['JO'] ?? fields['JF'] ?? fields['T2'] ?? 'Unknown Source';
    final year = fields['PY'] ?? fields['Y1'] ?? DateTime.now().year.toString();
    final url = fields['UR'] ?? fields['L1'] ?? '';
    final abstract = fields['AB'] ?? fields['N2'] ?? '';

    return Citation(
      id: 'ris_import_${DateTime.now().millisecondsSinceEpoch}_${title.hashCode}',
      title: title,
      author: author,
      source: journal,
      url: url,
      citationStyle: 'RIS',
      notes: abstract,
      tags: 'imported, ris, year:$year',
      createdAt: DateTime.now(),
      lastUpdated: DateTime.now(),
    );
  }

  /// Export citations to Word/Google Docs compatible format (HTML)
  String exportToHTML(List<Citation> citations, String citationStyle) {
    final buffer = StringBuffer();

    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html lang="en">');
    buffer.writeln('<head>');
    buffer.writeln('  <meta charset="UTF-8">');
    buffer.writeln(
        '  <meta name="viewport" content="width=device-width, initial-scale=1.0">');
    buffer.writeln('  <title>Bibliography - $citationStyle Style</title>');
    buffer.writeln('  <style>');
    buffer.writeln(
        '    body { font-family: "Times New Roman", serif; line-height: 1.6; margin: 40px; }');
    buffer.writeln('    h1 { text-align: center; margin-bottom: 30px; }');
    buffer.writeln(
        '    .citation { margin-bottom: 12px; text-indent: -36px; padding-left: 36px; }');
    buffer.writeln('  </style>');
    buffer.writeln('</head>');
    buffer.writeln('<body>');
    buffer.writeln('  <h1>Bibliography</h1>');

    // Sort citations alphabetically by author
    final sortedCitations = List<Citation>.from(citations)
      ..sort((a, b) => a.author.compareTo(b.author));

    for (final citation in sortedCitations) {
      final formatted = _formatCitationForStyle(citation, citationStyle);
      buffer.writeln('  <div class="citation">${_escapeHTML(formatted)}</div>');
    }

    buffer.writeln('</body>');
    buffer.writeln('</html>');

    return buffer.toString();
  }

  /// Format citation based on style (simplified - would use CitationService in production)
  String _formatCitationForStyle(Citation citation, String style) {
    final year = _extractYear(citation.tags ?? '');

    switch (style.toUpperCase()) {
      case 'APA':
        return '${citation.author} ($year). ${citation.title}. ${citation.source}.';
      case 'MLA':
        return '${citation.author}. "${citation.title}." ${citation.source}, $year.';
      case 'CHICAGO':
        return '${citation.author}. "${citation.title}." ${citation.source} ($year).';
      default:
        return '${citation.author} ($year). ${citation.title}. ${citation.source}.';
    }
  }

  String _extractYear(String tags) {
    final yearMatch = RegExp(r'year:(\d{4})').firstMatch(tags);
    return yearMatch?.group(1) ?? DateTime.now().year.toString();
  }

  String _escapeXML(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  String _escapeHTML(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  /// Batch import citations from multiple files
  Future<List<Citation>> importBatch(List<File> files) async {
    final allCitations = <Citation>[];

    for (final file in files) {
      final extension = file.path.split('.').last.toLowerCase();

      try {
        List<Citation> citations;

        switch (extension) {
          case 'bib':
          case 'bibtex':
            citations = await importFromBibTeX(file);
            break;
          case 'ris':
            citations = await importFromRIS(file);
            break;
          default:
            Logger.warning('Unsupported file format: $extension');
            continue;
        }

        allCitations.addAll(citations);
      } catch (e) {
        Logger.error('Error importing file ${file.path}: $e');
      }
    }

    Logger.info(
        'Batch import completed: ${allCitations.length} citations from ${files.length} files');
    return allCitations;
  }
}

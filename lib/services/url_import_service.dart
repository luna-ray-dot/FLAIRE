import 'dart:io';
import 'package:dio/dio.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as dom;
import '../utils/logger.dart';

/// Service to fetch content from a URL and convert it into a text file
/// Supports HTML pages (readability-like extraction) and PDFs.
class UrlImportService {
  final Dio _dio;

  UrlImportService([Dio? dio]) : _dio = dio ?? Dio();

  Future<File> fetchToTextFile(String url) async {
    try {
      Logger.info('🔗 Downloading: $url');
      final resp = await _dio.get<List<int>>(url,
          options: Options(
              responseType: ResponseType.bytes,
              followRedirects: true,
              validateStatus: (s) => s != null && s < 400));

      final contentType = resp.headers.value('content-type') ??
          lookupMimeType(url) ??
          'application/octet-stream';

      if (contentType.contains('pdf')) {
        // Save PDF, then caller can pass to existing PDF extraction
        final tmp = await _tempFile(ext: '.pdf');
        await tmp.writeAsBytes(resp.data ?? []);
        Logger.info('✅ PDF downloaded to: ${tmp.path}');
        return tmp;
      }

      // Assume HTML/text
      final bytes = resp.data ?? [];
      final html = String.fromCharCodes(bytes);
      final text = _extractReadableText(html);
      final tmp = await _tempFile(ext: '.txt');
      await tmp.writeAsString(text);
      Logger.info('✅ HTML converted to TXT: ${tmp.path}');
      return tmp;
    } catch (e, st) {
      Logger.error('❌ URL fetch failed', url, e, st);
      rethrow;
    }
  }

  String _extractReadableText(String html) {
    final doc = html_parser.parse(html);

    // Remove scripts/styles/nav/footer
    for (final sel in ['script', 'style', 'nav', 'footer', 'noscript']) {
      doc.querySelectorAll(sel).forEach((e) => e.remove());
    }

    // Prefer main/article if present
    dom.Element? main =
        doc.querySelector('main') ?? doc.querySelector('article');
    final root = main ?? doc.body ?? doc.documentElement;

    if (root == null) {
      // Fallback if entire DOM is malformed
      return html.replaceAll(RegExp(r'<[^>]*>'), ' ').trim();
    }

    // Join paragraphs and headings
    final buffer = StringBuffer();
    for (final el in root.querySelectorAll('h1, h2, h3, h4, h5, h6, p, li')) {
      final text = el.text.trim();
      if (text.isNotEmpty) {
        buffer.writeln(text);
        buffer.writeln();
      }
    }

    final extracted = buffer.toString().trim();
    return extracted.isNotEmpty ? extracted : root.text.trim();
  }

  Future<File> _tempFile({String ext = '.tmp'}) async {
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = p.join(dir.path, 'import_$ts$ext');
    return File(path);
  }
}

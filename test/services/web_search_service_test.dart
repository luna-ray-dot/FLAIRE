import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/services/web_search_service.dart';

void main() {
  group('WebSearchService', () {
    test('getPageContent returns error string on invalid url', () async {
      final svc = WebSearchService();
      final content = await svc.getPageContent('https://invalid.invalid/');
      expect(content, isNotEmpty);
    });

    test('WebSearchResult toMap includes sources when present', () {
      final result = WebSearchResult(
        query: 'q',
        answer: 'a',
        source: 's',
        sources: [
          SearchSource(title: 't', url: 'https://example.com', snippet: 'sn'),
        ],
      );

      final map = result.toMap();
      expect(map['query'], 'q');
      expect(map['sources'], isA<List>());
      expect((map['sources'] as List).length, 1);
    });
  });
}

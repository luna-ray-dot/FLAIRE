import 'package:demo/api.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

Request ask(String path) => Request('GET', Uri.parse('http://localhost/$path'));

void main() {
  group('list', () {
    test('says the name', () async {
      final got = await list(ask('list?name=may'));
      expect(await got.readAsString(), 'reports/may');
    });

    test('answers', () async {
      expect((await list(ask('list?name=june'))).statusCode, 200);
    });
  });

  test('is healthy', () => expect(health(ask('health')).statusCode, 200));
}

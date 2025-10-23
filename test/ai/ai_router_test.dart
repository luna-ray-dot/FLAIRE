import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/services/ai/ai_router.dart';
import 'package:flaire/services/ai/ai_backend.dart';
import 'package:flaire/core/result/result.dart';

class _FakeBackend implements AIBackend {
  _FakeBackend(this.name, {this.shouldFail = false});
  @override
  final String name;
  @override
  bool get supportsStreaming => false;
  final bool shouldFail;

  int calls = 0;

  @override
  Future<Result<Map<String, dynamic>>> chat(
      Map<String, dynamic> requestBody) async {
    calls++;
    if (shouldFail) {
      return Result.error('backend $name failed');
    }
    return Result.success({
      'choices': [
        {
          'message': {'content': 'ok from $name'}
        }
      ]
    });
  }
}

void main() {
  group('AIRouter routing', () {
    test('creative task routes to Claude when available', () async {
      final openai = _FakeBackend('openai');
      final claude = _FakeBackend('claude');
      final router = AIRouter(backends: [openai, claude]);

      final res = await router.chat({'task': 'creative', 'messages': []});
      expect(res.isSuccess, true);
      expect(claude.calls, 1);
      expect(openai.calls, 0);
    });

    test('images route to Gemini', () async {
      final openai = _FakeBackend('openai');
      final gemini = _FakeBackend('gemini');
      final router = AIRouter(backends: [openai, gemini]);

      final res = await router.chat({
        'task': 'vision',
        'images': ['x'],
        'messages': []
      });
      expect(res.isSuccess, true);
      expect(gemini.calls, 1);
      expect(openai.calls, 0);
    });

    test('default falls back to OpenAI', () async {
      final openai = _FakeBackend('openai');
      final router = AIRouter(backends: [openai]);

      final res = await router.chat({
        'messages': [
          {'role': 'user', 'content': 'hello'}
        ]
      });
      expect(res.isSuccess, true);
      expect(openai.calls, 1);
    });

    test('fallback chain tries next backend on error', () async {
      final failingClaude = _FakeBackend('claude', shouldFail: true);
      final openai = _FakeBackend('openai');
      final router = AIRouter(backends: [failingClaude, openai]);

      final res = await router.chat({'task': 'creative', 'messages': []});
      expect(res.isSuccess, true);
      expect(failingClaude.calls, 1);
      expect(openai.calls, 1);
    });
  });
}

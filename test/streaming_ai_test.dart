import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/services/streaming_ai_service.dart' as ai_service;
import 'package:flaire/providers/streaming_provider.dart';
import 'dart:async';

void main() {
  group('StreamingAIService Tests', () {
    test('StreamChunk contains token and full text', () {
      final chunk = ai_service.StreamChunk(
        token: 'Hello',
        fullText: 'Hello World',
      );

      expect(chunk.token, 'Hello');
      expect(chunk.fullText, 'Hello World');
    });

    test('StreamingException contains message', () {
      final exception = ai_service.StreamingException('Test error');

      expect(exception.message, 'Test error');
      expect(exception.toString(), contains('Test error'));
    });
  });

  group('StreamingProvider Tests', () {
    late StreamingProvider provider;

    setUp(() {
      provider = StreamingProvider();
    });

    tearDown(() {
      provider.dispose();
    });

    test('Initial state is idle', () {
      expect(provider.state, StreamingState.idle);
      expect(provider.isStreaming, false);
      expect(provider.isComplete, false);
      expect(provider.hasError, false);
      expect(provider.accumulatedText, '');
    });

    test('State changes to streaming when started', () async {
      final controller = StreamController<String>();

      provider.startStreaming(stream: controller.stream);

      expect(provider.state, StreamingState.streaming);
      expect(provider.isStreaming, true);

      await controller.close();
    });

    test('Accumulates text from stream', () async {
      final controller = StreamController<String>();
      final completer = Completer<void>();

      provider.startStreaming(
        stream: controller.stream,
        onComplete: completer.complete,
      );

      controller.add('Hello');
      await Future.delayed(Duration(milliseconds: 10));
      expect(provider.accumulatedText, 'Hello');

      controller.add(' World');
      await Future.delayed(Duration(milliseconds: 10));
      expect(provider.accumulatedText, 'Hello World');

      await controller.close();
      await completer.future;

      expect(provider.state, StreamingState.complete);
      expect(provider.isComplete, true);
    });

    test('Handles errors correctly', () async {
      final controller = StreamController<String>();
      final errorCompleter = Completer<Object>();

      provider.startStreaming(
        stream: controller.stream,
        onError: errorCompleter.complete,
      );

      final testError = Exception('Test error');
      controller.addError(testError);

      await errorCompleter.future;

      expect(provider.state, StreamingState.error);
      expect(provider.hasError, true);
      expect(provider.error, isNotNull);
    });

    test('Cancellation works correctly', () async {
      final controller = StreamController<String>();

      provider.startStreaming(stream: controller.stream);
      expect(provider.isStreaming, true);

      provider.cancelStreaming();

      expect(provider.state, StreamingState.cancelled);
      expect(provider.isStreaming, false);

      await controller.close();
    });

    test('Reset clears state and text', () async {
      final controller = StreamController<String>();

      provider.startStreaming(stream: controller.stream);
      controller.add('Test');
      await Future.delayed(Duration(milliseconds: 10));

      provider.reset();

      expect(provider.state, StreamingState.idle);
      expect(provider.accumulatedText, '');
      expect(provider.error, null);

      await controller.close();
    });

    test('Multiple streams cancel previous ones', () async {
      final controller1 = StreamController<String>();
      final controller2 = StreamController<String>();

      // Start first stream
      provider.startStreaming(stream: controller1.stream);
      controller1.add('First');
      await Future.delayed(Duration(milliseconds: 10));

      // Start second stream (should cancel first)
      provider.startStreaming(stream: controller2.stream);
      controller2.add('Second');
      await Future.delayed(Duration(milliseconds: 10));

      expect(provider.accumulatedText, 'Second');

      await controller1.close();
      await controller2.close();
    });

    test('Notifies listeners on state changes', () async {
      final controller = StreamController<String>();
      int notificationCount = 0;

      provider.addListener(() {
        notificationCount++;
      });

      provider.startStreaming(stream: controller.stream);
      await Future.delayed(Duration(milliseconds: 10));

      controller.add('Test');
      await Future.delayed(Duration(milliseconds: 10));

      expect(notificationCount, greaterThan(0));

      await controller.close();
    });
  });

  group('StreamingStateExtension Tests', () {
    test('Description returns correct strings', () {
      expect(StreamingState.idle.description, 'Ready');
      expect(StreamingState.streaming.description, 'Streaming...');
      expect(StreamingState.complete.description, 'Complete');
      expect(StreamingState.error.description, 'Error');
      expect(StreamingState.cancelled.description, 'Cancelled');
    });

    test('isActive returns true only for streaming', () {
      expect(StreamingState.idle.isActive, false);
      expect(StreamingState.streaming.isActive, true);
      expect(StreamingState.complete.isActive, false);
      expect(StreamingState.error.isActive, false);
      expect(StreamingState.cancelled.isActive, false);
    });

    test('isFinished returns true for terminal states', () {
      expect(StreamingState.idle.isFinished, false);
      expect(StreamingState.streaming.isFinished, false);
      expect(StreamingState.complete.isFinished, true);
      expect(StreamingState.error.isFinished, true);
      expect(StreamingState.cancelled.isFinished, true);
    });
  });

  group('Integration Tests', () {
    test('StreamingProvider works with mock stream', () async {
      final provider = StreamingProvider();
      final completer = Completer<void>();

      // Create mock token stream
      final tokens = ['Hello', ' ', 'World', '!'];
      final controller = StreamController<String>();

      provider.startStreaming(
        stream: controller.stream,
        onComplete: completer.complete,
      );

      // Simulate streaming tokens
      for (final token in tokens) {
        controller.add(token);
        await Future.delayed(Duration(milliseconds: 50));
      }

      await controller.close();
      await completer.future;

      expect(provider.accumulatedText, 'Hello World!');
      expect(provider.state, StreamingState.complete);

      provider.dispose();
    });

    test('Error recovery works correctly', () async {
      final provider = StreamingProvider();
      final controller = StreamController<String>();

      Object? capturedError;
      provider.startStreaming(
        stream: controller.stream,
        onError: (error) {
          capturedError = error;
        },
      );

      controller.add('Before error');
      await Future.delayed(Duration(milliseconds: 10));

      final testError = Exception('Network error');
      controller.addError(testError);
      await Future.delayed(Duration(milliseconds: 10));

      expect(provider.hasError, true);
      expect(capturedError, isNotNull);
      expect(provider.accumulatedText, 'Before error');

      // Reset and try again
      provider.reset();
      expect(provider.state, StreamingState.idle);
      expect(provider.accumulatedText, '');

      await controller.close();
      provider.dispose();
    });
  });

  group('Performance Tests', () {
    test('Handles rapid token streaming', () async {
      final provider = StreamingProvider();
      final controller = StreamController<String>();
      final completer = Completer<void>();

      provider.startStreaming(
        stream: controller.stream,
        onComplete: completer.complete,
      );

      // Stream 1000 tokens rapidly
      for (int i = 0; i < 1000; i++) {
        controller.add('$i ');
      }

      await Future.delayed(Duration(milliseconds: 100));
      await controller.close();
      await completer.future;

      expect(provider.accumulatedText.split(' ').length, greaterThan(500));
      expect(provider.state, StreamingState.complete);

      provider.dispose();
    });

    test('Memory cleanup after disposal', () async {
      final provider = StreamingProvider();
      final controller = StreamController<String>();

      provider.startStreaming(stream: controller.stream);

      for (int i = 0; i < 100; i++) {
        controller.add('Token $i ');
      }

      await Future.delayed(Duration(milliseconds: 50));

      provider.dispose();
      await controller.close();

      // Should not throw after disposal
      expect(() => provider.accumulatedText, returnsNormally);
    });
  });
}

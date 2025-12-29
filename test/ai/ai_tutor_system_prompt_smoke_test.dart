import 'package:flutter_test/flutter_test.dart';

import 'package:flaire/config/ai_tutor_system_prompts.dart';

void main() {
  test('AITutorSystemPrompts.ultraSmartTutor includes key tutor modules', () {
    final prompt = AITutorSystemPrompts.ultraSmartTutor;

    // High-level routing should be present because ultraSmartTutor points to autoModeTutor.
    expect(prompt, contains('AUTO-MODE ROUTING'));

    // Tutor quality modules.
    expect(prompt, contains('TEACH-BACK AND MASTERY CHECK'));
    expect(prompt, contains('PRACTICE AND MINI-QUIZZES'));
    expect(prompt, contains('ADAPTIVE DIFFICULTY LADDER'));
    expect(prompt, contains('MISCONCEPTION REPAIR PROTOCOL'));
    expect(prompt, contains('SPACED REPETITION AND RETENTION'));

    // Formatting behavior (humanlike, no emphasis markers) module.
    expect(prompt, contains('HUMANLIKE FORMATTING (important)'));
  });
}

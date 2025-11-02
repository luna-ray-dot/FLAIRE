// Thin compatibility adapter to ChatGPTServiceV2.
// Preserves the legacy ChatGPTService API while delegating to ChatGPTServiceV2.

import '../core/result/result.dart';
import 'chatgpt_service_v2.dart';

class ChatGPTService {
  ChatGPTService({required String apiKey})
      : _v2 = ChatGPTServiceV2(apiKey: apiKey);

  final ChatGPTServiceV2 _v2;

  void dispose() => _v2.dispose();

  Future<Map<String, dynamic>> analyzeOnboardingAnswers(
    Map<String, String> answers,
  ) async {
    final res = await _v2.analyzeOnboardingAnswers(answers);
    if (res.isError) throw Exception(res.errorMessage);
    return res.data!;
  }

  Future<Map<String, dynamic>> analyzeDocument({
    required String extractedText,
    required String fileName,
  }) async {
    final res = await _v2.analyzeDocument(
      extractedText: extractedText,
      fileName: fileName,
    );
    if (res.isError) throw Exception(res.errorMessage);
    return res.data!;
  }

  Future<Map<String, dynamic>> generateTimetable({
    required Map<String, dynamic> studentProfile,
    required List<Map<String, dynamic>> subjects,
    required Map<String, dynamic> preferences,
    Map<String, dynamic>? weaknessesData,
  }) async {
    final profile = Map<String, dynamic>.from(studentProfile)
      ..['preferences'] = preferences;
    final res = await _v2.generateTimetable(
      studentProfile: profile,
      subjects: subjects,
      weaknesses: weaknessesData ?? <String, dynamic>{},
    );
    if (res.isError) throw Exception(res.errorMessage);
    return res.data!;
  }

  Future<Map<String, dynamic>> generateDailyFlashcards({
    required String subject,
    required String topicName,
    required String sourceMaterial,
    required Map<String, dynamic> studentProfile,
    required Map<String, dynamic>? yesterdayPerformance,
    List<Map<String, dynamic>>? pendingReviewConcepts,
  }) async {
    final res = await _v2.generateDailyFlashcards(
      subject: subject,
      topic: topicName,
      sourceMaterial: sourceMaterial,
      studentProfile: studentProfile,
      performanceHistory: yesterdayPerformance ?? <String, dynamic>{},
      pendingReviews: pendingReviewConcepts ?? <Map<String, dynamic>>[],
    );
    if (res.isError) throw Exception(res.errorMessage);
    return res.data!;
  }

  Future<String> chatWithTutor({
    required String question,
    required String subjectContext,
    required List<String> relevantNotes,
    required Map<String, dynamic> studentProfile,
    List<Map<String, dynamic>>? recentMistakes,
  }) async {
    final String? notes =
        relevantNotes.isNotEmpty ? relevantNotes.join('\n') : null;
    final Result<String> res = await _v2.chatWithTutor(
      question: question,
      context: subjectContext,
      recentMistakes: recentMistakes ?? <Map<String, dynamic>>[],
      notes: notes,
    );
    if (res.isError) throw Exception(res.errorMessage);
    return res.data!;
  }

  /// Generic chat completion for Socratic tutoring and other custom use cases
  Future<String> getChatCompletion({
    required List<Map<String, String>> messages,
    String? model,
    double temperature = 0.7,
    int? maxTokens,
  }) async {
    final Result<String> res = await _v2.chatWithMessages(
      messages: messages,
      model: model,
      temperature: temperature,
      maxTokens: maxTokens,
    );
    if (res.isError) throw Exception(res.errorMessage);
    return res.data!;
  }
}

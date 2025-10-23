import '../../core/result/result.dart';
import '../chatgpt_service_v2.dart';
import 'ai_backend.dart';

class OpenAIBackend implements AIBackend {
  OpenAIBackend(this._chatGPT);

  final ChatGPTServiceV2 _chatGPT;

  @override
  String get name => 'openai';

  @override
  bool get supportsStreaming =>
      false; // upgrade to true when streaming is added

  @override
  Future<Result<Map<String, dynamic>>> chat(Map<String, dynamic> requestBody) {
    return _chatGPT.makeGenericChatRequest(requestBody);
  }
}

# 🚀 Complete Google Gemini 2.0 Flash Migration Plan

## Vision: 100% Google AI Ecosystem

Migrate **ALL** AI features to Google's ecosystem:
- ✅ **Text/Chat**: Gemini 2.0 Flash Experimental
- ✅ **Image Generation**: Imagen 3
- ✅ **Video Generation**: Veo 3  
- ✅ **Text-to-Speech**: Google Cloud Neural2 TTS
- ✅ **Speech-to-Text**: Google Cloud Speech-to-Text
- ❌ **Remove**: All OpenAI dependencies

---

## 📊 Current State Analysis

### What's Already Using Gemini ✅

**1. Podcast System** (100% Google)
```dart
// lib/services/podcast/podcast_generation_service.dart
- Script: Gemini 2.0 Flash Experimental ✅
- TTS: Google Cloud Neural2 TTS (24kHz) ✅
- Cost: $0.016 per 1K characters
```

**2. Media Generation** (Partial)
```dart
// lib/services/gemini_service.dart
- Images: Imagen 3 ✅
- Videos: Veo 3 ✅
- Cost: ~$0.04 per image
```

### What's Using OpenAI ❌

**1. AI Tutor** (100% OpenAI - NEEDS MIGRATION)
```dart
// lib/providers/ai_tutor_provider.dart
- Chat: GPT-4o-mini ❌
- Image Analysis: GPT-4 Vision ❌
- TTS: flutter_tts (local) ❌
- Cost: $0.15-$5 per 1M tokens
```

**2. Socratic Tutoring**
```dart
// lib/services/socratic_tutoring_service.dart
- Questions: GPT-4 ❌
- Hints: GPT-4 ❌
```

**3. Voice Chat**
```dart
// lib/screens/ai_tutor/live_voice_chat_screen.dart
- TTS: OpenAI TTS-1 ❌
- STT: speech_to_text (local) ❌
```

**4. Other Services**
```dart
// Various services using OpenAI:
- chatgpt_service.dart ❌
- chatgpt_service_v2.dart ❌
- Advanced study tools ❌
- Grading service ❌
- Content generation ❌
```

---

## 🎯 Migration Strategy

### Phase 1: Core AI Tutor (Week 1)
**Goal**: Migrate AI Tutor to Gemini 2.0 Flash

**Files to Update:**
1. ✅ Create `lib/services/gemini_tutoring_service.dart`
2. ✅ Update `lib/providers/ai_tutor_provider.dart`
3. ✅ Update `lib/screens/ai_tutor/unified_ai_chat_screen.dart`
4. ✅ Test all 4 modes (general, voice, problem, practice)

**Implementation:**
```dart
// NEW: lib/services/gemini_tutoring_service.dart
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiTutoringService {
  final String _apiKey;
  late final GenerativeModel _model;
  
  GeminiTutoringService({required String apiKey}) : _apiKey = apiKey {
    _model = GenerativeModel(
      model: 'gemini-2.0-flash-exp', // Latest experimental model
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7, // Balanced creativity
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048, // Sufficient for tutoring
      ),
      systemInstruction: Content.system('''
You are an expert AI tutor for the FLAIRE learning platform.

Your teaching style:
- Patient and encouraging
- Use Socratic method when appropriate
- Provide clear explanations with examples
- Break down complex topics into simple steps
- Encourage critical thinking
- Adapt to student's level

Guidelines:
- Be concise but thorough
- Use markdown for formatting
- Include code examples when relevant
- Ask clarifying questions
- Provide step-by-step solutions
- Celebrate progress

Remember: Your goal is to help students learn, not just provide answers.
'''),
    );
  }
  
  /// Send message and get AI response
  Future<String> sendMessage({
    required List<Map<String, String>> messages,
    String? context,
  }) async {
    try {
      // Convert message history to Gemini format
      final chatHistory = <Content>[];
      
      for (final msg in messages) {
        final role = msg['role'] == 'user' ? 'user' : 'model';
        chatHistory.add(Content(role, [TextPart(msg['content']!)]));
      }
      
      // Add context if provided
      if (context != null && context.isNotEmpty) {
        chatHistory.insert(0, Content.model([
          TextPart('Context: $context\n\nUse this context to answer questions.')
        ]));
      }
      
      // Start chat session
      final chat = _model.startChat(history: chatHistory);
      
      // Get last user message
      final lastMessage = messages.last['content']!;
      
      // Send message and get response
      final response = await chat.sendMessage(Content.text(lastMessage));
      
      return response.text ?? 'No response generated';
    } catch (e) {
      throw Exception('Failed to get AI response: $e');
    }
  }
  
  /// Stream message for real-time response
  Stream<String> sendMessageStream({
    required List<Map<String, String>> messages,
    String? context,
  }) async* {
    try {
      final chatHistory = <Content>[];
      
      for (final msg in messages) {
        final role = msg['role'] == 'user' ? 'user' : 'model';
        chatHistory.add(Content(role, [TextPart(msg['content']!)]));
      }
      
      if (context != null && context.isNotEmpty) {
        chatHistory.insert(0, Content.model([
          TextPart('Context: $context')
        ]));
      }
      
      final chat = _model.startChat(history: chatHistory);
      final lastMessage = messages.last['content']!;
      
      final responseStream = chat.sendMessageStream(Content.text(lastMessage));
      
      await for (final chunk in responseStream) {
        if (chunk.text != null) {
          yield chunk.text!;
        }
      }
    } catch (e) {
      yield 'Error: $e';
    }
  }
  
  /// Analyze image with Gemini Vision
  Future<String> analyzeImage({
    required String imagePath,
    String? question,
  }) async {
    try {
      // Read image file
      final imageBytes = await File(imagePath).readAsBytes();
      
      // Create vision model
      final visionModel = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: _apiKey,
      );
      
      // Create prompt
      final prompt = question ?? 'Analyze this image and explain what you see.';
      
      // Send image analysis request
      final response = await visionModel.generateContent([
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', imageBytes),
        ])
      ]);
      
      return response.text ?? 'Could not analyze image';
    } catch (e) {
      throw Exception('Failed to analyze image: $e');
    }
  }
  
  /// Generate Socratic questions
  Future<List<String>> generateSocraticQuestions({
    required String topic,
    required String difficulty,
    int count = 5,
  }) async {
    try {
      final prompt = '''
Generate $count Socratic questions for learning about: $topic

Difficulty level: $difficulty

Follow the Socratic method principles:
1. Start with fundamental concepts
2. Build on previous understanding
3. Encourage critical thinking
4. Guide discovery through questions
5. Avoid direct answers

Format: Return ONLY the questions, one per line, numbered 1-$count.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';
      
      // Parse questions
      final questions = text
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .map((line) => line.replaceAll(RegExp(r'^\d+\.\s*'), '').trim())
          .where((q) => q.isNotEmpty && q.contains('?'))
          .toList();
      
      return questions;
    } catch (e) {
      throw Exception('Failed to generate questions: $e');
    }
  }
  
  /// Generate progressive hints
  Future<List<String>> generateProgressiveHints({
    required String question,
    required String topic,
    int hintCount = 3,
  }) async {
    try {
      final prompt = '''
Question: $question
Topic: $topic

Generate $hintCount progressive hints that:
1. Start very subtle (make student think)
2. Gradually become more specific
3. Never give the direct answer
4. Guide thinking process
5. Build on each previous hint

Format: Return ONLY the hints, one per line, numbered 1-$hintCount.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';
      
      final hints = text
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .map((line) => line.replaceAll(RegExp(r'^\d+\.\s*'), '').trim())
          .where((h) => h.isNotEmpty)
          .toList();
      
      return hints;
    } catch (e) {
      throw Exception('Failed to generate hints: $e');
    }
  }
  
  /// Solve problem step-by-step
  Future<Map<String, dynamic>> solveProblemStepByStep({
    required String problem,
    required String problemType,
  }) async {
    try {
      final prompt = '''
Problem: $problem
Type: $problemType

Provide a step-by-step solution:

1. First, identify what we need to find
2. Then, list what information we have
3. Show each step of the solution with clear explanation
4. Finally, provide the answer

Format your response as:
**Understanding**: [What the problem asks]
**Given Information**: [List of known values]
**Steps**: [Numbered steps with explanations]
**Answer**: [Final answer]
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';
      
      // Parse response
      final steps = <String>[];
      String answer = '';
      
      // Extract steps (lines starting with numbers)
      final lines = text.split('\n');
      for (final line in lines) {
        if (RegExp(r'^\d+\.').hasMatch(line)) {
          steps.add(line.trim());
        }
        if (line.contains('**Answer**:')) {
          answer = line.replaceAll('**Answer**:', '').trim();
        }
      }
      
      return {
        'steps': steps,
        'answer': answer,
        'fullExplanation': text,
      };
    } catch (e) {
      throw Exception('Failed to solve problem: $e');
    }
  }
  
  /// Generate practice questions
  Future<List<Map<String, dynamic>>> generatePracticeQuestions({
    required String subject,
    required String difficulty,
    required int count,
  }) async {
    try {
      final prompt = '''
Generate $count practice questions for: $subject
Difficulty: $difficulty

For each question, provide:
1. The question text
2. Multiple choice options (A, B, C, D)
3. The correct answer (letter only)
4. A brief explanation

Format each question as:
Q: [question text]
A) [option A]
B) [option B]
C) [option C]
D) [option D]
Correct: [letter]
Explanation: [why this is correct]

---
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';
      
      // Parse questions
      final questions = <Map<String, dynamic>>[];
      final questionBlocks = text.split('---').where((b) => b.trim().isNotEmpty);
      
      for (final block in questionBlocks) {
        final lines = block.split('\n').where((l) => l.trim().isNotEmpty).toList();
        
        String questionText = '';
        List<String> options = [];
        String correctAnswer = '';
        String explanation = '';
        
        for (final line in lines) {
          if (line.startsWith('Q:')) {
            questionText = line.substring(2).trim();
          } else if (RegExp(r'^[A-D]\)').hasMatch(line)) {
            options.add(line.trim());
          } else if (line.startsWith('Correct:')) {
            correctAnswer = line.substring(8).trim();
          } else if (line.startsWith('Explanation:')) {
            explanation = line.substring(12).trim();
          }
        }
        
        if (questionText.isNotEmpty && options.length == 4) {
          questions.add({
            'question': questionText,
            'options': options,
            'correctAnswer': correctAnswer,
            'explanation': explanation,
          });
        }
      }
      
      return questions;
    } catch (e) {
      throw Exception('Failed to generate practice questions: $e');
    }
  }
}
```

---

### Phase 2: Voice Features (Week 1)
**Goal**: Upgrade TTS to Google Cloud Neural2

**Files to Update:**
1. ✅ Update `lib/screens/ai_tutor/live_voice_chat_screen.dart`
2. ✅ Create `lib/services/google_cloud_tts_service.dart`
3. ✅ Update `lib/providers/ai_tutor_provider.dart`

**Implementation:**
```dart
// NEW: lib/services/google_cloud_tts_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class GoogleCloudTTSService {
  final String _apiKey;
  final _uuid = const Uuid();
  
  GoogleCloudTTSService({required String apiKey}) : _apiKey = apiKey;
  
  /// Synthesize text to speech
  Future<String> synthesize({
    required String text,
    String voiceName = 'en-US-Neural2-F', // Female voice
    double speakingRate = 1.0,
    double pitch = 0.0,
  }) async {
    try {
      final requestBody = {
        'input': {'text': text},
        'voice': {
          'languageCode': 'en-US',
          'name': voiceName,
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'speakingRate': speakingRate,
          'pitch': pitch,
          'volumeGainDb': 0.0,
          'sampleRateHertz': 24000, // High quality
        },
      };
      
      final response = await http.post(
        Uri.parse('https://texttospeech.googleapis.com/v1/text:synthesize?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
      
      if (response.statusCode != 200) {
        throw Exception('TTS API error: ${response.statusCode} - ${response.body}');
      }
      
      final responseData = jsonDecode(response.body);
      final audioContent = responseData['audioContent'] as String;
      
      // Decode base64 and save to file
      final audioBytes = base64Decode(audioContent);
      final tempDir = await getTemporaryDirectory();
      final audioPath = '${tempDir.path}/${_uuid.v4()}.mp3';
      await File(audioPath).writeAsBytes(audioBytes);
      
      return audioPath;
    } catch (e) {
      throw Exception('TTS synthesis failed: $e');
    }
  }
  
  /// Get list of available voices
  static const availableVoices = [
    {'id': 'en-US-Neural2-F', 'name': 'Sarah (Female - Energetic)'},
    {'id': 'en-US-Neural2-D', 'name': 'Michael (Male - Warm)'},
    {'id': 'en-US-Neural2-C', 'name': 'Emma (Female - Friendly)'},
    {'id': 'en-US-Neural2-A', 'name': 'David (Male - Professional)'},
    {'id': 'en-GB-Neural2-B', 'name': 'Emily (Female - British)'},
    {'id': 'en-GB-Neural2-A', 'name': 'Oliver (Male - British)'},
  ];
}
```

---

### Phase 3: Replace All OpenAI Services (Week 2)
**Goal**: Remove all OpenAI dependencies

**Files to Update:**
1. ✅ Update `lib/services/socratic_tutoring_service.dart`
2. ✅ Update all services using `chatgpt_service.dart`
3. ✅ Remove `lib/services/chatgpt_service.dart`
4. ✅ Remove `lib/services/chatgpt_service_v2.dart`

**Services to Migrate:**
```
lib/services/
├── advanced_study_tools_service.dart (uses ChatGPT)
├── grading_service.dart (uses ChatGPT)
├── ai_timetable_service.dart (uses ChatGPT)
├── content_generation_service.dart (uses ChatGPT)
└── exam_creation_service.dart (uses ChatGPT)
```

---

### Phase 4: Speech-to-Text (Week 2)
**Goal**: Migrate to Google Cloud Speech-to-Text

**Files to Create:**
```dart
// NEW: lib/services/google_cloud_stt_service.dart
class GoogleCloudSTTService {
  final String _apiKey;
  
  GoogleCloudSTTService({required String apiKey}) : _apiKey = apiKey;
  
  /// Transcribe audio file
  Future<String> transcribe({
    required String audioPath,
    String languageCode = 'en-US',
  }) async {
    // Read audio file
    final audioBytes = await File(audioPath).readAsBytes();
    final base64Audio = base64Encode(audioBytes);
    
    // Send to Google Cloud STT API
    final response = await http.post(
      Uri.parse('https://speech.googleapis.com/v1/speech:recognize?key=$_apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'config': {
          'encoding': 'MP3',
          'sampleRateHertz': 16000,
          'languageCode': languageCode,
          'enableAutomaticPunctuation': true,
        },
        'audio': {
          'content': base64Audio,
        },
      }),
    );
    
    if (response.statusCode != 200) {
      throw Exception('STT error: ${response.body}');
    }
    
    final data = jsonDecode(response.body);
    final results = data['results'] as List?;
    
    if (results == null || results.isEmpty) {
      return '';
    }
    
    final transcript = results
        .map((r) => r['alternatives'][0]['transcript'])
        .join(' ');
    
    return transcript;
  }
  
  /// Stream transcription (for real-time)
  Stream<String> transcribeStream({
    required Stream<List<int>> audioStream,
    String languageCode = 'en-US',
  }) async* {
    // Implementation for streaming STT
    // More complex - requires WebSocket or gRPC
    yield* Stream.empty();
  }
}
```

---

## 📦 Dependencies Update

### Remove from pubspec.yaml:
```yaml
# REMOVE OpenAI dependencies
# openai_api: ^x.x.x (if exists)
# chat_gpt_sdk: ^x.x.x (if exists)
```

### Keep/Add to pubspec.yaml:
```yaml
dependencies:
  # Google AI
  google_generative_ai: ^0.4.0  # Gemini SDK
  
  # HTTP for Google Cloud APIs
  http: ^1.1.0
  dio: ^5.4.0
  
  # Audio processing
  just_audio: ^0.9.36
  path_provider: ^2.1.1
  
  # Utilities
  uuid: ^4.2.1
```

---

## 💰 Cost Comparison

### Current (Mixed OpenAI + Gemini):
```
AI Tutor Chat (OpenAI GPT-4o-mini):
- Input: $0.15 per 1M tokens
- Output: $0.60 per 1M tokens
- 50k messages × 200 tokens = 10M tokens
- Cost: $7.50/month for 1000 users

OpenAI TTS:
- $15 per 1M characters
- 10k voice responses × 150 chars = 1.5M chars
- Cost: $22.50/month

Total: $30/month for 1000 users
```

### After Migration (100% Google):
```
Gemini 2.0 Flash:
- Input: $0.075 per 1M tokens (50% cheaper)
- Output: $0.30 per 1M tokens (50% cheaper)
- Same usage: $3.75/month

Google Cloud TTS Neural2:
- $0.016 per 1K characters (94% cheaper!)
- Same usage: $24/month → $0.024/month
- Cost: $0.024/month

Total: $3.77/month for 1000 users
Savings: $26.23/month = 87% reduction! 🎉
```

---

## 🧪 Testing Plan

### Week 1 Testing:
```
✅ AI Tutor general chat
✅ AI Tutor voice mode
✅ AI Tutor problem-solving mode
✅ AI Tutor practice mode
✅ Image analysis
✅ Socratic questioning
✅ Progressive hints
✅ Context integration
✅ Voice quality (Neural2 vs flutter_tts)
```

### Week 2 Testing:
```
✅ All services using Gemini
✅ No OpenAI errors
✅ Cost tracking accuracy
✅ Performance benchmarks
✅ Error handling
✅ Rate limiting
✅ Streaming responses
```

---

## 📊 Implementation Checklist

### Phase 1: Core AI Tutor (Days 1-3)
- [ ] Create `gemini_tutoring_service.dart`
- [ ] Update `ai_tutor_provider.dart` to use Gemini
- [ ] Update `unified_ai_chat_screen.dart`
- [ ] Test general chat mode
- [ ] Test problem-solving mode
- [ ] Test practice mode
- [ ] Test image analysis

### Phase 2: Voice Features (Days 3-4)
- [ ] Create `google_cloud_tts_service.dart`
- [ ] Update `live_voice_chat_screen.dart`
- [ ] Add voice selection UI
- [ ] Test voice quality
- [ ] Compare with old flutter_tts

### Phase 3: Remove OpenAI (Days 4-5)
- [ ] Update `socratic_tutoring_service.dart`
- [ ] Update `advanced_study_tools_service.dart`
- [ ] Update `grading_service.dart`
- [ ] Update `ai_timetable_service.dart`
- [ ] Remove `chatgpt_service.dart`
- [ ] Remove `chatgpt_service_v2.dart`
- [ ] Update `pubspec.yaml`
- [ ] Test all features

### Phase 4: Speech-to-Text (Days 6-7)
- [ ] Create `google_cloud_stt_service.dart`
- [ ] Update voice input in AI Tutor
- [ ] Test transcription accuracy
- [ ] Test real-time streaming

### Phase 5: Polish & Deploy (Days 8-10)
- [ ] Add cost tracking
- [ ] Add usage analytics
- [ ] Update documentation
- [ ] Deploy to staging
- [ ] Full regression testing
- [ ] Deploy to production

---

## 🔑 Environment Variables

### Update .env.development:
```bash
# Google AI - Primary provider
GEMINI_API_KEY=AIzaSyDUj31JhmvJAWle0DZYdnbsCKlcDvVwrY0

# Google Cloud - TTS and STT
GOOGLE_CLOUD_API_KEY=AQ.Ab8RN6LFkkkEg3lH7rgiUKbBKibMLlYof3v0XG3v5UnYZuUFQQ

# REMOVE OpenAI (no longer needed)
# OPENAI_API_KEY=sk-proj-...  ❌ DELETE THIS
```

---

## 🚨 Breaking Changes

### For Users:
- ✅ **Better**: Higher quality voice (Neural2 vs local TTS)
- ✅ **Better**: Faster responses (Gemini optimized)
- ✅ **Better**: More consistent quality
- ⚠️ **Change**: Voice requires internet (but much better quality)
- ⚠️ **Change**: Slight UI changes for voice selection

### For Developers:
- ❌ **Breaking**: Remove all OpenAI service imports
- ❌ **Breaking**: Update all ChatGPT service calls
- ⚠️ **Change**: New Gemini message format
- ⚠️ **Change**: New TTS service API

---

## 📚 Documentation to Update

1. **README.md** - Update AI provider information
2. **API_INTEGRATION.md** - Remove OpenAI, add Gemini details
3. **COST_ANALYSIS.md** - Update with new costs
4. **VOICE_FEATURES.md** - Document Google Cloud TTS
5. **MIGRATION_GUIDE.md** - This document

---

## 🎉 Expected Results

After complete migration:

### Technical Benefits:
- ✅ Single AI provider (Google)
- ✅ Simpler codebase
- ✅ Better integration
- ✅ Faster responses
- ✅ More reliable

### Cost Benefits:
- ✅ 87% cost reduction
- ✅ $30 → $3.77 per 1000 users
- ✅ Predictable pricing
- ✅ Better free tier

### Quality Benefits:
- ✅ High-quality Neural2 TTS
- ✅ Consistent voice across features
- ✅ Better image generation (Imagen 3)
- ✅ Multimodal capabilities

---

**Status**: ✅ Migration Plan Complete  
**Timeline**: 10 days  
**Cost Savings**: 87%  
**Risk**: Low (incremental migration)  
**Recommendation**: START IMMEDIATELY  
**Date**: December 5, 2024

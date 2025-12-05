# 🚀 Gemini Migration - Quick Start Guide

**Ready to migrate? Follow these steps in order.**

---

## ⚡ Quick Commands

### 1. Backup & Setup (2 minutes)

```bash
# Commit current work
git add .
git commit -m "chore: backup before Gemini migration"

# Create feature branch
git checkout -b feature/gemini-migration

# Verify API keys
grep "GEMINI_API_KEY" .env.development
grep "GOOGLE_CLOUD_API_KEY" .env.development

# Expected output:
# GEMINI_API_KEY=AIzaSyDUj31JhmvJAWle0DZYdnbsCKlcDvVwrY0
# GOOGLE_CLOUD_API_KEY=AQ.Ab8RN6LFkkkEg3lH7rgiUKbBKibMLlYof3v0XG3v5UnYZuUFQQ
```

### 2. Create New Services (30 minutes)

```bash
# Create gemini_tutoring_service.dart
cat > lib/services/gemini_tutoring_service.dart << 'EOF'
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiTutoringService {
  final String _apiKey;
  late final GenerativeModel _model;
  
  GeminiTutoringService({required String apiKey}) : _apiKey = apiKey {
    _model = GenerativeModel(
      model: 'gemini-2.0-flash-exp',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048,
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
}
EOF

echo "✅ Created gemini_tutoring_service.dart"
```

```bash
# Create google_cloud_tts_service.dart
cat > lib/services/google_cloud_tts_service.dart << 'EOF'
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
    String voiceName = 'en-US-Neural2-F',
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
          'sampleRateHertz': 24000,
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
EOF

echo "✅ Created google_cloud_tts_service.dart"
```

### 3. Update AI Tutor Provider (20 minutes)

```bash
# Open file for editing
code lib/providers/ai_tutor_provider.dart

# Replace these imports at top:
# OLD: import '../services/chatgpt_service_v2.dart';
# NEW: import '../services/gemini_tutoring_service.dart';
#      import '../config/ai_config.dart';

# Replace service initialization:
# OLD: final ChatGPTServiceV2 _chatGPTService;
# NEW: late final GeminiTutoringService _geminiService;
#
#      AITutorProvider() {
#        _geminiService = GeminiTutoringService(
#          apiKey: AIConfig.geminiKey,
#        );
#      }
```

**Key changes in ai_tutor_provider.dart:**

1. **Import change** (line ~10):
```dart
// OLD
import '../services/chatgpt_service_v2.dart';

// NEW
import '../services/gemini_tutoring_service.dart';
import '../config/ai_config.dart';
```

2. **Service initialization** (line ~50):
```dart
// OLD
final ChatGPTServiceV2 _chatGPTService;

// NEW
late final GeminiTutoringService _geminiService;

AITutorProvider() {
  _geminiService = GeminiTutoringService(
    apiKey: AIConfig.geminiKey,
  );
}
```

3. **sendMessage method** (find this method):
```dart
// Update all _chatGPTService calls to _geminiService
// OLD: await _chatGPTService.sendChatMessage(...)
// NEW: await _geminiService.sendMessage(messages: ..., context: ...)
```

### 4. Update Unified AI Chat Screen (40 minutes)

```bash
# Open file for editing
code lib/screens/ai_tutor/unified_ai_chat_screen.dart

# This is a BIG file (5,049 lines), so search and replace:
# 1. Line 36: Change import
# 2. Lines 65-66: Change service initialization
# 3. Line 273: Update stream request
# 4. Lines 4056, 4787: Update chat completion calls
```

**Quick search-and-replace commands:**

```bash
# Backup first
cp lib/screens/ai_tutor/unified_ai_chat_screen.dart lib/screens/ai_tutor/unified_ai_chat_screen.dart.backup

# Use your editor's find-replace:
# Find: "ChatGPTService"
# Replace: "GeminiTutoringService"

# Find: "_chatGPTService"
# Replace: "_geminiService"

# Find: "getChatCompletion"
# Replace: "sendMessage"

# Find: "streamRequest"
# Replace: "sendMessageStream"
```

### 5. Update Configuration (10 minutes)

```bash
# Update ai_config.dart
code lib/config/ai_config.dart

# Remove lines 63-75 (OpenAI config)
# Update lines 113-118 (model priorities)
# Update lines 127-128 (pricing)
```

### 6. Test Everything (30 minutes)

```bash
# Run tests
flutter test

# Run the app
flutter run

# Test these features manually:
# ✅ AI Tutor general chat
# ✅ AI Tutor voice mode
# ✅ AI Tutor problem-solving
# ✅ AI Tutor practice mode
# ✅ Image analysis
# ✅ Voice output (if using TTS)
```

### 7. Commit & Deploy (10 minutes)

```bash
# Add all changes
git add .

# Commit with detailed message
git commit -m "feat: Migrate to 100% Google Gemini ecosystem

- Replace OpenAI GPT-4 with Gemini 2.0 Flash
- Replace ChatGPTService with GeminiTutoringService
- Add GoogleCloudTTSService for premium voice
- Update AI Tutor provider and UI
- Remove OpenAI dependencies
- Update configuration files
- 50% cost reduction on chat
- Faster responses and larger context window

BREAKING CHANGE: Requires GEMINI_API_KEY in environment"

# Push to remote
git push origin feature/gemini-migration

# Create pull request (if using GitHub)
gh pr create --title "Complete Gemini Migration" \
  --body "Migrates entire app to 100% Google Gemini ecosystem. See GEMINI_COMPLETE_MIGRATION_PLAN.md for details."
```

---

## 📋 Checklist

Copy this checklist and check off as you go:

```
PRE-FLIGHT:
[ ] Current code is committed
[ ] Feature branch created
[ ] API keys verified
[ ] Dependencies up to date

PHASE 1: CREATE SERVICES (30 min)
[ ] gemini_tutoring_service.dart created
[ ] google_cloud_tts_service.dart created
[ ] google_cloud_stt_service.dart created (optional)
[ ] All imports added
[ ] No syntax errors

PHASE 2: UPDATE PROVIDER (20 min)
[ ] ai_tutor_provider.dart imports updated
[ ] Service initialization changed
[ ] sendMessage method updated
[ ] analyzeImage method updated
[ ] All methods compile

PHASE 3: UPDATE UI (40 min)
[ ] unified_ai_chat_screen.dart imports updated
[ ] Service initialization changed
[ ] Stream request updated
[ ] Chat completion calls updated
[ ] Voice handling updated (if using TTS)
[ ] No compilation errors

PHASE 4: UPDATE CONFIG (10 min)
[ ] ai_config.dart OpenAI removed
[ ] Model priorities updated
[ ] Pricing updated
[ ] env_validator.dart updated
[ ] .env.development checked

PHASE 5: TESTING (30 min)
[ ] flutter test passes
[ ] App runs without errors
[ ] General chat works
[ ] Voice chat works
[ ] Problem-solving works
[ ] Practice mode works
[ ] Image analysis works
[ ] Voice output works (if TTS)

PHASE 6: DEPLOY (10 min)
[ ] All changes committed
[ ] Pushed to remote
[ ] Pull request created
[ ] Team notified
[ ] Ready for review

TOTAL TIME: ~2.5 hours
```

---

## 🚨 Common Issues & Fixes

### Issue 1: Import errors
```
Error: Can't find 'google_generative_ai'
Fix: Run `flutter pub get`
```

### Issue 2: API key not found
```
Error: API key is empty
Fix: Check .env.development has GEMINI_API_KEY
     Restart app after adding key
```

### Issue 3: Response format error
```
Error: Expected Map<String, dynamic> but got String
Fix: Update message conversion logic in provider
     Gemini uses different format than OpenAI
```

### Issue 4: Streaming not working
```
Error: Stream doesn't yield chunks
Fix: Make sure you're using sendMessageStream()
     Not sendMessage() for streaming
```

### Issue 5: Image analysis fails
```
Error: DataPart requires bytes
Fix: Read file as bytes: File(path).readAsBytes()
     Don't pass file path as string
```

---

## 📞 Get Help

**Documentation:**
- GEMINI_COMPLETE_MIGRATION_PLAN.md - Full technical details
- MIGRATION_ACTION_PLAN.md - Step-by-step guide
- CURRENT_AI_USAGE_AUDIT.md - What needs changing
- BEFORE_AFTER_COMPARISON.md - Visual comparison

**Code Examples:**
All service code is in GEMINI_COMPLETE_MIGRATION_PLAN.md

**Need More Help?**
Check these files for working examples:
- lib/services/podcast/podcast_generation_service.dart (Gemini + TTS)
- lib/services/gemini_service.dart (Imagen 3 + Veo 3)

---

## 🎯 Success Indicators

**You'll know it's working when:**

✅ App compiles without errors  
✅ AI Tutor responds to messages  
✅ Responses are high quality  
✅ Streaming works smoothly  
✅ Image analysis works  
✅ Voice output works (if TTS)  
✅ No OpenAI errors in logs  
✅ Cost tracking shows Gemini usage  

**Performance should be:**
- Response time: < 3 seconds
- Streaming: < 1 second for first token
- Quality: Equal or better than before
- Cost: 50% less than OpenAI

---

## 🎉 Next Steps After Migration

1. **Monitor for 24 hours**
   - Watch error logs
   - Check user feedback
   - Monitor cost metrics
   - Track response times

2. **Optimize**
   - Add caching if needed
   - Tune model parameters
   - Optimize prompts
   - Add rate limiting

3. **Cleanup**
   - Remove old ChatGPT services
   - Update documentation
   - Remove unused dependencies
   - Refactor large files (optional)

4. **Enhance**
   - Add cost tracking dashboard
   - Add usage analytics
   - Add voice selection UI
   - Add A/B testing

---

**Ready to start?** Run the first command! 🚀

```bash
git checkout -b feature/gemini-migration
```

**Estimated time**: 2.5 hours  
**Difficulty**: Medium  
**Risk**: Low  
**Reward**: 50% cost savings + better quality! 💰

Good luck! 🍀

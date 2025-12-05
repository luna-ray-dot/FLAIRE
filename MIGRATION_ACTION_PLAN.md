# 🎯 Gemini Migration - Immediate Action Plan

## 🚀 START HERE: Step-by-Step Implementation

### ✅ Pre-Migration Checklist
- [x] Gemini API key available: `AIzaSyDUj31JhmvJAWle0DZYdnbsCKlcDvVwrY0`
- [x] Google Cloud API key available: `AQ.Ab8RN6LFkkkEg3lH7rgiUKbBKibMLlYof3v0XG3v5UnYZuUFQQ`
- [x] Migration plan created
- [ ] Backup current code (git commit)
- [ ] Create feature branch: `git checkout -b feature/gemini-migration`

---

## 📋 Phase 1: Create Gemini Services (Day 1)

### Step 1.1: Create Gemini Tutoring Service (2 hours)

**Action**: Create new file with complete Gemini integration

```bash
# Create the service file
touch lib/services/gemini_tutoring_service.dart
```

**File**: `lib/services/gemini_tutoring_service.dart`
- ✅ Use code from GEMINI_COMPLETE_MIGRATION_PLAN.md
- ✅ Copy entire GeminiTutoringService class
- ✅ Add imports:
  ```dart
  import 'dart:io';
  import 'package:google_generative_ai/google_generative_ai.dart';
  ```

### Step 1.2: Create Google Cloud TTS Service (1 hour)

```bash
touch lib/services/google_cloud_tts_service.dart
```

**File**: `lib/services/google_cloud_tts_service.dart`
- ✅ Copy GoogleCloudTTSService from plan
- ✅ Add imports:
  ```dart
  import 'dart:convert';
  import 'dart:io';
  import 'package:http/http.dart' as http;
  import 'package:path_provider/path_provider.dart';
  import 'package:uuid/uuid.dart';
  ```

### Step 1.3: Create Google Cloud STT Service (1 hour)

```bash
touch lib/services/google_cloud_stt_service.dart
```

**File**: `lib/services/google_cloud_stt_service.dart`
- ✅ Copy GoogleCloudSTTService from plan

---

## 📋 Phase 2: Update AI Tutor Provider (Day 1-2)

### Step 2.1: Update ai_tutor_provider.dart

**File**: `lib/providers/ai_tutor_provider.dart`

**Current Issue**: Uses ChatGPTServiceV2
```dart
// OLD - lib/providers/ai_tutor_provider.dart (Line ~50)
import '../services/chatgpt_service_v2.dart';

class AITutorProvider extends ChangeNotifier {
  final ChatGPTServiceV2 _chatGPTService;
  // ...
}
```

**Fix**: Replace with GeminiTutoringService
```dart
// NEW
import '../services/gemini_tutoring_service.dart';
import '../config/ai_config.dart';

class AITutorProvider extends ChangeNotifier {
  late final GeminiTutoringService _geminiService;
  
  AITutorProvider() {
    _geminiService = GeminiTutoringService(
      apiKey: AIConfig.geminiKey,
    );
  }
  
  // Update sendMessage method
  Future<void> sendMessage(String message, {String? context}) async {
    try {
      setState(AITutorState.loading);
      
      // Convert to message format
      final messages = _chatHistory.map((msg) => {
        'role': msg.isUser ? 'user' : 'assistant',
        'content': msg.content,
      }).toList();
      
      messages.add({'role': 'user', 'content': message});
      
      // Get response from Gemini
      final response = await _geminiService.sendMessage(
        messages: messages,
        context: context,
      );
      
      // Add to history
      _chatHistory.add(ChatMessage(
        content: message,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      
      _chatHistory.add(ChatMessage(
        content: response,
        isUser: false,
        timestamp: DateTime.now(),
      ));
      
      setState(AITutorState.success);
      notifyListeners();
    } catch (e) {
      setState(AITutorState.error);
      _error = e.toString();
      notifyListeners();
    }
  }
  
  // Update analyzeImage method
  Future<void> analyzeImage(String imagePath, {String? question}) async {
    try {
      setState(AITutorState.loading);
      
      final response = await _geminiService.analyzeImage(
        imagePath: imagePath,
        question: question,
      );
      
      _chatHistory.add(ChatMessage(
        content: response,
        isUser: false,
        timestamp: DateTime.now(),
        imageUrl: imagePath,
      ));
      
      setState(AITutorState.success);
      notifyListeners();
    } catch (e) {
      setState(AITutorState.error);
      _error = e.toString();
      notifyListeners();
    }
  }
}
```

**Changes Needed:**
1. ✅ Replace `import '../services/chatgpt_service_v2.dart'` with Gemini import
2. ✅ Replace `_chatGPTService` with `_geminiService`
3. ✅ Update all method calls
4. ✅ Update message format conversion
5. ✅ Test each method

---

## 📋 Phase 3: Update Unified AI Chat Screen (Day 2-3)

### Step 3.1: Replace ChatGPT Service Import

**File**: `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

**Lines to Change:**
```dart
// OLD (Line 36)
import '../../services/chatgpt_service.dart';

// NEW
import '../../services/gemini_tutoring_service.dart';
import '../../services/google_cloud_tts_service.dart';
```

### Step 3.2: Update Service Initialization

```dart
// OLD (Lines 65-66)
final ChatGPTService _chatGPTService =
    ChatGPTService(apiKey: EnvironmentConfig.openAIApiKey);

// NEW
late final GeminiTutoringService _geminiService;
late final GoogleCloudTTSService _ttsService;

@override
void initState() {
  super.initState();
  _geminiService = GeminiTutoringService(
    apiKey: AIConfig.geminiKey,
  );
  _ttsService = GoogleCloudTTSService(
    apiKey: AIConfig.googleCloudKey,
  );
}
```

### Step 3.3: Update Stream Request (Line 273)

```dart
// OLD
final stream = provider.chatGPTService.streamRequest(
  messages: messages,
  model: provider.selectedModel ?? 'gpt-4',
);

// NEW
final stream = _geminiService.sendMessageStream(
  messages: messages,
  context: context,
);
```

### Step 3.4: Update Chat Completion Calls

**Line 4056:**
```dart
// OLD
final response = await _chatGPTService.getChatCompletion(
  messages: messages,
  model: 'gpt-4',
);

// NEW
final response = await _geminiService.sendMessage(
  messages: messages,
  context: context,
);
```

**Line 4787 (similar fix):**
```dart
// OLD
final response = await _chatGPTService.getChatCompletion(
  messages: messages,
  model: 'gpt-4',
);

// NEW
final response = await _geminiService.sendMessage(
  messages: messages,
  context: context,
);
```

### Step 3.5: Update Voice TTS

**Find all flutter_tts usage and replace:**
```dart
// OLD (flutter_tts)
await _flutterTts.speak(message);

// NEW (Google Cloud TTS)
final audioPath = await _ttsService.synthesize(
  text: message,
  voiceName: 'en-US-Neural2-F', // Or user's selected voice
);

// Play the audio
final player = AudioPlayer();
await player.setFilePath(audioPath);
await player.play();
```

---

## 📋 Phase 4: Update Configuration (Day 3)

### Step 4.1: Update AI Config

**File**: `lib/config/ai_config.dart`

**Remove OpenAI references (Lines 63-75):**
```dart
// DELETE THESE LINES:
// FALLBACK: OpenAI (ChatGPT)
static String get openAIKey { ... }
static const String openAIModel = 'gpt-4-turbo-2024-04-09';
static const String openAIBaseUrl = 'https://api.openai.com/v1';
```

**Update model priorities (Lines 113-118):**
```dart
// OLD
'text': ['claude-sonnet-4.5', 'gpt-4-turbo'],
'reasoning': ['claude-sonnet-4.5', 'gpt-4-turbo'],
'tutoring': ['claude-sonnet-4.5', 'gpt-4-turbo'],
'multimodal': ['gemini-2.0', 'gpt-4-vision'],

// NEW
'text': ['gemini-2.0-flash-exp'],
'reasoning': ['gemini-2.0-flash-exp'],
'tutoring': ['gemini-2.0-flash-exp'],
'multimodal': ['gemini-2.0-flash-exp'],
```

**Update pricing (Lines 127-128):**
```dart
// DELETE OpenAI pricing:
'gpt-4-turbo-input': 0.00001,
'gpt-4-turbo-output': 0.00003,

// ADD Gemini pricing:
'gemini-2.0-flash-input': 0.000000075, // $0.075 per 1M
'gemini-2.0-flash-output': 0.000000300, // $0.30 per 1M
```

### Step 4.2: Update Environment Validator

**File**: `lib/config/env_validator.dart`

**Lines 47-48, 83:**
```dart
// OLD
'OPENAI_API_KEY': ValidationSeverity.error,
'OPENAI_API_KEY': RegExp(r'^sk-[A-Za-z0-9_-]{20,}$'),

// CHANGE TO:
'OPENAI_API_KEY': ValidationSeverity.warning, // Optional now
'GEMINI_API_KEY': ValidationSeverity.error, // Required
'GEMINI_API_KEY': RegExp(r'^AIza[A-Za-z0-9_-]{35}$'),
```

### Step 4.3: Update .env file

**File**: `.env.development`

```bash
# OLD (REMOVE OR COMMENT OUT)
# OPENAI_API_KEY=sk-proj-...

# NEW (ENSURE THESE EXIST)
GEMINI_API_KEY=AIzaSyDUj31JhmvJAWle0DZYdnbsCKlcDvVwrY0
GOOGLE_CLOUD_API_KEY=AQ.Ab8RN6LFkkkEg3lH7rgiUKbBKibMLlYof3v0XG3v5UnYZuUFQQ
```

---

## 📋 Phase 5: Update Other Services (Day 4-5)

### Step 5.1: Update Socratic Tutoring Service

**File**: `lib/services/socratic_tutoring_service.dart`

Find and replace all ChatGPT calls with Gemini:
```dart
// Add import
import 'gemini_tutoring_service.dart';
import '../config/ai_config.dart';

class SocraticTutoringService {
  late final GeminiTutoringService _geminiService;
  
  SocraticTutoringService() {
    _geminiService = GeminiTutoringService(apiKey: AIConfig.geminiKey);
  }
  
  // Use _geminiService.generateSocraticQuestions()
  // Use _geminiService.generateProgressiveHints()
}
```

### Step 5.2: Find All Services Using ChatGPT

**Run this search:**
```bash
grep -r "ChatGPTService\|chatgpt_service" lib/services/ --include="*.dart"
```

**Update each file found:**
1. `advanced_study_tools_service.dart`
2. `grading_service.dart`
3. `ai_timetable_service.dart`
4. `content_generation_service.dart`
5. `exam_creation_service.dart`

**For each file:**
- Replace import
- Replace service instance
- Update method calls
- Test functionality

---

## 📋 Phase 6: Testing (Day 6-7)

### Test Checklist

**AI Tutor Tests:**
```dart
✅ General chat mode
  - Send simple question
  - Send complex question
  - Verify streaming works
  - Check markdown formatting

✅ Voice chat mode
  - Test voice input (STT)
  - Test voice output (TTS)
  - Compare voice quality with old
  - Test voice selection

✅ Problem-solving mode
  - Send math problem
  - Verify step-by-step solution
  - Test progressive hints
  - Test Socratic questions

✅ Practice mode
  - Generate practice questions
  - Verify multiple choice format
  - Check answer validation
  - Test explanations

✅ Image analysis
  - Upload image
  - Ask question about image
  - Verify response quality
  - Test multiple images
```

**Integration Tests:**
```dart
✅ All services using Gemini
✅ No OpenAI errors in logs
✅ Cost tracking working
✅ Rate limiting working
✅ Error handling graceful
✅ Offline behavior acceptable
```

**Performance Tests:**
```dart
✅ Response time < 3 seconds
✅ Streaming smooth (no stuttering)
✅ Voice generation < 2 seconds
✅ Memory usage acceptable
✅ Battery usage acceptable
```

---

## 📋 Phase 7: Deploy (Day 8-10)

### Step 7.1: Update Dependencies

**File**: `pubspec.yaml`

```yaml
dependencies:
  # Keep/Update
  google_generative_ai: ^0.4.0
  http: ^1.1.0
  just_audio: ^0.9.36
  path_provider: ^2.1.1
  uuid: ^4.2.1
  
  # Remove (if they exist)
  # openai_api: any - DELETE
  # chat_gpt_sdk: any - DELETE
```

Run:
```bash
flutter pub get
flutter pub upgrade
```

### Step 7.2: Update Documentation

**Files to update:**
1. `README.md` - Change AI provider info
2. `docs/API_INTEGRATION.md` - Remove OpenAI docs
3. `docs/AI_FEATURES.md` - Update with Gemini details
4. `docs/COST_ANALYSIS.md` - Update pricing

### Step 7.3: Git Workflow

```bash
# Commit changes
git add .
git commit -m "feat: Migrate to 100% Google Gemini ecosystem

- Replace OpenAI GPT-4 with Gemini 2.0 Flash
- Replace flutter_tts with Google Cloud Neural2 TTS
- Replace local STT with Google Cloud Speech-to-Text
- Remove all OpenAI dependencies
- Update AI Tutor, Socratic tutoring, and all AI services
- 87% cost reduction achieved

BREAKING CHANGE: Requires GEMINI_API_KEY and GOOGLE_CLOUD_API_KEY"

# Push to feature branch
git push origin feature/gemini-migration

# Create pull request for review
gh pr create --title "Complete Gemini Migration" --body "See GEMINI_COMPLETE_MIGRATION_PLAN.md"
```

### Step 7.4: Staging Deployment

```bash
# Deploy to staging environment
firebase deploy --only functions,hosting --project flaire-staging

# Test in staging
# - Run full regression test suite
# - Test with real users (beta testers)
# - Monitor logs for errors
# - Check cost metrics
```

### Step 7.5: Production Deployment

**Pre-flight checklist:**
- [ ] All tests passing
- [ ] No critical bugs in staging
- [ ] Cost tracking verified
- [ ] Performance acceptable
- [ ] Documentation updated
- [ ] Team approved

```bash
# Deploy to production
firebase deploy --only functions,hosting --project flaire-production

# Monitor closely for 24 hours
# - Check error rates
# - Monitor user feedback
# - Track cost metrics
# - Watch performance metrics
```

---

## 🚨 Rollback Plan

**If something goes wrong:**

```bash
# Revert to previous version
git revert HEAD
git push origin main

# Or checkout previous commit
git checkout <previous-commit-hash>

# Redeploy
firebase deploy --only functions,hosting

# Restore OpenAI temporarily
# Uncomment OPENAI_API_KEY in .env
# Revert code changes
```

---

## 📊 Success Metrics

**After migration, verify:**

✅ **Functionality**
- All AI features working
- No critical errors
- User experience maintained or improved

✅ **Performance**
- Response time ≤ previous
- Voice quality ≥ previous
- App performance stable

✅ **Cost**
- 80%+ cost reduction achieved
- Usage tracking accurate
- No unexpected charges

✅ **Quality**
- AI responses high quality
- Voice quality excellent
- Image generation working

---

## 💡 Quick Reference

**Service Mapping:**
```
OLD                          → NEW
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
ChatGPTService              → GeminiTutoringService
ChatGPTServiceV2            → GeminiTutoringService
OpenAI GPT-4                → Gemini 2.0 Flash
OpenAI TTS-1                → Google Cloud Neural2 TTS
flutter_tts                 → Google Cloud Neural2 TTS
speech_to_text (local)      → Google Cloud STT
```

**API Endpoints:**
```
Text Generation:
https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash-exp:generateContent

Image Generation:
https://generativelanguage.googleapis.com/v1beta/models/imagen-3.0-generate-002:generateImages

Text-to-Speech:
https://texttospeech.googleapis.com/v1/text:synthesize

Speech-to-Text:
https://speech.googleapis.com/v1/speech:recognize
```

**Cost Reference:**
```
Gemini 2.0 Flash:
- Input: $0.075 per 1M tokens
- Output: $0.30 per 1M tokens

Google Cloud TTS:
- Neural2: $0.016 per 1K characters

Google Cloud STT:
- Standard: $0.006 per 15 seconds
```

---

## 🎯 Current Status

**Completed:**
- ✅ Migration plan created
- ✅ Services designed
- ✅ Code examples provided
- ✅ Testing plan defined
- ✅ Deployment strategy ready

**Next Steps:**
1. **Create feature branch**
2. **Create gemini_tutoring_service.dart**
3. **Create google_cloud_tts_service.dart**
4. **Update ai_tutor_provider.dart**
5. **Start testing**

**Timeline:** 10 days
**Risk Level:** Low
**Expected Savings:** 87%
**Recommendation:** ✅ START IMMEDIATELY

---

**Date**: December 5, 2024  
**Status**: Ready to implement  
**Approved**: Pending user confirmation

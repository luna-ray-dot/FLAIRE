# 🔧 Voice Chat Implementation Fixes Required

**Date:** December 8, 2024  
**Issues Identified:**
1. Waveform animation not visible (only speaker icon showing)
2. Continuous voice chat not working automatically (requires manual click)
3. Using OpenAI GPT-4o instead of Gemini 2.5 Flash

---

## 🐛 Issue #1: Waveform Not Displaying

### Problem
The `CircularWaveformWidget` is rendered but appears static. Only a round speaker icon is visible.

### Root Cause
The audio levels array `_audioLevels` is being updated, but the widget might not be repainting properly. The issue is in the waveform painter logic.

### Location
- File: `lib/widgets/realtime_waveform_painter.dart`
- Widget: `CircularWaveformWidget`
- State update: `lib/screens/ai_tutor/live_voice_chat_screen.dart` lines 245-250

### Fix Required
1. Ensure `_audioLevels` is being populated with valid data (0.0-1.0 range)
2. Verify `CircularWaveformPainter` is properly reading audio samples
3. Add debug logging to track audio level updates
4. Force widget rebuild when audio levels change

---

## 🐛 Issue #2: Manual Click Required (Continuous Mode Not Working)

### Problem
User must click after speaking before AI starts responding. Continuous mode is enabled but not auto-restarting listening.

### Root Cause Analysis
```dart
// Current code in live_voice_chat_screen.dart (line 205-211)
if (_continuousMode && EnvironmentConfig.liveChatAutoListen) {
  Future.delayed(const Duration(milliseconds: 300), () {
    if (mounted && _continuousMode && !_isListening) {
      _startListening();
    }
  });
}
```

**Potential Issues:**
1. `EnvironmentConfig.liveChatAutoListen` might be `false` (check `.env` file)
2. Event `response.audio.done` might not be firing
3. State conditions preventing restart (`_isListening` already true, etc.)
4. Timing issue with 300ms delay

### Locations
- Configuration: `lib/config/environment_config.dart` line 136
- Screen logic: `lib/screens/ai_tutor/live_voice_chat_screen.dart` lines 205-211
- .env file: `LIVE_CHAT_AUTO_LISTEN=true`

### Fix Required
1. Verify `.env` file has `LIVE_CHAT_AUTO_LISTEN=true`
2. Add debug logging to track continuous mode triggers
3. Ensure `response.audio.done` event is properly received
4. Remove unnecessary state checks that might block restart
5. Consider increasing delay or using completion callback

---

## 🐛 Issue #3: Using GPT-4o Instead of Gemini 2.5 Flash

### Problem
The AI Tutor voice chat is using OpenAI's GPT-4o Real-time API, not Gemini 2.5 Flash.

### Current Architecture
```
User Voice → OpenAI WebSocket → GPT-4o (audio) → Audio Response → User Hears
```

### Required Architecture
```
User Voice → STT → Gemini 2.5 Flash (text) → TTS → User Hears
```

### Affected Files
- `lib/services/openai_realtime_audio_service.dart` (entire file)
- `lib/screens/ai_tutor/live_voice_chat_screen.dart` (initialization)

### Fix Required
**Option 1: Create New Gemini Voice Service** (RECOMMENDED)
1. Create `lib/services/gemini_voice_chat_service.dart`
2. Use `speech_to_text` for STT
3. Call Gemini 2.5 Flash API for text generation
4. Use `flutter_tts` or ElevenLabs for TTS
5. Replace service in `live_voice_chat_screen.dart`

**Option 2: Hybrid Approach**
1. Keep OpenAI STT (Whisper) for better accuracy
2. Use Gemini 2.5 Flash for text generation
3. Use ElevenLabs or Google TTS for audio output

### Model Configuration
```dart
// Should use
model: 'gemini-2.5-flash' // or 'gemini-2.0-flash-exp' if 2.5 not available

// Currently using
model: 'gpt-4o-realtime-preview'
```

---

## 🔨 Implementation Plan

### Priority 1: Fix Continuous Mode (Quick Win)
**Time:** 30 minutes

1. Check `.env` file for `LIVE_CHAT_AUTO_LISTEN=true`
2. Add debug logs to track event flow
3. Test auto-restart logic
4. Remove blocking conditions

### Priority 2: Fix Waveform Display
**Time:** 1 hour

1. Debug audio level capture
2. Verify waveform painter logic
3. Add visual feedback for audio states
4. Test with real audio input

### Priority 3: Migrate to Gemini 2.5 Flash
**Time:** 4-6 hours

1. Create `GeminiVoiceChatService`
2. Implement STT → Gemini → TTS pipeline
3. Update `LiveVoiceChatScreen` to use new service
4. Test end-to-end conversation flow
5. Ensure continuous mode works with new architecture

---

## 📝 Detailed Fix Steps

### Fix #1: Enable Continuous Mode

```dart
// File: lib/screens/ai_tutor/live_voice_chat_screen.dart
// Replace lines 205-211 with:

// Auto-restart listening after AI responds
Future.delayed(const Duration(milliseconds: 500), () async {
  if (!mounted) return;
  
  Logger.info('Continuous mode check: continuousMode=$_continuousMode, isListening=$_isListening, isSpeaking=$_isSpeaking');
  
  if (_continuousMode && !_isListening && !_isSpeaking) {
    Logger.info('Auto-restarting listening in continuous mode');
    await _startListening();
  }
});
```

### Fix #2: Ensure Waveform Updates

```dart
// File: lib/screens/ai_tutor/live_voice_chat_screen.dart
// Update audio level monitoring (around line 243-252)

_levelMonitorTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
  if (!mounted || !_isListening) return;

  final level = _audioCaptureService.currentLevel;
  
  setState(() {
    _currentSoundLevel = level;
    // Update waveform data (shift and add new level)
    _audioLevels.removeAt(0);
    _audioLevels.add(level.clamp(0.0, 1.0)); // Ensure 0-1 range
  });
  
  // Debug log every 20 ticks (1 second)
  if (timer.tick % 20 == 0) {
    Logger.debug('Audio level: $level, waveform: ${_audioLevels.take(5)}');
  }
});
```

### Fix #3: Create Gemini Voice Service

```dart
// File: lib/services/gemini_voice_chat_service.dart (NEW FILE)

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:async';
import '../config/environment_config.dart';
import '../utils/logger.dart';

class GeminiVoiceChatService {
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  late GenerativeModel _model;
  
  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  
  final _stateController = StreamController<VoiceState>.broadcast();
  Stream<VoiceState> get stateStream => _stateController.stream;
  
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    // Initialize Gemini 2.5 Flash
    _model = GenerativeModel(
      model: 'gemini-2.5-flash', // or 'gemini-2.0-flash-exp'
      apiKey: EnvironmentConfig.geminiApiKey,
    );
    
    // Initialize TTS
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(1.0);
    await _tts.setVolume(1.0);
    
    _tts.setStartHandler(() {
      _isSpeaking = true;
      _stateController.add(VoiceState.speaking);
    });
    
    _tts.setCompletionHandler(() {
      _isSpeaking = false;
      _stateController.add(VoiceState.idle);
    });
    
    // Initialize STT
    _isInitialized = await _speech.initialize();
    
    Logger.info('Gemini Voice Chat Service initialized');
  }
  
  Future<String> listen() async {
    if (!_isInitialized) await initialize();
    
    _isListening = true;
    _stateController.add(VoiceState.listening);
    
    String recognizedText = '';
    final completer = Completer<String>();
    
    await _speech.listen(
      onResult: (result) {
        recognizedText = result.recognizedWords;
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 2),
    );
    
    // Wait for speech completion
    await Future.delayed(const Duration(seconds: 2));
    await _speech.stop();
    
    _isListening = false;
    completer.complete(recognizedText);
    
    return recognizedText;
  }
  
  Future<String> chat(String userMessage, List<Content> history) async {
    _stateController.add(VoiceState.processing);
    
    try {
      final chat = _model.startChat(history: history);
      final response = await chat.sendMessage(Content.text(userMessage));
      final aiText = response.text ?? '';
      
      return aiText;
    } catch (e) {
      Logger.error('Gemini chat error: $e');
      rethrow;
    }
  }
  
  Future<void> speak(String text) async {
    if (!_isInitialized) await initialize();
    
    _isSpeaking = true;
    _stateController.add(VoiceState.speaking);
    
    await _tts.speak(text);
  }
  
  void dispose() {
    _stateController.close();
    _speech.stop();
  }
}

enum VoiceState {
  idle,
  listening,
  processing,
  speaking,
}
```

---

## ✅ Testing Checklist

After implementing fixes:

- [ ] Waveform animates when user speaks
- [ ] Waveform animates when AI speaks
- [ ] Continuous mode auto-restarts listening after AI responds
- [ ] No manual click required between turns
- [ ] Using Gemini 2.5 Flash (check logs)
- [ ] Response quality maintained
- [ ] Audio playback smooth
- [ ] No crashes or errors
- [ ] Works offline (graceful degradation)
- [ ] Session persistence works

---

## 🎯 Expected Behavior After Fixes

1. **Waveform:** Animated circular waveform pulses with audio levels
2. **Continuous Mode:** Auto-restarts listening 500ms after AI finishes speaking
3. **AI Model:** Uses Gemini 2.5 Flash for all responses
4. **Flow:** User speaks → STT → Gemini → TTS → Auto-listen → Repeat

---

## 📊 Performance Metrics

| Metric | Current | Target |
|--------|---------|--------|
| Response Latency | ~500ms | <1s |
| Waveform FPS | 0 (static) | 20 FPS |
| Auto-restart Delay | ∞ (manual) | 500ms |
| Model | GPT-4o | Gemini 2.5 |

---

**Status:** Ready for implementation  
**Priority:** HIGH (user-facing issues)  
**Complexity:** Medium (4-6 hours total)

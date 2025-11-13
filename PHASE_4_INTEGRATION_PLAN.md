# Phase 4: Real-Time Voice Streaming Integration

## 🎯 **Objective**
Refactor `live_voice_chat_screen.dart` to use GPT-4o Real-Time Audio API instead of STT→TTS pipeline.

---

## 📊 **Current State Analysis**

### ❌ **OLD ARCHITECTURE (Remove)**
```
User Speech → SpeechToText → Text Transcript → OpenAI Text API → Text Response → FlutterTTS → Audio
                ↓                                ↓                                ↓
           2-3 seconds                      1-2 seconds                      1-2 seconds
           
TOTAL LATENCY: 4-7 seconds 😢
```

**Dependencies to REMOVE:**
- `speech_to_text` package
- `flutter_tts` package  
- `SpeechToText _speechToText` instance
- `FlutterTts _flutterTts` instance
- All STT/TTS initialization code
- Voice commands parsing logic (will be replaced with interrupt)

### ✅ **NEW ARCHITECTURE (Implement)**
```
User Speech → AudioCaptureService → WebSocket → GPT-4o (audio native) → AudioPlaybackService → User Hears
                     ↓                              ↓                              ↓
                ~50ms                          ~300ms                          ~100ms
                
TOTAL LATENCY: <500ms 🚀
```

**New Dependencies:**
- `OpenAIRealtimeAudioService` (WebSocket client)
- `AudioCaptureService` (mic streaming)
- `AudioPlaybackService` (PCM playback)
- `VoicePersonaSelector` (UI component)
- `CircularWaveformWidget` (visualization)

---

## 🔧 **Refactoring Steps**

### **Step 1: Update Imports** ✅
```dart
// REMOVE:
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

// ADD:
import '../../services/openai_realtime_audio_service.dart';
import '../../services/audio_capture_service.dart';
import '../../services/audio_playback_service.dart';
import '../../widgets/voice_persona_card.dart';
import '../../widgets/realtime_waveform_painter.dart';
```

### **Step 2: Update State Variables** ✅
```dart
// REMOVE:
final SpeechToText _speechToText = SpeechToText();
final FlutterTts _flutterTts = FlutterTts();
double _volume = 0.8;
double _speechRate = 0.5;
String _currentTranscript = '';

// ADD:
late OpenAIRealtimeAudioService _realtimeService;
late AudioCaptureService _audioCaptureService;
late AudioPlaybackService _audioPlaybackService;

String _selectedVoice = 'alloy'; // Default voice persona
List<double> _audioLevels = List.filled(50, 0.0); // For waveform
StreamSubscription<double>? _audioLevelSubscription;
```

### **Step 3: Refactor Initialization** ✅
```dart
Future<void> _initializeServices() async {
  try {
    // Initialize real-time audio service
    _realtimeService = OpenAIRealtimeAudioService();
    
    // Initialize audio capture
    _audioCaptureService = AudioCaptureService();
    await _audioCaptureService.initialize();
    
    // Initialize audio playback
    _audioPlaybackService = AudioPlaybackService();
    await _audioPlaybackService.initialize();
    
    // Listen to connection status
    _realtimeService.getConnectionStatusStream().listen((status) {
      setState(() {
        _isInitialized = status == ConnectionStatus.connected;
        _isOffline = status == ConnectionStatus.disconnected;
      });
    });
    
    // Listen to audio output stream
    _realtimeService.getAudioOutputStream().listen((audioChunk) {
      _audioPlaybackService.playAudioChunk(audioChunk);
      setState(() {
        _isSpeaking = true;
      });
    });
    
    // Listen to audio levels for visualization
    _audioLevelSubscription = _audioCaptureService
        .getAudioLevelStream()
        .listen((level) {
      setState(() {
        _currentSoundLevel = level;
        _audioLevels.removeAt(0);
        _audioLevels.add(level);
      });
    });
    
    // Connect to WebSocket
    await _realtimeService.connect();
    
    setState(() {
      _isInitialized = true;
    });
    
    // Welcome message (now from GPT-4o audio)
    _sendInitialPrompt();
    
  } catch (e) {
    Logger.error('Failed to initialize real-time voice chat: $e');
    _showError('Failed to initialize voice chat: $e');
  }
}

void _sendInitialPrompt() {
  // Send text prompt to trigger welcome message
  _realtimeService.sendTextPrompt(
    "Say: 'Hi! I'm your AI tutor. I'm ready to help you learn. What would you like to study today?'"
  );
}
```

### **Step 4: Replace Listening Logic** ✅
```dart
// OLD: _startListening() with SpeechToText
// NEW: Start audio streaming to WebSocket
Future<void> _startListening() async {
  if (!_isInitialized || _isListening) return;

  try {
    // Start capturing audio
    await _audioCaptureService.startRecording();
    
    // Stream audio chunks to WebSocket
    _audioCaptureService.getAudioStream().listen((audioChunk) {
      _realtimeService.streamAudioInput(audioChunk);
    });
    
    setState(() {
      _isListening = true;
      _currentTranscript = ''; // Will be updated by AI
    });
    
    _waveAnimationController.repeat();
    
  } catch (e) {
    Logger.error('Failed to start listening: $e');
    _showError('Failed to start listening: $e');
  }
}

Future<void> _stopListening() async {
  if (!_isListening) return;

  try {
    // Stop audio capture
    await _audioCaptureService.stopRecording();
    
    // Commit audio buffer to trigger AI response
    await _realtimeService.commitAudioBuffer();
    
    setState(() {
      _isListening = false;
      _isProcessing = true;
    });
    
    _waveAnimationController.stop();
    
  } catch (e) {
    Logger.error('Failed to stop listening: $e');
  }
}

// NEW: Interrupt AI mid-response
Future<void> _interruptAI() async {
  if (_isSpeaking) {
    await _realtimeService.interrupt();
    await _audioPlaybackService.stop();
    
    setState(() {
      _isSpeaking = false;
      _isProcessing = false;
    });
    
    _pulseAnimationController.stop();
    
    // Restart listening immediately
    _startListening();
  }
}
```

### **Step 5: Remove Old Speech Processing** ✅
```dart
// DELETE ENTIRE METHOD:
// Future<void> _processSpeech() async { ... }

// DELETE ENTIRE METHOD:
// Future<void> _speakAIResponse(String text, {bool isWelcome = false}) async { ... }

// DELETE: Voice command detection (_stopCommands, _pauseCommands, etc.)
```

### **Step 6: Update UI - Add Voice Selector** ✅
```dart
Widget _buildHeader() {
  return Container(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        // Existing header row
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: context.overlayIconColor),
              onPressed: () => Navigator.pop(context),
            ),
            // ... existing header content ...
          ],
        ),
        
        // NEW: Voice Persona Selector
        const SizedBox(height: 12),
        VoicePersonaSelector(
          selectedVoice: _selectedVoice,
          onVoiceSelected: (voice) async {
            setState(() => _selectedVoice = voice);
            await _realtimeService.updateVoice(voice);
            
            // Show feedback
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Voice changed to ${voice.toUpperCase()}'),
                duration: const Duration(seconds: 1),
              ),
            );
          },
        ),
      ],
    ),
  );
}
```

### **Step 7: Update Visualization** ✅
```dart
Widget _buildMainContent() {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // NEW: Real-time circular waveform
        CircularWaveformWidget(
          audioLevels: _audioLevels,
          isActive: _isListening || _isSpeaking,
          color: _isListening 
              ? AppTheme.primaryColor 
              : _isSpeaking 
                  ? AppTheme.secondaryColor 
                  : Colors.grey,
        ),
        
        const SizedBox(height: 40),
        
        // Status text
        Text(
          _isListening
              ? '🎤 Listening...'
              : _isSpeaking
                  ? '🔊 Speaking...'
                  : _isProcessing
                      ? '🤔 Thinking...'
                      : '✨ Tap to start',
          style: ResponsiveTypography.title1(context).copyWith(
            color: context.overlayTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        
        const SizedBox(height: 20),
        
        // Show current transcript if available
        if (_currentTranscript.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _currentTranscript,
              textAlign: TextAlign.center,
              style: ResponsiveTypography.body(context).copyWith(
                color: context.overlayTextColor,
              ),
            ),
          ),
      ],
    ),
  );
}
```

### **Step 8: Update Control Buttons** ✅
```dart
Widget _buildControls() {
  return Container(
    padding: const EdgeInsets.all(24),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Stop button
        _buildControlButton(
          icon: Icons.stop,
          label: 'Stop',
          onPressed: _isListening || _isSpeaking ? _stopConversation : null,
          color: context.errorColor,
        ),
        
        // NEW: Interrupt button (only show when AI is speaking)
        if (_isSpeaking)
          _buildControlButton(
            icon: Icons.cancel,
            label: 'Interrupt',
            onPressed: _interruptAI,
            color: Colors.orange,
          ),
        
        // Main talk button
        GestureDetector(
          onTapDown: (_) => _startListening(),
          onTapUp: (_) => _stopListening(),
          onLongPress: () {
            // Long press for continuous mode
            setState(() => _continuousMode = !_continuousMode);
          },
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: _isListening
                  ? AppTheme.primaryGradient
                  : LinearGradient(
                      colors: [Colors.grey.shade600, Colors.grey.shade800],
                    ),
              shape: BoxShape.circle,
              boxShadow: _isListening
                  ? [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ]
                  : [],
            ),
            child: Icon(
              _isListening ? Icons.mic : Icons.mic_none,
              color: Colors.white,
              size: 40,
            ),
          ),
        ),
        
        // Clear button
        _buildControlButton(
          icon: Icons.refresh,
          label: 'Clear',
          onPressed: _clearConversation,
          color: AppTheme.accentColor,
        ),
      ],
    ),
  );
}

Future<void> _stopConversation() async {
  await _stopListening();
  await _realtimeService.interrupt();
  await _audioPlaybackService.stop();
  
  setState(() {
    _isListening = false;
    _isSpeaking = false;
    _isProcessing = false;
  });
}
```

### **Step 9: Clean Up Dispose** ✅
```dart
@override
void dispose() {
  _waveAnimationController.dispose();
  _pulseAnimationController.dispose();
  
  // NEW: Dispose real-time services
  _realtimeService.dispose();
  _audioCaptureService.dispose();
  _audioPlaybackService.dispose();
  _audioLevelSubscription?.cancel();
  
  _silenceTimer?.cancel();
  super.dispose();
}
```

---

## 🧪 **Testing Checklist**

### **Functionality Tests**
- [ ] Connect to WebSocket successfully
- [ ] Audio streaming starts on tap/hold
- [ ] AI responds with audio (<500ms latency)
- [ ] Interrupt works mid-response
- [ ] Voice persona changes apply immediately
- [ ] Waveform animates with real audio levels
- [ ] Conversation history persists

### **Edge Cases**
- [ ] Network disconnection handling
- [ ] Reconnection after network recovery
- [ ] Multiple rapid interrupts
- [ ] Long conversations (>10 minutes)
- [ ] Low audio input levels
- [ ] Background/foreground transitions

### **UI/UX**
- [ ] Voice selector scrolls smoothly
- [ ] Waveform syncs with audio
- [ ] Status updates instantly
- [ ] Button states are clear
- [ ] Gradient animations smooth

---

## 📈 **Expected Improvements**

| Metric | OLD (STT→TTS) | NEW (WebSocket) |
|--------|---------------|-----------------|
| **Latency** | 4-7 seconds | <500ms |
| **Naturalness** | Robotic | Human-like |
| **Interruption** | Not supported | Instant |
| **Voice Options** | 1 TTS voice | 6 AI personas |
| **Conversational Flow** | Choppy | Fluid |

---

## 🚀 **Next Steps After Integration**

1. **Phase 5**: Enhanced visualization (real-time spectrogram, latency meter)
2. **Phase 6**: Testing & Polish (handle all edge cases)
3. **Deploy**: Test on physical devices (iOS/Android)

---

**Status**: Ready to implement 🎯  
**Estimated Time**: 4 hours  
**Started**: Now  
**Files to Modify**: `live_voice_chat_screen.dart` (major refactor)

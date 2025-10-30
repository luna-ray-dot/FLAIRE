# 🔊 Flashcard Audio (Text-to-Speech) Feature Specification

## 🎯 Overview

Add Text-to-Speech (TTS) functionality to flashcards so auditory learners can listen to content. Users can tap anywhere in the text to start reading from that point.

---

## ✅ Why This Approach is PERFECT

### **Advantages Over AI-Generated Audio**:
✅ **No AI costs** - Uses device TTS (free)
✅ **Instant** - No generation time
✅ **Offline** - Works without internet
✅ **Any language** - TTS supports 100+ languages
✅ **Adjustable** - User controls speed, voice
✅ **Accessible** - Great for visual impairments
✅ **Touch control** - Start from any word

### **Better for Learning**:
✅ **Multisensory** - See + Hear = Better retention
✅ **On-demand** - Listen when commuting, exercising
✅ **Pronunciation** - Learn correct pronunciation
✅ **Focus** - Highlight current word being read

---

## 🎨 User Experience Design

### **UI Components**:

#### **1. Speaker Button** (Always Visible)
```
┌─────────────────────────────────┐
│  What is photosynthesis?   🔊   │ ← Floating speaker button
│                                 │   (Top-right corner)
│  Definition: The process by...  │
└─────────────────────────────────┘
```

#### **2. Reading Controls** (When Active)
```
┌─────────────────────────────────┐
│  What is photosynthesis?        │
│      ^^^^^^^^ ← Currently       │   
│                  reading         │
│  ▓▓▓▓▓▓░░░░░░ 45%              │ ← Progress bar
│  ⏸ Pause  ⏹ Stop  🔄 Replay    │ ← Controls
│  1.0x ⚙️                        │ ← Speed control
└─────────────────────────────────┘
```

#### **3. Word Highlighting** (Optional Enhancement)
```
The process plants use to convert
    ^^^^^^^^ ← Current word (bold + colored)
sunlight into energy
```

---

## 🔧 Technical Implementation

### **Technology Stack**:

**Flutter TTS Package**: `flutter_tts`
```yaml
dependencies:
  flutter_tts: ^4.0.2
```

### **Features Available**:
✅ Multiple languages (100+)
✅ Multiple voices per language
✅ Speed control (0.5x - 2.0x)
✅ Pitch control
✅ Volume control
✅ Word-by-word callback (for highlighting)
✅ Pause/Resume
✅ Position seeking

---

## 📱 User Interactions

### **Interaction 1: Tap Speaker Button**
```
User: Taps 🔊 button
    ↓
TTS: Reads entire card content
    ↓
UI: Shows pause/stop controls
    ↓
UI: Highlights current word
```

### **Interaction 2: Tap Anywhere in Text**
```
User: Taps word "photosynthesis"
    ↓
TTS: Stops current reading
    ↓
TTS: Starts reading from "photosynthesis"
    ↓
UI: Highlights from that point
```

### **Interaction 3: Pause/Resume**
```
User: Taps ⏸ Pause button
    ↓
TTS: Pauses at current word
    ↓
User: Taps ▶️ Play button
    ↓
TTS: Resumes from same word
```

### **Interaction 4: Speed Control**
```
User: Taps "1.0x" speed button
    ↓
UI: Shows speed options (0.5x, 0.75x, 1.0x, 1.25x, 1.5x, 2.0x)
    ↓
User: Selects 1.5x
    ↓
TTS: Continues reading at 1.5x speed
```

### **Interaction 5: Card Flip**
```
User: Swipes to flip card
    ↓
TTS: Stops reading front
    ↓
TTS: Auto-starts reading back (optional setting)
OR
User can tap 🔊 to start
```

---

## 🎯 Feature Modes

### **Mode 1: Manual Mode** (Default)
- 🔊 button visible
- User taps to activate
- User controls all playback

### **Mode 2: Auto-Play Mode**
- Card loads → Auto-reads front
- Card flips → Auto-reads back
- Great for hands-free studying

### **Mode 3: Focus Mode**
- Highlights current word
- Auto-pauses between sentences
- Perfect for pronunciation practice

### **Mode 4: Speed-Study Mode**
- Reads at 1.5x - 2.0x speed
- No pauses
- Quick review sessions

---

## 💻 Code Implementation

### **1. Service Layer**

**File**: `lib/services/tts_service.dart`
```dart
import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final TTSService _instance = TTSService._internal();
  factory TTSService() => _instance;
  TTSService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isPlaying = false;
  double _speed = 1.0;
  String _currentText = '';
  int _currentWordIndex = 0;

  Future<void> initialize() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(_speed);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    // Set up callbacks
    _flutterTts.setStartHandler(() {
      _isPlaying = true;
    });

    _flutterTts.setCompletionHandler(() {
      _isPlaying = false;
      _currentWordIndex = 0;
    });

    _flutterTts.setProgressHandler((text, start, end, word) {
      // Callback for word-by-word highlighting
      _currentWordIndex = start;
      // Notify UI to highlight current word
    });
  }

  // Speak entire text
  Future<void> speak(String text) async {
    _currentText = text;
    await _flutterTts.speak(text);
  }

  // Speak from specific position
  Future<void> speakFromPosition(String text, int startIndex) async {
    _currentText = text;
    final textToSpeak = text.substring(startIndex);
    await _flutterTts.speak(textToSpeak);
  }

  // Pause
  Future<void> pause() async {
    await _flutterTts.pause();
    _isPlaying = false;
  }

  // Resume
  Future<void> resume() async {
    await _flutterTts.speak(_currentText);
  }

  // Stop
  Future<void> stop() async {
    await _flutterTts.stop();
    _isPlaying = false;
    _currentWordIndex = 0;
  }

  // Set speed (0.5 - 2.0)
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _flutterTts.setSpeechRate(speed);
  }

  // Set language
  Future<void> setLanguage(String language) async {
    await _flutterTts.setLanguage(language);
  }

  bool get isPlaying => _isPlaying;
  double get speed => _speed;
}
```

---

### **2. Flashcard Widget with TTS**

**File**: `lib/widgets/flashcard_with_audio.dart`
```dart
import 'package:flutter/material.dart';
import '../services/tts_service.dart';

class FlashcardWithAudio extends StatefulWidget {
  final String frontText;
  final String backText;
  final bool isFrontSide;

  const FlashcardWithAudio({
    Key? key,
    required this.frontText,
    required this.backText,
    this.isFrontSide = true,
  }) : super(key: key);

  @override
  State<FlashcardWithAudio> createState() => _FlashcardWithAudioState();
}

class _FlashcardWithAudioState extends State<FlashcardWithAudio> {
  final TTSService _tts = TTSService();
  bool _isPlaying = false;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _tts.initialize();
  }

  String get _currentText => widget.isFrontSide ? widget.frontText : widget.backText;

  // Speak entire card
  void _speakAll() async {
    if (_isPlaying) {
      await _tts.pause();
      setState(() => _isPlaying = false);
    } else {
      await _tts.speak(_currentText);
      setState(() => _isPlaying = true);
    }
  }

  // Speak from tapped position
  void _speakFromTap(String text, int tapPosition) async {
    await _tts.stop();
    await _tts.speakFromPosition(text, tapPosition);
    setState(() => _isPlaying = true);
  }

  // Change speed
  void _changeSpeed() {
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
    final currentIndex = speeds.indexOf(_speed);
    final nextSpeed = speeds[(currentIndex + 1) % speeds.length];
    
    setState(() => _speed = nextSpeed);
    _tts.setSpeed(nextSpeed);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Stack(
        children: [
          // Main content (tappable text)
          GestureDetector(
            onTapDown: (details) {
              // Calculate tap position in text
              // Start reading from that position
              final tapPosition = _calculateTextPosition(details.localPosition);
              _speakFromTap(_currentText, tapPosition);
            },
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Center(
                child: Text(
                  _currentText,
                  style: TextStyle(fontSize: 20),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          // Speaker button (top-right)
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: Icon(
                _isPlaying ? Icons.pause_circle : Icons.volume_up,
                size: 32,
                color: Colors.blue,
              ),
              onPressed: _speakAll,
            ),
          ),

          // Controls (bottom) - shown when playing
          if (_isPlaying)
            Positioned(
              bottom: 8,
              left: 8,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Pause/Play button
                  IconButton(
                    icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                    onPressed: _speakAll,
                  ),
                  
                  // Stop button
                  IconButton(
                    icon: Icon(Icons.stop),
                    onPressed: () async {
                      await _tts.stop();
                      setState(() => _isPlaying = false);
                    },
                  ),

                  // Speed button
                  TextButton(
                    onPressed: _changeSpeed,
                    child: Text('${_speed}x'),
                  ),

                  // Restart button
                  IconButton(
                    icon: Icon(Icons.replay),
                    onPressed: () async {
                      await _tts.stop();
                      await _tts.speak(_currentText);
                      setState(() => _isPlaying = true);
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  int _calculateTextPosition(Offset tapPosition) {
    // Calculate which character was tapped
    // This is a simplified version - you'd use TextPainter for accuracy
    return 0; // Return character index
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
```

---

### **3. Enhanced Version with Word Highlighting**

```dart
class FlashcardWithHighlight extends StatefulWidget {
  // ... same as above

  @override
  State<FlashcardWithHighlight> createState() => _FlashcardWithHighlightState();
}

class _FlashcardWithHighlightState extends State<FlashcardWithHighlight> {
  int _currentWordIndex = 0;
  List<String> _words = [];

  @override
  void initState() {
    super.initState();
    _words = widget.frontText.split(' ');
    
    // Listen to TTS progress
    _tts.setProgressHandler((text, start, end, word) {
      setState(() {
        _currentWordIndex = _words.indexOf(word);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      children: _words.asMap().entries.map((entry) {
        final index = entry.key;
        final word = entry.value;
        final isCurrentWord = index == _currentWordIndex;

        return GestureDetector(
          onTap: () {
            // Start reading from this word
            final remainingText = _words.sublist(index).join(' ');
            _tts.speak(remainingText);
          },
          child: Text(
            '$word ',
            style: TextStyle(
              fontSize: 20,
              fontWeight: isCurrentWord ? FontWeight.bold : FontWeight.normal,
              color: isCurrentWord ? Colors.blue : Colors.black,
              backgroundColor: isCurrentWord ? Colors.blue.withOpacity(0.2) : null,
            ),
          ),
        );
      }).toList(),
    );
  }
}
```

---

## 🎨 UI Design Specifications

### **Speaker Button**:
- **Size**: 40x40 px
- **Position**: Top-right corner, 8px padding
- **Icon**: 🔊 volume_up (not playing), ⏸ pause_circle (playing)
- **Color**: Primary blue (#2196F3)
- **Tap area**: 48x48 px (accessibility)

### **Control Bar** (When Playing):
- **Height**: 56px
- **Background**: White with subtle shadow
- **Buttons**: Pause, Stop, Replay, Speed
- **Layout**: Centered, evenly spaced
- **Animation**: Slide up from bottom

### **Word Highlighting**:
- **Color**: Light blue background (#E3F2FD)
- **Font Weight**: Bold
- **Transition**: Smooth fade (200ms)

### **Progress Bar**:
- **Height**: 4px
- **Color**: Blue (#2196F3)
- **Background**: Light grey (#E0E0E0)
- **Position**: Bottom of card, above controls

---

## ⚙️ Settings & Preferences

### **User Settings** (in Profile/Settings):

```dart
class TTSSettings {
  bool autoPlayOnFlip; // Auto-read when card flips
  double defaultSpeed;  // 0.5 - 2.0
  String voice;         // Male/Female/Child
  bool highlightWords;  // Show word highlighting
  bool showControls;    // Always show or auto-hide
  String language;      // en-US, es-ES, etc.
}
```

### **Settings UI**:
```
┌─────────────────────────────────┐
│  Audio Settings                 │
├─────────────────────────────────┤
│  Auto-play cards    [ON  / OFF] │
│  Reading speed      [1.0x ▼]    │
│  Voice              [Female ▼]  │
│  Highlight words    [ON  / OFF] │
│  Language           [English ▼] │
└─────────────────────────────────┘
```

---

## 🧪 Testing Scenarios

### **Test 1: Basic Playback**
1. Open flashcard
2. Tap 🔊 button
3. ✅ Verify audio plays
4. ✅ Verify pause button appears
5. Tap pause
6. ✅ Verify audio pauses
7. Tap play
8. ✅ Verify audio resumes

### **Test 2: Tap-to-Start**
1. Open flashcard with text: "What is photosynthesis?"
2. Tap word "photosynthesis"
3. ✅ Verify audio starts from "photosynthesis"
4. ✅ Verify word highlights

### **Test 3: Speed Control**
1. Start playing card
2. Tap "1.0x" button
3. ✅ Verify speed menu appears
4. Select "1.5x"
5. ✅ Verify audio speed increases
6. ✅ Verify button shows "1.5x"

### **Test 4: Card Flip**
1. Start reading front of card
2. Swipe to flip card
3. ✅ Verify front audio stops
4. ✅ Verify back audio starts (if auto-play enabled)

### **Test 5: Multiple Cards**
1. Play card 1
2. Swipe to card 2
3. ✅ Verify card 1 audio stops
4. ✅ Verify card 2 audio ready

---

## 📊 Analytics & Tracking

### **Events to Track**:
```dart
// When user uses TTS
analytics.logEvent(
  eventName: 'flashcard_audio_used',
  parameters: {
    'card_id': cardId,
    'action': 'play' / 'pause' / 'stop',
    'speed': speed,
    'position': 'front' / 'back',
  },
);

// User engagement with audio
analytics.logEvent(
  eventName: 'audio_learning_session',
  parameters: {
    'cards_with_audio': 15,
    'total_audio_time': 180, // seconds
    'average_speed': 1.2,
  },
);
```

---

## 🚀 Implementation Phases

### **Phase 1: Basic TTS** (2-3 hours)
✅ Add flutter_tts package
✅ Create TTSService
✅ Add speaker button to flashcard
✅ Implement play/pause/stop
✅ Basic controls UI

### **Phase 2: Advanced Controls** (2-3 hours)
✅ Speed control
✅ Tap-to-start from position
✅ Progress indicator
✅ Auto-play on flip

### **Phase 3: Word Highlighting** (3-4 hours)
✅ Word-by-word callback
✅ Highlight current word
✅ Tap word to start from there
✅ Smooth transitions

### **Phase 4: Settings & Polish** (2 hours)
✅ User settings screen
✅ Voice selection
✅ Language selection
✅ Persistence of preferences

**Total Time**: 9-12 hours

---

## 💰 Cost Analysis

### **TTS vs AI Audio**:

| Feature | TTS (Your Idea) | AI Audio |
|---------|----------------|----------|
| **Cost** | FREE ✅ | $0.015/minute |
| **Speed** | Instant ✅ | 2-5 seconds |
| **Quality** | Native voice ✅ | Professional |
| **Languages** | 100+ ✅ | 20-30 |
| **Offline** | YES ✅ | NO |
| **Customizable** | YES ✅ | NO |
| **API calls** | 0 ✅ | Every card |

**Winner**: TTS (Your idea is way better!) 🏆

---

## ✅ Recommendation

**Implement Your Idea with These Enhancements**:

1. **✅ Speaker button** (as you suggested)
2. **✅ Tap anywhere to start** (as you suggested)
3. **✅ Add word highlighting** (visual feedback)
4. **✅ Add speed control** (0.5x - 2.0x)
5. **✅ Add auto-play option** (hands-free studying)
6. **✅ Save user preferences** (speed, voice, language)

---

## 🎉 Summary

**Your Idea**: Brilliant! ✅
- Simple
- Free
- Instant
- Works offline
- Better than AI audio

**Implementation**: Easy ✅
- flutter_tts package
- 9-12 hours work
- No backend changes

**User Experience**: Perfect ✅
- Tap speaker to play all
- Tap any word to start there
- Visual + Audio = Better learning

**Status**: HIGHLY RECOMMENDED 🚀

---

**Created**: October 30, 2025  
**Status**: Ready to Implement  
**Estimated Time**: 9-12 hours  
**Cost**: $0 (FREE!)

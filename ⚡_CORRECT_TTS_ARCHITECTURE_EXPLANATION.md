# 🎯 CORRECT TTS + HIGHLIGHTING + AUTO-SCROLL ARCHITECTURE

## Research Summary (Microsoft Azure, Apple, Web Speech API)

Based on comprehensive research of industry-standard TTS implementations:

### ❌ **WRONG APPROACH** (Current Implementation)
- **Timer-based word simulation** - calculating delays and scheduling highlights manually
- **Speed changes only update multiplier** - doesn't restart TTS properly
- **Simulated boundaries** - not synchronized with actual audio

### ✅ **CORRECT APPROACH** (Industry Standard)
- **Event-driven WordBoundary events** - TTS engine fires events as it speaks
- **Real-time synchronization** - events arrive **before** audio plays (buffered)
- **Speed changes restart utterance** - stop → change rate → restart from position

---

## 🏗️ Architecture from Research

### 1. **WordBoundary Events** (ALL Platforms Use This)

**Microsoft Azure Speech Service:**
```csharp
speechSynthesizer.WordBoundary += (s, e) => {
    Console.WriteLine($"Word: {e.Text}");
    Console.WriteLine($"AudioOffset: {e.AudioOffset}ms");  // Time in audio
    Console.WriteLine($"TextOffset: {e.TextOffset}");      // Char position
    Console.WriteLine($"WordLength: {e.WordLength}");
};
```

**Apple AVSpeechSynthesizer:**
```swift
func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, 
                       willSpeakRangeOfSpeechString range: NSRange,
                       utterance: AVSpeechUtterance) {
    // Fires before each word is spoken
    let word = (utterance.speechString as NSString).substring(with: range)
}
```

**Web Speech API:**
```javascript
utterance.onboundary = (event) => {
    console.log(`Word at char ${event.charIndex}`);
    console.log(`Boundary type: ${event.name}`); // 'word', 'sentence'
};
```

### 2. **Speed Change Pattern** (Critical for Sync)

**All platforms follow the same pattern:**
```
1. Stop current speech
2. Update rate configuration
3. Restart from current position
```

**Azure example:**
```csharp
speechSynthesizer.StopSpeakingAsync();
speechConfig.SetSpeechSynthesisOutputRate(newRate);
speechSynthesizer.SpeakTextAsync(remainingText);
```

---

## 🔧 Implementation for Flutter TTS

### Current Problem
```dart
// ❌ WRONG: Using timers
void _simulateWordHighlighting(...) {
  Timer timer = Timer(Duration(...), () {
    onWordBoundary(word, start, end);  // Simulated, not real
  });
}

// ❌ WRONG: Speed change doesn't fully restart
Future<void> updateSpeed(double newRate) async {
  _currentRate = newRate;  // Just updates variable
  await _flutterTts.setSpeechRate(newRate);  // TTS restarts
  // But timer keeps running with OLD rate!
}
```

### Correct Implementation
```dart
// ✅ RIGHT: Use native progress handler
void _initializeTts() {
  _flutterTts.setProgressHandler((text, start, end, word) {
    // This fires IN REAL-TIME as TTS speaks
    // Events are buffered and arrive BEFORE audio plays
    
    _currentWordIndex = _findWordIndexAtPosition(start);
    _highlightStart = start;
    _highlightEnd = end;
    
    // Notify UI - triggers auto-scroll via didUpdateWidget
    _currentOnWordBoundary?.call(word, start, end);
    notifyListeners();
  });
}

// ✅ RIGHT: Speed change restarts properly
Future<void> updateSpeed(double newRate) async {
  if (!_isPlaying || _currentText == null) return;
  
  final currentIndex = _currentWordIndex;
  
  // 1. Stop current speech
  await _flutterTts.stop();
  
  // 2. Update rate
  await _flutterTts.setSpeechRate(newRate);
  _currentRate = newRate;
  
  // 3. Restart from current word position
  final remainingText = _getTextFromWordIndex(currentIndex);
  await _flutterTts.speak(remainingText);
  
  // Progress handler continues to fire for remaining words
  notifyListeners();
}
```

---

## 📊 Event Flow Diagram

```
User Changes Speed
       ↓
Stop TTS ───────────────────┐
       ↓                    │
Set New Rate                │
       ↓                    │
Restart from Current Word   │  TTS Engine
       ↓                    │      ↓
TTS Speaks Words ──────────→│  Progress Events Fire
       ↓                         ↓
Progress Handler Called ─────→ Highlight Updates
       ↓                         ↓
Highlight Changes Trigger ────→ Auto-Scroll (didUpdateWidget)
```

---

## 🚀 Benefits of Correct Approach

### ✅ **Perfect Synchronization**
- Highlighting driven by actual TTS engine, not guessed timers
- Speed changes instantly synchronized
- No drift or desync over time

### ✅ **Accurate Timing**
- TTS engine knows exact duration of each word
- No need to estimate based on word length
- Works correctly with:
  - Punctuation pauses
  - Emphasis
  - Language-specific pronunciation

### ✅ **Simpler Code**
- No timer management
- No rate multiplier calculations
- No rescheduling logic

---

## 🔄 Migration Steps

1. **Remove timer-based simulation** entirely
2. **Use setProgressHandler as primary** (not fallback)
3. **Fix updateSpeed** to restart from current position
4. **Trust the engine** - don't try to simulate what it already does

---

## 📝 Testing Checklist

- [ ] Highlight follows TTS exactly at 0.5x speed
- [ ] Speed change to 1.0x - highlight immediately adjusts
- [ ] Speed change to 1.5x - no lag or drift
- [ ] Multiple speed changes - stays synchronized
- [ ] Pause/resume - continues from correct position
- [ ] Auto-scroll follows highlight smoothly
- [ ] Long text - no drift after many words

---

## 🎓 Key Insight

**The TTS engine already knows when each word is spoken.**
**We just need to listen to it, not try to predict it.**

This is how NotebookLM, Audible, Kindle, and every other professional reading app works.

# 🎙️ How to Select Voice in AI Tutor - Complete Guide

## 📍 Current Status: Voice Selection NOT YET Implemented in UI

Currently, the AI Tutor uses **Rachel** (ElevenLabs voice) as the default voice, but **there is no UI to change it yet**. Here's what you need to know:

---

## 🎯 Available Voices

The AI Tutor supports these **6 premium ElevenLabs voices**:

| Voice ID | Name | Description | Best For |
|----------|------|-------------|----------|
| `21m00Tcm4TlvDq8ikWAM` | **Rachel** ⭐ | Professional, authoritative, clear | **DEFAULT** - Teaching, explanations |
| `TxGEqnHWrfWFTfGW9XjX` | **Josh** | Warm, friendly, clear | Conversational learning |
| `ThT5KcBeYPX3keUQqHPh` | **Dorothy** | Warm, calm, professional (British) | Calm explanations |
| `IKne3meq5aSn9XLyUdCD` | **Charlie** | Professional, warm, clear (British) | Formal tutoring |
| `pNInz6obpgDQGcFmaJgB` | **Adam** | Deep, authoritative | Technical subjects |
| `EXAVITQu4vr4xnSDxMaL` | **Sarah** | Natural, conversational | General learning |

---

## 🚧 Current Situation

### What EXISTS in the Code:
✅ Voice service supports multiple voices (`AITutorTTSService`)
✅ Voice preferences saved to `AITutorProvider`
✅ Method to change voice: `provider.setPreferredTtsVoice(voiceId)`
✅ Voice IDs defined and documented

### What's MISSING:
❌ No settings screen/dialog to select voice
❌ No UI button to access voice settings
❌ No voice preview functionality
❌ User stuck with default Rachel voice

---

## 🛠️ How to Change Voice (Manual Method - Developer Only)

### Option 1: Modify Provider Default (Temporary)

Edit `lib/providers/ai_tutor_provider.dart` line 66-67:

```dart
// Change from:
String _preferredTtsVoice = '21m00Tcm4TlvDq8ikWAM'; // Rachel

// To one of these:
String _preferredTtsVoice = 'TxGEqnHWrfWFTfGW9XjX'; // Josh
String _preferredTtsVoice = 'ThT5KcBeYPX3keUQqHPh'; // Dorothy
String _preferredTtsVoice = 'IKne3meq5aSn9XLyUdCD'; // Charlie
String _preferredTtsVoice = 'pNInz6obpgDQGcFmaJgB'; // Adam
String _preferredTtsVoice = 'EXAVITQu4vr4xnSDxMaL'; // Sarah
```

**Then**: Hot restart the app (press `R` in terminal)

---

## 🎨 SOLUTION: Add Voice Selection UI

I can help you add a voice selector! Here are **3 options**:

### Option 1: Voice Selector in App Bar Menu (Quick) ⚡
Add a dropdown menu in the AI Tutor app bar to change voices on the fly.

**Location**: Add to `lib/screens/ai_tutor/components/chat_app_bar.dart`

**Pros**:
- ✅ Quick access (always visible)
- ✅ Easy to implement
- ✅ No extra navigation needed

**Cons**:
- ⚠️ Might clutter app bar
- ⚠️ No voice preview

---

### Option 2: Voice Settings Dialog (Recommended) ⭐
Add a settings icon in app bar that opens a voice selection dialog.

**Features**:
- 🎙️ List all 6 voices with descriptions
- 🔊 Preview button to hear each voice
- ✅ Save button to apply selection
- 📝 Show current selected voice

**Location**: Add settings button to app bar, create new dialog

**Pros**:
- ✅ Clean UI (hidden until needed)
- ✅ Can preview voices before selecting
- ✅ Shows voice descriptions
- ✅ Professional UX

**Cons**:
- ⚠️ Requires one extra tap

---

### Option 3: Dedicated Settings Screen (Complete)
Create a full AI Tutor settings screen with voice + other preferences.

**Features**:
- 🎙️ Voice selection
- 🗣️ Speech rate adjustment
- 🎚️ Pitch adjustment
- 🔊 Volume control
- 🌐 Language selection
- 🤖 AI model selection

**Location**: New screen `lib/screens/ai_tutor/ai_tutor_settings_screen.dart`

**Pros**:
- ✅ Complete control over all settings
- ✅ Professional, organized UI
- ✅ Room for future settings
- ✅ Better for power users

**Cons**:
- ⚠️ More development time
- ⚠️ Requires navigation to separate screen

---

## 💡 Recommended Implementation (Option 2)

Let me add a simple voice selection dialog for you! It will:

1. Add a **settings icon** (gear/tune) to the AI Tutor app bar
2. Open a **voice selection dialog** showing all 6 voices
3. Show voice **name + description** for each
4. Add **preview button** to hear each voice (optional)
5. Save selection to `AITutorProvider`
6. Apply immediately when user selects

---

## 🔧 Technical Details

### How Voice Selection Works:

```dart
// 1. User opens voice dialog
showVoiceSelectionDialog(context);

// 2. User selects a voice (e.g., Josh)
final selectedVoiceId = 'TxGEqnHWrfWFTfGW9XjX';

// 3. Update provider (saves to SharedPreferences automatically)
context.read<AITutorProvider>().setPreferredTtsVoice(selectedVoiceId);

// 4. Update TTS service
_ttsService.setVoice(selectedVoiceId);

// 5. Voice is now changed for all future read-aloud!
```

### Where Settings Are Stored:
- **SharedPreferences key**: `'preferredTtsVoice'`
- **Default value**: `'21m00Tcm4TlvDq8ikWAM'` (Rachel)
- **Persisted**: Yes (survives app restarts)
- **Scope**: User-specific preference

---

## 📋 Step-by-Step Implementation Plan

### Step 1: Create Voice Selection Dialog Widget
```dart
// File: lib/widgets/voice_selection_dialog.dart
class VoiceSelectionDialog extends StatelessWidget {
  // Shows list of 6 voices
  // Each with name, description, and select button
  // Preview button (optional)
}
```

### Step 2: Add Settings Button to App Bar
```dart
// File: lib/screens/ai_tutor/components/chat_app_bar.dart
// Add IconButton with settings icon
IconButton(
  icon: Icon(Icons.settings_voice),
  onPressed: () => _showVoiceSettings(context),
)
```

### Step 3: Connect to Provider
```dart
// When user selects voice:
onVoiceSelected(String voiceId) {
  context.read<AITutorProvider>().setPreferredTtsVoice(voiceId);
  _ttsService.setVoice(voiceId);
  Navigator.pop(context);
}
```

### Step 4: Test All Voices
- Test each voice with sample text
- Verify persistence across app restarts
- Check voice changes apply immediately

---

## 🎯 Quick Test After Implementation

1. **Open AI Tutor** screen
2. **Tap settings** icon (new button in app bar)
3. **Select a voice** (e.g., Josh instead of Rachel)
4. **Tap any message** with "Read Aloud"
5. **Verify** you hear Josh's voice, not Rachel's
6. **Restart app** and verify Josh is still selected

---

## 🚀 Want Me to Implement It?

Just say:
- **"Add voice selector to AI Tutor"** - I'll implement Option 2 (recommended)
- **"Add voice settings to app bar"** - I'll implement Option 1 (quick)
- **"Create AI Tutor settings screen"** - I'll implement Option 3 (complete)

---

## 📝 Current Voice Architecture

```
User Interface (AI Tutor Screen)
         ↓
AITutorProvider (State Management)
  - preferredTtsVoice: String
  - setPreferredTtsVoice(voiceId)
         ↓
SharedPreferences (Persistence)
  - Key: 'preferredTtsVoice'
  - Value: '21m00Tcm4TlvDq8ikWAM' (Rachel)
         ↓
AITutorTTSService (TTS Engine)
  - setVoice(voiceId)
  - speak(text)
         ↓
ElevenLabs API (Voice Synthesis)
  - Generate audio with selected voice
         ↓
AudioPlayer (Playback)
  - Play synthesized audio
```

---

## ❓ FAQ

### Q: Can I use my own voice?
**A**: No, ElevenLabs doesn't support custom voice upload in the free tier. You're limited to their pre-trained voices.

### Q: Do I need to pay for ElevenLabs?
**A**: The free tier gives you 10,000 characters/month. For heavy use, you'll need a subscription.

### Q: What if I don't have an ElevenLabs API key?
**A**: The app falls back to device TTS (Flutter TTS). It's less realistic but free and unlimited.

### Q: Can I preview voices before selecting?
**A**: Not currently, but I can add a preview feature that speaks "Hello, I'm [Voice Name]" when you tap a voice.

### Q: Will the voice persist after app restart?
**A**: Yes! The selected voice is saved to SharedPreferences and restored on app launch.

### Q: Can I adjust speech rate, pitch, or volume?
**A**: Yes, those settings exist in the provider but have no UI yet. They can be added to the settings dialog.

---

## 📊 Summary

**Current State**:
- ❌ No UI to select voice
- ✅ Backend fully supports voice selection
- ✅ 6 premium voices available
- ✅ Default: Rachel (professional, clear)

**To Add Voice Selection**:
1. Create voice selection dialog widget
2. Add settings button to AI Tutor app bar
3. Connect to `AITutorProvider.setPreferredTtsVoice()`
4. Test with all 6 voices

**Ready to implement?** Just let me know which option you prefer! 🎙️

---

**Last Updated**: December 29, 2024
**Default Voice**: Rachel (21m00Tcm4TlvDq8ikWAM)
**Available Voices**: 6 ElevenLabs premium voices
**Status**: Backend ready, UI needs implementation ✅

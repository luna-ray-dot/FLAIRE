# 🗺️ Quick Navigation Guide: Voice Selection

## 📍 Where Users Find Voice Settings

### Path 1: From Main Menu
```
Main Menu
  └── Settings ⚙️
      └── Sound & Haptic Settings 🔊
          └── [Scroll Down]
              └── AI Tutor Voice 🎙️
```

### Path 2: From Profile
```
Profile Icon (Top Right)
  └── Settings
      └── Sound Settings
          └── AI Tutor Voice Section
```

---

## 🎯 What Users See

### Before Scrolling (Top of Sound Settings):
```
┌────────────────────────────────────┐
│ Sound & Haptic Settings            │
├────────────────────────────────────┤
│ 🔊 Sound Effects         [Toggle]  │
│ 🔉 Volume                [Slider]  │
│ 📳 Haptic Feedback       [Toggle]  │
│ 🎵 Test Sounds           [Buttons] │
│ 📳 Test Haptics          [Buttons] │
│                                    │
│ ─────────────────────────────────  │ ← Divider
│                                    │
│ [SCROLL DOWN TO SEE VOICES] ⬇️     │
└────────────────────────────────────┘
```

### After Scrolling (Bottom of Sound Settings):
```
┌────────────────────────────────────┐
│                                    │
│ ─────────────────────────────────  │
│                                    │
│ AI Tutor Voice                     │
│ 🎙️ Premium human-like voices       │
│                                    │
│ ┌────────────────────────────────┐ │
│ │ 👤 Rachel (Professional) ⭐     │ │
│ │    professional, authoritative │ │
│ │                    [▶️ Play] ✅ │ │
│ └────────────────────────────────┘ │
│                                    │
│ ┌────────────────────────────────┐ │
│ │ 👤 Josh (Warm)                 │ │
│ │    warm, friendly, clear       │ │
│ │                    [▶️ Play]   │ │
│ └────────────────────────────────┘ │
│                                    │
│ [More voices...]                   │
│                                    │
│ 💡 How to use:                     │
│ 1. ▶️ Tap play to preview          │
│ 2. ✅ Tap card to select            │
│ 3. 🔊 Use in chat responses         │
└────────────────────────────────────┘
```

---

## ⚡ Quick Actions

### Test a Voice:
1. Tap the **▶️ play button** on any voice card
2. Wait 1-2 seconds for loading
3. Hear: "Hello! I'm [Voice Name]. This is how I sound when teaching you."

### Select a Voice:
1. Tap anywhere on the **voice card** (not just the play button)
2. See checkmark ✅ appear
3. See green success message
4. Done! Voice is now your default

### Use Selected Voice in Chat:
1. Go back to AI Tutor chat
2. Get a response from AI
3. Tap the **🔊 speaker icon** on the response
4. Hear it read aloud in your selected voice

---

## 🎨 Visual Cues to Help Users

| Element | Meaning |
|---------|---------|
| ⭐ Badge | Recommended voice (Rachel) |
| ✅ Checkmark | Currently selected voice |
| 🎯 Highlight | Card has blue/primary color background |
| 🔄 Spinner | Voice is currently previewing |
| ▶️ Play Icon | Tap to hear sample |

---

## 🔍 Search Terms Users Might Use

If users search/ask for:
- "Change AI voice"
- "Test different voices"
- "Voice settings"
- "TTS options"
- "Speech settings"

**Tell them**: Go to **Settings → Sound & Haptic Settings**, then scroll down to **AI Tutor Voice**

---

## 📱 Mobile vs Tablet Display

### Mobile (Portrait):
- Voices stack vertically
- One voice per row
- Play button on right side
- Easy thumb-reach

### Tablet (Landscape):
- Voices can display 2-per-row
- More spacious layout
- Same functionality

---

## 🎯 First-Time User Experience

When a user first opens the voice selector:

1. **Sees 6 voice options**
2. **Rachel is pre-selected** (with ✅ and ⭐)
3. **Preview buttons immediately visible**
4. **No confusing setup** - works out of the box

### Recommended First Steps for New Users:
1. Preview Rachel (already selected) to hear default
2. Preview Josh to compare
3. Pick whichever sounds better
4. Test in actual chat conversation

---

## 💡 Pro Tips for Users

1. **Try before you buy** - preview all voices before deciding
2. **Context matters** - formal topics? Use Rachel or Charlie. Casual? Use Josh or Sarah.
3. **No limits** - change voice anytime, as often as you want
4. **It's free** - all 6 voices included (no premium upsell)

---

## 🚨 If Users Can't Find It

### Troubleshooting Steps:

**"I don't see Sound Settings"**
- ✅ Check you're in Settings (⚙️ icon)
- ✅ Look for "Sound & Haptic Settings" option
- ✅ It's usually in the middle of the settings list

**"I see Sound Settings but no AI Tutor Voice"**
- ✅ Scroll all the way down
- ✅ It's below the "Test Haptics" buttons
- ✅ Look for the divider line separator

**"Preview button not working"**
- ✅ Check device volume is up
- ✅ Wait a few seconds (API call takes time)
- ✅ Try another voice
- ✅ If all fail, check `.env` has ELEVENLABS_API_KEY

---

## ✅ Implementation Complete!

Users now have **full access** to:
- ✅ Preview all 6 voices
- ✅ Select their favorite
- ✅ Change anytime
- ✅ Use in AI tutor chat

**Location**: Settings → Sound & Haptic Settings → AI Tutor Voice (scroll down)

**Status**: Ready to use! 🎉

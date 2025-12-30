# 🎯 V3 ALPHA VOICE IDS - QUICK REFERENCE

**Date:** December 30, 2025  
**Purpose:** Get these 5 voice IDs from ElevenLabs to upgrade to V3 Alpha  

---

## 🔑 HOW TO GET VOICE IDs

### **Step 1: Log into ElevenLabs**
1. Go to: https://elevenlabs.io/voice-library
2. Click "Log in" (top right)
3. Enter your ElevenLabs credentials

### **Step 2: Search for Each Voice**
1. Use the search bar
2. Type the voice name (e.g., "Theo")
3. Click on the voice card
4. Click "Use Voice" button
5. **Copy the Voice ID** (29 characters)

### **Step 3: Record Voice IDs Below**

---

## 📋 VOICE IDs TO OBTAIN

### **1. Theo** (Young Adult Male) ⭐ #1 MALE

**Description:**
- Smart, warm, and open
- Most human-like male voice for conversational podcasts
- Perfect vocal fry and natural hesitations
- Best for: Education, interviews, tech discussions

**Voice ID:** `_____________________________`

**How to find:**
- Search: "Theo"
- Filter: Conversational, Podcast
- Tags: Young adult, male, warm

**Use for:**
- ✅ AI Tutor (male voice option)
- ✅ Podcast Host 1 (male)
- ✅ Professional educational content

---

### **2. Hope** (Sultry Female) ⭐ #1 FEMALE

**Description:**
- Natural vocal fry and soft-spoken delivery
- Best for "late-night" style podcasts
- Soft, non-robotic touch for intimate conversations
- Best for: Personal stories, reflective content

**Voice ID:** `_____________________________`

**How to find:**
- Search: "Hope"
- Filter: Conversational, Podcast
- Tags: Female, sultry, soft

**Use for:**
- ✅ AI Tutor (female voice option)
- ✅ Podcast Host 2 (female)
- ✅ Personal storytelling content

---

### **3. Cassidy** (Professional Podcaster) ⭐ PODCASTING SPECIALIST

**Description:**
- Specifically designed for podcasting niche
- Confident, experienced tone with natural inflection
- Mimics veteran broadcaster
- Best for: Professional podcasts, news, brand content

**Voice ID:** `_____________________________`

**How to find:**
- Search: "Cassidy"
- Filter: Podcast, Professional
- Tags: Female, professional, broadcaster

**Use for:**
- ✅ Professional business podcasts
- ✅ News commentary
- ✅ Industry analysis
- ✅ Educational series

---

### **4. Adam Stone** (Late Night Radio) ⭐ STORYTELLING MASTER

**Description:**
- Middle-aged British voice with velvety, laid-back timbre
- Perfect for storytelling and audiobook narration
- Natural BBC Radio feel
- Best for: Audiobooks, documentaries, history

**Voice ID:** `_____________________________`

**How to find:**
- Search: "Adam Stone"
- Filter: Narration, Audiobook
- Tags: Male, British, storytelling

**Use for:**
- ✅ Reading aloud feature
- ✅ Audiobook-style narration
- ✅ Documentary podcasts
- ✅ Storytelling content

---

### **5. Mark** (Natural Conversation) ⭐ CASUAL KING

**Description:**
- Casual young-adult male voice
- Excels in "unscripted" sounding dialogue
- Perfect for spontaneous, authentic feel
- Best for: Casual podcasts, comedy, gaming

**Voice ID:** `_____________________________`

**How to find:**
- Search: "Mark"
- Filter: Conversational, Casual
- Tags: Male, young adult, natural

**Use for:**
- ✅ Casual podcast format
- ✅ Comedy shows
- ✅ Pop culture discussions
- ✅ Gaming content

---

## 🎯 DEFAULT VOICE COMBINATIONS

Once you have all IDs, use these combinations:

### **For AI Tutor:**
```
Primary (Female): Hope
Alternative (Male): Theo
Fallback: Cassidy
```

### **For Podcasts:**
```
Host 1 (Male): Theo
Host 2 (Female): Hope
Style: Natural conversation
```

### **For Professional Podcasts:**
```
Host 1: Cassidy
Host 2: Theo
Style: Professional but approachable
```

### **For Storytelling/Audiobooks:**
```
Narrator: Adam Stone
Style: Rich, immersive storytelling
```

### **For Casual Content:**
```
Host 1: Mark
Host 2: Hope
Style: Relaxed, authentic
```

---

## 📝 AFTER GETTING IDs

### **Step 1: Update Voice Library**

Open `lib/services/podcast/voice_library.dart` and add at the top:

```dart
// V3 Alpha Voice IDs (Replace with actual IDs)
const String _theoVoiceId = 'YOUR_THEO_ID_HERE';
const String _hopeVoiceId = 'YOUR_HOPE_ID_HERE';
const String _cassidyVoiceId = 'YOUR_CASSIDY_ID_HERE';
const String _adamStoneVoiceId = 'YOUR_ADAM_STONE_ID_HERE';
const String _markVoiceId = 'YOUR_MARK_ID_HERE';
```

### **Step 2: Follow Implementation Guide**

See: `🚀_V3_ALPHA_IMPLEMENTATION_GUIDE.md`

---

## 🆘 TROUBLESHOOTING

### **Can't Find Voice in Library?**

**Option 1: Use Alternative Names**
- Theo might be listed as "Theo - Conversational"
- Hope might be "Hope - Sultry"
- Try browsing categories: Podcast, Conversational

**Option 2: Filter by Tags**
- Use filters: Voice Type, Age, Accent
- Male/Female
- Young Adult/Middle Aged
- American/British

**Option 3: Contact ElevenLabs**
- These are premium voices from 2025
- They should be in Voice Library
- If not visible, contact support@elevenlabs.io

---

## 🔍 VERIFICATION

After obtaining IDs, verify they work:

```dart
// Test voice ID format
void testVoiceId(String voiceId) {
  // Voice IDs should be 29 characters
  assert(voiceId.length == 29, 'Invalid voice ID length');
  
  // Should contain alphanumeric characters
  final regex = RegExp(r'^[a-zA-Z0-9]+$');
  assert(regex.hasMatch(voiceId), 'Invalid voice ID format');
  
  print('✅ Voice ID valid: $voiceId');
}

// Test each voice
testVoiceId(_theoVoiceId);
testVoiceId(_hopeVoiceId);
testVoiceId(_cassidyVoiceId);
testVoiceId(_adamStoneVoiceId);
testVoiceId(_markVoiceId);
```

---

## 📊 VOICE ID FORMAT

ElevenLabs Voice IDs follow this format:

```
Example: 21m00Tcm4TlvDq8ikWAM
         ↑                   ↑
         29 characters total
         Alphanumeric only
         Case-sensitive
```

**Valid Examples:**
- `21m00Tcm4TlvDq8ikWAM` ✅
- `pNInz6obpgDQGcFmaJgB` ✅
- `EXAVITQu4vr4xnSDxMaL` ✅

**Invalid Examples:**
- `theo-voice-id` ❌ (too short, has dashes)
- `21m00Tcm4TlvDq8ikWAM1234` ❌ (too long)
- `21m00Tcm4Tlv Dq8ikWAM` ❌ (has space)

---

## ⚡ QUICK START CHECKLIST

- [ ] Log into ElevenLabs Voice Library
- [ ] Search for "Theo" → Copy voice ID
- [ ] Search for "Hope" → Copy voice ID
- [ ] Search for "Cassidy" → Copy voice ID
- [ ] Search for "Adam Stone" → Copy voice ID
- [ ] Search for "Mark" → Copy voice ID
- [ ] Verify all IDs are 29 characters
- [ ] Update `voice_library.dart` with IDs
- [ ] Follow `🚀_V3_ALPHA_IMPLEMENTATION_GUIDE.md`
- [ ] Test voices with preview
- [ ] Deploy to production

---

## 🎉 READY TO UPGRADE!

Once you have all 5 voice IDs:

1. ✅ You can upgrade AI Tutor to V3 Alpha
2. ✅ You can upgrade Podcasts to V3 Alpha
3. ✅ You can enable 99% human-like voices
4. ✅ You can use audio tags for realism
5. ✅ You'll have best AI voices available

**Total time to get IDs:** ~5 minutes  
**Total benefit:** 🚀🚀🚀 Massive quality improvement!

---

**Next:** After getting IDs, open `🚀_V3_ALPHA_IMPLEMENTATION_GUIDE.md` 📖

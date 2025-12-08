# 🎵 PODCAST BACKGROUND MUSIC - PLACEHOLDER GUIDE

## 📦 REQUIRED MUSIC FILES

This directory contains placeholders for podcast background music. You need to replace these with your own music files.

### 🎼 Music Mood Categories

The podcast feature supports 7 different music moods. Each mood should have AT LEAST one track named `track1.mp3`:

```
assets/music/
├── none/               # No music (empty folder - OK)
├── professional/
│   └── track1.mp3     ⚠️ REQUIRED - Corporate, business-like music
├── casual/
│   └── track1.mp3     ⚠️ REQUIRED - Light, friendly background music
├── energetic/
│   └── track1.mp3     ⚠️ REQUIRED - Upbeat, dynamic music
├── calm/
│   └── track1.mp3     ⚠️ REQUIRED - Relaxing, meditative music
├── educational/
│   └── track1.mp3     ⚠️ REQUIRED - Learning-focused music
├── storytelling/
│   └── track1.mp3     ⚠️ REQUIRED - Narrative, dramatic music
└── conversational/
    └── track1.mp3     ⚠️ REQUIRED - Chat-style background music
```

---

## 🎯 MUSIC SPECIFICATIONS

### Technical Requirements
- **Format**: MP3 (128kbps minimum, 192kbps recommended)
- **Duration**: 3-5 minutes minimum (will loop if needed)
- **Stereo**: Yes (stereo mixing)
- **Sample Rate**: 44.1 kHz or 48 kHz
- **Volume**: Normalized to -18 LUFS (music should be background, not foreground)

### Creative Requirements
- **Instrumental Only**: No vocals (will compete with podcast voices)
- **Loopable**: Music should fade well and loop seamlessly
- **Non-Distracting**: Subtle, supportive, not attention-grabbing
- **Copyright**: You MUST own rights or have proper license

---

## 📝 MOOD DESCRIPTIONS & RECOMMENDATIONS

### 1. Professional (Default)
**Use Case**: Business podcasts, corporate content, interviews  
**Style**: Corporate, clean, confident  
**Tempo**: Moderate (90-110 BPM)  
**Instruments**: Piano, strings, light percussion  
**Mood**: Trustworthy, authoritative, polished  
**Examples**: Corporate presentation music, business background tracks

### 2. Casual
**Use Case**: Friendly chats, lifestyle content, personal stories  
**Style**: Light, friendly, approachable  
**Tempo**: Moderate (100-120 BPM)  
**Instruments**: Acoustic guitar, ukulele, light synth  
**Mood**: Warm, inviting, comfortable  
**Examples**: Coffee shop ambiance, casual conversation music

### 3. Energetic
**Use Case**: Motivational content, sports, tech reviews  
**Style**: Upbeat, dynamic, exciting  
**Tempo**: Fast (120-140 BPM)  
**Instruments**: Electronic beats, synth, drums  
**Mood**: Exciting, motivating, action-oriented  
**Examples**: Workout music, tech showcase tracks

### 4. Calm
**Use Case**: Meditation, wellness, relaxation content  
**Style**: Soothing, peaceful, zen  
**Tempo**: Slow (60-80 BPM)  
**Instruments**: Ambient pads, gentle piano, nature sounds  
**Mood**: Relaxing, meditative, tranquil  
**Examples**: Spa music, meditation backgrounds

### 5. Educational
**Use Case**: Tutorials, lectures, how-to content  
**Style**: Focused, clear, intelligent  
**Tempo**: Moderate (90-110 BPM)  
**Instruments**: Minimal piano, soft strings, light ambient  
**Mood**: Concentrating, thoughtful, academic  
**Examples**: Study music, classroom backgrounds

### 6. Storytelling
**Use Case**: Narrative podcasts, fiction, documentaries  
**Style**: Dramatic, cinematic, emotional  
**Tempo**: Variable (slow builds)  
**Instruments**: Orchestral strings, piano, ambient layers  
**Mood**: Engaging, emotional, cinematic  
**Examples**: Film scores, documentary music

### 7. Conversational
**Use Case**: Interviews, discussions, debates  
**Style**: Neutral, supportive, non-intrusive  
**Tempo**: Moderate (95-115 BPM)  
**Instruments**: Minimal ambient, subtle pads  
**Mood**: Supportive, balanced, conversational  
**Examples**: Talk show backgrounds, interview music

---

## 🎵 WHERE TO GET ROYALTY-FREE MUSIC

### Free Sources (with attribution)
1. **YouTube Audio Library** - https://www.youtube.com/audiolibrary
   - Free, high-quality, various genres
   - Some require attribution

2. **Incompetech** - https://incompetech.com/music/
   - Kevin MacLeod's royalty-free music
   - Requires attribution

3. **Free Music Archive** - https://freemusicarchive.org/
   - Curated free music
   - Check license for each track

### Paid Sources (no attribution)
1. **Epidemic Sound** - https://www.epidemicsound.com/
   - $15-30/month
   - Professional quality, podcast-focused

2. **Artlist** - https://artlist.io/
   - $9.99/month
   - High-quality instrumental tracks

3. **AudioJungle** - https://audiojungle.net/
   - Pay per track ($5-50)
   - One-time purchase

### AI-Generated (no attribution, cheap)
1. **Mubert** - https://mubert.com/
   - AI-generated royalty-free music
   - $14/month

2. **Soundraw** - https://soundraw.io/
   - AI music generation
   - $16.99/month

---

## 📤 UPLOADING TO FIREBASE STORAGE

Once you have your music files, upload them to Firebase Storage:

### Option 1: Firebase Console (Easiest)
1. Go to Firebase Console: https://console.firebase.google.com/
2. Select your FLAIRE project
3. Navigate to "Storage" in left sidebar
4. Create folder structure:
   ```
   /music/
   ├── professional/track1.mp3
   ├── casual/track1.mp3
   ├── energetic/track1.mp3
   ├── calm/track1.mp3
   ├── educational/track1.mp3
   ├── storytelling/track1.mp3
   └── conversational/track1.mp3
   ```
5. Upload each `track1.mp3` to its respective folder
6. Set read permissions to public (or authenticated users only)

### Option 2: Using Firebase CLI
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login to Firebase
firebase login

# Upload music files
firebase storage:upload assets/music/professional/track1.mp3 /music/professional/track1.mp3
firebase storage:upload assets/music/casual/track1.mp3 /music/casual/track1.mp3
firebase storage:upload assets/music/energetic/track1.mp3 /music/energetic/track1.mp3
firebase storage:upload assets/music/calm/track1.mp3 /music/calm/track1.mp3
firebase storage:upload assets/music/educational/track1.mp3 /music/educational/track1.mp3
firebase storage:upload assets/music/storytelling/track1.mp3 /music/storytelling/track1.mp3
firebase storage:upload assets/music/conversational/track1.mp3 /music/conversational/track1.mp3
```

### Option 3: Programmatically (using the app)
The `AudioMixingService` has an `uploadBackgroundMusic()` method:

```dart
final audioMixingService = AudioMixingService();

await audioMixingService.uploadBackgroundMusic(
  musicFile: File('/path/to/your/track.mp3'),
  mood: MusicMood.professional,
  trackName: 'track1',
);
```

---

## 🔊 SOUND EFFECTS (Optional)

In addition to background music, you can add sound effects:

```
assets/sfx/
├── transition.mp3    # Chapter transitions (1-2 seconds)
├── ding.mp3         # Emphasis points (0.5 seconds)
├── question.mp3     # Question markers (1 second)
├── success.mp3      # Achievement sounds (1-2 seconds)
└── silence_1s.mp3   # 1-second silence for pauses
```

Upload these to Firebase Storage at `/sfx/` path.

---

## ⚙️ AUDIO PROCESSING SETTINGS

The app uses these default settings (configured in `AudioMixingService`):

```dart
// Music volume (0.0 - 1.0)
musicVolume: 0.15  // 15% of podcast voice volume

// Fade in/out
fadeInOut: true    // Smooth fade at start/end

// Music loop
// Music automatically loops if podcast is longer than track

// Normalization
// Output is normalized to -16 LUFS for consistent volume
```

You can adjust these in the service if needed.

---

## ✅ TESTING CHECKLIST

After uploading music files:

1. [ ] Test each mood in podcast generator
2. [ ] Verify music loops properly for long podcasts
3. [ ] Check volume balance (voice should be primary, music background)
4. [ ] Test fade in/out at start/end
5. [ ] Verify no copyright claims on generated podcasts
6. [ ] Test on multiple devices (iOS, Android, Web)

---

## 🚨 IMPORTANT NOTES

### Copyright Warning
- **YOU** are responsible for music licensing
- Even "royalty-free" may require attribution
- Read license terms carefully
- Keep proof of license/purchase
- AI-generated music is generally safe

### Volume Guidelines
- Music should be **subtle background**
- Voice should always be primary (at least 5x louder)
- Default 15% volume is tested and recommended
- Too loud music = listener fatigue

### File Size
- Keep tracks under 5MB each
- Longer tracks = larger storage costs
- 3-5 minutes is optimal (will loop)
- Lower bitrate (128kbps) is acceptable for background music

---

## 📊 FIREBASE STORAGE STRUCTURE

Final Firebase Storage structure:

```
/music/
├── none/                    (empty - no music)
├── professional/
│   ├── track1.mp3          (required)
│   ├── track2.mp3          (optional)
│   └── track3.mp3          (optional)
├── casual/
│   └── track1.mp3          (required)
├── energetic/
│   └── track1.mp3          (required)
├── calm/
│   └── track1.mp3          (required)
├── educational/
│   └── track1.mp3          (required)
├── storytelling/
│   └── track1.mp3          (required)
└── conversational/
    └── track1.mp3          (required)

/sfx/                       (optional sound effects)
├── transition.mp3
├── ding.mp3
├── question.mp3
├── success.mp3
└── silence_1s.mp3
```

---

## 🎯 QUICK START RECOMMENDATIONS

If you're just starting, get these 3 tracks first:

1. **Professional** - Use for most podcasts (default)
2. **Casual** - Use for friendly content
3. **Energetic** - Use for exciting content

The other moods can be added later as needed.

---

## 📞 SUPPORT

If you have issues:
1. Check Firebase Console → Storage to verify uploads
2. Check Firebase Storage Rules (should allow reads)
3. Test with Firebase Storage emulator locally first
4. Verify file paths match exactly: `/music/{mood}/track1.mp3`

---

**Generated**: December 7, 2025  
**Project**: FLAIRE Podcast Feature  
**Status**: READY FOR MUSIC UPLOADS 🎵  

**Next Step**: Upload your music files to Firebase Storage!

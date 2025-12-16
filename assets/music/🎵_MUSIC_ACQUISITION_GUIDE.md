# 🎵 Background Music Acquisition Guide

This guide provides **free, royalty-free sources** where you can download professional background music for your podcast system.

---

## 📋 Quick Reference: What You Need

| Mood | Characteristics | Duration | Format |
|------|----------------|----------|--------|
| **Professional** | Corporate, clean, motivating | 3-5 min | MP3, 128-192 kbps |
| **Casual** | Relaxed, friendly, upbeat | 3-5 min | MP3, 128-192 kbps |
| **Energetic** | Fast-paced, exciting, dynamic | 3-5 min | MP3, 128-192 kbps |
| **Calm** | Peaceful, ambient, soothing | 3-5 min | MP3, 128-192 kbps |
| **Educational** | Thoughtful, clear, focused | 3-5 min | MP3, 128-192 kbps |
| **Storytelling** | Narrative, emotional, engaging | 3-5 min | MP3, 128-192 kbps |
| **Conversational** | Light, friendly, background | 3-5 min | MP3, 128-192 kbps |

---

## 🎹 FREE Royalty-Free Music Sources

### 1. **YouTube Audio Library** (Recommended - 100% Free)
- **URL**: https://studio.youtube.com/channel/UC/music
- **License**: Free to use, even commercially
- **Quality**: High-quality, professionally produced
- **Search Tips**:
  - Professional: Search "corporate", "business", "uplifting"
  - Casual: Search "happy", "upbeat", "acoustic"
  - Energetic: Search "energetic", "electronic", "upbeat"
  - Calm: Search "ambient", "relaxing", "peaceful"
  - Educational: Search "background", "minimal", "focus"
  - Storytelling: Search "cinematic", "emotional", "orchestral"
  - Conversational: Search "light", "acoustic", "background"

**How to Download:**
1. Go to YouTube Studio → Audio Library
2. Filter by mood/genre
3. Click download icon
4. Rename to match folder structure

---

### 2. **Incompetech by Kevin MacLeod**
- **URL**: https://incompetech.com/music/royalty-free/
- **License**: Free with attribution (optional paid license)
- **Quality**: Excellent variety, professional
- **Recommended Tracks by Mood**:

```
Professional:
  - "Corporate Motivational"
  - "Upbeat Party"
  - "Carefree"

Casual:
  - "Happy Alley"
  - "Bossa Antigua"
  - "Wallpaper"

Energetic:
  - "Exciting Trailer"
  - "Electrodoodle"
  - "Hyperfun"

Calm:
  - "Meditation"
  - "Peaceful"
  - "Dreamy Flashback"

Educational:
  - "Thinking Music"
  - "Clarity"
  - "Pixelland"

Storytelling:
  - "Epic Adventure"
  - "Enchanted Journey"
  - "Determination"

Conversational:
  - "Light Awash"
  - "Parting of the Ways"
  - "Wallpaper"
```

---

### 3. **Free Music Archive (FMA)**
- **URL**: https://freemusicarchive.org/
- **License**: Various Creative Commons licenses (check each track)
- **Quality**: Wide variety, curated collections
- **Search by Genre**: Ambient, Electronic, Instrumental

---

### 4. **Pixabay Music**
- **URL**: https://pixabay.com/music/
- **License**: Free for commercial use, no attribution required
- **Quality**: Growing library, good variety
- **Easy Search**: Browse by mood directly

---

### 5. **Bensound**
- **URL**: https://www.bensound.com/
- **License**: Free with attribution (or paid license $5-20)
- **Quality**: High-quality, modern tracks
- **Good For**: Professional, Corporate, Upbeat moods

---

### 6. **Uppbeat** (YouTube Creators)
- **URL**: https://uppbeat.io/
- **License**: Free for YouTube/content creators
- **Quality**: Modern, trending sounds
- **Note**: Check license if using outside YouTube

---

## 🔧 Step-by-Step Download & Setup

### Option A: Manual Download (Recommended)

```bash
# 1. Create a temporary download folder
mkdir -p ~/Downloads/podcast-music

# 2. Download tracks from sources above
# Save them as: professional.mp3, casual.mp3, etc.

# 3. Convert to proper format (if needed)
# Install ffmpeg first: sudo apt install ffmpeg

# Convert all files to correct format
for file in ~/Downloads/podcast-music/*.mp3; do
  filename=$(basename "$file" .mp3)
  ffmpeg -i "$file" -codec:a libmp3lame -b:a 128k \
    -ar 44100 -ac 2 "$filename-converted.mp3"
done

# 4. Rename to track1.mp3 for each mood
mv ~/Downloads/podcast-music/professional-converted.mp3 \
   /home/kali/Desktop/FLAIREmm/assets/music/professional/track1.mp3

mv ~/Downloads/podcast-music/casual-converted.mp3 \
   /home/kali/Desktop/FLAIREmm/assets/music/casual/track1.mp3

# ... repeat for all 7 moods

# 5. Verify files
ls -lh /home/kali/Desktop/FLAIREmm/assets/music/*/track1.mp3
```

---

### Option B: Use AI Music Generator (Free tier)

#### **Mubert** (AI-Generated Music)
- **URL**: https://mubert.com/
- **License**: Free tier available
- **How to use**:
  1. Select mood/genre
  2. Set duration (3-5 minutes)
  3. Generate track
  4. Download MP3

#### **Soundraw** (AI Music Creator)
- **URL**: https://soundraw.io/
- **License**: Free tier with attribution
- **How to use**:
  1. Pick mood, instruments, tempo
  2. AI generates custom track
  3. Download for free

---

## 📤 Upload to Firebase Storage

After downloading the music files:

### Method 1: Firebase Console (GUI)
```
1. Go to Firebase Console → Storage
2. Create folder: music/
3. Inside music/, create 7 subfolders:
   - professional/
   - casual/
   - energetic/
   - calm/
   - educational/
   - storytelling/
   - conversational/
4. Upload track1.mp3 to each folder
```

### Method 2: Firebase CLI (Recommended)
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Set project
firebase use YOUR_PROJECT_ID

# Upload all files at once
cd /home/kali/Desktop/FLAIREmm/assets/music

# Upload each mood folder
firebase storage:upload professional/track1.mp3 \
  --path music/professional/track1.mp3

firebase storage:upload casual/track1.mp3 \
  --path music/casual/track1.mp3

firebase storage:upload energetic/track1.mp3 \
  --path music/energetic/track1.mp3

firebase storage:upload calm/track1.mp3 \
  --path music/calm/track1.mp3

firebase storage:upload educational/track1.mp3 \
  --path music/educational/track1.mp3

firebase storage:upload storytelling/track1.mp3 \
  --path music/storytelling/track1.mp3

firebase storage:upload conversational/track1.mp3 \
  --path music/conversational/track1.mp3
```

### Method 3: gsutil (Google Cloud SDK)
```bash
# Upload entire music folder
gsutil -m cp -r /home/kali/Desktop/FLAIREmm/assets/music/* \
  gs://YOUR_PROJECT_ID.appspot.com/music/
```

---

## ✅ Verification Checklist

After uploading, verify:

```bash
# Check if files are accessible
curl -I "https://firebasestorage.googleapis.com/v0/b/YOUR_PROJECT_ID.appspot.com/o/music%2Fprofessional%2Ftrack1.mp3?alt=media"

# Should return: HTTP 200 OK
```

In Firebase Console:
- [ ] All 7 folders created in Storage
- [ ] Each folder contains track1.mp3
- [ ] File sizes: 2-5 MB each
- [ ] Files are publicly readable (check rules)
- [ ] CORS configured for audio streaming

---

## 🎯 Recommended Specific Tracks

Based on the moods, here are **exact track recommendations** from free sources:

### YouTube Audio Library:
1. **Professional**: "Inspiring Corporate" by Rafael Krux
2. **Casual**: "Happy Alley" by Kevin MacLeod
3. **Energetic**: "Electrodoodle" by Kevin MacLeod
4. **Calm**: "Meditation Impromptu 02" by Kevin MacLeod
5. **Educational**: "Pixel Peeker Polka – slower" by Kevin MacLeod
6. **Storytelling**: "Enchanted Journey" by Kevin MacLeod
7. **Conversational**: "Wallpaper" by Kevin MacLeod

### Incompetech Direct Links:
```
Professional:
https://incompetech.com/music/royalty-free/music.html?keywords=corporate

Calm:
https://incompetech.com/music/royalty-free/music.html?keywords=meditation

Energetic:
https://incompetech.com/music/royalty-free/music.html?keywords=energetic
```

---

## 🎼 Quick Start Script

Here's a complete script to download, convert, and prepare files:

```bash
#!/bin/bash

# Quick Music Setup Script
MUSIC_DIR="/home/kali/Desktop/FLAIREmm/assets/music"

echo "🎵 Podcast Music Setup Script"
echo "================================"
echo ""
echo "This script will help you set up background music."
echo ""
echo "Step 1: Download music files manually from:"
echo "  - https://studio.youtube.com/channel/UC/music"
echo "  - https://incompetech.com/music/royalty-free/"
echo ""
echo "Step 2: Save them to ~/Downloads/podcast-music/"
echo "  Name them: professional.mp3, casual.mp3, etc."
echo ""
read -p "Press Enter when files are downloaded..."

# Check if files exist
if [ ! -d ~/Downloads/podcast-music ]; then
  echo "❌ Error: ~/Downloads/podcast-music/ not found"
  exit 1
fi

echo ""
echo "Step 3: Converting and copying files..."

MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

for mood in "${MOODS[@]}"; do
  if [ -f ~/Downloads/podcast-music/$mood.mp3 ]; then
    echo "  ✅ Processing $mood.mp3..."
    
    # Convert to proper format
    ffmpeg -i ~/Downloads/podcast-music/$mood.mp3 \
      -codec:a libmp3lame -b:a 128k -ar 44100 -ac 2 \
      "$MUSIC_DIR/$mood/track1.mp3" -y -loglevel quiet
    
    echo "     → Saved to $MUSIC_DIR/$mood/track1.mp3"
  else
    echo "  ⚠️  Missing: $mood.mp3"
  fi
done

echo ""
echo "✅ Music setup complete!"
echo ""
echo "Files ready at:"
ls -lh "$MUSIC_DIR"/*/track1.mp3

echo ""
echo "Next step: Upload to Firebase Storage"
echo "Run: firebase storage:upload ..."
```

Save as `setup-music.sh` and run:
```bash
chmod +x setup-music.sh
./setup-music.sh
```

---

## 📞 Need Help?

If you need assistance:
1. Check the main guide: `README_MUSIC_SETUP.md`
2. Verify file formats with: `file track1.mp3`
3. Test audio playback: `ffplay track1.mp3`
4. Check Firebase Storage rules are deployed

---

## 🎯 Quick Summary

**What you need to do:**
1. ✅ Visit YouTube Audio Library or Incompetech
2. ✅ Download 7 instrumental tracks (one per mood)
3. ✅ Convert to MP3, 128 kbps, 44.1 kHz (if needed)
4. ✅ Rename to `track1.mp3`
5. ✅ Place in respective mood folders
6. ✅ Upload to Firebase Storage at `/music/{mood}/track1.mp3`
7. ✅ Test in podcast generator

**Total time**: 30-45 minutes  
**Cost**: $0 (100% free)

---

**Ready to deploy your professional podcast system!** 🎙️🚀

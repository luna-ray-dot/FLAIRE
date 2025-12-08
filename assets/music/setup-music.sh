#!/bin/bash

# 🎵 Podcast Background Music Setup Script
# Automates downloading, converting, and preparing music files

set -e

MUSIC_DIR="/home/kali/Desktop/FLAIREmm/assets/music"
DOWNLOAD_DIR="$HOME/Downloads/podcast-music"

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  🎵 Podcast Background Music Setup Script                      ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Check if ffmpeg is installed
if ! command -v ffmpeg &> /dev/null; then
    echo "❌ Error: ffmpeg is not installed"
    echo "Install it with: sudo apt install ffmpeg"
    exit 1
fi

echo "✅ ffmpeg found"
echo ""

# Create download directory
mkdir -p "$DOWNLOAD_DIR"

echo "📋 SETUP INSTRUCTIONS"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "You need to download 7 instrumental music tracks (one per mood)."
echo ""
echo "🎹 FREE SOURCES:"
echo "  1. YouTube Audio Library: https://studio.youtube.com/channel/UC/music"
echo "  2. Incompetech: https://incompetech.com/music/royalty-free/"
echo "  3. Pixabay Music: https://pixabay.com/music/"
echo ""
echo "📂 REQUIRED FILES (save to: $DOWNLOAD_DIR)"
echo "  1. professional.mp3  - Corporate, motivating"
echo "  2. casual.mp3        - Relaxed, friendly"
echo "  3. energetic.mp3     - Fast-paced, exciting"
echo "  4. calm.mp3          - Peaceful, ambient"
echo "  5. educational.mp3   - Thoughtful, focused"
echo "  6. storytelling.mp3  - Narrative, emotional"
echo "  7. conversational.mp3 - Light, background"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo ""

# Ask user if files are ready
read -p "Have you downloaded all 7 files? (y/n): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "ℹ️  No problem! Download the files first, then run this script again."
    echo "Run: ./setup-music.sh"
    exit 0
fi

echo ""
echo "🔍 Checking downloaded files..."
echo ""

MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")
MISSING_FILES=()

for mood in "${MOODS[@]}"; do
    if [ -f "$DOWNLOAD_DIR/$mood.mp3" ]; then
        SIZE=$(du -h "$DOWNLOAD_DIR/$mood.mp3" | cut -f1)
        echo "  ✅ Found $mood.mp3 ($SIZE)"
    else
        echo "  ❌ Missing $mood.mp3"
        MISSING_FILES+=("$mood.mp3")
    fi
done

if [ ${#MISSING_FILES[@]} -gt 0 ]; then
    echo ""
    echo "❌ Error: Missing files: ${MISSING_FILES[*]}"
    echo "Please download all 7 files first."
    exit 1
fi

echo ""
echo "✅ All files found!"
echo ""
echo "🔄 Converting and preparing files..."
echo "   (This may take 2-3 minutes)"
echo ""

# Process each mood
for mood in "${MOODS[@]}"; do
    echo "  🎵 Processing $mood.mp3..."
    
    # Convert to proper format (128 kbps, 44.1 kHz, stereo)
    ffmpeg -i "$DOWNLOAD_DIR/$mood.mp3" \
        -codec:a libmp3lame \
        -b:a 128k \
        -ar 44100 \
        -ac 2 \
        "$MUSIC_DIR/$mood/track1.mp3" \
        -y -loglevel error
    
    if [ $? -eq 0 ]; then
        SIZE=$(du -h "$MUSIC_DIR/$mood/track1.mp3" | cut -f1)
        echo "     ✅ Saved to $mood/track1.mp3 ($SIZE)"
    else
        echo "     ❌ Error converting $mood.mp3"
    fi
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  ✅ MUSIC SETUP COMPLETE!                                      ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📂 Files created:"
ls -lh "$MUSIC_DIR"/*/track1.mp3 | awk '{print "  " $9 " (" $5 ")"}'
echo ""
echo "📤 NEXT STEP: Upload to Firebase Storage"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "Option 1: Firebase Console (GUI)"
echo "  1. Go to Firebase Console → Storage"
echo "  2. Create folder structure: music/professional/, music/casual/, etc."
echo "  3. Upload track1.mp3 to each folder"
echo ""
echo "Option 2: Firebase CLI (Recommended)"
echo "  firebase storage:upload professional/track1.mp3 --path music/professional/track1.mp3"
echo "  firebase storage:upload casual/track1.mp3 --path music/casual/track1.mp3"
echo "  firebase storage:upload energetic/track1.mp3 --path music/energetic/track1.mp3"
echo "  firebase storage:upload calm/track1.mp3 --path music/calm/track1.mp3"
echo "  firebase storage:upload educational/track1.mp3 --path music/educational/track1.mp3"
echo "  firebase storage:upload storytelling/track1.mp3 --path music/storytelling/track1.mp3"
echo "  firebase storage:upload conversational/track1.mp3 --path music/conversational/track1.mp3"
echo ""
echo "Option 3: Upload all at once (see 🎵_MUSIC_ACQUISITION_GUIDE.md)"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "🎉 Your podcast system is ready for production!"
echo ""

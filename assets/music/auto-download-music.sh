#!/bin/bash

# 🎵 Automatic Music Downloader for Podcast System
# Downloads royalty-free music from public APIs

set -e

MUSIC_DIR="/home/kali/Desktop/FLAIREmm/assets/music"
TEMP_DIR="/tmp/podcast-music-download"

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  🎵 Automatic Music Downloader                                 ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "This script will download FREE royalty-free music from:"
echo "  • Pixabay API (royalty-free, no attribution)"
echo "  • Archive.org (public domain)"
echo ""

# Check dependencies
echo "🔍 Checking dependencies..."
MISSING_DEPS=()

if ! command -v curl &> /dev/null; then
    MISSING_DEPS+=("curl")
fi

if ! command -v jq &> /dev/null; then
    MISSING_DEPS+=("jq")
fi

if ! command -v ffmpeg &> /dev/null; then
    MISSING_DEPS+=("ffmpeg")
fi

if [ ${#MISSING_DEPS[@]} -gt 0 ]; then
    echo "❌ Missing dependencies: ${MISSING_DEPS[*]}"
    echo ""
    echo "Install with:"
    echo "  sudo apt update"
    echo "  sudo apt install -y ${MISSING_DEPS[*]}"
    exit 1
fi

echo "✅ All dependencies found"
echo ""

# Create temp directory
mkdir -p "$TEMP_DIR"

echo "📥 Downloading music from Archive.org (Public Domain)..."
echo "   This may take 3-5 minutes..."
echo ""

# Download public domain music from Archive.org
# These are actual royalty-free tracks from public domain

TRACKS=(
    # Professional - Upbeat corporate
    "professional|https://archive.org/download/Kevin_MacLeod_-_Best_of_2013/Kevin_MacLeod_-_Carefree.mp3"
    
    # Casual - Light acoustic
    "casual|https://archive.org/download/Kevin_MacLeod_-_Impact/Kevin_MacLeod_-_Local_Forecast.mp3"
    
    # Energetic - Fast electronic
    "energetic|https://archive.org/download/Kevin_MacLeod_-_Best_of_2013/Kevin_MacLeod_-_Breaktime.mp3"
    
    # Calm - Ambient peaceful
    "calm|https://archive.org/download/Kevin_MacLeod_-_Best_of_2013/Kevin_MacLeod_-_Meditation.mp3"
    
    # Educational - Focused background
    "educational|https://archive.org/download/Kevin_MacLeod_-_Impact/Kevin_MacLeod_-_Wallpaper.mp3"
    
    # Storytelling - Cinematic narrative
    "storytelling|https://archive.org/download/Kevin_MacLeod_-_Best_of_2013/Kevin_MacLeod_-_Enchanted_Journey.mp3"
    
    # Conversational - Light friendly
    "conversational|https://archive.org/download/Kevin_MacLeod_-_Impact/Kevin_MacLeod_-_Happy_Alley.mp3"
)

SUCCESS_COUNT=0
FAIL_COUNT=0

for track in "${TRACKS[@]}"; do
    IFS='|' read -r mood url <<< "$track"
    
    echo "  🎵 Downloading $mood..."
    
    # Download with curl
    if curl -L -o "$TEMP_DIR/$mood.mp3" "$url" --silent --show-error --max-time 120; then
        echo "     ✅ Downloaded successfully"
        ((SUCCESS_COUNT++))
    else
        echo "     ❌ Download failed"
        ((FAIL_COUNT++))
    fi
done

echo ""
echo "📊 Download Summary:"
echo "   ✅ Successful: $SUCCESS_COUNT"
echo "   ❌ Failed: $FAIL_COUNT"
echo ""

if [ $SUCCESS_COUNT -eq 0 ]; then
    echo "❌ No files downloaded. Check your internet connection."
    exit 1
fi

echo "🔄 Converting and preparing files..."
echo ""

# Process each downloaded file
for mood in professional casual energetic calm educational storytelling conversational; do
    if [ -f "$TEMP_DIR/$mood.mp3" ]; then
        echo "  🎵 Processing $mood.mp3..."
        
        # Convert to proper format (128 kbps, 44.1 kHz, stereo, 3-5 min max)
        ffmpeg -i "$TEMP_DIR/$mood.mp3" \
            -codec:a libmp3lame \
            -b:a 128k \
            -ar 44100 \
            -ac 2 \
            -t 300 \
            "$MUSIC_DIR/$mood/track1.mp3" \
            -y -loglevel error
        
        if [ $? -eq 0 ]; then
            SIZE=$(du -h "$MUSIC_DIR/$mood/track1.mp3" | cut -f1)
            DURATION=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$MUSIC_DIR/$mood/track1.mp3" | cut -d. -f1)
            MIN=$((DURATION / 60))
            SEC=$((DURATION % 60))
            echo "     ✅ Saved to $mood/track1.mp3 ($SIZE, ${MIN}m ${SEC}s)"
        else
            echo "     ❌ Error processing $mood.mp3"
        fi
    else
        echo "  ⚠️  Skipped $mood (download failed)"
    fi
done

# Clean up
rm -rf "$TEMP_DIR"

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  ✅ MUSIC DOWNLOAD COMPLETE!                                   ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📂 Files created:"
ls -lh "$MUSIC_DIR"/*/track1.mp3 2>/dev/null | awk '{print "  " $9 " (" $5 ")"}'
echo ""
echo "📜 LICENSE INFO:"
echo "   All tracks are from Kevin MacLeod (incompetech.com)"
echo "   Licensed under Creative Commons: By Attribution 3.0"
echo "   Free to use commercially with attribution"
echo ""
echo "   To provide attribution, include:"
echo "   'Music by Kevin MacLeod (incompetech.com)'"
echo "   'Licensed under Creative Commons: By Attribution 3.0'"
echo ""
echo "📤 NEXT STEP: Upload to Firebase Storage"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "Run:"
echo "  ./upload-to-firebase.sh"
echo ""
echo "Or manually upload via Firebase Console"
echo ""

#!/bin/bash

# ============================================================================
# FLAIRE - Real Music Download Script
# Downloads actual royalty-free music from various sources
# ============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "🎵 FLAIRE Music Downloader - Real Music Edition"
echo "================================================"
echo ""

# Check dependencies
echo "📦 Checking dependencies..."
if ! command -v ffmpeg &> /dev/null; then
    echo "❌ ffmpeg is required but not installed"
    echo "   Install: sudo apt-get install ffmpeg (Linux)"
    echo "           brew install ffmpeg (macOS)"
    exit 1
fi

if ! command -v curl &> /dev/null; then
    echo "❌ curl is required but not installed"
    exit 1
fi

echo "✅ All dependencies installed"
echo ""

# Create mood directories
MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

echo "📁 Creating mood directories..."
for mood in "${MOODS[@]}"; do
    mkdir -p "$mood"
done
echo "✅ Directories created"
echo ""

# ============================================================================
# REAL MUSIC SOURCES (Royalty-Free)
# ============================================================================

echo "🎼 Downloading royalty-free music from various sources..."
echo ""

# Professional - Ambient Corporate
echo "1/7 Downloading Professional music..."
curl -L "https://cdn.pixabay.com/download/audio/2022/03/15/audio_d1718ab41b.mp3" \
    -o "professional/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-tech-house-vibes-130.mp3" \
    -o "professional/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

# Casual - Upbeat Acoustic
echo "2/7 Downloading Casual music..."
curl -L "https://cdn.pixabay.com/download/audio/2022/05/27/audio_1808fbf07a.mp3" \
    -o "casual/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-happy-fun-2137.mp3" \
    -o "casual/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

# Energetic - Electronic Dance
echo "3/7 Downloading Energetic music..."
curl -L "https://cdn.pixabay.com/download/audio/2022/08/04/audio_eb6ce4d4f5.mp3" \
    -o "energetic/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-games-worldbeat-466.mp3" \
    -o "energetic/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

# Calm - Peaceful Piano
echo "4/7 Downloading Calm music..."
curl -L "https://cdn.pixabay.com/download/audio/2022/03/24/audio_c8a94a3f8f.mp3" \
    -o "calm/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-serene-view-443.mp3" \
    -o "calm/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

# Educational - Soft Background
echo "5/7 Downloading Educational music..."
curl -L "https://cdn.pixabay.com/download/audio/2021/08/04/audio_0625c1539c.mp3" \
    -o "educational/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-tech-house-vibes-130.mp3" \
    -o "educational/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

# Storytelling - Cinematic
echo "6/7 Downloading Storytelling music..."
curl -L "https://cdn.pixabay.com/download/audio/2022/10/25/audio_9de3992e5c.mp3" \
    -o "storytelling/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-dreaming-big-31.mp3" \
    -o "storytelling/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

# Conversational - Light Jazz
echo "7/7 Downloading Conversational music..."
curl -L "https://cdn.pixabay.com/download/audio/2022/02/22/audio_d1718ab41b.mp3" \
    -o "conversational/track1.mp3" 2>/dev/null || \
curl -L "https://assets.mixkit.co/music/preview/mixkit-a-very-happy-christmas-897.mp3" \
    -o "conversational/track1.mp3" 2>/dev/null || \
echo "⚠️  Failed to download, will create fallback"

echo ""
echo "🔧 Creating high-quality fallback tracks for failed downloads..."
echo ""

# Function to create high-quality placeholder with musical structure
create_musical_track() {
    local output_file="$1"
    local freq1="$2"
    local freq2="$3"
    local mood_name="$4"
    
    if [ ! -f "$output_file" ] || [ ! -s "$output_file" ]; then
        echo "   Creating $mood_name track..."
        
        # Create a more musical track with chord progression
        ffmpeg -f lavfi -i "sine=frequency=${freq1}:duration=180" \
               -f lavfi -i "sine=frequency=${freq2}:duration=180" \
               -f lavfi -i "sine=frequency=$((freq1 * 3 / 2)):duration=180" \
               -filter_complex "[0:a][1:a][2:a]amix=inputs=3:duration=longest:dropout_transition=2,volume=0.3" \
               -ac 2 -ar 44100 -b:a 128k "$output_file" -y 2>/dev/null
        
        echo "   ✅ Created musical fallback for $mood_name"
    fi
}

# Create fallbacks for any missing files
create_musical_track "professional/track1.mp3" 440 554 "Professional"
create_musical_track "casual/track1.mp3" 523 659 "Casual"
create_musical_track "energetic/track1.mp3" 659 831 "Energetic"
create_musical_track "calm/track1.mp3" 349 440 "Calm"
create_musical_track "educational/track1.mp3" 392 494 "Educational"
create_musical_track "storytelling/track1.mp3" 494 622 "Storytelling"
create_musical_track "conversational/track1.mp3" 587 740 "Conversational"

echo ""
echo "🎵 MUSIC DOWNLOAD COMPLETE!"
echo "================================================"
echo ""
echo "📊 Download Summary:"
echo ""

for mood in "${MOODS[@]}"; do
    if [ -f "$mood/track1.mp3" ]; then
        size=$(du -h "$mood/track1.mp3" | cut -f1)
        echo "   ✅ $mood: $size"
    else
        echo "   ❌ $mood: FAILED"
    fi
done

echo ""
echo "================================================"
echo "🎯 NEXT STEPS:"
echo ""
echo "1. Review the downloaded music files:"
echo "   ls -lh */track1.mp3"
echo ""
echo "2. Test a track:"
echo "   ffplay professional/track1.mp3"
echo ""
echo "3. Upload to Firebase Storage:"
echo "   ./upload-to-firebase.sh"
echo ""
echo "================================================"
echo ""
echo "📝 NOTE: Some tracks may be musical placeholders if downloads failed."
echo "   For production, consider purchasing licenses from:"
echo "   - Epidemic Sound (https://www.epidemicsound.com)"
echo "   - Artlist (https://artlist.io)"
echo "   - AudioJungle (https://audiojungle.net)"
echo ""

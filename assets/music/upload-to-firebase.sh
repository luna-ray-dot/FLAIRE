#!/bin/bash

# 🚀 Quick Firebase Upload Script for Podcast Music
# Uploads all 7 background music tracks to Firebase Storage

set -e

MUSIC_DIR="/home/kali/Desktop/FLAIREmm/assets/music"

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  🚀 Firebase Music Upload Script                               ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo "❌ Error: Firebase CLI is not installed"
    echo ""
    echo "Install it with:"
    echo "  npm install -g firebase-tools"
    echo ""
    exit 1
fi

echo "✅ Firebase CLI found"
echo ""

# Check if logged in
if ! firebase projects:list &> /dev/null; then
    echo "❌ Error: Not logged into Firebase"
    echo ""
    echo "Login with:"
    echo "  firebase login"
    echo ""
    exit 1
fi

echo "✅ Firebase authenticated"
echo ""

# Get current project
CURRENT_PROJECT=$(firebase use | grep "Active Project" | awk '{print $NF}' || echo "")

if [ -z "$CURRENT_PROJECT" ]; then
    echo "⚠️  No Firebase project selected"
    echo ""
    read -p "Enter your Firebase project ID: " PROJECT_ID
    firebase use "$PROJECT_ID"
    echo ""
else
    echo "📦 Current project: $CURRENT_PROJECT"
    echo ""
fi

# Check if music files exist
echo "🔍 Checking music files..."
echo ""

MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")
MISSING_FILES=()

for mood in "${MOODS[@]}"; do
    if [ -f "$MUSIC_DIR/$mood/track1.mp3" ]; then
        SIZE=$(du -h "$MUSIC_DIR/$mood/track1.mp3" | cut -f1)
        echo "  ✅ Found $mood/track1.mp3 ($SIZE)"
    else
        echo "  ❌ Missing $mood/track1.mp3"
        MISSING_FILES+=("$mood")
    fi
done

if [ ${#MISSING_FILES[@]} -gt 0 ]; then
    echo ""
    echo "❌ Error: Missing music files for: ${MISSING_FILES[*]}"
    echo ""
    echo "Run the setup script first:"
    echo "  ./setup-music.sh"
    echo ""
    exit 1
fi

echo ""
echo "✅ All music files ready!"
echo ""

# Confirm upload
read -p "Upload all 7 files to Firebase Storage? (y/n): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Upload cancelled."
    exit 0
fi

echo ""
echo "📤 Uploading to Firebase Storage..."
echo "   (This may take 2-3 minutes)"
echo ""

# Upload each file
for mood in "${MOODS[@]}"; do
    echo "  🎵 Uploading $mood/track1.mp3..."
    
    firebase storage:upload "$MUSIC_DIR/$mood/track1.mp3" \
        --path "music/$mood/track1.mp3" \
        2>&1 | grep -q "success" && \
        echo "     ✅ Uploaded successfully" || \
        echo "     ❌ Upload failed"
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║  ✅ UPLOAD COMPLETE!                                           ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "🔍 Verify uploads in Firebase Console:"
echo "  https://console.firebase.google.com/project/$CURRENT_PROJECT/storage"
echo ""
echo "📂 Files should be at:"
echo "  /music/professional/track1.mp3"
echo "  /music/casual/track1.mp3"
echo "  /music/energetic/track1.mp3"
echo "  /music/calm/track1.mp3"
echo "  /music/educational/track1.mp3"
echo "  /music/storytelling/track1.mp3"
echo "  /music/conversational/track1.mp3"
echo ""
echo "🎉 Your podcast system is now fully configured!"
echo ""

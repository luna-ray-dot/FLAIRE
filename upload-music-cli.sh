#!/bin/bash

# 🎵 Automated Music Upload Script
# Uploads all background music files to Firebase Storage

set -e

PROJECT_ID="maxx-a1e63"
PROJECT_DIR="/home/kali/Desktop/FLAIREmm"
MUSIC_DIR="$PROJECT_DIR/assets/music"
BUCKET="gs://$PROJECT_ID.appspot.com"

echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  🎵 MUSIC FILE UPLOAD TO FIREBASE STORAGE                             ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""

# Check gsutil
if ! command -v gsutil &> /dev/null; then
    echo "❌ gsutil not found"
    echo ""
    echo "Install Google Cloud SDK:"
    echo ""
    echo "For Debian/Ubuntu:"
    echo "  echo 'deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main' | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list"
    echo "  curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo apt-key --keyring /usr/share/keyrings/cloud.google.gpg add -"
    echo "  sudo apt-get update && sudo apt-get install google-cloud-sdk"
    echo ""
    echo "Then authenticate:"
    echo "  gcloud auth login"
    echo "  gcloud config set project $PROJECT_ID"
    echo ""
    exit 1
fi

echo "✅ gsutil found"
echo ""

# Authenticate check
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" &> /dev/null; then
    echo "⚠️  Not authenticated with Google Cloud"
    echo "Run: gcloud auth login"
    exit 1
fi

echo "✅ Authenticated"
echo ""

# Set project
gcloud config set project "$PROJECT_ID" 2>/dev/null
echo "✅ Project: $PROJECT_ID"
echo ""

# Upload files
MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Uploading Music Files"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

UPLOADED=0
FAILED=0

for mood in "${MOODS[@]}"; do
    LOCAL_FILE="$MUSIC_DIR/$mood/track1.mp3"
    REMOTE_PATH="$BUCKET/music/$mood/track1.mp3"
    
    if [ -f "$LOCAL_FILE" ]; then
        echo "📤 Uploading: $mood/track1.mp3"
        
        if gsutil -m cp -r "$LOCAL_FILE" "$REMOTE_PATH" 2>&1 | tee /tmp/gsutil_output.log; then
            # Set metadata for audio files
            gsutil setmeta -h "Content-Type:audio/mpeg" -h "Cache-Control:public, max-age=31536000" "$REMOTE_PATH" 2>/dev/null || true
            
            echo "   ✅ Success"
            UPLOADED=$((UPLOADED + 1))
        else
            echo "   ❌ Failed"
            FAILED=$((FAILED + 1))
        fi
    else
        echo "⚠️  Missing: $LOCAL_FILE"
        FAILED=$((FAILED + 1))
    fi
    echo ""
done

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Upload Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "✅ Uploaded: $UPLOADED files"
echo "❌ Failed: $FAILED files"
echo ""

if [ $UPLOADED -gt 0 ]; then
    echo "📂 Verifying uploaded files:"
    gsutil ls "$BUCKET/music/**" 2>/dev/null || echo "   (Bucket listing disabled)"
    echo ""
fi

echo "🔗 View in Firebase Console:"
echo "   https://console.firebase.google.com/project/$PROJECT_ID/storage"
echo ""

if [ $FAILED -eq 0 ]; then
    echo "╔═══════════════════════════════════════════════════════════════════════╗"
    echo "║  ✅ ALL MUSIC FILES UPLOADED SUCCESSFULLY                             ║"
    echo "╚═══════════════════════════════════════════════════════════════════════╝"
else
    echo "╔═══════════════════════════════════════════════════════════════════════╗"
    echo "║  ⚠️  SOME UPLOADS FAILED                                              ║"
    echo "╚═══════════════════════════════════════════════════════════════════════╝"
    exit 1
fi

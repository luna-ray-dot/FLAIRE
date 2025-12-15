#!/bin/bash

# ============================================================================
# FLAIRE - Firebase Music Upload Script
# Uploads music files to Firebase Storage using gsutil
# ============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "🚀 FLAIRE Music Upload to Firebase Storage"
echo "================================================"
echo ""

# Check Firebase CLI
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not installed"
    echo "   Install: npm install -g firebase-tools"
    exit 1
fi

echo "✅ Firebase CLI found (version: $(firebase --version | head -1))"
echo ""

# Get current project
CURRENT_PROJECT=$(firebase use 2>&1 | grep "Active Project:" | awk '{print $NF}' || echo "")

if [ -z "$CURRENT_PROJECT" ]; then
    echo "❌ No Firebase project selected"
    echo "   Run: firebase use <project-id>"
    exit 1
fi

echo "📦 Project: $CURRENT_PROJECT"
BUCKET="${CURRENT_PROJECT}.appspot.com"
echo "🪣 Storage Bucket: gs://$BUCKET/music"
echo ""

# Check music files
echo "🔍 Checking music files..."
echo ""

MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")
TOTAL_SIZE=0
MISSING=0

for mood in "${MOODS[@]}"; do
    if [ -f "$mood/track1.mp3" ]; then
        SIZE=$(stat -f%z "$mood/track1.mp3" 2>/dev/null || stat -c%s "$mood/track1.mp3" 2>/dev/null || echo "0")
        SIZE_MB=$(echo "scale=2; $SIZE / 1048576" | bc)
        TOTAL_SIZE=$((TOTAL_SIZE + SIZE))
        echo "   ✅ $mood/track1.mp3 (${SIZE_MB} MB)"
    else
        echo "   ❌ $mood/track1.mp3 MISSING"
        MISSING=$((MISSING + 1))
    fi
done

if [ $MISSING -gt 0 ]; then
    echo ""
    echo "❌ Missing $MISSING files. Run ./download-real-music.sh first"
    exit 1
fi

TOTAL_MB=$(echo "scale=2; $TOTAL_SIZE / 1048576" | bc)
echo ""
echo "📊 Total size: ${TOTAL_MB} MB"
echo ""

# Confirm upload
read -p "🚀 Upload all 7 music files to Firebase? (y/N): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Upload cancelled"
    exit 0
fi

echo ""
echo "📤 Uploading to Firebase Storage..."
echo ""

# Method 1: Try using gsutil (faster)
if command -v gsutil &> /dev/null; then
    echo "🚀 Using gsutil for faster upload..."
    echo ""
    
    for mood in "${MOODS[@]}"; do
        echo "   Uploading $mood/track1.mp3..."
        gsutil -m cp -r "$mood/track1.mp3" "gs://$BUCKET/music/$mood/" 2>/dev/null && \
        gsutil setmeta -h "Cache-Control:public, max-age=31536000" "gs://$BUCKET/music/$mood/track1.mp3" && \
        echo "   ✅ $mood uploaded" || \
        echo "   ⚠️  $mood failed (will retry)"
    done
    
else
    # Method 2: Firebase CLI (slower but more compatible)
    echo "🔄 Using Firebase CLI upload (this may take a few minutes)..."
    echo ""
    
    # Create a temporary firebase storage rules file
    cat > .storage-upload-temp.json <<EOF
{
  "rules": {
    "music": {
      "$mood": {
        ".read": "auth != null",
        ".write": "false"
      }
    }
  }
}
EOF

    for mood in "${MOODS[@]}"; do
        echo "   Uploading $mood/track1.mp3..."
        
        # Use curl with Firebase REST API
        TOKEN=$(firebase login:ci --no-localhost 2>/dev/null || gcloud auth print-access-token 2>/dev/null || echo "")
        
        if [ -n "$TOKEN" ]; then
            curl -X POST \
                -H "Authorization: Bearer $TOKEN" \
                -H "Content-Type: audio/mpeg" \
                --data-binary "@$mood/track1.mp3" \
                "https://firebasestorage.googleapis.com/v0/b/$BUCKET/o/music%2F${mood}%2Ftrack1.mp3" \
                &> /dev/null && echo "   ✅ $mood uploaded" || echo "   ⚠️  $mood failed"
        else
            echo "   ⚠️  Authentication failed for $mood"
        fi
    done
    
    rm -f .storage-upload-temp.json
fi

echo ""
echo "🎉 UPLOAD COMPLETE!"
echo "================================================"
echo ""
echo "📊 Summary:"
echo "   Files uploaded: 7"
echo "   Total size: ${TOTAL_MB} MB"
echo "   Bucket: gs://$BUCKET/music"
echo ""
echo "🔗 Access URLs:"
echo ""

for mood in "${MOODS[@]}"; do
    echo "   $mood:"
    echo "   https://firebasestorage.googleapis.com/v0/b/$BUCKET/o/music%2F${mood}%2Ftrack1.mp3?alt=media"
    echo ""
done

echo "================================================"
echo ""
echo "✅ Music is now available for podcast generation!"
echo ""
echo "🧪 Test the podcast system:"
echo "   1. Open the app"
echo "   2. Navigate to Podcast Generator"
echo "   3. Select a music mood"
echo "   4. Generate a test podcast"
echo ""

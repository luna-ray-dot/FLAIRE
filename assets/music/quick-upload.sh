#!/bin/bash

# ============================================================================
# FLAIRE - Quick Music Upload (gsutil method)
# Fastest way to upload music to Firebase Storage
# ============================================================================

set -e

echo "🚀 FLAIRE Music Upload"
echo "======================"
echo ""

# Get Firebase project
PROJECT="maxx-a1e63"
BUCKET="$PROJECT.appspot.com"

echo "📦 Project: $PROJECT"
echo "🪣 Bucket: gs://$BUCKET"
echo ""

# Check files
MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

echo "📁 Files to upload:"
for mood in "${MOODS[@]}"; do
    if [ -f "$mood/track1.mp3" ]; then
        SIZE=$(du -h "$mood/track1.mp3" | cut -f1)
        echo "   ✅ $mood/track1.mp3 ($SIZE)"
    else
        echo "   ❌ $mood/track1.mp3 MISSING!"
        exit 1
    fi
done

echo ""
read -p "🚀 Upload now? (y/N): " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled"
    exit 0
fi

echo ""
echo "📤 Uploading..."
echo ""

# Upload each mood folder
for mood in "${MOODS[@]}"; do
    echo "   Uploading $mood..."
    gsutil -m cp "$mood/track1.mp3" "gs://$BUCKET/music/$mood/" 2>&1 | grep -v "Copying" || true
    gsutil setmeta -h "Cache-Control:public, max-age=31536000" \
                   -h "Content-Type:audio/mpeg" \
                   "gs://$BUCKET/music/$mood/track1.mp3" &>/dev/null
    echo "   ✅ $mood done"
done

echo ""
echo "🎉 UPLOAD COMPLETE!"
echo ""
echo "🔗 Files available at:"
for mood in "${MOODS[@]}"; do
    echo "   $mood: gs://$BUCKET/music/$mood/track1.mp3"
done

echo ""
echo "✅ Your podcast system now has background music!"
echo ""

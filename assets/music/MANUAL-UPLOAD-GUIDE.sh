#!/bin/bash

# ============================================================================
# MANUAL UPLOAD GUIDE - EASIEST AND MOST RELIABLE METHOD
# ============================================================================

echo "🎵 FIREBASE MUSIC UPLOAD - MANUAL METHOD"
echo "========================================"
echo ""
echo "The easiest way to upload your music is through Firebase Console."
echo ""
echo "📁 Your music files are ready at:"
echo "   /home/kali/Desktop/FLAIREmm/assets/music/"
echo ""
echo "📊 Files to upload:"
echo ""

cd /home/kali/Desktop/FLAIREmm/assets/music

MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

for mood in "${MOODS[@]}"; do
    if [ -f "$mood/track1.mp3" ]; then
        SIZE=$(du -h "$mood/track1.mp3" | cut -f1)
        echo "   ✅ $mood/track1.mp3 ($SIZE)"
    fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 STEP-BY-STEP UPLOAD INSTRUCTIONS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "STEP 1: Open Firebase Console"
echo "------------------------------"
echo "   Copy this URL and open in your browser:"
echo ""
echo "   👉 https://console.firebase.google.com/project/maxx-a1e63/storage"
echo ""
echo ""
echo "STEP 2: Create the 'music' folder"
echo "----------------------------------"
echo "   1. Click the 'Files' tab"
echo "   2. Click 'Create folder' button"
echo "   3. Name it: music"
echo "   4. Click 'Create'"
echo ""
echo ""
echo "STEP 3: Create mood subfolders"
echo "-------------------------------"
echo "   Inside the 'music' folder, create these 7 subfolders:"
echo ""
echo "   - professional"
echo "   - casual"
echo "   - energetic"
echo "   - calm"
echo "   - educational"
echo "   - storytelling"
echo "   - conversational"
echo ""
echo ""
echo "STEP 4: Upload files"
echo "--------------------"
echo "   For each mood folder, upload the corresponding track1.mp3:"
echo ""
echo "   1. Click on the mood folder (e.g., 'professional')"
echo "   2. Click 'Upload file' button"
echo "   3. Select: $(pwd)/professional/track1.mp3"
echo "   4. Wait for upload to complete"
echo "   5. Repeat for all 7 moods"
echo ""
echo ""
echo "STEP 5: Verify uploads"
echo "----------------------"
echo "   After uploading all files, your structure should look like:"
echo ""
echo "   music/"
echo "   ├── professional/track1.mp3"
echo "   ├── casual/track1.mp3"
echo "   ├── energetic/track1.mp3"
echo "   ├── calm/track1.mp3"
echo "   ├── educational/track1.mp3"
echo "   ├── storytelling/track1.mp3"
echo "   └── conversational/track1.mp3"
echo ""
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ VERIFICATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "After uploading, test this URL in your browser:"
echo ""
echo "https://firebasestorage.googleapis.com/v0/b/maxx-a1e63.appspot.com/o/music%2Fcasual%2Ftrack1.mp3?alt=media"
echo ""
echo "It should download or play the audio file."
echo ""
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "⏱️  ESTIMATED TIME"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "   Create folders: 2 minutes"
echo "   Upload 7 files: 3-5 minutes"
echo "   Total: ~5-7 minutes"
echo ""
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💡 TIPS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "   • You can drag-and-drop files directly into Firebase Console"
echo "   • Files are automatically set to authenticated user read access"
echo "   • No need to set permissions manually"
echo "   • Upload is instant (files are small)"
echo ""
echo ""
echo "🚀 Ready to open Firebase Console? Press Enter to continue..."
read

# Try to open in browser
if command -v xdg-open &> /dev/null; then
    xdg-open "https://console.firebase.google.com/project/maxx-a1e63/storage" &>/dev/null &
    echo "✅ Opened Firebase Console in browser!"
elif command -v open &> /dev/null; then
    open "https://console.firebase.google.com/project/maxx-a1e63/storage" &>/dev/null &
    echo "✅ Opened Firebase Console in browser!"
else
    echo "⚠️  Could not open browser automatically."
    echo "   Please copy and paste this URL:"
    echo ""
    echo "   https://console.firebase.google.com/project/maxx-a1e63/storage"
fi

echo ""
echo "📁 Your music files are here:"
echo "   $(pwd)"
echo ""
echo "✅ Happy uploading!"
echo ""

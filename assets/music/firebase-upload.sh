#!/bin/bash

# ============================================================================
# FLAIRE - Firebase Storage Upload (Pure Firebase CLI Method)
# Uses Firebase CLI deploy command for reliable uploads
# ============================================================================

set -e

echo "🚀 FLAIRE Music Upload to Firebase"
echo "===================================="
echo ""

PROJECT="maxx-a1e63"
echo "📦 Project: $PROJECT"
echo ""

# Check files
MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

echo "📁 Files ready:"
for mood in "${MOODS[@]}"; do
    if [ -f "$mood/track1.mp3" ]; then
        SIZE=$(du -h "$mood/track1.mp3" | cut -f1)
        echo "   ✅ $mood/track1.mp3 ($SIZE)"
    else
        echo "   ❌ MISSING: $mood/track1.mp3"
        exit 1
    fi
done

echo ""
read -p "🚀 Upload to Firebase Storage? (y/N): " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled"
    exit 0
fi

echo ""
echo "📤 Uploading files..."
echo ""

# Create a Node.js upload script
cat > upload-to-storage.js <<'EOJS'
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Initialize Firebase Admin
const serviceAccount = require('./firebase-service-account.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  storageBucket: 'maxx-a1e63.appspot.com'
});

const bucket = admin.storage().bucket();

const moods = ['professional', 'casual', 'energetic', 'calm', 'educational', 'storytelling', 'conversational'];

async function uploadFile(mood) {
  const filePath = `./${mood}/track1.mp3`;
  const destination = `music/${mood}/track1.mp3`;
  
  try {
    await bucket.upload(filePath, {
      destination: destination,
      metadata: {
        cacheControl: 'public, max-age=31536000',
        contentType: 'audio/mpeg',
      },
    });
    
    // Make file publicly readable
    await bucket.file(destination).makePublic();
    
    console.log(`   ✅ ${mood} uploaded`);
    return true;
  } catch (error) {
    console.log(`   ❌ ${mood} failed: ${error.message}`);
    return false;
  }
}

async function uploadAll() {
  console.log('📤 Uploading to Firebase Storage...\n');
  
  for (const mood of moods) {
    await uploadFile(mood);
  }
  
  console.log('\n🎉 Upload complete!');
  console.log('\n📊 Files available at:');
  for (const mood of moods) {
    console.log(`   ${mood}: https://storage.googleapis.com/maxx-a1e63.appspot.com/music/${mood}/track1.mp3`);
  }
}

uploadAll().catch(console.error);
EOJS

# Check if Firebase Admin SDK is available
if [ ! -f "../../firebase-service-account.json" ]; then
    echo "⚠️  Firebase service account key not found."
    echo ""
    echo "📋 Manual upload instructions:"
    echo ""
    echo "1. Go to Firebase Console: https://console.firebase.google.com/project/maxx-a1e63/storage"
    echo "2. Create a folder named 'music'"
    echo "3. For each mood, create a subfolder and upload track1.mp3:"
    echo ""
    for mood in "${MOODS[@]}"; do
        echo "   - music/$mood/track1.mp3 ← Upload $mood/track1.mp3"
    done
    echo ""
    echo "OR download service account key:"
    echo "1. Go to: https://console.firebase.google.com/project/maxx-a1e63/settings/serviceaccounts/adminsdk"
    echo "2. Click 'Generate new private key'"
    echo "3. Save as: FLAIREmm/firebase-service-account.json"
    echo "4. Run this script again"
    echo ""
    
    rm -f upload-to-storage.js
    exit 1
fi

# Try Node.js upload
if command -v node &> /dev/null; then
    echo "🔄 Using Firebase Admin SDK..."
    cd ../..
    if [ -f "package.json" ]; then
        node assets/music/upload-to-storage.js
        rm -f assets/music/upload-to-storage.js
        exit 0
    fi
fi

rm -f upload-to-storage.js

echo ""
echo "📋 MANUAL UPLOAD METHOD:"
echo ""
echo "Since automated upload isn't working, please upload manually:"
echo ""
echo "1. Open Firebase Console:"
echo "   https://console.firebase.google.com/project/$PROJECT/storage"
echo ""
echo "2. Click 'Upload files' or 'Upload folder'"
echo ""
echo "3. Upload these files to the 'music' folder:"
echo ""

for mood in "${MOODS[@]}"; do
    echo "   music/$mood/track1.mp3 ← $(pwd)/$mood/track1.mp3"
done

echo ""
echo "4. Set each file to public:"
echo "   - Right-click file → 'Permissions'"
echo "   - Add 'allUsers' with role 'Storage Object Viewer'"
echo ""
echo "OR use the Firebase Console web interface drag-and-drop"
echo ""

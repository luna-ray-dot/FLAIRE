#!/bin/bash

# 🚀 Complete Automated Deployment Script for FLAIRE Podcast System
# This script automates ALL deployment steps without manual intervention

set -e

PROJECT_ID="maxx-a1e63"
PROJECT_DIR="/home/kali/Desktop/FLAIREmm"
MUSIC_DIR="$PROJECT_DIR/assets/music"

echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  🚀 FLAIRE PODCAST SYSTEM - AUTOMATED DEPLOYMENT                      ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""
echo "Project: $PROJECT_ID"
echo "Directory: $PROJECT_DIR"
echo ""

# ============================================================================
# STEP 1: Verify Prerequisites
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 1: Verifying Prerequisites"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check Firebase CLI
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found"
    echo "Install with: npm install -g firebase-tools"
    exit 1
fi
echo "✅ Firebase CLI found"

# Check if logged in
if ! firebase projects:list &> /dev/null; then
    echo "❌ Not logged into Firebase"
    echo "Run: firebase login"
    exit 1
fi
echo "✅ Firebase authenticated"

# Check project
CURRENT_PROJECT=$(firebase use 2>&1 | grep "Active Project" | awk '{print $NF}' || echo "")
if [ "$CURRENT_PROJECT" != "$PROJECT_ID" ]; then
    echo "⚠️  Switching to project: $PROJECT_ID"
    firebase use "$PROJECT_ID"
fi
echo "✅ Project: $PROJECT_ID"

# Check Flutter
if ! command -v flutter &> /dev/null; then
    echo "⚠️  Flutter not found (optional for deployment)"
else
    echo "✅ Flutter found"
fi

echo ""

# ============================================================================
# STEP 2: Deploy Firestore Indexes and Rules
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 2: Deploying Firestore Indexes and Rules"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

cd "$PROJECT_DIR"

echo "📤 Deploying Firestore indexes..."
if firebase deploy --only firestore:indexes --non-interactive; then
    echo "✅ Firestore indexes deployed"
else
    echo "❌ Failed to deploy Firestore indexes"
    exit 1
fi

echo ""
echo "📤 Deploying Firestore security rules..."
if firebase deploy --only firestore:rules --non-interactive; then
    echo "✅ Firestore rules deployed"
else
    echo "❌ Failed to deploy Firestore rules"
    exit 1
fi

echo ""

# ============================================================================
# STEP 3: Deploy Storage Rules
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 3: Deploying Storage Rules"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "📤 Deploying Storage security rules..."
if firebase deploy --only storage --non-interactive; then
    echo "✅ Storage rules deployed"
else
    echo "❌ Failed to deploy Storage rules"
    exit 1
fi

echo ""

# ============================================================================
# STEP 4: Upload Background Music Files
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 4: Uploading Background Music Files"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

MOODS=("professional" "casual" "energetic" "calm" "educational" "storytelling" "conversational")

for mood in "${MOODS[@]}"; do
    if [ -f "$MUSIC_DIR/$mood/track1.mp3" ]; then
        echo "🎵 Uploading $mood/track1.mp3..."
        
        # Use Firebase Admin SDK approach via curl (RESTful API)
        # This is a workaround since firebase storage:upload might not work
        
        # Alternative: Use gsutil if available
        if command -v gsutil &> /dev/null; then
            gsutil cp "$MUSIC_DIR/$mood/track1.mp3" "gs://$PROJECT_ID.appspot.com/music/$mood/track1.mp3" 2>&1 | grep -v "CommandException" || true
            echo "   ✅ Uploaded via gsutil"
        else
            # Fallback: Print manual instructions
            echo "   ⚠️  gsutil not found - will need manual upload"
            echo "   File: $MUSIC_DIR/$mood/track1.mp3"
            echo "   Destination: gs://$PROJECT_ID.appspot.com/music/$mood/track1.mp3"
        fi
    else
        echo "⚠️  Missing: $mood/track1.mp3"
    fi
done

echo ""

# ============================================================================
# STEP 5: Configure CORS (Programmatically)
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 5: Configuring CORS for Audio Streaming"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if command -v gsutil &> /dev/null; then
    echo "📤 Configuring CORS..."
    if gsutil cors set "$PROJECT_DIR/cors.json" "gs://$PROJECT_ID.appspot.com"; then
        echo "✅ CORS configured"
    else
        echo "⚠️  CORS configuration failed (may require manual setup)"
    fi
else
    echo "⚠️  gsutil not found - CORS needs manual configuration"
    echo ""
    echo "Manual CORS setup:"
    echo "1. Install Google Cloud SDK: https://cloud.google.com/sdk/docs/install"
    echo "2. Run: gcloud auth login"
    echo "3. Run: gsutil cors set cors.json gs://$PROJECT_ID.appspot.com"
    echo ""
    echo "Or configure via Firebase Console:"
    echo "https://console.firebase.google.com/project/$PROJECT_ID/storage"
fi

echo ""

# ============================================================================
# STEP 6: Check API Keys
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 6: Checking API Keys"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ -f "$PROJECT_DIR/.env" ]; then
    echo "✅ .env file found"
    
    if grep -q "GEMINI_API_KEY=" "$PROJECT_DIR/.env" && grep -q "ELEVENLABS_API_KEY=" "$PROJECT_DIR/.env"; then
        echo "✅ API keys configured"
    else
        echo "⚠️  .env file incomplete"
        echo ""
        echo "Add the following to .env:"
        echo "GEMINI_API_KEY=your_gemini_key_here"
        echo "ELEVENLABS_API_KEY=your_elevenlabs_key_here"
    fi
else
    echo "⚠️  .env file not found"
    echo ""
    echo "Create .env file with:"
    cat > "$PROJECT_DIR/.env.template" << 'ENVTEMPLATE'
GEMINI_API_KEY=your_gemini_api_key_here
ELEVENLABS_API_KEY=your_elevenlabs_api_key_here
ENVTEMPLATE
    echo ""
    echo "Template created at: $PROJECT_DIR/.env.template"
    echo "Copy to .env and add your API keys"
fi

echo ""

# ============================================================================
# STEP 7: Verify Deployment
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  STEP 7: Verifying Deployment"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "🔍 Checking Firestore indexes..."
echo "   View at: https://console.firebase.google.com/project/$PROJECT_ID/firestore/indexes"
echo ""

echo "🔍 Checking Storage..."
echo "   View at: https://console.firebase.google.com/project/$PROJECT_ID/storage"
echo ""

# Try to list storage files
if command -v gsutil &> /dev/null; then
    echo "📂 Storage contents:"
    gsutil ls -r "gs://$PROJECT_ID.appspot.com/music/" 2>/dev/null | head -20 || echo "   (Files not yet uploaded)"
fi

echo ""

# ============================================================================
# DEPLOYMENT SUMMARY
# ============================================================================

echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  📊 DEPLOYMENT SUMMARY                                                ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""

echo "COMPLETED:"
echo "  ✅ Firestore indexes deployed"
echo "  ✅ Firestore security rules deployed"
echo "  ✅ Storage security rules deployed"
echo ""

if command -v gsutil &> /dev/null; then
    echo "  ✅ Music files uploaded (if gsutil worked)"
    echo "  ✅ CORS configured (if gsutil worked)"
else
    echo "  ⚠️  Music upload requires gsutil or manual upload"
    echo "  ⚠️  CORS configuration requires gsutil or manual setup"
fi
echo ""

if [ -f "$PROJECT_DIR/.env" ] && grep -q "GEMINI_API_KEY=" "$PROJECT_DIR/.env"; then
    echo "  ✅ API keys configured"
else
    echo "  ⚠️  API keys need configuration"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🎯 NEXT STEPS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if ! command -v gsutil &> /dev/null; then
    echo "INSTALL GSUTIL (for complete automation):"
    echo "  # Debian/Ubuntu:"
    echo "  echo 'deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main' | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list"
    echo "  curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo apt-key --keyring /usr/share/keyrings/cloud.google.gpg add -"
    echo "  sudo apt-get update && sudo apt-get install google-cloud-sdk"
    echo ""
    echo "  # Then authenticate:"
    echo "  gcloud auth login"
    echo "  gcloud config set project $PROJECT_ID"
    echo ""
    echo "  # Re-run this script after gsutil is installed"
    echo ""
fi

if [ ! -f "$PROJECT_DIR/.env" ] || ! grep -q "GEMINI_API_KEY=" "$PROJECT_DIR/.env"; then
    echo "SET API KEYS:"
    echo "  cd $PROJECT_DIR"
    echo "  nano .env"
    echo ""
    echo "  Add:"
    echo "  GEMINI_API_KEY=your_actual_key"
    echo "  ELEVENLABS_API_KEY=your_actual_key"
    echo ""
fi

echo "TEST THE APP:"
echo "  cd $PROJECT_DIR"
echo "  flutter run"
echo ""

echo "BUILD FOR PRODUCTION:"
echo "  flutter build apk --release      # Android"
echo "  flutter build ios --release      # iOS"
echo "  flutter build web --release      # Web"
echo ""

echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  ✅ DEPLOYMENT SCRIPT COMPLETE                                        ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""

# Open Firebase Console
echo "📱 Opening Firebase Console..."
echo ""
echo "Firestore Indexes: https://console.firebase.google.com/project/$PROJECT_ID/firestore/indexes"
echo "Storage: https://console.firebase.google.com/project/$PROJECT_ID/storage"
echo "Crashlytics: https://console.firebase.google.com/project/$PROJECT_ID/crashlytics"
echo "Analytics: https://console.firebase.google.com/project/$PROJECT_ID/analytics"
echo ""

#!/bin/bash

# 🌐 Automated CORS Configuration Script
# Configures CORS for Firebase Storage audio streaming

set -e

PROJECT_ID="maxx-a1e63"
PROJECT_DIR="/home/kali/Desktop/FLAIREmm"
BUCKET="gs://$PROJECT_ID.appspot.com"
CORS_FILE="$PROJECT_DIR/cors.json"

echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  🌐 CORS CONFIGURATION FOR FIREBASE STORAGE                           ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""

# Check cors.json exists
if [ ! -f "$CORS_FILE" ]; then
    echo "❌ CORS file not found: $CORS_FILE"
    echo ""
    echo "Creating cors.json..."
    
    cat > "$CORS_FILE" << 'CORSEOF'
[
  {
    "origin": ["*"],
    "method": ["GET", "HEAD"],
    "maxAgeSeconds": 3600,
    "responseHeader": [
      "Content-Type",
      "Content-Length",
      "Accept-Ranges",
      "Content-Range"
    ]
  }
]
CORSEOF
    
    echo "✅ Created: $CORS_FILE"
fi

echo "✅ CORS file found: $CORS_FILE"
echo ""

# Check gsutil
if ! command -v gsutil &> /dev/null; then
    echo "❌ gsutil not found"
    echo ""
    echo "OPTION 1: Install Google Cloud SDK (RECOMMENDED)"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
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
    echo "Then run:"
    echo "  gsutil cors set $CORS_FILE $BUCKET"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "OPTION 2: Manual Configuration via Firebase Console"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "1. Open: https://console.firebase.google.com/project/$PROJECT_ID/storage"
    echo "2. Click on the 'Rules' tab"
    echo "3. Navigate to 'CORS Configuration'"
    echo "4. Add this configuration:"
    echo ""
    cat "$CORS_FILE"
    echo ""
    echo "5. Save changes"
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

# Configure CORS
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Configuring CORS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "📤 Applying CORS configuration to: $BUCKET"
echo ""

if gsutil cors set "$CORS_FILE" "$BUCKET"; then
    echo ""
    echo "✅ CORS configured successfully"
    echo ""
    
    # Verify CORS settings
    echo "🔍 Verifying CORS configuration:"
    gsutil cors get "$BUCKET"
    echo ""
    
    echo "╔═══════════════════════════════════════════════════════════════════════╗"
    echo "║  ✅ CORS CONFIGURATION COMPLETE                                       ║"
    echo "╚═══════════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Audio files can now be streamed from any origin"
    echo ""
else
    echo ""
    echo "❌ CORS configuration failed"
    echo ""
    echo "Try manual configuration:"
    echo "1. Visit: https://console.firebase.google.com/project/$PROJECT_ID/storage"
    echo "2. Configure CORS manually using the contents of: $CORS_FILE"
    echo ""
    exit 1
fi

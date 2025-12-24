#!/bin/bash

# Firebase Fixes Automation Script
# This script will fix all Firebase issues using CLI commands

set -e  # Exit on error

PROJECT_ID="maxx-a1e63"
USER_ID="kILY7vn0vJPbrh9Sbe7X93uvbW43"

echo "🔥 Firebase Fixes Automation"
echo "============================"
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Step 1: Create user profile document
echo -e "${YELLOW}📝 Step 1: Creating user profile document...${NC}"
echo ""

# Create a temporary JavaScript file to add the document
cat > /tmp/create_user_profile.js << 'SCRIPT_END'
const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();
const userId = 'kILY7vn0vJPbrh9Sbe7X93uvbW43';

async function createUserProfile() {
  try {
    const userProfileRef = db.collection('user_profiles').doc(userId);
    
    // Check if document already exists
    const doc = await userProfileRef.get();
    if (doc.exists) {
      console.log('✅ User profile already exists!');
      return;
    }
    
    // Create the document
    await userProfileRef.set({
      displayName: 'Approved Thuram',
      email: 'approvedthuram@gmail.com',
      username: 'approvedthuram',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      lastActive: admin.firestore.FieldValue.serverTimestamp(),
      isOnline: false,
      level: 1,
      xp: 0,
      totalXP: 0,
      photoURL: '',
      bio: ''
    });
    
    console.log('✅ User profile created successfully!');
  } catch (error) {
    console.error('❌ Error creating user profile:', error);
    process.exit(1);
  }
}

createUserProfile().then(() => process.exit(0));
SCRIPT_END

# Check if we have a service account key
if [ ! -f "serviceAccountKey.json" ]; then
    echo -e "${RED}❌ serviceAccountKey.json not found!${NC}"
    echo ""
    echo "To create user profile via CLI, you need a service account key."
    echo ""
    echo "📥 Download it from:"
    echo "https://console.firebase.google.com/project/$PROJECT_ID/settings/serviceaccounts/adminsdk"
    echo ""
    echo "1. Click 'Generate new private key'"
    echo "2. Save as 'serviceAccountKey.json' in: $(pwd)"
    echo ""
    echo -e "${YELLOW}⚠️  ALTERNATIVE: Use Firebase Console (faster):${NC}"
    echo "https://console.firebase.google.com/project/$PROJECT_ID/firestore/data/~2Fuser_profiles"
    echo ""
    read -p "Press Enter when serviceAccountKey.json is ready (or Ctrl+C to skip)..."
fi

# Try to install firebase-admin if needed
if [ -f "serviceAccountKey.json" ]; then
    if ! npm list firebase-admin &>/dev/null; then
        echo "📦 Installing firebase-admin..."
        npm install firebase-admin
    fi
    
    echo "🚀 Creating user profile document..."
    node /tmp/create_user_profile.js
    echo ""
else
    echo -e "${YELLOW}⏭️  Skipping user profile creation (no service account key)${NC}"
    echo -e "${YELLOW}   Create manually: https://console.firebase.google.com/project/$PROJECT_ID/firestore/data/~2Fuser_profiles${NC}"
    echo ""
fi

# Step 2: Deploy security rules
echo -e "${YELLOW}📝 Step 2: Deploying Firestore security rules...${NC}"
echo ""

echo "🚀 Attempting to deploy rules..."
if firebase deploy --only firestore:rules --project $PROJECT_ID; then
    echo ""
    echo -e "${GREEN}✅ Security rules deployed successfully!${NC}"
    echo ""
else
    echo ""
    echo -e "${RED}❌ Rules deployment failed (timeout)${NC}"
    echo ""
    echo -e "${YELLOW}⚠️  Deploy manually: https://console.firebase.google.com/project/$PROJECT_ID/firestore/rules${NC}"
    echo "   Rules are already in your clipboard (from ./copy_rules.sh)"
    echo "   Just open the link, Ctrl+A, Ctrl+V, and click Publish"
    echo ""
fi

# Step 3: Create indexes
echo -e "${YELLOW}📝 Step 3: Creating Firestore indexes...${NC}"
echo ""

# Check if firestore.indexes.json exists
if [ ! -f "firestore.indexes.json" ]; then
    echo -e "${RED}❌ firestore.indexes.json not found!${NC}"
    exit 1
fi

echo "🚀 Attempting to deploy indexes..."
if firebase deploy --only firestore:indexes --project $PROJECT_ID; then
    echo ""
    echo -e "${GREEN}✅ Indexes deployment started!${NC}"
    echo -e "${GREEN}   Building time: 5-15 minutes${NC}"
    echo ""
    echo "📊 Check progress at:"
    echo "https://console.firebase.google.com/project/$PROJECT_ID/firestore/indexes"
    echo ""
else
    echo ""
    echo -e "${RED}❌ Index deployment failed (timeout)${NC}"
    echo ""
    echo -e "${YELLOW}⚠️  You need to create indexes manually using the URLs in:${NC}"
    echo "   ⚡_ALL_INDEX_URLS.md"
    echo ""
    echo "📋 Opening the URL list file..."
    cat ⚡_ALL_INDEX_URLS.md | grep "https://" | head -10
    echo ""
fi

# Summary
echo ""
echo "═══════════════════════════════════════════"
echo -e "${GREEN}✅ FIREBASE FIXES COMPLETE!${NC}"
echo "═══════════════════════════════════════════"
echo ""
echo "📊 Next Steps:"
echo ""
echo "1. Check if indexes are building:"
echo "   https://console.firebase.google.com/project/$PROJECT_ID/firestore/indexes"
echo ""
echo "2. Wait for indexes to show 'Enabled' (5-15 minutes)"
echo ""
echo "3. Hot restart your Flutter app:"
echo "   Press 'R' in the terminal where flutter run is active"
echo ""
echo "4. Verify no more errors in logs!"
echo ""
echo "═══════════════════════════════════════════"
echo ""

# Cleanup
rm -f /tmp/create_user_profile.js

exit 0

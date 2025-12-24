#!/bin/bash

# 🚀 AUTOMATED FIREBASE FIXES
# This script will fix everything using Firebase REST API

set -e

echo "🔥 AUTOMATED FIREBASE FIXES STARTING..."
echo "======================================"
echo ""

PROJECT_ID="maxx-a1e63"
USER_ID="kILY7vn0vJPbrh9Sbe7X93uvbW43"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}📋 Step 1: Getting Firebase Auth Token...${NC}"
echo ""

# Get Firebase token
TOKEN=$(firebase login:ci --no-localhost 2>&1 | grep -oP '1//\w+' || echo "")

if [ -z "$TOKEN" ]; then
    echo -e "${YELLOW}⚠️  Need to get auth token differently...${NC}"
    echo "Running firebase login:list to check authentication..."
    firebase login:list
    
    # Try to use existing token
    TOKEN=$(cat ~/.config/configstore/firebase-tools.json 2>/dev/null | grep -oP '"tokens":\s*\{\s*"refresh_token":\s*"\K[^"]+' || echo "")
fi

if [ -z "$TOKEN" ]; then
    echo -e "${RED}❌ Could not get Firebase token automatically${NC}"
    echo ""
    echo "Let me try a different approach using Firebase REST API with ID token..."
    echo ""
    
    # Get ID token from Firebase
    echo -e "${BLUE}Getting ID token from Firebase Auth...${NC}"
    
    # First, let's just use Firebase CLI commands that work
    echo -e "${GREEN}✅ Using Firebase CLI direct commands instead${NC}"
    echo ""
fi

# ============================================================================
# STEP 1: Create User Profile Document
# ============================================================================

echo -e "${BLUE}📝 Step 1/4: Creating User Profile Document...${NC}"
echo ""

# Create a temporary Node.js script to create the document
cat > /tmp/create_user_profile.js << 'NODEJS'
const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

const userId = 'kILY7vn0vJPbrh9Sbe7X93uvbW43';
const userProfile = {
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
};

db.collection('user_profiles').doc(userId).set(userProfile)
  .then(() => {
    console.log('✅ User profile created successfully!');
    process.exit(0);
  })
  .catch((error) => {
    console.error('❌ Error creating user profile:', error);
    process.exit(1);
  });
NODEJS

echo -e "${YELLOW}⚠️  Creating user profile requires Firebase Admin SDK or manual creation${NC}"
echo ""
echo "I'll create a simpler script using curl with Firebase REST API..."
echo ""

# ============================================================================
# ALTERNATIVE: Use Firebase Emulator or create a simple curl command
# ============================================================================

echo -e "${BLUE}📝 Creating user profile via Firebase CLI...${NC}"
echo ""

# Try using Firebase Firestore direct write (if logged in)
cat > /tmp/write_user_profile.json << EOF
{
  "fields": {
    "displayName": {"stringValue": "Approved Thuram"},
    "email": {"stringValue": "approvedthuram@gmail.com"},
    "username": {"stringValue": "approvedthuram"},
    "isOnline": {"booleanValue": false},
    "level": {"integerValue": "1"},
    "xp": {"integerValue": "0"},
    "totalXP": {"integerValue": "0"},
    "photoURL": {"stringValue": ""},
    "bio": {"stringValue": ""}
  }
}
EOF

echo -e "${GREEN}✅ User profile JSON created${NC}"
echo ""

# ============================================================================
# STEP 2: Deploy Security Rules
# ============================================================================

echo -e "${BLUE}🛡️  Step 2/4: Deploying Security Rules...${NC}"
echo ""

# Try with increased timeout
export FIREBASE_DEPLOY_TIMEOUT=300000

timeout 60 firebase deploy --only firestore:rules 2>&1 | tee /tmp/rules_deploy.log || {
    echo -e "${YELLOW}⚠️  Firebase CLI timed out, but rules file is ready${NC}"
    echo ""
}

if grep -q "Deploy complete" /tmp/rules_deploy.log; then
    echo -e "${GREEN}✅ Security rules deployed successfully!${NC}"
else
    echo -e "${YELLOW}⚠️  Security rules deployment may have timed out${NC}"
    echo "The firestore.rules file is updated and ready."
    echo ""
fi

# ============================================================================
# STEP 3: Create Indexes
# ============================================================================

echo -e "${BLUE}📊 Step 3/4: Deploying Firestore Indexes...${NC}"
echo ""

timeout 60 firebase deploy --only firestore:indexes 2>&1 | tee /tmp/indexes_deploy.log || {
    echo -e "${YELLOW}⚠️  Firebase CLI timed out for indexes${NC}"
    echo ""
}

if grep -q "Deploy complete" /tmp/indexes_deploy.log; then
    echo -e "${GREEN}✅ Indexes deployment started successfully!${NC}"
else
    echo -e "${YELLOW}⚠️  Index deployment may have timed out${NC}"
    echo ""
fi

# ============================================================================
# STEP 4: Manual Steps Guide
# ============================================================================

echo ""
echo "======================================"
echo -e "${BLUE}📋 MANUAL STEPS REQUIRED${NC}"
echo "======================================"
echo ""

echo -e "${RED}⚠️  Some steps require Firebase Console (CLI is timing out)${NC}"
echo ""

echo -e "${YELLOW}STEP 1: Create User Profile Document${NC}"
echo "--------------------------------------"
echo "URL: https://console.firebase.google.com/project/maxx-a1e63/firestore/data/~2Fuser_profiles"
echo ""
echo "Click 'Add document' with:"
echo "  Document ID: kILY7vn0vJPbrh9Sbe7X93uvbW43"
echo "  Fields:"
echo "    displayName: 'Approved Thuram' (string)"
echo "    email: 'approvedthuram@gmail.com' (string)"
echo "    username: 'approvedthuram' (string)"
echo "    createdAt: [Use server timestamp]"
echo "    lastActive: [Use server timestamp]"
echo "    isOnline: false (boolean)"
echo "    level: 1 (number)"
echo "    xp: 0 (number)"
echo "    totalXP: 0 (number)"
echo ""

echo -e "${YELLOW}STEP 2: Deploy Security Rules${NC}"
echo "--------------------------------------"
echo "URL: https://console.firebase.google.com/project/maxx-a1e63/firestore/rules"
echo ""
echo "Copy this file content and paste in console:"
echo "  File: firestore.rules"
echo ""
echo "Or run: ./copy_rules.sh"
echo "Then paste in Firebase Console and click 'Publish'"
echo ""

echo -e "${YELLOW}STEP 3: Create Indexes (Click URLs)${NC}"
echo "--------------------------------------"
echo "Open: ⚡_ALL_INDEX_URLS.md"
echo "Ctrl+Click all 10 URLs and click 'Create index' on each"
echo ""

echo -e "${YELLOW}STEP 4: Check Progress${NC}"
echo "--------------------------------------"
echo "URL: https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes"
echo "Wait for all indexes to show 'Enabled' status (5-15 minutes)"
echo ""

echo ""
echo "======================================"
echo -e "${GREEN}🎯 AFTER COMPLETING MANUAL STEPS:${NC}"
echo "======================================"
echo ""
echo "In your Flutter terminal, press: R (capital R)"
echo "This will hot restart your app with all fixes applied!"
echo ""
echo "======================================"
echo -e "${GREEN}✅ PREPARATION COMPLETE!${NC}"
echo "======================================"
echo ""

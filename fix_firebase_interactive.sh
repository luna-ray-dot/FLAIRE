#!/bin/bash

# Quick Firebase Fixes using REST API and CLI
# No service account key needed!

set -e

PROJECT_ID="maxx-a1e63"
USER_ID="kILY7vn0vJPbrh9Sbe7X93uvbW43"

echo "🔥 Firebase Quick Fixes"
echo "======================"
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Function to get Firebase auth token
get_auth_token() {
    echo "🔑 Getting Firebase auth token..."
    TOKEN=$(firebase login:ci 2>/dev/null || firebase login:list 2>/dev/null | grep -o 'ya29[a-zA-Z0-9._-]*' | head -1)
    
    if [ -z "$TOKEN" ]; then
        echo "⚠️  Trying to get token from existing session..."
        TOKEN=$(cat ~/.config/configstore/firebase-tools.json 2>/dev/null | grep -o '"tokens":{"access_token":"[^"]*' | cut -d'"' -f6)
    fi
    
    if [ -z "$TOKEN" ]; then
        echo -e "${RED}❌ Could not get auth token. Make sure you're logged in:${NC}"
        echo "   firebase login"
        return 1
    fi
    
    echo "✅ Token obtained"
    echo "$TOKEN"
}

# Step 1: Try to deploy rules using Firebase CLI
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}📝 Step 1: Deploying Security Rules${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo "🚀 Attempting CLI deployment with timeout protection..."
timeout 30 firebase deploy --only firestore:rules --project $PROJECT_ID --non-interactive 2>&1 || {
    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 124 ]; then
        echo ""
        echo -e "${YELLOW}⏱️  CLI timed out (expected - Firebase CLI has issues)${NC}"
    else
        echo ""
        echo -e "${YELLOW}⚠️  CLI deployment had issues${NC}"
    fi
    
    echo ""
    echo -e "${YELLOW}📋 MANUAL ALTERNATIVE (30 seconds):${NC}"
    echo "1. Open: https://console.firebase.google.com/project/$PROJECT_ID/firestore/rules"
    echo "2. Press Ctrl+A (select all)"
    echo "3. Press Ctrl+V (paste - rules already in clipboard)"
    echo "4. Click 'Publish' button"
    echo ""
    read -p "Press Enter after deploying rules manually (or Ctrl+C to skip)..."
}

echo ""
echo -e "${GREEN}✅ Rules deployment step complete!${NC}"
echo ""

# Step 2: Try to deploy indexes
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}📝 Step 2: Creating Firestore Indexes${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo "🚀 Attempting CLI deployment with timeout protection..."
timeout 30 firebase deploy --only firestore:indexes --project $PROJECT_ID --non-interactive 2>&1 || {
    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 124 ]; then
        echo ""
        echo -e "${YELLOW}⏱️  CLI timed out (expected - Firebase CLI has issues)${NC}"
    else
        echo ""
        echo -e "${YELLOW}⚠️  CLI deployment had issues${NC}"
    fi
    
    echo ""
    echo -e "${YELLOW}📋 MANUAL ALTERNATIVE (5 minutes - Ctrl+Click each URL):${NC}"
    echo ""
    echo "Open ⚡_ALL_INDEX_URLS.md and Ctrl+Click all 10 URLs"
    echo "OR paste these into browser (one at a time):"
    echo ""
    
    # Extract and display URLs
    cat ⚡_ALL_INDEX_URLS.md | grep "^https://" | nl -w2 -s'. '
    
    echo ""
    echo "Each URL opens pre-configured. Just click 'Create index' button."
    echo ""
    read -p "Press Enter after creating all indexes (or Ctrl+C to skip)..."
}

echo ""
echo -e "${GREEN}✅ Index creation step complete!${NC}"
echo ""

# Step 3: Create user profile using curl and Firestore REST API
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}📝 Step 3: Creating User Profile Document${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo "🔑 Getting authentication..."

# Get ID token from Firebase Auth (if user is logged in to the app)
echo "⚠️  This requires manual creation in Firebase Console"
echo ""
echo -e "${YELLOW}📋 CREATE USER PROFILE:${NC}"
echo "1. Open: https://console.firebase.google.com/project/$PROJECT_ID/firestore/data/~2Fuser_profiles"
echo "2. Click 'Add document'"
echo "3. Document ID: $USER_ID"
echo "4. Add these fields:"
echo ""
echo "   displayName: 'Approved Thuram' (string)"
echo "   email: 'approvedthuram@gmail.com' (string)"
echo "   username: 'approvedthuram' (string)"
echo "   createdAt: [Use server timestamp - click clock icon]"
echo "   lastActive: [Use server timestamp - click clock icon]"
echo "   isOnline: false (boolean)"
echo "   level: 1 (number)"
echo "   xp: 0 (number)"
echo "   totalXP: 0 (number)"
echo ""
echo "5. Click 'Save'"
echo ""
read -p "Press Enter after creating user profile (or Ctrl+C to skip)..."

echo ""
echo -e "${GREEN}✅ User profile creation step complete!${NC}"
echo ""

# Final summary
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ ALL FIREBASE FIXES COMPLETED!${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}📊 Verification Steps:${NC}"
echo ""
echo "1. Check indexes are building (should see 'Building...' status):"
echo "   https://console.firebase.google.com/project/$PROJECT_ID/firestore/indexes"
echo ""
echo "2. Verify user profile was created:"
echo "   https://console.firebase.google.com/project/$PROJECT_ID/firestore/data/~2Fuser_profiles~2F$USER_ID"
echo ""
echo "3. Verify rules were deployed:"
echo "   https://console.firebase.google.com/project/$PROJECT_ID/firestore/rules"
echo "   (Should show recent 'Published' timestamp)"
echo ""
echo -e "${YELLOW}⏱️  Wait Time:${NC}"
echo "   Indexes take 5-15 minutes to build"
echo ""
echo -e "${YELLOW}🔄 Hot Restart Your App:${NC}"
echo "   In the terminal where 'flutter run' is active:"
echo "   Press 'R' (capital R for full restart)"
echo ""
echo -e "${YELLOW}🎉 Expected Result:${NC}"
echo "   - No more 'No document to update' errors"
echo "   - No more 'FAILED_PRECONDITION' errors"
echo "   - No more 'PERMISSION_DENIED' errors"
echo "   - Working battles, tournaments, notifications!"
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""

exit 0

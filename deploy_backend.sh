#!/bin/bash

# 🚀 FLAIRE ChatGPT Features - Backend Deployment Script
# This script deploys all required Firestore rules and indexes

echo "=================================================="
echo "🚀 FLAIRE Backend Deployment"
echo "=================================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo -e "${RED}❌ Firebase CLI not found!${NC}"
    echo "Install it with: npm install -g firebase-tools"
    exit 1
fi

echo -e "${GREEN}✅ Firebase CLI found${NC}"
echo ""

# Check if user is logged in
if ! firebase projects:list &> /dev/null; then
    echo -e "${YELLOW}⚠️  Not logged in to Firebase${NC}"
    echo "Running: firebase login"
    firebase login
fi

echo -e "${GREEN}✅ Logged in to Firebase${NC}"
echo ""

# List available projects
echo "Available Firebase projects:"
firebase projects:list
echo ""

# Deploy Firestore indexes
echo "=================================================="
echo "📊 Step 1: Deploying Firestore Indexes"
echo "=================================================="
echo ""
echo "This will deploy the index required for getFavoriteMessages():"
echo "  - Collection: messages (collection group)"
echo "  - Fields: isFavorite (ASC), timestamp (DESC)"
echo ""

read -p "Deploy Firestore indexes? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    firebase deploy --only firestore:indexes
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Firestore indexes deployed successfully${NC}"
        echo -e "${YELLOW}⏳ Note: Index may take 5-10 minutes to build${NC}"
    else
        echo -e "${RED}❌ Failed to deploy Firestore indexes${NC}"
        exit 1
    fi
else
    echo -e "${YELLOW}⚠️  Skipped Firestore indexes deployment${NC}"
fi

echo ""

# Deploy Firestore rules (optional, already deployed)
echo "=================================================="
echo "🔒 Step 2: Deploying Firestore Rules (Optional)"
echo "=================================================="
echo ""
echo "Firestore rules are already deployed, but you can redeploy if needed."
echo ""

read -p "Deploy Firestore rules? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    firebase deploy --only firestore:rules
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Firestore rules deployed successfully${NC}"
    else
        echo -e "${RED}❌ Failed to deploy Firestore rules${NC}"
        exit 1
    fi
else
    echo -e "${YELLOW}⚠️  Skipped Firestore rules deployment${NC}"
fi

echo ""

# Deploy Storage rules (optional)
echo "=================================================="
echo "📦 Step 3: Deploying Storage Rules (Optional)"
echo "=================================================="
echo ""
echo "Storage rules allow users to upload images to Firebase Storage."
echo ""

read -p "Deploy Storage rules? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    firebase deploy --only storage
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Storage rules deployed successfully${NC}"
    else
        echo -e "${RED}❌ Failed to deploy Storage rules${NC}"
        exit 1
    fi
else
    echo -e "${YELLOW}⚠️  Skipped Storage rules deployment${NC}"
fi

echo ""

# Verify deployment
echo "=================================================="
echo "✅ Step 4: Verification"
echo "=================================================="
echo ""

echo "Listing deployed Firestore indexes..."
firebase firestore:indexes:list
echo ""

echo "=================================================="
echo "🎉 Deployment Complete!"
echo "=================================================="
echo ""
echo -e "${GREEN}Next steps:${NC}"
echo "1. Wait 5-10 minutes for Firestore indexes to build"
echo "2. Hot restart your Flutter app (press R in terminal)"
echo "3. Test all ChatGPT features:"
echo "   - Edit messages"
echo "   - Add reactions"
echo "   - Star favorites"
echo "   - Export chat as PDF"
echo "   - Upload images"
echo ""
echo -e "${GREEN}All features are now fully backend-integrated! 🚀${NC}"
echo ""

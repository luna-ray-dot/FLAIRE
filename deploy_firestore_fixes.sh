#!/bin/bash

# 🚀 Firestore Configuration Deployment Script
# This script deploys all Firestore configuration fixes

set -e  # Exit on error

echo "=========================================="
echo "🔧 FIRESTORE CONFIGURATION DEPLOYMENT"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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
    echo -e "${RED}❌ Not logged in to Firebase${NC}"
    echo "Please run: firebase login"
    exit 1
fi

echo -e "${GREEN}✅ Firebase authentication verified${NC}"
echo ""

# Show current project
echo -e "${BLUE}📋 Current Firebase project:${NC}"
firebase use

echo ""
read -p "Is this the correct project? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Please set the correct project with: firebase use <project-id>${NC}"
    exit 1
fi

echo ""
echo "=========================================="
echo "🔍 DEPLOYMENT SUMMARY"
echo "=========================================="
echo ""
echo "The following changes will be deployed:"
echo ""
echo "  1. ✅ Firestore Security Rules"
echo "     - Added xp_history subcollection permissions"
echo "     - Added exam_submissions collection rules"
echo ""
echo "  2. ✅ Firestore Indexes"
echo "     - Added xp_history timestamp index"
echo "     - Added exam_submissions userId+submittedAt index"
echo "     - Added exams status+userId+createdAt composite index"
echo ""
echo "  3. ✅ App Check Enabled"
echo "     - Debug mode for development"
echo "     - Play Integrity for production"
echo ""
echo "=========================================="
echo ""

read -p "Continue with deployment? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Deployment cancelled${NC}"
    exit 0
fi

echo ""
echo "=========================================="
echo "📦 DEPLOYING FIRESTORE RULES"
echo "=========================================="
echo ""

firebase deploy --only firestore:rules

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✅ Firestore rules deployed successfully${NC}"
else
    echo ""
    echo -e "${RED}❌ Firestore rules deployment failed${NC}"
    exit 1
fi

echo ""
echo "=========================================="
echo "📦 DEPLOYING FIRESTORE INDEXES"
echo "=========================================="
echo ""

firebase deploy --only firestore:indexes

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✅ Firestore indexes deployed successfully${NC}"
    echo -e "${YELLOW}⏳ Note: Indexes may take several minutes to build${NC}"
else
    echo ""
    echo -e "${RED}❌ Firestore indexes deployment failed${NC}"
    exit 1
fi

echo ""
echo "=========================================="
echo "🎉 DEPLOYMENT COMPLETE"
echo "=========================================="
echo ""
echo -e "${GREEN}All Firestore configurations deployed successfully!${NC}"
echo ""
echo "Next steps:"
echo ""
echo "  1. 🔄 Restart your Flutter app"
echo "     $ flutter run"
echo ""
echo "  2. 📱 Check Firebase Console for index build status:"
echo "     https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes"
echo ""
echo "  3. 🛡️ Register App Check debug token (first run):"
echo "     - Run the app in debug mode"
echo "     - Copy the debug token from logs"
echo "     - Add it in Firebase Console > App Check > Debug tokens"
echo ""
echo "  4. ✅ Verify no permission errors in logs"
echo ""
echo "=========================================="


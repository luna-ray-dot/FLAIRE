#!/bin/bash

###############################################################################
# 🚀 FIREBASE DEPLOYMENT SCRIPT - PODCAST FEATURES
###############################################################################
#
# This script deploys all Firebase/Firestore configurations for the podcast
# features including rules, indexes, and permissions.
#
# Usage: ./deploy_firebase_podcast.sh
#
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

echo ""
echo "╔══════════════════════════════════════════════════════════════════════╗"
echo "║                                                                      ║"
echo "║  🚀 FIREBASE DEPLOYMENT - PODCAST FEATURES                          ║"
echo "║                                                                      ║"
echo "╚══════════════════════════════════════════════════════════════════════╝"
echo ""

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo -e "${RED}❌ Firebase CLI is not installed${NC}"
    echo ""
    echo "Please install Firebase CLI first:"
    echo "  npm install -g firebase-tools"
    echo ""
    exit 1
fi

echo -e "${GREEN}✅ Firebase CLI found${NC}"
echo ""

# Check if user is logged in to Firebase
echo -e "${BLUE}🔍 Checking Firebase authentication...${NC}"
if ! firebase projects:list &> /dev/null; then
    echo -e "${YELLOW}⚠️  Not logged in to Firebase${NC}"
    echo ""
    echo "Please login to Firebase:"
    firebase login
    echo ""
fi

echo -e "${GREEN}✅ Authenticated with Firebase${NC}"
echo ""

# List available projects
echo -e "${BLUE}📋 Available Firebase projects:${NC}"
firebase projects:list
echo ""

# Get current project
CURRENT_PROJECT=$(firebase use 2>/dev/null | grep -oP '(?<=Now using alias ).*' || echo "none")
echo -e "${BLUE}Current project: ${PURPLE}${CURRENT_PROJECT}${NC}"
echo ""

# Ask for confirmation
read -p "$(echo -e ${YELLOW}Do you want to deploy to this project? [y/N]: ${NC})" -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "Please select the correct project first:"
    echo "  firebase use <project-id>"
    echo ""
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  DEPLOYMENT STEPS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Step 1: Deploy Firestore Rules
echo -e "${BLUE}📝 Step 1/2: Deploying Firestore Security Rules...${NC}"
echo ""
echo "Rules include:"
echo "  ✅ Podcast collection access rules"
echo "  ✅ Podcast analytics permissions"
echo "  ✅ Listening sessions tracking"
echo "  ✅ Gallery saves collection (NEW!)"
echo "  ✅ Daily analytics collection"
echo ""

if firebase deploy --only firestore:rules; then
    echo ""
    echo -e "${GREEN}✅ Firestore Rules deployed successfully!${NC}"
    echo ""
else
    echo ""
    echo -e "${RED}❌ Failed to deploy Firestore Rules${NC}"
    echo ""
    exit 1
fi

# Step 2: Deploy Firestore Indexes
echo -e "${BLUE}📊 Step 2/2: Deploying Firestore Indexes...${NC}"
echo ""
echo "Indexes include:"
echo "  ✅ Podcasts by userId + createdAt"
echo "  ✅ Podcast analytics by userId + podcastId + timestamp"
echo "  ✅ Gallery saves by userId + timestamp (NEW!)"
echo "  ✅ Gallery saves by podcastId + timestamp (NEW!)"
echo "  ✅ Listening sessions by userId + startTime (NEW!)"
echo "  ✅ Listening sessions by podcastId + startTime (NEW!)"
echo "  ✅ Daily analytics by podcastId + date (NEW!)"
echo ""

if firebase deploy --only firestore:indexes; then
    echo ""
    echo -e "${GREEN}✅ Firestore Indexes deployed successfully!${NC}"
    echo ""
else
    echo ""
    echo -e "${RED}❌ Failed to deploy Firestore Indexes${NC}"
    echo ""
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "${GREEN}🎉 DEPLOYMENT COMPLETE!${NC}"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "${BLUE}📋 What was deployed:${NC}"
echo ""
echo "  1. Firestore Security Rules"
echo "     • Podcast CRUD permissions"
echo "     • Analytics read/write rules"
echo "     • Gallery saves collection rules (NEW!)"
echo "     • Listening sessions rules (NEW!)"
echo ""
echo "  2. Firestore Indexes"
echo "     • 7 indexes for podcast queries"
echo "     • 5 NEW indexes for gallery & sessions"
echo "     • Optimized for performance"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "${YELLOW}⏱️  Note: Indexes may take 5-10 minutes to build${NC}"
echo ""
echo "Check index status:"
echo "  https://console.firebase.google.com/project/${CURRENT_PROJECT}/firestore/indexes"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "${GREEN}✅ All Firebase configurations deployed successfully!${NC}"
echo ""
echo "Your podcast features are now production-ready! 🚀🎙️"
echo ""

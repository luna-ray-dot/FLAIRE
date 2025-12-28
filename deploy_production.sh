#!/bin/bash

# 🚀 AI Tutor Production Deployment Script
# Deploys YouTube API key and verifies Firebase configuration

echo "================================================"
echo "🚀 FLAIRE AI Tutor - Production Deployment"
echo "================================================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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
    echo "Logging in..."
    firebase login
fi

echo -e "${GREEN}✅ Firebase authenticated${NC}"
echo ""

# Display current project
CURRENT_PROJECT=$(firebase use)
echo -e "${YELLOW}📋 Current project: $CURRENT_PROJECT${NC}"
echo ""

# Prompt for YouTube API key
read -p "🔑 Enter your YouTube Data API v3 key: " YOUTUBE_KEY

if [ -z "$YOUTUBE_KEY" ]; then
    echo -e "${RED}❌ YouTube API key is required!${NC}"
    echo ""
    echo "Get your key from:"
    echo "https://console.cloud.google.com/apis/credentials"
    echo ""
    echo "Steps:"
    echo "1. Create a new project or select existing"
    echo "2. Enable YouTube Data API v3"
    echo "3. Create credentials → API Key"
    echo "4. Copy the key"
    exit 1
fi

echo ""
echo "================================================"
echo "📦 Deploying Configuration"
echo "================================================"
echo ""

# Set YouTube API key
echo "🔧 Setting YouTube API key..."
firebase functions:config:set youtube.api_key="$YOUTUBE_KEY"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ YouTube API key configured${NC}"
else
    echo -e "${RED}❌ Failed to set YouTube API key${NC}"
    exit 1
fi

echo ""

# Optional: Set other API keys if provided
read -p "Do you want to set Brave Search API key? (y/n): " SET_BRAVE

if [ "$SET_BRAVE" = "y" ] || [ "$SET_BRAVE" = "Y" ]; then
    read -p "🔑 Enter Brave Search API key: " BRAVE_KEY
    if [ ! -z "$BRAVE_KEY" ]; then
        firebase functions:config:set brave.api_key="$BRAVE_KEY"
        echo -e "${GREEN}✅ Brave Search API key configured${NC}"
    fi
fi

echo ""

# Display current configuration
echo "📋 Current Firebase Functions configuration:"
firebase functions:config:get

echo ""
echo "================================================"
echo "🚀 Deploying Firebase Functions"
echo "================================================"
echo ""

# Check if functions directory exists
if [ -d "functions" ]; then
    echo "📦 Deploying Cloud Functions..."
    firebase deploy --only functions
    
    if [ $? -eq 0 ]; then
        echo ""
        echo -e "${GREEN}================================================${NC}"
        echo -e "${GREEN}✅ DEPLOYMENT SUCCESSFUL!${NC}"
        echo -e "${GREEN}================================================${NC}"
        echo ""
        echo "🎉 Your AI Tutor is now production-ready!"
        echo ""
        echo "What's configured:"
        echo "  ✅ YouTube Data API v3"
        echo "  ✅ Firebase Functions deployed"
        echo "  ✅ All services operational"
        echo ""
        echo "Test your features:"
        echo "  1. YouTube video analysis"
        echo "  2. YouTube video search"
        echo "  3. Web search (if Brave key set)"
        echo "  4. Image generation"
        echo "  5. Context intelligence"
        echo ""
        echo "📊 Monitor at:"
        echo "https://console.firebase.google.com/project/$(firebase use)/overview"
    else
        echo -e "${RED}❌ Functions deployment failed${NC}"
        echo "Check the error message above and try again."
        exit 1
    fi
else
    echo -e "${YELLOW}⚠️  No functions directory found${NC}"
    echo "Skipping functions deployment..."
    echo ""
    echo -e "${GREEN}✅ Configuration saved successfully!${NC}"
    echo ""
    echo "Note: Functions will use the new configuration on next deployment."
fi

echo ""
echo "================================================"
echo "🧪 Quick Test Commands"
echo "================================================"
echo ""
echo "Test YouTube API:"
echo "  curl \"https://www.googleapis.com/youtube/v3/search?part=snippet&q=test&key=$YOUTUBE_KEY\""
echo ""
echo "View Firebase logs:"
echo "  firebase functions:log"
echo ""
echo "================================================"


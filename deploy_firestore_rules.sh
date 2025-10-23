#!/bin/bash

# ============================================================================
# FIREBASE SECURITY RULES DEPLOYMENT SCRIPT
# ============================================================================

echo "╔════════════════════════════════════════════════════════════════════════╗"
echo "║         🔒 FIREBASE SECURITY RULES DEPLOYMENT                          ║"
echo "╚════════════════════════════════════════════════════════════════════════╝"
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if firestore.rules exists
if [ ! -f "firestore.rules" ]; then
    echo -e "${RED}❌ Error: firestore.rules file not found!${NC}"
    echo "   Make sure you're in the project root directory."
    exit 1
fi

echo -e "${GREEN}✅ Found firestore.rules file${NC}"
echo ""

# Count lines in rules file
RULE_LINES=$(wc -l < firestore.rules)
echo -e "${BLUE}📊 Rules file statistics:${NC}"
echo "   - Total lines: $RULE_LINES"
echo ""

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo -e "${YELLOW}⚠️  Firebase CLI not found. Installing...${NC}"
    echo ""
    echo "Run this command to install Firebase CLI:"
    echo -e "${BLUE}npm install -g firebase-tools${NC}"
    echo ""
    echo "After installation, run this script again."
    exit 1
fi

echo -e "${GREEN}✅ Firebase CLI is installed${NC}"
echo ""

# Check if user is logged in
echo -e "${BLUE}🔐 Checking Firebase authentication...${NC}"
firebase login:list &> /dev/null

if [ $? -ne 0 ]; then
    echo -e "${YELLOW}⚠️  Not logged in to Firebase${NC}"
    echo ""
    echo "Logging in to Firebase..."
    firebase login
    
    if [ $? -ne 0 ]; then
        echo -e "${RED}❌ Firebase login failed${NC}"
        exit 1
    fi
fi

echo -e "${GREEN}✅ Authenticated with Firebase${NC}"
echo ""

# Show current rules (first 10 lines)
echo -e "${BLUE}📋 Preview of rules being deployed:${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
head -n 15 firestore.rules
echo "..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Confirm deployment
echo -e "${YELLOW}⚠️  WARNING: This will replace your current Firestore rules!${NC}"
echo ""
read -p "Do you want to deploy these rules? (yes/no): " -r
echo ""

if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    echo -e "${RED}❌ Deployment cancelled${NC}"
    exit 1
fi

# Deploy the rules
echo -e "${BLUE}🚀 Deploying Firestore security rules...${NC}"
echo ""

firebase deploy --only firestore:rules

if [ $? -eq 0 ]; then
    echo ""
    echo "╔════════════════════════════════════════════════════════════════════════╗"
    echo "║                    ✅ DEPLOYMENT SUCCESSFUL! ✅                         ║"
    echo "╚════════════════════════════════════════════════════════════════════════╝"
    echo ""
    echo -e "${GREEN}✅ Firestore security rules have been deployed!${NC}"
    echo ""
    echo -e "${BLUE}📊 What's protected now:${NC}"
    echo "   ✅ Users can only read their own subscriptions"
    echo "   ✅ Users cannot modify payment transactions"
    echo "   ✅ Users cannot delete subscription records"
    echo "   ✅ Payment history is immutable"
    echo "   ✅ All existing app data remains protected"
    echo ""
    echo -e "${BLUE}🔗 View your rules in Firebase Console:${NC}"
    echo "   https://console.firebase.google.com/project/_/firestore/rules"
    echo ""
    echo -e "${GREEN}🎉 Your database is now production-secure!${NC}"
    echo ""
else
    echo ""
    echo -e "${RED}❌ Deployment failed!${NC}"
    echo ""
    echo "Common issues:"
    echo "  1. Not logged in to Firebase (run: firebase login)"
    echo "  2. Wrong project selected (run: firebase use --add)"
    echo "  3. Syntax error in rules (check firestore.rules)"
    echo ""
    echo "To troubleshoot:"
    echo "  - Check your Firebase project: firebase projects:list"
    echo "  - Select correct project: firebase use [project-id]"
    echo "  - Verify rules syntax at: https://firebase.google.com/docs/rules"
    echo ""
    exit 1
fi

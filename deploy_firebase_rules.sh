#!/bin/bash

# FLAIRE - Firebase Security Rules Deployment Script
# This script deploys Firestore security rules to Firebase

set -e  # Exit on error

echo "═══════════════════════════════════════════════════════════"
echo "  FLAIRE - Firebase Security Rules Deployment"
echo "═══════════════════════════════════════════════════════════"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Project configuration
PROJECT_ID="maxx-a1e63"
RULES_FILE="firestore.rules"

# Step 1: Check if Firebase CLI is installed
echo "📋 Step 1: Checking Firebase CLI..."
if ! command -v firebase &> /dev/null; then
    echo -e "${RED}❌ Firebase CLI not found!${NC}"
    echo ""
    echo "Please install Firebase CLI:"
    echo "  npm install -g firebase-tools"
    echo ""
    exit 1
fi
echo -e "${GREEN}✅ Firebase CLI installed${NC}"
echo ""

# Step 2: Check if rules file exists
echo "📋 Step 2: Checking firestore.rules file..."
if [ ! -f "$RULES_FILE" ]; then
    echo -e "${RED}❌ $RULES_FILE not found!${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Rules file found${NC}"
echo ""

# Step 3: Show rules summary
echo "📋 Step 3: Rules Summary"
echo "────────────────────────────────────────────────────────────"
TOTAL_RULES=$(grep -c "match /" "$RULES_FILE" || echo "0")
TUTORING_RULES=$(grep -c "tutoring_sessions\|session_reviews\|path_reviews" "$RULES_FILE" || echo "0")
echo "Total collections protected: $TOTAL_RULES"
echo "AI Tutoring rules: $TUTORING_RULES"
echo ""

# Step 4: Login check
echo "📋 Step 4: Checking Firebase authentication..."
if ! firebase projects:list &> /dev/null; then
    echo -e "${YELLOW}⚠️  Not logged in to Firebase${NC}"
    echo "Logging in..."
    firebase login
else
    echo -e "${GREEN}✅ Already logged in${NC}"
fi
echo ""

# Step 5: Verify project
echo "📋 Step 5: Verifying Firebase project..."
echo "Project ID: $PROJECT_ID"
firebase use "$PROJECT_ID"
echo -e "${GREEN}✅ Project verified${NC}"
echo ""

# Step 6: Show current rules (optional)
echo "📋 Step 6: Fetching current rules..."
firebase firestore:rules:get > /tmp/current_rules.txt 2>/dev/null || echo "No rules currently deployed"
echo -e "${GREEN}✅ Current rules saved to /tmp/current_rules.txt${NC}"
echo ""

# Step 7: Dry run validation
echo "📋 Step 7: Validating rules syntax..."
if firebase deploy --only firestore:rules --dry-run &> /dev/null; then
    echo -e "${GREEN}✅ Rules validation passed${NC}"
else
    echo -e "${RED}❌ Rules validation failed!${NC}"
    echo "Please check your firestore.rules file for syntax errors"
    exit 1
fi
echo ""

# Step 8: Deployment confirmation
echo "════════════════════════════════════════════════════════════"
echo -e "${YELLOW}⚠️  Ready to deploy Firestore rules${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "New rules include:"
echo "  ✓ AI Tutoring Sessions (tutoring_sessions)"
echo "  ✓ Session Reviews (session_reviews)"
echo "  ✓ Path Reviews (path_reviews)"
echo "  ✓ User isolation & security"
echo ""
read -p "Deploy rules to production? (y/N): " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}⚠️  Deployment cancelled${NC}"
    exit 0
fi

# Step 9: Deploy rules
echo ""
echo "📋 Step 9: Deploying rules to Firebase..."
echo "────────────────────────────────────────────────────────────"
if firebase deploy --only firestore:rules; then
    echo ""
    echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}✅ SUCCESS! Firestore rules deployed${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "📊 Deployment Summary:"
    echo "  • Project: $PROJECT_ID"
    echo "  • Time: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "  • Collections Protected: $TOTAL_RULES"
    echo "  • AI Tutoring Rules: Active"
    echo ""
    echo "🔗 Quick Links:"
    echo "  • Console: https://console.firebase.google.com/project/$PROJECT_ID/firestore/rules"
    echo "  • Database: https://console.firebase.google.com/project/$PROJECT_ID/firestore/data"
    echo ""
    echo "✅ Next Steps:"
    echo "  1. Test rules with the app"
    echo "  2. Monitor Firebase usage"
    echo "  3. Check for permission errors"
    echo ""
else
    echo ""
    echo -e "${RED}════════════════════════════════════════════════════════════${NC}"
    echo -e "${RED}❌ FAILED! Deployment error${NC}"
    echo -e "${RED}════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Please check:"
    echo "  • Firebase CLI is up to date"
    echo "  • You have permission to deploy to $PROJECT_ID"
    echo "  • firestore.rules file is valid"
    echo ""
    exit 1
fi

# Step 10: Verify deployment
echo "📋 Step 10: Verifying deployment..."
sleep 2
if firebase firestore:rules:list | grep -q "deployed"; then
    echo -e "${GREEN}✅ Deployment verified${NC}"
else
    echo -e "${YELLOW}⚠️  Deployment verification uncertain${NC}"
fi
echo ""

echo "═══════════════════════════════════════════════════════════"
echo "  Deployment Complete! 🎉"
echo "═══════════════════════════════════════════════════════════"

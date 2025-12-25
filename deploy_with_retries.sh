#!/bin/bash

# 🔥 ALTERNATIVE DEPLOYMENT - WITH RETRIES AND TIMEOUTS

set -e

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔥 FLAIRE - Firestore Index Deployment (with retries)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
MAX_RETRIES=3
TIMEOUT=120
CURRENT_RETRY=0

echo "📋 Configuration:"
echo "   Project: maxx-a1e63"
echo "   Max retries: $MAX_RETRIES"
echo "   Timeout: ${TIMEOUT}s per attempt"
echo ""

# Function to attempt deployment
attempt_deployment() {
    local attempt=$1
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e "${BLUE}🔄 Attempt $attempt of $MAX_RETRIES${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    
    # Set timeout and deploy
    timeout $TIMEOUT firebase deploy --only firestore:indexes 2>&1
    return $?
}

# Main deployment loop
while [ $CURRENT_RETRY -lt $MAX_RETRIES ]; do
    CURRENT_RETRY=$((CURRENT_RETRY + 1))
    
    if attempt_deployment $CURRENT_RETRY; then
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo -e "${GREEN}✅ DEPLOYMENT SUCCESSFUL!${NC}"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "⏳ IMPORTANT: Wait 5-10 minutes for index to build"
        echo ""
        echo "Check index status:"
        echo "  firebase firestore:indexes:list"
        echo ""
        echo "Or visit Firebase Console:"
        echo "  https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes"
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "📱 NEXT STEP: Hot Restart Flutter App"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "Press 'R' in Flutter terminal to hot restart"
        echo ""
        echo "🎉 ALL 9 CHATGPT FEATURES ARE READY!"
        echo ""
        exit 0
    else
        EXIT_CODE=$?
        
        if [ $EXIT_CODE -eq 124 ]; then
            echo ""
            echo -e "${YELLOW}⏱️  TIMEOUT: Deployment took longer than ${TIMEOUT}s${NC}"
        else
            echo ""
            echo -e "${RED}❌ DEPLOYMENT FAILED (Exit code: $EXIT_CODE)${NC}"
        fi
        
        if [ $CURRENT_RETRY -lt $MAX_RETRIES ]; then
            WAIT_TIME=$((CURRENT_RETRY * 10))
            echo -e "${YELLOW}⏳ Waiting ${WAIT_TIME}s before retry...${NC}"
            sleep $WAIT_TIME
        fi
    fi
done

# All retries failed
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${RED}❌ ALL DEPLOYMENT ATTEMPTS FAILED${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "This is likely due to network/DNS issues."
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔧 ALTERNATIVE: Use Firebase Console (Recommended)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "See detailed guide: ⚡_MANUAL_DEPLOYMENT_FIREBASE_CONSOLE.md"
echo ""
echo "Quick steps:"
echo "1. Go to: https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes"
echo "2. Click 'Create Index'"
echo "3. Settings:"
echo "   - Collection ID: messages"
echo "   - Query scope: Collection group ✅"
echo "   - Field 1: isFavorite (Ascending)"
echo "   - Field 2: timestamp (Descending)"
echo "4. Click 'Create'"
echo "5. Wait 5-10 minutes"
echo "6. Hot restart Flutter app"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 Network Troubleshooting"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Try these fixes:"
echo ""
echo "1. Change DNS to Google's servers:"
echo "   sudo sh -c 'echo \"nameserver 8.8.8.8\" > /etc/resolv.conf'"
echo "   sudo sh -c 'echo \"nameserver 8.8.4.4\" >> /etc/resolv.conf'"
echo ""
echo "2. Test connectivity:"
echo "   ping -c 3 firestore.googleapis.com"
echo ""
echo "3. If still failing, use different network:"
echo "   - Mobile hotspot"
echo "   - Different WiFi"
echo "   - VPN"
echo ""
echo "4. Or use Firebase Console (no CLI needed!)"
echo ""
exit 1
